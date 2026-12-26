#!/usr/bin/env bash
# Usage: notify.sh needs-you|decided|ready "<message>" (or "-" to read it from stdin). Sends the message
# by the configured backend (.notify.backend): none (the default), slack-webhook, or command. Exits 2
# on a needs-you or decided message from stdin that this branch already sent: its file is a stale one.
set -euo pipefail

kind=${1:-}
case $kind in
  needs-you | decided | ready) ;;
  *) echo "first argument must be needs-you, decided or ready" >&2; exit 2 ;;
esac
message=${2:?missing message}
from_stdin=
[ "$message" != "-" ] || { from_stdin=1; message=$(cat); }
# shellcheck source=config.sh
. "$(dirname "${BASH_SOURCE[0]}")/config.sh"
root=$pr_autopilot_root

sent_log=
if [ -n "$from_stdin" ] && [ "$kind" != ready ] && [ -n "$(git branch --show-current)" ]; then
  state_dir=$(bash "$(dirname "${BASH_SOURCE[0]}")/state.sh" dir)
  sent_log=$state_dir/sent
  digest=$(printf '%s' "$message" | git hash-object --stdin)
  if [ -f "$sent_log" ] && grep -qx "$digest" "$sent_log"; then
    echo "this message was already sent from this branch: write the new one to a new file, or say in it that it is a repeat" >&2
    exit 2
  fi
fi

checkout=$(basename "$root")
branch=$(git branch --show-current)
pr_url=$(gh pr view --json url --jq .url 2>/dev/null || true)
session=""
if [ -n "${CLAUDE_CODE_BRIDGE_SESSION_ID:-}" ]; then
  session="https://claude.ai/code/$CLAUDE_CODE_BRIDGE_SESSION_ID"
elif [ -n "${CLAUDE_CODE_SESSION_ID:-}" ]; then
  session="claude --resume $CLAUDE_CODE_SESSION_ID"
fi

# Assigned first: set -e does not stop on a failure inside a case word.
backend=$(cfg .notify.backend none)
case $backend in
  none)
    sent_log=
    echo "notifications are off (.notify.backend is none): nothing sent" >&2 ;;

  command)
    # The command gets the message on stdin and the context in the environment.
    cmd=$(cfg .notify.command "")
    [ -n "$cmd" ] || { echo ".notify.command is not set" >&2; exit 1; }
    printf '%s\n' "$message" |
      PR_AUTOPILOT_KIND=$kind PR_AUTOPILOT_CHECKOUT=$checkout PR_AUTOPILOT_BRANCH=$branch \
      PR_AUTOPILOT_PR_URL=$pr_url PR_AUTOPILOT_SESSION=$session sh -c "$cmd" ;;

  slack-webhook)
    env_name=$(cfg .notify.webhookEnv PR_AUTOPILOT_SLACK_WEBHOOK_URL)
    url=${!env_name:-}
    [ -n "$url" ] || { echo "$env_name is not set (see the skill's README.md)" >&2; exit 1; }
    case $kind in
      needs-you) prefix=':rotating_light: *Needs you*' ;;
      decided) prefix=':information_source: *Decided, carrying on*' ;;
      ready) prefix=':white_check_mark: *Ready to merge*' ;;
    esac
    # A webhook resolves a mention only as <@member-ID>, so map the gh login to one.
    map=$(cfg .notify.slackUsers .claude/pr-autopilot-slack-users.json)
    case $map in /*) ;; *) map="$root/$map" ;; esac
    login=$(gh api user --jq .login 2>/dev/null || true)
    slack_id=$(jq -r --arg l "$login" '.[$l] // empty' "$map" 2>/dev/null || true)
    if [ -n "$slack_id" ]; then
      prefix="$prefix <@$slack_id>"
    else
      echo "no Slack member ID for GitHub login '${login:-unknown}' in $map: posting without a mention" >&2
    fi
    links=""
    [ -z "$pr_url" ] || links="<$pr_url|PR>"
    case $session in
      https://*) links="${links:+$links · }<$session|Claude session>" ;;
      ?*) links="${links:+$links · }\`$session\`" ;;
    esac
    # Slack reads &, < and > in text as markup, so everything but the built prefix and links is escaped.
    jq -n --arg prefix "$prefix" --arg checkout "$checkout" --arg branch "$branch" --arg msg "$message" \
      --arg links "$links" \
      'def esc: gsub("&"; "&amp;") | gsub("<"; "&lt;") | gsub(">"; "&gt;");
       {text: (["\($prefix): \($checkout | esc) `\($branch | esc)`", ($msg | esc), $links]
         | map(select(. != "")) | join("\n"))}' |
      curl -sS --fail -X POST -H 'Content-Type: application/json' --data @- \
        --config <(printf 'url = "%s"\n' "$url") ;; # the URL is a secret: never in argv, where ps shows it

  *) echo "unknown .notify.backend: use none, slack-webhook or command" >&2; exit 2 ;;
esac
[ -z "$sent_log" ] || echo "$digest" >>"$sent_log"
