package http

import (
	"context"
	"encoding/json"
	"fmt"
	"net/http"
	"os"
	"time"

	"github.com/vegito-app/ai-nestor/nestor/internal/task"
	vegitohttp "github.com/vegito-app/go/http"
)

type TaskHandle interface {
	SubmitTask(goal string) (task.ID, error)
	SubmitTaskWithMaxIterations(goal string, maxIterations int) (task.ID, error)
	GetTask(id string) (task.Task, error)
	ListTasks() []task.Task
	TaskEvents(id string) []task.Event
	TaskLogs(id string) []string
	RecordToolCall(taskID string, tool string, args map[string]string)
	RecordToolResult(taskID string, tool string, output string, duration time.Duration)
}

type RunRequest struct {
	Goal          string `json:"goal"`
	MaxIterations int    `json:"max_iterations,omitempty"`
}

func StartAPI(t TaskHandle) error {
	mux := http.NewServeMux()

	mux.HandleFunc("GET /health", func(w http.ResponseWriter, r *http.Request) {
		fmt.Fprintln(w, "ok")
	})

	mux.HandleFunc("GET /", func(w http.ResponseWriter, r *http.Request) {
		fmt.Fprintln(w, "Nestor API")
	})

	mux.HandleFunc("POST /agent/run", func(w http.ResponseWriter, r *http.Request) {
		var req RunRequest

		if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
			http.Error(w, err.Error(), http.StatusBadRequest)
			return
		}

		id, err := t.SubmitTaskWithMaxIterations(req.Goal, req.MaxIterations)
		if err != nil {
			http.Error(w, err.Error(), http.StatusInternalServerError)
			return
		}

		_ = json.NewEncoder(w).Encode(map[string]any{
			"task_id": id,
			"status":  "queued",
		})
	})

	mux.HandleFunc("GET /agent/tasks", func(w http.ResponseWriter, r *http.Request) {
		_ = json.NewEncoder(w).Encode(t.ListTasks())
	})

	mux.HandleFunc("GET /agent/tasks/{id}", func(w http.ResponseWriter, r *http.Request) {
		id := r.PathValue("id")
		task, err := t.GetTask(id)
		if err != nil {
			http.Error(w, err.Error(), http.StatusNotFound)
			return
		}
		_ = json.NewEncoder(w).Encode(task)
	})

	mux.HandleFunc("GET /agent/tasks/{id}/logs", func(w http.ResponseWriter, r *http.Request) {
		id := r.PathValue("id")
		_ = json.NewEncoder(w).Encode(t.TaskLogs(id))
	})
	mux.HandleFunc("GET /agent/tasks/{id}/events", func(w http.ResponseWriter, r *http.Request) {
		id := r.PathValue("id")
		_ = json.NewEncoder(w).Encode(t.TaskEvents(id))
	})
	port := os.Getenv("PORT")
	if port == "" {
		port = "9090"
	}
	fmt.Printf("Starting server on port %s...\n", port)
	return vegitohttp.ListenAndServe(context.Background(), ":"+port, mux)
}
