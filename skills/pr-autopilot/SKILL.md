---
name: pr-autopilot
description: Take a change from plan to a reviewed PR labelled ready to merge — plan, implement, run the quality gates, project-review --fix, commit, push and open the PR, then fresh-session /code-review rounds (high, then medium on each delta) with fixes, replies and resolved threads until a round finds nothing new, then green CI. Agrees the principles of a core-logic change with the user, then takes its own decisions, each weighed simplest-first and attacked cold, logged in a PR comment and summarised in the PR body by scope changes and controversial calls.
argument-hint: "[--dry-run] <issue number | task description | PR number to resume>"
disable-model-invocation: true
---

# PR autopilot

This is the one place the host instructions' *Never* entry that reserves commits allows committing,
pushing and opening a PR, within the limits it sets there. "The host instructions" are the repo's
instruction file (`CLAUDE.md`, `AGENTS.md`, …), with the headings this package's `HOST-CONTRACT.md`
lists; this skill cites them by heading.

## Settings

Read each from `.claude/skills/pr-autopilot/config.sh <name>`, which applies
`.claude/pr-autopilot.json` over the defaults (`README.md` lists the keys):

- `<default>`: `config.sh default-branch`, the branch PRs merge into.
- `<ready label>`: `config.sh ready-label`, default `Ready to Merge`.
- The commit styles: `config.sh commit-summary-style` and `config.sh commit-review-round`.
- The board: `config.sh board` prints `on` or `off`; `config.sh board-status in-progress|in-review|backlog`
  prints the option names. With the board off, `status.sh` does nothing and exits 0.

## Dry run

