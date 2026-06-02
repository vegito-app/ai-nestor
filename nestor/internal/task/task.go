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
	return nil
}
