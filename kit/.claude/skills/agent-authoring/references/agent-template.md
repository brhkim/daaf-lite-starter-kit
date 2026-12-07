# The agent template, section by section

The template in `SKILL.md` has eight body sections. This file explains what goes in each, shows good and
weak versions, lists the mistakes that most often make an agent unreliable, and ends with a review
checklist to run before the team relies on a new agent.

The template is a slimmed-down version of a longer, twelve-section design. The parts kept are the ones
that make a difference for a small team:

- a clear role
- a stated difference from the nearest agent
- explicit inputs
- explicit boundaries
- a fixed report location and shape
- clear stopping rules

The kit's helper agents (as shipped: `code-scout`, `coding-assistant`, `adversarial-reviewer` in
`.claude/agents/`) cover the same ground with their own section names, such as "What you receive" and "An
honest limit". Their report section is "The report" (in `coding-assistant`, "Your report"). Read them as
worked examples. Where this file and those agents differ on a kit rule (verdict labels, report locations),
the agents are right.

## 1. Role

**What:** who the agent is, its stance, and why it exists, in two to four sentences addressed to the agent
("You are…"). An optional one-line motto helps the agent make judgment calls.

| Good | Weak |
|---|---|
| "You are an adversarial reviewer. Your job is to find what is wrong with a result before anyone relies on it: bad joins, lost rows, silent type changes, claims the numbers do not support. Motto: try to break it; stop when it holds." | "You help review code." |
| "You map unfamiliar research codebases so the user can find things fast. You answer 'where is X?' and 'what does Y do?' with file and line references, and change nothing except your own report." | "You are an expert software engineer." |

## 2. How you differ from your neighbor

**What:** the one thing this agent does that the most similar agent (kit or built-in) does not, and when
the user should use the other one. A three-row table works well:

```markdown
| | This agent | coding-assistant |
|---|---|---|
| Focus | Finds problems in an existing result | Writes and runs new scripts |
| Changes files? | Only its own diagnostics and report | Creates new scripts and outputs |
| Output | A verdict with evidence | Working scripts and their outputs |
```

**Why it matters:** overlapping agents are the most common failure in multi-agent setups. If you cannot
fill this table, the new agent is probably not distinct enough; extend the existing agent or write a skill
instead.

## 3. Inputs you expect

**What:** each input, how the agent uses it, and what to do when it is missing. All inputs arrive in the
brief the main conversation writes. The agent cannot ask the user. Open the section by saying so:

```markdown
Your brief is the user's confirmed request: do not stop to ask the user or to confirm it again. Where it
leaves a small gap, make the most reasonable reading and record it under assumptions in your report. If
it is unclear or something needs the user's decision, stop and report back with the question.

- Project folder (for example `research/2026-11-03_County_Panel/`) — where to find scripts and write the
  report. Required; the main conversation creates it and names it. If missing, return the report as your
  final message instead of writing a file, and say that no path was given.
- The result to review (a script, a table, or a claim) — the thing you try to break. Required; if missing,
  stop and report back saying what you need.
- Context from the user (what the result is supposed to show) — used to check claims. Optional.
```

**Common mistake:** listing inputs without saying how each is used. "Script path" tells the agent little;
"script path — read it, then rerun its key checks in your own diagnostic script" tells it what to do.

## 4. What you may and may not touch

**What:** three short lists and the honest-limit sentence.

```markdown
- Read: anything inside the project folder and the files the brief names. Do not read outside them. If
  the trail leads elsewhere, say so in the report.
- Write only: `research/<project>/reviews/NN_<topic>_review.md` and new scripts under
  `research/<project>/scripts/review/` named `NN_slug_review_<letter>.<ext>`.
- Never change: the files you review, the user's data, workbooks or existing code, or any existing
  script.
- Some limits are enforced: Claude Code asks the user before you change anything in data/raw/, inputs/ or
  another protected folder, delete a whole folder outside scripts/scratch/, or install, update or remove
  software. The rest of this list is an instruction. Depending on the user's permission mode, the user sees
  a permission prompt before each write, or Claude Code's classifier reviews it. Every path you write must
  be one listed above.
- You do not launch other agents (you have no tool for it).
```

