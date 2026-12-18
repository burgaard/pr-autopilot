# Security

## Reporting a vulnerability

Report it privately through GitHub's *Security → Report a vulnerability* on this repository. Please
don't open a public issue for it.

## What to know before you run it

### The autopilot commits and pushes on your behalf

It runs with your `git` and `gh` credentials. Back the rules it must never break with permission
rules, not only with your instruction file: deny `gh pr merge`, force pushes and `git stash`, and
make destructive git commands ask first ([ONBOARDING](docs/ONBOARDING.md#5-guard-what-must-never-happen)).
Protect your default branch so nothing reaches it without a PR, passing checks and resolved
conversations.

A permission rule guards the commands Claude runs, not what a script it runs does.

### PR comments are untrusted input

Each review round reads the PR's threads and comments, and the main session reads the reviewer's
output and the threads to triage them. Anyone who can comment on the PR writes into that input. **On
a public repository, treat PR comments as untrusted**: a comment can carry instructions aimed at the
model.

What limits the damage:

- the headless reviewer has no shell, no web access, and writes only to its own output folder;
- it runs without your user or project settings, so it has none of your permissions;
- the main session treats findings as evidence, never as direction (`pr-review-triage` §2), and each
  decision is attacked by a subagent that sees the options and evidence, not the session's
  reasoning;
- the autopilot never merges; you read the PR before you do.

What doesn't: the main session has your permissions, and it reads the comments. If your repo
accepts PR comments from anyone, consider restricting interactions on PRs the autopilot works on,
or run it only on private repos.

### The webhook URL is a secret

Anyone with a Slack incoming-webhook URL can post to its channel. Keep it in each developer's
`~/.claude/settings.json`, never in the repo, and never print it in a session or a log. If it leaks,
revoke it in the Slack app settings and create a new one.

### The Slack users file holds member IDs

`.claude/pr-autopilot-slack-users.json` maps GitHub logins to Slack member IDs. In a public
repository, decide whether you want those IDs published; otherwise set `notify.slackUsers` to an
absolute path outside the repo.