**With `--dry-run`, nothing leaves this checkout.** It runs only for work with no PR yet: given a
PR, or on a branch with an open PR, it stops instead. A merged or closed PR on the current branch
does not stop it: the work starts from `origin/<default>` in its own worktree. Steps 1–4 run, with these changes:
- No issue is filed or edited. The intent is the issue named, or the task description as given.
- The in-flight checks run; marking in flight does not.
- **The work happens in a new worktree, so the checkout you started in stays as it was.** In place
  of step 1 item 3's branch: `git fetch origin <default>`, then `git worktree add
  ../<checkout>-dry-run-<N> -b dry-run-<N> origin/<default>` (`<N>` a short name when there is no
  issue), and run every later command there. That branch is never pushed. A gate command that
  needs what only the original checkout has (an in-project virtualenv, installed `node_modules`)
  runs the same tools against the worktree from that checkout's environment, never an install into
  the worktree; the report names each command run in place of the gate's.
- Stops still stop, but nothing is sent by `notify.sh`.
- Instead of step 5, report what it would do: the commit message, the PR title and body, the
  decision log, and the branch name it would use. For core logic, include the requirements in full. End with the worktree's path and how to remove
  it when done: `git worktree remove --force <path>` (the work is uncommitted, so without
  `--force` it refuses), then `git branch -D dry-run-<N>`, then `.claude/skills/pr-autopilot/state.sh
  prune`, which removes the dry run's state folder once its branch is gone. Those are the user's to
  run. Until then the dry run's decision log stays in its own folder, where a later real run on the
  same work does not read it unasked (*Deciding* step 5).

## Deciding

**The user settles the principles of a core-logic change and what *Stops for the user* lists; every
other decision is the autopilot's, and the user reads them in the PR body before merging and reverses
any by saying so.** A decision is each point where
the host instructions or a skill hand a choice to the user (an ask, a stop, a conversation, "let the user
decide", "shown to the user") and each point where the autopilot could stop and goes on: step 1 routing
the work as trivial, step 5 finding nothing open, a step 6 round's triage, step 6 ending the loop,
step 7 choosing a fix. The rule that raised it still says what it must contain (a design note,
`issue-scoping` §7's check, a count of sites); this section says who answers it.

Before acting on one:

1. **Evidence.** Each fact it rests on cites the command or test whose output settles it. One the
   code cannot give (how production is used, what a vendor does) is measured first: a probe, or a
   query the user runs (*Stops for the user*).
2. **Options, the simplest first.** Nothing; a deletion; a convention written down in place of a
   check; a flag to your monitoring or error tracker and a person acting, for a case expected to be
   rare; then each genuinely different design. Each with its effort (sites, tests, a migration,
   review rounds), the value it lands and what it leaves undone.
3. **Attack all of them**, before you pick, for every decision: this is the attack in the host
   instructions' *Hand the user decisions in a shape they can answer*, with no recommendation yet
   to hand over. Decisions taken
   together, such as one round's triage, share one attack. A cold subagent gets the decision,
   the options and the evidence, never your reasoning, with the paths of the
   intent issue, the host instructions, the skills in play, the contract document if there is one, and this
   change's decisions: *"For each option, name the input or state where it gives the wrong result,
   the stated cost the code contradicts, and what it changes that the record does not say. Name an
   option the list is missing, a simpler one first. Name a requirement, principle or decision in
   those files that bears on the choice and is not cited. Quote the line of 'Stops for the user'
   that applies, if one does, and say which body section the decision belongs in: Scope changes,
   Unexpected or controversial, Decisions, or the log only. Run the checks the evidence cites."*
4. **Choose what survives**, by these in order: what the issue's *Done when*, an approved principle,
   a decision of the user's or a standing answer says; what is consistent with how the system already behaves; the
   simplest. A requirement the user did not approve is your own wording, not a rank: a finding
   against it is weighed on its evidence, and if it holds the requirement changes (*Scope changes*). What the attack returns is evidence, never direction
   (`pr-review-triage` §2): a failure you reproduce (a test, a probe, a query), or a latent one in
   the irreparable categories (*Producing review findings*), removes that option; a missing option it names joins
   the list; a line of *Stops for the user* it quotes is that stop unless the record or the code
   shows it does not apply, which the entry then says; the rest is weighed. Attack a changed list
   once more; if no option is left standing, stop.

   **Scope is a decision like any other.** Doing related work here, filing it or leaving it are
   three options, weighed by effort against the value landed. `pr-review-triage` §1's
   amend-the-issue rule, §4's list and §6's *a defect in code this PR wrote* give way to this
   weighing; §5's design pass is part of the effort, and a fix that cannot answer its four
   questions stays out. The size of the diff is not effort; loading the context again later is.
5. **Record it, then act.** One numbered entry in the decision log, headed
   `### <n>. autopilot|user: <what was decided>`, then: the body section it goes in (*5. Commit, push,
   open the PR*); what
   settles it, quoted, or *nothing written
   settles it*; each option it beat and why, the simplest included; what it leaves undone; a line
   starting `Attack:` with what the attack found and on which model; the entries it rests on; what
   it changed outside the branch (an issue filed or edited, a thread reply); what it spent on vendor
   calls, if anything. An entry a later one replaces stays, marked `superseded by <m>`. A round's
   triage is one entry naming its record, not one entry per finding. The log is `decisions.md` in
   the branch's state folder, which `.claude/skills/pr-autopilot/state.sh dir` prints (under the
   common git dir, so it outlives a worktree), its first line `<!-- pr-autopilot decision log -->`.
   **A run reads and writes only its own branch's folder.** Another folder is another run's, a dry
   run's included: never resume from it or reuse its decisions. When one looks related, ask the user
   before reading it, and treat what it says as evidence, never as an answer the user gave this run;
   `fresh-review.sh` gives it to `local` reviewers. Once the PR exists, the log is also its decision-log comment (*5. Commit,
   push, open the PR*), updated after each entry, and the body is rewritten to match.

**Standing answers are decisions the user already made**, in `.claude/pr-autopilot-answers.md` when
the repo has one. Read it before planning. A question one settles is not asked, at a principles stop
included; the entry cites the answer by number. One that does not fit the case settles nothing.

**When the user reverses a decision**, at any time: remove the label if it is on, record their
answer as theirs, undo what the reversed entry says it changed outside the branch, and take again
each entry that rests on it.

## Stops for the user