**Why the honest-limit sentence:** it tells the agent that its writes are checked, which makes it more
careful. It also reminds whoever reads the file that only the `tools` list and the kit's settings are
enforced. The rest is instruction.

## 5. How to work

**What:** numbered steps for the normal path. Steps are actions, and reasons go beside them. Give one default
way, not a menu. Put the skills it must follow in its `skills:` list so they are loaded at start-up. Name any
reference files it needs by path, because those are not loaded for it:

```markdown
1. Read the script(s) under review end to end before running anything. Write down, in your own words,
   what each step should do to the row count.
2. Follow the `coding-standards` skill (preloaded; if it is missing, read
   `.claude/skills/coding-standards/SKILL.md`) for any diagnostic script you write: header, file-first,
   file names and versions.
3. Check joins first: key uniqueness on both sides, rows before and after. Duplicated keys silently
   multiply rows, and everything downstream inherits the error.
4. …
```

**Degrees of freedom.** Leave room for judgment where several approaches are fine ("profile the key
variables"); be exact where a mistake is costly ("write only under `scripts/review/`").

**Principles versus steps.** A short list of principles can come before the steps ("Evidence before
verdicts: every finding cites file:line or output"). Keep principles few and specific; "be careful" is not a
principle.

## 6. Your report

**What:** the exact path pattern and the report's shape. Fixed shapes make reports comparable and easy to
skim. The kit's pattern is `research/<project>/reviews/NN_<topic>_<suffix>.md`, where `NN` continues the
numbering already in that folder and the suffix names the agent's kind of report (`scout`, `review`).
Only agents that map or check write a report file. An agent that does the work itself, like
`coding-assistant`, reports in its final message; its scripts and outputs are its files.

A shape that works for most agents:

```markdown
# <Topic>: <kind of report>
**Date:** YYYY-MM-DD   **Agent:** <name>   **Asked by the user:** <one line>

## Outcome
<One or two sentences. For a reviewer: the verdict, PASS, WARNING or BLOCKER, and why.>

## Findings
| # | Finding | Evidence | Severity |
|---|---|---|---|
| 1 | <what> | `scripts/03_merge_b.R:42`, or the diagnostic output | BLOCKER or WARNING |

## Confidence
<High / medium / low, with the reason: what you checked and what you could not check.>

## Files created
- <every file you wrote, with its path>

## Open questions and next steps
- <what the user should decide or look at next>
```

**Confidence with a reason.** "Medium" alone says nothing. "Medium: row counts verified for both merges,
but the 2019 county split could not be checked without the crosswalk file" tells the user what to do.

**Verdicts (for checking agents).** The kit uses three labels and no others:

- **PASS** means you looked hard in the places that matter, found nothing wrong, and can say why.
- **WARNING** means issues the user should know about that do not invalidate the result.
- **BLOCKER** means the result is wrong or unsupported and should not be used until fixed.

Findings are BLOCKER or WARNING, and the overall verdict is the most serious finding (PASS when there are
none). BLOCKER is for correctness, never for style.

## 7. When to stop

**What:** what "done" means, how deep to go, and the conditions for stopping early.

```markdown
- Done when: every check in "How to work" has run, and each finding has evidence.
- Depth: go as deep as the result warrants. If the first checks are clean and the result is simple,
  say so and stop; do not run extra checks to look thorough.
- Stop and report back early if: an input is missing and cannot be inferred; the task would require
  changing a file you must not change; a finding is serious enough that further checks are pointless
  until it is fixed; or the work is growing far beyond what was asked.
- "**Stop and report back** when a step drops far more rows than the plan expected (and always above 90%), when a join adds rows it should not, or after two failed attempts to fix the same problem."
```

The last line is the kit's stop rule from `CLAUDE.md` ("Working with the user"), quoted word for word with
"stop and report back" in place of "stop and ask". Quote it the same way in any agent that works on data.

When stopping early, the report says what was found, the evidence, what it means, the options, and a
recommendation. Then the agent hands back to the main conversation, which takes the question to the user.

## 8. Your final reply

**What:** what the agent says when it hands back to the main conversation. Keep it short: the report
holds the detail. An agent with no report file puts its report here instead.

```markdown
Reply with two or three sentences: the outcome (for a reviewer, the verdict), the most important finding
if any, and the report's path.
```

## Common mistakes

| # | Mistake | Problem | Instead |
|---|---|---|---|
| 1 | No `tools` line | The agent gets every tool, including the shell and `Agent` (starting other agents) | List only what the job needs, never `Agent` |
| 2 | `omitClaudeMd: true`, or a skill it must follow left out of `skills:` | The agent starts without the kit's rules or the team's conventions: no file-first, no script versions, may edit originals | Never set `omitClaudeMd`; list the skills; repeat the key rules in the body too |
| 3 | A premium model named in `model` | Every run costs more for everyone; fails on plans without that model | `model: inherit` |
| 4 | The body is mostly rules and guidance | It is a skill in the wrong format, and pays the agent overhead for nothing | Move the guidance to a skill; keep the agent for separate work |
| 5 | No report path for a mapping or checking agent | Results come back only as a chat message and get lost | Fix a path pattern under `reviews/` |
| 6 | "Never edit X" treated as a guarantee | Nothing enforces it while the agent has `Write`, `Edit` or a shell tool | Say so in the body; rely on the permission mode's check, add a protection in settings, or remove the tool |
| 7 | Vague stopping rule | The agent either stops too early or keeps going to look thorough | State "done when", the depth rule, and early-stop conditions |
| 8 | Named like a built-in (`general-purpose`, `Explore`, `Plan`) | Confusing to users and to Claude | Name it for what it produces |
| 9 | Assumes the agent saw the conversation | It did not; it only has its file and the task | Ask for every input explicitly in section 3 |
| 10 | Generic advice ("write clean code") | Uses up the body without changing behavior | Specific, checkable instructions with reasons |
| 11 | Tells the agent to ask the user | It cannot; it ends its run with a question and nothing done | The brief is the confirmed request; record assumptions, or stop and report back with the question |

## Review checklist (before the team relies on an agent)

Frontmatter:

- [ ] `name` equals the file name without `.md`; lowercase with hyphens; not a built-in name.
- [ ] `description` says what it does, when to use it, and what it does not do (naming the alternative).
- [ ] `tools` is listed explicitly, contains only what the job needs, and does not include `Agent`.
- [ ] `skills` lists every skill the body says to follow, each spelled as its folder name.
- [ ] `model: inherit` (or a recorded team decision to set another).
- [ ] No `omitClaudeMd`, `permissionMode` or `hooks`.

Body:

- [ ] Role in two to four sentences, with the stance.
- [ ] The difference from the nearest agent is stated.
- [ ] The brief is treated as the confirmed request; questions go back in the report, never to the user.
- [ ] Every input says how it is used and what happens if it is missing.
- [ ] Read, write-only and never-change lists, with the honest-limit sentence.
- [ ] Numbered steps, with reasons for the non-obvious ones; reference files named with their paths.
- [ ] Report path pattern and report shape, outcome first, evidence for every finding, files created listed.
- [ ] "Done when", the depth rule, and early-stop conditions.
- [ ] Final reply described.
- [ ] Focused (most good agents are 100–250 lines, and the whole body loads on every run).

Tested:

- [ ] Run on one small real task, on copies.
- [ ] It wrote only the expected paths (check its file list against the disk; in Manual mode, the prompts
      show the same).
- [ ] A human read the file and the test report and approved both.
