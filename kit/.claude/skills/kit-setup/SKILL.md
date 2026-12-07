---
name: kit-setup
description: >-
  Interview the user to set up or change this kit for their team: Team settings in CLAUDE.md (languages, computers, git or lettered versions, data rules and the data agreement, folders, deliverables, kit maintainer), which optional skill packs to keep, extra folders of originals to protect, and how to choose a permission mode. Use when the user types /kit-setup, asks to set up, configure or customize the kit, or says yes to the setup offer. Proposes every edit first and changes nothing without approval.
license: MIT
---

# Kit setup

**This skill depends on the user's answers. Ask each round and wait for the answer. Do not fill in answers
yourself.** If the user does not know, or says "skip", keep the current value and move on. Why: every setting
here is the team's decision, and a guessed answer looks exactly like a real one.

The skill walks the user through these steps:

1. a short interview of ten rounds, about ten minutes
2. one proposal that shows every edit at once, with nothing changed until the user approves
3. the answers written into the few files listed below
4. a harmless test that shows the kit's protections working
5. a plain summary of what is enforced and what is only an instruction

It can be run again at any time. On later runs, the current values are the defaults.

## Boundaries (read before starting)

- **Only the kit folder, and only these files:**
  - `CLAUDE.md`: the Team settings block
  - `CLAUDE.local.md`: this computer's program paths, under "This computer's programs" (created if missing)
  - `.claude/skills/coding-standards/SKILL.md`: one bullet under "Team choices", for team-wide choices only
  - `.claude/hooks/protected-paths.txt` and `.claude/settings.json`: only for extra protected folders and the
    optional push checkpoint
  - when the user parks a skill pack: the skill folders themselves, the "Which skill for what" table in
    `research-orchestrator`, and the "Remove what you do not use" table in `DAAF_LITE_README.md`. Edit that
    last table only if `DAAF_LITE_README.md` is in the kit folder; a repository that added the kit may not have
    copied it.

  Nothing else is written, apart from the self-test's `kit_selftest` folder, which test 2 deletes. No memory, no
  notes, no files outside the kit folder.
- **Never** edit the integrity rules in `CLAUDE.md`. Never remove or loosen a permission rule or a guard. Never
  write `defaultMode`, `disableAutoMode` or `autoMode` into any settings file. Never touch `~/.claude/`.
- **If the user asks to loosen a protection** (for example "stop asking before deletes"), explain what the
  protection prevents and what would be lost. Point to "Making it yours" in `DAAF_LITE_README.md` and to
  `.claude/hooks/README.md`, where a team can change it on purpose. Do not make that change inside this skill.
- **Wrong folder.** Stop if `CLAUDE.md` is not at the top of the folder open in the Code tab, or if
  `.claude/skills/kit-setup/` is missing there. Say the user has probably opened a folder above or below the
  kit, and ask them to open the kit folder itself in a new session.
