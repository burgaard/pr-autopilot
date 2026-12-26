# Example: a real PR from start to label

This is the PR description and part of the decision log from one pr-autopilot run in a private
production service: an MCP server that lets agents read and post to Slack. The issue asked for each
request and its response to be logged without message content or personal data. Logging is one of
the repo's *Critical areas* (the Slack token and message content must never be logged), so the run
took the core-logic path: principles approved first, requirements derived and attacked, then code.

It is reproduced as written, except that the session link at the end was removed and one header's
name was shortened to `X-Slack-User`. Slack ids are the placeholders the tests use. [REVIEWING-THE-PR](REVIEWING-THE-PR.md) says how to read one; this is what
one looks like when the change was hard.

What to notice:

- **The top two sections are where you'd disagree.** *Scope changes* has three lines and *Unexpected
  or controversial* six. Each says whose decision it was, `(you)` or `(autopilot)`, and points to its
  log entry. One `(autopilot)` line narrows a plan you approved (the user id is logged only when the
  shared secret matched). Another reports that `main` already leaked message text through library
  log lines, and that this PR fixes it.
- **The *Proof* table pairs each claim with its tests and the mutants they caught.** "No library line
  carries content" is backed by four tests and seven wrong versions of the code, each caught.
- **It took more than ten local review rounds, and churn ended three times.** Once the autopilot
  ended it itself with a new requirement (entry 10). Twice it stopped for you, because the churn came
  from a rule nobody had stated (what "channel" means; what a review question should ask), which you settled in a word.
  A current run decides those itself and logs them.

## The PR description

### Summary

Each HTTP request is now logged at INFO when it arrives, and again when it ends with its status and duration. The response line is INFO below 400, WARNING for 4xx and ERROR for 5xx. Neither line carries message content or response content, and no argument value except a channel id Slack returned. Goal and Done when: #21.

- `access_log.AccessLog` wraps the whole app, outside the shared-secret gate, and writes to `slack-bot-mcp.access`. Sentry ignores that logger, so its lines are neither events nor breadcrumbs.
- Arrival: `request method=POST path=/mcp rpc=tools/call tool=post_message user=U0123ABCD`. The JSON-RPC method and tool are recorded only on `/mcp` exactly (`/mcp/` is redirected), and only when `_SharedSecretGate.admits` holds: the secret matched, or the gate is off. Other routes log the same pair of lines without them. The `X-Slack-User` id is recorded only when `verified` holds: a configured secret matched. Neither is ever recorded on `/health`.
- Response: `response method=POST path=/mcp rpc=tools/call tool=post_message status=200 duration_ms=41 channel=C0123ABCD outcome=tool_error`.
  - `channel` is logged only as a value Slack returned for it: the conversation id from the lookup (written before any refusal), or a user id `users.info` confirmed. A DM-shaped value Slack never saw gets no `channel`. The value goes to the request scope's `state`, which also feeds Sentry's `slack.channel` tag in place of the `resolved_channel` ContextVar.
  - `outcome` is set for a failed tool call, which is an HTTP 200: `unknown_tool`, `invalid_arguments`, `error` for a bug, and `tool_error` otherwise.
  - A repeated `X-Slack-User` is logged by its last value, the one `tools._connected_user` checks membership for.
- Every value goes through `access_log.value`, which drops non-printable characters, percent-encodes outside `A-Za-z0-9._~/:@-`, and keeps at most 128 characters as rendered. The gate's refusal WARNING uses it too.
- Every `logger.debug` call in `tools.py` is deleted.
- `access_log.quiet_content_loggers` stops library lines that carry content:
  - `slack_sdk` request bodies at DEBUG;
  - `mangum.http`'s raw path at INFO;
  - every `fastmcp.server.server` record except a bug's `Error calling tool`. That one keeps its traceback, with each exception in the chain replaced by `MessageWithheld(<module.qualname>)`;
  - every record the MCP SDK creates, on any logger, such as `Failed to validate request: …` or `Received exception from stream: …`. The log-record factory rewrites its message to its call site, `MCP SDK log at shared/session.py:383`, and replaces each exception with `MessageWithheld`. The SDK interpolates what it rejected into these messages, sometimes before any fixed text.

Fixes #21

