#!/usr/bin/env bash
# Parsers for the records fresh-review.sh gates on: pr-review-triage §13's triage record and
# pr-autopilot's decision log. Sourced; tests/records.test.sh pins their formats.

# The record's churn line: "none", a list of pr-review-triage §1 rows such as "1, 3", or empty.
churn_line() { # <record file>
  { sed -n 's/^Churn signals firing: *//p' "$1" 2>/dev/null || true; } | head -n 1
}

churn_line_valid() { # <churn line>
  [ "$1" = none ] || printf '%s' "$1" | grep -qE '^[1-4]( *, *[1-4])*$'
}

has_row_three() { printf '%s\n' "$1" | tr ',' '\n' | tr -d ' ' | grep -qx 3; }

# The record's lines that classify a finding.
classified_entries() { # <record file>
  grep -ciE '^- .*\b(proven|contract|latent|speculative|consequence|opinion|wrong)\b' "$1" || true
}

record_has_owner() { [ -f "$1" ] && grep -q '^Owner: ' "$1"; }

# The headings of the decision log's autopilot entries that have no Attack: line.
unattacked_entries() { # <decision log>
  awk '
    /^### [0-9]+\. / { if (autopilot && !attacked) print head; head = $0; autopilot = /^### [0-9]+\. autopilot[^a-z]/; attacked = 0; next }
    /^[-* ]*Attack:/ { attacked = 1 }
    END { if (autopilot && !attacked) print head }' "$1"
}
