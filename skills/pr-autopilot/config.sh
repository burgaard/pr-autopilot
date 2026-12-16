#!/usr/bin/env bash
# Reads .claude/pr-autopilot.json at the repo root, falling back to the defaults below.
# Sourced by the other scripts for cfg(); run directly, prints one setting: config.sh <name>.

pr_autopilot_root=$(git rev-parse --show-toplevel 2>/dev/null) || {
  echo "pr-autopilot: run this from inside the checkout (or worktree) the work is in" >&2
  exit 2
}
pr_autopilot_config="$pr_autopilot_root/.claude/pr-autopilot.json"

cfg() { # <jq path> <default>
  local value=
  [ ! -f "$pr_autopilot_config" ] || value=$(jq -r "$1 // empty" "$pr_autopilot_config")
  printf '%s\n' "${value:-$2}"
}

default_branch() {
  local branch
  branch=$(cfg .defaultBranch "")
  [ -n "$branch" ] || branch=$(gh repo view --json defaultBranchRef --jq .defaultBranchRef.name)
  printf '%s\n' "$branch"
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
  set -euo pipefail
  case ${1:-} in
    default-branch) default_branch ;;
    ready-label) cfg .readyLabel "Ready to Merge" ;;
    commit-summary-style) cfg .commitStyle.summary "a past-tense summary line (Fixed …, Added …)" ;;
    commit-review-round) cfg .commitStyle.reviewRound "Addressed review comments" ;;
    board) [ -n "$(cfg '.board.number' "")" ] && echo on || echo off ;;
    board-status) # <in-progress|in-review|backlog>
      case ${2:-} in
        in-progress) cfg .board.inProgress "In progress" ;;
        in-review) cfg .board.inReview "In review" ;;
        backlog) cfg .board.backlog "Backlog" ;;
        *) echo "usage: config.sh board-status in-progress|in-review|backlog" >&2; exit 2 ;;
      esac ;;
    *) echo "usage: config.sh default-branch|ready-label|commit-summary-style|commit-review-round|board|board-status <which>" >&2; exit 2 ;;
  esac
fi
