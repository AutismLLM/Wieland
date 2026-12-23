// Package web forgets the timeouts.
package web

import "net/http"

// Serve has no header timeout.
func Serve(h http.Handler) error {
	server := &http.Server{Addr: ":8080", Handler: h}
	return server.ListenAndServe()
}

// ServeAll has no timeouts at all.
func ServeAll(h http.Handler) error {
	return http.ListenAndServe(":8081", h)
}
