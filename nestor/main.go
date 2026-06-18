package main

import (
	"context"
	"os"

	"github.com/vegito-app/ai-nestor/nestor/internal/cli"
	"github.com/vegito-app/ai-nestor/nestor/internal/http"
	"github.com/vegito-app/ai-nestor/nestor/internal/task"
)

func main() {
	toolRegistry, err := task.NewToolRegistry(
		osTools,
		gitTools,
		dockerTools,
		makeTools,
		ollamaTools,
	)

	if err != nil {
		panic(err)
	}

	ctx, cancel := context.WithCancel(context.Background())
	defer cancel()

	taskLoop := task.NewLoop(ctx, toolRegistry)
	defer taskLoop.Stop()

	if len(os.Args) <= 1 {
		cli.Run(toolRegistry)
	}

	switch os.Args[1] {
	case "serve":
		if err := http.StartAPI(taskLoop); err != nil {
			panic(err)
		}
		return
	}
}
