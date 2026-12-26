---
name: pr-review-triage
description: Triage PR review comments of every kind (code, comments, docs, tests) against the goal of the PR and in proportion to what they touch, by evidence class and site count into fix-here / extract / instrument / nothing / escalate / record / ask / push back, keep a PR from growing under review or being pulled in opposite directions by successive rounds, push back with evidence on findings that are wrong, keep non-urgent findings out of the backlog entirely, route transaction-boundary findings to a design pass instead of a spot fix, and keep a fix from adding the named concept the next round finds. Use when addressing review comments, responding to a code review, working through unresolved PR threads, deciding whether a reviewer's one-line fix is really a design change, deciding whether to disagree with a finding, before reporting a review round complete, or when a review round keeps finding new problems.
---

# PR review comment triage

**First, fetch the comments.** Unresolved threads on the branch's PR are the input; local
`/code-review` output is a different thing and is not a substitute: triaging it reports "no new
findings" while the PR's own threads sit unread.

```
gh api graphql -F owner='{owner}' -F name='{repo}' -F number=N -f query='
  query($owner:String!,$name:String!,$number:Int!){ repository(owner:$owner,name:$name) {
  pullRequest(number:$number) { reviewThreads(first:100) { nodes {
    isResolved comments(first:1){ nodes { path line databaseId body } } } } } } }'
```

**Say what the PR is for before reading the findings** — its goal, the design it chose, and what
it ruled out, in a sentence each. A finding is written from the diff its reviewer saw. It does not
know the requirement, what earlier rounds decided, what the issue or plan set aside as a non-goal,
or why the code or sentence it flags has the shape it has. So a finding is weighed against that
goal and never followed as a direction of its own: rounds answered each on their own terms pull the
code and its prose one way and then back. **A finding that re-finds a decided trade-off
(`issue-scoping` §3) is pushed back by citing the decision in the reply.**

**Every kind of finding** — code, a comment, a topic file, a test or its name, a log line, an
instrument — goes through the questions below, and **nothing** is open to all of them.

Five independent questions decide what happens to a finding:

0. **Is it right at all?** (§2) — it can be wrong about the mechanism, trigger, severity or fix.
1. **What evidence does it carry?** (§2) — proven, latent, speculative, opinion, contract, consequence.
2. **One site, or one of several?** (§3) — the reviewer reports the site they saw, not the count.
3. **Where would the fix land?** (§4–§5) — in scope, another subsystem, a design decision.
4. **How much does what it touches matter?** (§6) — critical code is discussed and decided;
   trivial code and prose are settled in one pass or left alone.

Dispositions: **fix here**, **extract**, **instrument**, **nothing**, **escalate**, **record**,
**ask**, **push back**.

## 1. Measure the round first

| Signal | Threshold |
|---|---|
| Findings per round | Flat or rising across 3+ rounds — **counting findings that change implementation, or prose already corrected once** |
| Findings on the *previous round's* code | More than half — **full-diff rounds only**, see below |
| A fix that needed another fix | Any, where **both** fixes changed behaviour, **or both reworded the same passage** |
| Response diff vs. original change | Approaching or exceeding it — **implementation lines, not reworded prose** |

**A first correction to prose is not churn; a second one is.** A comment, an internal docstring or
a `docs/architecture/` file normally settles in one edit, so a round made mostly of first
corrections is a small round however long its list. **A passage that draws a finding again after it
was corrected, or that two rounds pull in opposite directions, is deleted** — never reworded —
unless it is the one place a decision of this PR is recorded, in which case it is cut to that
decision. A **published** string — an OpenAPI `description`, an MCP tool description, any docstring
a generated SDK or an agent consumes — is prose too, held to the host instructions' *Writing things down*.

Do the arithmetic before invoking a signal: a first correction counted into row three makes a small
round read as churn.

