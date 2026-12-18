# Rules for writing rules

There are a lot of published agent instruction files around, but very few descriptions of how people
decide what goes into one, what comes back out, and what to do when a rule turns out not to work. In
our experience that maintenance question matters more than the rules themselves, because it is what
determines whether the file is still useful a few months later.

What follows is how we do it. It is meant as a template for the structure of an instruction file
rather than a copy of our own rules.

---

## 1. The file has a size budget, and going over it degrades quietly

An instruction file loaded at the start of every session costs context in every session, and a
longer one is followed less reliably. [Anthropic's guidance](https://code.claude.com/docs/en/memory)
is under 200 lines, and Claude Code warns in `/status` once a file passes 40,000 characters (with a
200K context window). Nothing fails past either point: rules just get followed less, and nothing
tells you which. Most of what follows comes out of that, because it means capacity is finite and
contested, and every addition you make is really a subtraction from something else.

Put the budget in the file itself, as a number, at or below where your harness starts warning.
Having the number written down is what stops the file drifting.

## 2. Separate the irreversible from the merely important

Open with a short numbered list of the actions that destroy state you cannot restore from your
working tree, and do not mark anything else that way.

Ours has seven entries. Three are about git (commits and pushes, stashing, destructive operations),
and the rest protect shared local state that other work depends on: a database, and the containers
that serve it.

The value is in the marking rather than in the list itself. When seven things are marked "never" an
agent can hold all seven at once, whereas if forty things are bolded then none of them really are.

We also give every entry its reason, because the reason is what makes a rule survive a situation its
author did not anticipate. "Never run the database reset target" is the kind of rule an agent will
work around under pressure. "Never run it, because it deletes a shared volume holding hand-made test
data that cannot be regenerated" is one it will not.

## 3. Use numbers rather than adjectives

Soft instructions do not survive. "Keep comments concise" produces paragraphs, whereas "2 lines"
produces two lines, so any instruction in your file that keeps being violated is a candidate for
becoming a number.

| | Budget |
|---|---|
| Comment | 2 lines |
| Docstring | 4 lines: what it does and any non-obvious constraint on calling it, but not the rationale |
| Issue | One screen |
| A routing entry | Trigger plus one trap |
| A rule you are adding | Must replace something, or justify itself |

The companion to this is to write code that does not need the comment in the first place, using a
precise name, a smaller function, a named constant or an early return. We only comment what the code
cannot say, such as a vendor's undocumented behaviour, a constraint enforced somewhere else, or why
the obvious approach is wrong.

## 4. Route detail rather than inlining it

Feature detail does not belong in a file that is always loaded. Ours lives in one file per domain,
and the main file carries a topic map: the paths that mean "read this", plus one trap, which is the
single thing most likely to be got wrong by someone who has not read it.

```
- `docs/architecture/<domain>.md` — <the paths that trigger it>. <One trap, stated as a fact.>
```

Two things keep that honest. The first is one trap per entry, because a second one is how a routing
table turns into a précis of everything it points at, and if a new trap matters more than the one
already there we replace it rather than adding to it. The second is never re-explaining a topic
file's content in the main file, and never summarising it there for convenience.

For deciding where something goes we ask three questions. Would an agent working on an unrelated part
of the repo still need to obey it? Then it goes in the main file. Does it describe how one feature
works? Then it goes in a topic file however important it is, because the test is universality rather
than importance. Is it a procedure with steps you run? Then it belongs in a skill that loads when it
applies.

## 5. Gates run before the work is reported, not after it is asked for

State the completion gates as a sequence and give the reason for the order. Ours is lint, then test,
then a cold review of the diff, in that order because a formatter rewrite can touch files you then
need to re-test.

The third gate is the one we would most recommend copying. We delegate the review of our own diff to
a subagent, and the file says why: the subagent gets the instruction file but not the reasoning that
produced the diff, and not inheriting that belief is the whole mechanism. A checklist you walk
through in your own head is not the same thing.

We run four prompts in parallel. One asks it to falsify each claim the summary is about to make.
One asks it to break each new function that derives a fact, by producing an input where the tests
pass and the code is still wrong. The third asks it to read the prose that was added and say which
sentences assert a fact, and whether each one is true. The fourth lists each caller of every changed
function and names one whose behaviour, comment, test or doc the change makes wrong.

Passing the gate means reporting what came back, including when nothing did.

## 6. Name the failure modes you keep seeing, as bans

The rules that pay for themselves are the ones that name a specific behaviour and forbid it. Ours:

> A red check has exactly one acceptable response, which is to make it green. Never investigate what
> caused it. Off limits: using `git diff`/`log`/`blame` to argue a change is innocent; writing
> "pre-existing", "unrelated to my changes", "exists on main too", "environmental", or "this flake
> isn't from this PR"; proposing to re-run CI; suggesting a flake probably will not recur.

That rule exists because the behaviour it bans is a strong default, and a general instruction to
"fix failing tests" does not touch it. It is worth looking through your last month of transcripts for
the sentence you are tired of reading, and then banning that sentence.

## 7. Deleting is the first option

This is the section most instruction files leave out, and in our experience it is what decides
whether the file is still readable a quarter later.

- Check whether a rule already covers it, because it almost always does. If it does, the failure is
  one of application rather than absence, and a second rule saying the same thing makes both of them
  less likely to be read. We say plainly that the existing rule was skipped.
- Treat a rule that did not prevent the thing it was written for as evidence against itself. Deleting
  it is the first option, replacing it the second, and adding to it the last.
- Make a new rule name the rule it displaces, or the check that will enforce it, and keep it concrete
  rather than a promise to be careful. If nothing can enforce it and it displaces nothing, it belongs
  in a skill or a topic file that loads when it applies rather than in every session.

Prose that gets read but not followed is worse than none at all, because it crowds out the rules that
are actually load-bearing.

---

## Why this works when a longer file does not

Every rule above earns its place by making some other text unnecessary. The size budget forces that
trade, the topic map gives the displaced detail somewhere to live, and the self-correction section
stops each incident from turning into a new paragraph. A file maintained this way tends to converge.
One maintained by adding a rule per incident does not, and it keeps growing until it is followed
less reliably, and nobody notices which rules went first.
