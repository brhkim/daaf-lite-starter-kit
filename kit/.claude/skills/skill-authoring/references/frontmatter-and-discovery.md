# Frontmatter and discovery

How Claude Code finds skills, which frontmatter keys this kit uses, how to write a description that gets the
skill chosen, and how to diagnose a skill that is missing or ignored. Facts here come from the Claude Code
documentation page "Extend Claude with skills" (code.claude.com, retrieved 2026-11-17). Claude Code changes
quickly; where something is marked **check in your version**, confirm it with `/skills` or `/context` before
relying on it.

## 1. Where Claude Code looks for skills

| Location | Path | Who gets it |
|---|---|---|
| Project (this kit) | `.claude/skills/<name>/SKILL.md` in the folder open in the Code tab, and in each folder above it up to a git repository's root | Everyone who opens this kit folder |
| Personal | `~/.claude/skills/<name>/SKILL.md` (on Windows, `%USERPROFILE%\.claude\skills\<name>\SKILL.md`) | Only you, in every project on this computer |
| Organization | Set up by an administrator through managed settings | Everyone on managed machines |
| Nested | `<subfolder>/.claude/skills/<name>/SKILL.md` below the open folder | Loads only once Claude reads or edits a file in that subfolder |
| claude.ai account | Skills enabled for your claude.ai account | Sessions signed in with that account. `/skills` lists them under "claude.ai sync" |

When two skills share a name, an organization skill wins over a personal one, and **a personal skill wins over
the project (team) skill**. A team skill keeps its short name over a skill synced from claude.ai, which is
then listed under its full name.

What this means in practice:

- **Team skills go in `.claude/skills/<name>/`** in the kit folder (the folder open in the Code tab, holding
  `CLAUDE.md`), never in a project folder under `research/`, where a skills folder loads only partway through
  a session.
- **Personal skills go in `~/.claude/skills/<name>/`**, with their own names. A personal skill named
  `coding-standards` silently replaces the kit's `coding-standards` for that person, in every kit folder.
- **Avoid two reserved folder names:** `synced` and anything starting with `anthropic-skills`. Claude Code
  skips them.
- **Avoid the names of built-in commands** (`/context`, `/skills`, `/status` and so on): a skill with such a
  name replaces the built-in command, which confuses everyone.
- **Live reload.** Claude Code watches `.claude/skills/` and `~/.claude/skills/`, so a new or edited skill is
  picked up in the running session. Only a skills folder created after the session started needs
  `/reload-skills`.

## 2. Frontmatter keys

The frontmatter is the block between two `---` lines at the very top of `SKILL.md`. Claude Code reads it only
when the opening `---` is the file's first line. Otherwise the whole file, markers included, becomes the
skill's text. If the YAML does not parse, the skill still loads, but with no fields set, so Claude cannot
match its description. A key Claude Code does not recognize is ignored without an error, so a misspelled key
simply does nothing.

| Key | Claude Code's rule | This kit's rule |
|---|---|---|
| `name` | Optional; defaults to the folder name; sets the `/` command | Always set; lowercase letters, digits and single hyphens only; exactly the folder name. This is the portable form other tools accept too |
| `description` | Recommended; drives automatic selection; cut at 1,536 characters in the listing | Required; at most 1,024 characters (the limit other tools use); what it does, when to use it, when not to (naming the neighbor) |
| `argument-hint` | Text shown while typing `/<name>` | Use when the skill expects an argument: `[dataset or file name]` |
| `user-invocable` | Default `true`; `false` hides it from the `/` menu so only Claude can start it | Leave unset unless the skill is only background knowledge |
| `disable-model-invocation` | Default `false`; `true` means only the user can start it with `/<name>`, its description is not shown to Claude, and helper agents cannot preload it | Use for skills that should never start on their own, such as a release checklist |
| `license` | Accepted, not acted on | Kit skills: `MIT`. Team skills may omit it |
| `allowed-tools` | Pre-approves the listed tools for the turn that invokes the skill, even in an untrusted folder | **Never use.** It skips the prompts the kit relies on |
| `hooks` | Registers hooks when the skill runs, for the rest of the session | **Do not use in team skills.** Hooks live in `.claude/settings.json`, in one reviewed place |
| `context: fork` (with `agent`) | Runs the skill in a separate helper agent | **Do not use in team skills.** It launches an agent without the user's agreement, and the agent cannot ask the user anything |
| `when_to_use`, `paths`, `model`, `effort`, `arguments`, `shell`, `metadata`, `compatibility` | Documented; see the Claude Code skills page | Not used in this kit. Add one only for a reason you can write down |

Put the owner, date and versions in the "About this skill" footer, where both people and Claude read them.

### Name rules, with examples

| Name | OK? | Why |
|---|---|---|
| `sas-conventions` | Yes | |
| `review-table-checks` | Yes | |
| `SAS-Conventions` | No | Uppercase |
| `sas_conventions` | No (for this kit) | Claude Code may accept it, but other tools may not |
| `-sas` or `sas-` or `sas--style` | No | Leading, trailing or doubled hyphen |
| `context` or `status` | No | Replaces a built-in command |
| `explore` or `plan` | Avoid | Same name as a built-in agent; confusing in prompts |

