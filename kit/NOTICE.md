# Notice

daaf-lite-starter-kit is distributed under the MIT License (`LICENSE`). It contains portions adapted from
**DAAF (Data Analyst Augmentation Framework)**, commit `99ac264` (2026-11-03), a project of Open Augments. DAAF
itself is licensed under the GNU Lesser General Public License, version 3 or later (LGPL-3.0-or-later). Open
Augments LLC, which holds the copyright in DAAF, releases the portions adapted here under the MIT License.
Paths below are relative to the kit folder (the `kit/` folder of the repository).

## Lineage

1. **DAAF** was written for Claude Code running in a Docker container.
2. **daaf-copilot-lite** (Open Augments) adapted the parts of DAAF a research team needs day to day for
   GitHub Copilot CLI on Windows and macOS laptops. It works without containers or hooks and without assuming
   git, and it dropped DAAF's pipeline machinery.
3. **daaf-lite-starter-kit** ports daaf-copilot-lite v0.2 (the 2026-11-25 edition, with its adoptability
   fixes) to Claude Code in the Code tab of the Claude Desktop app. It keeps that kit's rules, skills and
   helper agents, and rewrites the parts that describe the tool itself. It adds a small set of enforced
   protections (permission rules and two guard scripts) and a setup interview.

## Adapted from DAAF (through daaf-copilot-lite)

| File | Adapted from |
|------|--------------|
| `CLAUDE.md` | DAAF's global instructions, boundaries reference and ad-hoc collaboration mode, condensed to the habits that apply to every task; the Team settings block and the integrity-rule wording come from daaf-copilot-lite's `AGENTS.md` |
| `.claude/agents/code-scout.md` | DAAF's `search-agent` (systematic search, file:line evidence, reporting what was not searched) |
| `.claude/agents/coding-assistant.md` | DAAF's `research-executor` (file-first execution, immutable lettered versions, validation that prints its numbers, stop conditions) |
| `.claude/agents/adversarial-reviewer.md` | DAAF's `code-reviewer` (adversarial stance, five review lenses, sleeping bugs, depth only when warranted, PASS / WARNING / BLOCKER) |
| `.claude/skills/research-orchestrator/templates/SESSION_NOTES.md` | The session-notes format of DAAF's ad-hoc collaboration mode |
| `.claude/skills/*/` (ported skills) | The DAAF skill of the same name. Each skill's "About this skill" section states its exact source |

## Ported from daaf-copilot-lite

These files come from daaf-copilot-lite, which wrote them new, and were adapted here for Claude Code. Each one
draws on the DAAF material it names in its "About this skill" section.

| File | Notes |
|------|-------|
| `.claude/skills/research-orchestrator/` (`SKILL.md` and `references/advisory-outline.md`, `agent-briefs.md`, `session-notes.md`) | Drawing on DAAF's ad-hoc collaboration mode and its advisory-outline format |
| `.claude/skills/coding-standards/` (`SKILL.md` and `references/sas.md`, `stata.md`, `r.md`, `python.md`, `spss.md`, `excel-exports.md`) | Drawing on DAAF's Inline Audit Trail and script-execution conventions |
| `.claude/skills/workflow-extension/` | Drawing on DAAF's framework-development mode and its `framework-engineer` agent, combined with the Skills Brainstorming Worksheet and its companion cheat-sheet; rewritten here for Claude Code's mechanisms |
| `.claude/skills/skill-authoring/`, `.claude/skills/agent-authoring/` | Drawing on DAAF's skills of the same name; rewritten here for Claude Code's skill and agent formats |
| `.claude/skills/grant-prospecting/` | A funder-prospecting method and a funder library verified on 2026-11-11 from the funders' own public pages, each fact with its source address |
| `DAAF_LITE_README.md` | Rewritten here for the Claude Desktop app's Code tab and Auto mode |
| `research/README.md` | The folder convention is a simplified form of DAAF's project layout |
| `tools/README.md` | |
| `gitignore.example` | A starter `.gitignore` for teams in git mode; inactive until copied to `.gitignore`. Two lines for Claude Code's personal files were added here |

daaf-copilot-lite's `.github/copilot-instructions.md` and `.github/copilot/settings.json` were not carried
over. The four paste sites that file blocked are now deny rules in `.claude/settings.json`.

## New for daaf-lite-starter-kit

| File | Notes |
|------|-------|
| `.claude/settings.json` | New: the kit's permission rules (deny and ask), its two hook registrations, auto memory off, and the built-in Explore and Plan agents off |
| `.claude/hooks/guard.ps1`, `.claude/hooks/guard.sh`, `.claude/hooks/guard.awk`, `.claude/hooks/protected-paths.txt`, `.claude/hooks/README.md`, `.claude/hooks/tests/` | New, drawing on DAAF's `bash-safety.sh` rule families (deletion, originals, download-and-execute, installs, elevation, destructive git), reduced to a small set of checks that fail open |
| `.claude/skills/kit-setup/` | New: the setup interview that fills in the Team settings and offers to park optional packs |
| `.claude/skills/kit-setup/references/glossary.md` | New: plain definitions of the computing, git, Claude Code and kit terms Claude explains to users |
| `.claude/skills/skill-authoring/references/method-skill-pattern.md`, and the "Onboarding a dataset" steps in `data-source-skill-pattern.md` | New, drawing on DAAF's extension model (data source, methodology and domain-context skills), its Data Onboarding mode (sensitivity gate, four-part profiling, documentation reconciliation, preliminary interpretations confirmed at a checkpoint) and the design tables of its `data-scientist` methodology references |

`LICENSE` is the MIT License. It replaces the LGPL license files DAAF ships.
