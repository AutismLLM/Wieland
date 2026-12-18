#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
remotes="${1:?usage: ci/publish-public.sh <remote[,remote...]> [message]}"
message="${2:-Sync from the development repository}"
IFS=, read -r -a remote_list <<<"$remotes"
remote="${remote_list[0]}"
pattern_file="${WIELAND_PRIVATE_PATTERN_FILE:-$HOME/.wieland/local/private-pattern}"
pattern="${WIELAND_PRIVATE_PATTERN:-}"
if [ -z "$pattern" ] && [ -f "$pattern_file" ]; then
    pattern="$(tr -d '\n' <"$pattern_file")"
fi
if [ -z "$pattern" ]; then
    echo "publish: no private-name pattern (set WIELAND_PRIVATE_PATTERN or write $pattern_file); not publishing"
    exit 1
fi

if [ -n "$(git status --porcelain --untracked-files=no)" ]; then
    echo "publish: commit your changes first"
    exit 1
fi

if git grep -n -I -i -E "$pattern" HEAD -- . >/dev/null; then
    echo "publish: private names found in HEAD, not publishing:"
    git grep -n -I -i -E "$pattern" HEAD -- . | head -20
    exit 1
fi

for target in "${remote_list[@]}"; do
    git fetch -q "$target"
done
parent="$(git rev-parse "$remote/main")"
for target in "${remote_list[@]}"; do
    if [ "$(git rev-parse "$target/main")" != "$parent" ]; then
        echo "publish: $target/main ($(git rev-parse --short "$target/main")) differs from $remote/main ($(git rev-parse --short "$parent")); bring them back in line first"
        exit 1
    fi
done
tree="$(git rev-parse 'HEAD^{tree}')"
if [ "$(git rev-parse "$parent^{tree}")" = "$tree" ]; then
    echo "publish: ${remotes} main already have this tree"
    exit 0
fi
commit="$(git commit-tree "$tree" -p "$parent" -m "$message")"
for target in "${remote_list[@]}"; do
    git push "$target" "$commit:refs/heads/main"
done
for target in "${remote_list[@]}"; do
    git fetch -q "$target"
    if [ "$(git rev-parse "$target/main^{tree}")" != "$tree" ]; then
        echo "publish: $target/main does not carry HEAD's tree after the push"
        exit 1
    fi
done
echo "publish: ${remotes} main -> $commit (one snapshot commit on top of the public history)"
