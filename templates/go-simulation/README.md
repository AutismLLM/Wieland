# Template: a Go server with a simulation that always gives the same result

For projects where one part has to calculate the same result from the same input on every run: game rounds,
pricing, replays. That part lives in `sim/`. Everything outside `sim/` stays free.

## Set up

1. Copy `wieland.yaml` and `lint/` next to `go.mod`.
2. In `lint/sim.yml`, replace `example.com/app/sim` with the path of your own `sim` folder.
3. Run `(cd lint/rules && go mod download)` once. Your own `go.mod` gets no new entry.

`wieland hook` then checks every edited `.go` file, and `wieland gate --all` checks the whole project. By hand:
`sh lint/check.sh sim` and `sh lint/check.sh server`.

## What blocks inside `sim/`

| Mistake | Instead |
|---|---|
| Any import that isn't on the list in `lint/sim.yml`: clock, random numbers, network, files, databases, your other packages | Hand the tick, the drawn number and the data in as arguments |
| `range` over a map, `maps.Keys`, `maps.Values` or `maps.All` | `range slices.Sorted(maps.Keys(m))` |
| `go` and `select` | One step after the other |
| Changing a package variable | Pass state in and return it. Tables that nobody changes are fine |
| `float32`, `float64`, complex numbers | Whole numbers, for example thousandths. Go may merge `x*y + z` into one step on arm64 and not on amd64, and the results then differ in the last digit |

Test files are left out.

## What blocks everywhere

- `http.Server` without `ReadHeaderTimeout` (gosec G112)
- `http.ListenAndServe` and its relatives, which allow no timeouts at all (gosec G114)

## What no tool here sees

- Values that come in from outside in a different order: sort lists before you hand them to `sim/`.
- `sort.Slice` with equal elements: their order may change with a new Go version. Finish every comparison with
  something unique, such as an id.
- State changed through a pointer or a method.
- `//nolint` comments switch a finding off. Search for them in reviews.

So keep one test that runs the same input twice and compares everything, and one that compares with a stored result.

## Advice for servers with many open streams (SSE)

- Set no `WriteTimeout` on the stream server, because it ends every stream. Set a deadline before each event with
  `http.NewResponseController(w).SetWriteDeadline`.
- Give every client a queue with a fixed size. Disconnect a client that falls behind and let it reconnect. One slow
  client must never block the sender.
- End each stream on `r.Context().Done()`. `Shutdown` waits for open streams, so close them with a signal of your own,
  registered with `RegisterOnShutdown`.
- Encode an event once and send the same bytes to everybody who gets it. Use one shared heartbeat instead of one timer
  per stream.
- Raise the limit for open files of the service (`LimitNOFILE` in systemd), and run the tests with `-race`.
