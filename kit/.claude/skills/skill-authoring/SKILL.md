---
name: skill-authoring
description: >-
  Guides a team through writing, testing, sharing and maintaining its own Claude Code skills (SKILL.md
  folders in .claude/skills/), with patterns for the common kinds: a dataset the team reuses (a light
  onboarding: profile, reconcile with the documentation, data dictionary), a library or command, and an
  analytical method. Covers the expert's process and gotchas, rules proposed for approval, descriptions,
  checkpoints, testing in a new session, and team governance. Use when someone wants to create, revise,
  review, share or debug a skill, or asks why one is not picked up. If it is not yet settled whether a skill
  is the right mechanism, use workflow-extension first. Not for custom agents (use agent-authoring) or
  writing a script (use coding-standards).
license: MIT
---

# Skill authoring

This skill helps you and the user turn something the team knows how to do into a **skill**: a small folder
of Markdown instructions that Claude loads when a task calls for it. Skills are how a team writes down
"here is how we do this, and here is what goes wrong" once, so that every session starts from the team's
practice instead of the model's general guesses. This skill covers the whole path: deciding whether a skill
is the right tool, gathering what the expert knows, drafting, testing on real work, and keeping the skill
trustworthy as people and package versions change.

The people writing skills here are analysts, not framework engineers. Keep the process light, explain each
step to the user as you go, and stop at the checkpoints marked below so a human decides the important things.

## What a skill is, and what it is not

A skill is a folder under `.claude/skills/` whose name matches the skill:

```
.claude/skills/<skill-name>/
├── SKILL.md            # required: frontmatter + short instructions
└── references/         # optional: detail Claude opens only when needed
    └── <topic>.md
```

How Claude Code uses it:

1. **Always visible:** the `name` and `description` from the frontmatter, in a skill listing Claude sees at
   the start of every session. Claude reads the description to decide whether the skill fits the request.
2. **Loaded when chosen:** the body of `SKILL.md` enters the conversation as one message when Claude picks the
   skill, or when the user types `/<skill-name>`. It stays there for the rest of the session and is not
   re-read, so write guidance that applies to the whole task as standing instructions.
3. **Opened on demand:** the other files in the folder are read only when `SKILL.md` tells Claude to.
   (A helper agent whose file lists the skill under `skills:` gets the full `SKILL.md` at start-up, but not
   the reference files.)

That three-level design is why a good skill is short at the top and detailed underneath.

Four tools solve different problems. Pick the lightest one that works:

| Tool | What it is | Use it for | Example |
|---|---|---|---|
| `CLAUDE.md` line | A rule loaded into every turn | Short rules that apply to nearly all work | "Never edit the user's original data files." |
| Skill | Know-how loaded only when relevant | A task that recurs and needs judgment | "How we review a new county-level dataset." |
| Script | Code that does the same thing every run | A task that is identical every time | "Copy this month's summary table into the reporting workbook." |
| Custom agent | A helper agent your team writes, with its own context window and tool list | Broad searches, independent review, long multi-file work | Mapping an unfamiliar 40-file codebase in R, Stata or SAS. See `agent-authoring`. |

## Step 1: Does this task deserve a skill?

If the user arrived through `workflow-extension` (if installed) and a skill has already been chosen there,
skip to Step 2.

A task is a good skill candidate when **most** of these are true:

- **Frequent.** It comes up often enough that writing it down pays off: monthly, per project, or per new
  hire.
- **Definable.** An expert can describe the steps, the decisions, and what "done" looks like.
- **An 80–90% draft is still useful.** The skill does not have to be perfect to save time; a human finishes
  the last part.
- **It involves gathering information.** Reading codebooks, checking logs, comparing files, looking things up.
- **An intern could do it with instructions.** If a capable newcomer could follow a written guide, Claude
  can follow a skill.

**Same every time means a script; judgment means a skill (`workflow-extension`, if installed).** If the
steps never change, write a script that follows `coding-standards` (if installed) instead. The two combine
well: a short skill can say "for the monthly table, run `tools/fill_report_table_c.R` and read its check
output; use judgment only for the flagged rows." For reusable scripts, see `tools/README.md`.

