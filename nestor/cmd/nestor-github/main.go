package main

import (
	"bufio"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"net/http"
	"os"
	"os/exec"
	"strconv"
	"strings"
	"time"
)

const tokenPath = "/run/ai-nestor-github/installation.json"

func readLease(path string) (lease, error) {
	var l lease
	b, err := privateFile(path)
	if err != nil || json.Unmarshal(b, &l) != nil || l.Role != developer || !valid(l, time.Now().Add(30*time.Second)) || l.Expires.After(time.Now().Add(65*time.Minute)) {
		return lease{}, errors.New("developer credential unavailable or expired")
	}
	return l, nil
}

func credential(action, path string, in io.Reader, out io.Writer) error {
	if action == "store" || action == "erase" {
		_, err := io.Copy(io.Discard, in)
		return err
	}
	if action != "get" {
		return errors.New("invalid helper operation")
	}
	fields := map[string]string{}
	scanner := bufio.NewScanner(in)
	for scanner.Scan() {
		if scanner.Text() == "" {
			break
		}
		k, v, ok := strings.Cut(scanner.Text(), "=")
		if !ok {
			return errors.New("invalid credential input")
		}
		fields[k] = v
	}
	if scanner.Err() != nil || fields["protocol"] != "https" || fields["host"] != "github.com" ||
		strings.TrimSuffix(fields["path"], ".git") != "vegito-app/"+project ||
		(fields["username"] != "" && fields["username"] != "x-access-token") {
		return nil
	}
	l, err := readLease(path)
	if err != nil {
		return err
	}
	_, err = fmt.Fprintf(out, "username=x-access-token\npassword=%s\n\n", l.Token)
	return err
}

// Allow only noninteractive PR and CI commands. No auth, aliases, extensions,
// custom API hosts, debug logging or inherited configuration.
func gh(args []string, path, bin string) error {
	if len(args) < 2 {
		return errors.New("expected pr list/view/create or run list/view")
	}
	invalid := errors.New("unsupported gh arguments")
	switch args[0] + " " + args[1] {
	case "pr list", "run list":
		if len(args) != 2 {
			return invalid
		}
	case "pr view", "run view":
		if len(args) != 3 {
			return invalid
		}
		if id, err := strconv.ParseUint(args[2], 10, 64); err != nil || id == 0 {
			return invalid
		}
	case "pr create":
		// An explicit head prevents gh from pushing via another credential chain.
		if len(args) != 10 || args[2] != "--base" || args[3] != "main" || args[4] != "--head" || args[6] != "--title" || args[8] != "--body" {
			return invalid
		}
		for _, v := range []string{args[5], args[7], args[9]} {
			if v == "" || strings.HasPrefix(v, "-") {
				return invalid
			}
		}
	default:
		return invalid
	}
	l, err := readLease(path)
	if err != nil {
		return err
	}
	dir, err := os.MkdirTemp("", "nestor-gh-")
	if err != nil {
		return errors.New("gh configuration unavailable")
	}
	defer os.RemoveAll(dir)
	cmd := exec.Command(bin, append([]string{args[0], args[1], "--repo", "vegito-app/" + project}, args[2:]...)...)
	cmd.Env = []string{"PATH=/usr/bin:/bin", "HOME=" + dir, "GH_CONFIG_DIR=" + dir, "GH_HOST=github.com", "GH_PROMPT_DISABLED=1", "GH_NO_UPDATE_NOTIFIER=1", "GH_PAGER=cat", "GH_TOKEN=" + l.Token}
	cmd.Stdout = os.Stdout
	cmd.Stderr = os.Stderr
	cmd.Stdin = os.Stdin
	return cmd.Run()
}

func run(args []string) error {
	if len(args) >= 1 {
		switch args[0] {
		case "issue":
			if len(args) >= 4 {
				s := issuer{role: args[1], credentials: args[2], dir: args[3], repos: args[4:], vault: os.Getenv("VAULT_ADDR"), github: "https://api.github.com",
					client: &http.Client{Timeout: 15 * time.Second, Transport: &http.Transport{}, CheckRedirect: func(*http.Request, []*http.Request) error { return http.ErrUseLastResponse }}}
				return s.run()
			}
		case "credential":
			if len(args) == 2 {
				if st, e := os.Stdout.Stat(); args[1] == "get" && (e != nil || st.Mode()&os.ModeNamedPipe == 0) {
					return errors.New("credential output requires a Git pipe")
				}
				return credential(args[1], tokenPath, os.Stdin, os.Stdout)
			}
		case "gh":
			return gh(args[1:], tokenPath, "/usr/bin/gh")
		}
	}
	return errors.New("usage: nestor-github issue ROLE INPUT_DIR OUTPUT_DIR [REPO...] | credential get/store/erase | gh pr/run ...")
}

func main() {
	if err := run(os.Args[1:]); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
}
