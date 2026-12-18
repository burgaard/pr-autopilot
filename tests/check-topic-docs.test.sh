#!/usr/bin/env bash
# Runs check-topic-docs.sh against a fixture repo: clean, then with one defect of each kind it reports.
set -uo pipefail
script=$(cd "$(dirname "$0")/.." && pwd)/skills/topic-file-editing/check-topic-docs.sh

fixtures=$(mktemp -d)
trap 'rm -rf "$fixtures"' EXIT
failures=0
check() { # <name> <expected> <actual>
  if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: expected [$2], got [$3]"; failures=$((failures + 1)); fi
}

repo=$fixtures/repo
git init -q "$repo"
mkdir -p "$repo/docs/architecture/steps" "$repo/src/billing"
printf 'def charge(): pass\n' >"$repo/src/billing/charge.py"
cat >"$repo/CLAUDE.md" <<'EOF'
# Rules

Charges live in `src/billing/charge.py`.

## Topic Map

- **`docs/architecture/billing.md`**: `src/billing/`. A charge is written once.
EOF
cat >"$repo/docs/architecture/billing.md" <<'EOF'
# Billing

## Charges

`charge` in `billing/charge.py` owns the write. See [the rules](../../CLAUDE.md#topic-map).
EOF
printf '# A step\n\nNot mapped: it sits in a subdirectory.\n' >"$repo/docs/architecture/steps/one.md"
git -C "$repo" add -A

run() { # <env assignments...>: prints the exit status and the report lines
  (cd "$repo" && env "$@" bash "$script" >"$fixtures/out" 2>&1; echo $?)
}
reported() { grep -c "$1" "$fixtures/out" | tr -d ' '; }

check "a clean repo passes" 0 "$(run)"

edit() { # <file> <perl substitution>: changes a fixture file, run restores it
  cp "$repo/$1" "$fixtures/saved"
  perl -0pi -e "$2" "$repo/$1"
}
restore() { cp "$fixtures/saved" "$repo/$1"; }

edit docs/architecture/billing.md 's/#topic-map/#no-such-heading/'
check "a link to a missing heading fails" 1 "$(run)"
check "and is reported as a broken anchor" 1 "$(reported 'BROKEN ANCHOR')"
restore docs/architecture/billing.md

edit docs/architecture/billing.md 's/CLAUDE\.md#/MISSING.md#/'
check "a link to a missing file fails" 1 "$(run)"
check "and is reported as a broken link" 1 "$(reported 'BROKEN LINK')"
restore docs/architecture/billing.md

printf '# Old\n\n[gone](nowhere.md) and [billing](docs/architecture/billing.md)\n' >"$repo/CHANGELOG.md"
check "another file's link to a non-topic file is not checked" 0 "$(run)"
perl -pi -e 's/billing\.md\)/renamed.md)/' "$repo/CHANGELOG.md"
check "another file's link to a missing topic file fails" 1 "$(run)"
check "and names that file" 1 "$(reported 'BROKEN LINK    CHANGELOG.md')"
rm "$repo/CHANGELOG.md"

edit CLAUDE.md 's/- \*\*`docs\/architecture\/billing\.md`\*\*[^\n]*\n//'
check "a topic file with no Topic Map entry fails" 1 "$(run)"
check "and is reported as having no entry" 1 "$(reported 'NO ENTRY')"
restore CLAUDE.md

edit CLAUDE.md 's/(- \*\*`docs\/architecture\/billing\.md`\*\*[^\n]*\n)/$1$1/'
check "a topic file with two entries fails" 1 "$(run)"
check "and is reported as a duplicate" 1 "$(reported 'DUPLICATE')"
restore CLAUDE.md

edit CLAUDE.md 's/(## Topic Map\n\n)/$1- **`docs\/architecture\/gone.md`**: `src\/`. Gone.\n/'
check "an entry naming a missing file fails" 1 "$(run)"
check "and is reported as naming no file" 1 "$(reported 'NO FILE')"
restore CLAUDE.md

edit CLAUDE.md 's/src\/billing\/charge\.py/src\/billing\/refund.py/'
check "a missing path in the instruction file fails" 1 "$(run)"
check "and is reported missing" 1 "$(reported 'MISSING ')"
restore CLAUDE.md

edit CLAUDE.md 's/src\/billing\/charge\.py/billing\/charge.py/'
check "a module-relative path in the instruction file resolves by its tail" 0 "$(run)"
restore CLAUDE.md

edit docs/architecture/billing.md 's/billing\/charge\.py/billing\/refund.py/'
check "a module-relative path in a topic file that no tracked file ends with fails" 1 "$(run)"
restore docs/architecture/billing.md

edit docs/architecture/billing.md 's/billing\/charge\.py/vendor\/lib.py/'
check "PATH_IGNORE skips a path outside the repo" 0 "$(run PATH_IGNORE='^vendor/')"
restore docs/architecture/billing.md

edit docs/architecture/billing.md 's/owns the write/owns the write (`charge.py:12`)/'
check "a line-number citation fails" 1 "$(run)"
check "and is reported as a line number" 1 "$(reported 'LINE NUMBER')"
restore docs/architecture/billing.md

edit docs/architecture/billing.md 's/owns the write\./owns the write. It\npreviously wrote twice./'
check "change narrative in a topic file fails" 1 "$(run)"
check "and is reported as history" 1 "$(reported 'HISTORY')"
restore docs/architecture/billing.md

printf '# Draft\n\nSee `src/billing/gone.py`.\n' >"$repo/docs/architecture/draft.md"
check "an untracked topic file is checked" 1 "$(run)"
check "for its Topic Map entry" 1 "$(reported 'NO ENTRY.*draft.md')"
check "and its paths" 1 "$(reported 'MISSING.*gone.py')"
rm "$repo/docs/architecture/draft.md"

edit CLAUDE.md 's/- \*\*`docs\/architecture\/billing\.md`\*\*([^\n]*)\n/```\n- **`docs\/architecture\/billing.md`**$1\n```\n/'
check "an entry inside a code fence does not count" 1 "$(run)"
check "so the file is reported as having no entry" 1 "$(reported 'NO ENTRY.*billing.md')"
restore CLAUDE.md

edit docs/architecture/billing.md 's/## Charges/## Charges\n\nSee [below](#nowhere)./'
check "a same-file anchor that matches no heading fails" 1 "$(run)"
restore docs/architecture/billing.md

edit docs/architecture/billing.md 's/owns the write/owns the write (`charge.py#L12`)/'
check "a #L line anchor fails" 1 "$(run)"
restore docs/architecture/billing.md

edit docs/architecture/billing.md 's/owns the write/owns the write, see https:\/\/example.com and `src\/billing\/charge.py:40`/'
check "a line citation beside a URL still fails" 1 "$(run)"
restore docs/architecture/billing.md

edit docs/architecture/billing.md 's/owns the write/owns the write; see `src\/billing\/settings.toml`/'
check "a missing .toml path fails" 1 "$(run)"
restore docs/architecture/billing.md

edit docs/architecture/billing.md 's/owns the write/owns the write; `billing\/charge.sync` is its entry point/'
check "a dotted symbol is not taken for a path" 0 "$(run)"
restore docs/architecture/billing.md

edit docs/architecture/billing.md 's/owns the write\./owns the write. It used to write twice./'
check "'used to write' in a topic file fails" 1 "$(run)"
restore docs/architecture/billing.md

mkdir -p "$repo/.claude/skills/pkg"
printf '# Pkg\n\nSee `other-skill/NOTES.md`.\n' >"$repo/.claude/skills/pkg/SKILL.md"
check "an installed skill's own paths are not checked by default" 0 "$(run)"
check "CHECK_FILES adds a file to the path check" 1 "$(run CHECK_FILES=.claude/skills/pkg/SKILL.md)"
rm -r "$repo/.claude"

check "an instruction file over SIZE_BUDGET fails" 1 "$(run SIZE_BUDGET=10)"
check "one within it passes" 0 "$(run SIZE_BUDGET=100000)"

check "a directory trigger passes when TRIGGER_MAX_LINES is unset" 0 "$(run)"
check "a directory trigger fails when it is set" 1 "$(run TRIGGER_MAX_LINES=100)"
check "and is reported as broad" 1 "$(reported 'BROAD TRIGGER')"
edit CLAUDE.md 's/`src\/billing\/`\./`src\/billing\/` (the charge writer)./'
check "a directory trigger scoped by a parenthesis passes" 0 "$(run TRIGGER_MAX_LINES=100)"
restore CLAUDE.md
edit CLAUDE.md 's/`src\/billing\/`\./`src\/billing\/charge.py`./'
check "a file trigger under the limit passes" 0 "$(run TRIGGER_MAX_LINES=100)"
check "a file trigger over the limit fails" 1 "$(run TRIGGER_MAX_LINES=0)"
restore CLAUDE.md
edit CLAUDE.md 's/`src\/billing\/`\./`charge` in `src\/billing\/charge.py`./'
check "a file trigger scoped by a symbol in it passes" 0 "$(run TRIGGER_MAX_LINES=0)"
restore CLAUDE.md

[ "$failures" -eq 0 ] && echo "all passed" || { echo "$failures failed"; exit 1; }