Other signs a skill is the wrong tool:

- The guidance is one or two sentences that apply everywhere: put it in `CLAUDE.md` instead.
- The task needs its own long, separate investigation (searching a whole codebase, an independent review):
  that is a custom agent's job. See `agent-authoring`.
- The task happens once: just do it in the conversation.

**When to suggest a skill unprompted:** `research-orchestrator` ("Building the team's knowledge", if
installed) says when and how; follow it.

> **Checkpoint 1 — skill, script, or neither.** Tell the user which you recommend and why, in two or three
> sentences, using the tests above. Wait for their answer before collecting material.

## Step 2: Collect the three inputs

A skill is only as good as what goes into it. Ask the user (the expert) for three things.

**1. The process.** The steps as the expert actually does them, including the decisions. Useful questions:

- "Walk me through the last time you did this. What did you open first?"
- "Where do you have to stop and think? What are you deciding there?"
- "How do you know you are finished? What do you check before you hand it on?"

If the expert has recorded a walkthrough (a screen recording or a voice memo), ask for a transcript made
with the team's usual tool and saved in the project's `inputs/` folder. Draft the steps from it and have
the expert correct the draft. Claude cannot transcribe audio here.

**2. The reference material.** What the expert consults: style guides, codebooks, data dictionaries, a past
example that was done well, documentation for the specific package versions the team uses. Ask for files,
not memories. Short, stable material can be summarized into a `references/` file. Long documents can be
pointed to by location.

**3. The gotchas.** This is the most valuable part and the part most often skipped. Ask:

- "What does a new person get wrong the first time?"
- "What has gone wrong before, and how did you catch it?"
- "What would you tell an intern on their first day doing this?"
- "Which numbers do you always eyeball, and what would make you suspicious?"

Never put person-level or confidential data into a skill, nor any excerpt of text about identifiable people or
of non-public text about people, even de-identified (interview transcripts, case notes). A skill is copied,
shared and loaded into future sessions. Describe the structure of a dataset (column names, codes, row counts)
rather than pasting its contents.

**Datasets, libraries and methods each have their own pattern.** Most team skills teach Claude one of these
(the same split DAAF, the framework this kit is adapted from, uses for its extensions). Read the matching
pattern before collecting material: it lists what to ask for and the shape that works.

| Kind | Teaches Claude | Pattern |
|---|---|---|
| Data source | One dataset the team uses again and again: codes, universes, weights, quirks | `references/data-source-skill-pattern.md`: a light onboarding (sensitivity first, intake, a profile in four parts, the documentation checked against the data) and the cautions for private data |
| Library | One tool, pinned to the versions in use: an R or Python package, a Stata command, SAS procedures, SPSS syntax | `references/library-skill-pattern.md` |
| Method or domain context | A method or design (staggered difference-in-differences, survey estimation, multiple imputation), or the field knowledge needed to read a measure correctly | `references/method-skill-pattern.md` |

A method skill says what to do and why; a library skill says how in one tool. Many needs take one of each.

## Step 3: Research current practice, then propose rules for approval

Before drafting, check what the expert's material does not cover:

1. **Find the versions in use.** Ask the user, or run a one-line version check (for example `Rscript --version`
   or `python --version`). For SAS, use a saved two-line program containing `%put &SYSVLONG4;`, run the way
   `coding-standards` shows, since SAS started without `-sysin` may open its interactive windows. Write the
   versions down: they go in the footer.
2. **Look up current best practice** for the task and for those versions: official documentation first,
   then well-regarded practitioner guides. If web access is not available in this session, say so and work
   from the user's material and general knowledge.
