//go:build ruleguard

package gorules

import "github.com/quasilyte/go-ruleguard/dsl"

func mapOrder(m dsl.Matcher) {
	m.Match(
		`for $k, $v := range $x { $*_ }`, `for $k := range $x { $*_ }`, `for range $x { $*_ }`,
		`for $k, $v = range $x { $*_ }`, `for $k = range $x { $*_ }`,
	).
		Where(m["x"].Type.Underlying().Is(`map[$k]$v`)).
		Report(`map order differs on every run: range over slices.Sorted(maps.Keys($x))`)

	m.Match(
		`for $k := range maps.Keys($x) { $*_ }`, `for $k := range maps.Values($x) { $*_ }`,
		`for $k, $v := range maps.All($x) { $*_ }`, `for $k := range maps.All($x) { $*_ }`,
		`slices.Collect(maps.Keys($x))`, `slices.Collect(maps.Values($x))`,
	).
		Report(`map order differs on every run: use slices.Sorted(maps.Keys($x))`)
}

func concurrency(m dsl.Matcher) {
	m.Match(`go $f($*_)`).
		Report(`goroutines finish in any order: calculate one step after the other`)

	m.Match(`select { $*_ }`).
		Report(`select picks a ready channel at random: hand the values in as arguments`)
}

func packageState(m dsl.Matcher) {
	m.Match(
		`$x = $_`, `$x += $_`, `$x -= $_`, `$x *= $_`, `$x /= $_`, `$x |= $_`, `$x &= $_`, `$x++`, `$x--`,
		`$x[$_] = $_`, `$x[$_] += $_`, `$x[$_] -= $_`, `$x[$_]++`, `$x[$_]--`, `$x.$_ = $_`, `$x.$_ += $_`, `$x.$_++`,
		`delete($x, $_)`, `clear($x)`,
	).
		Where(m["x"].Node.Is(`Ident`) && m["x"].Text != "_" && m["x"].Object.IsGlobal()).
		Report(`$x is a package variable and keeps its value between runs: pass state in and return it`)
}

func floatingPoint(m dsl.Matcher) {
	m.Match(`$_ := $x`, `var $_ = $x`).
		Where(m["x"].Type.Underlying().Is(`float64`) || m["x"].Type.Underlying().Is(`float32`)).
		Report(`floating point can differ between processors: use whole numbers`)

	m.Match(`strconv.ParseFloat($*_)`).
		Report(`floating point can differ between processors: use whole numbers`)
}
