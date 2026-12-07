# Agent frontmatter, tools and discovery

The frontmatter fields Claude Code documents for custom agents (it calls them subagents), its tool names,
where it looks for agent files, how agents are started, and what to check when an agent is not found. Facts
come from the Claude Code documentation page "Create custom subagents" (code.claude.com, retrieved
2026-11-17). Claude Code changes quickly; where something is marked **check in your version**, confirm it on
a team laptop first.

## 1. File format

- A Markdown file with YAML frontmatter, named `<agent-name>.md`, in `.claude/agents/`.
- The agent's identity is its `name` field, not its file name or folder. Subfolders of `.claude/agents/`
  are allowed and do not change the name. Keep agents directly in `.claude/agents/` unless the team has
  many. If two files in one folder have the same `name`, only one loads, and which one is not defined.
- The body (everything after the frontmatter) becomes the agent's system prompt. It is loaded on every run,
  so keep it focused (most good agents are 100–250 lines).

## 2. Where Claude Code looks for agents

On a name clash the higher-priority location wins:

| Priority | Location | Kind |
|---|---|---|
| 1 | Organization agents set up by an administrator (managed settings) | Organization |
| 2 | `.claude/agents/` in the open folder, and in folders above it up to a git repository's root | Project (this kit: the kit folder's `.claude/agents/`) |
| 3 | `~/.claude/agents/` (Windows: `%USERPROFILE%\.claude\agents\`) | Personal |
| 4 | Plugins | Plugins (not used by this kit) |

**The kit folder's agents win over personal agents.** This is the opposite of skills (where a personal skill
replaces the team's). A personal `code-scout` is simply not used in a kit folder that has one. Give personal
agents distinct names. Never save a team agent inside a project folder under `research/`.

**Live reload.** Claude Code watches `.claude/agents/` and `~/.claude/agents/`. It uses a new or edited file
at the next launch, with no restart. The exception: if the `agents` folder itself did not exist when the
session started, start a new session.

## 3. Frontmatter fields

Field names must match exactly (multi-word ones use camelCase, such as `maxTurns`). Claude Code ignores a
field it does not recognize without reporting an error.

### The ones this kit uses

| Field | Default | Use |
|---|---|---|
| `name` | none (**required**) | Equal to the file name without `.md`. At most 256 characters; may not contain `:` or start with `-` |
| `description` | none (**required**) | What it does, when to use it, what it does not do. Short: every agent's description is in context on every turn, and Claude Code warns at start-up when they add up to more than 15,000 tokens |
| `tools` | every tool available to agents, including `Agent` | Always list explicitly; see section 4 |
| `skills` | none | Skills whose full `SKILL.md` is loaded into the agent at start-up (not their reference files). A missing skill is skipped quietly. A skill with `disable-model-invocation: true` cannot be preloaded |
| `model` | the session's model | Always `inherit`, so cost stays with the model the user chose. A pinned premium model costs more on every run and fails where the plan or organization does not offer it |

### Fields to leave out unless the team decides otherwise

| Field | What it does | Why the kit leaves it out |
|---|---|---|
| `permissionMode` | Picks the agent's permission mode | Ignored when the session is in Auto mode or Accept edits mode. In Manual mode it could loosen the user's check. The agent inherits the session's mode |
| `hooks` | Scripts that run around the agent's tool calls | Project agents' hooks wait for workspace trust, and the hooks in `.claude/settings.json` already fire inside agents. The kit keeps hooks in one place |
| `omitClaudeMd` | Starts the agent without `CLAUDE.md` | It would drop the kit's rules |
| `memory` | Gives the agent its own notes across sessions | The kit keeps memory off; notes live in `SESSION_NOTES.md` |
| `isolation: worktree` | Runs the agent in a separate git copy | Needs git; the kit does not assume it |
| `mcpServers` | Connects the agent to extra tool servers | Not used in this kit |
| `disallowedTools`, `maxTurns`, `effort`, `background`, `color`, `initialPrompt`, `autoCompactWindow` | Fine-tuning | Not needed; add one only for a reason you can write down |

## 4. Tools

### Names

| Tool | Covers | Notes |
|---|---|---|
| `Read` | Opening files | |
| `Grep` | Searching file contents | |
| `Glob` | Finding files by name pattern | |
| `Write` | Creating a file, or replacing one whole | Any file the agent can reach |
| `Edit` | Changing part of a file | Any file the agent can reach |
| `Bash` | Running commands in Bash (macOS; Windows with Git for Windows) | The shell can change any file |
| `PowerShell` | Running commands in PowerShell (Windows) | The shell can change any file |
| `Skill` | Opening a skill during the run | Keep it: the agent can then load skills it was not given |
| `WebFetch`, `WebSearch` | Reading web pages, searching the web | Only when the job needs outside sources |
| `TodoWrite` | A task checklist | Optional |
| `Agent` | Starting other agents | **Leave out** (also capped by the kit's settings) |

Write the list as one comma-separated line:

```yaml
tools: Read, Grep, Glob, Write, Edit, Skill
```

List both `Bash` and `PowerShell` for an agent that runs scripts: the kit cannot know which one a computer
has. An agent launches as long as at least one entry is a real tool. An entry the computer lacks is expected
to be skipped silently, but **check in your version**. Claude Code never gives agents its question tool, so
an agent cannot ask the user anything, whatever its list says.

### Matching tools to the job

| The agent needs to… | Minimum tools |
|---|---|
| Answer questions about files and write nothing | `Read`, `Grep`, `Glob` (it replies in its final message only) |
| Read, search and write one report | add `Write`, `Edit` |
| Also run scripts | add `Bash`, `PowerShell` |
| Also look things up online | add `WebFetch`, `WebSearch` |

### What tools can and cannot guarantee

- Without `Write`, `Edit`, `Bash` and `PowerShell`, the agent cannot write files. That is the only hard
  guarantee an agent file gives.
- With `Write` or `Edit`, "write only your report" is an instruction. In Manual mode, the permission prompt
  showing each path is the user's check. In Auto mode, the classifier reviews the agent's actions and its
  final report.
- With a shell tool, the agent can change any file through the shell, whatever its body says.
- The kit's own protections (the rules and guards in `.claude/`) apply inside agents as everywhere. The kit
  also switches off Bypass permissions mode, so there is always some check.

## 5. What the agent receives

A custom agent receives, at start-up:

- its own body, as its system prompt, with a few details about the folder the session opened (the kit folder)
- the task Claude wrote for it (its brief)
- every `CLAUDE.md` the main conversation loads (the kit's included)
- the full text of the skills in its `skills:` list
- a snapshot of git status, if the folder is in a git repository

It does **not** receive the main conversation, the skills or files the main conversation already read, or
the main conversation's memory. The kit's `CLAUDE.md` tells helper agents to treat the brief as the user's
confirmed request and to stop and report back with any question. Claude's built-in `general-purpose` agent
also reads `CLAUDE.md`. The built-in `Explore` and `Plan` agents do not, which is why the kit turns them off.

## 6. Controlling automatic use

Claude may start a custom agent on its own when its description fits the request. The kit relies on two
instructions to prevent that: each kit agent's description says "Launch only after the user agrees", and
`CLAUDE.md` says to ask before launching any agent. To stop Claude from using an agent at all, a team can add
a deny rule `Agent(<agent-name>)` to `.claude/settings.json` (see `workflow-extension`, if installed).

## 7. Starting an agent

| How | Example |
|---|---|
| By name in a prompt (recommended) | "Use the code-scout agent to find where the county weights are computed." |
| `@` in the prompt box | Type `@`, pick the agent from the list, and write the request. Claude runs that agent for the task |
| Automatically | Claude chooses an agent whose description fits (see section 6) |

Each run is a separate set of model calls, and several agents at once multiply the cost, so the kit
launches one at a time unless the user asks for more.

## 8. An agent is not found or does not behave

1. **Is the file in the right place?** `.claude/agents/<name>.md` in the kit folder (the folder open in the
   Code tab, holding `CLAUDE.md`; not a project folder under `research/`), or `~/.claude/agents/` for
   personal agents. Type `@` to see the list.
2. **Does the frontmatter parse?** `---` on line 1, a closing `---`, both `name:` and `description:`
   present, no tabs. A file with no `name`, or whose YAML does not parse, is skipped without a message. Use
   the folded form (`description: >-` with the text indented on the next lines) for long descriptions, and
   keep angle brackets out of the description.
3. **Was the agents folder new?** If `.claude/agents/` was created during the session, start a new one.
4. **Is another agent with the same name winning?** An organization agent wins over the kit's. The kit's
   agent wins over a personal one.
5. **It ignores the kit's rules:** check that the file does not set `omitClaudeMd`, and that the session was
   opened on the kit folder.
6. **It cannot do something it needs** (run a script, write its report): its `tools` list is missing the
   tool, or names it with a typo.
7. **It does things it should not:** remove the tool if possible. Otherwise, sharpen the "may and may not
   touch" section, and consider a protection in settings (`workflow-extension`, if installed).
8. **It does not follow a skill:** check the skill is in its `skills:` list and spelled as its folder name.
