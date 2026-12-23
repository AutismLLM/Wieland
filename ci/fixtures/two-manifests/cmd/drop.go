// Package cmd ignores an error.
package cmd

import "os"

// Drop removes a file.
func Drop() { os.Remove("x") }
