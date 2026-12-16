#!/usr/bin/env bash
# Usage: scripts/leak-check.sh. Fails when a tracked file carries a detail of the private repo these
# skills were ported from: its name, paths, helpers, or anything shaped like a Slack ID or webhook.
set -euo pipefail
cd "$(dirname "$0")/.."

# Words that appear in the source repo and mean nothing in a generic package.
pattern='seclai|seclai-version|backend/api|frontend/app|src/api|events\.track|sentry_?budget|db_errors|knowledge.base|agent.run|step.run|podman|alembic|pr-cycle|loop-bodies|hooks\.slack\.com/services/T|\bU0[A-Z0-9]{8,}\b'

# Tracked and untracked-but-not-ignored files, so it also checks work not yet staged.
hits=$(git ls-files -z --cached --others --exclude-standard | grep -zv '^scripts/leak-check\.sh$' |
  xargs -0 grep -niE "$pattern" -- || true)
if [ -n "$hits" ]; then
  printf 'leak check: private-repo details found\n%s\n' "$hits" >&2
  exit 1
fi
echo "leak check: clean"
