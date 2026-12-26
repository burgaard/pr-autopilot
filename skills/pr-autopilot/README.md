# pr-autopilot setup

`/pr-autopilot` takes an issue to a reviewed PR labelled ready to merge. It never merges. Before the
first run:

1. **Install the skills.** Copy every folder under `skills/` into your repo's `.claude/skills/`.
   `pr-autopilot` uses `pr-review-triage`, `issue-filing`, `issue-scoping`, `core-logic-contract` and
   `project-review`. `autopilot-onboard` sets the repo up: run `/autopilot-onboard` to do steps 2, 4
   and 5 with you. `steward/` sets PR Steward's and `/steward`'s rules for the whole repo: if the repo
   already has a `.claude/skills/steward/SKILL.md`, merge the two by hand or leave it out.
2. **Add the host contract.** Your instruction file (`CLAUDE.md`, `AGENTS.md`, …) needs the sections
   `autopilot-onboard/HOST-CONTRACT.md` lists, under those exact headings. Its starters are a working first draft.
3. **Tools.** Claude Code with the `claude` CLI logged in, `gh` (logged in, with the `repo` scope;
   add `project` if you use a board: `gh auth refresh -s project`), `git` 2.31 or later, `jq`, `curl`.
4. **The ready label.** Create it once: `gh label create "Ready to Merge" --color 0e8a16`, or the
   name you set as `readyLabel`.
5. **Guard what the rules forbid.** Your *Never do these* list is read, not enforced: in testing, a
   session ran `git checkout -p` against it. Your session's permissions are enforced. In
   `.claude/settings.json`, deny what must never run, and make the destructive git commands your
   rules allow with approval ask first:

   ```json
   {
     "permissions": {
       "deny": ["Bash(gh pr merge:*)", "Bash(git push --force:*)", "Bash(git push -f:*)",
                "Bash(git push --force-with-lease:*)", "Bash(git stash:*)"],
       "ask": ["Bash(git checkout:*)", "Bash(git restore:*)", "Bash(git reset:*)", "Bash(git clean:*)"]
     }
   }
   ```

   A permission rule guards the commands Claude runs, not what a script it runs does.

   Branch protection on the default branch should require a PR, passing checks and resolved
   conversations, with bypassing off so it applies to admins too: step 8 relies on resolved
   conversations for the threads it hands you.
6. **Try it without side effects:** `/pr-autopilot --dry-run <issue number>` plans, implements,
   runs a local review round and `project-review` in a new worktree on a local branch, and reports
   what it would commit and open. Your checkout is left as it was.

## Configuration

Everything is optional. Put the settings you change in `.claude/pr-autopilot.json`
(`pr-autopilot.example.json` has them all):

| Key | Default | Read by |
|---|---|---|
| `defaultBranch` | the repo's default branch, from `gh repo view` | all steps, `fresh-review.sh` |
| `instructionFiles` | `["CLAUDE.md", "AGENTS.md"]`, each used if present | `fresh-review.sh`, which gives them to the reviewer |
| `reviewModel` | `opus` | `fresh-review.sh` |
| `readyLabel` | `Ready to Merge` | steps 8 and *Resuming* |
| `commitStyle.summary` | a past-tense summary line (`Fixed …`, `Added …`) | step 5 |
| `commitStyle.reviewRound` | `Addressed review comments` | step 6 |
| `board.number`, `board.owner`, `board.field`, `board.inProgress`, `board.inReview`, `board.backlog` | no board; owner defaults to the repo owner, field to `Status`, options to `In progress` / `In review` / `Backlog` | `status.sh` |
| `deployment.environment` | none: a blocker counts as done once closed by a merged PR | `blockers.sh` |
| `notify.backend` | `none` | `notify.sh`: `none`, `slack-webhook` or `command` |
| `notify.command` | | the `command` backend: gets the message on stdin, and `PR_AUTOPILOT_KIND` (`needs-you`, `decided` or `ready`), `_CHECKOUT`, `_BRANCH`, `_PR_URL`, `_SESSION` in its environment. A tested macOS one is below the table |
| `notify.webhookEnv` | `PR_AUTOPILOT_SLACK_WEBHOOK_URL` | the `slack-webhook` backend: the env var holding the URL |
| `notify.slackUsers` | `.claude/pr-autopilot-slack-users.json` | the `slack-webhook` backend: GitHub login → Slack member ID, for mentions |

