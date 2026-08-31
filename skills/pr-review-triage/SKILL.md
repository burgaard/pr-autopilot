---
name: pr-review-triage
description: Triage PR review comments by evidence class and site count into fix-here / extract / instrument / nothing / escalate / record / ask / push back, keep a PR from growing under review, push back with evidence on findings that are wrong, keep unobserved findings out of the backlog entirely, route transaction-boundary findings to a design pass instead of a spot fix, and keep a fix from adding the named concept the next round finds. Use when addressing review comments, responding to a code review, working through unresolved PR threads, deciding whether a reviewer's one-line fix is really a design change, deciding whether to disagree with a finding, before reporting a review round complete, or when a review round keeps finding new problems.
---

# PR review comment triage

**First, fetch the comments.** Unresolved threads on the branch's PR are the input; local review
output is a different thing and is not a substitute. Skipping this is not hypothetical — a session
ran this skill three times without ever querying the PR, triaged local output instead, and twice
reported "no new findings" while 28 comments sat unread.

```
gh api graphql -f query='{ repository(owner:"OWNER",name:"REPO") {
  pullRequest(number:N) { reviewThreads(first:100) { nodes {
    isResolved comments(first:1){ nodes { path line databaseId body } } } } } }'
```

A review comment is not automatically a change to this PR, and not automatically an issue either.
Four independent questions decide what happens to it:

0. **Is it right at all?** (§2) — it can be wrong about the mechanism, trigger, severity or fix.
1. **What evidence does it carry?** (§2) — proven, latent, speculative, opinion, contract, consequence.
2. **One site, or one of several?** (§3) — the reviewer reports the site they saw, not the count.
3. **Where would the fix land?** (§4–§5) — in scope, another subsystem, a design decision.

Dispositions: **fix here**, **extract**, **instrument**, **nothing**, **escalate**, **record**,
**ask**, **push back**.

Getting the evidence class wrong costs more than getting the scope wrong. A speculative fix is
chosen without knowing the real input distribution, and can trade a loud failure for a silent one.

## 1. Measure the round first

| Signal | Threshold |
|---|---|
| Findings per round | Flat or rising across 3+ rounds |
| Findings on the *previous round's* code | More than half |
| A fix that needed another fix | Any, where both fixes changed behaviour |
| Response diff vs. original change | Approaching or exceeding it |

**Score these on implementation, not code comments.** Prose only the next reader of the source will
see — a comment, an internal docstring, an architecture note — settles in one edit and stays settled,
so rewording it twice is not churn. A **published** string is not that: an OpenAPI `description`, a
tool schema, any docstring a generated SDK or an agent consumes. A consumer has already built against
it, so it counts as implementation like any other contract.

**Two or more firing: stop expanding.** Say so, propose the split, let the human decide. Row three is
the one you control — §11.

**The finding count measures the reviewer, not the code.** One subsystem returned 15/16/15/15 across
four high-effort rounds while a low-effort review of the same code in the same hour returned zero.
So review high once, early, then drop the level; and **terminate on severity, not emptiness** — "no
finding that changes runtime behaviour" is decidable, "no findings" is not.

Measure the *classes* too. A mostly-speculative round should produce almost no code; a
mostly-contract round can be large without being churn.

**Findings the issue never scoped mean the issue was underspecified.** Amend it rather than
absorbing them.

## 2. Classify by evidence

| Class | The test | Disposition |
|---|---|---|
| **Proven** | Can you write a failing test today, without inventing a payload nobody has sent? | Fix here |
| **Latent** | Provably wrong when reached; you can name the absent condition | **Nothing, unless the first occurrence is unrecoverable** (§4) |
| **Speculative** | Hypothesised from code shape; no reproduction | **Instrument, or nothing.** Never fix in the round that found it |
| **Opinion** | Severity, naming, where a rule lives. No defect | Extract or ask |
| **Contract** | A published statement is false — comment, docstring, schema, issue body | **Fix here, always** |
| **Consequence** | True statement about what this change does elsewhere | Record |

Not a severity ranking — the class says what you know, not how much it matters. Not a way to
dismiss — calling something speculative requires stating the condition you could not evidence, just
as proven requires the reproduction. A reviewer supplies the evidence; the class and the disposition
are the author's, so a label arriving with a finding is an input, never the answer. Not fixed
— re-classify when evidence changes; a latent finding whose activating change is in this PR is
proven.

**Races, retries, caches, unbounded inputs, malformed rows, resource exhaustion and "a vendor could
send X" are speculative until someone shows them happening.**

### Is the finding actually right?

The table assumes it is true. A finding can cite file and line, say "reproduced by execution", and
still be wrong. Which response you owe depends on **your** confidence:

- **Confident it is wrong → push back, fix nothing.** Do not fix it anyway "to be safe": that lands
  an unjustified change nobody can explain, and teaches the next round that findings are accepted
  rather than assessed.
- **Unsure → flag the doubt and act anyway.** Say which part you doubt and what would settle it.

