package main

import (
	"bufio"
	"fmt"
	"os"
	"os/exec"
	"path/filepath"
	"regexp"
	"sort"
	"strings"
	"sync"

	"github.com/vegito-app/ai-nestor/nestor/internal/task"
)

var (
	makeTargetsMu    sync.Mutex
	makeTargetsCache []string
	makeTargetsErr   error
	makeTargetRegexp = regexp.MustCompile(`^([A-Za-z0-9_.%/@+~=-][A-Za-z0-9_.%/@+~=-]*):([^=]|$)`)
)

var makeTools = []task.Tool{
	ToolFunc{
		name: "make",
		run: func(args map[string]string) (string, error) {
			target := args["target"]
			if target == "" {
				return runCmd("make")
			}
			return runCmd("make " + target)
		},
	},
	ToolFunc{
		name: "make_complete",
		run: func(args map[string]string) (string, error) {
			prefix := args["prefix"]

			targets, err := loadMakeTargets()
			if err != nil {
				return "", err
			}

			var matches []string
			for _, target := range targets {
				if strings.HasPrefix(target, prefix) {
					matches = append(matches, target)
				}
			}

			if len(matches) == 0 {
				return fmt.Sprintf("No make targets found for prefix %q", prefix), nil
			}

			return strings.Join(matches, "\n"), nil
		},
	},
	ToolFunc{
		name: "make_target_info",
		run: func(args map[string]string) (string, error) {
			target := args["target"]
			if target == "" {
				return "", fmt.Errorf("missing target")
			}

			return findMakeTargetInfo(target)
		},
	},
}

func loadMakeTargets() ([]string, error) {
	makeTargetsMu.Lock()
	defer makeTargetsMu.Unlock()

	if makeTargetsCache != nil || makeTargetsErr != nil {
		return makeTargetsCache, makeTargetsErr
	}

	cmd := exec.Command("make", "-qp")
	output, err := cmd.CombinedOutput()
	if err != nil {
		makeTargetsErr = fmt.Errorf("make -qp failed: %w\n%s", err, strings.TrimSpace(string(output)))
		return nil, makeTargetsErr
	}

	seen := map[string]bool{}
	scanner := bufio.NewScanner(strings.NewReader(string(output)))
	for scanner.Scan() {
		line := scanner.Text()
		match := makeTargetRegexp.FindStringSubmatch(line)
		if len(match) < 2 {
			continue
		}

		target := strings.TrimSpace(match[1])
		if target == "" || strings.Contains(target, "%") || strings.HasPrefix(target, ".") {
			continue
		}

		seen[target] = true
	}

	if err := scanner.Err(); err != nil {
		makeTargetsErr = err
		return nil, makeTargetsErr
	}

	makeTargetsCache = make([]string, 0, len(seen))
	for target := range seen {
		makeTargetsCache = append(makeTargetsCache, target)
	}
	sort.Strings(makeTargetsCache)

	return makeTargetsCache, nil
}

func findMakeTargetInfo(target string) (string, error) {
	files, err := filepath.Glob("*.mk")
	if err != nil {
		return "", err
	}

	if _, err := os.Stat("Makefile"); err == nil {
		files = append([]string{"Makefile"}, files...)
	}

	needle := target + ":"
	var blocks []string

	for _, file := range files {
		content, err := os.ReadFile(file)
		if err != nil {
			continue
		}

		lines := strings.Split(string(content), "\n")
		for i, line := range lines {
			trimmed := strings.TrimSpace(line)
			if !strings.HasPrefix(trimmed, needle) {
				continue
			}

			start := i - 3
			if start < 0 {
				start = 0
			}

			end := i + 12
			if end > len(lines) {
				end = len(lines)
			}

			blocks = append(blocks, fmt.Sprintf("# %s:%d\n%s", file, i+1, strings.Join(lines[start:end], "\n")))
		}
	}

	if len(blocks) == 0 {
		return fmt.Sprintf("No definition found for make target %q", target), nil
	}

	return strings.Join(blocks, "\n\n---\n\n"), nil
}