### Writing a description that gets the skill chosen

Claude chooses skills by reading the skill listing, which holds every skill's name and description, and
matching it against the request. The description must contain the words people actually use.

A recipe, in this order:

1. **What it is**, in one sentence, in the third person: "Team conventions for…", "Checks a new
   dataset for…".
2. **Triggers:** the tasks, file types and everyday phrases. "Use when writing, editing, running or
   reviewing any .sas program or its log."
3. **Boundaries:** "Not for script headers or versioning: use `coding-standards`."

Lean slightly toward over-triggering: a description that is too modest is the most common reason a skill
is never used. Keep it to about 700 characters (the kit's own target; its hard limit is 1,024), with the key
use case first, and do not pad. Why the length matters:

- **The listing has a budget.** Claude Code fits the whole listing into a share of the context window. When
  there are too many skills, it drops descriptions (keeping only the names), starting with the skills used
  least, and a skill without its description is rarely chosen. This kit raises the share to 3% with
  `"skillListingBudgetFraction": 0.03` in `.claude/settings.json` (the default is 1%). **Check in your
  version:** the Skills row of `/context` shows how large the listing is after the budget is applied.
- Every description is in context on every turn, so long ones use more of the plan and blur the trigger words.

Before and after:

```yaml
# Before: too short, no triggers, no boundaries
description: Helps with Excel.

# After
description: >-
  Reads and writes the team's checking workbooks from R or Python: finding the right sheet and cell,
  writing values without breaking formulas, and checking every value landed where expected. Use when a
  task mentions a checking workbook, a summary table, copying results into Excel, or a .xlsx file in
  output/tables. Not for building charts: use ggplot2. Not for a fixed, identical monthly copy
  job: write a script following coding-standards.
```

### YAML pitfalls

| Problem | Breaks | Works |
|---|---|---|
| Colon followed by a space inside an unquoted value | `description: Use for: SAS logs` | Use the folded form `description: >-` and put the text on the next lines, indented |
| Quotes inside a quoted value | `description: "Say "hello""` | Use `>-` folded form |
| Tabs for indentation | (tab characters) | Spaces only |
| Frontmatter not on line 1 | A title line above `---` | `---` must be the first line of the file |
| Angle brackets in the description | `Use <file>` | Claude Code shows them as `&lt;` and `&gt;`, and some tools reject them; write "a file name" or `[file]` instead |

The folded form (`>-` followed by indented lines) is the safest choice for every description: it allows
colons, quotes and long text, and joins the lines into one paragraph.

## 3. Commands for working with skills

| Command | What it does |
|---|---|
| `/skills` | Lists the skills Claude Code found, grouped by where they come from. Highlighting a skill and pressing Space changes whether Claude sees it. The choice is saved in `.claude/settings.local.json`, for you only. **Check in your version** that it opens in the Code tab, where commands with no argument form can reply "isn't available in this environment". If it does not, ask Claude "What skills are available?" instead |
| `/<skill-name>` | Uses that skill for this message, whatever the description says. Several can be named in one message |
| `/reload-skills` | Picks up a skills folder that did not exist when the session started |
| `/context` | Shows what fills the session's context, including the size of the skill listing (**check in your version** that it names each skill) |
| "What skills are available?" | Asking Claude in plain words shows what it can see in the listing |

## 4. Diagnosing a missing or ignored skill

Work down this list:

1. **Is the file where Claude Code looks?** The path must be `.claude/skills/<name>/SKILL.md` in the kit
   folder (the folder open in the Code tab), not inside a project folder under `research/`. The file name is
   exactly `SKILL.md`, in capitals. If you opened a project subfolder in the Code tab instead of the kit
   folder, the kit's skills still load from the parent only inside a git repository. Open the kit folder.
2. **Does the frontmatter parse?** `---` on line 1, a closing `---`, `name:` and `description:` present,
   no tabs. When in doubt, rewrite the description in the `>-` folded form.
3. **Does `name` equal the folder name?** `sas-conventions/SKILL.md` must say `name: sas-conventions`. A name
   with `<`, `>` or odd spaces is refused.
4. **Is the description too long, or dropped from the listing?** Over 1,024 characters breaks the kit's rule.
   With many skills installed, low-use descriptions are dropped from the listing (section 2). Count it, and
   check `/context`.
5. **Is another skill with the same name winning?** A personal skill in `~/.claude/skills/` replaces the
   team's. `/skills` shows where each comes from.
6. **Is it switched off?** In `/skills`, a skill set to "off" or "user-only" is hidden from Claude.
7. **Was the skill already loaded in this session?** An invoked skill's text stays in the conversation and is
   not re-read. Test edits in a new session.
8. **It loads but is never chosen:** ask Claude "When would you use the `<name>` skill?", compare the answer
   with what you meant, and rewrite the description with the user's own words. In the meantime, `/<name>`
   forces it.
