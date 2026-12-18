#!/usr/bin/env bash
# Usage: fresh-review.sh first|next|status|local [body-file]. Exit 1: a broken round. Exit 2: a
# precondition is unmet; meet it and run again. Exit 3: a stop, printed as "pr-autopilot-stop: record|churn|unreviewed".
set -Eeuo pipefail
trap 'exit 1' ERR

mode=${1:-}
case $mode in
  first | next | status | local) ;;
  *) echo "usage: fresh-review.sh first|next|status|local [body-file]" >&2; exit 2 ;;
esac
body_file=
[ -z "${2:-}" ] || body_file="$(cd "$(dirname "$2")" && pwd -P)/$(basename "$2")"
# Resolved before the cd below, so a relative invocation from a subdirectory still finds it.
script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)
cd "$(git rev-parse --show-toplevel)"
# shellcheck source=config.sh
. "$script_dir/config.sh"
# shellcheck source=records.sh
. "$script_dir/records.sh"
base_branch=$(default_branch)
repo_slug=$(gh repo view --json nameWithOwner --jq .nameWithOwner)
# shellcheck source=state.sh
. "$script_dir/state.sh"
branch=$(git branch --show-current)
[ -n "$branch" ] || { echo "detached HEAD: check out the PR's branch" >&2; exit 2; }
# This branch's own folder: a run reads and writes no other branch's state.
state_dir=$(state_dir_for "$branch")
# gh pr list exits 0 with no output when the branch has no open PR, and non-zero when gh fails.
pr=$(gh pr list --head "$branch" --json number --jq '.[0].number // empty')
last=$(cat "$state_dir/last-reviewed-${pr:-none}" 2>/dev/null || true)
# The latest round of any mode on this branch: "<id> <local, or the PR number>".
round_file="$state_dir/last-round"
churn_log="$state_dir/churn"
decision_log="$state_dir/decisions.md"

if [ "$mode" = status ]; then echo "${last:-none}"; exit 0; fi

stop() { echo "$2" >&2; echo "pr-autopilot-stop: $1"; exit 3; }

# Named, or a round takes whichever model is the saved /model default.
review_model=$(cfg .reviewModel opus)

# A fresh headless session that runs no commands and writes only under $round_dir/out. User and
# project settings would allow gh api, i.e. a merge, so only local settings load.
run_claude() { # <prompt> <output file>
  local rc=0
  (cd "$tree" && claude -p "$1" \
    --model "$review_model" \
    --output-format json \
    --setting-sources local \
    --append-system-prompt-file "$round_dir/instructions.md" \
    --permission-mode default \
    --allowedTools "Read,Grep,Glob,Agent,Skill,Edit(/$round_dir/out/**)" \
    --disallowedTools "Bash,WebFetch,WebSearch,NotebookEdit") >"$2" || rc=$?
  jq -r '"out='"$2"' is_error=\(.is_error) denials=\(.permission_denials | length) cost_usd=\(.total_cost_usd)"' "$2" || true
  if [ "$rc" -ne 0 ] || [ "$(jq -r '.is_error' "$2" 2>/dev/null)" != "false" ]; then
    jq -r '.result' "$2" >&2 2>/dev/null || cat "$2" >&2
    echo "claude exited $rc" >&2; exit 1
  fi
}

fetch_pr_context() { # <dir>
  gh pr view "$pr" --json title,body >"$1/pr.json"
  gh api graphql -F owner='{owner}' -F name='{repo}' -F n="$pr" -f query='query($owner: String!, $name: String!, $n: Int!) { repository(owner: $owner, name: $name) {
    pullRequest(number: $n) { reviewThreads(first: 100) { nodes { isResolved path line
      comments(first: 50) { nodes { author { login } body } } } } } } }' >"$1/threads.json"
  gh api "repos/{owner}/{repo}/pulls/$pr/reviews" --paginate \
    --jq '[.[] | select(.body != "") | {author: .user.login, body}]' | jq -s 'add // []' >"$1/reviews.json"
  gh api "repos/{owner}/{repo}/issues/$pr/comments" --paginate \
    --jq '[.[] | {author: .user.login, body}]' | jq -s 'add // []' >"$1/comments.json"
}

