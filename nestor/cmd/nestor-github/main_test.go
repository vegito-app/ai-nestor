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
	"fmt"
	"io"
	"net/http"
	"net/http/httptest"
	"os"
	"os/exec"
	"path/filepath"
	"reflect"
	"strings"
	"testing"
	"time"
)

func checkJWT(t *testing.T, header string, pub *rsa.PublicKey, now time.Time) {
	t.Helper()
	fields := strings.Split(strings.TrimPrefix(header, "Bearer "), ".")
	if !strings.HasPrefix(header, "Bearer ") || len(fields) != 3 {
		t.Error("expected JWT")
		return
	}
	decode := func(v string) []byte {
		b, e := base64.RawURLEncoding.DecodeString(v)
		if e != nil {
			t.Error("invalid base64")
		}
		return b
	}
	h := sha256.Sum256([]byte(fields[0] + "." + fields[1]))
	if rsa.VerifyPKCS1v15(pub, crypto.SHA256, h[:], decode(fields[2])) != nil || !bytes.Contains(decode(fields[0]), []byte("RS256")) {
		t.Error("bad signature")
	}
	var claims struct {
		Iss      string
		Iat, Exp int64
	}
	if json.Unmarshal(decode(fields[1]), &claims) != nil || claims.Iss != "123" || claims.Iat != now.Unix()-60 || claims.Exp != now.Unix()+540 {
		t.Error("bad claims")
	}
}

func TestIssue(t *testing.T) {
	key, err := rsa.GenerateKey(rand.Reader, 2048)
	if err != nil {
		t.Fatal(err)
	}
	private := pem.EncodeToMemory(&pem.Block{Type: "RSA PRIVATE KEY", Bytes: x509.MarshalPKCS1PrivateKey(key)})
	for _, tc := range []struct {
		role  string
		repos []string
	}{
		{developer, []string{project}}, {collector, []string{"metrics"}}, {collector, nil},
	} {
		role := tc.role
		t.Run(role, func(t *testing.T) {
			now := time.Now().UTC().Truncate(time.Second)
			s := issuer{role: role, credentials: t.TempDir(), dir: t.TempDir(), repos: tc.repos}
			for _, name := range []string{"role_id", "secret_id"} {
				if err := os.WriteFile(filepath.Join(s.credentials, name), []byte("mock-"+name), 0600); err != nil {
					t.Fatal(err)
				}
			}
			extra := false
			api := httptest.NewTLSServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
				if r.URL.Path != "/v1/secret/data/lab/github-apps/"+role && r.Header.Get("X-Vault-Token") != "" {
					t.Error("Vault credential crossed boundary")
				}
				if strings.HasPrefix(r.URL.Path, "/v1/") && r.Header.Get("Authorization") != "" {
					t.Error("JWT crossed boundary")
				}
				switch r.Method + " " + r.URL.Path {
				case "POST /v1/auth/approle/login":
					var in map[string]string
					if json.NewDecoder(r.Body).Decode(&in) != nil || in["secret_id"] != "mock-secret_id" || in["role_id"] != "mock-role_id" {
						t.Error("wrong login")
					}
					io.WriteString(w, `{"auth":{"client_token":"fake-vault"}}`)
				case "GET /v1/secret/data/lab/github-apps/" + role:
					if r.Header.Get("X-Vault-Token") != "fake-vault" {
						t.Error("wrong Vault token")
					}
					json.NewEncoder(w).Encode(map[string]any{"data": map[string]any{"data": identity{"123", "456", string(private)}}})
				case "POST /app/installations/456/access_tokens":
					checkJWT(t, r.Header.Get("Authorization"), &key.PublicKey, now)
					var in struct {
						Repositories json.RawMessage
						Permissions  map[string]string
					}
					want := map[string]string{"actions": "read", "contents": "read"}
					if role == developer {
						want = map[string]string{"actions": "read", "checks": "read", "contents": "write", "pull_requests": "write"}
					}
					var expectedRepos []byte
					if tc.repos != nil {
						expectedRepos, _ = json.Marshal(tc.repos)
					}
					if json.NewDecoder(r.Body).Decode(&in) != nil || !reflect.DeepEqual([]byte(in.Repositories), expectedRepos) || !reflect.DeepEqual(in.Permissions, want) {
						t.Error("wrong scope")
					}
					w.WriteHeader(201)
					want["metadata"] = "read"
					if extra {
						want["workflows"] = "write"
						if role == collector {
							want["contents"] = "write"
							delete(want, "workflows")
						}
					}
					json.NewEncoder(w).Encode(map[string]any{"token": "fake-installation", "expires_at": now.Add(time.Hour), "permissions": want})
				default:
					t.Error("unexpected request")
					w.WriteHeader(400)
				}
			}))
			defer api.Close()
			s.vault = api.URL
			s.github = api.URL
			s.client = api.Client()
			l, err := s.issue(now)
			if err != nil || l.Token != "fake-installation" || !l.Expires.Equal(now.Add(time.Hour)) {
				t.Fatal("issue failed", err)
			}
			// Exercise a scheduled renewal without waiting or contacting GitHub.
			events := 0
			err = s.renew(func() time.Time { return now }, func(delay time.Duration) {
				events++
				if delay != 55*time.Minute {
					t.Fatal("unexpected renewal time")
				}
				var got lease
				data, e := privateFile(filepath.Join(s.dir, "installation.json"))
				if e != nil || json.Unmarshal(data, &got) != nil || got.Role != role || !got.Expires.Equal(now.Add(time.Hour)) {
					t.Fatal("bad published lease")
				}
				now = now.Add(delay)
				if events == 2 {
					if e := os.Rename(s.dir, s.dir+"-moved"); e != nil {
						t.Fatal(e)
					}
				}
			})
			if err == nil || events != 2 {
				t.Fatal("renewal did not stop on publish failure")
			}
			extra = true
			if _, e := s.issue(now); e == nil {
				t.Fatal("unexpected write grant accepted")
			}

			s.client.Transport = roundTrip(func(r *http.Request) (*http.Response, error) {
				return nil, fmt.Errorf("private response must not be logged")
			})
			if _, err = s.issue(now); err == nil || strings.Contains(err.Error(), "private response") {
				t.Fatal("unredacted error")
			}
		})
	}
}

