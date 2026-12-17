---
name: topic-backfill
description: Write the first topic files for a repo that has few or none. Finds where changes have gone wrong from its history (fix commits, reverts, long review threads, bug issues, warning comments, files that change together across modules), proposes topics ranked by that evidence for you to pick, drafts each with only what the evidence shows, verifies every sentence cold against the code, and adds a Topic Map entry per file. Run it after autopilot-onboard, or when an area keeps producing fixes and has no topic file.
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
- **The code's own warnings**: comments that state a rule (`never`, `must`, `do not`, `don't`,
  `always`, `NOTE`, `IMPORTANT`, `WARNING`, `FIXME`, `HACK`), tests whose names state an invariant,
  and docs (README, ADRs, `docs/`) that record a decision.
- **Files that change together across modules**: pairs of files in different top-level directories
  that share many commits (`git log -n 2000 --format= --name-only`).

## 2. Cluster, then let the user pick

Group the evidence into candidates. **Name each by the outcome that goes wrong**, never by a
directory: "a charge recorded twice", not "billing/". A candidate is kept only if it has at least one
trap or decision backed by a fix, a revert, a thread or an issue: the wrong action, what it broke,
and the right one. A pair of files that change together counts once they also share a fix. A hotspot
with nothing that qualifies is reported, not drafted.

A candidate an existing topic file covers is an addition to that file: new sections only, each under
the same evidence rule, presented as its own item. Never rewrite what is there; that is
`topic-file-editing`'s job.

Present the candidates as a numbered list, ranked by evidence: for each, the trigger paths, the trap
in one sentence, its evidence (commit hashes, PR and issue numbers), and how many other items were
found. Recommend the top five at most for a first pass. Then ask, as one plain question: which to
write, and for each picked, anything a new teammate should know before touching it that history
cannot show. The user's answer is evidence: cite it as "the user". It can add a decision or trap to
a picked candidate; it cannot make a candidate of its own.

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
- **Name symbols, never lines.** Name a set by its property or the test that owns the list.
- **Commands** are ones you ran and saw work, with what they show.
- Each file opens with one sentence on what it covers, then a section per decision or trap.

## 4. Verify, independently

Per file, delegate two checks to agents that get the draft, its evidence file and the repo, and none
of your reasoning:

- **Truth**, as `topic-file-editing` §3: every named symbol exists, every factual sentence is true of
  the code today, every reference resolves.
- **Evidence**: *for each claim, does the evidence cited show it, or does the sentence claim more?
  Which sentence restates what one module's code already says?*

Delete or narrow what fails; never reword it into a new claim. Re-run Truth on the sentences that
changed, until a round returns nothing false.

## 5. Present, apply what is approved

A numbered list, one item per new file, one per addition to an existing file, and one for the Topic
Map entries. Each entry has the contract's *Topic Map* shape: the trigger paths, then **one** trap.
Write one `topic-backfill.diff` in the drafts directory: a new file as `diff -u --label /dev/null
--label <its path> /dev/null <draft>`, and an edited file as `diff -u <file> <edited copy>`. Say each
file's size, and the instruction file's size before and after, against its budget if it states one.

Apply only what is approved, as edited. Run `check-topic-docs.sh` from `topic-file-editing` with
`TOPIC_DIR` and `INSTRUCTION_FILE` set to this repo's, and fix what it reports in the files this
change wrote. Leave everything uncommitted.

## 6. Report

- The files written, and the candidates the user declined.
- Hotspots with nothing that qualified, and claims dropped for want of evidence: the next backfill's
  starting points.
- Statements in existing docs or comments the code contradicts, each with the symbol. Change no code.
