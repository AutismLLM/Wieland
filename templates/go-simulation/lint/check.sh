#!/bin/sh
# sh lint/check.sh sim|server, from the directory of go.mod.
# With WIELAND_FILES (an edit or a commit) only those files are judged, without it the whole project.
set -eu
PATH="$PATH:/usr/local/go/bin:$HOME/go/bin"
export PATH
golangci="$HOME/.wieland/tools/go/bin/golangci-lint"
files="${WIELAND_FILES:-}"

packages() {
    for file in $files; do
        case "$file" in
        lint/*) ;;
        *) printf './%s\n' "$(dirname "$file")" ;;
        esac
    done | sort -u
}

judge() {
    config="$1"
    whole="$2"
    targets="$(packages)"
    [ -n "$files" ] || targets="$whole"
    [ -n "$targets" ] || return 0
    # shellcheck disable=SC2086
    if output="$("$golangci" run --allow-parallel-runners -c "lint/$config.yml" $targets 2>&1)"; then
        return 0
    fi
    findings="$(printf '%s\n' "$output" | grep -E '^[^ :]+\.go:[0-9]+' || true)"
    if [ -z "$findings" ]; then
        printf 'the check could not run:\n%s\n' "$output"
        return 1
    fi
    if [ -n "$files" ]; then
        findings="$(printf '%s\n' "$findings" | awk -F: -v files=" $files " 'index(files, " " $1 " ")')"
    fi
    [ -n "$findings" ] || return 0
    printf '%s\n' "$findings"
    return 1
}

case "${1:-}" in
sim)
    [ -d sim ] || exit 0
    # The rule file has a module of its own. A temporary workspace joins it for this run only,
    # so go.mod of the project never sees it.
    work="$(mktemp -d)"
    trap 'rm -rf "$work"' EXIT
    printf 'go %s\n\nuse (\n\t%s\n\t%s/lint/rules\n)\n' "$(sed -n 's/^go //p' go.mod)" "$PWD" "$PWD" >"$work/go.work"
    export GOWORK="$work/go.work"
    # golangci-lint does not notice a changed rule file and would answer from its cache.
    rules="$(cat lint/sim.yml lint/rules/sim.go | cksum | cut -d ' ' -f 1)"
    export GOLANGCI_LINT_CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/wieland/go-simulation/$rules"
    judge sim ./sim/...
    ;;
server)
    judge server ./...
    ;;
*)
    echo "usage: sh lint/check.sh sim|server" >&2
    exit 2
    ;;
esac