# A round's churn line as its record now reads; none for a round with no record.
rows_of() { # <round id> <local, or the PR number>
  churn_line "$state_dir/triage-$2-$1.md"
}

# pr-review-triage §13's record for the latest round: there and well formed, never judged. Sets
# round_id, record, churn_rows and previous_rows, the last from the round before it in churn_log.
round_id= round_of= record= churn_rows= previous_rows=
require_triage() {
  local counts inline total entries previous=
  if [ -f "$round_file" ]; then
    read -r round_id round_of <"$round_file"
  elif [ -n "$last" ]; then
    round_id=$last round_of=$pr
  else
    return 0
  fi
  # The round before this one: the last logged line, or the one above it when that is this round.
  [ ! -f "$churn_log" ] || previous=$(awk -v this="$round_id $round_of" '{ before = latest; latest = $0 }
    END { if (latest != this) print latest; else if (NR >= 2) print before }' "$churn_log")
  [ -z "$previous" ] || previous_rows=$(rows_of $previous)
  record="$state_dir/triage-$round_of-$round_id.md"
  counts=$(cat "$state_dir/findings-$round_of-$round_id" 2>/dev/null || echo "0 0")
  read -r inline total <<<"$counts"
  total=${total:-$inline}
  [ "$total" -gt 0 ] || return 0
  [ -f "$record" ] || stop record "record round $round_id's triage first: $record (pr-review-triage §13)"
  entries=$(classified_entries "$record")
  [ "$entries" -ge "$inline" ] ||
    stop record "$record classifies $entries findings; round $round_id found $inline inline findings"
  churn_rows=$(rows_of "$round_id" "$round_of")
  churn_line_valid "$churn_rows" ||
    stop record "$record needs 'Churn signals firing: none' or a list of §1 rows such as '1, 3'"
}

# A round that reviewed no code (a body-only local run) stays out of churn_log: it says nothing about
# whether the fixes converge.
record_round() { # <round id> <local, or the PR number> [no-code]
  echo "$1 $2" >"$round_file"
  [ "${3:-}" = no-code ] || echo "$1 $2" >>"$churn_log"
}

owner_answered() { record_has_owner "$record"; }

# pr-autopilot step 6's churn: §1's row three in this round and in the round before it.
churn_stop() {
  [ -f "$churn_log" ] && [ "$(tail -n 1 "$churn_log")" = "$round_id $round_of" ] || return 0
  if has_row_three "$churn_rows" && has_row_three "$previous_rows" && ! owner_answered; then
    stop churn "a fix needed a fix in round $round_id and in the round before it. A first churn on this change is a decision, a later one a stop for the user (pr-autopilot step 6); then record the way out as an 'Owner: ' line in $record"
  fi
}

require_attacks() {
  local missing
  [ -f "$decision_log" ] || return 0
  missing=$(unattacked_entries "$decision_log")
  [ -z "$missing" ] ||
    stop record "$(printf '%s: autopilot entries with no Attack: line (pr-autopilot Deciding step 3)\n%s' "$decision_log" "$missing")"
}

# The previous round's commit, when the reviewed tree descends from it without a merge and the default
# branch's part of the branch has not moved since: a fast-forward brings its code in mergelessly.
delta_base() { # <reviewed commit> <the branch commit it stands for>
  git cat-file -e "$1^{commit}" 2>/dev/null || return 1
  git merge-base --is-ancestor "$2" HEAD 2>/dev/null || return 1
  [ -z "$(git rev-list --merges "$2..HEAD")" ] || return 1
  git merge-base --is-ancestor "$(git merge-base "origin/$base_branch" HEAD)" "$2"
}

git worktree prune
round_dir=$(mktemp -d "$(cd /tmp && pwd -P)/pr-autopilot-${pr:-none}-XXXXXX")
trap 'rm -rf "$round_dir"' EXIT
mkdir "$round_dir/out"
tree="$round_dir/tree"
# The flags keep the runner's git config (color, prefixes, external diff) out of the patch.
diff_flags=(--no-color --no-ext-diff --src-prefix=a/ --dst-prefix=b/)
reviewed_head=$(git rev-parse HEAD)

require_attacks
case $mode in
  first)
    [ -n "$pr" ] || { echo "no open PR for this branch" >&2; exit 2; }
    [ -z "$last" ] || { echo "round one is recorded at $last: run next" >&2; exit 2; }
    require_triage
    churn_stop
    level=high target=$pr ;;
  next)
    [ -n "$pr" ] || { echo "no open PR for this branch" >&2; exit 2; }
    [ -n "$last" ] || { echo "no recorded round for PR $pr: run first" >&2; exit 2; }
    require_triage
    churn_stop
    if [ "$last" = "$reviewed_head" ]; then echo "nothing committed since the last round"; exit 0; fi
    level=medium target="$last..HEAD"
    # A merge or a rebase brings the default branch's commits into the range, so review the PR's own diff instead.
    merges=
    ! git merge-base --is-ancestor "$last" HEAD || merges=$(git rev-list --merges "$last..HEAD")
    if ! git merge-base --is-ancestor "$last" HEAD || [ -n "$merges" ]; then
      target=$pr
    fi ;;
  local)
    require_triage
    churn_stop
    # The snapshot is the working tree as it would be committed, so untracked files must be added
    # or ignored first. The local Claude files are exempt: they are never committed.
    untracked=$(git ls-files --others --exclude-standard | grep -vxE '\.claude/settings\.local\.json|CLAUDE\.local\.md' || true)
    [ -z "$untracked" ] || { printf 'untracked files: add or ignore them first\n%s\n' "$untracked" >&2; exit 2; }
    # Built in a copy of the real index, so staged new files are kept and the real index untouched.
    cp "$(git rev-parse --git-path index)" "$round_dir/index"
    reviewed_head=$(
      export GIT_INDEX_FILE="$round_dir/index"
      git add -u
      git commit-tree --no-gpg-sign "$(git write-tree)" -p HEAD -m "fresh-review.sh local snapshot ${round_dir##*/}"
    )
    git fetch -q origin "$base_branch"
    previous=$last previous_of=$pr
    [ ! -f "$round_file" ] || read -r previous previous_of <"$round_file"
    # A snapshot is not on the branch, so the branch must descend from the commit it was taken on.
    anchor=$previous
    [ "$previous_of" != local ] || anchor="$previous^"
    if [ -n "$previous" ] && delta_base "$previous" "$anchor"; then
      level=medium base=$previous
    else
      level=high base=$(git merge-base "origin/$base_branch" HEAD)
    fi ;;
