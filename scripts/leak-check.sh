#!/usr/bin/env bash
# Usage: scripts/leak-check.sh. Fails when any file carries something shaped like a Slack member ID
# or webhook URL, or when a file outside docs/ carries a detail of the repo these skills were ported
# from: its name, paths or helpers. Files under docs/ quote that repo on purpose, as worked examples.
set -euo pipefail
cd "$(dirname "$0")/.."

# Checked everywhere.
secrets='hooks\.slack\.com/services/T|\bU0[A-Z0-9]{8,}\b'
# Words that appear in the source repo and mean nothing in a generic skill.
private='seclai|backend/api|frontend/app|src/api|events\.track|sentry_?budget|db_errors|knowledge.base|agent.run|step.run|podman|alembic|pr-cycle|loop-bodies'

git rev-parse --git-dir >/dev/null || exit 2 # outside a checkout, files() lists nothing and "clean" would be false
# Tracked and untracked-but-not-ignored files, so it also checks work not yet staged.
files() { git ls-files -z --cached --others --exclude-standard | grep -zv '^scripts/leak-check\.sh$'; }

secret_hits=$(files | xargs -0 grep -niE "$secrets" -- || true)
private_hits=$(files | grep -zv '^docs/' | xargs -0 grep -niE "$private" -- || true)
if [ -n "$secret_hits$private_hits" ]; then
  echo 'leak check: private-repo details found' >&2
  printf '%s\n' "$secret_hits" "$private_hits" | grep -v '^$' >&2
  exit 1
fi
echo "leak check: clean"