type roundTrip func(*http.Request) (*http.Response, error)

func (f roundTrip) RoundTrip(r *http.Request) (*http.Response, error) { return f(r) }

func TestConsumer(t *testing.T) {
	dir := t.TempDir()
	file := filepath.Join(dir, "installation.json")
	put := func(token string, ttl time.Duration) {
		if err := publish(dir, lease{developer, token, time.Now().Add(ttl)}); err != nil {
			t.Fatal(err)
		}
	}
	put("first", time.Hour)
	info, err := os.Stat(file)
	if err != nil || info.Mode().Perm() != 0600 {
		t.Fatal("unsafe mode")
	}
	good := "protocol=https\nhost=github.com\npath=vegito-app/production-lab.git\n\n"
	var out bytes.Buffer
	for _, bad := range []string{strings.Replace(good, "https", "http", 1), strings.Replace(good, "github.com", "github.com.evil", 1), strings.Replace(good, project, "other", 1), "protocol=https\nhost=github.com\n"} {
		if credential("get", file, strings.NewReader(bad), &out) != nil || out.Len() != 0 {
			t.Fatal("out of scope")
		}
	}
	for _, action := range []string{"store", "erase"} {
		if credential(action, file, strings.NewReader(good), &out) != nil || out.Len() != 0 {
			t.Fatal("unexpected persistence")
		}
	}
	for _, value := range []string{"first", "replacement"} {
		put(value, time.Hour)
		if credential("get", file, strings.NewReader(good), &out) != nil || out.String() != "username=x-access-token\npassword="+value+"\n\n" {
			t.Fatal("git helper failed")
		}
		out.Reset()
	}
	t.Setenv("GH_DEBUG", "api")
	t.Setenv("GITHUB_TOKEN", "ambient")
	bin := filepath.Join(dir, "gh")
	if err := os.WriteFile(bin, []byte(`#!/bin/sh
test "$GH_TOKEN" = replacement && test -z "$GH_DEBUG$GITHUB_TOKEN" && test "$*" = "pr list --repo vegito-app/production-lab"
`), 0700); err != nil {
		t.Fatal(err)
	}
	if err := gh([]string{"pr", "list"}, file, bin); err != nil {
		t.Fatal(err)
	}
	for _, args := range [][]string{{"auth", "token"}, {"pr", "view", "--web"}, {"pr", "list", "-R", "other"}, {"pr", "create"}} {
		if gh(args, file, "/bin/true") == nil {
			t.Error("unsafe gh command")
		}
	}
	put("expired", -time.Minute)
	if credential("get", file, strings.NewReader(good), &out) == nil || out.Len() != 0 {
		t.Fatal("expired credential returned")
	}
	put("test", time.Hour)
	if err := os.Chmod(file, 0644); err != nil {
		t.Fatal(err)
	}
	if _, err := readLease(file); err == nil {
		t.Fatal("public credential accepted")
	}
}

func TestScope(t *testing.T) {
	for _, s := range []issuer{{role: developer, repos: []string{"other"}}, {role: developer}, {role: collector, repos: []string{"*"}}, {role: "other"}} {
		if _, err := s.permissions(); err == nil {
			t.Fatal("unsafe scope")
		}
	}
	dir := t.TempDir()
	if separateDirs(dir, dir) || separateDirs(dir, filepath.Dir(dir)) {
		t.Fatal("input and output overlap")
	}
}

// Re-enter the test executable as a helper, without real credentials or network.
func TestGitProtocol(t *testing.T) {
	if path := os.Getenv("NESTOR_MOCK_HELPER"); path != "" {
		if credential("get", path, os.Stdin, os.Stdout) != nil {
			os.Exit(1)
		}
		os.Exit(0)
	}
	git, err := exec.LookPath("git")
	if err != nil {
		t.Fatal(err)
	}
	exe, err := os.Executable()
	if err != nil {
		t.Fatal(err)
	}
	dir := t.TempDir()
	if err := publish(dir, lease{developer, "fixture", time.Now().Add(time.Hour)}); err != nil {
		t.Fatal(err)
	}
	for _, host := range []string{"github.com", "other.invalid"} {
		cmd := exec.Command(git, "-c", "credential.helper=", "-c", "credential.useHttpPath=true", "-c", `credential.helper=!"$TEST_BIN" -test.run=^TestGitProtocol$ --`, "credential", "fill")
		cmd.Dir = dir
		cmd.Env = []string{"PATH=/usr/bin:/bin", "GIT_CONFIG_NOSYSTEM=1", "GIT_CONFIG_GLOBAL=/dev/null", "GIT_TERMINAL_PROMPT=0", "HOME=" + dir, "TEST_BIN=" + exe, "NESTOR_MOCK_HELPER=" + filepath.Join(dir, "installation.json")}
		cmd.Stdin = strings.NewReader("url=https://" + host + "/vegito-app/production-lab.git\n\n")
		out, err := cmd.Output()
		if host == "github.com" {
			if err != nil || !bytes.Contains(out, []byte("username=x-access-token\npassword=fixture\n")) {
				t.Fatal("Git did not accept the helper", err)
			}
		} else if err == nil || len(out) > 0 {
			t.Fatal("Git accepted another host")
		}
	}
}
