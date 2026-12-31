// The issuer runs outside the developer and collector containers, one per App.
package main

import (
	"bytes"
	"crypto"
	"crypto/rand"
	"crypto/rsa"
	"crypto/sha256"
	"crypto/x509"
	"encoding/base64"
	"encoding/json"
	"encoding/pem"
	"errors"
	"fmt"
	"io"
	"maps"
	"net/http"
	"net/url"
	"os"
	"path/filepath"
	"regexp"
	"strconv"
	"strings"
	"syscall"
	"time"
)

const developer = "ai-nestor"
const collector = "metrics-collector"
const project = "production-lab"
const early = 5 * time.Minute

type identity struct {
	AppID          string `json:"app_id"`
	InstallationID string `json:"installation_id"`
	PrivateKey     string `json:"private_key"`
}
type lease struct {
	Role    string    `json:"role"`
	Token   string    `json:"token"`
	Expires time.Time `json:"expires_at"`
}

func sign(id identity, now time.Time) (string, error) {
	block, _ := pem.Decode([]byte(id.PrivateKey))
	if block == nil {
		return "", errors.New("invalid PEM")
	}
	key, err := x509.ParsePKCS1PrivateKey(block.Bytes)
	if err != nil {
		k, e := x509.ParsePKCS8PrivateKey(block.Bytes)
		var ok bool
		if key, ok = k.(*rsa.PrivateKey); e != nil || !ok {
			return "", errors.New("expected RSA")
		}
	}
	if key.N.BitLen() < 2048 {
		return "", errors.New("RSA key too short")
	}
	claims, _ := json.Marshal(map[string]any{"iss": id.AppID, "iat": now.Unix() - 60, "exp": now.Unix() + 540})
	encode := base64.RawURLEncoding.EncodeToString
	input := encode([]byte(`{"alg":"RS256","typ":"JWT"}`)) + "." + encode(claims)
	digest := sha256.Sum256([]byte(input))
	sig, err := rsa.SignPKCS1v15(rand.Reader, key, crypto.SHA256, digest[:])
	if err != nil {
		return "", err
	}
	return input + "." + encode(sig), nil
}

type issuer struct {
	vault, github, role, credentials, dir string
	repos                                 []string
	client                                *http.Client
}

func (s issuer) request(endpoint, header, value string, body, out any) error {
	method := http.MethodGet
	var data io.Reader
	if body != nil {
		method = http.MethodPost
		b, err := json.Marshal(body)
		if err != nil {
			return err
		}
		data = bytes.NewReader(b)
	}
	req, err := http.NewRequest(method, endpoint, data)
	if err != nil {
		return err
	}
	if header != "" {
		req.Header.Set(header, value)
	}
	req.Header.Set("Content-Type", "application/json")
	resp, err := s.client.Do(req)
	if err != nil {
		return err
	}
	defer resp.Body.Close()
	if resp.StatusCode != 200 && resp.StatusCode != 201 {
		return errors.New("request refused")
	}
	return json.NewDecoder(io.LimitReader(resp.Body, 1<<20)).Decode(out)
}

func privateFile(path string) ([]byte, error) {
	info, err := os.Lstat(path)
	if err != nil || !info.Mode().IsRegular() || info.Mode().Perm()&0077 != 0 || info.Size() > 65536 {
		return nil, errors.New("missing or unsafe credential file")
	}
	return os.ReadFile(path)
}

var repoName = regexp.MustCompile(`^[A-Za-z0-9_][A-Za-z0-9._-]{0,99}$`)

func (s issuer) permissions() (map[string]string, error) {
	p := map[string]string{"actions": "read", "contents": "read"}
	switch s.role {
	case developer:
		if len(s.repos) != 1 || s.repos[0] != project {
			return nil, errors.New("developer repository refused")
		}
		p["contents"] = "write"
		p["pull_requests"] = "write"
		p["checks"] = "read"
	case collector:
		for _, name := range s.repos {
			if !repoName.MatchString(name) {
				return nil, errors.New("invalid repository")
			}
		}
	default:
		return nil, errors.New("unknown role")
	}
	return p, nil
}

