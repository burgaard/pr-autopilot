# Writing issues the autopilot can finish well

The autopilot gets its quality from three places where your own effort goes in. This guide covers
the first one: the issue. The other two are [the principles](WRITING-PRINCIPLES.md) and
[reading the PR before merging](REVIEWING-THE-PR.md).

**The issue is the intent.** Every decision the autopilot takes is weighed against it first: its
*Deciding* rule ranks the issue's *Done when*, alongside your approved principles and decisions,
above consistency with today's behaviour and simplicity. So an issue with a clear goal settles
questions before they are asked. A vague one leaves them for the autopilot to settle on its own, and
you read the answers in the PR body afterwards.

## The four parts

An issue holds four things and nothing else:

1. **What is wrong or wanted**, in one paragraph.
2. **Why it matters.**
3. **Done when**: how you will know it is finished.
4. **Out of scope**: what a reader would otherwise assume is included.

If it doesn't fit on one screen, it is a design document. Cut it.

**The test: could someone who disagrees with your solution still act on this issue?** If the issue
names the function to add and the file to put it in, the autopilot has nothing to weigh. It also
can't find a better answer than the one you wrote down. Design belongs in the PR, where it gets
reviewed and attacked.

## Each part, and what it buys you

### What is wrong or wanted

Describe the problem as someone hits it, not the change you'd make.

> An invoice line can't carry a discount today, so callers subtract it before passing the price,
> and the invoice no longer shows what was discounted.

This sentence did real work in the test run. The autopilot read "callers subtract it before passing
the price" as evidence about today's callers. It used that to argue that `subtotalCents` should
become the discounted sum: those callers already show a discounted subtotal.

### Why it matters

One or two sentences, so a reader can tell the point of the change from its side effects. "The
invoice should report the discount it applied, and tax must be computed on the discounted amount"
makes tax ordering part of the goal, not an implementation detail.

### Done when

**This is the part that matters most.** It ranks first when the autopilot weighs a decision, and a
departure from it goes in the PR body under *Scope changes* for you to review.

Good *Done when* lines are observable and concrete:

- **Give examples with values.** Issue #2 said "such as `1234567` → `$12,345.67` and `-50` →
  `-$0.50`". Those two examples settled the thousands separator and the negative format before
  anyone asked, and the tests were written from them.
- **Name the cases you care about.** If invalid input must be refused, say so. If it must keep
  working as it does today, say that.
- **Say "with tests"** if you want them; the autopilot writes them anyway, but saying so makes the
  test a requirement rather than a choice.

### Out of scope

Only what a reader would otherwise assume is included. Issue #3 said "fixed-amount discounts and
invoice-level discounts": the two things a reasonable implementer might have added alongside a
percentage discount per line. Neither appeared in the plan.

## Worked example: issue #3, and the gap it left

The issue, as written for the sandbox run:

> **Support a percentage discount per line**
>
> An invoice line can't carry a discount today, so callers subtract it before passing the price,
> and the invoice no longer shows what was discounted.
>
> **Why:** the invoice should report the discount it applied, and tax must be computed on the
> discounted amount.
>
> **Done when:** a line can carry a percentage discount; the invoice reports the discount per line
> and in total, and tax is computed on the discounted subtotal, with tests.
>
> **Out of scope:** fixed-amount discounts and invoice-level discounts.

This is a good issue: one screen, a goal, an observable *Done when*, and the two obvious
neighbours ruled out. It still left one gap. While mapping the code, the autopilot found that the
existing **tax rate** was never validated: a negative or fractional rate was accepted. The issue
said nothing about it.

What followed:

1. The autopilot decided on its own to refuse invalid tax rates in the same PR, reasoning that
   one invoice call should not refuse a 12.5 bp discount but accept a 12.5 bp tax rate.
2. That changed what an existing function returns for input it accepts today. One of the approved
   principles said existing functions keep returning what they return now.
3. The scope change was mentioned in passing in a later question to the user. The conflict with
   the principle was not: the final check before labelling caught it, and the PR body listed it
   under *Unexpected or controversial*. It reached the user before merging, as designed, but only
   there.

One line in *Out of scope* ("validating the existing tax rate") or in *Done when* ("an invalid tax
rate is refused too") would have settled it before any code was written. **The cheapest place to
answer a question is the issue.** Each question left open there costs a decision, an attack on that
decision, often a line in the PR body, and your time reading it.

## A weak version of the same issue

For contrast, here is the same request written the way issues often are:

> **Add discounts**
>
> We need discounts on invoices. Add a `discount` field to lines and apply it in `invoiceTotal`.

We did not run this one. Here is what the skill's rules do with each gap:

- **No why.** Nothing says whether tax is on the discounted amount. That is a question about
  money, so the autopilot cannot settle it alone: it becomes an open question at the principles stop.
- **No *Done when*.** Is the discount reported per line? In total? Either a principle settles it,
  or it becomes another question at the principles stop.
- **A design in place of a goal.** "A `discount` field" doesn't say whether it is a percentage,
  basis points or an amount. The autopilot's principles would name the unit, and you would be
  asked to approve a field name you thought you had already chosen.
- **No out of scope.** Fixed-amount and invoice-level discounts are both reasonable readings of
  "discounts". Either the plan asks, or it picks one and you read the choice later.

None of this makes the run fail. It makes the run ask more, decide more, and hand you more to read.
On a change outside your critical areas, the same gaps become decisions the autopilot takes on its
own, for you to read in the PR body.

## A checklist before you run `/pr-autopilot`

- Does the first paragraph describe a problem, not a change?
- Does *Done when* give at least one concrete example with values?
- Is there a case you'd be annoyed to see handled the "wrong" way? Name it.
- Does *Out of scope* rule out the neighbours an implementer would reach for?
- Does it fit on one screen?

## Further reading

- `HOST-CONTRACT.md` § *An issue states a goal, not a design*: the rule the skills write and read
  issues by. Put it in your instruction file.
- `skills/issue-filing/SKILL.md`: when the autopilot files an issue of its own, and what it keeps
  out of the backlog.
