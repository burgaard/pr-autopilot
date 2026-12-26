# Changelog

First release as `pr-autopilot`.

- `pr-autopilot`: takes an issue to a reviewed PR labelled ready to merge, with a `--dry-run` mode.
- `autopilot-onboard`: sets up a repo for the autopilot, or checks one for drift.
- `issue-scoping`, `core-logic-contract` and `project-review`, ported as generic skills.
- `pr-review-triage` and `issue-filing`, updated from the versions published here before.
- `steward`: house rules for `/ship`'s watch, `/steward` and PR Steward, so they judge findings by `pr-review-triage`. pr-autopilot's PR body opens with PR Steward's disable marker, so the two never push to one branch.
- `HOST-CONTRACT.md`: the instruction-file sections the skills cite.
- `topic-backfill`: audits past fixes for unfixed sibling sites, and drafts a repo's first topic files from its history.
- `topic-file-editing`, ported as a generic skill, with `check-topic-docs.sh` (`TRIGGER_MAX_LINES` flags a Topic Map trigger naming a whole directory or long file).
- A PR that fixes a defect carries *Same defect elsewhere*: the mistake as a property, the searches run for other sites with it (`issue-scoping` §4), and each site's outcome. Review rounds check for a site the searches missed.
- State is kept per branch, in `pr-autopilot/branches/<branch>/`: a run reads only its own, so a dry run's decisions never reach a later real run. `state.sh prune` removes the state of deleted branches; each run does it when it starts. `state.sh move <old-branch>` carries a renamed branch's state along.
- A `notify` object in your own `~/.claude/pr-autopilot.json` replaces the repo's.
- Stops only for the principles of a critical change, legal text, what only the user has, a possible cross-account exposure, a choice a later release can't undo, and a decision with no option left. Ordinary plans, repeated churn, and gaps or conflicts found after the principles are approved are decided and logged.
- `.claude/pr-autopilot-answers.md`: standing answers, cited instead of asked again.
- `notify.sh decided`: tells the user about a decision customers will notice, without stopping. `notify.sh` refuses to send a branch's earlier stop message again.
- `watch.sh`: waits for a blocker's deployment, and watches a ready PR for conflicts until it is merged or closed.
- `docs/EXAMPLE-PR.md`: a real PR description and decision log, annotated.
- Docs: onboarding, the three walkthroughs, customizing, how it works, troubleshooting, security.