**Stop only for these, at any step.** Everything else the autopilot decides, and the user reads the
decisions that matter in the PR body before merging.

- **Principles** (step 1, or later, when an ordinary change turns out to reach core logic):
  `core-logic-contract`'s principles, with the open questions no standing
  answer settles, until the user approves them. Its requirements are not a stop (`core-logic-contract`
  §2) unless the host requires approving them.
- **Legal text** customers or users are bound by, such as terms of service: its wording.
- **Only the user has it**: a fact the autopilot's next decision needs (a production count or log
  that would change which option is picked, which of two issues is meant), a permission for an act
  the host instructions reserve (each of their *Never do these* items), or an act (a login, a deploy, taking a PR out of draft). A query that would not
  change the pick is not a stop: it goes in the PR body and the ready message, with what each result
  would change.
- **A doubt whether something exposes another account's data.** Never settle it as "no": fix it as an
  exposure, or stop.
- **An option that destroys data, or does anything else a later release cannot undo**, until the user
  approves it.
- **No option is left standing** (*Deciding* step 4).
- **A step says stop**, in *Resuming* or in steps 1 to 8.

These the autopilot decides, and files for the user's reading:

- **In *Scope changes***: a changed requirement that an approved principle still supports; a
  departure from the issue's *Done when*; scope added, an issue folded in; work split to another
  issue or PR. A proven security, auth or cross-account-data defect goes by the list below
  instead.
