package task

import (
	"context"
	"time"
)

type Loop struct {
	stop         func()
	tasks        chan Task
	runningTasks map[string]Task
}

func NewLoop(ctx context.Context, tools *Tools) *Loop {
	loopExited := make(chan struct{})
	ctx, cancel := context.WithCancel(ctx)
	t := &Loop{
		stop: func() {
			cancel()
			<-loopExited
		},
		tasks:        make(chan Task),
		runningTasks: make(map[string]Task),
	}
	go func() {
		defer close(loopExited)
		t.Run(ctx, tools)
	}()
	return t
}

func (l *Loop) Stop() {
	if l.stop != nil {
		l.stop()
		l.stop = nil
	}
}

func (l *Loop) Run(ctx context.Context, tools *Tools) {
	for {
		select {
		case <-ctx.Done():
			return
		case t := <-l.tasks:
			l.runningTasks[string(t.ID)] = t
			t.Run(ctx, tools)
			delete(l.runningTasks, string(t.ID))
		default:
			time.Sleep(1 * time.Second)
		}
	}
}

func (l *Loop) RunTask(name string, args map[string]string) (string, error) {
	l.tasks <- Task{}
	// Implementation for running a task
	return "", nil
}

func (l *Loop) SubmitTask(goal string) (ID, error) {
	return ID(""), nil
}
func (l *Loop) GetTask(id string) (Task, error) {
	if t, exists := l.runningTasks[id]; exists {
		return t, nil
	}
	// Implementation for submitting a task
	return Task{}, nil
}
func (l *Loop) ListTasks() []Task {
	tasks := make([]Task, 0, len(l.runningTasks))
	for _, t := range l.runningTasks {
		tasks = append(tasks, t)
	}
	return tasks
}
