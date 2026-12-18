package mcpserver

import (
	"os"
	"path/filepath"
	"strings"
	"testing"
)

func TestSnapshot(t *testing.T) {
	p := filepath.Join(t.TempDir(), "capabilities.json")
	if _, err := readCapabilities(p); err == nil {
		t.Fatal("missing snapshot")
	}
	for _, input := range []string{`{"gpu":{"enabled":false}}`, "null", "{", `{"value":"` + strings.Repeat("x", 65536) + `"}`} {
		if err := os.WriteFile(p, []byte(input), 0600); err != nil {
			t.Fatal(err)
		}
		got, err := readCapabilities(p)
		if strings.Contains(input, "gpu") {
			if got != input || err != nil {
				t.Fatalf("%s %v", got, err)
			}
		} else if err == nil {
			t.Fatal("accepted invalid snapshot")
		}
	}
}

func TestRepoOptions(t *testing.T) {
	cfg := config{repos: map[string]string{}}
	if err := cfg.addRepo("dev=/a"); err != nil {
		t.Fatal(err)
	}
	for _, arg := range []string{"dev=/b", "other=relative", "=/a", "../other=/a", "missing"} {
		if cfg.addRepo(arg) == nil {
			t.Errorf("accepted %q", arg)
		}
	}
}
