# Mechanisms in detail

Read this when choosing between two close mechanisms, when drafting anything other than a skill or an agent
(those have their own skills), or when testing. Each section says what the mechanism is, its format, its
cost, how to test it, and its traps. Facts come from the Claude Code documentation (code.claude.com,
retrieved 2026-11-17 and 2026-11-25); those marked **check in your version** were unclear or untested on a
team laptop, so confirm them before relying on them.

Show the user every change to a shared file below, and every edit to an existing skill, as a proposed change.
Apply it only with their explicit approval. Before applying it, save a before-copy with a shell copy in the
extension project's `inputs/` folder. In git mode, commit the file first instead of saving a before-copy
(`SKILL.md`, "Where the work lives"). Some of these files are protected by the kit itself: Claude Code asks
the user before Claude's own file tools edit `CLAUDE.md`, `.claude/settings.json` or anything in
`.claude/hooks/`, in every permission mode. A shell command that writes them may not ask
(`.claude/hooks/README.md`, "Known gaps (accepted)"), so make these edits with the file tools only.

## 1. A line in `CLAUDE.md` (or its Team settings)

**What it is.** `CLAUDE.md` in the kit folder is read at the start of every session, by the main
conversation and by every helper agent. Claude Code also loads any `CLAUDE.md` in folders above the kit
folder, and a personal `CLAUDE.local.md` beside it. When they disagree, Claude is left to guess, so keep
team rules in the kit's file. A team choice (a language, a folder layout, git or not) goes in the Team
settings block, which `/kit-setup` can fill in.

**Format.** Match the file's style: a bold "Always" or "Never" rule, then a "Why:" sentence.

```markdown
- **After a script writes an Excel table, run the export check on it** (newest letter of
  `tools/check_excel_export_*.R`, from the kit folder) and report the result.
  Why: exports can silently drop or round values.
```

**Cost.** Every line costs context in every session, for everyone. Keep additions to one to three lines,
and keep the file under 200 lines (longer files are followed less reliably). A rule longer than that, or one
that applies only sometimes, belongs in a skill or a path-scoped rule.

**Test.** Start a new session on the kit folder (edits to `CLAUDE.md` apply from the next session).
`/context` shows what is loaded (**check in your version** that it names `CLAUDE.md`). Give a task where the
rule should apply and one where it should not.

**Traps.** Put the rule in one place only: the same rule in `CLAUDE.md` and a skill will drift apart. Never
run `/init`: it would rewrite `CLAUDE.md` around code-base conventions. If someone ran it, decline its
suggestions. The rules under "Integrity rules (keep these)" are the kit's floor: change Team settings and
kit defaults, not those.

## 2. A path-scoped rule

**What it is.** A Markdown file in `.claude/rules/` whose frontmatter has a `paths:` list of file patterns.
Claude loads it only when it works with a matching file. (A rules file without `paths:` loads every session,
like `CLAUDE.md`; the kit does not use those.)

```markdown
---
paths:
  - "**/*.sas"
---
When a SAS program writes to Excel, write a new workbook under `output/tables/`, never into an existing one.
Why: workbooks often hold official tables, and an overwritten sheet cannot be recovered.
```

**Good for.** Rules for one language or one folder (`**/*.sas`, `**/*.do`, `legacy_code/**`). Cheaper than
`CLAUDE.md` because it loads only when relevant.

**Test.** Start a new session. Work on a matching file and confirm the rule is followed. Work on a
non-matching file and confirm the rule is not mentioned.

**Check in your version.** That patterns resolve from the kit folder as expected when it is not a git
repository.

## 3. A script

**What it is.** A saved, tested program that does the same thing every run. Same every time means a script;
judgment means a skill.

**Format.** Follow `coding-standards`: the standard header, file names and versions, printed checks,
versions at the end. A script meant for one project lives in that project's `scripts/`. A script that
several projects reuse is a **tool**. It lives in the kit's top-level `tools/` folder, promoted there when a
second project needs it. A tool:

- takes its input and output paths as arguments rather than assuming a project layout
- prints its checks
- ends with a clearly marked `ERROR:` line when a check fails

For its naming, its `OWNER:` line and how to run it from the kit folder, see `tools/README.md`. Its log goes in the
project's logs folder (Team settings in `CLAUDE.md`; default `output/logs/`), as for any script.

