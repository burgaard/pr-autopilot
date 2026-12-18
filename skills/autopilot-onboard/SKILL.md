---
name: autopilot-onboard
description: Set up pr-autopilot in an existing repo, or check one already set up for drift — measure the repo first (languages, CI, lint and test commands, commit style, branch protection and rulesets, labels, boards, the instruction file and its imports, settings, surfaces, the error tracker, rules that conflict with the package), ask only what the code cannot say, draft the host-contract sections, config, review angles and permission guards as one diff for review, apply only what the user approves, and hand over the branch-protection settings and a dry run as the acceptance test. Use when adding pr-autopilot to a repo, or when checking that a repo's setup still matches it.
argument-hint: "[--check]"
disable-model-invocation: true
---

# Onboarding a repo to pr-autopilot

**Nothing is written to the repo, its settings or GitHub before the user approves it**, except what
the gate commands themselves write in step 2, on a clean tree. Never commit or push: the user
commits what this skill applies.

`HOST-CONTRACT.md` beside this file lists the instruction-file headings the skills cite, what each
section requires, and a starter for each. This skill fills those in for one repo.

## 0. Check the install

Stop, and point to the package's `docs/ONBOARDING.md` steps 1 and 2, if any of these fails:

- `.claude/skills/` holds `pr-autopilot`, `pr-review-triage`, `issue-filing`, `issue-scoping`,
  `core-logic-contract` and `project-review`, the scripts in `.claude/skills/pr-autopilot/` are
  executable, and `HOST-CONTRACT.md` is beside this file;
- `gh auth status` succeeds and `origin` is a GitHub remote;
- `git --version` is 2.31 or later, and `jq` and `claude` are on the path.

**With `--check`, or when the repo already has `.claude/pr-autopilot.json` or the contract's headings**,
this is a drift check: run steps 1 and 2, compare against what is set up, and report each difference
as a numbered item. Branch protection is compared against step 5's four settings; every file the
config, the angles file and the instruction file name must still exist. Changes follow steps 3 and 4.

## 1. Inventory

Read the repo; write nothing.

- **Languages and size**: `git ls-files` by extension, with line counts.
- **CI**: the workflows under `.github/workflows/`, and the lint and test commands they run. CI is
  the best evidence of what the gates should be.
- **Candidate gate commands**: from CI, the `Makefile`, `package.json` scripts, `pyproject.toml` and
  the README. For each, read its recipe and **its prerequisites**: a target can start containers,
  reach a database or the network through a prerequisite its body never shows.
