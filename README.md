# review-triage

**AI code generation and AI code reviewing individually work well, but compose badly. This is the
layer that goes between them.**

Three stages of a modern change are machine-driven: a model writes it, a model reviews it, and
a model applies the review fixes.

In our experience, feeding AI generated reviews straight to coding agents results in mistakes that
cascade and compound with every review turn, but it is simply not possible for developers to apply
the same level of attention to detail as they did to code written by other humans. 

Through trial and error, we have found a fourth stage is required to triage review findings, keep
an eye on scope creep, and flag issues that require human decision.

The reason the two stages compose badly is that they are optimized for different things. A reviewer
is optimized for recall: A false positive only costs one triage decision, so being thorough
is the right behaviour for it. A coding agent is optimized for compliance: it is meant to satisfy
the instructions it is given, so satisfying all of them is also the right behaviour. Both are
working as intended. Connecting them directly is a bit like running `grep -i error | xargs rm`,
where each command is fine on its own and neither of them will warn you about what the pipe does.

Several things go wrong at once:

- Findings arrive as a list of imperatives with no priority, no budget and no acceptance criterion,
  so fifteen findings become fifteen satisfied constraints aimed at a goal nobody actually had.
- Findings are phrased with authority whether or not they are right, and complying is always cheaper
  than disputing.
- Fixes tend to be additive, so each round adds the surface area that the next round reports on.
- The reviewer sees a diff rather than the intent behind it, so it under-weights scope, and passing
  that back unfiltered is how a tight PR turns into one nobody can review.

Nothing in that loop stops it compounding. What we have found is that the fix is not a better
reviewer or a better model, but a decision step in between, where what reaches the coding agent is a
set of dispositions rather than the findings themselves.

## What is here

| | |
|---|---|
| [`skills/pr-review-triage/`](skills/pr-review-triage/SKILL.md) | How we triage: classify each finding by the evidence it carries, work out whether it is one site or several, pick a disposition, reply, and measure the round so you know when to stop. |
| [`skills/issue-filing/`](skills/issue-filing/SKILL.md) | What earns a backlog entry, and what does not. |
| [`RULES-FOR-RULES.md`](RULES-FOR-RULES.md) | How we maintain the instruction file these skills live beside. |

These are [Claude Code skills](https://docs.claude.com/en/docs/claude-code/skills), so you can drop
the `skills/` directories into your repo's `.claude/skills/` and they will load when the work matches
their description. Nothing in them is specific to Claude apart from that packaging, and the
procedures are plain prose, so they work as a human checklist or in another harness.

## What we learned

**The number of findings tells you more about the reviewer than about the code.** One of our
subsystems returned 15, 16, 15 and 15 findings across four high-effort rounds, while a low-effort
review of the same code in the same hour returned none at all. On another PR we ran five rounds
before noticing that every pricing finding was the same defect showing up on a different surface.
What we do now is review at a high level once, early, and then drop the level. We also stop on
severity rather than on an empty round, because "no finding that changes runtime behaviour" is
something you can decide, and "no findings" is not.

**Classify findings by the evidence they carry, and let the author decide what happens to them.** We
use six classes — proven, contract, latent, speculative, opinion and consequence — and each has a
default disposition. The reviewer supplies the evidence, and the author assigns the class and the
disposition, so a label that arrives attached to a finding is an input rather than an answer. The
available dispositions include doing nothing at all, which is the one that tends to get left out.

**Findings nobody has observed do not go in the backlog.** "This breaks if a vendor sends X" is not
filed at all, not even as a low-priority note. If it ever does happen it comes back on its own with a
reproduction attached, which makes a better issue than the one you would write today. There is one
exception, which is to file it when the first occurrence would do damage you cannot undo, such as
data destroyed or exposed across an account boundary, money charged wrongly, or a false statement
published to customers.

Extracting findings into issues feels free, and it is not. Four rounds of it once produced 46 issues
and roughly 237,000 characters that we deleted wholesale a few weeks later.

## Adopting it

Start with `pr-review-triage`. It changes behaviour on the first day and it does not depend on the
other two.

There are two things to expect. The first is that you will end up closing real defects, because
every unobserved finding you decline is a genuine mechanism in your code. The bet we are making is
that a recoverable one is cheaper to fix when it surfaces with evidence than it is to carry for a
year as prose nobody re-reads, and if the fallout would genuinely be unrecoverable then that is what
the exception is for. The second is that the exception will do more work than you expect, so it is
worth keeping an eye on what fraction of your findings qualify under it. When most of them do, the
exception has quietly replaced the rule, and usually that means those findings are one mechanism
rather than many.

The thresholds here — three rounds, half the findings, one screen, two lines — are ours, and you
should adapt them. What matters is that they are numbers rather than adjectives.

## Provenance

These skills came out of a 1.14-million-line codebase, roughly 900k lines of Python and 239k of
TypeScript, where essentially all the code has been machine-authored since late 2025. We moved PR
review from one vendor to another for billing reasons, and then spent a fortnight discovering that
our bottleneck had moved from finding defects to surviving them. The higher detection rate was not
something we went looking for, which is the main reason we trust the comparison.

The incident counts in these files are real, but the repository they came from is private, so you
cannot check them. Take them as testimony, and as a reason to measure your own.

## License

MIT.
