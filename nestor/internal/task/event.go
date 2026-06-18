package task

import "time"

type Event struct {
	Time     time.Time
	Type     string
	Tool     string
	Input    string
	Output   string
	Duration time.Duration
	Data     string
}
