# pr-autopilot

**Takes an issue to a reviewed, tested PR labelled ready to merge, and never merges it.**

`/pr-autopilot 42` plans the change, agrees the principles with you when it's a risky one, implements
it, runs your lint
and tests, reviews its own diff in a fresh session, opens the PR, runs review rounds until one finds
nothing new, waits for green CI, and labels it. Every decision it takes along the way is attacked
by a reviewer that never saw its reasoning, and written down for you to read before you merge.

**The point: high-quality code, even in a large and complex codebase, with very little of your time
between the plan and the final review.** You settle the goal and, for risky changes, a handful of
principles. Then the autopilot works unsupervised until the PR is ready, and you read one report
before merging. It interrupts you in between only for what it can't decide on its own, such as a
fact only you have.

![You set the principles once. The autopilot then loops through build, review and CI on its own, rarely asking you, until a fresh review finds nothing new and CI is green; every decision is logged on the PR, and the PR reaches Ready for you to read and merge.](docs/images/autopilot-loop.png)

It is a set of [Claude Code skills](https://docs.claude.com/en/docs/claude-code/skills), plus a few
shell scripts, that you copy into your repo.

## How it compares to `/ship` and `/steward`

Claude Code's [`/ship` and `/steward`](https://code.claude.com/docs/en/ship-command) get a change
you've written ready to merge. `/ship` opens the PR and reviews it with `/code-review`; both then
work on CI, conflicts and review comments until the PR is merged or closed, for up to seven days.
If you write the code yourself, they are the better tool for that last mile: little to set up, four
code hosts, and Claude Code blocks Claude's own merge and force-push commands while it works
unprompted.

pr-autopilot does more of the job:

| | `/ship` and `/steward` | pr-autopilot |
|---|---|---|
| Starts from | A change you've written | An issue |
| Plans and writes the code | No | Yes; for critical code, after you approve the principles |
| Design decisions on the way | Yours in your code; Claude's in its fixes | Its own, each attacked by a fresh reviewer and logged on the PR |
| Review findings | Works on what it judges a problem; answers comments | Classified by evidence; "nothing" is an answer; review ends on a round with nothing new |
| When it asks you | At permission prompts and before its own commit and push; in auto mode, rarely | A short, written list of stops; critical decisions are settled with you in a contract document |

The judgment works with the built-ins too. [`skills/steward/`](skills/steward/SKILL.md) holds house
rules that `/ship`'s watch, `/steward` and PR Steward read from `.claude/skills/steward/SKILL.md`
(PR Steward from the default branch, a watch from your checkout), so they judge findings by
`pr-review-triage` on any PR, autopilot or not. Where the file and a developer's own PR Steward
settings disagree, the file applies.

Keep them off each other's PRs. On a PR pr-autopilot is still working on, don't start `/steward`:
two watches would push to one branch. For the same reason pr-autopilot's PR body starts with
`<!-- claude-pr-steward-disable -->`, so PR Steward leaves its PRs alone.

## How it compares to superpowers

[superpowers](https://github.com/obra/superpowers) also works unattended once you've agreed what to
build: its `subagent-driven-development` skill runs a plan to the end, makes its own "rulings, not
stalls", and stops for only four things. If you want a general workflow from brainstorm to branch,
it covers more ground. The difference is where each stops and how each judges a review finding:

| | superpowers | pr-autopilot |
|---|---|---|
| Starts from | A spec you brainstorm together, then a plan | An issue; for critical code, principles you agree before requirements |
| Its own decisions | A ledger; "Rulings I made" in its final message | Each attacked by a fresh reviewer, logged on the PR, the ones you'd dispute at the top of its body |
| Review findings | By severity; Minor ones deferred | By evidence; "nothing" is an answer |
| When review ends | When findings are addressed, or after five fix rounds, when it rules on the rest | On a round that finds nothing new |
| A fix that keeps needing fixes | A more capable model from round four | A missing requirement, settled before more fixes |
| After the PR opens | Yours: it offers to open the PR and leaves the feedback to you | Its own: review rounds, CI, replies, then the ready label |

Both have a skill for answering review comments: superpowers' `receiving-code-review` and
`pr-review-triage`. We haven't measured which one Claude picks with both installed, so name the one
you want when you ask.

## Why it exists

Three stages of a modern change are machine-driven: a model writes it, a model reviews it, and a
model applies the review fixes. Each works well alone. Connected directly, they compound.

A reviewer is tuned for recall: a false positive costs only one triage decision, so being thorough
is right for it. A coding agent is tuned for compliance: it satisfies the instructions it's given.
Both are working as intended. Connecting them is like running `grep -i error | xargs rm`: each
command is fine on its own, and neither warns you about the pipe. Fifteen findings become fifteen
changes aimed at a goal nobody had; the fixes add surface; the next round reviews that.

The fix isn't a better reviewer or a better model. It's a decision step in between, where what
reaches the coding agent is a set of dispositions, not the findings themselves. That step is
`pr-review-triage`, and `pr-autopilot` is the loop built around it.

## Where the quality comes from: your three jobs

The autopilot does the implementing, testing and reviewing. Three things stay yours, and they decide
how good the result is. Each has its own walkthrough:

1. **[Write issues with clear goals.](docs/WRITING-ISSUES.md)** The issue is what every decision is
   weighed against. A clear *Done when* settles questions before they're asked.
2. **[Make the principles clear and easy to read.](docs/WRITING-PRINCIPLES.md)** For a change in
   one of your critical areas (money, auth, data), you approve a handful of principles before any
   code. Everything after is derived from them and attacked against them. They are the trust
   foundation, and they work best when they're yours: state or steer them, don't just approve a
   draft.
3. **[Read the final report before merging.](docs/REVIEWING-THE-PR.md)** The label means the
   autopilot is done, not that you are. The PR body puts the decisions most likely to need you
   first. [EXAMPLE-PR](docs/EXAMPLE-PR.md) is a real one, with part of its decision log.

## Getting started

**[ONBOARDING](docs/ONBOARDING.md)** takes a repo from nothing to its first autopilot PR, starting
with a dry run that pushes nothing. In short:

1. Copy `skills/*` into your repo's `.claude/skills/`.
2. Run `/autopilot-onboard`. It measures the repo, asks what the code can't say, and drafts the
   sections [`HOST-CONTRACT.md`](skills/autopilot-onboard/HOST-CONTRACT.md) lists, the config and
   the permission guards for your approval.
3. Protect your default branch, and merge the setup.
4. `/pr-autopilot --dry-run <issue>`, then `/pr-autopilot <issue>`.

Requires Claude Code, `gh`, `git` 2.31 or later, `jq`, and a GitHub repository.

## What's here

| | |
|---|---|
| [`skills/pr-autopilot/`](skills/pr-autopilot/SKILL.md) | The loop, and the scripts it runs: review rounds, board status, blockers, notifications. |
| [`skills/autopilot-onboard/`](skills/autopilot-onboard/SKILL.md) | Sets up a repo for the autopilot: measures it, asks what the code can't say, drafts the setup as one diff for your approval. |
| [`skills/pr-review-triage/`](skills/pr-review-triage/SKILL.md) | How each review finding is classified by its evidence, counted by sites, and given a disposition. Usable on its own. |
| [`skills/steward/`](skills/steward/SKILL.md) | House rules for `/ship`'s watch, `/steward` and PR Steward: judge each finding by its evidence first. Usable on its own, with `pr-review-triage`. |
| [`skills/issue-filing/`](skills/issue-filing/SKILL.md) | What earns a backlog entry, and what doesn't. Usable on its own. |
| [`skills/issue-scoping/`](skills/issue-scoping/SKILL.md) | One change or several; one site or a class. |
| [`skills/core-logic-contract/`](skills/core-logic-contract/SKILL.md) | Principles first, for changes where a mistake costs money, data or trust. |
| [`skills/project-review/`](skills/project-review/SKILL.md) | A multi-angle pre-PR review with a falsification pass. |
| [`skills/topic-backfill/`](skills/topic-backfill/SKILL.md) | Audits past fixes against their sibling sites for live bugs, and drafts a repo's first topic files from its history, each sentence backed by evidence. |
| [`skills/topic-file-editing/`](skills/topic-file-editing/SKILL.md) | Cuts or rewrites a topic file without making a true sentence false, and `check-topic-docs.sh`, which checks the references between the docs. |
| [`HOST-CONTRACT.md`](skills/autopilot-onboard/HOST-CONTRACT.md) | The instruction-file sections the skills rely on, with starters. |
| [`RULES-FOR-RULES.md`](RULES-FOR-RULES.md) | How to maintain the instruction file these skills live beside. |

**Docs:** [ONBOARDING](docs/ONBOARDING.md) · [WRITING-ISSUES](docs/WRITING-ISSUES.md) ·
[WRITING-PRINCIPLES](docs/WRITING-PRINCIPLES.md) · [REVIEWING-THE-PR](docs/REVIEWING-THE-PR.md) ·
[CUSTOMIZING](docs/CUSTOMIZING.md) · [HOW-IT-WORKS](docs/HOW-IT-WORKS.md) ·
[TROUBLESHOOTING](docs/TROUBLESHOOTING.md) · [SECURITY](SECURITY.md)

## Only want the triage?

Start with `pr-review-triage`. It changes behaviour on the first day and doesn't need the rest. It
and `issue-filing` are plain prose that assumes GitHub and an instruction file with the
host-contract headings they cite; they work as a human checklist too. `pr-autopilot` needs Claude
Code.

## What we learned

**The number of findings tells you more about the reviewer than about the code.** One of our
subsystems returned 15, 16, 15 and 15 findings across four high-effort rounds, while a low-effort
review of the same code in the same hour returned none. On another PR we ran five rounds before
noticing that every pricing finding was the same defect on a different surface. Now we review high
once, early, then drop the level, and stop on a round with no new finding: "nothing new" is a
decision you can make, and "nothing" isn't.

**Classify findings by the evidence they carry, and let the author decide what happens to them.**
Six classes (proven, contract, latent, speculative, opinion, consequence), each with a default
disposition. The reviewer supplies the evidence; the author assigns the class. The dispositions
include doing nothing, which is the one that tends to get left out.

**Findings nobody has observed don't go in the backlog.** "This breaks if a vendor sends X" isn't
filed at all. If it happens, it comes back with a reproduction, which makes a better issue than the
one you'd write today. The exception: the first occurrence would do damage you can't undo, such as
data destroyed or exposed across accounts, money charged wrongly, or a false statement published.
Extracting findings into issues feels free, and it isn't: four rounds of it once produced 46 issues
and about 237,000 characters that we deleted wholesale a few weeks later.

**A menu of choices loses the decision.** Claude Code tends to put questions to you as a short menu
of options. For a requirement, a design or a mechanism that cuts across the codebase, most of the
context and nuance is lost in that format: a label carries no reasoning, and the next review has
nothing to check the choice against. So critical changes start from principles you settle in a
document, and open questions come as tensions with what each answer costs, not as options to pick.

**The options offered often don't hold up, so attack them first.** A recommended option fails on an
input nobody tried, or the best answer isn't on the list. A cold reviewer that sees the options and
the evidence, never the reasoning, catches much of that before the question reaches you, and the
autopilot runs the same attack on every decision it takes on its own. A reviewer handed your
reasoning returns it confirmed.

**Every fact gets one owner.** When two places in the code each work out the same fact (is this run
finished, what was this account charged), they drift apart, and nothing raises when they do. It is
the most common trap in our architecture notes, and `core-logic-contract` judges every design by
one test: after the change, does each such fact have exactly one derivation?

**A test proves nothing until it fails against a wrong version of the code.** Machine-written tests
tend to pass by construction. So each new test is run against the nearest wrong versions of the
code it names (the code it replaces, the default value, the condition dropped, the first item
taken), and each must fail on an assertion. A test is named for its fixture, never for a rule wider
than it, and a fake that replaces the code under test observes nothing. In one sandbox run, the
project review found two such wrong versions that every existing test passed; a new test now
catches both. Each PR's *Proof* section lists what every test caught.

**A red check has exactly one acceptable response: make it green.** Left alone, a model's cheapest
move on a failing check is a story: pre-existing, unrelated, a flake. Banning the story outright,
rather than discouraging it, is what changed the behaviour.

**The author never writes the prompt that reviews its own work.** Every review round, including the
one before each push, is a fresh session that gets the diff, the rules and the recorded decisions,
but none of the author's reasoning. A reviewer that inherits the author's belief only re-checks the
author's check.

**Write the design down where the next session will find it.** Approved principles and decisions go
into a topic file per area, and the instruction file keeps only a short map: each entry names the
paths that mean "read this first" and the one trap the file exists to prevent. A session opens a
topic file only when its work touches those paths. That progressive discovery is what keeps later
changes consistent with the design in a codebase no single session can hold.

**The thresholds here are ours** (churn after two consecutive rounds, one-screen issues, two-line
comments). Adapt them. What
matters is that they're numbers, not adjectives.

## Cost

Across 77 measured review rounds, a round cost a median of $6.54 in model usage (mean $6.84). The
local rounds before each push made up most of the total. Across 52 PRs, a whole PR (its main
session, sub-agents and every review round) cost a median of about $67, with the middle half between
$28 and $102 and the most expensive about $300. The figures are Claude Code's own cost estimate at API
prices, read from the session transcripts.

## Provenance

These skills came out of a codebase of about 1.5 million lines (1.2 million Python, 335,000
TypeScript), where essentially all code has been machine-authored since late 2025. We moved PR
review from one vendor to another for billing reasons, and then spent a fortnight discovering that
our bottleneck had moved from finding defects to surviving them. [CUSTOMIZING](docs/CUSTOMIZING.md)
quotes its instruction file and review setup as worked examples.

![Every PR made with the autopilot from Nov 30 to Dec 17, 2026: 52 PRs in 18 days; 50K lines changed across 495 files; 98% merged, all with CI green; a median of 1.8 hours from PR opened to merged; 562 decisions logged on PRs; 189 review findings sorted on GitHub.](docs/images/pr-stats.png)

## License

MIT.
