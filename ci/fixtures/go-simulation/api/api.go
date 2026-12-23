// Package api sits outside sim/ and may use everything.
package api

import (
	"math/rand/v2"
	"net/http"
	"time"
)

// Bonus uses clock, chance, map order and floating point.
func Bonus() int {
	odds := map[int]float64{1: 0.5, 2: 0.25}
	for number, odd := range odds {
		if rand.Float64() < odd && time.Now().Second() > 0 {
			return number
		}
	}
	return rand.IntN(3)
}

// Serve sets a timeout for the request header.
func Serve(handler http.Handler) error {
	server := &http.Server{Addr: ":8080", Handler: handler, ReadHeaderTimeout: 5 * time.Second}
	return server.ListenAndServe()
}