- **In *Unexpected or controversial***: once the principles are approved, an outcome they leave open
  or that two of them settle differently, with the principles quoted; for ordinary work, a plan
  decision nothing written settles; a surface the change belongs on and leaves out; a decision that departs from one recorded as the user's or
  whose premise turned out false; what a rule allows only with the user's approval or a recorded
  decision, about what the diff contains (a change a published API's clients observe, shipped
  without the compatibility gate the host's rules require; a doc past its budget); a finding in the
  irreparable categories (*Producing review findings*), proven or latent, in code already on
  `<default>` (a proven security, auth or cross-account-data defect goes by the list below), with
  the query that would measure it, unrun; anything a reviewer of the issue would not expect.

**A proven security, auth or cross-account-data defect is never left**, whatever *Deciding* step
4's scope weighing would choose:

- **One this PR introduces, or makes reachable or worse**: fixed in this PR, with no body line. If
  its fix needs `pr-review-triage` §5's design pass and fails it, no option is left standing: stop.
- **Any other**: fixed in this PR, or filed as an urgent issue when its fix fails §5's design pass
  or its size and complexity make it a PR of its own. One line in *Unexpected or controversial*;
  one in *Scope changes* only for an issue filed or folded in, never for the fix alone.

An entry without the user's mark is the autopilot's.

**When such a gap or conflict in the approved principles is decided in a way that adds a refusal, a
charge or a status customers see, tell the user and carry on**: write it to a file as below, with what reversing it costs, and send it with
`notify.sh decided`.

To stop:

1. Write `<step>: <the question in one line>` to a file in your scratchpad with the Write tool, a new
   file for each message, then run `.claude/skills/pr-autopilot/notify.sh needs-you - < <file>`. The message never goes on the
   command line: backticks and `$(` in it would be run by the shell. If it fails, say so in the first
   line of your message and point to this skill's `README.md` for setup.
2. Write a summary, never the log of how the autopilot got there: what is done, then what the autopilot
   decided that departs from the issue, the plan or a decision of the user's, a line each.
3. Then the questions, numbered, each in a line or two: your recommendation first, then what the
   alternative costs. A question with more than one option says what a bare "ok" picks. A stop on
   principles quotes each one as its document states it, never a paraphrase. An "ok" approves the
   principles and numbered questions the stop states, nothing else its text mentions. *Only the user has it* carries the query or command. The options, the attack
   and the proof stay in the decision log: name the file or the PR. A question gets the full discussion
   (the tension, each option with what the attack found against it, a worked case that tells them
   apart) only when no option can be recommended or the user asks for it. A question about a
   contract is put in its document (`core-logic-contract` §1). Then end the turn.

Never stop with a subagent or background command still running (*Quality gates*), except `watch.sh`,
which edits nothing.

## Resuming

Derive the stage from the repo, never from memory: the current branch,
`gh pr view --json number,url,labels,headRefOid`, the PR's unresolved threads, and
`.claude/skills/pr-autopilot/fresh-review.sh status` (the last reviewed SHA, or `none`). Remove the
`<ready label>` before pushing anything or editing the PR body.

Then, before continuing from that stage:

1. **Read the intent.** Before the PR exists, it is the issue the branch name starts with
   (`<N>-…`). After, it is the PR's `closingIssuesReferences` minus the issues *Scope changes*
   names as folded in.
2. **Stop** (*Stops for the user*) when, after the PR exists, the closing list leaves none or more than one,
   or when, before it exists, the branch name starts with a different issue from the one named on
   resume. When the list left none, the intent the user names gets its `Fixes #N` line (step 5).
3. **Before the PR exists, when the branch name has no issue**, settle it with *1. Plan*'s items
   1–3.
4. **Run *1. Plan*'s items 4 and 5**: the intent checks, then marking it in flight.
5. **Restore the decision log** (*Deciding* step 5) from the PR's decision-log comment when the
   file is missing, and give a log without it the marker first line. A PR whose body still carries
   numbered *Decisions* entries and no log comment: copy those entries verbatim into the log and
   post it before rewriting the body, which sorts them into its sections; new entries continue
   their numbering.

## 1. Plan

First run `.claude/skills/pr-autopilot/state.sh prune`: it removes the state folders of branches
that no longer exist, never this one's.

**Every PR is for an open issue, its intent.** Settle it before planning:

1. **Find or file it.** Use the open issue the work names. Otherwise search, and file only if the
   search finds none (`issue-filing`; this rule is the user's standing request, so it meets that
   skill's bar). If the search finds more than one open issue for the same work, stop and ask the
   user which one is the intent and what happens to the others.
2. **Invoke `issue-scoping` and scope the work with it.** If the work will fulfil only part of it, a decision
   (*Deciding*) at the start or mid-flight, that part becomes the intent. Use an existing issue for it, or file one.
   Chain dependent parts with blocked-by (`issue-filing` §4), and give the part whichever of the
   larger issue's blockers it needs.
3. **Name the branch for it, before the PR exists.** First, unless the current branch already
   starts with `<N>-`, run the in-flight check: stop per *Stops for the user* if
   `gh issue view <N> --json assignees` lists anyone but you (`gh api user --jq .login`), or, with
   the board on,
   `.claude/skills/pr-autopilot/status.sh <N>` prints the in-progress or in-review status name.
   Stop too if `git status --porcelain` shows changes this work did not make: a new branch carries
   them into the PR. On `<default>`: `git fetch origin <default>`, then `git switch -c <N>-<short-kebab-name>
   origin/<default> && .claude/skills/pr-autopilot/state.sh move <default>`, so decisions logged
   before the branch existed go with it. On a branch that doesn't start with `<N>-`,
   including after the intent changes: `git branch -m <N>-<name> &&
   .claude/skills/pr-autopilot/state.sh move <old-branch>`, one command, so no prune runs between
   them and deletes the state before it moves; a non-zero exit from `move` is a stop. Once the PR exists, the branch stays as it is.
4. **The intent checks**, run here, on every resume, and before the label (step 8), for the
   intent and, once the PR exists, for each issue in its closing list. Stop per *Stops for the user* if any
   fails:
   - the issue is open: `gh issue view <N> --json state`;
   - no other open PR closes it: the issue's `closedByPullRequestsReferences` in GraphQL, which
     lists merged PRs too, has no `OPEN` PR but this one;
   - no other remote branch is named for it: `git ls-remote --heads origin '<N>-*'` lists none but
     this one, except the head of an open PR whose closing list is not empty and leaves out N.
5. **Mark it in flight** once the checks pass, for the intent and each issue in the PR's closing
   list: `gh issue edit <N> --add-assignee @me`, then `.claude/skills/pr-autopilot/status.sh <N>
   "<in-progress status>"`, or the in-review status once the PR exists (step 5); the names come from
   `config.sh board-status`. An issue that joins after the PR
   exists, as a new intent or folded in, is marked right after its `Fixes` line goes in, never
   before: step 5's in-flight check on it would stop on this autopilot's own mark. When an issue stops
   being the intent or leaves the closing list, take it off: `gh issue edit <N> --remove-assignee
   @me`, then `status.sh <N> "<backlog status>"`.

A `status.sh` call that exits non-zero is a stop: its output is no answer. Check the `project` scope
(`README.md`). With the board off it does nothing and exits 0.

Then route the work:

- **Core logic**, anything `core-logic-contract` triggers on: invoke it. Its principles and what
  they leave open are what the user settles. Its requirements, once attacked with none left
  open, are neither waited on nor sent: they and its design are decisions, and the user reads them
  in the PR body (step 5). When the host requires approving the
  requirements (`core-logic-contract` §2), they are part of the principles stop instead.
- **Trivial**: no decision or open question, no new mechanism or new outcome for callers
  (`issue-scoping` §7), no migration, nothing a published API's clients would observe. Go to step 2 without
  asking.
- **Anything else**: write the plan, taking each of its decisions under *Deciding*, and go on.

**Check each login the work will need** (a cloud account, a vendor) with a read-only call before
implementing, and ask for all that fail in one stop, together with the principles when there are any.

**A plan that adds a mechanism states its invariant** (what it reads, what it may change, what it
must never do) **and lists the runtime behaviours it relies on, each probed before code** (*Measure
runtime behaviour*). Each probe's command and output go in the PR body. A plan that gives
callers a new outcome carries `issue-scoping` §7's check.

## 2–3. Implement, then the gates

Implement, then pass Gates 1–3 of the host instructions' *Quality gates*. Gate 3 is `fresh-review.sh local <body-file>`, run like
a round (step 6), where `<body-file>`, in your scratchpad, holds the PR body as it will read after
the next push. Invoke
`pr-review-triage` unless this session already has, triage its findings with it, and write the record to the path it prints before editing for
any of them; a fix runs it again. After the first round a `local` round reviews only what changed
since the previous one when the script can tell that is safe, and the whole change otherwise. It reviews
a snapshot of the index plus tracked changes and refuses to run while untracked files exist, so
commit exactly that tree: `first` and `next` refuse a pushed tree no `local` run reviewed.

## 4. Project review

Invoke `project-review --fix` with no PR number. It re-runs the gates on its own fixes. It runs its
generic angles always, and the host's own angles when `.claude/review-angles.md` exists.

**When the change adds a feature that runs in the app, run it end to end in the local app before
step 8**, through its API, CLI, MCP server or UI, and delete what the run
created. *Proof* names the run. First confirm the running app serves this branch's code. When it does
not, say in *Unexpected or controversial* and the ready message that the run was not made, and what
the user has to start or migrate for it.

## 5. Commit, push, open the PR

Stop instead while a question under *Stops for the user* is open.

- Commit message in the repo's style, `config.sh commit-summary-style`, then what changed and why.
  Review-round commits are `config.sh commit-review-round`. No commit message or PR title puts a
  closing keyword (`fixes`, `closes`, `resolves` and their forms) before `#N`: a squash merge
  carries commit messages to `<default>`.
- `git push -u origin HEAD`.
- `gh pr create --title "<summary line>" --body-file <file>`. The body is `issue-scoping` §8's text,
  in these sections, each rewritten to the final state at every edit and never appended to. Its
  first line is `<!-- claude-pr-steward-disable -->`, so PR Steward doesn't push to the branch too.
  - **Summary**: the goal, what the change does and the design, in a few lines; the requirements
    and non-goals by link to where they are written: the issue, or a contract file in the diff. A
    core-logic contract's requirements are in no issue, so with no contract file in the diff they go
    here in full; a scratchpad path is no link.
  - **Scope changes** and **Unexpected or controversial** (*Stops for the user*): one line per
    decision, `(you)` or `(autopilot)`, the clause that settles it, what it leaves undone, and its log
    entry number. *None* when empty.
  - **Decisions**: every other live entry, the user's included, that a reviewer could otherwise
    re-find as a defect, grouped under a heading per area the change touches, one line each.
    Superseded entries, round triage and the attack's findings stay in the log.
  - **Same defect elsewhere**, when the change fixes a defect: `issue-scoping` §4's count, as the
    property, the searches run, and each other site's outcome (fixed here, filed as #N, or left with
    the reason). *None found* names the searches. The log entry holds the sites themselves.
  - Step 1's probe results, and **Proof**: for each thing the body says the change does, the test
    that fails without it and the mutants it ran against (*Testing strategy*), a probe's
    command and output, or a query and its result. A claim with no proof is deleted from the body.
- Then post the log (*Deciding* step 5) as the PR's decision-log comment:
  `gh pr comment <n> --body-file <log>`. Update it in place from then on: its id is
  `gh api --paginate repos/{owner}/{repo}/issues/<n>/comments --jq '.[] | select(.body | startswith("<!-- pr-autopilot decision log -->")) | .id'`,
  then `gh api -X PATCH repos/{owner}/{repo}/issues/comments/<id> -F body=@<log>`. Review rounds
  read it, so a recorded reason is not re-found. A log past GitHub's 65,536-character limit is
  posted with each superseded entry cut to its heading; the file keeps them whole.
- The body says `Fixes #N` for the intent, and `Fixes #K` for each issue folded in, by the user's
  direction or a decision, recorded in *Scope changes* by issue number. When the intent changes after
  the PR exists, replace its `Fixes` line. Before adding a `Fixes #K` line, here or later, for an
  issue the branch name does not start with, run step 1's in-flight check (item 3) on K.
- Move each issue in the closing list to the in-review status (step 1, item 5).

## 6. Review rounds

Each round runs `/code-review --comment` in a fresh headless session, so nothing from this session
reaches the reviewer. The reviewer runs no commands: it reads with Read, Grep and Glob, writes
its review to a file, and the script posts it. Round one is `.claude/skills/pr-autopilot/fresh-review.sh first` (high, the whole
PR); every later round is `fresh-review.sh next` (medium, the delta since the last round). Run it
with `run_in_background` and wait for the notification, editing nothing meanwhile: bash reads the
running script as it goes. Exit 3 comes with a `pr-autopilot-stop:` line: `record`, write the previous
round's triage record, or the missing `Attack:` line, and run again; `unreviewed`, run `local` on
the pushed tree first; `churn`, see below.

**Churn is fixes that need fixes, round after round**: `pr-review-triage` §1's row three in two
consecutive rounds, `local` rounds included. It means a requirement or the design is missing or
ambiguous, so the way out settles that, never a third patch. The script detects it, and every way out
is a decision (*Deciding*). From the second on this change, rounds before the PR included, a
deletion, a revert to the default branch and a recorded known limit are each among the options, and
the entry says why any other beat them. A cold subagent first gets the intent issue, the
findings and every entry so far and is asked: *"what requirement or design is missing or
ambiguous behind these fixes; where is this change headed, and is it fixing what the reviewer
wants or what the issue needs; what can be cut, split out or handed to a person?"* Its answer goes
to the decision's attacker. The record's `Owner: ` line holds `autopilot, entry <n>`, or the user's
answer when no option was left standing. The script's
header says what its other exit codes mean; a broken round is never an empty one: stop. When `next` prints `nothing committed since the last round`, the last round was
answered by replies alone, so there is nothing new to review: the loop ends.

Read the round's result, its review body and its new inline threads (`pr-review-triage`'s first
query). Invoke `pr-review-triage` unless this session already has, and triage every round that posted anything, re-raises included, and write its record (§13) to
`triage-<pr>-<sha>.md` in the branch's state folder (*Deciding* step 5),
`<sha>` being the reviewed head `fresh-review.sh status` prints, before editing for any finding.
**A round with no new finding, inline or in the body, ends the loop**: go to step 7. A finding that
re-raises an answered thread without new evidence is not new; reply with a link to the earlier
answer. Otherwise:

1. Act on the triage.
2. Fix, pass Gates 1–3, commit, push.
3. Reply to every finding from the round and resolve the threads you changed (`pr-review-triage` §12).
4. Start the next round.

## 7. CI

First `gh pr view <n> --json mergeable`: `UNKNOWN` means GitHub has not computed it yet, so wait
and ask again; `CONFLICTING` means no checks will run, so `git fetch origin <default>`, merge
`origin/<default>` into the branch, resolve, pass Gates 1–3, push, then return to step 6 for a `next`
round. If `MERGEABLE`, `gh pr checks <n> --watch --interval 120` with `run_in_background`; GitHub's API limit is shared
across every session, so never poll faster. `no checks reported` right after a push means the
workflows have not registered yet: wait and run it again. A red check gets *Quality gates*' one response: make
it green, pass Gates 1–3, commit, push, then return to step 6 for a `next` round. Once the PR exists,
any merge of `origin/<default>` other than the conflict one takes the conflict path, the label removed
first. Before it, a merge needs only Gates 1–3.

## 8. Ready

**The label means the PR can merge now.** Before it:

1. **Step 1's intent checks pass, and the PR is not a draft.** A draft is a stop, never
   `gh pr ready`: the user may have set it.
2. **Every issue in its closing list (`closingIssuesReferences`) has its blockers done.** Run
   `.claude/skills/pr-autopilot/blockers.sh <issue>` for each, ignoring blockers this same PR closes. It
   lists each blocker not yet closed by a merged PR, or, with a deployment environment configured,
   not yet in its latest successful deployment; while it lists any, do not label.
   When each one listed is merged and only waits for its deployment, run
   `.claude/skills/pr-autopilot/watch.sh deployed <issue> [<ignored blocker>...]` with
   `run_in_background` and start step 8 again when it exits 0. Otherwise, or when it exits non-zero,
   stop per *Stops for the user*, naming each.
