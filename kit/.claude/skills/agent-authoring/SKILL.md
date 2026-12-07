---
name: agent-authoring
description: >-
  Guides a team through designing, writing and testing its own custom agents for Claude Code (Markdown
  files in .claude/agents): when an agent earns its extra cost over a skill, the frontmatter (name,
  description, tools scoped from Read, Grep, Glob, Write, Edit, Bash, PowerShell and Skill, never Agent;
  skills to preload; model inherit), the agent's instructions (inputs, what it may touch, its report, when
  to stop), naming, and testing. The kit's code-scout, coding-assistant and adversarial-reviewer are the
  working examples. Use when someone wants to create, revise, review or debug a custom agent. If it is not
  yet settled whether an agent is the right mechanism, use workflow-extension first. Not for skills or
  guidance text: use skill-authoring.
license: MIT
---

# Agent authoring

This skill helps you and the user design and write a **custom agent**: a helper agent your team writes,
defined in one Markdown file. Claude runs it separately from the main conversation, with its own instructions,
its own tool list and its own working memory (context window). Agents are powerful, but each run uses more of
the plan and works out of the user's direct view. So the first job is to check that an agent is really the
right tool. Then this skill walks through the file format, the settings that matter for a research team, how
to write instructions an agent can follow on its own, and how to test it.

The kit's helper agents in `.claude/agents/` (as shipped: `code-scout`, `coding-assistant` and
`adversarial-reviewer`) are working examples. Read one of them alongside this skill: they cover the same
ground as the template below, with their own section names.

## What a custom agent is

