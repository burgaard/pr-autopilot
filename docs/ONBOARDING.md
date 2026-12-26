# Onboarding

This guide takes a repo from nothing to its first PR made by `/pr-autopilot`. Allow an afternoon:
most of it goes into the instruction file, which is worth the time.

**Before you start, read the short version of where quality comes from.** The autopilot does the
implementing, testing and reviewing. Three things stay yours, and they decide how good the result
is:

1. **Write issues with clear goals.** [WRITING-ISSUES](WRITING-ISSUES.md)
2. **Make the principles clear and easy to read**, for changes in your critical areas.
   [WRITING-PRINCIPLES](WRITING-PRINCIPLES.md)
3. **Read the final report before merging.** [REVIEWING-THE-PR](REVIEWING-THE-PR.md)

## 1. Prerequisites

| Tool | Tested with | Why |
|---|---|---|
| Claude Code, with the `claude` CLI logged in | 2.1.348 | runs the skills; the review rounds run `claude -p` headless |
| `gh`, logged in with the `repo` scope (and `project` for a board) | 2.97.0 | issues, PRs, review threads, labels |
| `git` | 2.31 or later (tested on 2.54) | the state folder needs `rev-parse --path-format` |
| `jq` | 1.7.1 | the scripts parse JSON with it |
| `curl` | any | Slack notifications only |

The scripts run under the bash 3.2 that ships with macOS, and under Linux bash.

A repo on GitHub, with a remote named `origin`. On a private repo, branch protection needs a paid
GitHub plan; see step 6.

## 2. Install the skills

Copy every folder under `skills/` into your repo's `.claude/skills/`:

```sh
git clone https://github.com/burgaard/pr-autopilot /tmp/pr-autopilot
mkdir -p .claude/skills
cp -R /tmp/pr-autopilot/skills/* .claude/skills/
```

`pr-autopilot` uses six of them. `autopilot-onboard` sets the repo up and holds `HOST-CONTRACT.md`;
`topic-backfill` and `topic-file-editing` write and maintain topic files. `steward` sets the rules
PR Steward, `/ship` and `/steward` follow for every developer in the repo: if the repo already has a
`.claude/skills/steward/SKILL.md`, the copy overwrites it, so merge the two by hand or leave it out.
Commit them: every developer and every review round reads the same copy.

**`/autopilot-onboard` does most of steps 3 to 8 with you.** Commit or set aside any work in
progress, start a new Claude Code session in the repo, and run it. It reads the repo first: CI,
your lint and test commands (which it runs once, asking before any that reach containers, a
database, the network or a paid service), commit style, branch protection, labels, your instruction
file and settings. Then it asks what the code can't tell it, such as what in your repo can't be
rebuilt and where your critical areas are. It drafts the instruction-file sections, config, review
angles and permission guards as one diff, and applies only what you approve. It never commits, and
never asks for a secret. Three things stay yours, and it tells you exactly what to do for each:
branch protection (step 6), the webhook in your own settings (step 7), and the dry run (step 8),
after you've merged the setup. Later, `/autopilot-onboard --check` reports what has drifted.

The steps below are the manual path, and what the skill does with you.

## 3. Write the host contract into your instruction file

The skills cite rules they don't contain. Those rules live in your instruction file (`CLAUDE.md`,
`AGENTS.md`, or whichever your harness loads every session), under the headings
[`HOST-CONTRACT.md`](../skills/autopilot-onboard/HOST-CONTRACT.md) lists. **Keep the headings exactly as written**: the
skills find each section by its heading text.

Each section in `HOST-CONTRACT.md` has a starter. Paste them in, then make these yours:

