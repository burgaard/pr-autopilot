---
name: issue-scoping
description: Decide before writing code whether an issue is one landable change — the default — or a sequence whose slices each have an outcome of their own, cut by seam so every slice leaves the default branch green and is independently verifiable; frame each slice by its invariant rather than a file list; and count whether a defect is one site or a class, weighing design options for a class before any slicing. Use when planning the implementation of an issue, writing or rewriting an issue body, picking up an epic, deciding how to break down a large piece of work, deciding whether a defect is one site or systemic, before a change gives callers a new outcome (an exception, a status, a refusal), or when work turns out mid-flight to be larger than one PR.
---

# Scoping and sequencing issue work

This runs **before any code is written**. Output is §8's hand-back; for a class, §4's design options
and the one recommended come first.

## 1. One issue by default; seams say where to cut, not whether

Neither a line threshold nor a seam count separates a healthy PR from an oversized one: most real
changes touch several seams.

**The default is one issue and one PR.** Propose a sequence only when a slice has an outcome of its
own: a customer-facing fix that should not wait, a deployable migration others are blocked on, a
decision everything downstream needs, or a part no one reviewer can approve (another repository,
another team). Pieces that only matter together — a grammar element and the converter that writes
it — are one issue however many seams they touch.
Never file sub-issues for the steps of one PR; that is a task list, and it belongs in the PR. Work
that must ship in a fixed order across separate merges or deploys is two issues, the second blocked
by the first — never "part 1 / part 2 of #N". Ship a new enum value, column or table that the code
reads or writes as such a pair; your migration rules, if any, say why and what the first issue holds.

When a split is warranted, the signals below say where the cut is clean:

| Signal | Why it is a seam |
|---|---|
| More than one reviewer audience | No single reviewer can approve it; the parts nobody owns get skimmed |
| A migration plus its consumers plus a UI | The migration must be deployable and reversible alone |
| A new abstraction plus more than its first consumer | Its shape is unproven until one consumer uses it |
| No single test verifies it end to end | If you cannot name one command that proves it, the cut goes where the tests divide |
| The issue enumerates independent defects | Each is a fix with its own test, and can ship when it is ready |
| A design decision is unresolved | Anything downstream is unstartable, not merely unfinished |
| It is an epic, or already has parts blocking it | The cuts are already made; order them, and fold back any part with no outcome of its own |
| It mixes a proven defect with speculative hardening | Different completion criteria — §5 |

Signals firing without a separate outcome mean one issue: say which fired, and why it lands whole.

Estimate from the issue and a read of the files it names, before opening an editor.

## 2. Split by seam, not by file

Every slice must satisfy both: **the default branch stays green** with it landed and the rest not, and **it is
independently verifiable** — name the test. "Verified by the next PR" is a fragment, not a slice.

Seams that reliably produce such slices:

- **Make it possible → make it used → make it default.**
- **Migration before consumer.** Schema and backfill land first.
- **Introduce → migrate → remove**, for a rename or consolidation.
- **Decision → implementation.** A call nobody has made is its own issue; everything downstream is
  *blocked by* it.
- **Translate before you certify.** A guard is meaningful only once the thing it guards is honest.

Order so each is verifiable when it lands, not so the interesting one comes first.

## 3. Frame by invariant, not by component

A component list — "the emission mechanism, the two extractors, and their tests" — cannot express
what generates findings: that the change redefines a persisted contract several things read, and
makes a column non-NULL on most traffic.

Five elements carry what it cannot. **They are things to work out, not sections to write** — a line
each, and the consumer inventory usually none. The host instructions' *An issue states a goal, not a
design* governs and this does not override it.

1. **The invariant** — what is true after the change, as a property a test can check. A file list
   cannot even say whether an empty bucket is a defect.
2. **What it activates** — which dormant paths become reachable. Dormant code has no coverage and no
   production evidence, so everything it gets wrong arrives at once, in this PR's review.