esac

reviewed_tree=$(git rev-parse "$reviewed_head^{tree}")
if [ "$mode" = local ] && [ -z "$body_file" ] && [ "$reviewed_tree" = "$(git rev-parse "$base^{tree}")" ]; then
  touch "$state_dir/local-reviewed-$reviewed_tree"
  echo "nothing changed since $base"; exit 0
fi
if [ "$mode" != local ]; then
  pr_head=$(gh pr view "$pr" --json headRefOid --jq .headRefOid)
  [ "$pr_head" = "$reviewed_head" ] || { echo "local HEAD is not the PR head: push first" >&2; exit 2; }
  # The host's Gate 3 under pr-autopilot: the PR head a round reviews has had a local review.
  [ -f "$state_dir/local-reviewed-$reviewed_tree" ] ||
    stop unreviewed "no fresh-review.sh local run reviewed the tree at $reviewed_head: run it, triage, then run this again; commit and push first only if something changed"
fi
git worktree add -q --detach "$tree" "$reviewed_head"
trap 'git worktree remove --force "$tree" >/dev/null 2>&1 || true; rm -rf "$round_dir"' EXIT

# The reviewer gets the host instructions as they stand in the reviewed tree.
: >"$round_dir/instructions.md"
while IFS= read -r file; do
  [ -n "$file" ] && [ -f "$tree/$file" ] || continue
  { cat "$tree/$file"; echo; } >>"$round_dir/instructions.md"
done <<<"$(cfg '.instructionFiles[]?' $'CLAUDE.md\nAGENTS.md')"
[ -s "$round_dir/instructions.md" ] || {
  echo "no host instruction file in the reviewed tree (config instructionFiles): add one with HOST-CONTRACT.md's sections" >&2
  exit 2
}

if [ "$mode" = local ]; then
  git diff "${diff_flags[@]}" "$base" "$reviewed_head" >"$round_dir/diff.patch"