**Two or more firing: stop fixing finding by finding; the review does not stop.** Churn means a
requirement or the design is unclear, and the only ways out are to **make them clear** and to
**split out the adjacent or larger work** — often both. Say which signal fired, name the
requirement nobody stated or the design that does not hold, propose the way out, and let the user
decide. Never stop, skip or recommend ending review because rounds keep finding things.

**A check two fixes have reversed is measuring a stand-in.** Remove the uncertainty it guesses at
(give the code the fact directly) rather than tuning it a third time.

**Row three alone is enough to step back:** when a fix needs a fix, the design is usually the
defect, so lay out design options and recommend one (`issue-scoping` §4) before proposing any split.
The recommendation can be to do it in this PR, when the design is small or central to the issue. Row
three is the one you control — §11.

**After round one, review the delta rather than the whole change set.** Round one covers everything
at high effort; every round after it sees only what changed since the last one. With git that range
is `<last-reviewed-sha>..HEAD` — derive it from the previous round's own commit, never from a counted
`HEAD~n`: a round can produce more than one commit. Full-diff re-review at high effort turns up new
speculative material in code it already cleared, so it does not converge.

**A delta round breaks signal two, so do not read it there.** The delta *is* the previous round's
fixes, so every finding lands on them by construction and the ratio is 1 whatever the code is like.
On a delta round the churn question is a count rather than a ratio: **does this round return as many
findings as the round that produced the code it is reviewing?** Twice in a row is what the ratio was
measuring. Signal one survives and sharpens — the scope shrinks each round, so a flat count means the
rate is climbing.

**Once a round has no finding that changes runtime behaviour, your edits are the next round's
input.** From then on a trivial-row finding (§6) gets **nothing** or a **deletion**, never a
rewording. Cutting a name or sentence down to what its fixture or the code shows counts as a
deletion.

**After round one, the default answer is a reply, not a change.** A speculative or opinion finding
gets **nothing** or **push back**, never a fix, and the reply states its class and why, so the next
reviewer reads it as assessed rather than missed; §8 and the irreparable latent rule in the host instructions'
*Producing review findings* still win. A finding that repeats one already
answered, with no new evidence, gets a link to the earlier reply and no change. Every change you make
is input for the next round, so a change made to end a round lengthens the review.