3. **The consumer inventory** — everything that reads the thing being changed, decided in or out.
   **Do the inventory, then throw it away**: it sets the scope line, and a written list goes stale
   (the host instructions' *Writing things down*). Clients pinned to an older API version are
   consumers: what they would observe changing is gated, not broken.
4. **Non-goals, in two kinds** — converts a judgement call during review into a rule agreed beforehand.
   - **Out of scope** — the issue or the user excluded it: "does not add observability, does not
     bound inputs, does not fix pre-existing coercion."
   - **Decided trade-offs** — a non-goal that settles what happens in a state the issue does not
     mention: who wins a race, who absorbs a loss, which of two customer outcomes applies. Each is
     a requirement, so it goes to the user before code (in core logic, unless exactly one reading
     of an approved principle settles it: `core-logic-contract` §2), as a conversation (the host instructions'
     *Asking the user*) shaped as *Hand the user decisions in a shape they can answer* says. The
     hand-back marks it *needs user* until answered.
5. **Who decides the outcome** — for a change in `pr-review-triage` §6's critical row: every path
   that decides the outcome being changed, and for each pair that can interleave, which one wins.
   A pair with no answer is a decided trade-off. This is `pr-review-triage` §5's four questions,
   asked before the code instead of after it. A change in that row or in one of the host
   instructions' *Critical areas*, new features included, is scoped through
   `core-logic-contract`: principles first.

Per slice, not per epic — the PR is opened against the part.

**Worked example** — the invariant and what it activates, for the component list above:

> The discount buckets are disjoint and sum to the order line's discount. `discount_breakdown`
> becomes non-NULL on nearly all orders from two of the storefronts, so every path behind
> `if breakdown` runs for the first time.

## 4. One site, or a class?

A defect arrives as one call site because that is where somebody hit it. **Count the others before
framing it.**

| | Isolated | A class |
|---|---|---|
| Evidence | One site, nothing invites a second | Two or more, or one plus a pattern nothing prevents |
| The issue is about | The site | The mechanism that let it happen *n* times |
| The fix | Surgical — the site and its test | Decide the rule, give it one owner, convert every site, guard against re-deriving |
| Shape | Usually one PR | Decided by the design pass below, not by the count |

Three cheap searches: grep the **symbol**; grep the **shape** of the mistake (the second site rarely
shares a name — this is the one usually skipped); read the host instructions' **Topic Map** entry, if
there is one, whose trap may be a class somebody already counted.

**Leave the count as evidence**, for every fix of a defect, review findings fixed here included: the
mistake named as a property ("a manager built without the bypass on a path with no user", not the
file it was found in); the searches run, by symbol and by shape, over the other implementations of
the same thing, the other callers of the call fixed, copies of the same list or constant, and the
parallel paths (`call` and its streaming twin, the webhook and the inline path); and each site
found with its verdict. A count with no searches named is a count nobody can check, and the site
skipped is how a fix in one vendor interface leaves three others with the defect.

Three signals a proposed one-liner is a class: the same value is derived independently elsewhere;
two sites already disagree today (then picking an answer is a *decision*); the reviewer's suggestion
is correct at their site and silent about the others.

**Say the count, not the sites.** "Four collectors read these rows and disagree" is the useful fact;
naming all four is a list that goes stale and the implementer re-derives anyway.

**A partial fix of a class is worse than none** — it removes the symptom that led you to the others.

**A class gets a design pass before any slicing** — and so does a fix that needed another fix
where both changed behaviour, which is a class found the expensive way. The pass is a written
**design note**, shown to the user before any fix: the invariant; how the sites were searched for
— by symbol and by shape, never only the site reported — and how many there are; for persisted
state, what each writer leaves when each step fails; and two or three genuinely different
designs — one owner, a different data shape, deleting the mechanism, moving the decision to where
it cannot be re-derived — each with its **pros, cons** and size, and the one recommended.
Before the user chooses, give each design to its own cold reviewer with the note minus the
recommendation, and ask for the input where that design gives the wrong result and its real size;
report what came back with the note. A subagent that cannot delegate says so instead. Choosing
between designs is a conversation that follows the note (the host instructions' *Asking the user*). Slice
only what the chosen design leaves; a good design often leaves one change. Splitting first freezes the design
that produced the class. **One legitimate outcome is to do it now, in this session and this PR** —
when the chosen design is small, or is the heart of the issue and the PR is incomplete without it.
Mid-branch, this is §7. In critical core logic (`pr-review-triage` §6's critical row, or the host
instructions' *Critical areas*), the design pass is `core-logic-contract`: principles first.

## 5. Proven and speculative work cannot share a slice

A proven defect is done when the test passes. Hardening against a speculative risk has no such test,
so "finished" is a judgement — and a slice whose finish line is a judgement expands until someone
stops it, while the customer-facing fix waits behind it.

**If half the slice is verified by a test and the other half by an argument, that is two slices.**

**Harden only after you have measured.** Measure first and the hardening is small and targeted;
harden first and you are choosing defences blind. Instrumentation is the cheap version: one counter, no behaviour
change, ship and look — and when the condition never fires, that settles it with nothing to close,
which is why the hardening was never worth a `needs-measurement` issue of its own.

Where the unknown is a vendor or environment, the measuring slice is a **constructed probe**, not a
sample — production covers whichever paths happen to run.

**A measurement slice is verified by the measurement existing and reporting, not by the answer.**
"Confirm X does not happen" is unfalsifiable and turns a two-hour slice into an open-ended one.

**An operator-only option (a dry run, a debug flag, a manual mode) is hardened only if someone runs
it** — ask the user before designing a fix. An unused one is deleted instead.

## 6. Anti-splits

A split yielding an unverifiable slice is worse than the oversized PR it replaced. **Never
separate:**

- A fix from its test.
- Docs from the code they document — a wrong published contract is worse than a missing one, and a
  docs-only follow-up is the slice nobody picks up.
- A guard from what it guards, when landing it alone starts refusing work people do today.
- Halves that leave dead code nothing sweeps — a module with no consumer, a column no blocked issue
  will read. Dead code has no failing test, so nothing reveals the second half was abandoned.
- A behaviour change from the migration that makes it safe, except by landing the migration first.

When a proposed split hits one of these, the answer is a **different** seam, not a smaller one.

## 7. Mid-flight growth

**Any change that adds or removes a mechanism, or gives callers a new outcome, gets a written check
before code** — whether the user asked for it, a reviewer did, or it is your own repair. Three
items, shown to the user:

1. **Requirement** — what is true afterwards, in one sentence. If nobody has stated it, ask.
2. **Callers and variants** — who calls what you are changing, and how each variant differs. Read
   them; do not recall them. When the change gives callers a new outcome, a cold subagent traces it
   from where it arises to each place that acts on it, and names each `except`, fallback or caller
   that gives the wrong result there, and the author lists each to the user. Each is a site (§4),
   found now rather than one per review round.
3. **What it makes reachable or dead** — the paths, comments, tests and doc sentences whose meaning
   changes.

An answer you cannot give, or one that names more than one site, means §4's design pass with options
before any code.

Stop when any is true: the diff reached a reviewer audience the issue did not name; you are writing a
module it did not mention; you have fixed more than one thing it does not describe; a fix needed
another fix; new test files name a subsystem it does not; the defect exists at sites it did not
count.

Stopping means: say what the branch grew into. If the trigger was a fix needing a fix or uncounted
sites, do §4's design pass first and recommend a design — the answer may be a different fix, not a
smaller PR, and may be to do it here (§4). Then, only if a slice has an outcome of its own (§1),
name the seam and propose which slice this PR keeps. Let the user decide. **Make the cut here, not at
review time.** Work that review itself shows to be adjacent or larger is still split out then
(`pr-review-triage` §1). Never quietly drop scope to make the diff smaller; say what you left out, and
file it only if it meets `issue-filing` §1.

## 8. Recording and handing back

The `issue-filing` skill governs, including how a sequence is linked (§4 there). **Agree the
sequence with the user before filing it.**

**Before handing back, test every decision the plan takes that fixes an observable outcome**
(skip this for a one-sentence hand-back that takes none):

- **Source** — the host instructions' *Hand the user decisions in a shape they can answer*. A source
  is the issue's *Done when*, a requirement the user stated, the host instructions, a topic file or a
  principle; your recommendation is not.
- **Adversarial pre-review.** Give one cold reviewer the issue and the plan, never your reasoning,
  and ask: *which requirement would a reviewer say is missing, which decision would they reverse and
  what backs it, which check passes while the behaviour is wrong, and which claim about the code is
  false?* Each finding becomes a requirement or a question for the user. Report what came back,
  including nothing. A subagent that cannot delegate says so instead.
- **Take to the user what you cannot settle with confidence** — evidence is missing, or two
  principles answer differently — as a conversation with your view and its reasoning (the host
  instructions' *Asking the user*), never as a pre-picked entry in a list of decisions.

Hand back a numbered list — each entry naming what lands, what verifies it, what it unblocks. For a
single change, one sentence: what lands, and the command that proves it. Do not pad a one-PR issue
into a plan.

**When the work is done, hand back PR-description text ready to paste** — the goal, the
requirements and the source of each, the design, and both kinds of non-goal from §3; under `pr-autopilot`
it is the PR body and decision log that skill's step 5 lays out. Without it every round re-finds a
decided trade-off as a defect.
