---
name: core-logic-contract
description: Change critical core logic — a change whose outcome is in the host's Critical areas or in pr-review-triage §6's critical row — by agreeing its principles with the user first in a document they edit and comment on, deriving its requirements contract from them, settling what they leave open in discussion before code, designing one owner per fact, settling gates, backfills and drains with production queries, and running each new test against its mutants. Use before building or changing anything whose outcome is in the host's Critical areas or that row — new features included — or when an issue or review finding in such code turns out to be a class rather than one site, when the same kind of defect has been fixed there before, when a construct (loops, branches, merges, approval waits, retry) has no written contract, or when asked to do a requirements and design review.
---

# Changing critical core logic: contract first

This is `issue-scoping` §4's design pass for critical core logic. In core logic a class of defects
usually means nobody wrote down what the construct must do, so each site derived its own answer;
fixing the sites without that answer produces the next round's findings. This procedure writes the
answer first. `EXAMPLE.md` beside this file is a short worked example.

This procedure is its own plan: do not run it in plan mode, which pushes the work into a plan file
and its decisions into choice prompts.

## 1. Agree the principles with the user before anything else

**Principles, requirements and open questions live in one private markdown file the user edits and
annotates**, in the session scratchpad so it is never committed by accident, never in chat or a
multiple-choice prompt. The file says how to comment (a quoted line under the passage, signed). Read
the whole file before each revision, since the user edits it between turns, and answer under their
notes.

Map the code first, for yourself: every site that decides a fact about the construct, and where the
runtime, validators and published surfaces disagree. When the change gives callers a new outcome,
run `issue-scoping` §7's trace. **The map stays out of the document**, which goes stale with every
edit it describes: name a site there only where a principle or open question turns on it, by its
symbol, never a line number, and rarely. Then draft a
handful of **principles** — rules everything else follows from (*a retry runs as if it were the first attempt*) — each with what it
implies. A principle is a sentence or two that stands on its own, with no examples, no bound and no list of cases; those belong to a requirement. Where today's code contradicts one goes in the document's gap section (§2), not in the
principle. Work them with the user until they are agreed. **Write no requirements, decisions or
design yet**: built on principles that later change, they are rework,
and decisions taken before the principles exist are taken without the reasons that settle them.

Test the principles by derivation: show which principle answers each open question the mapping
turned up. A question none answers, or two answer differently, is a missing or wrong principle —
write it up as a tension between principles, not as a choice.

## 2. Derive the requirements

**Principles, requirements and design each have one job.** Principles say what the construct is and
why. Requirements say what must be observably true. Design says how. Keep them apart:

- **A requirement is testable from outside the code.** It names no symbol, table, internal status or
  code path. "Every job waiting on the batch starts after the batch's last item settles" is a
  requirement; "these six dispatchers check X" is design.
- **A requirement answers one question completely and cites nothing.** Its cases sit inside it in
  order of precedence. It cites no other requirement or document, and restates any bound it needs.
  Two requirements that answer one question are merged.
- **A term defines a word, never a condition.** A term that decides an outcome is a requirement
  that nothing tests.
- **A requirement another construct owns is a note here.** Example: where a job type may be
  scheduled belongs to that job type's own rules.
- **Each requirement follows from a named principle.** One that follows from none sends you back to
  §1. Derive requirements from the principles, not from the defect or from how the code is
  structured today.

Group the requirements by what a reader would check: references, running, finishing and output,
failure and cancellation, screening, concurrency and cost, observability, what is published.
Where today's code contradicts a requirement, record it in a separate gap section of the working
document. The gap list drives design and never enters the contract.

