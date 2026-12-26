# Reviewing the PR before you merge

The autopilot gets its quality from three places where your own effort goes in: [the
issue](WRITING-ISSUES.md), [the principles](WRITING-PRINCIPLES.md), and this one, reading the PR
before merging.

**The `Ready to Merge` label means the autopilot is done. It does not mean you are.** Apart from the
principles of a critical change, the autopilot takes its own decisions, attacks each one with a cold
reviewer, and writes it down. For an ordinary change, the PR is the first time you see any of them.
It asks you only for what its *Stops for the user* section lists. That only works because you read what it decided before the code reaches your default
branch. The PR body is built for that reading: the decisions most
likely to need you come first.

The autopilot never merges. Merging is yours.

## What you receive

When the PR is ready, you get a final report in the session, and, if you've configured
notifications, a message with these lists:

- **Decided without you**: the body's *Scope changes* and *Unexpected or controversial* lines that
  the autopilot decided, then the heading of every other decision it took.
- **Not checked**: review threads answered in the final round. No later review read those replies,
  so you are the check.
- **Checked**: older open threads, whose replies a later round read without raising them again.
- **For you to run or pick from**: queries whose result would change something, and older bugs it
  found but didn't file.
- **Next**: the issue it suggests picking up.

With branch protection requiring resolved conversations, the PR cannot merge until you resolve the
threads in *Not checked* and *Checked*. That is deliberate: it makes you look at them.

## The order to read in

### 1. *Scope changes*

Everything the PR does beyond the issue's *Done when*, or short of it: scope added, work split off,
an issue folded in, a requirement changed. (A security, auth or cross-account-data defect it fixes
along the way is listed under *Unexpected or controversial* instead.) Each line says `(you)` or `(autopilot)`, what settles it,
what it leaves undone, and the decision-log entry number.

**Ask of each `(autopilot)` line: would I have said yes if asked?** If not, reverse it (below).

### 2. *Unexpected or controversial*

Decisions a reviewer of the issue would not expect, among them: one your principles leave open or
settle two ways, a plan decision nothing written settles, one that departs from a decision of
yours, one whose premise turned out false, a change your rules allow only with approval, a finding
in an irreparable category in code already merged (with the query that would measure it, unrun),
and a proven security, auth or cross-account-data defect the PR fixed or filed. **This section exists for you to disagree with.**
An empty section reads *None*.

### 3. The principles and requirements (core logic only)

For a change in a *Critical area*, the body carries the principles you approved and your answers,
or links to a contract file in the diff that holds them. Then the requirements, labelled *the autopilot's, derived from the above and
attacked; not approved by the user*. Read each requirement and ask whether it follows from a
principle you approved, or whether it is a choice you'd have made differently.

### 4. *Decisions*

Every other decision a reviewer could otherwise mistake for a defect, grouped by area, one line
each, yours included. These are lower stakes, but skim them: one may contradict something you know
that the autopilot didn't.

When the change fixes a defect, *Same defect elsewhere* says where else the same mistake was
searched for and what happened to each site found: fixed here, filed, or left with a reason. A fix
that reaches one of several parallel sites is the most common way a defect survives its own fix.
**Ask: is there a place with this property the searches wouldn't find?** You often know one.

### 5. *Proof*

For each thing the body says the change does: the test that fails without it, and the mutants it
ran against (deliberately wrong versions of the code, each of which a test must catch). A claim with
no proof is not in the body. Check that the tests prove what you care about.

### 6. The decision log (a PR comment)

Each entry has what settles it, the options it beat and why, what it leaves undone, and what the
cold attack found. Go here when a body line surprises you and you want the reasoning.

## Worked example: PR #5

PR #5 implemented the percentage discount from issue #3. Its body, abridged:

> ## Scope changes
>
> - (autopilot) An invalid tax rate is now refused: negative, fractional, `null`, `undefined`, a
>   numeric string, `NaN` (P1, P5; not in #3's *Done when*). Leaves no upper bound on the tax rate.
>   Log entry 2.
>
> ## Unexpected or controversial
>
> - (autopilot) The tax-rate refusals above change what `invoiceTotal` returns for input it accepts
>   today (-825, 12.5, `"825"`, `NaN`, an explicit `undefined`), against P6's "an exported function
>   keeps returning what it returns now"; P5 ("refused, never corrected") was weighed over it, on the
>   strength of your Q4 "ok" to text saying this change makes tax-rate validation stricter.
>   Reversing it drops the tax-rate check and R3. Entry 2.

Reading it the way this guide suggests:

1. **Scope changes.** The issue asked for a discount. This PR also changes how the *tax rate* is
   validated. Would you have said yes? Maybe: refusing `-825` as a tax rate is sensible. But a
   caller who passes `"825"` today gets tax computed; after this merge they get an exception.
2. **Unexpected or controversial.** The autopilot says it weighed one approved principle over
   another. **It may do that once you've approved the principles, and this section is where you find
   out.** Would you have weighed them the same way? The line also tells you exactly how to reverse it: drop the tax-rate check and requirement R3.
3. **Decisions.** A `Symbol` price is still refused with `TypeError` where a `Symbol` discount gets
   `RangeError`: harmless, the invoice is refused either way. "Presence is `key in object`, so an inherited rate (a class
   getter) applies": a choice you might care about if your callers use classes.

The run was otherwise clean: three local review rounds (only the first found anything), a project
review, one review round on the PR that found nothing, green CI. **A clean run still leaves you a decision to make.** The report put
the one that mattered at the top.

For a harder run (a critical area, a leak found on `main`, churn ended three times), see
[EXAMPLE-PR](EXAMPLE-PR.md): a production PR's full description and six log entries, with notes.

## Reversing a decision

Tell the session, in your own words: "reverse entry 2: don't validate the tax rate in this PR." The
autopilot then:

1. removes the ready label;
2. records your answer as yours in the decision log;
3. undoes what the reversed entry changed outside the branch (an issue it filed, a reply it posted);
4. takes again each decision that rested on the reversed one;
5. runs the gates and review rounds on the change, and labels the PR again when it's ready.

If the session has ended, start a new one and run `/pr-autopilot <PR number>`: it resumes from the
PR, restoring the decision log from the PR comment if needed. Then give the same instruction.

## Threads left for you

Each review round on the PR posts its findings as PR comments, which are triaged and answered. `pr-review-triage`
gives each finding a disposition: fix here, extract into an issue, instrument, nothing, escalate,
record, ask, or push back. Resolved threads were changed by the fix. Threads the autopilot answered without
changing code stay open for you to read and resolve.

**Read the "Not checked" threads with the most care.** No later round looked at those replies.

## A checklist before you merge

- Every `(autopilot)` line in *Scope changes* is one I'd have approved.
- Nothing in *Unexpected or controversial* contradicts something I decided or know.
- Every requirement follows from a principle I approved (core logic).
- The *Proof* covers the behaviour I care about.
- I've read and resolved the threads in "Not checked" and "Checked".
- CI is green on the head commit.

## Further reading

- `skills/pr-autopilot/SKILL.md` § *Stops for the user*: what decides which section a decision lands
  in.
- `skills/pr-review-triage/SKILL.md`: the evidence classes and dispositions behind each thread
  reply.
