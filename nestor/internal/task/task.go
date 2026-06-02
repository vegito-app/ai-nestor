package task

import (
	"context"
	"fmt"
)

type ID string

type Task struct {
	ID    ID
	Goal  string
	State string
}

func (t *Task) Run(ctx context.Context, toolRegistry *Tools) error {
	select {
	case <-ctx.Done():
		return ctx.Err()
	default:
	}

	t.State = "running"

	fmt.Printf("[task:%s] %s\n", t.ID, t.Goal)

	// Future agent loop:
	// 1. Ask Ollama
	// 2. Select tool
	// 3. Execute tool
	// 4. Feed observation back
	// 5. Repeat until done

	t.State = "done"
	return nil
}
