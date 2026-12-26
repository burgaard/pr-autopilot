# Principles: the part you approve

The autopilot gets its quality from three places where your own effort goes in: [the
issue](WRITING-ISSUES.md), the principles, and [reading the PR before merging](REVIEWING-THE-PR.md).
This guide is about the second, and it is the one to spend the most time on.

## Why principles are the trust foundation

For a change in one of your *Critical areas* (whatever your instruction file lists there), or one
whose outcome `pr-review-triage` §6 calls critical (money, data destroyed or exposed, auth, a
published contract), the autopilot does not start with code. It invokes `core-logic-contract`, which works in
three layers:

1. **Principles.** A handful of rules that everything else follows from. **You approve these.**
2. **Requirements.** Precise statements derived from the principles. The autopilot writes them, and
   a cold reviewer attacks them: *"for each requirement, write a second requirement its principle
   supports equally well; name a customer-visible value of a state these requirements leave
   unstated."* Each second requirement and each unstated value becomes a question for you. When the
   reviewer finds none, the requirement is the principle's, not the autopilot's taste.
3. **Design and code.** Derived from the requirements, attacked again, reviewed in rounds.

You don't approve the requirements by default: you read them in the PR body before merging. You can require approving them too (see
[CUSTOMIZING](CUSTOMIZING.md#critical-areas)), but the design intent is that you don't need to:
**if the principles are clear, everything below them is checkable against them**. A finding
against a requirement is answered by citing the principle or the answer it follows from, never the
requirement alone. A vague principle gives nothing to cite, and then the autopilot's own judgement
fills the gap.

So time spent here pays back everywhere downstream. Time spent skimming here is paid for in the PR
body, as decisions you didn't make.

**The more of the principles are yours, the better the result.** The autopilot drafts principles from
the issue and the code, but it can only infer what you want. Approving its draft is the minimum.
Better: say what you'd hold any change in this area to before it drafts, edit its wording until it
says what you mean, and add the rule it missed because nothing in the code shows it. A principle you
stated is one the requirements, the design and every review round are checked against; a principle
you only approved is the autopilot's guess with your signature. The same holds outside critical
areas: an issue that states your preference saves a decision the autopilot would otherwise make for
you.

## Principles outlive the PR

Approved principles don't end with the change they were written for. When your instruction file has
a *Topic Map* and the principles left questions open, the principles and requirements are written
into the topic file for that area, which
you approve in the PR. From then on, every session whose work touches that area finds the file
through its Topic Map entry and reads it first. So the next change, and the one after, follows the
same design, conventions and decisions, made by sessions that never saw how they were reached. That
is how a large codebase stays consistent when no one session holds all of it, and it is another
reason a principle is worth getting right: you are writing it for every later change in the area,
not only this one. ([CUSTOMIZING](CUSTOMIZING.md#topic-map) explains the Topic Map.)

## Why a document, and not a menu of choices

Left to its defaults, Claude Code puts questions to you as a menu: two to four options, a label each,
pick one. That suits a preference with a conventional default. It fails for a requirement, a design
or a mechanism that cuts across the codebase: a label carries none of the reasoning, the menu frames
the question before you've weighed in, and the nuance that would settle it (who is affected, what
breaks, what each answer costs later) never reaches you. The next review then has nothing to check
the choice against, and re-derives it.

We also found that the options on such a menu often don't hold up. A recommended option fails on an
input nobody tried; a cost it states is contradicted by the code; the best answer isn't on the list.
Attacking the options with a cold reviewer before they reach you, one that sees the options and the
evidence but not the reasoning behind the recommendation, catches much of that, and the choices you
get are better for it.

So for a critical change you get neither a menu nor a stream of questions. You get a few principles
to read and settle, and open questions written as tensions, with what each answer means and a view
that has already survived an attack. Everything after that is derived from your answers, not picked
from a list.

## What a principles document looks like

The autopilot writes one private Markdown file in its session scratchpad, never in the repo. It
starts with these parts, and gains your answers, the requirements, a list of gaps in today's code
and design notes as the work goes on:

- **The principles**, each a bold rule followed by *Implies:*, what it means in practice.
- **A table** showing which principle answers each question the change raises. A question no
  principle answers, or two answer differently, is an open question.

It is not a map of the code. The autopilot maps the code for itself; a code map in the document
goes stale with the first edit. A site is named only where a principle or a question turns on it,
by its symbol (`applyRate`), never a file and line, and rarely.
- **Tensions and open questions**: one section each, with the tension, what each answer means for
  the customer and the code, the evidence, and the autopilot's view.

You comment as a quoted, signed line under any passage:

```markdown
**P2. The invoice adds up.** ...

> I'd rather the merchant keep the half cent. — Kim
```

You can also edit a principle in place. The autopilot reads the whole file before each revision
and answers under your notes.

## What a good principle looks like

A principle is **a rule that settles questions**, stated so that it stands on its own.

From the sandbox's discount change (issue #3), as approved:

> **P2. The invoice adds up.** A reported amount is either computed by a rate, and rounded once at
> the level it is reported, or it is the exact sum or difference of other reported amounts.
> *Implies:* of a line's discount and its discounted amount, one is rounded and the other is the
> exact difference; the invoice's total discount is the exact sum of the line discounts; nothing is
> rounded twice. It does not say *which* of the two line amounts is rounded: that is Q2.

Why it is good:

- **It is a rule, not a feature description.** "Discounts are supported" settles nothing; "nothing
  is rounded twice" settles a dozen implementation choices.
- **Its implications are spelled out**, so you can check you agree with what it means, not just
  with how it sounds.
- **It says what it does not settle.** The half cent is left open on purpose and goes to a
  question.

From a production codebase, the opening of a contract for how an agent run ends:

> **R1. A run ends once.** The first ending recorded is the run's ending.
> - Any later attempt to end, park, resume or complete the run changes nothing and causes nothing.
> - Every writer of a run's state, whether it ends the run or moves it between live states, has to
>   know that it lost when the run has already ended.
>
> **R2. An ended run stays ended. Running the same work again is a new run.**

Short, absolute, testable. Each of these prevents a class of bug, not one bug.

## What a weak principle looks like

- **"Handle discounts correctly."** Correct by what rule? Nothing can be derived from it, so every
  requirement under it is the autopilot's own choice.
- **"Be backwards compatible."** Compatible in what? The first draft of P6 in issue #3 said "a field
  means the same". The cold attack showed that keeping `subtotalCents` undiscounted would break
  `total = subtotal + tax`, which callers rely on more. The approved version names the
  relationships that must hold instead.
- **A principle with an example in it.** Examples belong in the *Implies* line or the requirements;
  in the rule, they narrow it to the example.
- **A principle that is really a design.** "Validate in `applyRate`" is a decision about code.
  The principle is the reason you'd want it: "input that cannot describe a real invoice is refused,
  never corrected".

## Reading one: what to check

1. **Read the document, not only the chat message.** The stop message quotes the principles, and
   your "ok" approves them as quoted there. The skill requires the quotes to be exact, but check: in
   the sandbox run, the chat version of P6 left out one clause ("an exported function keeps
   returning what it returns now"). That clause later conflicted with another principle, and the
   conflict only surfaced in the PR. If the two differ, say so instead of answering "ok".
2. **For each principle, try to break it.** Think of an input or a situation. Does the principle
   tell you what should happen? If two readings fit, say so in a note: that is an open question
   the autopilot missed.
3. **Look for two principles that pull against each other.** "Invalid input is refused" and
   "existing functions keep returning what they return now" collide the moment an existing
   function accepted invalid input. Decide which wins here, in the document, rather than leaving it
   for later.
4. **Add what the code can't show.** The autopilot can only see the code. You know about the
   caller in another repo, the customer who relies on the odd behaviour, the migration planned for
   next month.
5. **Check the questions table for a missing row.** If you can think of a question the table doesn't
   list, ask it.

## Answering an open question

Each open question comes with the tension, what each answer means for the customer and the code,
and a recommendation. The stop message says what a bare "ok" picks.

- **"ok" accepts the recommendation** for every numbered question in that stop, and approves the
  principles as the stop quotes them. It approves nothing else the message mentions.
- **To answer differently**, reply with the question's number and your answer in your own words,
  or write it under the question in the document.
- **To push back on the framing**, say so. A question asked as a choice of two may have a third
  answer; the autopilot is told to look for one, but you know the domain.

From issue #3, Q2 (abridged):

> **Q2. Who gets a half cent: the line's discount or its discounted amount is rounded.**
> *Round the discount* (half up): 1% off 50¢ is a 1¢ discount, the line pays 49¢. The customer gets
> the half cent. *Round the discounted amount*: the line pays 50¢, discount 0¢. The merchant keeps
> the half cent, the same direction tax rounds today.
> *My view.* Round the discount. A reader checking "10% of $X" gets exactly the number they compute.

That is a business decision only you can make, which is why it is a question and not a choice the
autopilot took.

## Why a vague principle shows up as a requirement you never chose

After you approve the principles, the autopilot derives requirements and a cold reviewer attacks
them. When the reviewer finds a second requirement the principle supports equally well, or a
customer-visible value nobody chose, the autopilot decides it and lists it under *Unexpected or
controversial*, notifying you when it adds a refusal, a charge or a status customers see. On issue #3
the user was asked one after approving the principles: Q4, whether a rate field present but `undefined` means 0%
or is refused.

If the reviewer misses one, the autopilot's requirement stands, and it is in the PR body under
*Requirements (the autopilot's … not approved by the user)*. Choices the principles left open in
the design appear under *Decisions*, *Scope changes* or *Unexpected or controversial*. The clearer
the principles, the shorter those lists of choices you didn't make.

## A checklist before you say "ok"

- I read the document, not just the chat summary.
- Each principle is a rule I could apply to a case I haven't seen.
- I tried to break each one with an input, and it told me what should happen.
- No two principles pull against each other without a written answer for which wins.
- What the code can't show (callers outside this repo, customers relying on today's behaviour) is
  in a note.
- Every open question's answer is one I'd defend to a customer.

## Further reading

- `skills/core-logic-contract/SKILL.md` §1–§3: how the document is built and attacked.
- `skills/core-logic-contract/EXAMPLE.md`: a short contract, end to end.
- `HOST-CONTRACT.md` § *Critical areas*: which changes get a principles document at all.
