#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
message="${1:?usage: ci/push.sh \"<public snapshot message>\"}"

if [ -n "$(git status --porcelain --untracked-files=no)" ]; then
    echo "push: commit your changes first"
    exit 1
fi

pattern_file="${WIELAND_PRIVATE_PATTERN_FILE:-$HOME/.wieland/local/private-pattern}"
pattern="${WIELAND_PRIVATE_PATTERN:-$(tr -d '\n' <"$pattern_file" 2>/dev/null || true)}"
if [ -z "$pattern" ]; then
    echo "push: no private-name pattern; not pushing anywhere"
    exit 1
fi
if git grep -n -I -i -E "$pattern" HEAD -- . >/dev/null; then
    echo "push: private names found in HEAD; nothing pushed:"
    git grep -n -I -i -E "$pattern" HEAD -- . | head -20
    exit 1
fi

git push -q dev main
bash ci/publish-public.sh beemindapp,origin "$message"

tree="$(git rev-parse 'HEAD^{tree}')"
for remote in dev beemindapp origin; do
    git fetch -q "$remote"
    have="$(git rev-parse "$remote/main^{tree}")"
    if [ "$have" != "$tree" ]; then
        echo "push: $remote/main tree $have differs from HEAD tree $tree"
        exit 1
    fi
    echo "push: $remote/main = HEAD tree ${tree:0:12}"
done
