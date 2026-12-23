// Package rounds breaks every rule for simulations.
package rounds

import (
	"maps"
	"math/rand/v2"
	"slices"
	"time"

	"example.com/app/api"
)

var played int

// Score gives a different result on every run.
func Score(teams map[string]int, joker chan int) (int, []string) {
	total := rand.IntN(3) + api.Bonus()
	var order []string
	for name, points := range teams {
		total = total*2 + points
		order = append(order, name)
	}
	order = append(order, slices.Collect(maps.Keys(teams))...)
	go func() { _ = time.Now() }()
	var factor float64 = 1.5
	guess := 0.3
	played++
	select {
	case extra := <-joker:
		total += extra
	default:
	}
	return int(factor * guess * float64(total)), order
}