**Agreeing costs what disputing costs.** Walk the code, run the case, or name the condition the
finding needs and show it cannot arise — before accepting it as much as before refusing it. *"I don't
think so"* is a dodge, and so is "that sounds right". Accepting a reviewer's claim about a mechanism
without reading the mechanism is how a working guard gets deleted and a record-corrupting bug gets
filed as harmless.

**Check the claim, not something near it.** A satisfied-feeling check on an adjacent proposition is
the common failure: grepping a recorded run for exception modules does not establish which
exceptions escape unwrapped — only the `except` clauses do. Before asserting, name the command whose
output would make your sentence **false**. If you cannot name one, you are concluding from a model
of the code rather than from the code.

Three shapes, only the first a refusal:

- **Wrong** — the mechanism does not exist or the trigger cannot arise. Change nothing.
- **Right, framing wrong** — fix it *and* correct the framing in the same reply. Silently absorbing
  an overstated severity corrupts §13's counts.
- **Diagnosis right, suggested fix wrong** — take the diagnosis, replace the repair, say both.

### Contract findings

A comment asserting a **mechanism** must be true where its reader stands — a body citing a branch
about to be deleted is false the moment it goes. **Deleting the assertion is a fix**, and usually the
right one: most mechanism prose should not have been in the code.

### Instrumenting

Measure whether the condition occurs, change no behaviour, decide later. **Hard ceiling: one counter
or one throttled log.** Once it grows a dedup key and a severity policy it is the thing under review,
not an instrument. Where the unknown is a vendor or environment, the instrument is a **constructed
probe** — production covers whichever paths happen to run, and the cases in doubt are the ones it
never exercises.

### PII and security are not a class

A severity attribute crossing all six. Route by evidence, with one override: a **proven** security or
cross-account-data defect is never deferred for scope — **escalate** it (§8).

## 3. One site, or a class?

**One site is a fix here; two or more is an extraction with a design decision in it.**

Before accepting any fix-here: grep the symbol, then grep the **shape** of the mistake (the second
site rarely shares a name), then read whatever your repo says about the paths involved.

| | Isolated | A class |
|---|---|---|
| Disposition | Fix here, with its test | Extract — the issue is the mechanism |
| The fix | The reviewer's suggestion | One owner for the rule, every site converted, a guard against re-deriving |

Three tells it is a class: the fix would have to be repeated verbatim elsewhere; two sites already
disagree today; your conventions doc already names an owner ("X has ONE owner; never re-derive it").

**A partial fix of a class is worse than none** — it removes the symptom that would have led to the
others. Say the count in the reply and the issue: *"one of four sites"* is what stops the next round
re-proposing the spot fix. The count applies to contract findings too — a false claim in a comment
has almost always been copied.

## 4. Extract — but extraction is not free

Filing costs nothing in the moment, which is why it runs away: four rounds extracting a dozen
findings each produced 46 issues and 237,000 characters that were later deleted wholesale.

Two tests before filing:

- **Would you pick this up in the next month?** If not, it is a deletion, not an extraction.
- **Is it already covered?** Comment on the existing issue; a second one splits the evidence.

**Speculative findings are not filed at all.** Reasoned from code shape, never observed — they come
back on their own the first time they matter, with a reproduction attached, which is a better issue
than the one you would write now. Say so on the thread so the reviewer knows it was assessed, not
missed.

**Latent findings are not filed either, unless the fallout is unrecoverable** — data destroyed or
exposed across an account boundary, money mis-charged, a fact published wrongly to customers.
*Proven wrong when reached* is a stronger claim than speculative and it still does not earn a backlog
entry, because the same argument disposes of both: a defect nobody has reached announces itself the
first time someone reaches it, and arrives as a `proven` bug with a stack trace. Only fallout nothing
can undo makes waiting for that unacceptable. An error logged, a request failed, a task retried, a
value you can correct and re-run — say it out loud instead.

Otherwise extract, rather than fix here, when: it touches a subsystem outside the PR's stated scope;
it is a concurrency/transaction/retry/caching/ordering concern (§5); it is a design decision rather
than a defect; the same mistake exists at other call sites; it needs a migration or backfill for
data already written; the same fix has already failed once; it changes unrelated user-visible
behaviour; or it is pre-existing and merely adjacent.

## 5. Concurrency and transaction boundaries: always a design pass

Savepoints, transactions, sessions, retries, redelivery, idempotency, caches, locks, races, TOCTOU —
extract by default, even when handed a one-line fix. The correct fix depends on invariants held by
code you are not looking at, so a local change that reads as obviously right is routinely wrong.

Observed failure shapes: the fix is **inert** (a retry that never retries because the surface acks
everything); the guard **does not cover the fault** (an ORM's nested-transaction helper flushes
before emitting the SAVEPOINT, so the flush is outside the guard); the fix **relocates the failure**
(skipping a terminal stamp leaves a row no sweep reclaims).

Answer all four in writing, with file and line, before proposing any such fix:

