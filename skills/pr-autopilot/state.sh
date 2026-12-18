#!/usr/bin/env bash
# Usage: state.sh dir [branch] | move <old-branch> | prune [--legacy]
#   dir    prints the branch's state folder (default: the current branch), creating it. Every file a
#          run keeps for a branch lives there: its decision log, triage records, review payloads.
#   move   after `git branch -m`, gives the current branch the old name's folder. Run it before a
#          prune, which removes the folder of a name no branch has.
#   prune  removes the state folder of each branch that no longer exists locally, and prints each.
#          --legacy also removes the flat files older versions kept beside the folders.
# The folders sit under the repository's common git dir, so a worktree's state outlives the worktree.
set -euo pipefail

state_root() { printf '%s/pr-autopilot/branches\n' "$(git rev-parse --path-format=absolute --git-common-dir)"; }

# Percent-encoded, so no two branch names share a folder: mapping "/" to "-" made a/b and a-b one.
folder_name() { # <branch>
  local s=${1//\%/%25}
  printf '%s\n' "${s//\//%2F}"
}

state_dir_for() { # <branch>
  local dir
  dir="$(state_root)/$(folder_name "$1")"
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

move() { # <old-branch> <new-branch>
  local from to
  from="$(state_root)/$(folder_name "$1")"
  to="$(state_root)/$(folder_name "$2")"
  [ -d "$from" ] && [ "$from" != "$to" ] || return 0
  if [ -d "$to" ] && [ -n "$(find "$to" -mindepth 1 ! -name branch -print -quit)" ]; then
    echo "$to already holds state for $2: merge it by hand" >&2
    return 2
  fi
  rm -rf "$to"
  mv "$from" "$to"
  printf '%s\n' "$2" >"$to/branch"
  printf '%s\n' "$to"
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
  usage="usage: state.sh dir [branch] | move <old-branch> | prune [--legacy]"
  current=$(git branch --show-current)
  case ${1:-} in
    dir)
      branch=${2:-$current}
      [ -n "$branch" ] || { echo "detached HEAD: name the branch" >&2; exit 2; }
      state_dir_for "$branch" ;;
    move)
      [ -n "${2:-}" ] && [ -n "$current" ] || { echo "$usage" >&2; exit 2; }
      move "$2" "$current" ;;
    prune) prune "${2:-}" ;;
    *) echo "$usage" >&2; exit 2 ;;
  esac
fi