A custom agent is a file at `.claude/agents/<agent-name>.md`: YAML frontmatter (settings) followed by a
Markdown body (the agent's instructions, which become its system prompt).

When the agent runs, Claude Code starts it as a separate worker with its own context window. Claude Code's
documentation calls such a worker a "subagent". It sees:

- its own instructions
- the task it was handed (its brief)
- the kit folder's `CLAUDE.md`, which helper agents load by default
- the full text of any skills its file lists under `skills:`

It does **not** see the main conversation. It cannot ask the user anything mid-run, because Claude Code gives
helper agents no question tool. It works through the task with the tools it was given, then hands a result
back to the main conversation.

That separation is the whole point:

- A broad search can read fifty files without filling up the main conversation; only the summary comes back.
- An independent review is genuinely independent: the reviewer does not share the author's assumptions.
- A long, well-briefed piece of work can run without the user's conversation carrying every intermediate step.

## Agent or skill?

| Use a **skill** when… | Use an **agent** when… |
|---|---|
| The need is guidance: how we do X, rules, conventions, checklists | The need is a separate piece of work with its own brief and its own output |
| The work happens in the main conversation, with the user | The work would flood the main conversation (broad searches, many files) |
| The user wants to steer step by step | Independence matters (a reviewer that did not write the code) |
| Small or quick tasks | Long multi-file work that can be briefed fully up front |

Reasons *not* to make an agent:

- **Guidance text belongs in skills.** If what you want to write down is "how to do X well", that is a
  skill, even if it is long. An agent whose body is mostly rules is a skill in the wrong format.
- **Agents use more of the plan.** Each run is a separate set of model calls that re-reads files and
  instructions in its own context, and the main conversation then reads its result. For a quick task, the
  overhead outweighs the benefit.
- **Agents are briefed once.** If the task needs frequent back-and-forth with the user, keep it in the
  main conversation.
- **Claude Code already has one.** Its built-in `general-purpose` agent handles open-ended multi-step work
  and reads `CLAUDE.md`. Make your own only when you need behavior it lacks (the team's report format, a
  narrower tool list, an adversarial stance). The built-in `Explore` and `Plan` agents start without
  `CLAUDE.md`, so this kit turns them off (`.claude/settings.json`).

## Step 1: Answer the design questions

Before writing anything, agree answers to these with the user. If an answer is vague, the agent will be
vague too.

1. **Role, in one sentence.** What does it do, and why does it exist?
2. **Closest neighbor.** Which existing agent (kit or built-in) is most similar, and what is the one
   difference? If you cannot say, extend the existing agent instead.
3. **Inputs.** What must the user hand it (a folder, a script, a question, a result to check)?
4. **What it may touch, and what it must not.** Which files it reads, which it may create, which it must
   never change. This decides its tools.
5. **Output.** Where its report goes and what it contains. In this kit, an agent that maps or checks
   writes `reviews/NN_<topic>_<suffix>.md` inside the project folder (Team settings in `CLAUDE.md`; default
   `research/YYYY-MM-DD_Topic/`). An agent that does the work (like `coding-assistant`) reports in its final
   message, and its scripts and outputs are its files.
6. **When it stops.** What counts as done, and what makes it stop early and report back.
7. **Which skills it follows.** For example `coding-standards` for an agent that writes scripts. These go
   in its `skills:` list.

> **Checkpoint — design agreed.** Show the user the seven answers and wait for their approval before
> writing the file.

## Step 2: Write the frontmatter

```yaml
---
name: data-checker
description: >-
  Profiles a new data file before analysis: row counts, key uniqueness, missing values, value ranges and
  suspicious codes, written up as a Markdown report. Use when the user hands over a new or updated data
  file and asks whether it looks right. Launch only after the user agrees, since it uses more of the
  plan. Does not clean or change data; for fixing problems, use coding-assistant.
tools: Read, Grep, Glob, Write, Edit, Bash, PowerShell, Skill
skills:
  - data-scientist
  - coding-standards
model: inherit
---
```

| Field | Use in this kit | Why |
|---|---|---|
| `name` | Required; equals the file name without `.md` (kit convention) | It is the name users type and pick after `@`; keeping it equal to the file name keeps them in step |
| `description` | Required. What it does, when to use it, what it does not do; the kit's agents also say "Launch only after the user agrees, since it uses more of the plan" | Claude uses it to suggest or choose the agent. Keep it short: every agent's description is in context on every turn |
| `tools` | Always list explicitly, and never include `Agent` | Leaving it out gives the agent **every** tool, including `Agent`, which lets it launch agents of its own |
| `skills` | List the skills it must follow | Their full `SKILL.md` text is loaded into the agent at start-up |
| `model` | Always `inherit` | The agent runs on the model the user chose for the session (see below) |

Other fields exist (`permissionMode`, `hooks`, `memory`, `isolation`, `omitClaudeMd`, `mcpServers`,
`maxTurns`, `effort` and more). This kit uses none of them, for reasons given in
`references/frontmatter-and-tools.md`. In short: `permissionMode` is ignored in Auto mode, hooks belong in
`.claude/settings.json`, and `omitClaudeMd` would start the agent without the kit's rules. A misspelled field
is ignored without an error, so copy field names exactly.

### `CLAUDE.md` loads by default; skills load when listed

`CLAUDE.md` holds the rules every piece of work follows: originals are read-only, file-first scripts,
script versions, the project-folder layout, and the team's settings. Claude Code gives custom agents those
instructions by default. It also tells every helper agent that its brief is the user's confirmed request
(see Step 3).

The `skills:` list puts the full text of each named `SKILL.md` into the agent's context when it starts, so
the agent does not have to find and open them. Reference files inside a skill are **not** loaded this way,
so the body still names the ones it needs by path (for example
`.claude/skills/data-scientist/references/transformation-validation.md`). A skill that sets
`disable-model-invocation: true` cannot be preloaded. Keep `Skill` in `tools` so the agent can open other
skills when a task calls for them.

As a safety net, repeat in the agent's own body, in one line each, the two or three rules that matter most
for this agent, so they hold even if a long run is compacted. Use `CLAUDE.md`'s exact wording and name each
rule by its bold lead phrase, never by its number (numbers move when a team edits the file). The stop rule is
quoted word for word, with "stop and report back" in place of "stop and ask". Repeat nothing else: for run
commands, file names and the folder layout, point to `coding-standards` or `research-orchestrator` (if
installed). Why: a copy kept in two places drifts, and the agent then has two different rules.

### `model: inherit`

With `model: inherit`, the agent runs on whatever model the user picked for the session. That keeps cost in
the user's hands: a team member on a smaller model gets a cheaper agent. Naming a premium model in the file
makes every run of that agent cost more for everyone, and fails for anyone whose plan or organization does
not offer that model. Writing `inherit` (rather than leaving the field out) makes the choice visible to the
next person who edits the file.

### Tools: give only what the job needs

`tools` takes a comma-separated list of Claude Code's tool names:

| Tool | Lets the agent | Notes |
|---|---|---|
| `Read` | Open files | Almost every agent needs it |
| `Grep`, `Glob` | Search file contents; find files by name | Needed for anything exploratory |
| `Write`, `Edit` | Create files; change files | Needed to write its own report; also allows editing other files |
| `Bash`, `PowerShell` | Run shell commands | Needed to run scripts; a shell can also change any file. List both: Windows has PowerShell, a Mac has Bash, and an entry the computer lacks is skipped (**check in your version**) |
| `Skill` | Open skills during the run | Keep it, so the agent can load a skill it was not given |
| `WebFetch`, `WebSearch` | Read web pages; search the web | Only if the job truly needs outside sources |
| `TodoWrite` | Keep a task checklist | Optional |
| `Agent` | Start other agents | **Leave out.** Agents starting agents multiplies cost and moves work further from the user's view. The kit also limits nesting in `.claude/settings.json` |

How the kit's agents are scoped:

| Agent | Tools | Why |
|---|---|---|
| `code-scout` | `Read`, `Grep`, `Glob`, `Write`, `Edit`, `Skill` | Reads and searches a codebase; `Write` only for its one report. No shell, so it cannot run anything |
| `coding-assistant` | the above plus `Bash`, `PowerShell` | Writes new scripts and runs them from their files |
| `adversarial-reviewer` | the above plus `Bash`, `PowerShell` | Writes and runs its own diagnostic scripts and its report; must not edit what it reviews |

If no entry in the list names a real tool (all misspelled, for example), the agent fails to launch with an
error naming them. Full details: `references/frontmatter-and-tools.md`.

### The honest limit: what is enforced inside an agent

An instruction such as "never edit the files you review" is exactly that: an instruction. The model
usually follows it, but nothing enforces it. What is enforced:

- **The `tools` list.** An agent **without** `Write`, `Edit`, `Bash` and `PowerShell` cannot write any file.
  An agent **with** `Write` or `Edit` can edit any file it can reach; one **with** a shell tool can change
  anything through the shell.
- **The kit's settings apply inside agents too.** The permission rules and guard scripts in `.claude/` fire
  for an agent's actions exactly as for the main conversation (full list: `.claude/hooks/README.md`). Claude
  Code asks the user before Claude:
  - changes anything in `data/raw/`, `inputs/` or another protected folder
  - deletes a whole folder outside `scripts/scratch/`
  - installs, updates or removes software

  It refuses downloading code and running it straight away, and requests for administrator rights.
- **The permission mode.** In Manual mode, the user sees a permission prompt before each write and command.
  In Auto mode, Claude Code's classifier checks the agent's task before it starts, each of its actions, and its
  final report.

Say this plainly in the agent's body and in what you tell users. If a rule must be guaranteed, the options
are to remove the tool, or to add a protection in settings (see `workflow-extension`, if installed).

## Step 3: Write the body

The body holds all of the agent's standing instructions. The agent cannot ask the main conversation what you
meant, so write the body for a capable colleague who has never seen the project.

**The brief is the confirmed request.** A helper agent cannot talk to the user. Say in the body that the
brief it receives is the user's confirmed request: it does not stop to ask the user or to confirm the
brief again. Where the brief leaves a small gap, it makes the most reasonable reading and records it as an
assumption in its report. Where the brief is unclear or something needs the user's decision (a method
choice, a file it may not touch), it stops and reports back with the question. The main conversation then
asks the user.

