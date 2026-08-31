---
name: issue-filing
description: File an issue correctly — search first so a duplicate does not split the evidence, decide whether to update an existing issue or open a new one, keep unobserved findings out of the backlog entirely, revise a stale body instead of correcting it in comments, set the type and labels at creation time, and record ordering dependencies as links rather than prose. Use when opening an issue, extracting a finding from a review into an issue, commenting on or updating an existing issue with new evidence, rewriting or retitling an issue body, searching for a duplicate before filing, filing a bug or task, typing or labelling an issue, linking issues to an epic, or deciding whether something is worth filing at all.
---

# Filing an issue

**An issue states a goal, not a design.** Four things and nothing else: what is wrong or wanted (one
paragraph); why it matters; how you will know it is done; what is out of scope where a reader would
assume otherwise. If it does not fit on one screen, it is a design document — cut it. Long bodies
fail twice: they read as settled, so nobody re-derives the goal and the wrong thing gets built
confidently; and every extra claim is another statement that can go stale, so a long issue is
**wrong** sooner than a short one. The test: *could someone who disagrees with your solution still
act on this issue?*

This skill is everything else: whether to file, where it lands, and how it is linked.

## 1. Do not file at all

**A finding reasoned only from code shape is not an issue** (`speculative`). Hardening for inputs
nobody has sent comes back on its own the first time it matters, with a reproduction attached, which
is a better issue than the one you would write now. Say the assessment out loud rather than filing
it.

**`latent` findings are not filed either, unless the fallout is unrecoverable.** The same argument
applies as above and it is the whole bar: an unreached defect surfaces on its own the first time it
is reached, and then it arrives as a `proven` bug with a stack trace. Being *provably* wrong when
reached buys nothing extra in the backlog — what buys a place is that the first occurrence does
damage nothing can undo: data destroyed or exposed across an account boundary, money mis-charged, a
false fact published to customers. An error logged, a request failed, a task retried, a wrong value
you can correct and re-run — all recoverable, so all an assessment said out loud.

The test before filing anything: **would you pick this up in the next month?** If not, it is a
deletion. A backlog nobody can read is worth less than one that is missing things.

## 2. Search first — the default is that an issue already exists

**Never open an issue without searching.** A duplicate splits the evidence, and whichever copy the
fix lands against leaves the other open forever.

```
gh issue list --search "<terms>" --state all --limit 20
```

Search the **symptom and the symbol, not your title** — the function, the file, the error string,
the error code. Search **closed** issues too: one that recurs is reopened with the new evidence,
never re-filed.

## 3. Update, or open a new one

**Update** when it is the same defect with new evidence (comment), when the scope changed (**edit the
body**, retitle if needed), or when an existing issue is a superset (comment there).

**Open a new one** when the root cause is different, or the fix is a different change — one issue
maps to one landable change.

**An open issue is a live document: revise the body, do not correct it in comments.** The body is the
current state and must be actionable alone. A correction added as a comment leaves the false
statement published above it. **Three or more comments correcting one issue means the body stopped
being true two comments ago** — fold what is still true into it and delete those comments, your own
only.

**A closed issue is frozen.** Never rewrite one or delete its comments; new information is a new
issue that links back.

**Verify before you re-publish.** Every file, symbol and test path a revised body names must exist on
the main branch, or be named as something a numbered slice delivers.

## 4. Link them

- **Parent / sub-issue** — **a child must be required for the parent to close.** Work that merely
  surfaced during the same effort is not a child; making it one lets the epic read complete while a
  blocker remains.
- **Blocked by** — **record every ordering dependency as a link, never only in prose.** A sequence in
  an epic's body is invisible from the issue someone picks up. The test is "cannot start **or cannot
  be verified** until the other lands"; the second half is the one usually missed. A shared file is
  not a dependency.
- **Relates to** — mention the number and **say why**. A bare `#N` is noise.

Keep the sequence and mapping in the **parent**, not spread across children.

## 5. Type and labels, at creation time

An untyped issue is invisible to every board the team plans with. Enumerate the types and labels your
tracker actually has before choosing — never from memory, and never from a list written in a skill
file, which is exactly what goes stale.

A flaky or order-dependent test is a **Bug**; a refactor, consolidation, rename or migration is a
**Task**.

Three labels decide §1 — **latent**, **needs-measurement** and **speculative** — and all three mean
*not filed*, unless the unrecoverable-fallout bar above is met. If you are reaching for one, say the
assessment out loud instead.

**State in the body what no label can carry.** Severity and ordering have none: a defect that loses
customer data says so in its first paragraph.
