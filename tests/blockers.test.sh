#!/usr/bin/env bash
# Runs blockers.sh against a stub gh: a pending blocker exits 1, a failed gh call exits 2.
set -uo pipefail
script=$(cd "$(dirname "$0")/.." && pwd)/skills/pr-autopilot/blockers.sh

scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
failures=0
check() { # <name> <expected> <actual>
  if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: expected [$2], got [$3]"; failures=$((failures + 1)); fi
}

git init -q "$scratch/repo"
mkdir "$scratch/repo/.claude" "$scratch/bin"
echo '{"deployment": {"environment": "Production"}}' >"$scratch/repo/.claude/pr-autopilot.json"
# FAIL names the call that fails; COMPARE is what comparing the merge with the deployment says.
cat >"$scratch/bin/gh" <<'EOF'
#!/usr/bin/env bash
case "$*" in
  *graphql*) call=graphql out="5	CLOSED	abc" ;;
  *compare*) call=compare out=$COMPARE ;;
  *statuses*) call=statuses out=success ;;
  *deployments/7*) call=sha out=def ;;
  *) call=deployments out=7 ;;
esac
[ "$call" != "${FAIL:-}" ] || exit 1
echo "$out"
EOF
chmod +x "$scratch/bin/gh"
export PATH="$scratch/bin:$PATH" PR_AUTOPILOT_USER_CONFIG="$scratch/none"
cd "$scratch/repo" || exit 1

run() { # <COMPARE> <FAIL>: prints "<exit> <output>"
  local out code=0
  out=$(COMPARE=$1 FAIL=$2 bash "$script" 9 2>/dev/null) || code=$?
  printf '%s %s\n' "$code" "$out"
}

check "a blocker in the deployment is done" "0 " "$(run ahead '')"
check "a merged blocker the deployment lacks is pending" "1 #5: merged, not yet deployed to Production" "$(run behind '')"
for call in deployments statuses sha graphql compare; do
  check "a failed $call call is exit 2, with nothing listed" "2 " "$(run ahead "$call")"
done

exit $((failures > 0))