- **Declined prompts.** If the user declines a permission prompt, or the kit refuses a command, accept it and
  ask how to proceed. Never try another spelling, tool or route to the same action (`CLAUDE.md`, "A note on
  these rules").

## The "Set up" line

The Team settings block in `CLAUDE.md` starts with this line, exactly, in a fresh kit:

```markdown
- **Set up:** not yet. Type /kit-setup to fill in this block with a short interview, or edit it by hand.
```

When the edits are applied, replace only the words `not yet` with `set up YYYY-MM-DD with /kit-setup` (today's
date), and keep the rest of the line. On a re-run, replace the old date. `CLAUDE.md` tells Claude to offer this
skill once per session while the line says "not yet". After setup, that offer stops.

## Plain words throughout

Assume the user is new to Claude Code, and possibly to git, the PATH and environment variables. This is often
their first session with the kit, and the "Explaining code and tools" setting has not been chosen yet. Read
`references/glossary.md` before step 1. Explain every term the first time it comes up, in one plain sentence
from the glossary, and say why it matters for the question at hand. Never assume a term is known because a
question uses it. If the user says they are comfortable with these terms, explain less. Still define the kit's
own words (ask rule, guard, protected folder, parking). Why: an answer given without understanding the
question is a guess that looks like a decision.

## Step 1: Say what will happen

Before any question, tell the user, in words close to these: "This takes ten short rounds of questions, about
ten minutes. First I'll check a few facts about this computer, with commands that only look and change nothing.
Then I'll ask one question at a time and show you every change I'd make. I'll change nothing until you say yes.
A few of the files I'd change are protected, so Claude Code will show you a permission prompt for each. That's
a box asking Yes or No. I'll explain each term as it comes up; tell me whenever a word is unfamiliar. If you
already use git and a terminal, say so, and I'll keep explanations short."
If the user wants to stop at any point, stop. Nothing has been written until the proposal is approved.

## Step 2: Read the current state (read-only)

1. Read `CLAUDE.md` (the Team settings block), `.claude/settings.json` (the `permissions` lists),
   `.claude/hooks/protected-paths.txt`, the "Program paths and environments" bullet in
   `.claude/skills/coding-standards/SKILL.md`, and `CLAUDE.local.md` if it exists. List the folders in
   `.claude/skills/` and, if it exists, `_parked_skills/`.
2. Gather facts with the read-only commands in `references/interview.md` ("Round 0: facts about this
   computer"):
   - which shell tools you have (the PowerShell tool means Windows; Bash alone means macOS)
   - whether git, R and Python are installed
   - whether Stata, SAS or SPSS sit in their usual folders

   In Manual mode each command asks first, so say what each is for.
3. Report what you found in a few lines, including what was not found. Say that a program you did not find may
   simply be installed somewhere unusual.
4. The user may say they have another kit folder whose settings they want to reuse, such as a colleague's or an
   older copy. It is outside this folder, so ask before reading it. Then read its Team settings and
   `protected-paths.txt`, and use those values as the defaults for the interview.

## Step 3: The interview

Ask the rounds in this order, **one round per message**, and wait for each answer. The wording, the choices,
the defaults and the exact text each answer writes are in `references/interview.md`. Where the
`AskUserQuestion` tool is available, use it for the multiple-choice rounds. Otherwise ask in plain text and list
the choices. Always show the default (on a re-run, the current value) and accept "keep it".

| Round | Topic | What it can change |
|---|---|---|
| 1 | Data agreement (asked first because it is a precondition) | Team settings "Data rules" (a) |
| 2 | Disclosure: minimum cell size, rounding, percentiles | "Data rules" (b) to (d) |
| 3 | Languages, most used first | "Languages, most used first" |
| 4 | Computers: Windows, Mac or both | "Computers and shell" |
| 5 | Lettered versions or git; if git, commit-asking and a push checkpoint | "Version control" and its sub-bullet; two ask rules in `.claude/settings.json` |
| 6 | Project folder layout; extra folders of originals to protect | "Project folders"; `protected-paths.txt` and one ask rule per folder |
| 7 | Deliverables, kit maintainer, how much to explain code and tools | "Deliverable formats", "Kit maintainer", "Explaining code and tools" |
| 8 | Optional packs: the R pack and `grant-prospecting` | Parks or restores skill folders (see "Parking a pack") |
| 9 | Program paths and environments | This computer's paths in `CLAUDE.local.md`; team-wide choices in the `coding-standards` "Team choices" bullet |
| 10 | Permission mode (advice only; nothing is written) | Nothing: a project cannot set the mode |

Keep the interview moving. If round 1's answer is "public or non-sensitive data only", say that round 2's
defaults are fine for that, and offer to skip it. If the user gives several answers at once, confirm them back
in one line each and move on.

## Step 4: The proposal

After round 10, show **one list of every change**, file by file. For each file, give the lines as they are now
and as they would be, and one sentence on what the change does. Use the exact forms in `references/interview.md`
("Writing the answers (exact forms)"). Also list what will **not** change, for example "Explaining code and
tools: keeping the default". End with: "You can say yes, change something, or cancel. Shall I make these
changes?" Wait. On "change X", revise the list and show it again. On "cancel", write nothing and say so.

## Step 5: Apply the edits

Apply them only after the user says yes, in this order. Use **one Edit per file**, so that each protected file
asks only once:

1. `CLAUDE.md`: replace the whole Team settings block in a single Edit, including the new "Set up" line. The
   block runs from `## Team settings` up to, not including, the paragraph beginning
   **If "Set up" says "not yet"**. The `Edit(/CLAUDE.md)` ask rule makes this prompt, even in Auto mode.
2. `CLAUDE.local.md`: this computer's program paths, under its "This computer's programs" heading. Create the
   file if it is missing. If it exists, replace only that section, and leave anything else the user wrote.
   Then `.claude/skills/coding-standards/SKILL.md`: the "Program paths and environments" bullet, only if the
   user gave a team-wide choice.
3. `.claude/hooks/protected-paths.txt`: append one line per extra protected folder. This asks, through the
   `Edit(/.claude/hooks/**)` rule.
4. `.claude/settings.json`: add the new entries at the end of `permissions.ask` in a single Edit, keeping every
   existing entry. This asks, through the `Edit(/.claude/settings.json)` rule. Then check that the file still
   parses, with the read-only command in `references/interview.md` ("Checking settings.json"). If it does not
   parse, put back the exact "before" text from the proposal at once and tell the user.
5. Parking or restoring packs, last (next section).

If an Edit fails because the text has changed since you read it (someone edited the file by hand), read the
file again. Show the user the difference, and ask before trying again. When everything is done, say, in words
close to these: "The changes to `.claude/settings.json` and `protected-paths.txt` already apply in this session.
Your Team settings in `CLAUDE.md` and your program paths in `CLAUDE.local.md` take effect when you start a new
session."

### Parking a pack

Parking moves a skill folder from `.claude/skills/<name>/` to `_parked_skills/<name>/` in the kit folder, where
Claude Code does not load it. Nothing is deleted. The R pack is the folders `tidyverse`, `ggplot2`, `fixest`,
`r-stats` and `tidymodels`. `grant-prospecting` is parked on its own.

1. Check that `_parked_skills/<name>` does not exist yet. If it does, stop and ask, because a folder moved onto
   an existing one would land inside it.
2. Move each folder with the shell commands in `references/interview.md` ("Moving skill folders"). Claude Code
   treats moving a folder out of `.claude/` as a protected-path write. It asks in Manual mode, and in Auto mode
   Claude Code's classifier reviews it. Say so beforehand.
3. In `research-orchestrator`'s "Which skill for what" table, mark each parked skill "(parked; move the folder
   back to `.claude/skills/` to restore)" in place of "(removable)". If `DAAF_LITE_README.md` is in the kit
   folder, add "Parked by `/kit-setup` on YYYY-MM-DD, in `_parked_skills/`." to that row of its "Remove what
   you do not use" table. If it is not, skip this edit and say so in the proposal.
4. Restoring is the same in reverse: move the folder back, then put "(removable)" back and remove the
   `DAAF_LITE_README.md` note, if there is one. Skills reload by themselves, so `/skills` (or asking what skills
   are available) shows the change without a restart.

## Step 6: The guard self-test

Offer it after the edits, in words close to these: "I can run a two-minute test that shows the kit's
protections working. It creates one small test folder and tries one write there that Claude Code should stop to
ask you about. Then it deletes the folder and tries one harmless command that the kit should refuse. Would you
like to run it?"
On a computer an IT department manages, especially a Windows work laptop, recommend the test. An
organization's settings or a locked-down PowerShell can switch the protections off without any notice, and this
test is how to find out. It stays optional. Run it only with a yes, exactly as `references/self-test.md`
describes:

- Say beforehand what each test should do, and that a refusal is the right result.
- Never retry a refused or declined command.
- Report what happened.

The optional fourth test (the full guard test battery) is for the kit maintainer. If the user asks only for the
self-test (for example after hand-editing `.claude/settings.json`), run this step alone.

## Step 7: The closing summary

End with one message, built from `references/self-test.md` ("The closing summary"):

1. What changed, by file (or "nothing changed").
2. The two short lists, **enforced** and **instructions only**, adjusted for this team's answers (or the
   short form in `references/self-test.md`, for a user who asked for short explanations). For example,
   the push checkpoint and any extra protected folders appear under enforced. Include the pointer to the full
   list in `.claude/hooks/README.md`.
