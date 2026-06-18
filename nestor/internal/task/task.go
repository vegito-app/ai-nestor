package task

import (
	"context"
	"fmt"
	"time"

	"github.com/vegito-app/ai-nestor/nestor/internal/agent"
)

type ID string

type Task struct {
	ID            ID
	Goal          string
	MaxIterations int
	State         string

	Result string
	Error  string

	CreatedAt time.Time
	UpdatedAt time.Time

	Logs []string

	Events []Event
}

func (t *Task) Run(ctx context.Context, toolRegistry agent.ToolRunner) error {
	select {
	case <-ctx.Done():
		return ctx.Err()
	default:
	}

	t.State = "running"

	t.Logf("[task:%s] goal=%s", t.ID, t.Goal)

	t.Logf("[task:%s] starting agent loop", t.ID)
	t.Logf("[task:%s] max_iterations=%d", t.ID, t.MaxIterations)
	agentRunner := agent.NewWithMaxIterations(toolRegistry, t.MaxIterations)

	agentRunner.OnToolCall = func(tool string, args map[string]string) {
		t.ToolCall(tool, args)
	}

	agentRunner.OnToolResult = func(tool string, output string, duration time.Duration) {
		t.ToolResult(tool, output, duration)
	}

	result, err := agentRunner.RunGoal(ctx, t.Goal)
	t.Logf("[task:%s] agent returned", t.ID)
	if err != nil {
		t.Error = err.Error()
		t.UpdatedAt = time.Now()
		t.State = "failed"
		t.Logf("[task:%s] failed: %v", t.ID, err)
		return err
	}

	t.Logf("[task:%s] result=%s", t.ID, result)

	t.Result = result
	t.Error = ""
	t.UpdatedAt = time.Now()
	t.State = "done"
	return nil
}

func (t *Task) Logf(format string, args ...any) {
	msg := fmt.Sprintf(format, args...)
	t.Logs = append(t.Logs, msg)
	t.Events = append(t.Events, Event{
		Time: time.Now(),
		Type: "log",
		Data: msg,
	})
	fmt.Println(msg)
}

func (t *Task) ToolCall(tool string, args map[string]string) {
	msg := fmt.Sprintf("[tool:%s] args=%v", tool, args)
	t.Logs = append(t.Logs, msg)
	t.Events = append(t.Events, Event{
		Time:  time.Now(),
		Type:  "tool_call",
		Tool:  tool,
		Input: fmt.Sprintf("%v", args),
		Data:  msg,
	})
	fmt.Println(msg)
}

func (t *Task) ToolResult(tool string, output string, duration time.Duration) {
	msg := fmt.Sprintf("[tool:%s] completed", tool)
	t.Logs = append(t.Logs, msg)
	t.Events = append(t.Events, Event{
		Time:     time.Now(),
		Type:     "tool_result",
		Tool:     tool,
		Output:   output,
		Duration: duration,
		Data:     msg,
	})
	fmt.Println(msg)
}
