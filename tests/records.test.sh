#!/usr/bin/env bash
# Pins the record formats fresh-review.sh gates on against the parsers in records.sh. A change to
# pr-review-triage §13's record or pr-autopilot's decision log that breaks a parser fails here.
set -uo pipefail
cd "$(dirname "$0")/.."
# shellcheck source=../skills/pr-autopilot/records.sh
. skills/pr-autopilot/records.sh

fixtures=$(mktemp -d)
trap 'rm -rf "$fixtures"' EXIT
failures=0
check() { # <name> <expected> <actual>
  if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: expected [$2], got [$3]"; failures=$((failures + 1)); fi
}
status() { if "$@"; then echo yes; else echo no; fi; }

# A record as pr-review-triage §13 has it written: one line per finding, then the closing fields.
cat >"$fixtures/record.md" <<'EOF'
- `rates.py` resolve_rate: proven, fix here
- `api.py` docstring says "never null": Contract, fix here
- `jobs.py` retry loop: speculative, nothing
- reviewer misread the guard: wrong, pushed back
- a note that names no class
  - proven, but indented under another line

Findings that change runtime behaviour: 1
Churn signals firing: 1, 3
Gate 3 on response diff: ran
EOF
check "classified_entries counts lines starting '- ' that name a class, any case" 4 "$(classified_entries "$fixtures/record.md")"
check "churn_line reads the rows after the label" "1, 3" "$(churn_line "$fixtures/record.md")"
check "record_has_owner is false without an Owner: line" no "$(status record_has_owner "$fixtures/record.md")"

printf 'Churn signals firing: none\nChurn signals firing: 3\nOwner: autopilot, entry 4\n' >"$fixtures/second.md"
check "churn_line takes the first churn line" none "$(churn_line "$fixtures/second.md")"
check "record_has_owner is true with an Owner: line" yes "$(status record_has_owner "$fixtures/second.md")"
check "churn_line of a missing record is empty" "" "$(churn_line "$fixtures/missing.md")"
check "record_has_owner of a missing record is false" no "$(status record_has_owner "$fixtures/missing.md")"

check "churn_line_valid accepts none" yes "$(status churn_line_valid none)"
check "churn_line_valid accepts a row list" yes "$(status churn_line_valid "1, 3")"
check "churn_line_valid accepts a row list without spaces" yes "$(status churn_line_valid "2,4")"
check "churn_line_valid rejects a row outside 1-4" no "$(status churn_line_valid "5")"
check "churn_line_valid rejects an empty line" no "$(status churn_line_valid "")"
check "churn_line_valid rejects prose" no "$(status churn_line_valid "rows 1 and 3")"

check "has_row_three finds 3 in a list" yes "$(status has_row_three "1, 3")"
check "has_row_three finds nothing in a list without 3" no "$(status has_row_three "1, 2, 4")"
check "has_row_three does not read 13 as 3" no "$(status has_row_three "13")"
check "has_row_three is false for none" no "$(status has_row_three none)"

# A decision log as pr-autopilot Deciding step 5 has it written.
cat >"$fixtures/decisions.md" <<'EOF'
<!-- pr-autopilot decision log -->
### 1. autopilot: routed the work as trivial
- Attack: nothing found (opus)
### 2. user: kept the old endpoint
### 3. autopilot: fixed the resolver here, not in a follow-up
Options: nothing; fix here; extract.
### 4. autopilotic: not an autopilot entry
### 5. autopilot: split the docs to #12
* Attack: found a missing option, added
### 6. autopilot: kept the retry count
Rests on entry 1, whose Attack: line covers routing only.
EOF
check "unattacked_entries lists autopilot entries with no line starting Attack:" \
  "### 3. autopilot: fixed the resolver here, not in a follow-up
### 6. autopilot: kept the retry count" "$(unattacked_entries "$fixtures/decisions.md")"
printf '### 1. autopilot: last entry, unattacked\n' >"$fixtures/last.md"
check "unattacked_entries catches the last entry" "### 1. autopilot: last entry, unattacked" "$(unattacked_entries "$fixtures/last.md")"

[ "$failures" -eq 0 ] || { echo "$failures failed"; exit 1; }
echo "all passed"