**The user approves the principles; the requirements are yours, checked by attack.** A cold
reviewer gets the principles, the user's answers and the requirements, never your reasoning:
*"for each requirement, write a second requirement its principle supports equally well; name a
customer-visible value of a state these requirements leave unstated."* An empty answer is the
evidence a requirement is its principle's. Each second requirement and each unstated value is an
open question (§3), and goes to the user (under `pr-autopilot`, it is a decision once the principles
are approved: that skill's *Stops for the user*); the answers change the requirements, which are
attacked again. Once none is open, show the requirements themselves, not a path, to the user
without waiting (under `pr-autopilot`, they go in the PR body instead, and nothing is sent), and go
on to design. When the host
instructions' *Critical areas* say requirements need the user's approval, they are approved like
the principles instead.

## 3. What the principles leave open is discussed, not picked from a menu

Open questions include the customer-visible outcome of every state the issue does not mention
(`issue-scoping` §3, decided trade-offs; `pr-review-triage` §7). A customer-visible value is either
settled by exactly one reading of an approved principle (§2's attack is the check) or asked here:
otherwise nobody chose it. Write each as its own section of
the document: the tension (which principles pull which way, or why none reaches it), what each
outcome means for the customer and the code, the evidence (current behaviour, its tests, how much
stored data has the shape), and your view with its reasoning. Then discuss it in notes under that section.
**Never offer a critical decision as labelled options to pick from**: a label carries none of the
reasoning the next review needs, and it frames the question before the user has weighed in.

Record each outcome as a requirement or a principle change, never as "decided". When the document
is agreed and the host instructions have a *Topic Map*, write its principles and requirements — not
the gap list or design notes — as a topic file in the host's architecture notes (the host
instructions' *Writing things down* says what it may hold), and add its *Topic Map* entry, opening
the file with: *where the runtime differs from this contract, the runtime is the defect.* It is far
over any budget the host sets for adding to a topic file in one change, so **the user approves the
file itself**, in the PR before merging. When the host has no *Topic Map*, or when the principles
leave nothing open, the principles and requirements go in the PR description instead of a topic
file, where the user reads them before merging.

## 4. Design to the contract

Start by listing each fact that must have one owner (*is this finished*, *who may write this
status*). Then give several genuinely different designs, not variations on one, and a
recommendation per `issue-scoping` §4. Single responsibility guides the comparison but is not a
rule. Judge the designs by one test: after
the change, does each of those facts have exactly one derivation? The design names each owner's
symbol, and names writers by the property they share, never member by member (the host
instructions' *Writing things down*). Then the consumer inventory
(`issue-scoping` §3), and for every concurrent path `pr-review-triage` §5's four questions,
answered in writing. One PR by default (`issue-scoping` §1); a class found while reviewing another
PR goes through `pr-review-triage` §4 first. Before code, run `issue-scoping` §8's pre-review on
the requirements and this design, and wait for what it returns: code written meanwhile is built on
what it may change.

## 5. Settle compatibility with production queries, not assumptions

For each new rejection, changed meaning, stored artifact computed at save time, or in-flight state
the new code cannot advance, write a read-only query that returns counts only, give it to the user
to run, and state in advance what each answer decides: a zero ships ungated, needs no backfill,
needs no drain. Record the decision and its query result in the PR description, never in the
contract.

## 6. Run each new test against its mutants

The host instructions' *Testing strategy* owns which mutants a test is run against and how. Never
`git restore` or `git checkout`. One test session at a time.

## 7. Review against the contract

`/project-review --fix`. Triage each finding (`pr-review-triage`) against the contract: a finding
the contract already decides is answered by citing the principle or the user's answer the
requirement follows from, never the requirement alone, which is your own wording. A finding that
shows a requirement wrong changes it, as a changed requirement in the hand-back. A contract sentence review
proves false is deleted before anything replaces it. A gap in a neighbouring construct goes through
`pr-review-triage` §4 rather than into this PR; when it is filed, the issue asks for this procedure.

## 8. Hand back

PR description per `issue-scoping` §8, plus: the contract file (or, per §3, the requirements),
saying which parts the user approved (the principles and their answers) and which they have not
(the requirements, unless the host requires approving them), the decisions the user made, each
production query and what its result decided, and deploy notes.
