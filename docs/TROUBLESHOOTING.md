# Troubleshooting

The autopilot handles most of these itself: the skill tells it what each exit code and stop means.
This page is for when you're reading a session's output and want to know why it stopped, or when a
setup step fails.

## `fresh-review.sh` stops (exit 3)

| Line | Meaning | What happens next |
|---|---|---|
| `pr-autopilot-stop: record` | The previous round's triage record is missing, doesn't classify every inline finding, or lacks its `Churn signals firing:` line; or a decision-log entry has no `Attack:` line. | The autopilot writes what's missing and runs the round again. If you see this repeatedly, the session may have lost track: resume it. |
| `pr-autopilot-stop: unreviewed` | A `first` or `next` round was asked to review a pushed tree that no `local` round reviewed. | The autopilot runs `local` on that tree, triages, then runs the round. |
| `pr-autopilot-stop: churn` | Fixes needed fixes in two consecutive rounds. | The first time, the autopilot decides the way out (settle the requirement, split the work, cut). The second time, it stops for you: read the cold subagent's analysis in the stop and decide. |

## `fresh-review.sh` preconditions (exit 2)

| Message | Fix |
|---|---|
| `no open PR for this branch` | `first`/`next` need a PR. Before the PR exists, only `local` runs. |
| `round one is recorded at …: run next` | Round one already ran; later rounds are `next`. |
| `no recorded round for PR …: run first` | The reverse. |
| `local HEAD is not the PR head: push first` | The round reviews the PR head; push the commit first. |
| `untracked files: add or ignore them first` | `local` reviews the tree as it would be committed. Add the files, or put them in `.gitignore`. |
| `detached HEAD: check out the PR's branch` | Check out the branch. |
| `no host instruction file in the reviewed tree` | The reviewer found none of `instructionFiles` in the committed tree. Commit your `CLAUDE.md` (or set `instructionFiles`). |
| `pr-autopilot: run this from inside the checkout (or worktree) the work is in` | A script ran outside a git checkout. |

## `fresh-review.sh` failed rounds (exit 1)

Any failing `git` or `gh` command exits 1, with its own error above. Most often `gh` is not logged in
(`gh auth status`) or the network is down. The two the script names:

- **`claude exited …`**: the headless session failed. The script prints its result. Check that
  `claude` is logged in (`claude -p "hi"` from a terminal) and that the review model in
  `reviewModel` is available to your account.
- **`broken round: … is missing or not a review body`**: the reviewer finished without writing its
  review file. Usually your instruction file lacks *Posting review findings*, so the reviewer tried
  to post and couldn't. Add the section from `HOST-CONTRACT.md`.

A broken round is never treated as an empty one: the autopilot stops rather than ending the loop.

## The in-flight check stops

The stop message says which check failed:

- **The issue is closed.** Reopen it, or pick the issue the work is really for.
- **The issue is assigned to someone else.** Unassign them if the work is yours now.
- **The board shows it in progress or in review.** Another session, maybe your own, has the issue.
  Check before overriding; reset the status on the board if that session is gone.
- **Another PR or remote branch claims it**: an open PR closes the issue, or a pushed branch starts
  with its number. Close or rename it, or work in that branch.
- **The working tree has changes the work didn't make.** A new branch would carry them into the PR.
  Commit, move or discard them yourself, then run again.

## The board

- **`status.sh` exits non-zero**: usually `gh` lacks the `project` scope. Run
  `gh auth refresh -s project`.
- **`no Status option named '…'; the options are: …`**: your board's field options differ from the
  defaults. Set `board.inProgress`, `board.inReview` and `board.backlog` to the names it lists, and
  `board.field` if the field isn't called `Status`.
- **The board is set but nothing moves**: check `board.owner`. Project numbers are unique per owner,
  so a board owned by your user account needs your login there, not the organization's.

## Notifications

- **`notifications are off (.notify.backend is none): nothing sent`**: set `notify.backend`.
- **`PR_AUTOPILOT_SLACK_WEBHOOK_URL is not set`**: the env var must be in the environment Claude Code
  starts with. Put it in `~/.claude/settings.json` under `env`, and start a new session.
- **`no Slack member ID for GitHub login '…'`**: add your login to the Slack users file. The message
  is posted without a mention.
- **A `command` notifier runs but you see nothing**: on macOS, Focus or Do Not Disturb hides
  banners. Look in Notification Center.

## GitHub

- **A review is rejected because a comment's line is outside the diff.** GitHub refuses the whole
  review. The script posts it again with every comment folded into the review body, each headed by
  its file and line.
- **Rate limits.** GitHub's API limit is shared by every session using your `gh` login. The
  autopilot watches CI at two-minute intervals for this reason. Several sessions in parallel can
  still hit it; wait for the reset (`gh api rate_limit`).
- **Branch protection on a private repo returns HTTP 403 ("Upgrade to GitHub Pro or make this
  repository public")**: protection on private repos needs a paid plan.
- **`no checks reported` right after a push**: the workflows haven't registered yet. The autopilot
  waits and asks again.

## A session ran something it shouldn't have

Your *Never* list is read, not enforced. Back each entry with a `deny` or `ask` rule in
`.claude/settings.json` (ONBOARDING step 5), and start a new session: settings load at session start.

## Resuming after a crash

Start a new session in the same checkout and run `/pr-autopilot <PR number>`, or the issue number if
no PR exists yet. It works out the stage from the branch, the PR, its threads and the state folder.
If `.git/pr-autopilot/` is gone (a fresh clone), it restores the decision log from the PR comment.
