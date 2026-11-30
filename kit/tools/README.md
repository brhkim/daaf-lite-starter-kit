# The `tools/` folder

Scripts that several projects reuse live here, next to `research/`, such as a check run on every Excel export.
A script that only one project needs stays in that project's `scripts/` folder. A project's script is promoted
here only when a second project needs it, and a check built with the `workflow-extension` skill to run on every
project's work starts here. Either way, it goes through `workflow-extension`: Claude proposes the tool, the kit
maintainer (named in the Team settings in `CLAUDE.md`) approves it, and it is tested on real work.

## Naming and versions

Tools are named `slug_<letter>.<ext>`, with no run-order number, because they belong to no single project:
`check_excel_export_a.R`. Lettered versions work as for any script: once a tool has run, it is never edited. A
change is saved as the next letter (`check_excel_export_b.R`), with a header line saying what changed and why,
and every earlier letter is kept, because projects may have used it.

In git mode (when the Team settings say git), a tool keeps a stable name without a letter
(`check_excel_export.R`) and is edited in place; a project that used it records the commit instead of the
letter.

## Header, owner and arguments

Every tool starts with the standard header from the `coding-standards` skill, plus an `OWNER:` line naming the
person who approves changes to it (until a name is written, the kit maintainer). A tool never hard-codes a
project path: it takes its input and output paths as arguments, and its `INPUTS:` and `OUTPUTS:` lines say which
argument is which. It prints its checks and ends with a clearly marked `ERROR:` line when one fails.

```r
# check_excel_export_a.R : compare an exported workbook with the CSV it was made from (2026-11-05)
# INTENT:   Report every number in the workbook that differs from the CSV it came from.
# INPUTS:   argument 1, the workbook (.xlsx); argument 2, the source table (.csv)
# OUTPUTS:  none; prints each comparison, then ERROR: on any mismatch
# ASSUMES:  one table per sheet, with the same columns as the CSV; numbers rounded to the digits the CSV shows.
# OWNER:    <name>
# CHANGED FROM PREVIOUS VERSION: none (first version).
```

## Running a tool

Unlike a project's scripts, a tool runs from the kit folder (the folder open in the Code tab), with paths into the
project as arguments. Like every script, it keeps a log: in that project's logs folder (Team settings in
`CLAUDE.md`; default `output/logs/`), named after the tool and the file it checked. On Windows, `cmd /c` writes
the log as plain text:

```powershell
cmd /c "Rscript tools\check_excel_export_a.R research\2026-11-04_Topic\output\tables\03_rates_b.xlsx research\2026-11-04_Topic\output\tables\03_rates_b.csv > research\2026-11-04_Topic\output\logs\check_excel_export_a_03_rates_b.log 2>&1"
```

On macOS or Linux:
`Rscript tools/check_excel_export_a.R research/2026-11-04_Topic/output/tables/03_rates_b.xlsx research/2026-11-04_Topic/output/tables/03_rates_b.csv > research/2026-11-04_Topic/output/logs/check_excel_export_a_03_rates_b.log 2>&1`.
Read the log after the run. The `coding-standards` skill has the run command for each language.

A project that uses a tool says so in its `SESSION_NOTES.md`, naming the tool and its letter
(`tools/check_excel_export_a.R`), or its commit in git mode, so the result can be rerun with exactly the same
version.
