#!/usr/bin/env bash
# Runs state.sh against a scratch repo: per-branch folders, prune, and the legacy cleanup.
set -uo pipefail
script=$(cd "$(dirname "$0")/.." && pwd)/skills/pr-autopilot/state.sh

scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
failures=0
check() { # <name> <expected> <actual>
  if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: expected [$2], got [$3]"; failures=$((failures + 1)); fi
}

repo=$scratch/repo
git init -q -b main "$repo"
git -C "$repo" -c user.email=t@t -c user.name=t commit -q --allow-empty -m init
git -C "$repo" branch feature/a
git -C "$repo" branch dry-run-7
cd "$repo" || exit 1
root=$(git rev-parse --path-format=absolute --git-common-dir)/pr-autopilot

a=$(bash "$script" dir feature/a)
check "a branch's folder name percent-encodes its slashes" "$root/branches/feature%2Fa" "$a"
check "so a dashed name gets a folder of its own" "$root/branches/feature-a" "$(bash "$script" dir feature-a)"
rm -rf "$root/branches/feature-a"
check "and records the real branch name" "feature/a" "$(cat "$a/branch")"
check "the current branch is the default" "$root/branches/main" "$(bash "$script" dir)"
d=$(bash "$script" dir dry-run-7)
echo log >"$d/decisions.md"
echo log >"$a/decisions.md"

bash "$script" prune >"$scratch/out"
check "prune keeps the folders of branches that exist" "3 0" "$(ls "$root/branches" | grep -c . | tr -d ' ') $(grep -c removed "$scratch/out" | tr -d ' ')"

git branch -q -D dry-run-7
bash "$script" prune >"$scratch/out"
check "prune removes a deleted branch's folder" "no" "$([ -d "$d" ] && echo yes || echo no)"
check "and keeps the others" "yes" "$([ -f "$a/decisions.md" ] && echo yes || echo no)"
check "and says what it removed" "1" "$(grep -c 'dry-run-7 is gone' "$scratch/out" | tr -d ' ')"

git switch -q -c 42/new
echo log >"$(bash "$script" dir)/decisions.md"
git branch -q -m 42-new
moved=$(bash "$script" move 42/new)
check "move gives the renamed branch the old folder" "$root/branches/42-new log" "$moved $(cat "$moved/decisions.md")"
check "and records the new name" "42-new" "$(cat "$moved/branch")"
check "and leaves no folder under the old name" "no" "$([ -d "$root/branches/42%2Fnew" ] && echo yes || echo no)"
bash "$script" prune >/dev/null
check "a prune after the move keeps the renamed branch's log" "log" "$(cat "$moved/decisions.md" 2>/dev/null)"
git switch -q -c other
echo x >"$(bash "$script" dir)/decisions.md"
bash "$script" dir 42-new >/dev/null
git switch -q 42-new
git branch -q -D other
git branch -q -m other
bash "$script" move 42-new >/dev/null 2>&1
check "move refuses to overwrite a folder that holds state" "2 x" "$? $(cat "$root/branches/other/decisions.md")"
git switch -q main

mkdir -p "$root/branches/foreign" "$root/onboard"
bash "$script" prune >/dev/null
check "a folder with no branch file is left alone" "yes" "$([ -d "$root/branches/foreign" ] && echo yes || echo no)"

touch "$root/decisions-old.md" "$root/triage-local-abc.md" "$root/review-none-local-1.json"
bash "$script" prune >/dev/null
check "plain prune leaves legacy flat files" "3" "$(find "$root" -maxdepth 1 -type f | grep -c . | tr -d ' ')"
bash "$script" prune --legacy >/dev/null
check "prune --legacy removes them" "0" "$(find "$root" -maxdepth 1 -type f | grep -c . | tr -d ' ')"
check "and leaves the onboard drafts" "yes" "$([ -d "$root/onboard" ] && echo yes || echo no)"

[ "$failures" -eq 0 ] && echo "all passed" || { echo "$failures failed"; exit 1; }