The project's `SESSION_NOTES.md` names the tool and the letter it ran.

**Cost.** No context cost per turn. Someone has to keep it working when inputs change, so name an owner.

**Test.** One input known to pass and one known to fail (for example a copy of a good export with one cell
changed by hand). Read every printed check. Claude remembers to run it only if something tells it to: pair
the script with a one-line pointer in `CLAUDE.md`, a path-scoped rule, or a step in a skill.

## 4. A skill

**What it is.** A folder in `.claude/skills/` with a `SKILL.md`: guidance Claude loads when a request
matches its description. Build it with `skill-authoring`; this section only helps decide.

**Choose a skill over a script** when two careful people would do the task differently depending on the
situation. **Choose it over `CLAUDE.md`** when the guidance is longer than a couple of lines or applies only
to some tasks. **Choose it over an agent** when the user wants to steer step by step, or the work is small.

**Prefer extending an existing skill** when the inventory found one whose description already covers part of
the need. A personal variation goes in a personal skill with its own name (`~/.claude/skills/`), never in a
copy of a team skill: a personal skill with the team skill's name replaces it for that person.

**Cost.** The name and description are always visible to Claude (small); the body loads only when used.

## 5. A custom agent

**What it is.** A file `.claude/agents/<name>.md` that Claude runs as a separate helper with its own
instructions, tools and context window. Build it with `agent-authoring`.

**Choose an agent** only when the separation is the point: a search that would flood the conversation with
file contents, a review that must be independent of whoever wrote the work, or long multi-file work that can
be briefed fully up front. Guidance text belongs in a skill, even if it is long.

**Cost.** Every run uses more of the plan and happens out of the user's direct view. Claude asks before
launching a kit agent for this reason (`CLAUDE.md`, "Helper agents").

**Enforcement.** An agent's `tools` list is its own hard limit: an agent without `Write`, `Edit` and a shell
tool cannot change files. The kit's permission rules and guards apply inside agents as everywhere.
Everything else in its instructions is followed, not enforced.

## 6. Permission rules and protected folders

### Permission rules in `.claude/settings.json`

`.claude/settings.json` in the kit folder holds the kit's permission rules, under `permissions.ask` (Claude
Code asks the user first) and `permissions.deny` (Claude Code refuses). Claude Code checks rules in the order
deny, then ask, then allow, in every permission mode. An `ask` rule prompts even in Auto mode, and "Yes,
and don't ask again" cannot silence it. Rule shapes the kit uses:

| Rule | Matches |
|------|---------|
| `Bash(git push *)`, `PowerShell(git push *)` | A command and anything after it, in each shell. Write both: Windows uses PowerShell, a Mac uses Bash |
| `Edit(**/legacy_code/**)` | Claude's own file writes (`Write` and `Edit`) to a `legacy_code` folder at any depth |
| `Read(.pgpass)` | Reading a file of that name anywhere under the kit folder |
| `Read(~/.pgpass)` | Reading that file in the user's home folder |
| `WebFetch(domain:example.org)` | Fetching pages from that website |
| `Agent(<agent-name>)` | Launching that agent (as a deny rule: never) |

**Good for.** "Always ask me before X" and "never X", when X is a command, a file, a website or an agent.
Use `ask` by default: a false alarm costs one click, while a `deny` tempts the model to look for another
route. Keep `deny` for things that are never legitimate in the team's work.

**Format.** Show the whole changed array in the proposal. Keep the file valid JSON: a missing comma breaks
every rule in it. After the edit, read it back and check that it parses: a read-only
`Get-Content .claude\settings.json -Raw | ConvertFrom-Json` in PowerShell, or `python3 -m json.tool
.claude/settings.json` on a Mac. Never add `defaultMode`, `disableAutoMode` or `autoMode`. The kit is
designed for the user's own choice of mode, and a project file cannot set Auto mode anyway.

**Test.** Claude Code picks up the change in the running session. Ask Claude to do the covered thing and
see the prompt or the refusal. Then try a near miss that should not be caught.

**Traps.** A rule sees the command as written, not what a script does when it runs. `Edit(...)` and `Read(...)`
ask rules cover Claude's own file tools. Whether they also catch shell commands (`Set-Content`, `>>`,
`cat`, `Get-Content`) is **check in your version**, which is why the kit's guards also watch shell commands
that change originals. Never loosen or remove a kit rule without the kit maintainer, and explain the
trade-off first (README, "Making it yours").

