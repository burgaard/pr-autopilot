# Example `.claude/review-angles.md`

Copy this to `.claude/review-angles.md` in your repo and replace the paths and questions with your
own. Each `##` heading is one angle `project-review` runs beside its four generic ones; a
`Host notes for <generic angle>` heading adds notes to one of those instead.

## Consistency across surfaces

Paths: the web UI (`web/routes/`), the public REST API (`api/routes/`), the CLI (`cli/`), the
AI assistants that generate or edit its objects (`assistants/`), and documentation (`docs/`).

A capability exists on up to five surfaces. Is what the PR adds or changes on one surface reachable,
and does it behave the same, on the others where it belongs? Do names, validation, defaults and error
shapes agree? If the public API is a versioned contract, a changed response, a new rejection, or a
new meaning for a value or omitted field an existing client sends must sit behind a version gate or a
recorded decision. Does a new architecture doc have its *Topic Map* entry? A customer-facing
changelog written by hand after release must not be in the diff.

## Failures reaching the error tracker

Paths: the whole diff.

Logging an error is not reporting it. Check how your tracker (Sentry or your equivalent) is
initialised: with its default integrations off, `logger.error` or `logger.exception` alone may never
reach it, and a swallowed failure needs an explicit capture call. A per-item capture in a loop needs
a budget, such as a cap per run or one event per key. Errors your before-send hook already collapses
and rate-limits need no bespoke handling. On the frontend, a browser error is invisible if no client
SDK is initialised, and a server-side loader or action error that is caught and only logged is
invisible too. Ask of each new failure path: swallowed, logged only, or captured — and is a per-item
capture unbudgeted?

## Logging for debugging

Paths: the whole diff.

Modules log through a named logger (for example `logging.getLogger(__name__)`). For each new failure
or unusual branch: could someone reading only the logs tell which account, request or job it was,
and why it failed? Is the level right — an expected, handled condition at `warning` or below, a
defect at `error`? Is anything logged that must not be: secrets, tokens, full request bodies, customer
content?

## Host notes for Security

Content from outside the system (webhooks, fetched URLs, uploads) is screened where it enters, in
`src/ingest/screen.py`; a new external entry path that skips it is a finding. Data already inside the
system is clean by design: "it is not re-screened" is not a finding.
