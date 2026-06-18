package agent

import "github.com/spf13/viper"

var config = viper.New()

const (
	maxIterationsConfig = "max_iterations"
)

const defaultMaxIterations = 20

func init() {
	config.AutomaticEnv()
	config.SetEnvPrefix("nestor_agent")
	config.SetDefault(maxIterationsConfig, defaultMaxIterations)
}
