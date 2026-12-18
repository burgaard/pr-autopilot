#!/usr/bin/env bash
# Reads .claude/pr-autopilot.json at the repo root, falling back to the defaults below. When the
# user's own file (PR_AUTOPILOT_USER_CONFIG, default ~/.claude/pr-autopilot.json) has a "notify"
# object, every .notify setting comes from it and none from the repo's: notifications are per person,
# the repo's file is shared, and a backend from one file must never run with a command from the other.
# Sourced by the other scripts for cfg(); run directly, prints one setting: config.sh <name>.

pr_autopilot_root=$(git rev-parse --show-toplevel 2>/dev/null) || {
  echo "pr-autopilot: run this from inside the checkout (or worktree) the work is in" >&2
  exit 2
}
pr_autopilot_config="$pr_autopilot_root/.claude/pr-autopilot.json"
pr_autopilot_user_config=${PR_AUTOPILOT_USER_CONFIG:-$HOME/.claude/pr-autopilot.json}

cfg() { # <jq path> <default>; fails, naming the file, when the file it reads is not valid JSON
  local file=$pr_autopilot_config value=
  case $1 in
    .notify.*)
      if [ -f "$pr_autopilot_user_config" ]; then
        jq empty "$pr_autopilot_user_config" 2>/dev/null ||
          { echo "pr-autopilot: $pr_autopilot_user_config is not valid JSON" >&2; return 2; }
        jq -e 'has("notify")' "$pr_autopilot_user_config" >/dev/null 2>&1 && file=$pr_autopilot_user_config
      fi ;;
  esac
  if [ -f "$file" ]; then
    jq empty "$file" 2>/dev/null || { echo "pr-autopilot: $file is not valid JSON" >&2; return 2; }
    value=$(jq -r "$1 // empty" "$file")
  fi
  # A relative path in the user's file is relative to that file, not to each repo.
  if [ "$1" = .notify.slackUsers ] && [ "$file" = "$pr_autopilot_user_config" ] && [ -n "$value" ]; then
    case $value in /*) ;; *) value="$(dirname "$file")/$value" ;; esac
  fi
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
    board) n=$(cfg '.board.number' ""); [ -n "$n" ] && echo on || echo off ;; # in a test, set -e would not stop on a parse failure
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
