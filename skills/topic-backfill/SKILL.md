---
name: topic-backfill
description: Audit a repo's past fixes for sibling sites that still have the same defect, and write the first topic files for a repo that has few or none. Finds where changes have gone wrong from its history (fix commits, reverts, long review threads, bug issues, warning comments, files that change together across modules), proposes topics ranked by that evidence for you to pick, drafts each with only what the evidence shows, verifies every sentence cold against the code, and adds a Topic Map entry per file. Run it after autopilot-onboard, or when an area keeps producing fixes and has no topic file.
argument-hint: "[area or path to focus on]"
disable-model-invocation: true
---

# Backfilling topic files

A topic file is context for a later session: what no one module can say, read before touching the
paths its Topic Map entry names (`autopilot-onboard/HOST-CONTRACT.md`, *Topic Map*). What it may hold
is `topic-file-editing` §1's *Keep* rows, written as the instruction file's *Writing things down*
section says. **Every claim comes from evidence**: a commit, a PR or review thread, an issue, a test,
a comment, or the user. A claim with none is not written, so a backfilled file is short and true
rather than complete.

It yields two things. **A defect audit**: each past fix checked against the other sites of the same
pattern, which finds live bugs. **A starting point for topic files**, not finished ones. History shows
which sites must change together, but rarely why an area is designed as it is, and the traps that
matter most are hard to see from history at all. The rules that keep later work consistent (one owner
per fact, where content is screened, when a task counts as dead) live with the people who made the
decisions. **The user's opinions and preferences are the most valuable input here**: ask for them in
§2, and expect the files to grow as decisions are made, not to be complete when this ends.

Nothing is written into the working tree before the user approves it, and nothing is committed.

## 0. Before starting

- The instruction file has a *Writing things down* section (the contract's starter, or the repo's
  own). Without one, stop and point to `/autopilot-onboard`.
- `git status --porcelain` is empty outside `.claude/skills/`; the work applies to a clean tree.
- The topic directory is the one the instruction file's *Topic Map* names, else `docs/architecture/`.
  Read every topic file already there.

## 1. Find where changes go wrong

Measure; never infer an area's difficulty from its size or its names. With an argument, focus on that
area, still reading the whole bounded history for it.

- **Fixes and reverts**: `git log -n 2000 --since='2 years ago' --format='%h %ad %s' --date=short`
  (say which bound applied). Pick the fixes by reading the subjects, not by a keyword: many say
  "Refused…", "Stopped…" or "Reapply…". Then `git show --stat <sha>` for those, and count fixes per
  directory: those are the hotspots.
- **Long reviews**: `gh pr list --state merged --limit 200 --json number,title,comments,reviews`,
  ranked by comments plus reviews. For the top 20: `gh pr view <n> --json body,files`, and the
  threads through `gh api graphql` (`reviewThreads`). A finding that recurs across PRs is a trap.
- **Bug issues**: by the repo's bug issue type (`--search 'type:Bug'`) or its bug label (`gh label
  list`), whichever it uses: `gh issue list --state all --limit 200 --search '<that>'`. The fix is
  `gh issue view <n> --json closedByPullRequestsReferences`.
- **Rules the code enforces**: assertions and internal-error panics, comments that state a rule
  (`never`, `must`, `do not`, `don't`, `always`, `NOTE`, `IMPORTANT`, `WARNING`, `FIXME`, `HACK`),
  tests whose names state an invariant, and docs (README, ADRs, `docs/`) that record a decision.
  These are the design rules fix history rarely shows: one owner per fact, an order two passes must
  share, data that must not change once built.
- **Files that change together across modules**: pairs of files in different top-level directories
  that share many commits (`git log -n 2000 --format= --name-only`).
- **Sibling sites of each fix** (the defect audit): for a fix that changed one site of a pattern (one
  of several interfaces, copies of a list, parallel code paths, one caller of a shared call), find the
  other sites in the code today and check each for the same defect. One that still has it is a live
  defect, reported in §6 with the fix as its evidence.

## 2. Cluster, then let the user pick

Group the evidence into candidates, one per area where fixes keep landing. **Name each by the
feature and the outcome that goes wrong**, never by a directory: "billing: a charge recorded twice",
not "billing/". A candidate holds three kinds of content, and needs at least one item of any:

- **A sibling set**, from the defect audit: the sites that implement one thing in parallel (the
  vendor interfaces that each handle an option, the copies of a list, the paths that each resolve a
  payer), named by the property they share, with the fix that reached one and missed another. Written
  as "these sites each do X; a change to one must reach all of them". This is the kind of sentence
  that warned about later fixes in blind runs: no one module can say it.
- **A rule the code enforces**, backed by the code itself: the assertion, the comment stating it, or
  the test named for it. The design rules of an area go here even when no fix shows them broken.
- **A trap**, backed by a fix, a revert, a thread or an issue: the wrong action, what it broke, and
  the right one. Expect few: history rarely shows the mistake a reader is about to make.

**A trap that describes the code today as wrong is a live defect, not a trap.** "X has no check for
Y", where the fix pattern shows Y must be checked, goes in the report (§6) with its evidence, never in
a topic file: the fix makes the sentence false. A hotspot with nothing that qualifies is reported,
not drafted.

