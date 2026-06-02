package task

import (
	"context"
)

type ID string

type Task struct {
	ID    ID
	Goal  string
	State string
}

func (t *Task) Run(ctx context.Context, toolRegistry *Tools) error {
	func (t *Task) Run(...) error {
    t.State = "running"

    fmt.Printf(
        "[task:%s] %s\n",
        t.ID,
        t.Goal,
    )

    t.State = "done"

    return nil
}
}
