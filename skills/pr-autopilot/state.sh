#!/usr/bin/env bash
# Usage: state.sh dir [branch] | prune [--legacy]
#   dir    prints the branch's state folder (default: the current branch), creating it. Every file a
#          run keeps for a branch lives there: its decision log, triage records, review payloads.
#   prune  removes the state folder of each branch that no longer exists locally, and prints each.
#          --legacy also removes the flat files older versions kept beside the folders.
# The folders sit under the repository's common git dir, so a worktree's state outlives the worktree.
set -euo pipefail

state_root() { printf '%s/pr-autopilot/branches\n' "$(git rev-parse --path-format=absolute --git-common-dir)"; }

# A folder holds the branch's real name in `branch`: the folder name maps "/" to "-", which loses it.
state_dir_for() { # <branch>
  local dir
  dir="$(state_root)/${1//\//-}"
  mkdir -p "$dir"
  [ -f "$dir/branch" ] || printf '%s\n' "$1" >"$dir/branch"
  printf '%s\n' "$dir"
}

prune() { # [--legacy]
  local root dir name
  root=$(state_root)
  if [ -d "$root" ]; then
    for dir in "$root"/*/; do
      [ -d "$dir" ] || continue
      name=$(cat "$dir/branch" 2>/dev/null || true)
      [ -n "$name" ] || continue # not one of ours: leave it
      git show-ref --verify --quiet "refs/heads/$name" && continue
      rm -rf "$dir"
      echo "removed ${dir%/} (branch $name is gone)"
    done
  fi
  if [ "${1:-}" = --legacy ]; then
    local top
    top=$(dirname "$root")
    find "$top" -maxdepth 1 -type f \( -name 'decisions-*' -o -name 'triage-*' -o -name 'findings-*' \
      -o -name 'local-reviewed-*' -o -name 'review-*' -o -name 'last-round-*' -o -name 'last-reviewed-*' \
      -o -name 'churn-*' \) -print -delete | sed 's/^/removed /'
  fi
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
  case ${1:-} in
    dir)
      branch=${2:-$(git branch --show-current)}
      [ -n "$branch" ] || { echo "detached HEAD: name the branch" >&2; exit 2; }
      state_dir_for "$branch" ;;
    prune) prune "${2:-}" ;;
    *) echo "usage: state.sh dir [branch] | prune [--legacy]" >&2; exit 2 ;;
  esac
fi