**The finding count measures the reviewer, not the code.** That is not a reason to discount a round: findings a medium-effort pass keeps producing mean the
work was easy to poke at.
So review high once, early, then drop the level. **Review ends on a round that returns no new
finding**, inline or in the review body. A finding a reviewer re-raises against a thread already
answered is not new (the host instructions' *Producing review findings*). Rounds that keep changing implementation are the signals above, with
the ways out given there.

Measure the *classes* too. A mostly-speculative round should produce almost no code; a
mostly-contract round can be large without being churn.

**Findings the issue never scoped mean the issue was underspecified.** Amend it (`issue-scoping` §3)
rather than absorbing them.

## 2. Classify by evidence

| Class | The test | Disposition |
|---|---|---|
| **Proven** | Can you write a failing test today, without inventing a payload nobody has sent? | Fix here |
| **Latent** | Provably wrong when reached; you can name the absent condition | **Nothing, unless it meets `issue-filing` §1** (§4) |
| **Speculative** | Hypothesised from code shape; no reproduction | **Instrument, or nothing.** Never fix in the round that found it |
| **Opinion** | Severity, naming, where a rule lives. No defect | Ask, or nothing — after §3's count when it is about the shape of a mechanism this PR introduced |
| **Contract** | A published statement is false — comment, docstring, schema, issue body | **Make it true, once** — by the smallest change that does; deleting the claim counts |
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
think so"* is a dodge, and so is "that sounds right". "The test does not cover X" assumes the invariant the test is named for: check it
holds in the code under test before widening the test, and narrow the name when it does not.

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
right one: the comment budget in the host instructions' *Writing things down* means most mechanism prose should not have been in the code.

**Contract is about truth, not completeness** (the host instructions' *Producing review findings*); answering
"this leaves out X" by adding X is how a passage grows a new claim for each round to test.

**A Contract finding on prose this PR wrote — review rounds included — is evidence the passage
should not exist.** Delete it unless you can name the wrong action a reader takes without it
(the host instructions' *Writing things down*); only then make it true. Rewording gives it a reason it never had,
and that reason is the next round's finding.

### Instrumenting

Measure whether the condition occurs, change no behaviour, decide later. **Hard ceiling: one counter
or one throttled log.** Once it grows a dedup key and a severity policy it is the thing under review,
not an instrument. Where the unknown is a vendor or environment, the instrument is a **constructed
probe** (`issue-scoping` §5).

### PII and security are not a class

A severity attribute crossing all six. Route by evidence, with one override: a **proven** security or
cross-account-data defect is never deferred for scope — **escalate** it (§8).

## 3. One site, or a class?

**One site is a fix here, with its test; two or more is a design decision first** — options and a
recommendation (`issue-scoping` §4), then fixed here when the design is small or central to the
PR, otherwise extracted (§4). Count the sites as `issue-scoping` §4 does before accepting any
fix-here, contract findings included.

**A partial fix of a class is worse than none.** Say the count in the reply and the issue: *"one of
four sites"* is what stops the next round re-proposing the spot fix.

## 4. Extract — but extraction is not free

**An extraction is filed only if it meets `issue-filing` §1** — every class, proven included. One
that fails it gets the disposition **nothing**: say so on the thread, so the reviewer knows it was
assessed, not missed. One that meets it is still checked for cover first — comment on the existing
issue; a second one splits the evidence.

Keep a finding out of this PR when: it touches a subsystem
outside the PR's stated scope; it is a concurrency/transaction/retry/caching/ordering concern (§5);
it is a design decision rather than a defect; the same mistake exists at other call sites; it needs a migration or backfill for
data already written; the same fix has already failed once; it changes unrelated user-visible
behaviour; or it is pre-existing and merely adjacent. Under `pr-autopilot` its scope decision weighs
these (*Deciding* step 4).

## 5. Concurrency and transaction boundaries: always a design pass

Savepoints, transactions, sessions, retries, redelivery, idempotency, caches, locks, races, TOCTOU —
out of this PR by default, even when handed a one-line fix. The correct fix depends on invariants held by
code you are not looking at, so a local change that reads as obviously right is routinely wrong.

Failure shapes to check for: the fix is **inert** (a retry that never retries because the surface acks
everything); the guard **does not cover the fault** (SQLAlchemy's `begin_nested()` flushes before emitting the
SAVEPOINT); the fix **relocates the failure** (skipping a terminal stamp leaves a row no janitor
reclaims).

Before proposing any such fix, write `issue-scoping` §4's design note, naming the symbols. The note
must also answer these four:

1. Who else reads this state? Enumerate consumers.
2. What replays, and is it idempotent? Does it re-send mail, re-charge, re-write a file?
3. What is the terminal state, and what sweeps it?
4. What does the framework actually do? Read the pinned dependency's source.

Cannot answer all four from evidence → keep it out of this PR (§4).

## 6. Fix here

**Spend process in proportion to what the finding touches**, judged against a reasonably clean
design and a clear requirement — not against what a reviewer could still say about it.

| It touches | Then |
|---|---|
| **Critical** — money, data destroyed or exposed, auth, what a role may see or do, a published contract, anything not repairable from inside the code | **Discuss and decide.** State the requirement and the design; a spot fix is not enough even when one is handed over (§3, §5, §7) |
| **Ordinary code** | The four conditions below |
| **Trivial** — internal prose, a test name, log wording, an instrument, anything whose failure costs a reader a minute | **One pass**: a deletion, the smallest change that makes it true, or **nothing** — in that order of preference. No design discussion, and no second pass — a second finding on it is §1's signal |

Giving the trivial row the critical row's process is bikeshedding; the reverse is a missed design
decision. An instrument or helper added mid-review that starts drawing findings of its own has left
the trivial row: say what it is for, and delete it if the PR's goal does not need it.

**A finding that asks for a decision about code this PR does not change to be stated in prose is
answered on the thread** (the host instructions' *Writing things down*). When a prose finding goes to the user (§7), the recommended
option is deletion or nothing, never a new sentence.

All four must hold: **proven or contract** class; **one site**; **a defect in code this PR wrote**;
**no design decision**.

Qualifying: a false comment or stale doc claim, an off-by-one with a failing test, a test pinning
the wrong thing, a reproduction the reviewer handed you.

**Not qualifying however small:** a missing guard, an unbounded operand, a malformed-input path, a
widened cap. Those are speculative — instrument instead.

**A reviewer's suggestion is never direction.** It was made at the site they traced, without the
design, the requirement or the earlier rounds. Derive the fix from the principles and requirements
that govern the area, then existing patterns and known context; keep the suggestion only where that
derivation arrives at it, and **run it before keeping it** — a suggestion that fails the suite or over-corrects past its case is
right-diagnosis-wrong-fix. One that reverses what an earlier round asked for is §1's signal, not an
instruction. And their suggestion is a *fix*, not a *classification*.

## 7. Ask the user

When two readings lead to materially different work and neither is obviously right, or a finding
contradicts an instruction you were given — **a recorded non-goal is one**. A finding that asks for
what the issue or the approved plan ruled out is a question for the user whatever its evidence
class: "proven, second site" says the site exists, not that this PR takes it on. **Asking is not
pushing back** — you push back when you
know it is wrong and can show it; you ask when the choice between two defensible readings is
theirs. Do not downgrade an evidenced disagreement into a question, or upgrade a hunch into a
pushback.

**A fix that picks one customer-visible outcome over another, for a state the issue does not
mention, is a requirement decision** — ask, whatever its evidence class. "Proven" says the state is
reachable, not which outcome the customer should get.

**Re-open a decision when a finding changes its premise**, not only when it contradicts it.

**A question that chooses between designs is asked only after the user has seen `issue-scoping`
§4's design note**, as a conversation (the host instructions' *Asking the user*), whatever the finding's
evidence class.

## 8. Escalate and record

**Escalate** — a proven security, auth or cross-account-data defect found incidentally. Its own
small PR, and tell the user immediately. Under `pr-autopilot`, that skill's *Stops for the user* says
where the fix goes and how the user is told, in place of this paragraph and §2's override.

**Record** — a consequence finding: nothing to fix, but a metric's meaning changes at deploy.
Leave a marker in the topic file or on the owning issue
naming the deploy as the break point. Do not file a bug for it.

## 9. Read what you are joining or deleting

Before removing a comment, docstring, test or drift guard to make a change fit, check whether it is
the argument against the change. **If the deleted text was right, the change is wrong.**

Before adding a call site to a shared helper, or a type to a list something dispatches on, read that
collection's own contract — the argument against joining it is usually written at its definition,
not at yours.

Mirror: when you remove a **mechanism**, grep for everything that cited it.

## 10. Writing the extraction issue

The host instructions' *An issue states a goal, not a design* and the `issue-filing` skill govern. Two
things specific to extracting from a review:

- **Keep two things from the analysis:** the failure in a paragraph naming its symbol, and the
  constraint a fix must satisfy in a sentence — you are extracting *because the decision is not
  yours*.
- **State the failure against the default branch, not the branch.** A body citing a symbol that exists only on
  the branch is false the moment it is deleted, which is when the issue starts being read.

## 11. Your own fixes

**Delete, or add a guard. Do not add a named concept to the path under review.** A fix that
introduces a function, property or constant there creates interactions the next round finds. Tracking calls your host instructions mandate after every mutation, if any, are not what this means. If
the fix seems to need a new name in the code itself, stop and say so.

**A test or an instrument added to answer a finding is an addition too.** Say which failure it
observes and show it failing under that failure, or do not add it — a test that restates a table,
or a log line that cannot tell its two cases apart, observes nothing.

**A fix that adds or removes a mechanism, or gives callers a new outcome, is a new change, not a
repair.** Run `issue-scoping` §7's check before writing it, and when it removes one, §9's grep is
part of the fix: comments, tests and doc sentences outlive the mechanism they describe.

**An opinion you answered with nothing is re-read when a later finding lands on the same code** —
it may be the later finding's cause.

**Before reporting a round, list the prose the response diff adds or rewrites and name the wrong
action each passage prevents** (the host instructions' *Writing things down*); delete any that names none.

**Run Gate 3 of the host instructions' *Quality gates* on your response diff before §12's replies, not after.** A reply is a
published claim; a wrong one is a contract defect, and §12 resolves the thread that would have
caught it. Under `pr-autopilot` that gate is `fresh-review.sh local`. Replies are posted after the push,
so the next fresh-session round reads them, and one that misstates the code is its finding. When the
loop ends on replies alone no round reads them, and `pr-autopilot` step 8 hands those threads to the
user. Outside `pr-autopilot`, for a function that derives a fact, the break-it prompt is an **ablation**: take a real
recorded input, remove or null each field in turn, and assert the output never gets *more*
confident.

## 12. Replying

One reply per thread. **Resolve only what you actually changed** — a thread you extracted, pushed
back on, flagged doubt on, or left for the user to decide stays open.

**Reply once the fix is on the PR.** Under `pr-autopilot`, push after the gates pass, then reply and
resolve each thread you changed. Otherwise the user pushes: reply that the change is in the working
tree and lands with the next push, and resolve only after the user reports the push and
`gh pr view --json headRefOid` shows the new head.

**A disagreement leaves the thread open** — resolving one you pushed back on closes the conversation
from the side that did not get the last word.

**Lead with the disagreement, not the fix.** A pushback buried under three paragraphs of changes
reads as agreement. Dispute the claim, never the reviewer. When a judgement call had no derivable
answer, say so and name what would change it. When the reviewer is right about something you argued,
say so directly; do not re-argue a point you lost.

## 13. Reporting back

Lead with **class counts** and the churn measurement — *"18 findings — 4 proven, 5 latent, 6
speculative, 2 contract, 1 consequence"* says how much code the round should produce, which a
disposition count does not. **Say how many changed implementation**, which is the number every §1
signal is scored on; a round that is mostly prose corrections is a small round with a long list. If
churn signals are firing, say so before the list of fixes — and name the count that fired them.
**When the round returned no new finding, say that in the first line**: it is the stop condition,
and the user should not have to infer it.

**Then name every pushback and flagged doubt, before the fixes.** Those are what the user is most
likely to overturn and the first thing to vanish from a summary organised around what got fixed. A
round where you disputed nothing is worth a sentence saying so.

**Report the classes you assigned, not the ones claimed.** A summary echoing the review's framing has
skipped the triage.

When a previous round's fix turned out to be wrong, **say so first and plainly** — what the old
behaviour was, what the new one is, which is worse.

**When a fix needed a fix, state the guarantee before the fixes.** Name the passage or the code and
say in one sentence what it has to guarantee; an edit made without that sentence is the next
rewording.

**Close with these lines, verbatim fields rather than prose:**

```
Findings that change runtime behaviour: N
Threads resolved: N — none extracted, disputed, or awaiting you
Below the filing bar: N — said on the thread, not filed
Passages with a second finding: N — each deleted or cut to its decision
Churn signals firing: none | <§1 table rows, e.g. 1, 3>
Gate 3 on response diff: ran | skipped (<10 lines, outside pr-autopilot)
```

Under `pr-autopilot`, write the round's triage record before any edit: one line per finding, starting
`- `, naming its class (or `wrong`, §2) and disposition, and the churn line above. `fresh-review.sh` stops its next
run, of any mode, until the record is there, has a line naming a class for each inline finding
the round found, and has the churn line — it cannot judge them. It stops on `pr-autopilot` step 6's
churn; the way out goes in an `Owner: ` line.