func (s issuer) issue(now time.Time) (lease, error) {
	var result struct {
		lease
		Permissions map[string]string `json:"permissions"`
	}
	p, err := s.permissions()
	if err != nil {
		return lease{}, err
	}
	login := map[string]string{}
	for _, name := range []string{"role_id", "secret_id"} {
		b, err := privateFile(filepath.Join(s.credentials, name))
		if err != nil || len(bytes.TrimSpace(b)) == 0 {
			return lease{}, errors.New("AppRole credentials unavailable")
		}
		login[name] = strings.TrimSpace(string(b))
	}
	var auth struct {
		Auth struct {
			Token string `json:"client_token"`
		}
	}
	if s.request(s.vault+"/v1/auth/approle/login", "", "", login, &auth) != nil || auth.Auth.Token == "" {
		return lease{}, errors.New("Vault login failed")
	}
	var kv struct{ Data struct{ Data identity } }
	if s.request(s.vault+"/v1/secret/data/lab/github-apps/"+s.role, "X-Vault-Token", auth.Auth.Token, nil, &kv) != nil {
		return lease{}, errors.New("Vault read failed")
	}
	id := kv.Data.Data
	for _, n := range []string{id.AppID, id.InstallationID} {
		if v, e := strconv.ParseUint(n, 10, 64); e != nil || v == 0 {
			return lease{}, errors.New("invalid App identifiers")
		}
	}
	jwt, err := sign(id, now)
	if err != nil {
		return lease{}, errors.New("App signing failed")
	}
	body := map[string]any{"permissions": p}
	// Only the collector can pass permissions() without an explicit scope.
	if len(s.repos) != 0 {
		body["repositories"] = s.repos
	}
	if s.request(s.github+"/app/installations/"+id.InstallationID+"/access_tokens", "Authorization", "Bearer "+jwt, body, &result) != nil ||
		!valid(result.lease, now.Add(early)) || result.Expires.After(now.Add(65*time.Minute)) {
		return lease{}, errors.New("installation token unavailable")
	}
	// Metadata read is implicit. Never publish an unexpectedly broader grant.
	if result.Permissions["metadata"] == "read" {
		delete(result.Permissions, "metadata")
	}
	if !maps.Equal(result.Permissions, p) {
		return lease{}, errors.New("unexpected installation permissions")
	}
	result.Role = s.role
	return result.lease, nil
}

func valid(l lease, at time.Time) bool {
	return l.Token != "" && !strings.ContainsAny(l.Token, " \r\n\t\x00") && l.Expires.After(at)
}

// Rename within a private directory. Consumers bind-mount the directory read-only.
func publish(dir string, l lease) error {
	f, err := os.CreateTemp(dir, ".next-")
	if err != nil {
		return err
	}
	defer os.Remove(f.Name())
	err = json.NewEncoder(f).Encode(l)
	closeErr := f.Close()
	if err != nil {
		return err
	}
	if closeErr != nil {
		return closeErr
	}
	return os.Rename(f.Name(), filepath.Join(dir, "installation.json"))
}

func privateRAM(dir string) bool {
	info, err := os.Lstat(dir)
	var fs syscall.Statfs_t
	return err == nil && info.IsDir() && info.Mode().Perm() == 0700 && syscall.Statfs(dir, &fs) == nil && fs.Type == 0x01021994 // TMPFS_MAGIC
}

func separateDirs(a, b string) bool {
	a, err := filepath.EvalSymlinks(a)
	if err != nil {
		return false
	}
	b, err = filepath.EvalSymlinks(b)
	if err != nil {
		return false
	}
	a, err = filepath.Abs(a)
	if err != nil {
		return false
	}
	b, err = filepath.Abs(b)
	if err != nil {
		return false
	}
	return !strings.HasPrefix(a+"/", b+"/") && !strings.HasPrefix(b+"/", a+"/")
}

func (s issuer) run() error {
	u, err := url.Parse(s.vault)
	if err != nil || u.Scheme != "https" || u.Hostname() == "" || u.User != nil || u.Path != "" || u.RawQuery != "" || u.Fragment != "" {
		return errors.New("expected Vault HTTPS origin")
	}
	if _, err := s.permissions(); err != nil {
		return err
	}
	if !privateRAM(s.dir) || !privateRAM(s.credentials) || !separateDirs(s.dir, s.credentials) {
		return errors.New("use separate private tmpfs directories")
	}
	return s.renew(time.Now, time.Sleep)
}

func (s issuer) renew(now func() time.Time, sleep func(time.Duration)) error {
	for {
		l, err := s.issue(now())
		if err != nil {
			fmt.Fprintln(os.Stderr, err)
			sleep(time.Minute)
			continue
		}
		if publish(s.dir, l) != nil {
			return errors.New("cannot publish lease")
		}
		sleep(l.Expires.Add(-early).Sub(now()))
	}
}
