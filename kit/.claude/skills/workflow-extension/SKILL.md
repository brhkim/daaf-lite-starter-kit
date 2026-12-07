---
name: workflow-extension
description: >-
  Changes how Claude works for the team. Turns requests such as "I want Claude to always, never, or help me
  do X", "can we automate X", "make a skill, agent or hook for X", or a repeated annoyance into the right
  change: restates the need, interviews the user, checks what the kit already has, picks the least powerful
  mechanism that works (a CLAUDE.md or Team settings line, a path-scoped rule, a script, a skill, an agent,
  a permission rule or protected folder, or, rarely, a hook), proposes it for approval, routes the build, tests it and records the decision. Use
  before building any such change. Not for one-off tasks. Once a skill or an agent is chosen, use
  skill-authoring or agent-authoring; a script follows coding-standards.
license: MIT
---

# Workflow extension

This skill is the front door for changing how Claude works for the team. A user says "I want help doing X",
and this skill makes sure the team builds the right thing, once. It:

- understands the need before choosing a mechanism
- checks what already exists
- picks the lightest mechanism that will work
- writes a short proposal the user approves
- routes the build to the skill that knows how
- tests it on real work
- records the decision, so the next person knows why it is there

The people asking are analysts, not framework engineers. Explain each choice in plain words, keep the process
proportionate to the request, and stop at the checkpoints below so the user decides what changes.

## 1. When to use this skill

| Situation | Use this skill? |
|-----------|-----------------|
| "I want Claude to always / never / help me do X" | Yes |
| "Can we automate X?" or "every time I do X, I also have to do Y" | Yes |
| "Make a skill / an agent / a hook / a rule for X" | Yes: the user may have named the right mechanism, or not; check first |
| The same friction keeps coming up across sessions | Yes: offer it, do not impose it |
| A one-off task ("rename these columns today") | No: just do it |
| A skill is already agreed and needs writing | No: load `skill-authoring` |
| An agent is already agreed and needs writing | No: load `agent-authoring` |
| A script needs writing for the current analysis | No: follow `coding-standards` and `research-orchestrator` |

## 2. Principles

These come from DAAF's framework-development practice, cut down for a small team:

- **Understand the need before choosing a mechanism.** "Make me a hook" is often a request for a one-line
  rule; "it keeps getting this wrong" is often a missing skill. Why: the mechanism follows from the need,
  not from the words the user happened to use.
- **Inventory before building.** Most needs are partly met by something the kit already has. Why: a second
  skill that overlaps the first makes Claude pick between them unpredictably.
- **Least powerful mechanism that works.** Each step up the table in section 5 costs more context, plan
  usage, testing or maintenance. Why: a lighter change is cheaper to run, easier to review and easier to undo.
- **Every change has a ripple.** A new skill or agent appears in tables, counts and neighbors' boundaries
  elsewhere in the kit. Why: a kit that contradicts itself confuses Claude and users alike.