### Scope changes

- (you) The arrival line carries no channel, which departs from #21's Done when. The response line carries the resolved id. A channel name is never logged, because a private channel's name can say what it is about. Log entry 6.
- (autopilot) The response line's `outcome` field is not in #21's text. It is added because approved P1 says an outcome the HTTP status does not show gets its own record, and a failed tool call is an HTTP 200. Log entry 18.
- (autopilot) "No line carries content" is checked against the installed fastmcp 3.4.2, mcp 1.27.2, slack-sdk 3.42.0 and mangum 0.19.0. `test_library_is_the_version_its_log_lines_were_checked_at` fails on a bump of any of them until their log lines are re-checked. This narrows "every record the process emits" to those versions. Log entry 10.

### Unexpected or controversial

- (autopilot) The Slack user id is logged only when a configured shared secret matched; with the gate off no line names a user. The plan you approved also logged it when no `HEADER_SECRET` is configured, and #21's Done when names the user id on every `/mcp` arrival. Narrowed because with the gate off nothing vouches for `X-Slack-User`, so the line would name whatever id a caller sent. Log entry 8.
- (you) The connected Slack user id is logged, on verified requests only. This reverses an earlier answer in the request-logging dry run, which recorded it as present or absent only. `.claude/review-angles.md` is narrowed to match. Log entry 3.
- (autopilot) On `main`, message text reaches the logs through library loggers. The MCP SDK's `Failed to validate request` and `Failed to validate notification` WARNINGs (Sentry breadcrumbs), its `Received exception from stream` ERROR for a response with an unknown id (a Sentry event), and FastMCP's `Invalid arguments` WARNING all carry what the caller sent. Fixed here, because #21's Done when says no line carries message text. What is already in CloudWatch and Sentry stays there. Log entries 5 and 18.
- (autopilot) The response line names neither the Slack methods a call made (count and time) nor identifiers such as `ts`, `limit` or an emoji `name`, and an unresolved channel gets no `unresolved` marker. The dry run's Q2(a) and Q4 answers called for these. #21 asks for the command, channel and user id. Log entry 18.
- (autopilot) A refusal's reason (not a member, a DM, no such channel) is not on the response line, only `outcome=tool_error`. Recording it means changes at every raise site, and `main` never logged it. Log entry 11.
- (you) A JSON-RPC error inside a 200, such as bad params or an unknown method, gets no `outcome`, because no tool runs. Approved P1 says an outcome the HTTP status does not show gets its own record. The plan you approved stated this. Both still leave the SDK's WARNING, named by its call site, as a probe posting method `no/such` showed.

### Decisions

**Logging**
- (you) A channel is logged only as a value Slack returned for it, so a DM-shaped id, which the server never looks up, has no `channel` on its response line, whether it is refused or posted to. (entry 13)
- For the same reason, a bug while posting to a DM by id carries no `slack.channel` Sentry tag. (entry 14)
- The arrival line is read from the HTTP body by an outer ASGI wrapper, not a FastMCP middleware. Middleware misses notifications, pings and requests the session rejects. (entry 4)
- The tool outcome comes from an `on_call_tool` middleware, not from parsing the response body. A caller can push an error body past any size cap. (entry 4)
- The MCP SDK's records are rewritten where they are created, by the log-record factory, not by a filter: a logger's filter sees only records created on that logger, and the SDK logs content on its root and named loggers alike. Each keeps only its level and its call site, because a caller's text can come before the SDK's own (`Response ID {id!r} cannot be normalized`); the version pin keeps each line number exact. (entries 18, 19)
- A bug's FastMCP traceback stays in the logs, but its message does not. It is a `MessageWithheld` stand-in, because Rich's handler raises on a `None` exception value, which turned the outcome into `tool_error`. (entry 8)
- A body the MCP SDK cannot parse because it is too deeply nested is answered with a 500 by the SDK itself, on `main` too. Its response line is ERROR. (entry 4)

### Probes

- A tool error is HTTP 200 with `result.isError`. Bad params or an unknown method is HTTP 200 with a JSON-RPC `error`. A malformed body is 400, a batch 400, a missing bearer 401, `GET /mcp` 405 and a notification 202. The probe ran tools/call requests through `build_app` with `TestClient` and printed each status.
- Through Mangum, the body arrives as one `http.request` message, and replaying it to the app works. A ContextVar set inside a tool is not visible to the outer wrapper. The scope's `state` dict is the same object in both. Measured by the plan's attack probes, which ran Lambda v2 events through Mangum.