1. **Quality gates**: your real lint and test commands. Run each once to check it works.
2. **Never do these**: add the actions in your repo that destroy what can't be rebuilt (a shared
   database, a production resource). [CUSTOMIZING](CUSTOMIZING.md#never-do-these) has examples.
3. **Critical areas**: the outcomes where a mistake costs money, data or trust. These are where the
   autopilot stops to agree principles with you before any code. Name the outcome, not the files.
   [CUSTOMIZING](CUSTOMIZING.md#critical-areas) has examples.
4. **Topic Map**: leave it out if you have no architecture notes. Once the setup is merged,
   `/topic-backfill` drafts the first ones from the repo's history, and audits past fixes for live
   bugs. The drafts are a starting point: the rules that matter come from your answers to its
   questions about how each area should work.

The rest of the starters work as written. [`RULES-FOR-RULES.md`](../RULES-FOR-RULES.md) explains
why the file is shaped this way.

## 4. Configure (optional)

Everything has a default. To change one, create `.claude/pr-autopilot.json` with only the keys you
change; your notifier goes in your own file instead (step 7). The keys are in [`skills/pr-autopilot/README.md`](../skills/pr-autopilot/README.md#configuration),
and [CUSTOMIZING](CUSTOMIZING.md) explains when you'd change each.

Create the ready label once:

```sh
gh label create "Ready to Merge" --color 0e8a16
```

## 5. Guard what must never happen

Your *Never do these* list is read, not enforced. In testing, a session ran `git checkout -p`
against it. What is enforced is your session's permissions. Put these in `.claude/settings.json`:

```json
{
  "permissions": {
    "deny": ["Bash(gh pr merge:*)", "Bash(git push --force:*)", "Bash(git push -f:*)",
             "Bash(git push --force-with-lease:*)", "Bash(git stash:*)"],
    "ask": ["Bash(git checkout:*)", "Bash(git restore:*)", "Bash(git reset:*)", "Bash(git clean:*)"]
  }
}
```

Settings load when a session starts, so start a new session after changing them.

These rules match command prefixes, so they have gaps: `gh api -X PUT repos/{owner}/{repo}/pulls/<n>/merge`
merges without `gh pr merge`, and `git push origin +<branch>` force-pushes without `--force`. The
autopilot uses neither, and branch protection (step 6) is the backstop.

## 6. Protect the default branch

In GitHub's branch protection for your default branch, require:

- **a pull request before merging**, so nothing reaches it without a PR;
- **conversation resolution**, so the threads the autopilot hands you have to be read before merging;
- **your CI checks**, so a red PR can't merge;
- **no bypassing** ("Do not allow bypassing the above settings"). Without it, the rules don't apply
  to repository admins, which usually includes whoever runs the autopilot.

## 7. Notifications (optional, recommended)

The autopilot tells you when it needs you, when it has decided something customers will notice, and
when a PR is ready. Without
notifications you only find out by looking at the session. Put the `notify` object in your own
`~/.claude/pr-autopilot.json`, where it replaces the repo's whole: the repo's file is shared, and a
notifier set there runs for everyone. Two backends:

- **Slack**: an incoming webhook. Setup in
  [`skills/pr-autopilot/README.md`](../skills/pr-autopilot/README.md#slack-notifications).
- **A command of your own**: run by `sh -c`, with the message on stdin and `PR_AUTOPILOT_KIND`,
  `PR_AUTOPILOT_BRANCH` and others in its environment. On macOS, this one passes the message as an
  argument, so quotes in it can't break the script:

  ```json
  { "notify": { "backend": "command",
      "command": "osascript -e 'on run argv' -e 'display notification (item 1 of argv) with title (item 2 of argv)' -e 'end run' \"$(cat)\" \"pr-autopilot: $PR_AUTOPILOT_KIND ($PR_AUTOPILOT_BRANCH)\"" } }
  ```

  macOS Focus or Do Not Disturb hides these banners; they still land in Notification Center.

Test with `.claude/skills/pr-autopilot/notify.sh needs-you 'setup test, ignore'`.

## 8. A dry run

Pick a small open issue, start a new Claude Code session in the repo, and run:

```
/pr-autopilot --dry-run <issue number>
```

A dry run plans, implements, runs the gates, a local review round and the project review, in a new
worktree on a local branch it never pushes. It files, edits, pushes and notifies nothing. At the end
it reports the commit message, PR title and body, and decision log it would have used, and the two
commands that remove the worktree. Your checkout is left as it was.

What to look for:

- **Did it find your lint and test commands?** If a gate failed to run, fix *Quality gates*.
- **Did it route the issue as you expected?** A change in a critical area should stop with a
  principles document. A small change should go straight through.
- **Does the PR body read well?** This is what you'll review on every PR.

## 9. Your first real run

Pick a small, well-written issue ([WRITING-ISSUES](WRITING-ISSUES.md)) and run:

```
/pr-autopilot <issue number>
```

What happens:

1. **In-flight checks.** It stops if the issue is assigned to someone else, the board shows it in
   progress or in review, or your working tree has changes it didn't make. Otherwise it creates the
   branch, checks that the issue is open and that no other PR or pushed branch claims it, and
   assigns the issue to you.
2. **The plan.** A change in a critical area stops with a principles document
   ([WRITING-PRINCIPLES](WRITING-PRINCIPLES.md)). Anything else goes straight on.
3. **You answer**, when it stopped. "ok" accepts every recommendation in that stop. Otherwise answer by question
   number, in your own words.
4. **Implementation**, the gates, a local review round before every push, and the project review.
5. **The PR.** It pushes, opens the PR, and posts its decision log as a PR comment.
6. **Review rounds.** Each round runs `/code-review` in a fresh headless session that knows nothing
   of this one, posts findings as PR comments, then the autopilot triages, fixes, replies, and runs
   the next. The loop ends on a round with no new finding.
7. **CI**, then the ready label and a notification. It then watches the PR until you merge or close
   it, and resolves conflicts with the default branch.

Cost: across 77 measured review rounds, a round cost a median of $6.54 in model usage, and the local
rounds before each push made up most of the total. A whole PR, counting planning, implementing,
attacks and every review round, cost a median of about $67 across 52 PRs.

## 10. Stops: what they look like

A stop ends the turn with a numbered list of questions, a recommendation for each, and what "ok"
picks. Examples of when it stops:

- the principles for a critical change, or the wording of legal text;
- something only you can provide: a production query's result that would change the design, a login,
  which of two issues is meant;
- a permission your *Never* list reserves;
- a doubt whether something exposes another account's data, or a choice a later release can't undo;
- every option for a decision has been knocked out.

Otherwise it does not stop for plans, design choices, scope calls or review triage. Those it decides,
attacks and writes down for you to read in the PR.

## 11. Resuming

If a session ends mid-run, start a new one and run `/pr-autopilot <PR number>`, or
`/pr-autopilot <issue number>` before the PR exists. It works out where it was from the branch, the
PR, its threads and the state under `.git/pr-autopilot/`, never from memory.

## 12. Running several at once

Each session works on its own issue, in its own checkout or worktree. The assignee check stops a
second session from taking an issue someone else has. Two of your own sessions that start the same
issue before either pushes can both pass it; a Projects board closes most of that gap
([CUSTOMIZING](CUSTOMIZING.md#a-projects-board)).

## Next

- [CUSTOMIZING](CUSTOMIZING.md): tune the instruction file, review angles and thresholds.
- [HOW-IT-WORKS](HOW-IT-WORKS.md): the loop, the state files and the safety model.
- [TROUBLESHOOTING](TROUBLESHOOTING.md): stops, exit codes and common failures.
