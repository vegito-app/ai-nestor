package task

import "github.com/spf13/viper"

var config = viper.New()

const (
	maxTasksConcurrentRunConfig = "max_tasks_concurrent_run"
)

func init() {
	config.AutomaticEnv()
	config.SetEnvPrefix("nestor_task")
	config.SetDefault(maxTasksConcurrentRunConfig, 10)
}
