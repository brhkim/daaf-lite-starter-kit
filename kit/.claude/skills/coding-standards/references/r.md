# R: running, logs and conventions

Read this when a script is in R. The canonical run command (Windows and Mac) is in `SKILL.md` ("Running
scripts"), shown in R. This file adds what to do when `Rscript` is not found, R environments, and R notes. For
R package syntax, use the R skills (`tidyverse`, `ggplot2`, `fixest`, `r-stats`, `tidymodels`), if installed.

## When `Rscript` is not found

The Windows R installer does not add R to the PATH by default. Use the folder recorded for this computer in
`CLAUDE.local.md` ("Program paths and environments" in `SKILL.md`), or ask the user. R is usually under
`C:\Program Files\R\R-4.x.x\bin\`, or `%LOCALAPPDATA%\Programs\R\R-4.x.x\bin\` when it was installed without
administrator rights. Put that folder at the front of the PATH inside the same command. This lasts only for
the current shell:

```powershell
Push-Location research/2026-11-04_Topic; $env:Path = "C:\Program Files\R\R-4.5.1\bin;$env:Path"; cmd /c "Rscript scripts\03_merge_b.R > output\logs\03_merge_b.log 2>&1"; Pop-Location
```

## R environments

If a project uses an R environment (for example renv), record it as "Program paths and environments" in
`SKILL.md` says: a team-wide choice there, and this computer's path in `CLAUDE.local.md`. Run from the folder
that holds the environment. Never create, restore or update an environment without asking: it installs
packages (`CLAUDE.md`).

## The header and versions in R

The header in `SKILL.md` is shown in R. End every R script by printing the versions:

```r
# --- Versions ---
sessionInfo()
```

## R notes

Defaults until the team writes its R style under "Per-language style" in the Team choices of `SKILL.md`
(style guide, preferred packages, date handling, missing-value conventions):

- Load packages with `library()` at the top. Never call `install.packages()` in a script.
- Do not use `setwd()`: paths are relative to the project folder.
- Read IDs and codes as text (`readr::read_csv(col_types = ...)`,
  `readxl::read_excel(path, sheet = "pop", col_types = "text")`). If Excel stored an ID as a number, its
  leading zeros are already gone: restore them (`sprintf("%05d", as.integer(fips))`) and check a few
  against the workbook. A single `col_types = "text"` applies to every column, so date cells arrive as
  Excel serial numbers. Give per-column types when the sheet has dates.
- Declare missing-value codes when reading (`na = c("", "NA", "-999")`), and report how many values
  each `na.rm = TRUE` drops.
- `set.seed()` before anything random.
- **The pipe.** Prefer the native pipe `|>` (R 4.1 or later). In a project whose existing code uses
  magrittr's `%>%`, keep `%>%`. Use one pipe per project.
- A must-hold check stops the script: `stopifnot()`.
- Create a folder outside the standard skeleton before writing to it:
  `dir.create(path, recursive = TRUE, showWarnings = FALSE)`.
