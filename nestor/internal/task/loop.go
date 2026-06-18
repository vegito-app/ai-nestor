package task

import (
	"context"
	"fmt"
	"strings"
	"sync"
	"sync/atomic"
	"time"
)

type Loop struct {
	counter          atomic.Uint64
	stop             func()
	tasks            chan *Task
	tools            *Tools
	runningTasks     map[string]*Task
	runningTasksLock sync.RWMutex
	completedTasks   map[string]*Task

	maxTasksConcurrentRun uint
}

func NewLoop(ctx context.Context, tools *Tools) *Loop {
	loopExited := make(chan struct{})
	ctx, cancel := context.WithCancel(ctx)
	maxTasksConcurrentRun := config.GetUint(maxTasksConcurrentRunConfig)
	t := &Loop{
		stop: func() {
			cancel()
			<-loopExited
		},
		tasks:                 make(chan *Task),
		runningTasks:          make(map[string]*Task),
		runningTasksLock:      sync.RWMutex{},
		completedTasks:        make(map[string]*Task),
		tools:                 tools,
		maxTasksConcurrentRun: maxTasksConcurrentRun,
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

func (l *Loop) addRunningTask(id string, task *Task) {
	l.runningTasksLock.Lock()
	defer l.runningTasksLock.Unlock()
	l.runningTasks[id] = task
}

func (l *Loop) removeRunningTask(id string) {
	l.runningTasksLock.Lock()
	defer l.runningTasksLock.Unlock()
	delete(l.runningTasks, id)
}

func (l *Loop) addCompletedTask(id string, task *Task) {
	l.runningTasksLock.Lock()
	defer l.runningTasksLock.Unlock()
	l.completedTasks[id] = task
}

func (l *Loop) Run(ctx context.Context, tools *Tools) {
	taskGroupSemaphore := make(chan struct{}, l.maxTasksConcurrentRun)
	defer close(taskGroupSemaphore)
	defer func() {
		for i := 0; i < len(taskGroupSemaphore); i++ {
			taskGroupSemaphore <- struct{}{}
		}
	}()
	for {
		select {
		case <-ctx.Done():
			return
		case t, ok := <-l.tasks:
			if !ok {
				return
			}
			taskGroupSemaphore <- struct{}{}
			go func(t *Task) {
				defer func() { <-taskGroupSemaphore }()
				l.addRunningTask(string(t.ID), t)
				if err := t.Run(ctx, l); err != nil {
					t.Logf("[task:%s] failed: %v", t.ID, err)
				}
				l.removeRunningTask(string(t.ID))
				l.addCompletedTask(string(t.ID), t)
			}(t)
		default:
			time.Sleep(1 * time.Second)
		}
	}
}

func (l *Loop) RunTask(name string, args map[string]string) (string, error) {
	tool, exists := l.tools.Get(name)
	if !exists {
		return "", fmt.Errorf("unknown tool: %s", name)
	}

	return tool.Run(args)
}

func (l *Loop) SubmitTask(goal string) (ID, error) {
	return l.SubmitTaskWithMaxIterations(goal, 20)
}

func (l *Loop) SubmitTaskWithMaxIterations(goal string, maxIterations int) (ID, error) {
	if maxIterations <= 0 {
		maxIterations = 20
	}

	id := ID(fmt.Sprintf("task-%d", l.counter.Load()))
	task := &Task{
		ID:            id,
		Goal:          goal,
		State:         "queued",
		MaxIterations: maxIterations,
		CreatedAt:     time.Now(),
		UpdatedAt:     time.Now(),
		Logs:          []string{},
		Events:        []Event{},
	}
	l.tasks <- task
	l.counter.Add(1)

	return id, nil
}
func (l *Loop) GetTask(id string) (Task, error) {
	l.runningTasksLock.RLock()
	defer l.runningTasksLock.RUnlock()

	if t, exists := l.runningTasks[id]; exists {
		return *t, nil
	}

	if t, exists := l.completedTasks[id]; exists {
		return *t, nil
	}

	return Task{}, fmt.Errorf("task not found: %s", id)
}
func (l *Loop) ListTasks() []Task {
	l.runningTasksLock.RLock()
	defer l.runningTasksLock.RUnlock()

	tasks := make([]Task, 0, len(l.runningTasks)+len(l.completedTasks))

	for _, t := range l.runningTasks {
		tasks = append(tasks, *t)
	}

	for _, t := range l.completedTasks {
		tasks = append(tasks, *t)
	}

	return tasks
}

func (l *Loop) ToolNames() []string {
	// Implementation for returning tool names
	return l.tools.Names()
}

func (l *Loop) GetRunningTasks() []Task {
	l.runningTasksLock.RLock()
	defer l.runningTasksLock.RUnlock()
	tasks := make([]Task, 0, len(l.runningTasks))
	for _, t := range l.runningTasks {
		tasks = append(tasks, *t)
	}
	return tasks
}

func (l *Loop) TaskEvents(id string) []Event {
	l.runningTasksLock.RLock()
	defer l.runningTasksLock.RUnlock()

	if t, exists := l.runningTasks[id]; exists {
		return append([]Event(nil), t.Events...)
	}

	if t, exists := l.completedTasks[id]; exists {
		return append([]Event(nil), t.Events...)
	}

	return nil
}

func (l *Loop) TaskLogs(id string) []string {
	l.runningTasksLock.RLock()
	defer l.runningTasksLock.RUnlock()

	if t, exists := l.runningTasks[id]; exists {
		return append([]string(nil), t.Logs...)
	}

	if t, exists := l.completedTasks[id]; exists {
		return append([]string(nil), t.Logs...)
	}

	return nil
}

func (l *Loop) RecordToolCall(taskID string, tool string, args map[string]string) {
	l.runningTasksLock.Lock()
	defer l.runningTasksLock.Unlock()

	if t, exists := l.runningTasks[taskID]; exists {
		t.ToolCall(tool, args)
	}
}

func (l *Loop) RecordToolResult(taskID string, tool string, output string, duration time.Duration) {
	l.runningTasksLock.Lock()
	defer l.runningTasksLock.Unlock()

	if t, exists := l.runningTasks[taskID]; exists {
		if len(output) > 4000 {
			output = output[:4000] + "..."
		}
		t.ToolResult(tool, output, duration)
	}
}

func IsRepeatedToolCall(history []string, tool string, args map[string]string) bool {
	current := fmt.Sprintf("%s:%v", tool, args)
	count := 0

	for i := len(history) - 1; i >= 0 && count < 3; i-- {
		if strings.Contains(history[i], current) {
			count++
		} else {
			break
		}
	}

	return count >= 3
}