3. The permission mode advice in one line.
4. If round 6 mapped another folder layout: the follow-up edits for it, listed for the user. They are
   `research/README.md` (if the kit folder has it), `gitignore.example` or the team's `.gitignore`, and the
   skeleton command in
   `research-orchestrator` "File management". `/workflow-extension` can make them; this skill does not.
5. The next steps: start a new session, so the new Team settings load, then start a first project with
   `research-orchestrator`. Then make the one offer to teach Claude the team's most-used dataset, tools and
   method with `skill-authoring` (`references/self-test.md` has the wording).

## Reference files

| File | Read when |
|------|-----------|
| `references/glossary.md` | Before step 1, and whenever a term may be unfamiliar: one plain definition for each computing, git, Claude Code and kit term (`CLAUDE.md` points every session here too) |
| `references/interview.md` | Before round 0: the fact-finding commands, every question's wording, choices and defaults, the exact text each answer writes, the settings check and the folder moves |
| `references/self-test.md` | Before step 6: the test commands for each computer, how to read each result, and the closing summary's lists |

## About this skill
- Source: new for daaf-lite-starter-kit (the setup step); the Team settings it fills in come from daaf-copilot-lite, which was adapted from DAAF (Data Analyst Augmentation Framework), commit 99ac264 (2026-11-03).
- Last updated: 2026-12-07. Written against: Claude Code 2.1.316 or later in the Claude Desktop app's Code tab (documentation retrieved 2026-11-17 and 2026-11-25).
- Owner: <team to assign>. Boundaries: changing the kit beyond these settings (new rules, skills, agents or hooks) is `workflow-extension`; the project folder and the working method are `research-orchestrator`; run commands and program paths in use are `coding-standards`.
- Content beyond this skill is general model knowledge. Say so, and offer to check against the installed version's documentation.
