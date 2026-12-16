# Worked example: a batch import's partial failure

An invented construct, cut down to show the shape of each stage. A batch import takes an uploaded
file of rows, imports each row as a record, and reports the batch's result. Review found three sites
that each decide "is the batch done" differently, and a fourth that retries a whole batch when one
row fails. That is a class, so the work starts here.

## Principles (§1, agreed before anything else)

- **P1. A row is the unit of work.** Each row is imported, failed or skipped on its own; no row's
  outcome depends on another row's. *Implies:* a retry targets rows, never the batch.
- **P2. A batch is finished exactly when every row has settled.** Nothing else decides it.
  *Implies:* one owner computes "finished", and every reader asks it.
- **P3. An import runs as if it were the first attempt.** A retried row produces the same record it
  would have the first time, and never a second one.
- **P4. What the user is told is what happened.** The batch's reported result is derived from its
  rows' outcomes, never stored separately.

## Requirements (§2, each from a named principle)

**Finishing and output**
- **R1 (P2).** A batch reports finished only once every row is imported, failed or skipped.
- **R2 (P4).** The result shows the count of each row outcome, and those counts sum to the rows in
  the file.

**Failure and retry**
- **R3 (P1).** A failed row does not stop the rows after it.
- **R4 (P1, P3).** Retrying a batch re-runs only its failed rows; an imported row is never imported
  twice.

**Gaps (working document only, never the contract):** the upload page marks a batch finished when
its last row *starts*; the retry button re-imports every row.

## Open question (§3, discussed in the document, not picked from a menu)

**What does the user see when every row fails?**
- *Tension:* P4 says report what happened ("0 imported, 40 failed"); but a batch where nothing
  succeeded reads as a success with a long footnote, and P1 alone says nothing about the batch.
- *Customer:* a green "finished" badge on a batch that imported nothing. *Code:* a fourth row
  outcome, or a batch-level status derived from the counts.
- *Evidence:* 0.4% of batches in the last 90 days had no imported row (query run by the user).
- *View:* derive a batch-level "failed" from the counts (no new stored state), so P4 still holds.

> Agreed, but call it "nothing imported", not "failed": a retry may still fix it. — user

*Outcome, recorded as a requirement:* **R5 (P4).** A batch with no imported row reports "nothing
imported", derived from its row counts.

## Design (§4)

**Facts with one owner:** *is the batch finished* (P2); *what is the batch's result* (P4); *may this
row be imported* (P3).

- **Design A:** a `batch_progress` view over row outcomes that every reader queries.
- **Design B:** the row worker updates a counter on the batch in the same transaction that settles
  the row; readers read the counter.

Recommendation: A. Under B, two writers (the worker and the retry) maintain one fact, and a crash
between them leaves the counter wrong forever. A derives every fact once, at the cost of a query per
read, which is measured at 3 ms for the largest batch.

**Compatibility (§5):** a count of batches now marked finished with an unsettled row decides whether
a backfill is needed; the user's query returned 12, so the migration recomputes them.
