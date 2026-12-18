package mcpserver

import (
	"context"
	"errors"
	"fmt"
	"os"
	"os/exec"
	"path/filepath"
	"strings"
	"time"

	"github.com/modelcontextprotocol/go-sdk/mcp"
)

type repoInput struct {
	Repo string `json:"repo" jsonschema:"Checkout alias from runtime_status"`
}

func (cfg config) registerGit(s *mcp.Server) {
	for name, description := range map[string]string{
		"git_status": "Show branch and short status for a registered checkout.",
		"git_log":    "Show the last 20 commit subjects for a registered checkout.",
	} {
		mcp.AddTool(s, &mcp.Tool{Name: name, Description: description},
			func(ctx context.Context, _ *mcp.CallToolRequest, in repoInput) (*mcp.CallToolResult, any, error) {
				dir, ok := cfg.repos[in.Repo]
				if !ok {
					return nil, nil, errors.New("unknown repository; use runtime_status for available aliases")
				}
				return result(inspectGit(ctx, dir, name))
			})
	}
}

// Only the operator supplies paths. Never pass an agent argument to a shell
// or change the server's working directory across concurrent calls.
func inspectGit(ctx context.Context, dir, name string) (string, error) {
	if _, err := os.Stat(filepath.Join(dir, ".git")); err != nil {
		return "", errors.New("checkout unavailable or missing .git")
	}
	args := []string{"--no-pager", "--no-optional-locks", "-c", "core.fsmonitor=false", "-c", "core.hooksPath=/dev/null"}
	switch name {
	case "git_status":
		args = append(args, "status", "--short", "--branch", "--ignore-submodules=all")
	case "git_log":
		args = append(args, "log", "-20", "--format=%h %s", "--no-show-signature")
	default:
		return "", errors.New("unsupported Git operation")
	}
	ctx, cancel := context.WithTimeout(ctx, 10*time.Second)
	defer cancel()
	cmd := exec.CommandContext(ctx, "git", args...)
	cmd.Dir = dir
	cmd.Env = []string{"PATH=" + os.Getenv("PATH"), "GIT_CONFIG_NOSYSTEM=1", "GIT_CONFIG_GLOBAL=/dev/null", "GIT_TERMINAL_PROMPT=0", "GIT_NO_LAZY_FETCH=1", "GIT_ALLOW_PROTOCOL="}
	cmd.WaitDelay = time.Second
	var output limitedOutput
	cmd.Stdout = &output
	if err := cmd.Run(); err != nil {
		if ctx.Err() != nil {
			return "", ctx.Err()
		}
		return "", fmt.Errorf("%s failed: %w", name, err)
	}
	return output.String(), nil
}

type limitedOutput struct{ strings.Builder }

func (out *limitedOutput) Write(p []byte) (int, error) {
	const limit = 64 << 10
	if out.Len()+len(p) > limit {
		return 0, errors.New("Git output exceeds 64 KiB")
	}
	return out.Builder.Write(p)
}