3. **Propose rules, do not impose them.** Present a numbered list. For each rule, give one line of reasoning
   and its source: *the user said*, *documentation* (with the page or section), or *general knowledge*
   (unverified). Example:

   ```
   Proposed rules for the "sas-conventions" skill
   1. Every DATA step that merges prints the row count before and after.
      Why: a many-to-many MERGE pairs rows in order instead of matching them, and SAS reports it only
      as a NOTE. Source: the user (two past incidents).
   2. Check the log for "MERGE statement has more than one data set with repeats of BY values".
      Why: SAS treats it as a NOTE, not an error. Source: SAS documentation, MERGE statement.
   3. Prefer PROC SQL for joins on non-unique keys.
      Source: general knowledge, unverified for this team. Keep, change, or drop?
   ```

> **Checkpoint 2 — the user approves the rules.** Wait for the user to keep, change or drop each rule.
> Only approved rules go into the skill. The expert owns the content; your job is to find the gaps and
> write it up clearly.

## Step 4: Draft the skill

### Frontmatter: the keys this kit uses

Claude Code accepts many frontmatter keys and silently ignores a misspelled one. Team skills in this kit use
these and nothing else:

| Key | Required | Rule |
|---|---|---|
| `name` | Yes (kit rule) | Lowercase letters, digits and single hyphens; at most 64 characters; **exactly the folder name**. It is the `/` command. |
| `description` | Yes (kit rule) | At most 1,024 characters (Claude Code cuts the listing at 1,536, and other tools at 1,024). Says what the skill does, when to use it, and when not to (naming the neighboring skill to use instead). |
| `argument-hint` | No | Short hint shown in the `/` picker, such as `[dataset name]`. |
| `user-invocable` | No | Default `true`: the user can type `/<name>`. Set `false` to hide it from the picker. |
| `disable-model-invocation` | No | Default `false`. Set `true` if the skill should run only when the user types `/<name>`. |
| `license` | No | Kit skills use `MIT`; team skills may omit it. |

**Keys this kit leaves out, and why.**

- **`allowed-tools`:** it pre-approves the listed tools (shell commands, file writes) for the turn that
  invokes the skill, so those actions skip the prompts the kit relies on. Claude Code honors it even in a
  folder nobody has trusted. A skill should never switch the user's check off.
- **`hooks`:** a skill's hooks register when the skill runs and stay for the rest of the session. The kit
  keeps every hook in one reviewed place, `.claude/settings.json` (see `workflow-extension`, if installed).
- **`context: fork`:** it runs the skill in a separate helper agent, which launches without the user's agreement
  (against "Ask before launching any agent, fork or workflow" in `CLAUDE.md`) and cannot ask the user anything.
- Others (`when_to_use`, `paths`, `model`, `effort`) are not harmful, but every extra key is one more thing
  a team must understand; add one only for a reason you can write down.

**A skill that depends on asking the user must say so.** In Auto mode, Claude Code nudges Claude to keep
working without stopping for clarifying questions, unless the prompt or a skill explicitly relies on them. So
a skill built around questions (an interview, a checkpoint) says near the top, in plain words: "This skill
depends on the user's answers. Ask, and wait for the answer; do not fill in answers yourself."

**The description decides whether the skill is ever used.** Claude sees only the description when choosing.
Write it in the third person and in the words users actually type:

- what the skill does (first sentence)
- when to use it: the tasks, file types and phrases that should trigger it
- when not to, naming the neighboring skill (`Not for X: use other-skill`)

Weak: `description: SAS help.`
Strong: `description: Team conventions for writing and reviewing SAS programs: dataset naming, merge
checks, log review, and how permanent libraries are referenced. Use when writing, editing or reviewing
any .sas file. Not for general script headers and versioning: use coding-standards.`

Full field details, YAML pitfalls and where Claude Code looks for skills are in
`references/frontmatter-and-discovery.md`.

### The body: short on top, detail underneath

A body that works:

1. **One paragraph** saying what the skill is for and the outcome it should produce.
2. **The workflow:** numbered steps, each with the decision to make and why.
3. **The rules**, each with its reason. "Print row counts after every merge, because a duplicated key
   silently multiplies rows" works better than "ALWAYS PRINT ROW COUNTS." A reason lets Claude handle
   cases the rule did not foresee.
4. **Checkpoints** where a human must decide (next section).
5. **Gotchas:** the expert's list, kept close to the step where each one bites.
6. **A table of reference files** with "read when…" guidance.
7. **The "About this skill" footer** (see Team governance).