A candidate an existing topic file covers is an addition to that file: new sections only, each under
the same evidence rule, presented as its own item. Never rewrite what is there; that is
`topic-file-editing`'s job.

Present the candidates as a numbered list, **ranked by how many fixes landed in the area across the
whole window**, not by how sharp one trap is: for each, that count, the trigger (the feature and the
symbols or files that implement it; a whole directory only when the whole directory is the feature),
the strongest rule or trap in one sentence, its evidence (commit hashes, PR and issue numbers), and
how many other items were found. Recommend the top five at most for a first pass.

Then ask, in plain prose, which to write, and for each picked: **how they want the area to work, and
why** (the decisions and preferences behind it, a rule they would hold any change to, what a new
teammate gets wrong there). Say that this answer shapes the files more than anything history shows.
The user's answer is evidence, cited as "the user": it can add a rule, a decision or a trap to any
candidate, or name an area of its own that history did not surface.

## 3. Draft

Drafts go in `<git-common-dir>/topic-backfill/` (from `git rev-parse --git-common-dir`, outside the
working tree): one file per topic, and beside it `<name>.evidence.md` listing each claim's evidence.

- **Only `topic-file-editing` §1's *Keep* rows.** A decision carries its reason only when the evidence
  states it (a commit message, a PR body, the user); otherwise it is written without one. Never
  supply a reason.
- **A trap is a fact about the code today, and its consequence.** Check that it still holds: a trap
  a later change made impossible becomes the decision that made it so, or goes.
- **No history.** "After #123 we started…" becomes what the code does now. The evidence file keeps
  the history.
- **Rules, not mechanics.** A sentence states a rule something enforces (an assertion, a test, a
  single owner) or a decision; it does not describe how the code currently does it. The count of
  copies of a list, a fallback value, "X is reported in Y", the members of a set: a routine change
  makes these false while the rule still holds. Name the symbol and let the reader look.
- **No how-to.** A sentence that says how to do something and states no trap or rule goes: it reads
  as the sanctioned way, and is wrong the first time the question differs.
- **Name symbols, never lines.** Name a set by its property or the test that owns the list.
- **Commands** are ones you ran and saw work, with what they show. Find them from the build and
  test files wherever they sit in the repo (`git ls-files` for `Makefile`, `pyproject.toml`,
  `package.json`, `go.mod` and the like), not only at the root; one that needs an environment you
  cannot set up is reported as unrun, not written.
- Each file opens with one sentence on what it covers, then a section per decision or trap.

## 4. Verify, independently

Per file, delegate two checks to agents that get the draft, its evidence file and the repo, and none
of your reasoning:

- **Truth**, as `topic-file-editing` §3: every named symbol exists, every factual sentence is true of
  the code today, every reference resolves.
- **Evidence**: *for each claim, does the evidence cited show it, or does the sentence claim more?
  Which sentence restates what one module's code already says? Classify every sentence as RULE (a
  sibling set, a rule something enforces, a decision, a trap) or MECHANICS (how the code does it
  today: a count, a value, a list, "X happens in Y", "there is no Z"). For each limitation ("does
  not", "only", "never", "removed only when"), what test or comment states it as intended?* A
  limitation nothing states as intended may be a bug written down as a rule: it moves to the defect
  list, not the file.

**Every MECHANICS sentence is deleted**, whatever its evidence; where it carried a rule, the rule is
kept in its own words and the mechanics replaced by the symbol. A file left with no RULE sentence is
dropped and reported. Delete or narrow what else fails; never reword it into a new claim. Re-run Truth on the sentences that
changed, until a round returns nothing false.

## 5. Present, apply what is approved

A numbered list, one item per new file, one per addition to an existing file, and one for the Topic
Map entries. Each entry has the contract's *Topic Map* shape: the trigger paths, then **one** trap.
Write one `topic-backfill.diff` in the drafts directory: a new file as `diff -u --label /dev/null
--label <its path> /dev/null <draft>`, and an edited file as `diff -u <file> <edited copy>`. Say each
file's size, and the instruction file's size before and after, against its budget if it states one.

Before presenting, run `check-topic-docs.sh` from `topic-file-editing` against the drafts applied in
a scratch copy, with `TOPIC_DIR` and `INSTRUCTION_FILE` set to this repo's and `TRIGGER_MAX_LINES=1500`:
a trigger naming a directory or a long file must say which part, as "`file` (what part)" or "`symbol`
in `file`". A file that is the feature whole says so in its parenthesis. The script cannot measure a
symbol, so check each named one yourself: a function or class over 300 lines is as broad as a file,
and its trigger names the part (the branch, the inner function, the step it handles). Apply only what is approved,
as edited, run the check again, and fix what it reports in the files this change wrote. Leave
everything uncommitted.

## 6. Report

- **Live defects first**: from the sibling-site audit (§1), traps that describe the code as wrong
  (§2) and limitations nothing states as intended (§4). Each with its evidence (the fix it mirrors,
  the symbol), whether you reproduced it, and what was not measured. Change no code and file nothing;
  the user decides.
- The files written, and the candidates the user declined.
- Hotspots with nothing that qualified, and claims dropped for want of evidence: the next backfill's
  starting points.
- Statements in existing docs or comments the code contradicts, each with the symbol.
