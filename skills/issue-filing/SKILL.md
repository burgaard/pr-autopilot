---
name: issue-filing
description: File a GitHub issue correctly — search first so a duplicate does not split the evidence, decide whether to update an existing issue or open a new one, keep low-priority, non-urgent work (unobserved findings, defects with a workaround, technical debt, test chores) out of the backlog entirely, revise a stale body instead of correcting it in comments, set the type and labels at creation time, and record ordering dependencies as links rather than prose. Use when opening an issue, extracting a finding from a review into an issue, commenting on, reopening or updating an existing issue with new evidence, rewriting or retitling an issue body, searching for a duplicate before filing, filing a bug or task, typing or labelling an issue, linking issues to an epic, or deciding whether something is worth filing at all.
---

# Filing an issue

The host instructions' *An issue states a goal, not a design* governs what goes in the body. This is
everything else: whether to file, where it lands, and how it is linked.

## 1. Do not file at all

**An issue must be urgent, whatever its evidence class — proven included.** File only when at least
one holds:

1. **The damage escapes the system** — data destroyed, data exposed to the wrong account, money
   mis-charged, a false fact published to customers.
2. **Customers hit it in normal use and cannot get around it** — a customer or support report, or a
   proven defect on a common path. A status stuck on "processing" for every scheduled job that found
   nothing qualifies, though only the display is wrong.
3. **It blocks agreed work** — a slice of a sequence the user approved, or a prerequisite of an open
   issue that itself meets this bar.
4. **The user asked for it to be filed.** That includes `pr-autopilot`, which files the issue a PR is
   for when the work has none: the user has asked that every PR be for an issue.

None of these is filed, even when (1)–(3) seem to hold — only (4) overrides this list:

- a defect the caller can repair — an error they can retry or correct, a workaround, a re-upload;
- a failure that retries itself, or is already recorded as failed and reaches your error tracker;
- a presentation mismatch on a rare path while the underlying record is right;
- an amount too small to matter even at its worst case;
- test-only work — coverage, helpers, harness duplication — when nothing has regressed;
- consolidation, dead code, or a guard against a mistake nobody has made;
- observability no support question has asked for;
- anything `speculative`, and anything `latent` or `needs-measurement` whose damage stays inside the
  system.

Judge each defect separately: an issue carries only the part that meets the bar.

A defect below the bar announces itself the first time it matters, with a reproduction attached,
which is a better issue than the one you would write now. Say the assessment out loud — in the
reply, on the thread, in the summary — rather than filing it.

(1) is not "could this be undone in principle" (the host instructions' *Producing review findings*).
An error logged, a request failed, a task retried, a wrong value you can correct and re-run are all
repaired from inside the code.

**A finding below the bar in code you are already changing gets what `pr-review-triage` gives it —
fix here, instrument, or nothing — and never an issue.** "A small change whenever someone is next in that file" is not an issue; nobody
schedules it.

## 2. Search first — the default is that an issue already exists

**Never open an issue without searching.** A duplicate splits the evidence, and whichever copy the
fix lands against leaves the other open forever.

```
gh issue list --search "<terms>" --state all --limit 20
```

Search the **symptom, the symbol and the mechanism, not your title** — two issues proposing the same
change can share no keyword. The function, the file, the error string,
the SQLSTATE. Search **closed** issues too: one that recurs is never re-filed. Reopen it with the new
evidence only if that evidence meets §1.

## 3. Update, or open a new one

**Update** when it is the same defect with new evidence (comment), when the scope changed (**edit the
body**, retitle if needed), or when an existing issue is a superset (comment there). **Never widen an
issue with residue that fails §1.**

**Open a new one** when the root cause is different, or the fix is a different change — one issue
maps to one landable change — and it meets §1 on its own.

**An open issue is a live document: revise the body, do not correct it in comments.** The body is the
current state and must be actionable alone. A correction added as a comment leaves the false
statement published above it. **Three or more comments correcting one issue means the body stopped
being true two comments ago** — fold what is still true into it and delete those comments, your own
only.

**A closed issue is frozen.** Never rewrite one or delete its comments; new information that meets §1
is a new issue that links back.

**Verify before you re-publish.** Every file, symbol and test path a revised body names must exist on
the default branch, or be named as something a numbered slice delivers.

## 4. Link them

- **A part of a larger issue** is linked by blocked-by when the two depend on each other, in the
  direction the dependency runs. When each needs something of the other, file the remainder as its
  own issue too, so the chain has no cycle. This skill does not use sub-issues. Work that merely surfaced
  during the same effort is not a part; link it as relates-to.
- **Blocked by** (`--add-blocked-by`) — **record every ordering dependency here, never only in
  prose.** A sequence in an epic's body is invisible from the issue someone picks up. The test is
  "cannot start **or cannot be verified** until the other lands"; the second half is the one usually
  missed. A shared file is not a dependency.
- **Relates to** — mention `#N` and **say why**. A bare `#N` is noise.

Keep the sequence and mapping in the **larger issue**, not spread across its parts.

## 5. Type and labels, at creation time

Confirm the types with `gh api graphql -F owner='{owner}' -F name='{repo}' -f
query='query($owner:String!,$name:String!){repository(owner:$owner,name:$name){issueTypes(first:20){nodes{name}}}}'`
rather than trusting a list here. When it returns no types, skip the type: the kind is carried by a
label instead, and only if `gh label list` shows one that fits.

A flaky or order-dependent test is a **Bug**; a refactor, consolidation, rename or migration is a
**Task** — or the label that carries that kind, when the repo has no types.

**Enumerate labels with `gh label list` before choosing** — never from memory or from a list written
here; the repo's own labels are the only ones that exist. **speculative**, **latent** and
**needs-measurement** mark findings §1 keeps out; if you are reaching for one, check §1 and say the
assessment out loud. Also easy to miss, where the repo has them: **technical debt** (on an issue that
meets §1 and whose cause is unfinished work — never a reason to file on its own); **PII** (personal
or customer row data, including data crossing an account boundary); **documentation** (a wrong
published contract — an OpenAPI description, a published schema — not just prose); and any label
that tells others they must rebuild or reinstall something after it merges.

**State in the body what no label can carry.** Severity and ordering have none: a defect that loses
customer data says so in its first paragraph.
