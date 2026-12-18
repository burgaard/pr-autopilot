#!/usr/bin/env bash
# Usage: status.sh <issue> [<status>]. Prints the issue's Status on the configured Projects board,
# empty when it is not on the board; with <status>, an exact option name, sets it instead.
# With no board configured (.board in .claude/pr-autopilot.json), prints nothing and exits 0.
set -euo pipefail

issue=${1:?usage: status.sh <issue> [<status>]}
status=${2:-}
# shellcheck source=config.sh
. "$(dirname "${BASH_SOURCE[0]}")/config.sh"

board=$(cfg .board.number "")
[ -n "$board" ] || exit 0
owner=$(cfg .board.owner "")
[ -n "$owner" ] || owner=$(gh repo view --json owner --jq .owner.login)
field=$(cfg .board.field "Status")

if [ -z "$status" ]; then
  # Project numbers are unique per owner only, so match the owner too: an organization or a user.
  query='query($owner:String!,$name:String!,$n:Int!,$field:String!){repository(owner:$owner,name:$name){issue(number:$n){projectItems(first:20){nodes{project{number owner{... on Organization{login} ... on User{login}}} fieldValueByName(name:$field){... on ProjectV2ItemFieldSingleSelectValue{name}}}}}}}'
  gh api graphql -F owner='{owner}' -F name='{repo}' -F n="$issue" -f field="$field" -f query="$query" --jq \
    ".data.repository.issue.projectItems.nodes[] | select(.project.number == $board and (.project.owner.login | ascii_downcase) == (\"$owner\" | ascii_downcase)) | .fieldValueByName.name // empty"
  exit 0
fi

project_id=$(gh project view "$board" --owner "$owner" --format json --jq .id)
fields=$(gh project field-list "$board" --owner "$owner" --format json)
field_id=$(jq -r --arg f "$field" '.fields[] | select(.name == $f) | .id' <<<"$fields")
option_id=$(jq -r --arg f "$field" --arg s "$status" '.fields[] | select(.name == $f) | .options[] | select(.name == $s) | .id' <<<"$fields")
if [ -z "$option_id" ]; then
  echo "no $field option named '$status'; the options are:" >&2
  jq -r --arg f "$field" '.fields[] | select(.name == $f) | .options[].name' <<<"$fields" >&2
  exit 1
fi

# item-add returns the existing item when the issue is already on the board.
issue_url=$(gh issue view "$issue" --json url --jq .url)
item_id=$(gh project item-add "$board" --owner "$owner" --url "$issue_url" --format json --jq .id)
gh project item-edit --id "$item_id" --project-id "$project_id" --field-id "$field_id" --single-select-option-id "$option_id" >/dev/null
echo "#$issue: $status"