**Progressive disclosure.** Keep `SKILL.md` under about 450 lines, and well under that for most team skills
(100–250 lines is typical). Everything in it is loaded every time the skill is used, which costs context and
plan usage. Move long material (a full codebook summary, a dozen worked examples, version-specific details)
into `references/<topic>.md` and point to it from the step where it is needed:

```markdown
Before recoding the race/ethnicity variable, open `references/race-codes.md`; the codes changed in 2019.
```

Prefer references one level deep: `SKILL.md` points to every reference Claude needs, from the step
that needs it. A reference may mention another where the link is natural, but only a pointer in `SKILL.md`
is sure to be seen. Keep one `SKILL.md` per skill folder, at its top. A second file of that name confuses
readers and other tools that read the format.

Writing tips that make a real difference:

- Give one default way and say when to deviate, rather than a menu of options.
- Show a short example of the input and the expected output instead of describing it in prose.
- Pick one term for each thing and keep it (do not alternate "review table", "QA sheet" and "check tab").
- Use forward slashes in paths inside skills (`data/raw/file.csv`); they work on Windows too.
- Write what to do now. Leave history ("we used to…") out unless users will meet old files in that form.

### Checkpoints inside a skill

A checkpoint is a place where the skill tells Claude to stop, show something, and wait for the user.
Put one before anything that is hard to undo or where the expert's judgment matters: before overwriting an
output, before choosing a method, before excluding records, before sending a result on. Write it as a
visible block with what to show and what the user decides:

```markdown
> **Checkpoint — confirm the cell mapping.** Before writing anything to the workbook, show the user a
> table of (source value → sheet, cell) for the first five rows and the total count. Wait for "go ahead".
> If any target cell already holds a value, list those cells and ask whether to overwrite.
```

Two or three checkpoints per skill is typical. A checkpoint at every step teaches users to click through
without reading.

## Step 5: Save, load and test on real work

**Where to save:**

