# Interview, proposal and notes templates

Read this when running the full interview (SKILL.md Step 2), writing `PROPOSAL_a.md` (Step 5), or recording
the decision (Step 8).

## 1. The interview question bank

The questions follow the sections of the Skills Brainstorming Worksheet, with a few from DAAF's framework
practice added. They are a bank, not a form: ask only those whose answers could change the mechanism or the
design, a few at a time, and skip what the user has already said. Rough notes, bullet points and dictated
answers all work, and the user does not need to answer everything at once.

Tell the user at the start: "Share only files and information you are authorized and comfortable to share
with Claude. For data, describe its structure (column names, codes, row counts) rather than pasting rows."

### Task and intended outcome

- What should this help you do, and when should it be used?
- What would you actually say or type when you want it?
- What should it produce, and for whom?
- What is outside its scope? Describe a situation where it should *not* be used.
- Who on the team will use it, and how often does the situation come up?

### The process and the reasoning (the Walkthrough)

- How would you do this yourself, step by step, if you were doing it right now?
- Why do those steps matter? What judgments or trade-offs guide your decisions?
- Would two careful colleagues do it the same way every time? Where would they differ?
- When should the approach change, or Claude stop and ask you before continuing?

### Knowledge, references and inputs (the Gather)

- Which files, folders, examples, codebooks or websites do you open while doing this?
- What is each one for, and when is it needed: before starting, at a particular step, or only sometimes?
- Can Claude reach them from the kit folder, or do they live on a shared drive? (Reading outside the kit
  folder needs your permission each time.)
- What must be checked against current sources each time, rather than written down as standing guidance?
- What belongs in the reusable piece, and what will you supply fresh each time?

### Coaching, exceptions and gotchas (the Coach)

- What commonly goes wrong, and how should Claude prevent or catch it?
- What would you tell a new hire before handing this over?
- What rules, constraints or exceptions must it respect?
- What should it do when information is missing, uncertain or contradictory?
- Where may it use its own judgment, and where must it never improvise?

### Standards and quality checks

- What does good work look like here: accuracy, completeness, format, level of detail?
- How should the result be checked? What would make you send it back?
- Do you have an example of good work and of bad work, and what makes each one so?

### Constraints (from DAAF's practice)

- Does it touch sensitive or person-level data, or text about people (identifiable, or non-public and
  de-identified)? Where may that data go? If it is not public, or is restricted or confidential, do Team
  settings allow it (`CLAUDE.md`)?
- Which languages and tools are involved: R, Python, Stata, SAS, SPSS, Excel?
- Must it work on Windows and Mac?
- How much plan usage is acceptable per use? (This decides whether an agent is affordable.)
- Who must approve the change, and who will own it afterwards?
- Has this been tried before? What happened? (Check earlier `research/*_Extension_*` folders.)

### Optional: outside sources

- Are there trusted sources online (official documentation, professional standards, practitioner guides)
  worth checking for best practice? If web access is available in this session, offer to look. If not, say
  so and work from the user's material.

## 2. Turning answers into a mechanism

| If the answers say… | Lean toward |
|----------------------|-------------|
| Two careful people would do it identically; the inputs have a fixed shape | A script |
| A short habit that applies to almost every task, or a team choice | A line in `CLAUDE.md` or its Team settings |
| A short rule that matters only for one file type or folder | A path-scoped rule in `.claude/rules/` |
| The steps depend on the situation; the gotchas are the valuable part | A skill |
| It must read many files, or must be independent of whoever did the work | A custom agent (it still usually follows a skill) |
| "Always ask me before X" or "never let Claude do X", with no judgment needed | An ask or deny rule in `.claude/settings.json`; for a folder of originals, also a line in `.claude/hooks/protected-paths.txt` |
| A written rule already exists, was broken on real work, matters, and no rule can express it | A change to the kit's guard scripts, with the kit maintainer |

If a skill is chosen, the Walkthrough, Gather and Coach answers are `skill-authoring`'s three inputs: hand
them over so the user is not asked again.

## 3. Proposal template

Save as `PROPOSAL_a.md` in `research/YYYY-MM-DD_Extension_<Name>/`. A revision after feedback is
`PROPOSAL_b.md`. Keep earlier letters. Keep the proposal to about a page. A one-line change needs only a few
lines.

```markdown
# Proposal: <short name>  (YYYY-MM-DD)

## The need
<One sentence: trigger and outcome, as the user confirmed it.>
Who uses it and how often: <...>

## What already exists
<What the inventory found: already covered / extend X / conflicts with Y / new. Name the files read.>

## Recommended mechanism
<Mechanism, and why it fits, in two or three sentences.>
Lighter options ruled out: <each, with one line on why it would not work.>

## Changes
| File | New or changed | What |
|------|----------------|------|
| <path> | <new / changed> | <one line> |

Proposed change to <shared file>:
    Remove: <exact lines, or "nothing">
    Add:    <exact lines>

Ripple: <other files the change must touch: routing tables, README, counts, neighbors' boundaries.>

## Cost
<Context every turn / plan usage per use / upkeep, in plain words.>

## Test plan
- Real example: <the task, phrased as a colleague would ask it>
- Near miss: <a request that should not trigger it>
- <For a script: a passing and a failing case. For a hook: Windows PowerShell 5.1 and macOS.>

## Owner and undo
Owner: <person or role>.
Undo: <how to remove it; where the before-copies are saved, e.g. inputs/CLAUDE_before_YYYY-MM-DD.md>.
```

## 4. The `SESSION_NOTES.md` entry

Use the template from `research-orchestrator`. For extension work, the decision entry under "Key decisions"
carries these points:

```markdown
- YYYY-MM-DD — <short name>: <mechanism> chosen, approved by <user>. Need: <one sentence>.
  Ruled out: <lighter options and why>. Files: <created / changed, with paths>.
  Before-copies: <paths in inputs/>. Tested: <real example and near miss, and the outcome>.
  Owner: <person or role>. Proposal: PROPOSAL_<letter>.md.
```

Record a declined idea too ("YYYY-MM-DD — hook for X declined: the `CLAUDE.md` rule has held on real work"),
so the same idea is not re-proposed without a new reason.