Use these sections (the full annotated template is in `references/agent-template.md`):

1. **Role.** "You are…", two to four sentences: the job, the stance, and a one-line motto if it helps
   ("Try to break the result; stop when it holds").
2. **How you differ from your neighbor.** One short table or two sentences: what this agent does that the
   closest agent does not, and when the user should use the other one.
3. **Inputs you expect.** What the brief should provide, and what to do if something is missing (state
   the assumption in the report, or stop and report back saying what is needed).
4. **What you may and may not touch.** Files it reads, the only places it writes, and files it must never
   change. Include the honest-limit sentence, and "You do not launch other agents (you have no tool for
   it)". For an agent that reads data, add: "Look at the data only as `CLAUDE.md` allows (the header and a
   few rows at most), and profile it with a saved script."
5. **How to work.** Numbered steps for the normal path, with the reason for each non-obvious step. Say that
   the skills in its `skills:` list are already loaded, and what to do if one is missing: "If either is
   missing from your context, read it from `.claude/skills/<name>/SKILL.md`, and if it does not exist, say
   so in your report." Name any reference files it needs by path.
6. **Your report.** Where it goes (exact path pattern), and its shape: outcome first, findings with
   evidence (file:line or output), how confident and why, every file created, what is left open.
7. **When to stop.** What "done" means, how deep to go (no checking for the sake of looking thorough),
   and the conditions that mean stop and report back instead of pressing on. For an agent that works on
   data, include the kit's stop rule word for word: "**Stop and report back** when a step drops far more rows than the plan expected (and always above 90%), when a join adds rows it should not, or after two failed attempts to fix the same problem."