| Location | Who gets it | Use for |
|---|---|---|
| `.claude/skills/<name>/` in the kit folder (the top folder, holding `CLAUDE.md`) | Everyone who uses this kit folder | Team skills |
| `~/.claude/skills/<name>/` (on Windows, `%USERPROFILE%\.claude\skills\<name>\`) | Only you, in every project on this computer | Personal skills |

The personal folder is outside the kit folder, so ask before writing there. **A personal skill with the same
name as a team skill replaces the team skill for that person,** silently. Give personal skills their own
names (Team governance, below). Skills enabled for the user's claude.ai account may also appear in `/skills`
(under "claude.ai sync"). A team skill keeps its name over a synced one. Keep team skills in the kit folder's
`.claude/skills/`, never inside a project folder under `research/`: a skills folder there loads only partway
through a session, once Claude touches files in it.

> **Checkpoint 3 — the user approves the draft.** Show the user the full `SKILL.md` (and any reference
> files) before saving. Claude Code protects writes into `.claude/`. In Manual mode, the user sees a permission
> prompt with the path. In Auto mode, Claude Code's classifier decides, so the user's look at the draft is
> the real check.

**Load it.** Claude Code watches `.claude/skills/` and picks up a new or edited skill in the running session,
without a restart. `/reload-skills` is needed only when the `.claude/skills/` folder itself was created after
the session started. Then:

- `/skills` (or ask "What skills are available?"): is the skill listed? If not, see Troubleshooting below.
- Ask, in plain words: "When would you use the `<name>` skill?" If the answer is vague or wrong, the
  description needs work.

**Test on real work, in a new session.** The authoring session is full of context the skill will not have
later, and a skill already invoked there stays in the conversation in its old form. Ask the user to start a
new session on the kit folder and give it a real task from the team's backlog, phrased the way a colleague
would phrase it, without naming the skill. Then check:

- Did Claude pick the skill up on its own? (If not, the description is missing the user's words.)
- Did it follow the steps and stop at the checkpoints?
- Did it open the reference file at the right moment, or never?
- Is the output an 80–90% draft the expert would accept with light edits?

Also try one or two requests that sound similar but should *not* use the skill; if it triggers, add a
"Not for…" clause to the description.

**Revise.** Bring what went wrong back to an authoring session: "In the test, it skipped the merge check
and never opened `references/race-codes.md`." Fix the smallest thing that explains the failure, and test
again in a new session. Stop when a real task comes out right twice in a row, or when the remaining problems
are better written down as gotchas than engineered away. Update the footer date whenever the content changes.

The full testing method (realistic prompts, near-miss tests, what to watch for, a revision log) is in
`references/testing-and-revision.md`.

## Team governance

A skill that several people rely on needs to stay trustworthy. Five habits keep it so:

1. **One owner.** A named person or role who approves changes and answers questions. Written in the footer.
2. **A last-updated date and the versions it was written against** (for example `R 4.4.1, fixest 0.12.1`
   or `SAS 9.4M8`). When the team upgrades, anyone can see which skills need a look.
3. **Explicit boundaries.** When two skills overlap, each one's description and footer say where the line
   is ("For general script headers, use `coding-standards`"). Overlapping skills with no boundary lead to
   Claude picking one at random.
4. **Personal skills extend team skills; they do not fork them.** Put personal preferences in a personal
   skill with its *own* name (`my-sas-extras`), whose description says it adds to the team skill. Do not
   copy the team skill and edit it. If a personal skill has the same name as a team skill in the kit folder,
   Claude Code uses yours and silently drops the team's for you. A renamed copy drifts out of date.
5. **One canonical copy.** Without git, keep the master copy of each team skill in one agreed shared
   location (a shared drive folder, for example). Each kit folder gets a copy. The footer's date and
   versions are how anyone can tell whether a kit folder's copy is current: compare it with the master
   before relying on it, and refresh the copy if it is older. Change the master first, then copy it out.
   If Team settings say git (`CLAUDE.md`), the team's repository can hold the master instead: the owner
   commits each change, and everyone updates their kit folder from the repository rather than copying
   folders by hand.

The full governance guide (reviews, retiring skills, sharing a master copy) is in `references/team-governance.md`.

## Worked example: a team SAS conventions skill

This is one example among languages: the same steps produce a Stata conventions skill (for example the
team's `reghdfe` habits), an R or Python conventions skill, or a survey-weights skill.

A team keeps re-explaining the same SAS habits to every new session. The kit's `coding-standards` skill
already covers script headers, file names and versions, so the new skill adds only what is specific to SAS.

- **Step 1 decision:** frequent (every SAS program), definable, an 80–90% draft is useful, an intern could
  follow it. Judgment is needed (which merges are risky), so it is a skill, not a script.
- **Step 2 inputs:** the senior analyst's walkthrough of a recent program; the team's library-naming memo;
  the gotchas list ("many-to-many merges", "character-to-numeric conversion notes in the log",
  "`PROC SORT NODUPKEY` dropping rows with only a log note").
- **Step 3:** Claude checks the SAS documentation for the log messages and proposes eight rules. The
  analyst keeps six, rewords one and drops one.
- **Draft:** a 120-line `SKILL.md` with a workflow (write, run, review the log, check counts) and a
  checkpoint before overwriting any permanent dataset, plus one reference file listing the log messages
  that must never be ignored.
- **Test:** in a new session, "can you add the 2024 file to the county panel program?" picks up the skill.
  The first run forgot the log review, so the step was moved earlier and given its reason.

The full example, including its frontmatter, the proposed-rules list and the finished `SKILL.md`, is in
`references/worked-example-sas-conventions.md`.

## Template: copy this to start a new skill

Create `.claude/skills/<skill-name>/SKILL.md` in the kit folder and fill in every `<…>` (the finished
description must contain no angle brackets, which some tools reject):

````markdown
---
name: <skill-name>
description: >-
  <What it does, in one sentence.> Use when <tasks, file types and phrases that should trigger it>.
  Not for <neighboring task>: use <other-skill>.
---

# <Skill title>

<One paragraph: what this skill is for and what a good result looks like.>

## Workflow

1. <Step.> <The decision made here and why.>
2. <Step.>

> **Checkpoint — <what is confirmed>.** Before <hard-to-undo action>, show the user <what>. Wait for
> their answer.

3. <Step.>

## Rules

- <Rule.> Why: <reason>.
- <Rule.> Why: <reason>.

## Gotchas

- <What goes wrong, how to spot it, what to do.>

## Reference files

| File | Read when |
|---|---|
| `references/<topic>.md` | <the moment in the workflow it is needed> |

## About this skill
- Source: <written by the team / adapted from …>.
- Last updated: <YYYY-MM-DD>. Written against: <package or software versions, or "n/a">.
- Owner: <person or role>. Boundaries: <neighboring skills and when to use them instead>.
- Content beyond this skill is general model knowledge. Say so, and offer to check against the installed version's documentation.
````

## Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| Not in `/skills` (or not named when you ask what skills are available) | Wrong folder; file not named exactly `SKILL.md`; a `.claude/skills/` folder created after the session started | Fix the cause. Run `/reload-skills` for a new skills folder |
| Listed, but never chosen | The description lacks the words users type. Or the frontmatter does not start on line 1 or has a YAML error, so the skill loads with no description | Fix the frontmatter and rewrite the description. Test by asking "When would you use…?" The user can always force it with `/<name>` |
| Chosen for the wrong tasks | No "Not for…" clause, or it overlaps another skill | Add boundaries to both descriptions |
| Edits have no effect | The skill was already invoked in this session, and its old text stays in the conversation | Start a new session on the kit folder |
| Followed at first, then drifts | After a long session is compacted, only the start of an invoked skill is kept | Put the most important instructions near the top, and invoke the skill again |
| A colleague's copy behaves differently | A personal skill of the same name in `~/.claude/skills/` replaces the team skill | Rename the personal skill (Team governance) |
| Ignores a step | The step has no reason, or is buried | Give it a reason, move it earlier, or add a checkpoint |
| Never opens a reference file | `SKILL.md` does not say *when* to open it | Point to it from the exact step that needs it |

## Reference files

| File | Read when |
|---|---|
| `references/frontmatter-and-discovery.md` | Writing frontmatter or a description; a skill is not found or not chosen; deciding where to save it |
| `references/testing-and-revision.md` | Testing a new skill, or revising one after it went wrong on real work |
| `references/team-governance.md` | Setting up ownership, versions and boundaries; sharing skills across kit folders; adding a personal skill |
| `references/worked-example-sas-conventions.md` | The user wants to see a complete skill built start to finish |
| `references/library-skill-pattern.md` | Writing or updating a skill for an R or Python package, a Stata command, SAS procedures or SPSS syntax |
| `references/data-source-skill-pattern.md` | Onboarding a dataset (profile, reconcile, data dictionary); writing or updating a skill for a dataset the team uses repeatedly; any skill about private data |
| `references/method-skill-pattern.md` | Writing or updating a skill for an analytical method or research design, or a domain-context skill |

SKILL.md folders follow the open Agent Skills format, so the same folder can be reused by other AI coding
tools that read that format.

## About this skill
- Source: new for daaf-copilot-lite, drawing on DAAF's (Data Analyst Augmentation Framework) `skill-authoring` skill, commit 99ac264 (2026-11-03); adapted for Claude Code (the Claude Desktop app's Code tab).
- Last updated: 2026-12-03. Written against: Claude Code documentation, "Extend Claude with skills" (code.claude.com, retrieved 2026-11-17).
- Owner: <team to assign>. Boundaries: to decide whether a skill is the right mechanism at all (rather than a `CLAUDE.md` line, a path-scoped rule, a script, an agent, a setting or a hook), use `workflow-extension` first. For custom agents (`.claude/agents/*.md` files), use `agent-authoring`. For the content of team coding rules and script conventions, use `coding-standards` (if installed). Always-on rules belong in `CLAUDE.md`.
- Content beyond this skill is general model knowledge. Say so, and offer to check against the installed version's documentation.