- **Commit style**: `git log --oneline -30` on the default branch, for `commitStyle`.
- **The default branch and its protection**: `gh repo view --json defaultBranchRef`. Classic
  protection: `gh api repos/{owner}/{repo}/branches/<default>/protection` (a 404 "Branch not
  protected" means none) — `enforce_admins.enabled` false means admins bypass it. Rulesets: `gh api
  repos/{owner}/{repo}/rules/branches/<default>` for the rules that apply, then `gh api
  repos/{owner}/{repo}/rulesets/<id>` for each ruleset's `bypass_actors`, which the first call does
  not return. Record whether a PR, passing checks and resolved conversations are required, and who
  can bypass.
- **Labels, boards, deployment environments, open issues**: `gh label list`, `gh api
  repos/{owner}/{repo}/environments`, `gh issue list`, and `gh project list --owner <owner>` (it
  needs the `project` scope; if it fails, record that, and ask for `gh auth refresh -s project` only
  if the user wants a board). For each board, list every single-select field with its options (`gh
  project field-list`): the one that tracks work may not be `Status`.
- **Publishing**: the package manifests' publish settings (`"private"` in `package.json`, a
  `[project]` table meant for PyPI, a crate's `publish`), and release workflows. They settle whether
  anything outside the repo consumes it, before anyone is asked.
- **The instruction file**: `CLAUDE.md`, `.claude/CLAUDE.md`, `AGENTS.md`, and every file they import
  with `@path`. The headless review rounds read only the files `instructionFiles` lists, with no
  import expansion, so a section in an imported file is invisible to them unless that file is listed.
  Record the size in characters, any size budget the file states, and for each contract heading:
  present under that exact text, present under another heading, or missing.
- **Instruction files outside the repo**: a `CLAUDE.md` in any directory above the repo root, and
  `~/.claude/CLAUDE.md`. An interactive session here loads them too, so a rule in one can forbid what
  the autopilot does. They are the user's: list their conflicting rules with the repo's, and draft
  any change to them for the user to apply, never in `onboard.diff`.
- **Settings**: `.claude/settings.json` hooks and permissions.
- **Surfaces**: from the directory layout, routers, CLI entry points and docs config: HTTP API, UI,
  CLI, SDK, MCP server, docs site, each with the paths that hold it.
- **The error tracker and logging**: the tracker's initialisation call and its options, and the
  logger setup.
- **Rules that conflict with the package**: an instruction that forbids what `pr-autopilot` does,
  such as "never commit or push" with no exception for it.

## 2. Run the gate commands once

**On a clean tree only**: if `git status --porcelain` shows changes outside `.claude/skills/` (the
install itself, often not yet committed), stop and ask the user to commit or set them aside
themselves, since a formatter would rewrite their work in progress.

Ask before running any command whose recipe or prerequisites reach containers, a database, the
network or a paid service, and say which it reaches. Run each approved command once, in the
foreground, without piping its output, and record its exit code and duration. Run a test command
scoped to one file or directory, as Gate 2 runs it, never the whole suite. Report each file a
command rewrote; never revert it.

A command that fails is a finding for the user, not something to fix here.

## 3. Ask, then draft

**Ask only what the inventory cannot say**, in the formats the contract's *Asking the user* starter
gives. Number every question.

- **As a conversation**, one at a time, each with what the inventory found and a recommendation:
  - the *Never do these* entries beyond the starter's three: what in this repo cannot be rebuilt;
  - the *Critical areas*, named by outcome, drafted from what the inventory found (money, accounts,
    data deletion, scheduling) for the user to correct. Recommend the contract's default, that the
    user approves the principles and the requirements reach them in the PR. Offer *Requirements need
    my approval before code.* as an opt-in with its cost, one more stop per critical change, and
    never recommend it because the areas are critical: every critical area is;
  - whether a surface is a public contract that clients depend on;
  - how to resolve each conflicting rule. Never resolve one by deleting the user's rule.
- **As multiple choice**: the notifier backend, and whether to use a board. The notifier goes in
  the user's own `~/.claude/pr-autopilot.json` (merged, never replaced), which wins over the repo's
  file for `notify`; it goes in the repo's file only when the user says every developer shares it.

Never ask for a webhook URL or any other secret. Give the user the exact JSON to add to their own
`~/.claude/settings.json` (`skills/pr-autopilot/README.md`, *Slack notifications*), unless the
variable is already set: test only that it is non-empty, never print it.

**Then draft, as files in `<git-common-dir>/pr-autopilot/onboard/`** (from `git rev-parse
--git-common-dir`, outside the working tree), with one `onboard.diff` against the repo:

1. **The instruction file, merged, never replaced.** For each contract heading:
   - present: add only what the contract requires and the section lacks;
   - its content under another heading: propose renaming that heading only when it maps to one
     contract heading and nothing links to or cites it (grep the repo for its text and anchor);
     otherwise add the contract heading with the required content;
   - missing: adapt the starter, with the gate commands from step 2 and the answers from this step,
     and drop any starter sentence the file would make false (the *Never* starter's "Nothing else in
     this file is marked this way", in a file that marks other rules).

   Each command step 2 asked about, or found that reaches containers, a network or a paid service,
   gets one line beside the gates saying to ask before running it and why, unless a *Never* entry
   already covers it.

   The user's existing rules stay word for word, except where a conflict was resolved. Leave out the
   *Topic Map* unless the repo already keeps architecture notes, in which case map those; without
   them, the handover names `/topic-backfill` as the next step once the setup is merged.
2. **`.claude/pr-autopilot.json`**, with only the keys that differ from the defaults:
   `instructionFiles` listing every file that holds a contract section, `commitStyle` from the log,
   and the board answer; the notifier answer only when the user said every developer shares it.
   Otherwise the notifier is drafted as its own item: the `notify` object merged into the user's
   `~/.claude/pr-autopilot.json`.
3. **`.claude/review-angles.md`**, from `review-angles.example.md` in `project-review`, with the
   surfaces, error tracker and logging setup the inventory found. An angle encodes a fact the
   reviewer cannot see from the diff; drop one that would only say "check X".
4. **Permission guards in `.claude/settings.json`**, adding only the rules it lacks: deny `gh pr
   merge`, force pushes and `git stash`; ask for `git checkout`, `git restore`, `git reset` and `git
   clean`. ONBOARDING step 5 has the rules. They match a command's prefix, so a flag after the
   arguments (`git push origin main --force`), an option before the subcommand (`git -C . push`,
   `gh -R <repo> pr merge`), and a merge through `gh api`, REST or GraphQL, get past them. Branch
   protection is the backstop; say so.

**Before presenting, have the prose drafted for the instruction file and the angles file read
cold**: a subagent gets the drafts and the contract's *Writing things down* starter, and is asked
which sentences state what is true only today, list a set member by member, or claim more than the
code shows. Present what it changed.

## 4. Present, then apply what is approved

Present a numbered list: one item per file, plus the ready label if `gh label list` lacks it, with
the path of `onboard.diff`. Say for each what it changes and why, and report the instruction file's
size in characters before and after, against its stated budget. With no budget, say so, with the
host's warning threshold (40,000 characters in Claude Code with a 200K context window): a longer
file is followed less reliably.

Apply only the items the user approves, as approved: an item they edited is applied as edited. Run
`gh label create` only when approved. Leave everything uncommitted.

## 5. Hand over

**Branch protection is the user's to change.** List what step 1 found missing and give the settings
path for each: a required PR, required checks, required conversation resolution, and no bypassing
(classic: "Do not allow bypassing the above settings"; a ruleset: an empty bypass list). Without
conversation resolution, nothing stops a merge before the user has read the threads the autopilot
leaves open; with bypassing allowed, none of it applies to an admin.

Also report what step 1 found that changes how a merge goes:
- **Required approvals.** The autopilot opens the PR as the user, and GitHub does not let an author
  approve their own PR. So every autopilot PR then waits for someone else. With no bypass left
  either, the user cannot merge one alone. Ask who approves, or whether to set the count to 0.
- **Automated reviewers**, such as a ruleset's `copilot_code_review` rule or a review bot. Their
  comments are threads the autopilot triages like any other, and with conversation resolution
  required, each must be resolved before a merge.

**Then the acceptance test, a dry run.** A dry run works in a new worktree from `origin/<default>`,
so it sees the setup only once that is merged, and settings load when a session starts. Hand over:

1. commit the applied files on a branch, open a PR and merge it;
2. start a new Claude Code session in the repo;
3. run `/pr-autopilot --dry-run <issue or task>`, preferring a small open issue whose body states a goal this repo's code can meet, else a small
   task you propose; propose one per
   route when *Critical areas* is not empty, an ordinary one and a critical one;
4. check that the gates ran the commands from step 2, the route matched expectations (a change in a
   critical area stops with a principles document), and the PR body reads well.

End with what was applied, what was declined, and the branch-protection items still open; with no
topic files, name `/topic-backfill` as the next step once the setup is merged.
