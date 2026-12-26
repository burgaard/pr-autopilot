#!/usr/bin/env bash
# Usage: watch.sh deployed <issue> [<ignored blocker>...] | merge <pr>. Edits nothing; run it in the background.
#   deployed  exits 0 once blockers.sh lists no blocker of <issue> but the ignored ones. Exits 1,
#             printing them, when one is waiting for more than its deployment, 3 after a day.
#   merge     exits 0, printing MERGED, CLOSED or CONFLICTING, once the PR is one of them.
# Both exit 1 when gh fails 5 times in a row. PR_AUTOPILOT_POLL_SECONDS overrides the 15 minutes between polls.
set -euo pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
interval=${PR_AUTOPILOT_POLL_SECONDS:-900}
usage="usage: watch.sh deployed <issue> [<ignored blocker>...] | merge <pr>"
mode=${1:-}
number=${2:?$usage}
shift 2

failures=0
failed() { # <what gh was asked>
  failures=$((failures + 1))
  [ "$failures" -lt 5 ] || { echo "$1 failed 5 times in a row" >&2; exit 1; }
}

case $mode in
  deployed)
    deadline=$((SECONDS + 86400))
    while :; do
      status=0
      listed=$(bash "$here/blockers.sh" "$number") || status=$?
      for ignored in "$@"; do
        listed=$(printf '%s\n' "$listed" | grep -v "^#$ignored: " || true)
      done
      if [ "$status" -gt 1 ]; then
        failed "blockers.sh $number"
      elif [ -z "$listed" ]; then
        exit 0
      elif printf '%s\n' "$listed" | grep -qv ': merged, not yet deployed to '; then
        printf '%s\n' "$listed"
        exit 1
      else
        failures=0
      fi
      [ "$SECONDS" -lt "$deadline" ] || { printf '%s\n' "$listed"; exit 3; }
      sleep "$interval"
    done ;;

  merge)
    while :; do
      if seen=$(gh pr view "$number" --json state,mergeable --jq '.state + " " + .mergeable'); then
        failures=0
        case $seen in
          MERGED* | CLOSED*) echo "${seen%% *}"; exit 0 ;;
          *CONFLICTING) echo CONFLICTING; exit 0 ;;
        esac
      else
        failed "gh pr view $number"
      fi
      sleep "$interval"
    done ;;

  *) echo "$usage" >&2; exit 2 ;;
esac