**Standing answers** go in `.claude/pr-autopilot-answers.md`: a numbered list of questions you have
already settled, which the autopilot cites instead of asking.

**A `notify` object in your own `~/.claude/pr-autopilot.json` replaces the repo's whole**: every
`notify` key then comes from yours or its default, never from the repo's, so a backend from one file
never runs with a command from the other. `"notify": {}` turns notifications off for you. The repo's
file is shared, so a notifier there runs for everyone who runs the autopilot in the repo; set yours
in your own file, and in the repo only one the whole team shares. In your own file, a relative
`notify.slackUsers` is relative to that file. Every other key comes from the repo's file only, and
either file failing to parse stops the script that reads it.

A macOS notification through the `command` backend, passing the message as an argument so quotes in
it can't break the script. Put it in your own file: in the repo's, it runs on every machine that
runs the autopilot:

```json
{ "notify": { "backend": "command",
    "command": "osascript -e 'on run argv' -e 'display notification (item 1 of argv) with title (item 2 of argv)' -e 'end run' \"$(cat)\" \"pr-autopilot: $PR_AUTOPILOT_KIND ($PR_AUTOPILOT_BRANCH)\"" } }
```

## A board guards against two of your own sessions taking one issue

Step 1 stops if the issue is assigned to anyone but you, or if another open PR or pushed branch
already claims it. Two sessions of your own that start the same issue before either pushes pass all
three: the assignee is you, and nothing is pushed yet. With a board configured, the first session
moves the issue to the in-progress status as soon as its checks pass, and a second that starts later
stops on it. Two that check within the same few seconds can still both pass. If you run several
sessions in parallel, configure a board (`board.*`, and the `project` scope on `gh`).

## Slack notifications

![Two Slack messages in a #pr-autopilot channel. "Needs you" names the repo and branch and asks one question, with a link to the Claude session. "Ready to merge" links the PR, lists what was decided without you with the decision-log entry for each, says which review threads were checked, and links the Claude session.](../../docs/images/slack-notifications.png)

1. At <https://api.slack.com/apps>, create an app from scratch, turn on **Incoming Webhooks**, add one
   to the channel the notifications go to, and copy its URL.
2. The URL is a secret: anyone holding it can post to the channel. Put it in each developer's
   `~/.claude/settings.json`, never in the repo:

   ```json
   { "env": { "PR_AUTOPILOT_SLACK_WEBHOOK_URL": "<the webhook URL>" } }
   ```

3. Set `"notify": { "backend": "slack-webhook" }` in your own `~/.claude/pr-autopilot.json`, or in
   the repo's `.claude/pr-autopilot.json` when every developer has the variable.
4. For mentions, map each GitHub login (`gh api user --jq .login`) to a Slack member ID (Slack: your
   profile → ⋮ → Copy member ID) in `.claude/pr-autopilot-slack-users.json`:
   `{ "your-github-login": "<member ID>" }`. A webhook mentions only by member ID.
5. Check it: `.claude/skills/pr-autopilot/notify.sh needs-you 'setup test, ignore'`.

## State

Each branch's round state is a folder under `pr-autopilot/branches/` in the main git folder, shared by
every worktree: review outputs, triage records and the decision log. A run reads only its own
branch's folder. `state.sh prune` removes the folders of deleted branches, and each run starts with
it; `state.sh prune --legacy` also clears the flat files older versions left in `pr-autopilot/`.
Nothing there is committed; the decision log is also posted as a PR comment, so a lost clone can
resume from the PR.
