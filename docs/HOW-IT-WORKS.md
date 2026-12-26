# How it works

## The idea

Three stages of a modern change are machine-driven: a model writes it, a model reviews it, and a
model applies the review fixes. Connected directly, they compound: the reviewer is tuned for recall,
the coder for compliance, and fifteen findings become fifteen changes aimed at a goal nobody had.
The fixes add surface, and the next round reviews that.

`pr-autopilot` puts a decision step between them. Every finding is triaged against the goal and the
evidence it carries before anything changes, and every decision the autopilot takes is attacked by a
reviewer that never saw its reasoning. You settle the goal once, at the start, and read what was
decided at the end.

![One pr-autopilot session drives fresh review sessions with no shared memory, fresh helpers that attack every decision, review angles whose findings are fact-checked, shell scripts for state, reviews and the issue board, isolated code copies to review, and GitHub and CI. Across 52 PRs that was 40,394 tool calls, 16,882 inside subagents, and you see one PR.](images/orchestration.png)

## The skills

| Skill | Role |
|---|---|
| `pr-autopilot` | The loop: plan, implement, gates, project review, PR, review rounds, CI, label. |
| `issue-scoping` | Is this one change or several; one site or a class; what a new mechanism needs written down first. |
| `core-logic-contract` | For a change in a *Critical area*: principles you approve, requirements derived and attacked, one owner per fact, tests run against mutants. |
| `project-review` | A pre-PR review from several angles at once, each finding falsified before it's reported. |
| `pr-review-triage` | What happens to each review finding: its evidence class, how many sites, and a disposition. |
| `issue-filing` | Whether something earns an issue at all, and how to file it without duplicates. |
| `steward` | House rules that `/ship`'s watch, `/steward` and PR Steward read: the core of `pr-review-triage`, for PRs the autopilot isn't running. |
| `autopilot-onboard` | Sets a repo up: measures it, asks what the code can't say, drafts the setup as one diff for your approval. Holds `HOST-CONTRACT.md`. |
| `topic-backfill` | Writes the first topic files from the repo's history, for the Topic Map. |
| `topic-file-editing` | Cuts or rewrites a topic file, checked against the code. |

## The loop

1. **Plan.** Find or file the issue, scope it, run the in-flight checks, create the branch, and
   assign the issue. Then route it: trivial goes straight on; a critical area goes through
   `core-logic-contract`, which stops for you; anything else gets a plan and goes on.
2. **Implement.**
3. **Gates.** Lint, tests (each new test run against its mutants), and a cold review of the diff by
   `fresh-review.sh local`: a fresh headless session that reviews the working tree as it would be
   committed, with the PR body as it will read after the push. Findings are triaged and fixed, and a
   fix runs the review again.
4. **Project review.** The generic angles and your own, in parallel, with a falsification pass.
   Its findings go through the same triage.
5. **Commit, push, open the PR**, with a body sorted for your reading (*Summary*, *Scope changes*,
   *Unexpected or controversial*, *Decisions*, probe results and *Proof*) and the decision log
   posted as a comment.
6. **Review rounds.** `fresh-review.sh first` (high effort, the whole PR), then `next` (medium, the
   delta since the last round). Each round's findings are posted to the PR, triaged, fixed or
   answered, and the threads resolved. The loop ends on a round with no new finding.
7. **CI.** Watched until green; a red check is made green, then reviewed again.
8. **Ready.** The intent checks again, the PR not a draft, blockers done, and a cold check that the
   body matches the final diff. Then the label and a notification. A blocker that is merged and only
   waits for its deployment is waited for, not asked about. After the label, the PR is watched until
   it is merged or closed, and a conflict with the default branch is resolved and reviewed again.

### Deciding

At every point where a rule would hand a choice to you, the autopilot decides instead, unless its
*Stops for the user* section lists it:

1. gather the evidence, each fact with the command that settles it;
2. list the options, simplest first (nothing; a deletion; a convention written down; a flag to your
   error tracker and a person acting, for a rare case; then each real design);
3. **attack them**: a cold subagent gets the options and the evidence, never the reasoning, and is
   asked for the input where each one breaks, a missing option, and the principle or decision the
   choice overlooked;
4. choose by what your issue, principles, decisions or standing answers say, then consistency with how the system
   behaves, then simplicity;
5. record it in the decision log, then act.

Some decisions are never the autopilot's: the principles of a change in a critical area, legal text,
a fact only you have, a permission your *Never* list reserves, a doubt whether something exposes
another account's data, and anything a later release can't undo. Those stop, and so does a decision
with no option left standing. When it settles a gap or conflict in your approved principles by adding
a refusal, a charge or a status your customers see, it notifies you and carries on.

**Standing answers** (`.claude/pr-autopilot-answers.md`, optional) hold the questions you've already
answered, so they aren't asked again ([CUSTOMIZING](CUSTOMIZING.md#standing-answers)).

### Churn

A fix that needs a fix, in two consecutive rounds, is churn. It means a requirement or the design is
unclear, so the way out settles that rather than writing a third patch. `fresh-review.sh` detects it
from the triage records and exits with `pr-autopilot-stop: churn`. The
autopilot decides the way out, after a cold subagent asks what is missing behind the fixes. From the
second time on a change, it must also weigh deleting, reverting and recording a known limit, and say
why anything else beat them.

