package main

import (
	"context"
	"os"
	"os/exec"
	"path/filepath"
	"slices"
	"strings"
	"testing"
	"time"

	"github.com/modelcontextprotocol/go-sdk/mcp"
)

// Launch the real subcommand in a child test process, with no test output on stdout.
func TestMCPProcess(t *testing.T) {
	if len(os.Args) < 3 || os.Args[2] != "--" {
		return
	}
	os.Args = append([]string{"ai-nestor", "mcp"}, os.Args[3:]...)
	main()
	os.Exit(0)
}

func startMCP(t *testing.T, args ...string) *mcp.ClientSession {
	t.Helper()
	ctx, cancel := context.WithTimeout(context.Background(), 20*time.Second)
	t.Cleanup(cancel)
	cmd := exec.CommandContext(ctx, os.Args[0], append([]string{"-test.run=^TestMCPProcess$", "--"}, args...)...)
	cmd.Stderr = os.Stderr
	client := mcp.NewClient(&mcp.Implementation{Name: "test", Version: "1"}, nil)
	session, err := client.Connect(ctx, &mcp.CommandTransport{Command: cmd}, nil)
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() {
		if err := session.Close(); err != nil {
			t.Error(err)
		}
	})
	return session
}

func TestMCPDefault(t *testing.T) {
	t.Setenv("LOCAL_WORKSPACE", "/workspaces/example")
	s := startMCP(t)
	list, err := s.ListTools(t.Context(), nil)
	if err != nil {
		t.Fatal(err)
	}
	var names []string
	for _, tool := range list.Tools {
		names = append(names, tool.Name)
	}
	slices.Sort(names)
	if !slices.Equal(names, []string{"capabilities_list", "project_root", "runtime_status"}) {
		t.Fatal(names)
	}
	for name, want := range map[string]string{"project_root": "/workspaces/example", "runtime_status": `"repositories":[]`} {
		r, err := s.CallTool(t.Context(), &mcp.CallToolParams{Name: name})
		if err != nil || r.IsError || !strings.Contains(r.Content[0].(*mcp.TextContent).Text, want) {
			t.Fatalf("%s: %v %v", name, r, err)
		}
	}
	if _, err := s.CallTool(t.Context(), &mcp.CallToolParams{Name: "run_cmd"}); err == nil {
		t.Fatal("unexpected shell tool")
	}
}

func TestMCPRepositories(t *testing.T) {
	if _, err := exec.LookPath("git"); err != nil {
		t.Skip("requires git")
	}
	var args []string
	for _, alias := range []string{"first", "second"} {
		dir := t.TempDir()
		cmd := exec.Command("git", "init", "-q", dir)
		if out, err := cmd.CombinedOutput(); err != nil {
			t.Fatalf("%v: %s", err, out)
		}
		if err := os.WriteFile(filepath.Join(dir, alias), nil, 0600); err != nil {
			t.Fatal(err)
		}
		args = append(args, "--repo", alias+"="+dir)
	}
	s := startMCP(t, args...)
	for _, alias := range []string{"first", "second", "../unknown"} {
		r, err := s.CallTool(t.Context(), &mcp.CallToolParams{Name: "git_status", Arguments: map[string]string{"repo": alias}})
		if err != nil {
			t.Fatal(err)
		}
		if alias == "../unknown" {
			if !r.IsError {
				t.Fatal("accepted arbitrary path")
			}
			continue
		}
		if r.IsError || !strings.Contains(r.Content[0].(*mcp.TextContent).Text, "?? "+alias) {
			t.Fatalf("%s: %v", alias, r.Content)
		}
	}
}
