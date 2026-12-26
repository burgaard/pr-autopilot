#!/usr/bin/env bash
# Runs notify.sh with the command backend: which messages it sends, and which it refuses as already sent.
set -uo pipefail
script=$(cd "$(dirname "$0")/.." && pwd)/skills/pr-autopilot/notify.sh

scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
failures=0
check() { # <name> <expected> <actual>
  if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: expected [$2], got [$3]"; failures=$((failures + 1)); fi
}

git init -q -b one "$scratch/repo"
git -C "$scratch/repo" -c user.email=t@t -c user.name=t commit -q --allow-empty -m init
mkdir "$scratch/bin"
printf '#!/bin/sh\nexit 1\n' >"$scratch/bin/gh" # no PR
chmod +x "$scratch/bin/gh"
export PATH="$scratch/bin:$PATH" PR_AUTOPILOT_USER_CONFIG="$scratch/user.json" OUT="$scratch/out"
backend() { jq -n --arg c "$1" '{notify: {backend: "command", command: $c}}' >"$PR_AUTOPILOT_USER_CONFIG"; }
backend 'printf "%s:%s\n" "$PR_AUTOPILOT_KIND" "$(cat)" >>"$OUT"'
cd "$scratch/repo" || exit 1

send() { # <kind> <message>: through stdin; prints "<exit> <messages sent so far>"
  local code=0
  printf '%s' "$2" | bash "$script" "$1" - 2>/dev/null || code=$?
  printf '%s %s\n' "$code" "$(grep -c . "$OUT" 2>/dev/null || true)"
}

check "a stop is sent" "0 1" "$(send needs-you 'question A')"
check "a stop already sent from this branch is refused" "2 1" "$(send needs-you 'question A')"
check "a different stop is sent" "0 2" "$(send needs-you 'question B')"
check "an older stop is still refused" "2 2" "$(send needs-you 'question A')"
check "a decided notice is sent" "0 3" "$(send decided 'chose C')"
check "with its kind" "decided:chose C" "$(tail -n 1 "$OUT")"
check "a decided notice already sent is refused" "2 3" "$(send decided 'chose C')"
send ready 'PR done' >/dev/null
check "a ready message can be sent again" "0 5" "$(send ready 'PR done')"
bash "$script" needs-you 'setup test'
bash "$script" needs-you 'setup test'
check "a message given as an argument can be sent again" "7" "$(grep -c . "$OUT")"
git switch -q -c two
check "another branch can send the same text" "0 8" "$(send needs-you 'question A')"

backend 'exit 1'
check "a message that failed to send" "1 8" "$(send needs-you 'question D')"
backend 'printf "%s\n" "$(cat)" >>"$OUT"'
check "can be sent again" "0 9" "$(send needs-you 'question D')"

printf '{"notify": {"backend": "none"}}' >"$PR_AUTOPILOT_USER_CONFIG"
send needs-you 'question E' >/dev/null
backend 'printf "%s\n" "$(cat)" >>"$OUT"'
check "a message not sent because notifications are off can be sent later" "0 10" "$(send needs-you 'question E')"

bash "$script" other text 2>/dev/null
check "an unknown kind is refused" "2" "$?"

exit $((failures > 0))
