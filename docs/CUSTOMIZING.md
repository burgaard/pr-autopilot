# Customizing

Three things shape how the autopilot behaves in your repo, in order of how much they matter:

1. **Your instruction file**, with the host-contract sections. This is where nearly all tuning
   happens.
2. **Review angles** in `.claude/review-angles.md`: what `project-review` checks beyond its four
   generic angles.
3. **The config file** `.claude/pr-autopilot.json`: branch, label, board; and your own
   `~/.claude/pr-autopilot.json` for your notifications.

The examples below come from Seclai's repository, a production codebase of about 1.5 million lines
where these skills were developed. They show what a mature setup looks like; take the shape, not the
content.

## The instruction file

[`HOST-CONTRACT.md`](../skills/autopilot-onboard/HOST-CONTRACT.md) lists the headings and gives a starter for each. The
starters work. What follows is how to make each section yours, and what a real one grew into.

**Keep the headings exactly as written.** The skills find each section by its heading text, and a
skill that cites a missing section applies its own default.

**Watch the file's size.** An instruction file loaded every session costs context in every
session, and a longer one is followed less reliably; Claude Code warns in `/status` from 40,000
characters. Seclai's `CLAUDE.md` states its own limit
at the top of *Where new documentation goes* and routes everything feature-specific out to topic
files. [`RULES-FOR-RULES.md`](../RULES-FOR-RULES.md) §1 and §4 explain why.

### Never do these

Keep it short, and keep it to what destroys state you can't restore from the working tree. Nothing
else in the file is marked that way, so the marking means something.

Seclai's list has seven entries. The first three are the starter's (commits, `git stash`,
destructive git). The other four are specific to its development setup (abridged):

```markdown
4. **Never run the root `make db-reset`.** It removes the `seclai_postgres_data` volume, and with
   it the `seclai` database the container cluster uses, holding long-lived manually created
   test data (accounts, agents, connections, knowledge bases) that **cannot be regenerated** —
   plus every other checkout's nonce database. `cd backend/api && make db-reset` is the allowed one;
   it refuses to run unless the nonce system is on, so it can only ever reach this checkout's
   scratch databases.
5. **Never migrate the runtime database.** No `make migrate` from anywhere, no `podman-compose
   run|exec … alembic …`. You migrate only this checkout's **nonce** database, and only with
   `poetry run alembic` from `backend/api` — including when verifying a migration's downgrade and
   re-upgrade. The runtime database is the user's: migrating it silently changes the app they are
   using, and a downgrade there can destroy data they were working with.
6. **Never run `make test`, `make test-backend` or `make test-frontend`.** All three reach the
   containers: `test:` and `test-backend:` declare `up-d` as a prerequisite, so they run
   `podman-compose up -d`; `test-frontend` shells out to `podman run`. Use the test commands under
   *Development commands*, which start nothing.
7. **Never run podman or docker commands.** Containers are the user's to manage, and the servers
   run in hot-reload mode, so there is nothing for you to start or restart.
   Reading is the exception: `podman-compose logs <service>` is fine and encouraged.
```

Each entry names the reason and, where there is one, the safe alternative. An entry without a
reason gets argued around. An entry without an alternative gets worked around.

**Back each entry with a permission rule where you can** (ONBOARDING step 5). The list is read, not
enforced.

### Quality gates

Put your exact commands in Gates 1 and 2, and run each once yourself first. Add what trips people
up in your repo. Seclai's adds:

```markdown
**Lint from the subdirectories — never the top-level `make lint`, `lint-backend` or
`lint-frontend`.** Those run inside prebuilt images that `COPY` the source at *build* time, so
locally they check whatever the source looked like when the image was last built and report success
against code that no longer exists.
```

and, under running tests:

```markdown
- **Never pipe test or lint output.** No `| tail`, `| head`, `| grep` on `pytest`, `make lint`, `npm
  test`, `npx tsc` or anything similar — piping hides the failure and forces a re-run to see what
  actually happened. Use pytest's own flags (`--tb=short -q`) to reduce verbosity instead.
- **One test session per checkout at a time**, pytest or vitest. Every pytest session shares this
  checkout's nonce test database and drops its schema at startup, and overlapping vitest runs fail
  on timeouts; either reads as a real failure. When Gate 3 fans out, at most one reviewer runs tests.
```

