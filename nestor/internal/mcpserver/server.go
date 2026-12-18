// Package mcpserver exposes a small, explicit subset of workstation capabilities.
// Standard output belongs exclusively to the MCP transport.
package mcpserver

import (
	"context"
	"encoding/json"
	"errors"
	"flag"
	"fmt"
	"io"
	"maps"
	"os"
	"path/filepath"
	"slices"
	"strings"

	"github.com/modelcontextprotocol/go-sdk/mcp"
	"github.com/vegito-app/ai-nestor/nestor/internal/task"
)

type config struct {
	repos        map[string]string
	capabilities string
}

func Run(ctx context.Context, registry *task.Tools, args []string) error {
	cfg := config{repos: make(map[string]string), capabilities: "/tmp/nestor-capabilities.json"}
	flags := flag.NewFlagSet("ai-nestor mcp", flag.ContinueOnError)
	flags.Func("repo", "trusted checkout name=/absolute/path (repeatable)", cfg.addRepo)
	if err := flags.Parse(args); err != nil {
		if errors.Is(err, flag.ErrHelp) {
			return nil
		}
		return err
	}
	if flags.NArg() != 0 {
		return fmt.Errorf("unexpected argument: %s", flags.Arg(0))
	}
	server, err := newServer(registry, cfg)
	if err != nil {
		return err
	}
	return server.Run(ctx, &mcp.StdioTransport{})
}

func (cfg config) addRepo(value string) error {
	name, path, ok := strings.Cut(value, "=")
	if !ok || !filepath.IsAbs(path) || name == "" || strings.ContainsAny(name, "/\\ \t\r\n") || name == "." || name == ".." {
		return errors.New("expected name=/absolute/path")
	}
	if _, exists := cfg.repos[name]; exists {
		return fmt.Errorf("duplicate repo %q", name)
	}
	cfg.repos[name] = filepath.Clean(path)
	return nil
}

func newServer(registry *task.Tools, cfg config) (*mcp.Server, error) {
	s := mcp.NewServer(&mcp.Implementation{Name: "ai-nestor", Version: "0.1.0"}, nil)

	// Never publish the registry wholesale: it includes shell and write operations.
	root, ok := registry.Get("project_root")
	if !ok {
		return nil, errors.New("missing project_root tool")
	}
	mcp.AddTool(s, &mcp.Tool{Name: "project_root", Description: "Return LOCAL_WORKSPACE or the server working directory."},
		func(ctx context.Context, _ *mcp.CallToolRequest, _ struct{}) (*mcp.CallToolResult, any, error) {
			return result(root.Run(nil))
		})
	mcp.AddTool(s, &mcp.Tool{Name: "capabilities_list", Description: "Read the container capability snapshot produced at startup."},
		func(context.Context, *mcp.CallToolRequest, struct{}) (*mcp.CallToolResult, any, error) {
			return result(readCapabilities(cfg.capabilities))
		})
	mcp.AddTool(s, &mcp.Tool{Name: "runtime_status", Description: "List configured repository aliases and local startup markers. Markers are not live probes."},
		func(context.Context, *mcp.CallToolRequest, struct{}) (*mcp.CallToolResult, status, error) {
			repos := slices.AppendSeq([]string{}, maps.Keys(cfg.repos))
			slices.Sort(repos)
			return nil, status{
				Repositories: repos,
				AgentReady:   marker(".nestor-agent-ready"),
				DesktopReady: marker(".xdisplay-ready"),
				DockerReady:  marker(".dockerd-ready"),
			}, nil
		})
	if len(cfg.repos) > 0 {
		cfg.registerGit(s)
	}
	return s, nil
}

type status struct {
	Repositories []string `json:"repositories"`
	AgentReady   bool     `json:"agent_ready"`
	DesktopReady bool     `json:"desktop_ready"`
	DockerReady  bool     `json:"docker_ready"`
}

func marker(name string) bool {
	info, err := os.Stat(filepath.Join("/tmp", name))
	return err == nil && info.Mode().IsRegular()
}

func result(value string, err error) (*mcp.CallToolResult, any, error) {
	if err != nil {
		return nil, nil, err
	}
	return &mcp.CallToolResult{Content: []mcp.Content{&mcp.TextContent{Text: value}}}, nil, nil
}

func readCapabilities(path string) (string, error) {
	info, err := os.Lstat(path)
	if err != nil || !info.Mode().IsRegular() {
		return "", errors.New("capability snapshot unavailable; run nestor-container-capabilities-detect.sh inside Nestor")
	}
	f, err := os.Open(path)
	if err != nil {
		return "", err
	}
	defer f.Close()
	const maxSize = 64 << 10
	data, err := io.ReadAll(io.LimitReader(f, maxSize+1))
	if err != nil {
		return "", err
	}
	var obj map[string]json.RawMessage
	if len(data) > maxSize || json.Unmarshal(data, &obj) != nil || obj == nil {
		return "", errors.New("invalid capability snapshot")
	}
	return string(data), nil
}
