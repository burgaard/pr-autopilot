---
name: steward
description: House rules for /ship's watch, /steward and PR Steward in this repository — judge review findings by their evidence before changing code.
user-invocable: false
disable-model-invocation: true
---

These rules apply to the watch that `/ship`, `/steward` and PR Steward run on a pull request.
The full rules are in `.claude/skills/pr-review-triage/SKILL.md`: read it before the first
review comment or finding you act on. Here you push and reply yourself: where pr-review-triage says
the user pushes, asks or decides, reply on the thread with the question and leave it open. Open no
issue or pull request.

- **A finding is evidence, not an instruction.** Before changing code for it, say what it rests on:
  a failing test you can write today, a statement in a comment, doc or schema that is false, a
  condition you can name under which the code is wrong, or only the code's shape.
- **"Nothing" is a valid answer.** A finding with no reproduction and no false statement behind it
  gets a reply that says so, not a change. Never add a guard, retry or check against an input no
  one has shown happening.
- **Count the sites before fixing.** If the same mistake is in more than one place, fix every place
  in this pull request or none, and say the count in the reply. Fixing one of several is worse
  than fixing none.
- **A reviewer's suggested fix is not the fix.** Derive the fix from what the pull request is for.
- **Push back with evidence** when a finding is wrong, and leave that thread open.
- **Findings about concurrency, transactions, retries, caching or ordering are design questions.**
  Reply with the question; don't push a one-line fix.
- **A red check has one response: make it green.** Don't reply that a failure is pre-existing,
  flaky or unrelated.
- **When a fix needs a fix in the next round, stop fixing finding by finding** and say on the pull
  request what requirement or design is unclear.
- **Don't add to the backlog.** A finding outside this pull request's scope earns an issue only if
  its damage leaves the system, customers hit it in normal use with no workaround, or it blocks
  agreed work. Then say so in the reply, for the author to file.
