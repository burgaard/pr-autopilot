#!/usr/bin/env bash
# Usage: blockers.sh <issue>. Prints each issue blocking <issue> that is not yet done, and exits 1 if
# there is one, 2 when a gh call failed. Done: closed by a merged PR and, when .deployment.environment is configured, that
# PR's merge commit is contained in the environment's latest successful deployment.
set -euo pipefail

issue=${1:?usage: blockers.sh <issue>}
# shellcheck source=config.sh
. "$(dirname "${BASH_SOURCE[0]}")/config.sh"
environment=$(cfg .deployment.environment "")

deployed_sha=""
if [ -n "$environment" ]; then
  ids=$(gh api -X GET "repos/{owner}/{repo}/deployments" -f environment="$environment" -f per_page=30 --jq '.[].id') || exit 2
  for id in $ids; do
    state=$(gh api "repos/{owner}/{repo}/deployments/$id/statuses?per_page=1" --jq '.[0].state // ""') || exit 2
    if [ "$state" = success ]; then
      deployed_sha=$(gh api "repos/{owner}/{repo}/deployments/$id" --jq .sha) || exit 2
      break
    fi
  done
fi

query='query($owner:String!,$name:String!,$n:Int!){repository(owner:$owner,name:$name){issue(number:$n){blockedBy(first:50){nodes{number state closedByPullRequestsReferences(first:5,includeClosedPrs:true){nodes{number mergeCommit{oid}}}}}}}}'
# Assigned first: a failure inside process substitution escapes set -e and would read as no blockers.
rows=$(gh api graphql -F owner='{owner}' -F name='{repo}' -F n="$issue" -f query="$query" --jq \
  '.data.repository.issue.blockedBy.nodes[] | [.number, .state, ([.closedByPullRequestsReferences.nodes[] | .mergeCommit.oid // empty][0] // "")] | @tsv') || exit 2

pending=0
while IFS=$'\t' read -r number state merge; do
  [ -n "$number" ] || continue
  if [ "$state" != CLOSED ]; then
    reason="still open"
  elif [ -z "$merge" ]; then
    reason="closed without a merged PR: check by hand"
  elif [ -z "$environment" ]; then
    continue
  elif [ -z "$deployed_sha" ]; then
    reason="no successful $environment deployment found"
  else
    status=$(gh api "repos/{owner}/{repo}/compare/$merge...$deployed_sha" --jq .status) || exit 2
    case $status in ahead | identical) continue ;; esac
    reason="merged, not yet deployed to $environment"
  fi
  echo "#$number: $reason"
  pending=1
done <<<"$rows"

exit $pending