3. **The body describes the final diff.** A cold subagent gets the body, the decision log, the
   intent issue, the contract document if there is one, this skill's path, and the diff: *"which
   summary line or proof does the diff no longer match; which log entry the body leaves out or
   files in the wrong section, judged by the skill's 'Stops for the user'; are the entries
   consistent, or did the design or the scope drift from the intent issue?"*

A caveat in a message does not undo the label.

When all three hold, `gh pr edit <n> --add-label "<ready label>"`, then post with
`.claude/skills/pr-autopilot/notify.sh ready -` as in *Stops for the user*, in these lists:

- **Decided without you**: the body's *Scope changes* and *Unexpected or controversial* lines
  marked `(autopilot)`, then the heading of each other `autopilot:` entry in the decision log, with
  the PR link.
- **Not checked**: threads answered in the final round. No fresh round read those replies, so the
  user is the check.
- **Checked**: older open threads, whose replies a later round read without re-raising them.
- **For you to run or pick from**: each query in the PR body with what its result would change, and
  each older bug found on the way that is below the filing bar.
- **Next**: the issue to pick up next and why, one that is open, unassigned, unblocked and claimed by
  no PR.

When `<default>`'s branch protection requires resolved conversations, the PR merges only once the
user has resolved the two thread lists; without it, the two lists are the only record of what the
user still has to read. Then report per `pr-review-triage` §13, followed by what is implemented, the
autopilot's entries with their trade-offs, and the body's *Proof*.

**Then watch the PR until it is merged or closed**: `.claude/skills/pr-autopilot/watch.sh merge <n>`
with `run_in_background`. It prints `CONFLICTING` when `<default>` has moved under the PR: with this branch
still checked out, remove the label, take step 7's conflict path and run step 8 again; otherwise
tell the user with `notify.sh needs-you`. When it exits non-zero, start it again once, then tell the
user the same way.
