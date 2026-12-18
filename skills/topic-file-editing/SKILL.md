---
name: topic-file-editing
description: Cut or rewrite a topic file (an architecture note the instruction file's Topic Map routes to) so it holds only decisions, traps, commands and cross-module views, without turning true sentences false or losing a trap — and verify the result with independent loss and truth checks against the code. Use when rewriting, condensing or restructuring a topic file, when removing a section other files cite, or when a topic file has grown a second copy of itself.
---

# Editing a topic file

§1 says what a topic file holds, and the instruction file's *Writing things down* section
(`autopilot-onboard/HOST-CONTRACT.md`) how its prose is written; this is how to get an existing one
there. Existing prose can be **false before
anyone touches it**, and **condensing can make a true sentence false**, so every step checks against
the code.

## 1. What stays, what goes

| Content | Ruling |
|---|---|
| A choice and its reason; a rejected alternative; why the obvious approach is wrong | Keep |
| An invariant no single function states; a single-owner statement; "change X, change Y with it"; a vendor's behaviour | Keep |
| The one view of a contract several modules implement between them | Keep, minus values the code owns — defaults, model ids, constants |
| An accepted gap or residual | Keep as a decision with its reason; no status words |
| A measurement of something outside the repo | Keep with its date; the probe or query that produced it is a command |
| One module's fields, columns, enum values, endpoints, tools, routes, env defaults, key files, flow | Cut |
| A set listed member by member | Name its property, or the test that owns the list |
| Anything the file already says | Say it once; a later section points back |
| Console setup, operator procedure | Move to the runbook or development doc that owns it; leave a pointer |
| Deploy and backfill notes, phase labels, open-issue status | Cut |

A sentence that supports another section's argument is not a duplicate. Leave it.

## 2. Editing

- **Keep a surviving sentence's words.** Lift it out of the walkthrough whole. A paraphrase drops the
  qualifier that made it true: "both run past the cap" was true only "where no legal cut exists".
- **A table row or list item you cut may be the only statement of an exception.** Before cutting
  one, check whether a sentence you are keeping is unconditional without it.
- **Check each sentence you keep against the code it names**, and each symbol with a search. One
  that is wrong is deleted or narrowed to what the code does — never reworded into a new claim.
- **Add nothing.** No new reason, consequence or summary sentence. If a kept decision has no stated
  reason, it keeps none.
- **Headings that anything cites keep their text.** Search the repo for the file's name first: code
  comments, skills, docs, the instruction file, other topic files and config can all cite sections,
  and no check resolves a `§ Name` reference. If a cited heading must go, re-point every reference in the
  same change.
- **Content that belongs to another topic file** is moved there only when that file is also in the
  change; otherwise leave it and say so.

## 3. Verify, independently

Delegate both checks to agents that get the artifacts and none of your reasoning. Each reads the
code; neither edits.

- **Loss**: the previous version (`git show HEAD:<path>`) and the new one. *List every decision,
  trap or command in the old file that is not in the new file or another topic file. Separately list
  every statement whose meaning changed: a dropped qualifier, a narrower claim made general.* Tell it
  what was cut on purpose (§1) so it does not report that.
- **Truth**: the new file and the repo. *Does every named symbol exist where the doc says; is each
  sentence asserting a fact true of the code today; does every section reference into and out of the
  file resolve.*

A third check, *label every paragraph decision, trap, command, cross-module view or none*, is
advisory. It finds leftover restatement and cannot find a false sentence.

Fix by deleting or narrowing. Then run **Truth again on the sentences the fix changed**. Stop when a
round returns nothing false.

## 4. Report

- Size before and after.
- **Statements the old file made that the code contradicts**, each with the symbol. Where the code
  rather than the doc looks wrong, say that and change no code.
- What moved, and where. Losses left unrestored, and why.
- Which sentences, if any, changed after the last truth pass.

Then run `check-topic-docs.sh` beside this file, with `TOPIC_DIR` and `INSTRUCTION_FILE` set when the
repo's differ from its defaults, and the gates in the instruction file.