elif [ "$target" = "$pr" ]; then
  gh_base=$(gh pr view "$pr" --json baseRefName --jq .baseRefName)
  git fetch -q origin "$gh_base"
  git diff "${diff_flags[@]}" "origin/$gh_base...$reviewed_head" >"$round_dir/diff.patch"
else
  git diff "${diff_flags[@]}" "${target%HEAD}$reviewed_head" >"$round_dir/diff.patch"
fi
if [ -n "$pr" ]; then
  fetch_pr_context "$round_dir"
  context="In $round_dir, diff.patch holds the change under review, pr.json the PR title and description, threads.json the PR's review threads with their replies, reviews.json the earlier review bodies, and comments.json the PR conversation comments."
else
  context="In $round_dir, diff.patch holds the change under review. There is no PR yet."
fi
if [ -n "$body_file" ]; then
  cp "$body_file" "$round_dir/body.md"
  context="$context body.md holds the PR description this change will carry, in place of any in pr.json."
fi
if [ "$mode" = local ] && [ -f "$decision_log" ]; then
  cp "$decision_log" "$round_dir/decisions.md"
  context="$context decisions.md holds the change's decision log, each decision with its reasons."
fi
context="$context Where the change fixes a defect, its description's Same defect elsewhere section, or its decision log, names the mistake as a property and the searches run: a site with that property the searches missed is a finding."
payload="$round_dir/out/review.json"
out="$state_dir/review-${pr:-none}-$mode-$(date +%Y%m%d-%H%M%S).json"
if [ "$mode" = local ]; then
  command="/code-review $level"
  where="The working directory is a snapshot of the change, uncommitted parts included."
else
  command="/code-review $level $target --comment"
  where="The working directory is the reviewed commit."
fi

run_claude "$command

Do not post. Write the review you would post, as the JSON body for POST /repos/$repo_slug/pulls/${pr:-0}/reviews (body, and comments with path, line, side, body), to $payload; the caller handles it. Always write that file: with no findings, write {\"body\": \"\", \"comments\": []}. You have no shell; read files with Read, Grep and Glob. $where $context" "$out"
jq -r '.result' "$out"

if ! findings=$(jq -e '(.comments // [] | length) + (if (.body // "") == "" then 0 else 1 end)' "$payload" 2>/dev/null); then
  echo "broken round: $payload is missing or not a review body" >&2; exit 1
fi

if [ "$mode" = local ]; then
  cp "$payload" "${out%.json}-findings.json"
  touch "$state_dir/local-reviewed-$reviewed_tree"
  jq -r '"\(.comments // [] | length) '"$findings"'"' "$payload" >"$state_dir/findings-local-$reviewed_head"
  if [ "$reviewed_tree" = "$(git rev-parse "$base^{tree}")" ]; then
    record_round "$reviewed_head" local no-code
  else
    record_round "$reviewed_head" local
  fi
  echo "local level=$level base=$base findings=$findings (not posted): ${out%.json}-findings.json"
  [ "$findings" = 0 ] || echo "triage record, before any edit: $state_dir/triage-local-$reviewed_head.md"
  exit 0
fi

if [ "$findings" != "0" ]; then
  jq --arg sha "$reviewed_head" '. + {commit_id: $sha, event: "COMMENT"}' "$payload" >"$round_dir/post.json"
  if ! gh api "repos/{owner}/{repo}/pulls/$pr/reviews" --input "$round_dir/post.json" --jq .html_url; then
    # GitHub rejects the whole review when one comment's line is outside the diff.
    jq '.body = ([.body // ""] + [.comments[]? | "**\(.path) line \(.line)**\n\n\(.body)"]
      | map(select(. != "")) | join("\n\n---\n\n")) | del(.comments)' "$round_dir/post.json" >"$round_dir/post-folded.json"
    gh api "repos/{owner}/{repo}/pulls/$pr/reviews" --input "$round_dir/post-folded.json" --jq .html_url
  fi
  echo "pr=$pr findings=$findings posted=yes"
else
  echo "pr=$pr findings=0 posted=no (nothing to post)"
fi
jq -r '"\(.comments // [] | length) '"$findings"'"' "$payload" >"$state_dir/findings-$pr-$reviewed_head"
echo "$reviewed_head" >"$state_dir/last-reviewed-$pr"
record_round "$reviewed_head" "$pr"