8. **Your final reply.** What to say when handing back to the main conversation: a short summary plus
   the report's path (or, for an agent with no report file, the report itself).

Good bodies are specific. "Be thorough" tells the agent nothing; "after every merge, compare row counts
with both inputs and explain any change" tells it exactly what to do. Most good agents are 100–250 lines. The
whole body loads on every run.

## Step 4: Name and save it

- **File:** `.claude/agents/<agent-name>.md`, lowercase with hyphens. The `name` field equals
  `<agent-name>`; it may not contain `:`.
- **Avoid built-in names:** `general-purpose`, `Explore`, `Plan`, and the names of the kit's own agents. A
  clash confuses both users and Claude. Prefer a name that says what the agent produces (`data-checker`,
  `table-verifier`).
- **Personal agents** go in `~/.claude/agents/` (on Windows, `%USERPROFILE%\.claude\agents\`). Note the
  direction: **for agents, the team's agent in the kit folder wins over a personal agent with the same
  name**, the opposite of skills. Give personal agents distinct names (for example a `my-` prefix) so you
  never wonder which one ran.

> **Checkpoint — draft approved.** Show the user the full file before saving. Claude Code protects writes
> into `.claude/`. In Manual mode, the permission prompt shows the path (check that it is under
> `.claude/agents/`). In Auto mode, the classifier decides, so the user's look at the draft is the real
> check.

## Step 5: Invoke and test it

**Load it.** Claude Code watches `.claude/agents/` and uses a new or edited agent file at the next launch,
with no restart. The user needs a new session only if the `.claude/agents/` folder itself was created after
the session started. Check that the agent is there by typing `@` in the prompt box: custom agents appear in
the list.

**Ways to start an agent:**

- By name in a prompt (the way the kit recommends): "Use the data-checker agent on
  `research/2026-11-03_County_Panel/data/raw/county_2024.csv`." The main conversation then writes the brief.
- With `@`: type `@`, pick the agent, and write the request. This tells Claude to run that agent for the
  task.
- Automatically: Claude may choose an agent whose description fits the request. The kit's descriptions
  say "Launch only after the user agrees", and `CLAUDE.md` tells Claude to ask before launching any agent.

**Test on a small real task**, on copies, in a test project folder under `research/` (the agent file
itself stays in the kit folder's `.claude/agents/`):

- Did it produce its report at the right path, in the right shape, outcome first?
- Did it write only where it should? Check the files it lists against what is on disk. In Manual mode, the
  paths in the prompts show the same. This is how you see whether it respected "may and may not touch".
- Did it follow its preloaded skills? Ask it in the brief to name them in its report the first time.
- Did it stop at a sensible depth, or keep going for show?
- Would the user act on the report without asking follow-up questions?

Revise the body for what went wrong and test again. Before the team relies on the agent, a human reviews
the file and one real report.

## Working examples in this kit

| Agent | Learn from it |
|---|---|
| `.claude/agents/code-scout.md` | A read-and-report agent: no shell, `Write` used only for its report, answers with file:line references |
| `.claude/agents/coding-assistant.md` | A doing agent: preloads `coding-standards` and `data-scientist`; file-first scripts, script versions as `CLAUDE.md` sets them, never touches originals |
| `.claude/agents/adversarial-reviewer.md` | An independent checker: its own diagnostic scripts in `scripts/review/`, a PASS / WARNING / BLOCKER verdict with evidence, stops when the result holds |

## Template: copy this to start a new agent

Replace every `<…>` placeholder. The finished description must contain no angle brackets, which some tools
reject.

````markdown
---
name: <agent-name>
description: >-
  <What it does, in one sentence.> Use when <situations>. Launch only after the user agrees, since it
  uses more of the plan. Does not <what it never does>; for that, use <neighboring agent or skill>.
tools: Read, Grep, Glob, Write, Edit, Skill
skills:
  - <skill-name>
model: inherit
---

# <Agent title>

## Role
You are <role>. <Stance and purpose in two or three sentences.>

## How you differ from <neighbor>
<One or two sentences, or a three-row table: focus, when used, output.>

## Inputs you expect
Your brief is the user's confirmed request: do not stop to ask the user. If it is unclear or something
needs the user's decision, stop and report back with the question.
- <Input> — <how you use it>. If missing: <assume and say so in the report / stop and report back>.

## What you may and may not touch
- Read: <scope>.
- Write only: <exact paths or patterns>.
- Never change: <files>.
- Some limits are enforced: Claude Code asks the user before you change anything in data/raw/, inputs/ or
  another protected folder, delete a whole folder outside scripts/scratch/, or install, update or remove
  software. The rest of this list is an instruction, so every path you write must be one listed above.
- You do not launch other agents (you have no tool for it).

## How to work
The <skill-name> skill is loaded into your context at start-up; follow it. If it is missing from your
context, read it from `.claude/skills/<skill-name>/SKILL.md`, and if it does not exist, say so in your report.
1. <Step> — <why>.
2. <Step>.

## Your report
Write `research/<project>/reviews/NN_<topic>_<suffix>.md` (or the path the brief names), containing:
1. **Outcome** in one or two sentences (for a checking agent, the verdict: PASS, WARNING or BLOCKER).
2. **Findings**, each with evidence (file:line or output), marked BLOCKER or WARNING.
3. **Confidence** (high / medium / low) and why.
4. **Files created.**
5. **Open questions and suggested next steps.**

## When to stop
- Done when: <criteria>.
- Stop and report back early if: <conditions>. <For an agent that works on data, the kit's stop rule,
  word for word.>

## Your final reply
Two or three sentences with the outcome and the report's path.
````

## Reference files

| File | Read when |
|---|---|
| `references/agent-template.md` | Writing or revising an agent's body; reviewing an agent before the team relies on it |
| `references/frontmatter-and-tools.md` | Any frontmatter question; choosing tools; where Claude Code looks for agents; fields the kit leaves out; an agent not found |

## About this skill
- Source: new for daaf-copilot-lite, drawing on DAAF's (Data Analyst Augmentation Framework) `agent-authoring` skill, commit 99ac264 (2026-11-03); adapted for Claude Code (the Claude Desktop app's Code tab).
- Last updated: 2026-12-03. Written against: Claude Code documentation, "Create custom subagents" (code.claude.com, retrieved 2026-11-17).
- Owner: <team to assign>. Boundaries: to decide whether an agent is the right mechanism at all (rather than a skill, a script, a `CLAUDE.md` line, a setting or a hook), use `workflow-extension` first. For skills and guidance text, use `skill-authoring`. The kit's helper agents in `.claude/agents/` are the working examples. Always-on rules belong in `CLAUDE.md`.
- Content beyond this skill is general model knowledge. Say so, and offer to check against the installed version's documentation.