### Proof

Each test below was run against the listed mutants, and each mutant fails it on an assertion unless marked otherwise.

| Claim | Test | Mutants |
|---|---|---|
| Arrival and response lines for a tool call | `test_tool_call_logs_its_tool_and_user_on_arrival_and_its_status_on_response` | body not replayed (hangs; caught by a 120 s timeout) |
| No text, token, secret or channel name in any record | `test_no_record_carries_the_text_the_token_the_secret_or_a_channel_name` | raw name recorded |
| Resolved id logged, not the name | `test_channel_given_by_name_is_logged_as_the_id_slack_resolved` | given value recorded |
| A refused private channel names its id; a DM-shaped value Slack never saw names none; a confirmed user id is named | `test_private_channel_refusal_logs_the_channel_and_a_tool_error`, `test_dm_shaped_value_slack_never_saw_logs_no_channel`, `test_user_id_slack_confirmed_is_logged_as_the_channel` | no record before the refusal; DM value recorded; every return recorded; user id not recorded |
| Outcomes | `test_rate_limit_result_is_a_tool_error`, `test_bug_in_a_tool_is_an_error`, `test_unknown_tool_and_invalid_arguments_have_their_own_outcomes` | `is_error` ignored; every failure `tool_error`; each new branch dropped |
| The logged user is the one membership is checked for | `test_two_user_headers_log_the_last` | first value taken |
| A body in chunks is read whole and replayed; `tool=` only for `tools/call`; `rpc` and `tool` only on `/mcp` exactly | `test_body_in_two_chunks_logs_its_tool`, `test_name_outside_a_tool_call_is_not_logged_as_a_tool`, `test_tool_call_body_on_another_path_or_a_redirect_logs_no_rpc_or_tool` | first chunk only; any method's `params.name`; any path; trailing slash stripped |
| No user or tool for an unverified caller; level by status | `test_refused_caller_gets_no_user_and_no_tool_and_a_warning`, `test_health_probe_gets_no_user` | verified always true; user read regardless; all INFO |
| 500 when the app raises | `test_app_that_raises_is_logged_as_a_500_error` | status defaults to 200 |
| Unparseable body | `test_body_too_deep_to_parse_logs_no_rpc_fields` | only `ValueError` caught |
| Library lines carry no content | `test_invalid_blocks_and_tool_name_leave_text_out_of_root_and_fastmcp_records`, `test_invalid_notification_leaves_its_text_out_of_every_record`, `test_response_with_an_unknown_id_leaves_its_text_out_of_every_record`, `test_mcp_record_names_its_call_site_and_exception_type_and_others_pass_whole` | `Invalid arguments` kept; the colon cut this replaces; factory not installed; a root filter in place of the factory; origin check dropped; args kept; exception kept |
| A bug's traceback and chain are logged without messages; FastMCP's other lines are dropped | `test_bug_traceback_reaches_stderr_without_its_message`, `test_bug_raised_from_another_logs_both_types_and_neither_message`, `test_a_warning_on_fastmcp_server_server_is_dropped`, `test_refusal_writes_no_fastmcp_error_line` | message kept; chain dropped; short type name; denylist in place of the allowlist; refusal line kept |
| Gate off: tool logged, user not | `test_without_a_configured_secret_the_tool_is_logged_but_not_the_user` | user read on `admits`; rpc read on `verified` |
| Values cannot forge or stretch a line | `test_value_encodes_these_characters_or_drops_them`, `test_value_is_bounded_without_splitting_an_escape` | no encoding; slice after encoding |
| Access lines stay out of Sentry | `test_access_lines_naming_the_user_are_not_in_the_event` | `ignore_logger(ACCESS_LOGGER)` removed |

## From the decision log

The full log has 23 entries, posted as a PR comment. Six are below, each after a note on what it shows.

*Routing.* The run found approved principles from an earlier dry run and used them, saying where the approval is (entry 3 of that run). This run predates per-branch state: a current run never reuses a dry run's decisions, and treats its log as evidence to ask you about, not as your answer.

