package http

import (
	"fmt"
	"net/http"

	nestorhttp "github.com/vegito-app/ai-nestor/nestor/http"
	"github.com/vegito-app/ai-nestor/nestor/internal/task"
)

type TaskHandle interface {
	SubmitTask(goal string) (task.ID, error)
	GetTask(id string) (task.Task, error)
	ListTasks() []task.Task
}

func StartAPI(t TaskHandle) error {
	mux := http.NewServeMux()

	mux.HandleFunc("GET /health", func(w http.ResponseWriter, r *http.Request) {
		fmt.Fprintln(w, "ok")
	})

	mux.HandleFunc("GET /", func(w http.ResponseWriter, r *http.Request) {
		fmt.Fprintln(w, "Nestor API")
	})

	// TODO: add endpoints for:
	// 	POST /agent/run
	// GET  /agent/tasks
	// GET  /agent/tasks/{id}
	return nestorhttp.ListenAndServe(":9090", mux)
}