### Another folder of originals

To protect a further folder of originals (for example `legacy_code/`), make **two** edits, because Claude
can change a file in two ways:

1. a line `legacy_code/` in `.claude/hooks/protected-paths.txt`, which the kit's guard scripts read to catch
   shell commands that overwrite, move or delete existing files there
2. an ask rule `Edit(**/legacy_code/**)` in `.claude/settings.json`, which catches Claude's own file tools

`/kit-setup` makes both edits for you. Test on a throwaway file you create in that folder for the test, never
on an original: one shell copy over it and one write to it with Claude's file tools should both prompt. Answer
No to both, then delete the throwaway file yourself.

### Personal settings

One person's preferences go in files only they use, in the kit folder: `CLAUDE.local.md` for instructions,
`.claude/settings.local.json` for permission rules (Claude Code writes the latter itself when someone picks
"Yes, and don't ask again"). Keep both out of git (the kit's `gitignore.example` lists them). Rules for Auto
mode's classifier (`autoMode`) are ignored in project files. A person can add them in their own
`~/.claude/settings.json`, and an organization in its managed settings.

## 7. A hook (the kit's guard scripts)

**What it is.** A command that Claude Code runs automatically at a point in its work, most usefully just
before a tool call (`PreToolUse`), where it can say nothing, ask the user, or refuse. The kit ships two:
`.claude/hooks/guard.ps1` for the PowerShell tool and `.claude/hooks/guard.sh` for the Bash tool, registered
in `.claude/settings.json`, sharing `.claude/hooks/protected-paths.txt`. `.claude/hooks/README.md` says what
they check, how to change them and how to run their test battery.

**Recommend a change only when** all three hold:

- an instruction has demonstrably failed on real work
- the rule matters (data protection, originals being overwritten)
- a permission rule (section 6) cannot express it, for example because the check depends on whether a file
  already exists, or on what a `cmd /c "…"` or `bash -c '…'` body does

Involve the kit maintainer (named in Team settings in `CLAUDE.md`) before drafting. Never add a hook
to a skill's or an agent's frontmatter: keep every hook in `.claude/settings.json`.

**Design rules the kit's guards follow** (a new check must follow them too):

- **Both shells.** Every check exists in `guard.ps1` (Windows PowerShell 5.1, ASCII only) and in `guard.sh`
  (bash 3.2 on a Mac and Git Bash on Windows), so Windows and Mac stay protected alike.
- **Fail open.** Any error, unreadable input or timeout prints nothing and exits 0, so the guard lets the
  command through to the permission mode instead of blocking all work. A guard is therefore never the only
  line of defense.
- **Ask by default.** Refuse only what is never legitimate: downloading code and running it straight away,
  hidden (encoded) commands and requests for administrator rights. A refusal tempts the model to try another
  spelling.
- **Match command words, never raw text,** so prose in commit messages, `echo` text and search patterns is
  never caught.

**Test, on Windows PowerShell 5.1 and on macOS:** add cases to the battery in `.claude/hooks/tests/`
(a call it must stop, a call it must allow, a near miss) and run it as `.claude/hooks/README.md` says. Then
make one live try in a new session.

**Traps.** A hook entry with a typo is dropped and a matcher that names no real tool never fires, so a rule
can look installed and do nothing: always test that it catches what it should. A slow guard slows every
command; keep it fast, with no network calls.

## 8. Connectors and MCP servers (briefly)

A connector or MCP server links Claude to an outside tool or data source (a database, a ticket system, a
drive). The Desktop app lists connectors in its settings; a project can also configure servers in
`.mcp.json`. Either adds software to install and maintain, and data may leave the laptop. For most research
teams it is rarely the right answer. If it comes up, involve the kit maintainer and IT, and prefer a script
that reads an export.

## 9. Combinations that work well

| Combination | When |
|-------------|------|
| Script plus a one-line pointer | A deterministic check Claude must remember to run |
| Skill that runs a script | Mostly judgment, with a mechanical step inside it |
| Agent that follows a skill | An independent review that applies the team's rubric (list the skill under the agent's `skills:`) |
| Path-scoped rule plus a skill | A short always-relevant rule for a file type, with the long guidance on demand |
| Ask rule plus a `CLAUDE.md` line | A prompt, plus the reason, so Claude explains the action when it asks |
