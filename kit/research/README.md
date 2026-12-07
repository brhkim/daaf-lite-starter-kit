# The `research/` folder

Every piece of work Claude does for you lands here, one **project folder** per project. The layout is the same
in every project, so you, a colleague, or a later Claude session can always find the script that produced a
number. Claude creates the whole layout when it starts a project, so no script fails for want of a folder.

This layout is the kit's default, not a cage. A team that prefers other folder names records them under "Team
settings" in `CLAUDE.md`, the block that holds the team's choices. Claude never moves your existing code to fit
any layout.

## One project folder

```
research/2026-11-03_Caseload_By_Region/
├── SESSION_NOTES.md
├── ADVISORY_OUTLINE_a.md      (only if a formal analysis outline is saved)
├── inputs/
├── scripts/
│   ├── review/
│   └── scratch/
├── data/
│   ├── DATA_DICTIONARY.md
│   ├── raw/
│   └── processed/
├── output/
│   ├── tables/
│   ├── figures/
│   ├── reports/
│   └── logs/
└── reviews/
```

| Folder or file | What goes in it |
|----------------|-----------------|
| `YYYY-MM-DD_Topic/` | The project. The date is the day work began; the topic is a short name in Title_Case or snake_case. |
| `SESSION_NOTES.md` | Where things stand: the question as first asked, current state, decisions with dates, caveats found, open questions, and a handoff (a note that tells the next session where to pick up). |
| `ADVISORY_OUTLINE_a.md` | Only when ad-hoc work grows into a formal analysis and you want the outline saved: approach, data, risks, methods, open questions. A revision becomes `_b`. |
| `inputs/` | Copies of files you hand over (memos, specifications, partner files). Never changed. |
| `scripts/` | The analysis scripts, in run order (see below). |
| `scripts/review/` | Diagnostic scripts written by the `adversarial-reviewer` agent while checking a result. |
| `scripts/scratch/` | Probes (throwaway test scripts) and temporary files. Exempt from versioning, and nothing else may rely on them. |
| `data/DATA_DICTIONARY.md` | What each column means, its units and its missing-value codes, written as the data is learned (by hand or by Claude, never by a script). |
| `data/raw/` | Untouched copies of source data, or a `POINTER.md` saying where data lives when it must stay on a share. |
| `data/processed/` | Data the scripts produce: cleaned, joined, reshaped. |
| `output/tables/` | Finished tables, including new workbooks. Your original workbooks are never saved over. |
| `output/figures/` | Charts and other images. |
| `output/reports/` | Drafts and finished documents: memos, summaries, briefings, Word documents and slide decks. A document you gave Claude, or one someone has edited by hand, is never saved over. A new version is a new file. |
| `output/logs/` | Run logs, named after the script that ran: the printed output of every run, the `.log` and `.lst` files SAS writes, and SPSS's text output. |
| `reviews/` | The helper agents' reports, numbered in the order they were written: `NN_<topic>_scout.md` from `code-scout`, and `NN_<topic>_review.md` from `adversarial-reviewer`. (`coding-assistant` reports in the conversation instead.) |

One folder here is not a project: `research/_kit_changes/`. The `workflow-extension` skill records small
changes to the kit there. It keeps a copy of each changed file from before the change in `inputs/`, and one
dated line per change in `SESSION_NOTES.md`. Claude creates the folder the first time it is needed. Larger
changes get a proposal in a project folder of their own, such as `research/2026-11-05_Extension_Excel_Check/`.

## How scripts are named

By default (no git), scripts are named `NN_slug_<letter>.<ext>`, for example `03_merge_county_rates_a.R`:

- `NN` is the order the scripts run in: `01`, `02`, `03`.
- `slug` says what the script does, in a few lowercase words joined by underscores.
- The letter is the version. Once a script has run, it is never edited. A change is saved as the next letter
  (`03_merge_county_rates_b.R`), with a line at the top saying what changed and why. After `z` comes `aa`.

Outputs are named `<script name>_<descriptor>.<ext>`. They start with the name of the script that wrote them,
letter included, so you can always tell which version produced a file. For example, `03_merge_county_rates_b.R`
writes `output/tables/03_merge_county_rates_b_match_rates.csv`.

**In git mode** (when the Team settings in `CLAUDE.md` say the team uses git), scripts and outputs keep stable
names without a letter. For example, `03_merge_county_rates.R` writes
`output/tables/03_merge_county_rates_match_rates.csv`. Scripts are edited in place, but every run is made from
committed code, and its log records the commit (the saved snapshot in git). So each number still traces to one
exact version. Quick probes go in `scripts/scratch/` and are never committed. Commit code and documentation,
never data or outputs. Once you copy the kit's `gitignore.example` to `.gitignore`, it keeps the data, inputs and
output folders out of the repository.

Claude runs each script from inside its project folder, so the paths in a script (`data/processed/...`,
`output/tables/...`) always point into that project.

A script that several projects reuse is not kept in any one project. It lives in the kit's `tools/` folder, next
to `research/`, and a project that uses it names the tool and its version in `SESSION_NOTES.md`. See
`tools/README.md`.

## Why it works this way

Every reported number should trace back to the exact code that produced it. Without git, the lettered files
are the version history. Every version stays in the folder, and you can open any of them to see exactly what
ran. With git, the commits are the history, and each log names its commit. (If the Team settings do not yet say
whether your team uses git, Claude asks once, when it sets up the first project.)

Keeping inputs untouched means a result can always be rebuilt from the same starting point. Keeping the layout
the same everywhere means nobody has to ask where anything is.

## Your own files stay where they are

Claude reads your existing code and data where they live. It is told never to move, rename or edit these
originals without your explicit approval. It is also told to ask before reading anything outside the kit folder
(the folder open in the Code tab). For files in `data/raw/` and `inputs/`, Claude Code also asks you before
Claude changes them. `.claude/hooks/README.md` says exactly what is enforced. New work goes in a project folder
here.