### Three practices that keep rounds from compounding

**Count the sites before accepting a fix, and prefer deleting or guarding to adding.** A finding is
often one site of a class: the same defect wherever the same pattern appears. Fixing the one site
reported is what produces the next round's finding at the next site, so `pr-review-triage` counts
the sites first and weighs the class. And a fix that adds a function, a flag or a constant creates
the interactions the next round reports; a deletion or a guard usually doesn't.

**Prose exists to prevent a wrong action.** Every comment, docstring and doc sentence the change
adds is checked by `project-review`'s prose angle: what would a reader get wrong without it? None
means it is deleted. A claim ranging over a set ("every", "never", a count) is written only when
the code or a test lists that set. Prose describes the system as it is, never its history, and names
symbols, never line numbers. When the same passage keeps needing correction, the design behind it
is unclear: settle that first.

**Measure, don't assume.** How a tool, flag, vendor API, permission or process behaves is found out
by running it before anything relies on it, and a plan that relies on a behaviour carries the probe
and its output in the PR body. The sandbox runs that tested this package showed why: a *Never* rule
in the instruction file didn't stop a session running `git checkout -p` (only a permission rule
does), and branch protection on a private repo turned out to need a paid GitHub plan.

## `fresh-review.sh`

| Mode | Reviews | Posts | Level |
|---|---|---|---|
| `local [body-file]` | the working tree as it would be committed (index plus tracked changes) | nothing | high, or medium on the delta when it can tell that's safe |
| `first` | the whole PR | a review on the PR | high |
| `next` | the commits since the last round, or the whole PR when a merge or rebase is in that range | a review on the PR | medium |
| `status` | nothing: prints the last reviewed commit, or `none` | | |

Each round:

1. checks that the previous round's triage record exists and is well formed, and that every
   `autopilot:` entry in the decision log has an `Attack:` line;
2. for `first` and `next`, checks a `local` round reviewed the exact tree being pushed;
3. checks out the reviewed tree in a temporary worktree;
4. runs `claude -p "/code-review <level> …"` there, with your instruction files appended, the diff,
   the PR description, its threads and comments, and the decision log (a file in `local` rounds,
   the PR comment in `first` and `next`);
5. reads the review the reviewer wrote to a file, and for `first` and `next` posts it if it has
   findings.

Exit codes: **0** done; **1** the round failed (the reviewer failed or wrote no review, or a `git`
or `gh` command failed); **2** a
precondition is unmet, such as no PR yet or untracked files (meet it and run again); **3** a stop,
with a `pr-autopilot-stop:` line ([TROUBLESHOOTING](TROUBLESHOOTING.md)).

## State

Under `pr-autopilot/branches/<branch>/` in the repo's main git folder (`git rev-parse
--git-common-dir`), shared by every worktree, one folder per branch (`state.sh dir` prints it). A
run reads and writes only its own branch's folder, so a dry run's decisions never leak into a later
real run, and a second session on another branch never sees the first's. `state.sh prune` removes
the folder of every branch that no longer exists; each run does that when it starts, and a dry run's
cleanup ends with it. `state.sh prune --legacy` also removes the flat files older versions left in
`pr-autopilot/`. Nothing there is committed.

| File | Holds |
|---|---|
| `decisions.md` | the decision log; also posted as a PR comment |
| `sent` | a digest of each `needs-you` and `decided` message sent, so an old one isn't sent again by mistake |
| `branch` | the branch's name, which `prune` checks against the branches that exist |
| `triage-<pr or local>-<sha>.md` | one round's triage record |
| `review-<pr or none>-<mode>-<time>.json` | the reviewer session's raw output, with its cost; a `local` round also keeps its findings beside it |
| `findings-…`, `local-reviewed-…`, `last-round`, `last-reviewed-…`, `churn` | what the script needs to tell rounds apart and detect churn |

The decision log on the PR is the durable copy: a resumed session restores the file from it.

## The safety model

The autopilot commits and pushes. It must never merge, never force-push, never push to your
default branch, and never take an action your *Never* list reserves. Each of those rests on a
mechanism, not only on the instructions:

| Never | Mechanism |
|---|---|
| merge a PR | Your project settings deny `gh pr merge` (ONBOARDING step 5); a merge through `gh api` is not covered by that rule. The headless reviewer has no shell at all. Branch protection requires a PR, passing checks and resolved threads. |
| force-push, `git stash` | denied in your project settings, for the forms ONBOARDING step 5 lists |
| push to the default branch | branch protection requires a PR, for admins too with bypassing off |
| `git checkout`, reset, restore, clean | your project settings ask you first |
| let a reviewer act | Review rounds run with `--setting-sources local`, so your user and project permissions don't load. Bash, web access and notebook editing are disallowed; it may read, and write only into its own output folder. The script posts its review. |
| let a reviewer see the author's reasoning | Each round is a fresh session. It gets the diff, your instruction files, the PR and its threads, and the decision log: what was decided and why, never the conversation that led there. |

**The label is the only merge signal**, and you are the one who merges.

What is not mechanically enforced: your instruction file's rules beyond what you back with
permission rules. A permission rule also guards only the commands Claude runs, not what a script it
runs does. See [SECURITY.md](../SECURITY.md) for untrusted input.
