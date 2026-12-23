// Package totals gives the same result on every run.
package totals

import (
	"maps"
	"slices"
)

var weights = [...]int64{1, 2, 3}

type tally struct{ total int64 }

// Score takes the tick and the drawn number as arguments.
func Score(teams map[string]int, tick int64, roll int) (int64, []string) {
	var now tally
	now.total = tick + int64(roll)
	order := slices.Sorted(maps.Keys(teams))
	seen := map[string]int64{}
	for i, name := range order {
		seen[name]++
		now.total = now.total*2 + int64(teams[name])*3/2 + weights[i%len(weights)]
	}
	return now.total, order
}