1. Who else reads this state? Enumerate consumers.
2. What replays, and is it idempotent? Does it re-send mail, re-charge, re-write a file?
3. What is the terminal state, and what sweeps it?
4. What does the framework actually do? Read the pinned dependency's source.

Cannot answer all four from evidence → extract.

## 6. Fix here

All four must hold: **proven or contract** class; **one site**; **a defect in code this PR wrote**;
**no design decision**.

Qualifying: a false comment or stale doc claim, an off-by-one with a failing test, a test pinning
the wrong thing, a reproduction the reviewer handed you.

**Not qualifying however small:** a missing guard, an unbounded operand, a malformed-input path, a
widened cap. Those are speculative — instrument instead.

Prefer the reviewer's exact suggestion; they traced the call path. But **run it before keeping it** —
a suggestion that fails the suite or over-corrects past its case is right-diagnosis-wrong-fix. And
their suggestion is a *fix*, not a *classification*.

## 7. Ask the human

When two readings lead to materially different work and neither is obviously right, or a finding
contradicts an instruction you were given. **Asking is not pushing back** — you push back when you
know it is wrong and can show it; you ask when the choice between two defensible readings is
theirs. Do not downgrade an evidenced disagreement into a question, or upgrade a hunch into a
pushback.

**Re-open a decision when a finding changes its premise**, not only when it contradicts it.

## 8. Escalate and record

**Escalate** — a proven security, auth or cross-account-data defect found incidentally. Its own
small PR, and tell the human immediately.

**Record** — a consequence finding: nothing to fix, but a metric's meaning changes at deploy. The
failure mode is silence six months later. Leave a marker in the architecture note or on the owning
issue naming the deploy as the break point. Do not file a bug for it.

## 9. Read what you are joining or deleting

Before removing a comment, docstring, test or drift guard to make a change fit, check whether it is
the argument against the change. **If the deleted text was right, the change is wrong.**

Before adding a call site to a shared helper, or a type to a list something dispatches on, read that
collection's own contract — the argument against joining it is usually written at its definition,
not at yours.

Mirror: when you remove a **mechanism**, grep for everything that cited it.

## 10. Writing the extraction issue

Your issue conventions govern the body (see `issue-filing`). Three things specific to extracting from
a review:

- **The pull to paste the analysis in is strongest here.** Keep two things: the failure in a
  paragraph with one file:line, and the constraint a fix must satisfy in a sentence. Not the
  call-path trace, not the options table — you are extracting *because the decision is not yours*.
- **State the failure against the main branch, not your branch.** A body citing a symbol that exists
  only on the branch is false the moment it is deleted, which is when the issue starts being read.
- **Search on the mechanism, not the title.** Two issues proposing the same change share no keyword.

## 11. Your own fixes

**Delete, or add a guard. Do not add a named concept to the path under review.** A fix that
introduces a function, property or constant there creates interactions the next round finds; five
such fixes in one PR generated findings in every following round, and the only clean ones were
deletions. Tests, instruments and any tracking calls your conventions mandate are not what this
means. If the fix seems to need a new name in the code itself, stop and say so.

**Run your own cold review on the response diff before §12's replies, not after.** A reply is a
published claim; a wrong one is a contract defect, and §12 resolves the thread that would have
caught it. For a function that derives a fact, the break-it prompt is an **ablation**: take a real
recorded input, remove or null each field in turn, and assert the output never gets *more*
confident.

## 12. Replying

One reply per thread. **Resolve only what you actually changed** — a thread you extracted, pushed
back on, flagged doubt on, or left for a human to decide stays open. Never resolve a thread you did
not act on.

**A disagreement leaves the thread open** — resolving one you pushed back on closes the conversation
from the side that did not get the last word.

**Lead with the disagreement, not the fix.** A pushback buried under three paragraphs of changes
reads as agreement. Dispute the claim, never the reviewer. When a judgement call had no derivable
answer, say so and name what would change it. When the reviewer is right about something you argued,
say so directly; do not re-argue a point you lost.

## 13. Reporting back

Lead with **class counts** and the churn measurement — *"18 findings — 4 proven, 5 latent, 6
speculative, 2 contract, 1 consequence"* says how much code the round should produce, which a
disposition count does not. If churn signals are firing, say so before the list of fixes.

**Then name every pushback and flagged doubt, before the fixes.** Those are what the human is most
likely to overturn and the first thing to vanish from a summary organised around what got fixed. A
round where you disputed nothing is worth a sentence saying so.

**Report the classes you assigned, not the ones claimed.** A summary echoing the review's framing has
skipped the triage.

When a previous round's fix turned out to be wrong, **say so first and plainly** — what the old
behaviour was, what the new one is, which is worse.

**Close with two lines, verbatim fields rather than prose.** A rule you have to write a sentence
about is one you notice breaking; §11 and §12 are the two most often lost, because they ask you to
remember to look rather than to produce anything:

```
Threads resolved: N — none extracted, disputed, or awaiting you
Cold review on response diff: ran | skipped (<10 lines)
```
