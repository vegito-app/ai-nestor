package main

import (
	"context"
	"log"
	"os"

	"github.com/vegito-app/ai-nestor/nestor/internal/cli"
	"github.com/vegito-app/ai-nestor/nestor/internal/http"
	"github.com/vegito-app/ai-nestor/nestor/internal/mcpserver"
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

	if len(os.Args) <= 1 {
		cli.Run(toolRegistry)
		return
	}

	switch os.Args[1] {
	case "mcp":
		if err := mcpserver.Run(ctx, toolRegistry, os.Args[2:]); err != nil {
			log.Fatal(err)
		}
	case "serve":
		taskLoop := task.NewLoop(ctx, toolRegistry)
		defer taskLoop.Stop()
		if err := http.StartAPI(taskLoop); err != nil {
			panic(err)
		}
		return
	}
}
