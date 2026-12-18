#!/usr/bin/env bash
# Pins where config.sh reads each setting: every .notify setting from the user's file when it has a
# "notify" object, otherwise from the repo's; any other setting from the repo's file only.
set -uo pipefail
script=$(cd "$(dirname "$0")/.." && pwd)/skills/pr-autopilot/config.sh

fixtures=$(mktemp -d)
trap 'rm -rf "$fixtures"' EXIT
failures=0
check() { # <name> <expected> <actual>
  if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: expected [$2], got [$3]"; failures=$((failures + 1)); fi
}

git -C "$fixtures" init -q repo
mkdir -p "$fixtures/repo/.claude" "$fixtures/home"
cat >"$fixtures/repo/.claude/pr-autopilot.json" <<'EOF'
{ "readyLabel": "repo-label",
  "notify": { "backend": "command", "command": "repo-command", "webhookEnv": "REPO_WEBHOOK" } }
EOF
user=$fixtures/home/pr-autopilot.json

setting() { # <jq path> <default>: prints the value, or "error" when cfg fails
  (cd "$fixtures/repo" && export PR_AUTOPILOT_USER_CONFIG="$user" && . "$script" && cfg "$1" "$2") 2>/dev/null ||
    echo error
}

printf '{ "readyLabel": "user-label", "notify": { "backend": "slack-webhook" } }\n' >"$user"
check "the user's notify backend wins over the repo's" slack-webhook "$(setting .notify.backend none)"
check "a notify key the user's object lacks is the default, never the repo's" DEFAULT_ENV \
  "$(setting .notify.webhookEnv DEFAULT_ENV)"
check "a setting outside notify ignores the user's file" repo-label "$(setting .readyLabel default-label)"

printf '{ "notify": { "backend": "command", "cmd": "typo" } }\n' >"$user"
check "a user command backend never runs the repo's command" "" "$(setting .notify.command "")"

printf '{ "notify": {} }\n' >"$user"
check "an empty user notify object turns notifications off" none "$(setting .notify.backend none)"

printf '{ "readyLabel": "user-label" }\n' >"$user"
check "a user file with no notify object leaves the repo's in force" command "$(setting .notify.backend none)"

rm "$user"
check "with no user file, the repo's notify is in force" command "$(setting .notify.backend none)"

printf '{ "notify": { "backend": "none", } }\n' >"$user"
check "an invalid user file fails rather than falling back to the repo's" error "$(setting .notify.backend none)"

printf '{ "notify": { "slackUsers": "slack-users.json" } }\n' >"$user"
check "a relative slackUsers in the user's file is relative to that file" "$fixtures/home/slack-users.json" \
  "$(setting .notify.slackUsers .claude/x.json)"

printf '{ "readyLabel": "broken", }\n' >"$fixtures/repo/.claude/pr-autopilot.json"
check "an invalid repo file fails rather than reading as the defaults" error "$(setting .readyLabel default-label)"

[ "$failures" -eq 0 ] && echo "all passed" || { echo "$failures failed"; exit 1; }