- **Draft, review, approve, then install.** Shared files change only after the user has seen the exact
  change. Why: without git (the kit's default), a bad edit to a shared file may have no automatic undo.
- **Test on real work, then record the decision.** Why: a change that was never tried on a real task is a
  guess, and an unrecorded decision gets re-argued or silently undone.

## 3. Where the work lives

Changing the kit is a project like any other, so it gets a project folder (Team settings in `CLAUDE.md`;
default `research/YYYY-MM-DD_Topic/`) inside the kit folder:

```
research/YYYY-MM-DD_Extension_<Name>/
├── SESSION_NOTES.md        # decisions, status, handoff (template in research-orchestrator)
├── PROPOSAL_a.md           # the proposal; a revision becomes PROPOSAL_b.md
├── inputs/                 # copies of examples the user hands over, and before-copies of shared files
├── scripts/                # test helpers, if any (a script several projects reuse goes in the kit's tools/)
└── reviews/                # test notes or agent reports, if any
```

Create it only when the first file is written (usually the proposal). Create the project folder with its
whole skeleton (`research-orchestrator`, if installed). A skill or agent is still written to its real home under
`.claude/`, and a reusable script to `tools/` (see `tools/README.md`). The project folder holds the proposal,
the notes, the before-copies and the test evidence.

**Shared files are proposed, never edited directly.** The shared files are:

- `CLAUDE.md`
- `.claude/rules/`, `.claude/skills/` (existing skills) and `.claude/agents/`
- `.claude/settings.json` and `.claude/hooks/` (including `protected-paths.txt`)
- `tools/`

Show the user any change to them first, as a proposed change: the exact lines removed and added, with a
sentence on why. Apply it only after the user explicitly approves that change. Changes to the kit's rules,
skills and `tools/` are also for the kit maintainer (named in Team settings in `CLAUDE.md`) to approve. When
that is someone other than the user, the user checks with them first.

Before applying a change, save a copy of the current file in the project's `inputs/` folder with a shell copy
(`Copy-Item`, or `cp` on a Mac), so the change can be undone without git. For example:
`inputs/CLAUDE_before_2026-11-05.md`. A shell copy of a new file there raises no kit prompt. Writing it with
Claude's file tools would ask, because `inputs/` is protected. If Team settings say git and the file is
committed, the commit already keeps the old version, and a before-copy is unnecessary. Ask the user before
committing, and never push unless asked.

## 4. The flow

Eight steps. Small requests move through them in a few messages; the checkpoints are what matter.

**Fast path.** Use it if the change is one line in `CLAUDE.md`, one Team settings line, or one filled-in team
blank in a skill. (`/kit-setup` handles Team settings, optional packs and extra protected folders in one go.)
Restate the need and show the exact edit in one message. On approval, save the before-copy, apply the edit,
and note the change. Small changes share one standing folder, `research/_kit_changes/`, instead of a new
project each. It holds only `inputs/`, for the before-copies, and `SESSION_NOTES.md`, with one dated line per
change. Create it the first time it is needed. The fast path needs no interview and no proposal file. Use the
full flow for anything larger.

### Step 1: Restate the need

Read anything the user pointed to first. Then restate the need in one sentence that names the trigger and
the outcome, not a mechanism: "Whenever a script writes an Excel table, you want it checked
against the script's own output before you use it. Is that right?"

> **Checkpoint 1 — the need is right.** Wait for the user to confirm or correct the sentence before asking
> anything else.

### Step 2: A short interview

Ask only the questions whose answers could change the mechanism or the design, a few at a time. Rough notes,
bullet points and dictated answers are all fine, and not everything needs an answer at once. The core
questions:

1. **Trigger.** When should this happen? What would you actually type or be doing at that moment?
2. **Inputs.** What does it start from: which files, folders, outputs or documents?
3. **Output.** What should it produce, and for whom: a check result, a file, a rule Claude follows?
4. **Frequency and users.** How often does this come up, and who on the team will use it?
5. **Same every time, or judgment?** Would two careful people do it identically, or does it depend on the
   situation?
6. **What good looks like.** How would you check the result? What would make you send it back?
7. **Gotchas.** What goes wrong, what does a new person get wrong, which failure cases have you seen?
8. **Constraints.** Sensitive data, the languages involved, Windows and Mac, cost in plan usage, who must
   approve. Team settings in `CLAUDE.md` list the team's languages.
9. **Out of scope.** When should this *not* apply?

The full question bank, organized the way the Skills Brainstorming Worksheet organizes it, is in
`references/interview-and-proposal.md`. Never ask the user to paste person-level records, text about
identifiable people, or any other non-public text about people, even de-identified. Ask for the structure
(column names, codes, counts) instead. Use only files the user is authorized to share. Use restricted or
confidential data, or any data about people that is not public (numbers or text, even de-identified), only if
Team settings in `CLAUDE.md` allow it.

If the answers point to a skill, they become `skill-authoring`'s inputs later. Write them down in the notes so
the user is never asked the same question twice.

### Step 3: Inventory what already exists

Before choosing, look at what the kit already has, and tell the user what you read:

- `CLAUDE.md`: is there already a rule on this, or one it would contradict? Does a Team settings line
  already cover it, so the change is only a different setting?
- `.claude/skills/`: list the folders and read the descriptions of any that sound close (`/skills`, or asking
  what skills are available, shows what Claude Code found). Read the full `SKILL.md` of the closest one.
- `.claude/agents/`: the kit's helper agents and any the team added.
- `.claude/settings.json` (its permission rules and hook entries), `.claude/hooks/protected-paths.txt` and
  `.claude/hooks/README.md`.
- `.claude/rules/`, if present. The kit ships none, but a team may have added some.
- Earlier `research/*_Extension_*` folders: was this tried or decided before?
- Personal files (`CLAUDE.local.md`, `.claude/settings.local.json`, and anything in the user's home folder
  `~/.claude/`) belong to one person: `~/.claude/` is outside the kit folder, so ask before reading it.

Search the kit for the key words of the need (Claude's search tools) rather than relying on file names. End
with one of four findings, stated plainly:

| Finding | What it means |
|---------|---------------|
| Already covered | Show where. Perhaps the description or wording needs sharpening instead |
| Extend an existing piece | Prefer this: editing a skill beats adding a near-duplicate |
| Conflicts with something | Name the conflict; resolving it is part of the proposal |
| New | Nothing close exists; carry on |

### Step 4: Choose the mechanism

Work down these questions and stop at the first "yes". Combinations are common and fine (a script plus a
one-line pointer; a skill that runs a script; an agent that follows a skill).

1. Will it happen once? **Do it now**, in the conversation.
2. Must it give the same result every time, with no judgment? **A script.** Same every time means a script;
   judgment means a skill.
3. Is it a short rule that applies to nearly every task, or a team choice? **A line in `CLAUDE.md`**, or in
   its Team settings. Only to certain file types or folders? **A path-scoped rule** in `.claude/rules/`.
4. Does it need judgment, a procedure, or reference knowledge used only sometimes? **A skill**, or an edit to
   an existing one.
5. Does it need its own context window: reading many files, independence from the author, or long multi-file
   work briefed up front? **A custom agent** (a helper agent your team writes).
6. Must a human always be asked first, or must Claude never do it (a website, a command, a file, another
   folder of originals)? **A permission rule** (`ask` or `deny`) in `.claude/settings.json`, or a line in
   `.claude/hooks/protected-paths.txt` plus its matching `Edit` ask rule. `/kit-setup` makes both of those
   edits. Only for one person? **Their own** `.claude/settings.local.json` or `CLAUDE.local.md`.
7. Has an instruction demonstrably failed, a rule cannot express the check, and does it matter enough to
   enforce on every command? **A change to the kit's guard scripts (hooks)**, built with the kit maintainer.

The table in section 5 gives each mechanism's cost, home and test. Say which you recommend, why, and which
lighter option you ruled out and why.

### Step 5: Write the proposal

Write `PROPOSAL_a.md` in the project folder, with:

- the need, in one sentence, and what the inventory found
- the mechanism and why, and the lighter alternatives and why not
- the exact files to create or change, with the proposed change for any shared file
- the cost and the test plan
- the owner, and how to undo it

The template is in `references/interview-and-proposal.md`. Keep it to a page. A one-line `CLAUDE.md` change
gets a few lines.

> **Checkpoint 2 — the proposal is approved.** Show the user the proposal and wait for approval or changes.
> A revision is saved as `PROPOSAL_b.md`. Nothing is built before this point.

### Step 6: Build it

Route the build to the place that knows how; do not re-create that guidance here:

| Mechanism | How to build it |
|-----------|-----------------|
| Skill | Load `skill-authoring` and follow it from its Step 2, handing over the interview answers (for a package, procedure or command, a recurring dataset, or an analytical method, it has a pattern to read first) |
| Custom agent | Load `agent-authoring` and follow it from its design questions |
| Script | Write it per `coding-standards` (header, file names and versions, printed checks): in the project's `scripts/` if only this project needs it; in the kit's `tools/` if several will (see `tools/README.md`). A new file in `tools/` is a shared-file change (section 3) |
| `CLAUDE.md` line, Team settings line or path-scoped rule | Draft the exact lines as a proposed change (section 3), apply only on approval |
| Permission rule or protected folder | Draft the change as a proposed change; check it against `references/mechanisms.md`; for a protected folder, `/kit-setup` makes both edits |
| Hook (guard script) change | Draft only, in the project folder, with the kit maintainer; see `references/mechanisms.md` and `.claude/hooks/README.md` |

Then run the **ripple check**, which DAAF calls the impact and consistency check. Search the kit for every
place the new piece should appear or that it changes:

- tables and lists that name skills or agents: `research-orchestrator`'s routing tables, the README's tour
  and its table of what can be removed, the "Related skills" table in `data-scientist`, and the tables in
  `NOTICE.md`. The "Helper agents" section of `CLAUDE.md` names none of the kit's own agents, so keep it
  that way
- the Team settings block in `CLAUDE.md`, and the README's "Everyday habits", which restate some
  conventions (project folder names, script letters). A change to a convention must reach both, and also
  `kit-setup`'s glossary (`references/glossary.md`), which defines the kit's own words. A new or changed
  integrity rule must also reach the README's summary of the rules (its tour, section 3.1) and both
  "Instructions only" lists (in the README's "What is enforced, and what is not" and in `kit-setup`'s
  closing summary)
- `.claude/settings.json` and `.claude/hooks/protected-paths.txt`, which must agree: every folder in the
  file has a matching `Edit` ask rule
- every statement of what is enforced, when a protection is added, changed or removed:
  - the full list in `.claude/hooks/README.md` (the one home for it)
  - the enforcement note after the integrity rules in `CLAUDE.md`
  - the enforced and instructions-only lists under "What is enforced, and what is not" in
    `DAAF_LITE_README.md`, and the same section of the repository's `README.md` if the team keeps one
  - `kit-setup`'s closing summary (`references/self-test.md`)
  - `kit-setup`'s glossary (`references/glossary.md`)
  - each helper agent's "An honest limit" paragraph, which only points to the full list, so it changes only
    if the pointer would mislead
  - `agent-authoring`'s "The honest limit" and the honest-limit lines in its two agent templates
    (`SKILL.md` and `references/agent-template.md`), and the refused items under "Ask by default" in
    `references/mechanisms.md`
- counts in words or digits ("thirteen skills", "three helper agents"): the kit avoids them, but a team's
  own text may have added some
- the boundaries in the neighboring skills' descriptions and "About this skill" footers, in matching words
  on both sides
- `CLAUDE.md` rules the new piece relies on or contradicts

Make only the edits the ripple check found, each as a targeted change, with no reformatting of untouched
text. If you think other edits are needed but they were outside the approved scope, list them instead of
making them.

### Step 7: Test it on a real example

The test runs in a new session, so it does not lean on this session's context. Only the user can start one,
and this session's context ends when they do, so hand off first:

1. Update `SESSION_NOTES.md` with a handoff: the proposal, the files changed, the test plan.
2. Give the user two prompts to copy: the test request, phrased the way a colleague would phrase it, without
   naming the new piece; and the near miss (below).
3. Ask the user to start a new session on the kit folder in the Code tab, paste the test request, then the
   near miss, and finally: "Read `research/<extension project>/SESSION_NOTES.md` and
   record the test results (workflow-extension Step 8)."

In the test session:

- check that the new piece was used (or the rule followed) and that the output is what "good" meant in Step 2
- try one near-miss request that should *not* trigger it
- for a script, run it on one case known to pass and one known to fail
- for a permission rule, try the action it covers and see the prompt or refusal
- for a hook change, run the guard test battery (`.claude/hooks/README.md`) on Windows PowerShell 5.1 and on
  macOS before anyone relies on it

How to test each mechanism is in section 5. Fix the smallest thing that explains a failure and test again.
After two failed rounds on the same problem, stop and revisit the mechanism choice with the user.

### Step 8: Record the decision

Add an entry to the project's `SESSION_NOTES.md`, with:

- the date and the need
- the mechanism chosen, and the alternatives ruled out
- the files created or changed, with the before-copies' paths
- how it was tested, and what happened
- the owner

Update the "About this skill" footer date of any skill that changed. A later reader should be able to tell
from the notes alone why the change exists and how to undo it.

## 5. Mechanisms, least powerful first

| Mechanism | Good for | Cost | Where it lives | How to test |
|-----------|----------|------|----------------|-------------|
| A line in `CLAUDE.md` or its Team settings | A short habit that applies to every task, or a team choice | Loaded into every session: keep it to a line or two, with a "Why"; `CLAUDE.md` stays under 200 lines | `CLAUDE.md` in the kit folder | A new session, then a task where the rule should apply; `/context` shows `CLAUDE.md` loaded |
| A path-scoped rule | Rules for certain file types or folders (all `.sas` files, everything under `legacy_code/`) | Loaded only when Claude works with a matching file | `.claude/rules/<name>.md`, with a `paths:` list of globs in its frontmatter | A new session; work on one matching and one non-matching file |
| A script | Work that is the same every time: deterministic checks, reformatting, a standard table | No context cost; must be written, tested and kept | A project's `scripts/`; one that several projects reuse in `tools/` (see `tools/README.md`) | Run on a known-good and a known-bad case; read the printed checks |
| A skill | Judgment, procedure, reference knowledge used only sometimes | Its description is always visible (small); the body loads only when used | `.claude/skills/<name>/SKILL.md`, with optional `references/` | Per `skill-authoring`: `/skills` (or ask what skills are available), a new session, a real task, a near miss |
| A custom agent | Work needing its own context window: broad search, independent review, long multi-file work | More plan usage on every run; works out of the user's direct view | `.claude/agents/<name>.md` | Per `agent-authoring`: `@` lists it; a small real task; read the report |
| A permission rule, or a protected folder | "Always ask me before X" or "never X": a command, a website, a file, a folder of originals | Little: Claude Code checks rules itself, in every permission mode (a deny holds even in Auto mode) | `.claude/settings.json` (`permissions.ask` or `permissions.deny`); for originals, a line in `.claude/hooks/protected-paths.txt` plus a matching `Edit(**/<folder>/**)` ask rule | Try the action and see the prompt or refusal; check the JSON still parses |
| Personal preferences | One person's habits or extra permissions | None for the team | `CLAUDE.local.md` or `.claude/settings.local.json` in the kit folder (each person's own; keep them out of git) | That person's new session |
| A change to the kit's hooks (guard scripts) | Checks a rule cannot express (whether a file exists, what a `cmd /c` body does), when an instruction has demonstrably failed and the rule matters | Code that runs on every shell command, on every laptop; written twice (PowerShell and Bash); must fail open | `.claude/hooks/guard.ps1` and `guard.sh`, registered in `.claude/settings.json`; see `.claude/hooks/README.md` | The guard test battery, on Windows PowerShell 5.1 and on macOS: a call it must stop, a call it must allow |

Hooks deserve extra caution. Every guard change must be made twice, once in `guard.ps1` and once in
`guard.sh`, so that Windows and Mac stay protected alike. The kit's guards **fail open**: if one crashes or
times out, it lets the command through to the permission mode instead of blocking all work on a laptop. So a
guard can never be the only line of defense. A mistake can fail silently: a hook entry with a typo is
dropped, and a matcher that names no real tool never fires, so the rule looks installed but does nothing.
Recommend a hook change only when an instruction has demonstrably failed on real work and a permission rule
cannot do the job. Involve the kit maintainer before drafting it.

**Not available to the kit:** rules for Auto mode's classifier (the `autoMode` setting) are ignored in a
project's `.claude/settings.json`. A person can add them in their own `~/.claude/settings.json`, and an
organization in its managed settings, but they cannot ship with the kit.

A team can also connect Claude to an outside tool or data source through a connector or an MCP server (a
plug-in protocol for external tools). The Desktop app lists connectors in its settings. A connector adds a
dependency and may send data off the laptop. It is rarely the right answer for most research teams. If it
comes up, involve the kit maintainer and IT.

Formats, examples, and the details to "check in your version" for each mechanism are in
`references/mechanisms.md`.

## 6. Best practices

From the Skills Brainstorming Worksheet and its companion cheat-sheet:

- **Spot the right work.** Good candidates:
  - come up several times a month
  - have a "right way" someone could explain to a new teammate (with the why)
  - could be written as a checklist
  - are worth automating even if the result is an 80–90% draft a person finishes

  A task does not need every box ticked, and a piece can support just one part of a larger task.
- **The Smart Intern Test.** Three questions surface most of what is needed:
  - *Walkthrough:* what would I do, step by step, and why?
  - *Gather:* what files, examples and sites would I open?
  - *Coach:* what would I tell a new hire (gotchas, edge cases, what success looks like)?
- **Know the shape.** Most skills are one of four shapes, or a blend:
  - a knowledge library (reference material consulted on demand)
  - a voice and style guide
  - a review rubric (a checklist run against a piece of work)
  - a process playbook (steps with checkpoints)
- **Separate the reusable from the per-use.** Decide what belongs in the piece and what the user will supply
  each time, and what must be checked against current sources rather than saved as standing guidance.
- **Start small and iterate.** The first draft will not be perfect. Use it on real work, notice where it
  falls short, feed that back, and expect a few cycles.
- **Ask only questions that matter,** and be judicious about length and complexity.
- **Share only what you may.** Include only files and information the user is authorized and comfortable to
  share with the AI tool.

From DAAF's framework practice:

- **Give every piece one owner** who approves changes, and write it in the footer or the notes.
- **Keep boundaries explicit.** When two pieces could both apply, say where the line is in both.
- **Avoid overlapping mechanisms.** A rule in `CLAUDE.md` and the same rule in a skill will drift apart.
  Keep each rule in one place and point to it from elsewhere.
- **Prefer editing an existing skill to adding a near-duplicate.**
- **Read before you write,** and change only what was approved: no "while I'm here" edits.
- **Test with realistic prompts,** phrased the way users actually ask, plus one near miss.

## 7. Worked example and counter-example

The example team works in several languages; the same steps apply to any of them.

**The request.** "Every time one of our scripts exports a table to Excel, I want it checked against the
script's own output."

- *Restate:* "Whenever an analysis script writes an Excel table, compare every number in the table with
  the output it came from (a SAS listing, or the CSV an R or Stata script saved), and report any
  differences, before you use the table." Confirmed.
- *Interview:* it happens weekly for three analysts, two working in SAS and one in R. The check is
  identical every time (same cells, a rounding tolerance of 0.5 in the last shown digit). A mismatch should
  stop the work and be reported. The gotchas are suppressed small cells shown as `*` and percentages stored
  as fractions.
- *Inventory:* no skill covers it. `coding-standards` already requires printed checks, but nothing compares
  workbook to source output.
- *Mechanism:* same every time, so **a script**, plus **a one-line pointer in `CLAUDE.md`** so Claude
  remembers to run it. A path-scoped rule for `**/*.sas` was considered. The user chose `CLAUDE.md`
  because the check must also run after the R exports.
- *Build:* `tools/check_excel_export_a.R`, since every project will run it. It takes the workbook and the
  source output as arguments, prints each comparison, and ends with `ERROR:` on any mismatch.
  Proposed `CLAUDE.md` line: "After a script writes an Excel table, run the newest letter of
  `tools/check_excel_export_*.R` on it from the kit folder, report the result, and note the tool and its
  letter in `SESSION_NOTES.md`. Why: exports can silently drop or round values."
- *Test:* one clean export passes; one with a hand-altered cell fails at the right cell; a near miss (a CSV
  export) does not trigger it.
- *Record:* the notes say why a script and not a skill, where the before-copy of `CLAUDE.md` is (or, in git
  mode, the commit), and who owns the script (also named in its header).

**The counter-example.** "When a partner sends a new data file, help me decide whether it is fit to add to
the county panel." Every file is different: the analyst weighs coverage, changed definitions, and odd codes,
and the gotchas are the valuable part. That is judgment, recurring, with reference knowledge, so it is **a
skill** (a review rubric with a checkpoint before anything is merged), built with `skill-authoring`. It might
call a profiling script for the mechanical counts, but the skill carries the reasoning. Had the user asked
for "an agent to review every partner file", the answer would still start as a skill: an agent is worth its
extra plan usage only when the review needs its own context window or independence.

## 8. Gotchas

- **Building what was asked for, not what was needed.** Always restate the need without naming a mechanism.
- **Growing `CLAUDE.md`.** Every line is paid for on every turn. If a rule applies only sometimes, it belongs
  in a skill or a path-scoped rule.
- **A near-duplicate skill.** If the inventory finds a close skill, extend it.
- **Forgetting the ripple.** A new skill missing from the routing table or the README is half installed.
- **Instructions are not locks.** A rule in `CLAUDE.md`, a skill or an agent is followed, not enforced. If
  it must be enforced, the options are removing a tool from an agent, a permission rule, a protected folder,
  or a guard change.
- **When changes take effect.** Edits to `CLAUDE.md` and `.claude/rules/` apply from the next session;
  skills, agents and `.claude/settings.json` are picked up in the running session. Test in a new session
  anyway, so the test does not lean on this one's context.

## Reference files

| File | Read when |
|------|-----------|
| `references/mechanisms.md` | Choosing between two close mechanisms; writing a path-scoped rule, a permission rule, a protected folder or a hook draft; testing any of them |
| `references/interview-and-proposal.md` | Running the full interview, writing `PROPOSAL_a.md`, or writing the `SESSION_NOTES.md` entry |

## About this skill
- Source: new for daaf-copilot-lite, drawing on DAAF's (Data Analyst Augmentation Framework) framework-development mode and its `framework-engineer` agent, commit 99ac264 (2026-11-03), and the Skills Brainstorming Worksheet; adapted for Claude Code (the Claude Desktop app's Code tab).
- Last updated: 2026-12-07. Written against: Claude Code documentation (code.claude.com: memory, permissions, hooks, skills and subagents pages, retrieved 2026-11-17 and 2026-11-25).
- Owner: <team to assign>. Boundaries: writing a skill once chosen is `skill-authoring`. Writing an agent once chosen is `agent-authoring`. Writing a script follows `coding-standards`. Ordinary analysis work is `research-orchestrator`.
- Content beyond this skill is general model knowledge. Say so, and offer to check against the installed version's documentation.