**Keep the red-check rule.** "A red check has exactly one acceptable response: make it green." Without
it, a model's cheapest move on a failing check is to argue the failure is someone else's.

### Producing review findings

The evidence classes and the irreparable categories are what keep review rounds from growing a PR.
Keep them. Then add what your reviewers keep raising that you have decided is not a finding.
Seclai's:

```markdown
Two recurring kinds are settled as **not findings**: extra SQL per item on a write path (reads
dominate, and embedding dwarfs SQL on writes), and how a heuristic redacts secrets a third party
echoes back or how much error text reaches a model — we redact what we write.
```

Each settled kind ends a whole category of round-trip. Add one when you have answered the same
finding the same way three times.

### Critical areas

This is where the autopilot stops to agree principles with you before any code
([WRITING-PRINCIPLES](WRITING-PRINCIPLES.md)). `pr-review-triage` §6's critical row (money, data
destroyed or exposed, auth, a published contract) routes the same way whether you list it or not. **Name outcomes, not files**: a list of files goes
stale, and the risky change is often in a file you didn't think of.

Seclai routes two things this way: what `pr-review-triage` §6 already calls critical ("money, data
destroyed or exposed, auth, a published contract, anything not repairable from inside the code"),
and its agent runtime's scheduling, completion, failure, retry and screening. Its instruction file
predates this heading; written as a *Critical areas* section, it would read:

```markdown
## Critical areas

A change whose outcome falls in one of these invokes `core-logic-contract` before any code:

- how an agent run or step is scheduled, completed, failed, retried or screened;
- anything that charges credits, writes a usage row, or changes a balance;
- authentication, and what one account can read of another's data;
- the public `/api` contract, which six SDKs generate from.
```

**Too wide, and every change stops for principles.** Too narrow, and money changes go through on
the autopilot's own judgement. Start narrow and add an area the first time a change in it surprises
you in the PR body.

**Requiring requirements approval.** By default you approve principles and answers, and read the
requirements in the PR body before merging. To approve the requirements too before any code, add
this exact sentence to the section:

```markdown
Requirements need my approval before code.
```

That adds a stop per critical change. Worth it while you're learning to trust the principles;
consider removing it once the requirements in your PR bodies keep matching what you'd have written.

### Writing things down

The budgets are numbers on purpose: "be concise" doesn't work, "two lines" does. Seclai's table
(abridged):

| | Budget |
|---|---|
| Comment | 2 lines |
| Docstring | 4 lines |
| Issue | One screen |
| Topic file, per PR | 3 added sentences, review rounds included, without the user's approval. Deletions are free |
| Topic Map entry | Trigger plus one trap |

Change the numbers to suit you. Keep them numbers. `project-review`'s prose angle checks every
added comment and doc sentence against this section and asks what wrong action each prevents; one
that prevents none is deleted.

### Testing strategy

The mutant rule is what makes the *Proof* section in each PR body worth reading: each new test is
run against the nearest wrong versions of the code, and must fail each on an assertion. Keep it.

Add the traps specific to your test setup. Seclai's include:

```markdown
- **Build managers the way the entry point does.** A test of code reached from a system task,
  sweep or webhook monitor passes the same `user_id`/`bypass_account_permissions` as that
  caller — the renewer uses `user_id=None` — or a nested manager that requires a user passes the
  test and fails every production run.
```

### Measure runtime behaviour

The starter is usually enough. Add where your system's live state can be read: Seclai's points to
its own MCP tools for runtime state and to `podman-compose logs` for crashes.

### Topic Map

Optional, and the most valuable section once a codebase is past a few hundred thousand lines.

**Topic files keep later work consistent with the design.** Each one holds an area's principles,
requirements, conventions and decisions, so the next change there, made by a session that never saw
the PRs behind them, follows the same design instead of re-deciding it. Seclai has 46.
Claude Code has no built-in place for this: path-scoped rules in `.claude/rules/` don't load in the
review rounds, which run with `--setting-sources local`, and auto memory stays on one machine and
skips architecture by design.

**The Topic Map is how a session finds them, by progressive discovery.** No session can load 46
topic files, and an instruction file that tried would blow its budget. So the instruction file
carries only a short entry per file, and a session opens the file itself only when its work touches
the paths the entry names. Each entry is a trigger (the paths that mean "read this first") and
**one trap**: the mistake that file exists to prevent, stated as a fact. The trap alone often stops
the worst mistake; the file has the rest. Two of Seclai's (abridged):

```markdown
- **`docs/architecture/credit-deductions.md`** — anything that writes a `Usage` row, deducts or
  sets `SubscriptionPeriod.credits` or `Account.credits`, `record_charge` and the session listeners
  beside it in `services/credits.py`. A charge is deducted **in the root commit that writes it**: a
  `Usage` row written without `record_charge` is never deducted.
- **`docs/architecture/run-endings.md`** — anything that ends a run, moves it between live states,
  writes `agent_runs.status` or `cancelled_at`, cancels a run, or checks whether a run has ended.
  "Ended" has **one owner**: a local status set or a comparison against FAILED alone silently misses
  CANCELLED.
```

A topic file holds what no single module can say: a decision and its reason, a trap, a command, or
the one view of a contract several modules implement between them. It doesn't restate what the code
does. When a Topic Map exists and the principles left questions open, `core-logic-contract` writes
its principles and requirements into one; [WRITING-PRINCIPLES](WRITING-PRINCIPLES.md) quotes the opening of `run-endings.md`.

**Starting from none.** `/topic-backfill` reads the repo's history for where changes went wrong
(fixes, reverts, long review threads, bug issues), proposes topics ranked by that evidence, and
drafts the ones you pick with only what the evidence shows. Expect short first files: a sentence with
no evidence behind it is left out. Treat them as a starting point that needs your opinions. In blind
runs on two repos, cut at a past date and scored against what came after, the files were accurate
but captured few of the rules their maintainers later wrote down, and almost none of the traps:
history shows where a fix landed, rarely the mistake the next person is about to make. The sentences
that did warn were sibling sets ("these sites each do X; a change to one must reach all"), which the
skill now leads with. The rest comes from you: when it asks how you want each area to work and why,
answer at length, and add to the files as decisions are made. Its report is worth reading on its
own: it checks each past fix against the other places with the same pattern, and those runs found
real, unfixed bugs that way. `topic-file-editing` keeps the files true as they grow. Its `check-topic-docs.sh` checks the
markdown links, the Topic Map's coverage, and the backticked file paths and line citations in the
instruction file and topic files; run it in CI, with the settings at the top of the script.

## Review angles

`project-review` always runs four generic angles: **gaps**, **security**, **duplication and
technical debt**, and **prose**. Add your own in `.claude/review-angles.md`;
[`skills/project-review/review-angles.example.md`](../skills/project-review/review-angles.example.md)
is a commented starting point.

- **A `##` heading** adds an angle, run as its own reviewer beside the generic four.
- **A `## Host notes for <generic angle>` heading** adds your repo's specifics to a generic angle.

Seclai's `project-review` runs three angles of its own, written into its copy of the skill. Here
they are abridged and rewritten as angles-file entries. Its surfaces angle, which catches a
capability added to one surface and forgotten on another:

```markdown
## Consistency across surfaces

A capability exists on up to four surfaces: the app UI (`frontend/app/routes/`, whose server
actions call `backend/api/src/api/routers/authenticated/`), the REST API
(`backend/api/src/api/routers/api/`), MCP tools (`backend/api/src/api/routers/mcp_agents.py`), and
documentation. Ask: is what the PR adds or changes on one surface reachable, and does it behave the
same, on the others where it belongs? Do names, validation, defaults and error shapes agree? `/api`
is a frozen contract: a changed response, a new rejection, or a new meaning for a value or omitted
field an existing client sends must sit behind a `Seclai-Version` gate or a recorded decision.
```

Its error-tracker angle, which exists because of one configuration detail nobody remembers:

```markdown
## Failures reaching Sentry

Backend: `init_sentry` runs with `default_integrations=False`, so **`logger.error` or
`logger.exception` alone never reaches Sentry** — a swallowed failure needs
`capture_exception_if_available(tags=...)`. A per-item capture in a loop needs a budget.
Frontend: Sentry is initialised server-side only, so **nothing thrown in the browser reaches
Sentry**. Ask of each new failure path: swallowed, logged only, or captured?
```

And a logging angle: could someone reading only the logs tell which account, run and step failed,
and why?

**A good angle encodes a fact about your system the reviewer can't see from the diff.** "Check error
handling" is not an angle. "`logger.error` alone never reaches Sentry here" is.

## The config file

All keys and defaults are in
[`skills/pr-autopilot/README.md`](../skills/pr-autopilot/README.md#configuration). When you'd change
each:

- **`defaultBranch`**: only if PRs merge into a branch other than the repo's default.
- **`instructionFiles`**: if your instruction file isn't `CLAUDE.md` or `AGENTS.md`. These are the
  only part of your setup appended to the headless reviewers' prompt.
- **`reviewModel`**: the model the review rounds use. Rounds are where the cost is; a cheaper model
  finds less, and the triage then has less to work from.
- **`readyLabel`**: if your repo already has a merge-ready label.
- **`commitStyle`**: describe your commit message style in words; the autopilot follows it.
- **`board`**: see below.
- **`deployment.environment`**: see below.
- **`notify`**: see ONBOARDING step 7.

### Standing answers

`.claude/pr-autopilot-answers.md` is a numbered list of answers you've given more than once. The
autopilot reads it before planning and cites an answer by number instead of asking. Write each as a
rule with its limit, because it is applied without you:

```markdown
1. A refusal that closes a cross-account leak ships on every API version, ungated.
2. The same defect at another site is fixed in the same PR when the same small fix covers it.
```

Add one when you have accepted the same recommendation three times. Correct or delete it the first
time it settles something you would have answered differently.

### A Projects board

Without a board, the in-flight check tells sessions apart by the issue's assignee. That stops a
session from taking an issue someone else holds, but two of your own sessions starting the same issue before either pushes
both see you as the assignee and both go ahead. With a board, the first session moves the issue to
"In progress" as soon as its checks pass, and a later one stops on it. If you run several sessions
in parallel, configure one:

```json
{ "board": { "owner": "your-org-or-user", "number": 1, "field": "Status" } }
```

`gh` needs the `project` scope: `gh auth refresh -s project`. The board can belong to an
organization or a user account. Option names default to `In progress`, `In review` and `Backlog`;
set `board.inProgress` and the others if yours differ.

### Deployment gating

An issue blocked by another (GitHub's blocked-by links) isn't labelled ready until its blockers are
done. Without `deployment.environment`, done means closed by a merged PR. With it, the blocker's
merge commit must also be in that environment's latest successful deployment. Use it when one change
must be live before the next can safely merge. The autopilot waits for that deployment before it
labels the PR, and stops for you when a day has passed without one.

## Thresholds, and the reasoning to keep if you change them

| Threshold | Value | Why |
|---|---|---|
| Review level | high on round one, medium on each later round | A high-effort review keeps finding things in code it already cleared. Review high once, early, then medium on the delta. |
| End of review | a round with no new finding | "No new finding" is a decision you can make; "no findings" isn't. |
| Churn | a fix needing a fix in two consecutive rounds | It means a requirement or the design is unclear. The way out settles that, never a third patch. |
| Repeated churn | from the second time on a change, deleting, reverting and recording a known limit must be weighed | Each further fix is what the next round finds. |
| Gate 3 | a local review before every push | The author never writes the prompt that reviews their own work. |

These live in the skills, not the config. If you change one, change the skill text and keep the
reason: a number with its reason survives the next edit; a number alone gets "improved" away.

## Further reading

- [`HOST-CONTRACT.md`](../skills/autopilot-onboard/HOST-CONTRACT.md): every section, what it must say, and a starter.
- [`RULES-FOR-RULES.md`](../RULES-FOR-RULES.md): why the instruction file is shaped this way.
- [HOW-IT-WORKS](HOW-IT-WORKS.md): the loop, the state files and the safety model.
