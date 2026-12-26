#!/usr/bin/env bash
# Runs watch.sh against a stub blockers.sh and a stub gh that replay one scripted answer per poll.
set -uo pipefail
source_dir=$(cd "$(dirname "$0")/.." && pwd)/skills/pr-autopilot

scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
failures=0
check() { # <name> <expected> <actual>
  if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: expected [$2], got [$3]"; failures=$((failures + 1)); fi
}

mkdir "$scratch/bin"
cp "$source_dir/watch.sh" "$scratch/watch.sh"
# Each answers with the next line of "$scratch/answers": "<exit code> <output>"; the last line repeats.
cat >"$scratch/answer" <<'EOF'
#!/usr/bin/env bash
dir=$(cd "$(dirname "$0")" && pwd)
[ -f "$dir/answers" ] || dir=$(dirname "$dir")
echo poll >>"$dir/polls"
n=$(grep -c . "$dir/polls")
line=$(sed -n "${n}p" "$dir/answers")
[ -n "$line" ] || line=$(tail -n 1 "$dir/answers")
out=${line#* }
[ -z "$out" ] || printf '%b\n' "$out"
exit "${line%% *}"
EOF
cp "$scratch/answer" "$scratch/blockers.sh"
cp "$scratch/answer" "$scratch/bin/gh"
chmod +x "$scratch/bin/gh"

run() { # <answers, one per poll> <watch.sh arguments...>: prints "<exit> <polls> <output>"
  printf '%s\n' "$1" >"$scratch/answers"
  rm -f "$scratch/polls"
  shift
  local out code=0
  out=$(PATH="$scratch/bin:$PATH" PR_AUTOPILOT_POLL_SECONDS=0 perl -e 'alarm 5; exec @ARGV' bash "$scratch/watch.sh" "$@" 2>/dev/null) || code=$?
  printf '%s %s %s\n' "$code" "$(grep -c . "$scratch/polls")" "$out"
}

waiting='1 #5: merged, not yet deployed to Production'
check "a blocker waiting for its deployment is polled until it is deployed" "0 3 " \
  "$(run "$waiting
$waiting
0 " deployed 9)"
check "an open blocker ends the wait and is named" "1 1 #6: still open" "$(run '1 #6: still open' deployed 9)"
check "an open blocker beside a waiting one ends the wait" "1 1" \
  "$(run "$waiting\\n#6: still open" deployed 9 | head -n 1 | cut -d' ' -f1-2)"
check "an ignored open blocker does not end the wait for another" "0 2 " \
  "$(run "$waiting\\n#6: still open
1 #6: still open" deployed 9 6)"
check "ignoring #6 does not ignore #66" "1 1 #66: still open" "$(run '1 #66: still open' deployed 9 6)"
check "five failed calls in a row are a failure, not a deployment" "1 5 " "$(run '2 ' deployed 9)"
check "a call that fails after listing an ignored blocker is retried" "0 2 " "$(run '2 #6: still open
0 ' deployed 9 6)"

check "an open PR is polled until it is merged" "0 3 MERGED" "$(run '0 OPEN MERGEABLE
0 OPEN UNKNOWN
0 MERGED UNKNOWN' merge 9)"
check "a closed PR ends the watch" "0 1 CLOSED" "$(run '0 CLOSED MERGEABLE' merge 9)"
check "a conflict ends the watch" "0 2 CONFLICTING" "$(run '0 OPEN MERGEABLE
0 OPEN CONFLICTING' merge 9)"
check "a failed call is retried" "0 2 MERGED" "$(run '1
0 MERGED UNKNOWN' merge 9)"
check "five in a row end the watch as a failure" "1 5 " "$(run '1 ' merge 9)"

exit $((failures > 0))