#### 2. autopilot: route as core logic, with P1–P5 from the dry run as the approved principles

- Body section: Decisions.
- Settles it: CLAUDE.md *Critical areas*, "the token, which is never stored, logged ..."; the dry run's entry 2 routed the same work the same way, and the user approved P1–P5 there (its entry 3).
- Options beaten: plain plan (the dry run's entry 2 beat it: unforeseen content questions would be the autopilot's alone); starting a new principles document (P1–P5 already cover this, approved).
- Leaves undone: nothing.
- Attack: two rounds on Opus 5.5, cold. Both held (a) and quoted the plan stop as the applicable line.
- Rests on: 1.

*A user decision that reverses an earlier one.* The task said "user ID"; an earlier answer said "present or absent only". The log records the reversal and narrows it (verified requests only), and the body lists it under *Unexpected or controversial*.

#### 3. user: log the connected Slack user ID (`X-Slack-User`) on verified requests

- Body section: Unexpected or controversial (departs from the dry run's Q3 answer, "present or absent only").
- Settles it: the user's task today, "command, channel and user ID". Read as the user reversing that earlier answer. The value is logged only when the shared secret was verified (entry 4), and kept out of Sentry by `ignore_logger` (entry 4).
- Leaves undone: `.claude/review-angles.md`'s "a header value" rule is narrowed to credential headers in this PR.
- Attack: two rounds, Opus 5.5, cold. They named the `/health` hole (fixed by entry 4) and a keyed hash as a missing option (beaten by the user's words).

*A churn stop resolved by a requirement.* Three review rounds had each patched the same log filter. A cold analysis showed they were fixing a hypothetical library upgrade, not the issue. The way out was a new requirement, R11, enforced by a test that pins the four library versions the filters were checked against. Note the options beaten, each with its reason.

#### 10. autopilot: churn way out — R11, a log line's content is checked against pinned library versions, and a test pins them

- Body section: Scope changes.
- Settles it: approved Q1(a) ("the principles bind every record the process emits") and P2 ("content is never logged in any form"). Rounds 1–3 each patched FastMCP's log handling, and none stated how far "every record" reaches across library upgrades. New requirement R11: every log line the process can emit at the library versions the filters were checked against carries no content. A test fails when fastmcp, mcp, slack-sdk or mangum is installed at any other version, so a bump re-checks `quiet_content_loggers`. This narrows R5 to those versions.
- Churn analysis (cold subagent, step 6): FastMCP 3.4.2's `fastmcp.server.server` has 15 log sites, and 12 are unreachable in this tool-only server. The rounds were fixing a hypothetical upgrade, not #21. It recommended a version pin and offered a cut.
- Options beaten:
  - (0) Nothing: a bump adding a content-carrying site goes undetected.
  - (B) Cut the stand-in and let bug messages log: `int('SECRET')` and `str(SlackApiError)` carry content (reproduced by the attacker). Data exposure, against P2.
  - (C) A handler-level filter on the whole `fastmcp` tree: `configure_logging` removes and re-adds those handlers, dropping the filter.
  - (D) Split the library-logger fixes out: #21's Done when requires them.
  - Pin in `pyproject.toml` alone: the Containerfile copies `poetry.lock*` with a glob, and a `poetry update` moves it with no failing check.
  - Pinning fastmcp only: `_WithoutRequestContent` rests on mcp's message prefix, and the `slack_sdk` level on its DEBUG-only bodies.
- Leaves undone: the pin test fails on every bump of those four libraries until someone re-checks and updates it. Round 3's non-tool-ERROR finding is unreachable at 3.4.2 and is left.
- Attack: Opus 5.5, cold, with probes. It held (A), widened the pin from fastmcp to the four libraries the filters rest on, showed (B) leaks, (C) loses its filter, and (D) contradicts the Done when. It quoted the *Scope changes* line.
- Rests on: 4, 5, 8, 9.

*A churn stop that needed you.* Two rounds reworded the same prose because nothing defined what the logged `channel` is. The user settled it in one word ("ok" to the proposed rule), and the rule is written by its property, not as a list.

#### 13. user: a channel is logged only as a value Slack returned for it

- Body section: Decisions.
- Settles it: the user's "ok" to the churn stop after round 6. A `_DM_ID`-shaped value, never sent to Slack, gets no `channel` field, whether it is refused or posted to. A user id is logged once `users.info` confirms it. A conversation id is logged once the lookup returns it, before any refusal. The prose states the rule by this property, not as a list of fields.
- Leaves undone: a refused DM, or a post to a DM by id, has no channel on its response line.
- Churn analysis (cold subagent): no requirement defined what `channel` means, so rounds 5 and 6 reworded prose to fit the code, not the code to approved Q4.
- Rests on: 4, 11, 12.

*The check before labelling found a leak on `main`.* Re-reading the body against the code proved a library warning carried message text; the attack then found a second one that reaches Sentry. Both are fixed, at the one place every log record passes. Each rejected option names what it would have missed.

#### 18. autopilot: pre-label body check; MCP SDK records cut by the log-record factory; body refiled (its colon rule superseded by 19)

- Body section: Decisions for the factory; Unexpected or controversial for the leaks on main and the departures from Q2(a), Q4 and P1; Scope changes for `outcome`.
- Settles it: #21's Done when ("no message content"); approved Q1(a) (principles bind every record the process emits); *Stops for the user*: "A proven security, auth or cross-account-data defect is never left … fixed in this PR".
- Found: the step 8 body check proved `Failed to validate notification: … Message was: …` (root WARNING) carries message text. Its attack then proved `Received exception from stream: … result={'text': …}` (ERROR on `mcp.server.lowlevel.server`, a Sentry event) does too. Both are on main. Tests: `test_invalid_notification_leaves_its_text_out_of_every_record`, `test_response_with_an_unknown_id_leaves_its_text_out_of_every_record`.
- Options beaten:
  - Nothing: leaves both leaks.
  - One more prefix on the root filter: misses the named-logger ERROR.
  - The origin rule as a root-logger filter: misses it too (mutant F2 shows it).
  - A filter per mcp logger: one site at a time, the pattern that missed these two.
  - Raising levels or dropping mcp records: loses the cut `Failed to validate request` line the body relies on.
  - The factory is the one place every record passes before any filter, handler or Sentry hook.
- Leaves undone: the SDK's colon-less INFO and DEBUG lines read `Message withheld`. The rule relies on no MCP message putting content before its first colon, which holds for every call site at mcp 1.27.2; the version pin (entry 10) re-opens it on a bump.
- Refiled in the body: the Q2(a)/Q4 detail not logged, the refusal reason (11) and a JSON-RPC error without `outcome` (4) move to Unexpected; `outcome` moves to Scope changes under P1. The check's claim that an unknown method leaves no `Failed to validate request` line was false: a probe posting `no/such` logged it.
- Entry 6's "Body section: Decisions" is corrected here: it is filed under Scope changes, as a departure from Done when. Entry 8's off-mode line is the Summary's `admits`/`verified` bullet.
- Attack: Opus 5.5, cold, with probes. It reproduced the named-logger leak that removed the root-filter option, confirmed a withheld traceback leaks nothing, and agreed with the refiling.
- Rests on: 4, 5, 10, 11.

*The report corrects its own filing.* A line about the user id was filed as the user's decision; it was the autopilot's narrowing of the user's plan, so it moved to *Unexpected or controversial*. Earlier entries are marked where later ones supersede them.

#### 23. autopilot: third pre-label body check; filing corrected

- Body section: Unexpected or controversial for the user id with the gate off; the log for the rest.
- The check found the gate-off user-id line filed as the user's. The approved plan (plan-21.md) set `verified` true "when no `HEADER_SECRET` is configured"; entry 8 narrowed that. It is a departure from the user's plan, so it is now an autopilot line under Unexpected or controversial, citing entry 8, in place of the Scope changes line entry 21 added.
- Entry 4 is marked: its `verified` rule superseded by 8. Entry 8's FastMCP traceback decision is in the body's Decisions, not the log only. Entry 21's test is now `test_tool_call_body_on_another_path_or_a_redirect_logs_no_rpc_or_tool` (entry 22).
- Attack: none separate. The step 8 check is the attack; nothing in the diff changes.
- Rests on: 4, 8, 21, 22.

