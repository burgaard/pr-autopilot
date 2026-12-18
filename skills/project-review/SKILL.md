---
name: project-review
description: Review a PR, or the uncommitted change on the current branch before it is committed, from four generic angles — gaps; security; duplicated code and technical debt; whether every comment, docstring and doc sentence it adds prevents a wrong action — plus the host repo's own angles from `.claude/review-angles.md` (such as consistency across surfaces, failures reaching the error tracker, logging for debugging), with one subagent per angle and a falsification pass before anything is reported. Use when asked to review a PR or branch before merge, to check a change for completeness across surfaces, for security concerns, for error-tracker or logging coverage, or to run a project review. Pass --fix to triage and act on the findings after reporting them, instead of handing them back.
argument-hint: "[PR number] [--comment] [--fix]"
---

# Project review

This is the **reviewer's** procedure. Answering the findings is the author's, under
`pr-review-triage`; this skill ends at the report, or with `--fix` hands the report to that skill
(Step 5).

The host instructions' *Producing review findings* governs every finding: an evidence class, a
concrete failure, no speculative hardening. It is not restated here — each agent is told to
follow it.

## The host's angles file

The four generic angles in Step 2 are in this skill. Angles that depend on the repo — which surfaces
a capability lives on, how failures reach the error tracker, what a useful log line carries — are
the host's, in `.claude/review-angles.md`. `review-angles.example.md` beside this skill is a
starting point. The format:

```markdown
## <Angle name>

Paths: <the paths this angle covers>

<The questions the angle asks.>

## Host notes for <generic angle>

<Notes added to that generic angle's brief.>
```

Each `##` heading is one angle, with the paths it covers and the questions it asks under it. A
heading `Host notes for <generic angle>`, naming one of Step 2's generic angles by its heading text,
is not an angle: its notes are added to that generic angle's brief.

**With no angles file**, run the four generic angles and say so in the report.

## Step 1 — Resolve the target

**With a PR number**, the target is that PR: `gh pr view <number> --json number,url,title,body` and
`gh pr diff <number>`.

**With no PR number**, the target is the branch as it stands on disk, committed or not — this is the
pre-commit review. Find the default branch with `.claude/skills/pr-autopilot/config.sh
default-branch` when that skill is installed (it honours a configured override), otherwise
`gh repo view --json defaultBranchRef --jq .defaultBranchRef.name`. Run `git fetch origin <default>`,
then `git merge-base origin/<default> HEAD`, then `git diff <merge-base>` for tracked changes and
`git status --short -uall` for untracked files, which the agents read directly. The local default
branch is often stale, and diffing against a branch tip rather than the merge-base shows its newer
commits as reverted. Also run `gh pr view --json number,url,title,body` for the intent; never
conclude the branch has no PR without running it.

Read `.claude/review-angles.md` if the host has one.

From the changed paths, pick the topic files whose triggers in the host instructions' *Topic Map*
match, if it has one. Those files, not your summary of them, go to the agents.

## Step 2 — Fan out one agent per angle, in parallel

One agent per angle, all in one message: the four generic angles below, plus each angle in the
host's angles file. Each gets: the diff commands from Step 1 as the way to read the change, the
PR's title and body when there is one, the matched topic files, its angle — a generic angle with
the host notes for it, a host angle with its paths and questions as the file gives them — and the
instruction to follow the host instructions' *Producing review findings*. **Give no conclusions of
your own** — an agent handed a hypothesis returns it confirmed.

Each returns findings as: angle, evidence class, the file and symbol (never a line number), and the
failure — input or state, and the wrong output. Every angle judges only what the diff does, never
what it might do. When there is nothing, it says so for its angle.

The duplicated-code angle, and host angles such as logging, mostly produce judgements with no wrong
output — a log line that cannot identify its request, a duplicated helper. Report those labelled
**opinion**, per *Producing review findings*. The prose angle reports **unbacked** passages: no
evidence class applies, and the disposition is deletion, not argument.

### Gaps

What the change implies but does not contain: a changed branch with no test; a migration with no
working downgrade; a UI flow with no error, empty or loading state; docs describing behaviour the
code no longer has; a new setting with no way to set it.

### Security

Data reachable from the wrong account; an endpoint or tool missing its account or role check; a
secret the diff writes to a row, a log line, analytics event properties or the browser; auth
failures that misreport infrastructure errors as rejected credentials; user-authored text rendered
twice through a template engine.

### Duplicated code and technical debt

A value derived again where one owner already exists — the host instructions' *Topic Map*, if it
has one, may name owners; a new helper that copies an existing one (search for the shape, not just
the name); dead code nothing calls.

### Prose that prevents no wrong action

The host instructions' *Writing things down* says what prose may carry; this angle checks the diff
against it. Take every comment, docstring, log message, test name and test docstring, and topic-file
sentence the diff adds or rewrites, **and every unchanged one whose stated reason the diff
deleted**. Text a refactor only moved or re-indented is not new
(`git diff --color-moved=plain --color-moved-ws=allow-indentation-change` shows it); user-facing
strings are product copy, not this angle's. For each, name the wrong action a reader would take
without it; a test name is backed by the defect or requirement it pins. Report the passage quoted,
with that action or **none**. Findings:

- it names none, restates the code beside it, or repeats another passage — **delete** it;
- the diff made its premise false — that is **Contract**, not unbacked;
- it names a set member by member — name the property they share instead;
- what the diff wrote is over the comment or docstring budget in *Writing things down*. Untouched
  text around it is not this PR's finding.

Separately, check every AI system-prompt example the diff adds or changes against the rules of the
same prompt; one that contradicts a rule is **Contract**.

## Step 3 — Falsify before reporting

For every finding, one more agent in parallel gets **the claim and the code it names**, not the
reviewer's reasoning, and is asked to refute it: does the failure actually occur on this branch? Drop
refuted findings. Keep a finding the falsifier could not settle, and mark it as such.

## Step 4 — Report

Report in the terminal, grouped by angle, most severe first within each; every finding carries its
evidence class and failure. List angles with no finding explicitly — silence is indistinguishable
from an agent that did not run.

With `--comment`, also post the report as one PR comment with `gh pr comment <number> --body-file`;
if Step 1 found no PR, say the report was not posted.

**Without `--fix`, stop here** — do not fix anything and do not file issues; those are
`pr-review-triage` and `issue-filing`. Report first either way.

**A failing check is not a finding**, with or without `--fix`: the host instructions' *Quality
gates* decides it — make it green, then say so.

## Step 5 — `--fix` only: triage, then act

**Invoke `pr-review-triage` and follow it.** `--fix` does not mean apply every finding — its
dispositions include **nothing**; it means you carry them out now instead of handing them back.

**A finding the falsifier confirmed as pre-existing** is not automatically this branch's to fix. It
may mean the branch's scope was wrong — say so and let the user choose.

Then **Gate 3 again on what you changed** (the host instructions' *Quality gates*). Report what each
finding's disposition was, including the ones you left alone and why.
