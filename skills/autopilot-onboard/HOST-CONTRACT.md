# Host contract

The skills in this repo cite rules they do not contain. Those rules live in your repo's instruction
file (`CLAUDE.md`, `AGENTS.md`, or whichever file your harness loads every session), under the
headings below. **The skills cite each section by its heading text, so keep the headings exactly as
written here.** Everything under a heading is yours to adapt: each section below has the required
content, and then a starter text taken from the repo these skills came from.

`RULES-FOR-RULES.md` explains why the file is shaped this way. This document is the concrete
counterpart.

| Heading | Required | Cited by |
|---|---|---|
| [Never do these](#never-do-these) | yes | all skills; `pr-autopilot`'s safety model |
| [Quality gates](#quality-gates) | yes | `pr-autopilot`, `project-review`, `pr-review-triage` |
| [Producing review findings](#producing-review-findings) | yes | every reviewer, `issue-filing`, `pr-review-triage` |
| [Posting review findings](#posting-review-findings) | for `pr-autopilot` | the headless review rounds |
| [Asking the user](#asking-the-user) | yes | `pr-autopilot`, `issue-scoping`, `pr-review-triage`, `core-logic-contract` |
| [Hand the user decisions in a shape they can answer](#hand-the-user-decisions-in-a-shape-they-can-answer) | yes | `pr-autopilot` *Deciding*, `issue-scoping` |
| [An issue states a goal, not a design](#an-issue-states-a-goal-not-a-design) | yes | `issue-filing`, `issue-scoping`, `pr-review-triage` |
| [Writing things down](#writing-things-down) | yes | `project-review`, `pr-review-triage`, `issue-scoping`, `core-logic-contract`, `topic-backfill`, `topic-file-editing` |
| [Testing strategy](#testing-strategy) | yes | Gate 2, `pr-autopilot`'s *Proof*, `core-logic-contract` |
| [Measure runtime behaviour](#measure-runtime-behaviour) | yes | `pr-autopilot` step 1 |
| [Critical areas](#critical-areas) | yes | `core-logic-contract`, `issue-scoping`, `pr-autopilot` step 1 |
| [Topic Map](#topic-map) | optional | `project-review`, `core-logic-contract`, `topic-backfill`, `topic-file-editing` |

A section can be short. A missing one is worse than a short one: a skill that cites it then applies
its own default, which is rarely what you wanted.

---

## Never do these

**Required:** a short numbered list of the actions that destroy state you cannot restore from your
working tree, each with its reason, and nothing else marked that way. One entry must reserve
committing, pushing and opening PRs to the `pr-autopilot` skill, and say that it never merges, never
force-pushes and never pushes to the default branch. The skills refer to that entry as "the *Never*
entry that reserves commits", never by number, so you can order the list as you like.

**Starter:**

```markdown
## Never do these

These actions change state you cannot restore from your working tree. Nothing else in this file is
marked this way.

1. **Never commit or push, except inside the `pr-autopilot` skill.** Outside it: no `git commit`,
   `git push`, `gh pr create`. Leave the changes in the working tree and say the work is ready.
   Inside it: commit and push only the feature branch it works on, never the default branch, never a
   force push; merging the default branch into that branch is allowed. Never merge a PR, anywhere.
2. **Never `git stash`.** It hides work in progress where it is easily lost. Use `git diff`,
   `git log` or `git show` instead.
3. **Never run a destructive git operation without explicit approval**: `git checkout` to switch
   branches, `git reset`, `git restore`, or a force push. Creating a branch is not one.
4. <your irreplaceable data: a shared database, a volume, a production resource, with the reason it
   cannot be regenerated>
```

## Quality gates

**Required:** the gates every task passes before it is reported complete, in order, with the exact
commands. `pr-autopilot` runs Gates 1–3 after every change and its review rounds assume they passed.
Under `pr-autopilot`, Gate 3 is `fresh-review.sh local` rather than the four prompts. Also the rule
for a red check.

**Starter:**

```markdown
## Quality gates

No task is complete until all three gates pass, run in this order before you report completion: a
formatter rewrite can touch files you then need to re-test.

- **Gate 1: lint.** `<lint command>`, zero errors and zero warnings across all files.
- **Gate 2: tests.** `<test command>` over the code you changed and everything it touches. Report the
  paths you ran, and for each test you added or changed, the mutants it ran against (see *Testing
  strategy*). Never a prediction about the full suite.
- **Gate 3: a cold review of your own diff.** Delegate it: a subagent gets this file and the
  decisions already made, but not your reasoning. Skip it under about 10 changed lines. Four prompts,
  in parallel:
  - **Falsify** each claim your summary is about to make, handing over the claim and the artifact
    that settles it.
  - **Break** each new function that derives a fact: "produce an input where these tests pass and
    the code is wrong."
  - **Read** the prose and test names you added: which assert a fact, is each true, and which
    prevent no wrong action a reader would otherwise take.
  - **Trace** callers: "list each caller of every changed function; name one whose behaviour,
    comment, test or doc the change makes wrong."

  Under `pr-autopilot` this gate is `fresh-review.sh local` before every push, in place of the four
  prompts. Findings are triaged with `pr-review-triage`, not fixed on sight.

Never report completion while a subagent or background command you started is still running, except
`pr-autopilot`'s `watch.sh`, which edits nothing.

**A red check has exactly one acceptable response: make it green.** Do not argue that a failure is
pre-existing, unrelated, environmental or a flake, and do not propose re-running CI. If you cannot
make it pass, say exactly that and show what you tried.
```

## Producing review findings

**Required:** what a reviewer owes each finding: its evidence class, a concrete failure, and no
speculative hardening. `pr-review-triage` and `issue-filing` read the classes and the "irreparable
categories" from here.

**Starter:**

```markdown
## Producing review findings

- **State the evidence each finding carries.** *Proven*: you can write a failing test today.
  *Contract*: a published statement is false (comment, docstring, schema, issue body). *Latent*:
  provably wrong when reached, and you can name the absent condition. *Speculative*: hypothesised from
  code shape, no reproduction. *Consequence*: a true statement about an effect elsewhere.
- **Do not report speculative hardening.** "A vendor could send X", unbounded inputs, races, resource
  exhaustion: not findings until someone shows them happening. A latent one is reported only when
  learning it the breaking way costs something you cannot repair from inside the code. These are the
  **irreparable categories**: data destroyed, data exposed to the wrong account, money mis-charged, a
  false fact published. Not "could it be undone in principle": a refund is possible and still means
  the damage left the building.
- **Every finding names a concrete failure**: the input or state, and the wrong output. Otherwise it
  is an opinion, and goes in the review body, not an inline comment.
- **Contract means false, not incomplete.**
- **Read the PR description and all its threads before reporting.** Never re-report a finding a
  thread already settled unless the diff changed its premise.
```

## Posting review findings

**Required for `pr-autopilot`:** that a reviewer told to write its review to a payload file writes it
there and does not post. `pr-autopilot`'s review rounds run `/code-review --comment` headless and post
the payload themselves; without this section the reviewer tries to post and has no permission to.

**Starter:**

```markdown
## Posting review findings

With `/code-review --comment`, post the findings as one review with inline comments on the PR, one
per finding, except opinions, which go in the review body. A finding on a line outside the PR diff
goes in the review body. **When the prompt names a payload file instead (`pr-autopilot`), write the
review there and do not post; the caller posts it.**
```

## Asking the user

**Required:** which format each kind of question takes. `pr-autopilot` overrides it for its own
stops: under that skill, its *Stops for the user* section decides what reaches you.

**Starter:**

```markdown
## Asking the user

Under `pr-autopilot`, which decisions reach the user and how each is put are its *Stops for the
user* section's, except the *Never* list, whose approvals are always asked for.

Before asking anything, decide what the answer settles:

| The answer settles | Format |
|---|---|
| A fact you cannot look up, or permission for an action | Ask it plainly |
| A preference with a conventional default that an edit reverses | Multiple choice |
| A requirement, a trade-off, what a customer sees, or a design choice later code relies on | A conversation: the context, each option with its cost, and a recommendation, in prose |
| An outcome in one of the *Critical areas* | `core-logic-contract` first |

When unsure, take the heavier format.
```

## Hand the user decisions in a shape they can answer

**Required:** the shape of every decision handed back, including the cold attack on the options.
`pr-autopilot`'s *Deciding* step 3 is this attack, run on every decision it takes.

**Starter:**

```markdown
## Hand the user decisions in a shape they can answer

- Number every decision, and say what each one blocks.
- Each decision names the requirement or principle it follows from, or says none settles it.
- A yes/no or pick-one question states what each answer leads to, and which one you recommend.
- An open question carries the context to answer it.
- **Attack the options before presenting them.** A cold subagent gets the question, each option with
  its stated cost, your recommendation and the evidence, never your reasoning, and is told to break
  them: a cost the code contradicts, a missing option, a recommendation another option beats.
```

## An issue states a goal, not a design

**Required:** what an issue body holds. `issue-filing` and `issue-scoping` write issues to it.

**Starter:**

```markdown
## An issue states a goal, not a design

Four things, and nothing else: what is wrong or wanted (one paragraph); why it matters; how you will
know it is done; what is out of scope where a reader would assume otherwise. If it does not fit on
one screen, it is a design document: cut it. The test: could someone who disagrees with your solution
still act on this issue?
```

## Writing things down

**Required:** what prose may carry, and its budgets. `project-review`'s prose angle checks the diff
against this section.

**Starter:**

```markdown
## Writing things down

Write code that does not need the comment. Prose exists to prevent a wrong action: before writing a
passage, name what a reader would get wrong without it. In a comment, what survives is a vendor's
behaviour, a constraint enforced elsewhere (named by its symbol), or why the obvious approach is
wrong.

Describe the system as it is: no "used to", "previously" or "before #N". History belongs in the commit
message. Never cite a line number; name the symbol.

Scope every claim to what the code enumerates: "every", "never", "only", "all six" are written only
when the code or a test enumerates that set. Name a set by the property its members share or the
test that owns the list, never member by member: a list is always one case short.

| | Budget |
|---|---|
| Comment | 2 lines |
| Docstring | 4 lines |
| Issue | One screen |
```

## Testing strategy

**Required:** how tests are named, and the mutant rule that Gate 2 reports against. `pr-autopilot`'s
PR body *Proof* section lists each test and its mutants.

**Starter:**

```markdown
## Testing strategy

- Name a test for its fixture and its outcome, never for a rule wider than the fixture.
- Run each test you add or whose expected values you change against the nearest wrong
  implementations: the code your change replaces, the default or empty value, the condition the name
  is about dropped, the first item taken. Each mutant must fail at least one case, on an assertion.
- One test session per checkout at a time.
```

## Measure runtime behaviour

**Required:** that behaviour a change relies on is measured, not read from documentation.
`pr-autopilot` probes each such behaviour before code and puts the probe in the PR body.

**Starter:**

```markdown
## Measure runtime behaviour

How a tool, flag, permission, vendor API, database or process behaves is found out by running it (a
probe, a test, a log, a query), not by reading its documentation, before anything relies on it. When
you cannot measure something, say it is unmeasured rather than guess.
```

## Critical areas

**Required:** the parts of the codebase where a change gets its principles agreed with you before any
code, through `core-logic-contract`. `issue-scoping` routes work here, and `pr-autopilot` step 1 makes
the plan a contract document instead of a one-line plan. Name each area by the outcome that matters,
not by the files.

You approve the principles and answer the open questions. The requirements derived from them are
attacked by a cold reviewer, not waited on, and you read them in the PR body before merging.
To approve them before any code instead, add the sentence *Requirements need my approval before
code.* to this section.

**Starter:**

```markdown
## Critical areas

A change whose outcome falls in one of these invokes `core-logic-contract` before any code:

- <e.g. how a job is scheduled, completed, failed and retried>
- <e.g. anything that charges money or changes a balance>
- <e.g. authentication and what one account can read of another's data>
```

## Topic Map

**Optional.** If your repo keeps architecture notes, one file per domain (these skills assume
`docs/architecture/`), list them here: the paths that mean "read this", plus one trap. `project-review`
hands matched topic files to its reviewers, and `core-logic-contract` writes its contract into one.
Without a topic map those steps are skipped. `topic-backfill` writes the first files from the repo's
history, and `topic-file-editing` keeps them to what a topic file may hold.

**Starter:**

```markdown
## Topic Map

- **`docs/architecture/<domain>.md`**: <the paths that trigger it>. <The one trap, stated as a fact.>
```
