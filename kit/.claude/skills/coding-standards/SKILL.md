---
name: coding-standards
description: >-
  The team's conventions for new analysis scripts under research/ in R, Python, Stata, SAS or SPSS: file names and versions (lettered, or git mode), the script header (INTENT, INPUTS, OUTPUTS, ASSUMES, CHANGED FROM PREVIOUS VERSION), script structure, printed checks and versions, and running each language with a log, plus Excel and Word pitfalls. A skeleton the team fills in. Use whenever writing, naming or running an analysis script. Not for choosing methods or judging a result (use data-scientist or the adversarial-reviewer agent), R package syntax (use tidyverse, ggplot2, fixest, r-stats or tidymodels), or the project folder and notes (use research-orchestrator).
license: MIT
---

# Coding Standards

How analysis scripts are written, named, run and versioned in this team's research projects. The goal is
simple. Anyone (a colleague, a reviewer, the agent next week) can open a script and see what it does, what it
read, what it wrote and why it changed. They can rerun it and get the same numbers. This skill holds the
language-neutral rules. Each language's run command and notes are in `references/` (see "Running scripts"), so
open only the one the script needs.

## Team choices

This skill is a **skeleton**: the team fills in the choices below, once, by replacing the italic marker and
the description with its answer. Until a choice is filled in, follow its default. Do not invent team rules that
are not written here. Choices that shape all work, not only scripts, live in Team settings in `CLAUDE.md`.

- **Languages:** set in Team settings in `CLAUDE.md`.
- **Version control:** lettered versions, or git mode if Team settings say git (`CLAUDE.md`, "Script versions").
- **Code this standard does not cover:** _not filled in._ List the existing code that keeps its own
  conventions (shared macro libraries, pipelines, production models) and where those conventions live. Until
  filled in: all existing code, as "Purpose and scope" says.
- **Names of outputs sent outside the team:** _not filled in._ Record naming rules for files that leave the team
  (for example dated deliverables) and any words to avoid in names. Until filled in: the general rule in "File
  naming and versions".
- **Extra header fields:** _not filled in._ Record any fields to add to the header (author, reviewer, project
  code, data use agreement reference). Until filled in: the standard header only.
- **Program paths and environments:** _not filled in._ Record team-wide choices only, the same on every
  computer (for example "SAS runs on the server; the team's R projects use renv"). Machine-specific paths live
  in each person's `CLAUDE.local.md` in the kit folder, under "This computer's programs". `/kit-setup` writes
  that section; keep the file out of git. It holds the full path of each program that is not on the PATH
  (sas.exe, Stata, SPSS's stats program, Rscript, python) and the environment it runs in (a venv or conda
  environment). Use `CLAUDE.local.md` first, then this line. Until filled in, and where `CLAUDE.local.md` names
  nothing, use these defaults. SAS: `C:\Program Files\SASHome\SASFoundation\9.4\sas.exe` on Windows, and on a
  Mac the SAS hand-off in `references/sas.md`. Stata and SPSS: none recorded, so ask the user (examples in
  `references/stata.md` and `references/spss.md`). Rscript and python: on the PATH, with no environment, or ask
  the user.
- **Data file formats and shared drives:** _not filled in._ Record the approved formats for saved data (for
  example .csv, .xlsx, .parquet, .dta, .sas7bdat, .sav) and any rules for writing to shared drives. Until filled
  in: save in CSV or the language's own format, and write only inside the project folder.
- **Per-language style:** _not filled in._ Record style rules for R, Python, Stata, SAS or SPSS (indentation,
  case, preferred packages, date handling, missing-value conventions, SAS macro libraries and autoexec). Until
  filled in: the notes in each language's reference file.

## Purpose and scope

- **Applies to:** new analysis scripts written in a project folder under `research/`, by a person or an agent,
  in R, Python, Stata, SAS or SPSS, and in any other language by analogy (see "Running scripts").
- **Does not apply to:** maintained production code (shared macro libraries, data pipelines, production
  statistical or forecasting models) and other existing code, which follows its own conventions. The user's
  originals stay read-only (`CLAUDE.md`). Change such code only with the user's approval of that specific
  change. Reading it is fine. Running it may write to shared locations, so ask first.

## The project folder

Every project lives in the project folder (Team settings in `CLAUDE.md`; default `research/YYYY-MM-DD_Topic/`),
laid out as `research/README.md` explains:

- `SESSION_NOTES.md`
- `inputs/` (the user's originals, read-only)
- `scripts/`, with `review/` and `scratch/`
- `data/raw/`, `data/processed/` and `data/DATA_DICTIONARY.md` (what each column means; see the `data-scientist`
  skill)
- `output/tables/`, `output/figures/` and `output/reports/` (drafts and finished documents)
- the logs folder (Team settings in `CLAUDE.md`; default `output/logs/`)
- `reviews/` (agents' reports)

The main conversation creates the whole skeleton when the project starts (see `research-orchestrator`, if
installed), so the standard folders always exist. A script that several projects reuse goes in the kit's
`tools/` folder instead: see `tools/README.md`.

## File naming and versions

Which mode applies is a team choice: lettered versions, or git mode if Team settings say git (`CLAUDE.md`,
"Script versions"). This section has the mechanics of both.

**Lettered versions (without git, the default).**

- **Scripts:** `NN_slug_<letter>.<ext>`, for example `01_load_a.R`, `03_merge_b.do`. `NN` is the step order
  (two digits), `slug` is a short lowercase description with underscores, and the letter is the version.
- **A change is the next letter.** Copy the script to the next letter (`03_merge_a.R` to `03_merge_b.R`), edit
  the copy, and fill in its `CHANGED FROM PREVIOUS VERSION` header line with what changed and why. If you are not
  sure whether a script has run, assume it has. After `z` comes `aa`. Earlier letters are kept, never deleted.
- **Outputs carry the name of the script that made them,** letter included, plus a short descriptor. Then
  versions never overwrite each other, and every file can be traced: `03_merge_b.R` writes
  `data/processed/03_merge_b_enroll_pop.csv` and `output/tables/03_merge_b_match_rates.csv`. SAS data sets need
  a leading letter (`references/sas.md`, "SAS data set names").

**Git mode (Team settings say git).**

- **Scripts:** `NN_slug.<ext>`, with no letter (`03_merge.R`). They are edited in place.
- **Outputs:** `NN_slug_<descriptor>.<ext>` (`output/tables/03_merge_match_rates.csv`). A rerun overwrites
  them, which is expected: the commit recorded in each run's log can reproduce them.
- **Every run of a script in `scripts/` uses the checking command** ("Running scripts"), so every output and
  log comes from committed code. Lettered review and debug scripts are the exception. The command writes the
  commit into the log before the script runs, and refuses to run a script with uncommitted changes. For quick
  exploration, use `scripts/scratch/` instead, or commit small and often. Files in `scripts/scratch/` are not
  committed and never reported.
- **Commit the script before running it.** Ask the user before each commit, unless Team settings say to commit
  scripts without asking ("Version control"). Either way, commit scripts and documentation only, never data or
  outputs, and never push unless asked. The commit message says what changed and why, as the `CHANGED FROM
  PREVIOUS VERSION` line does with lettered versions. So that header line is optional in git mode.
- **Stage and commit files by name** (`git add -- scripts/03_merge.R`, then
  `git commit -m "…" -- scripts/03_merge.R`). Never use `git add -A`, `git add .` or `git commit -a`. Why: those
  also take in a colleague's unfinished edit, another session's probe, or a data file that `.gitignore` does not
  exclude. A commit without a path takes whatever someone else has staged.
- **Keep data and outputs out of the repository.** The kit's `gitignore.example` lists the folders to leave
  out, and the user copies it to `.gitignore` (`DAAF_LITE_README.md`, "Making it yours").

**In both modes,** files under `scripts/scratch/` are exempt: they are disposable, never committed, and must
never be the source of a reported number. If a probe turns out to matter, save it as a proper script and rerun
it.

**A changed script makes later outputs out of date, in both modes.** This applies when a new letter, or a new
commit in git mode, replaces a script's earlier version as the one results rest on. It does not apply to a side
variant kept alongside, such as a robustness check. Every output of the later scripts that read its outputs,
directly or through another script, then rests on the old version. Before any of their results is reported,
rerun each of those later scripts, in step order:

- with lettered versions, as its next letter, changed to read the new files (its `CHANGED FROM PREVIOUS
  VERSION` line says so)
- in git mode, from the new commit

Say in the briefing which outputs were out of date. Why: otherwise a final table can rest on an earlier step's
old version while every file name and log still looks right.

**Before results are handed over or shared, do one clean rerun.**

1. First copy the current logs, and the output tables and figures behind the reported numbers, into a dated
   folder in the logs folder (for example `output/logs/before_rerun_2026-11-30/`). Copy them, never move them,
   so the record behind each reported number is kept.
2. Then rerun the scripts behind the reported results in step order, from the first. With lettered versions,
   rerun the letters those results came from. In git mode, run them all from one commit.
3. Compare the reported numbers with the new logs and outputs. If one differs, stop and tell the user, naming
   both files.

Rerunning a script unchanged is not a new version. It rewrites that script's own outputs and log, which is why
the copy comes first. If the full rerun would take long, say how long and ask first. If the user decides
against it, say in the briefing that no clean rerun was done. For a step the user runs outside Claude Code (the
SAS or SPSS hand-off), ask the user to rerun it.

## The script header

Every script starts with this header, shown here in R. Each language's reference shows its comment syntax.
`CHANGED FROM PREVIOUS VERSION` says "none (first version)" for `_a` and is required from `_b` on. In git mode,
the commit message carries it. Keep it factual and short.

```r
# 03_merge_b.R : attach county population to enrollment records (2026-11-03)
# INTENT:   Add county population so step 04 can compute rates per 1,000 residents.
# INPUTS:   data/processed/02_clean_b_enrollment.csv
#           inputs/county_population.xlsx (sheet "pop"; read-only)
# OUTPUTS:  data/processed/03_merge_b_enroll_pop.csv
#           output/tables/03_merge_b_match_rates.csv
# ASSUMES:  county_fips is 5-character text in both files; one population row per county.
# CHANGED FROM PREVIOUS VERSION (03_merge_a.R): read county_fips as text to keep
#           leading zeros; in _a, 312 counties failed to match because of them.
```

Add the extra header fields listed under Team choices, if any.

## Script structure

Scripts run top to bottom in labeled sections. Each section opens with a short comment saying what it does.

1. **Setup:** paths, libraries or packages, options, random seed. The standard project folders already exist.
   If the script writes anywhere else, create that folder first (each language reference shows how).
2. **Load:** read inputs (read-only). Print row and column counts. For a file read through
   `data/raw/POINTER.md` (data left on a shared drive), also print its size and last-modified date. Then the log
   shows whether it changed between runs. In R, use `file.info(path)[c("size", "mtime")]`; in Python,
   `os.stat(path)` (`st_size`, `st_mtime`). Where the language has no simple way, record both in `POINTER.md`
   by hand each time you look.
3. **Check:** confirm the inputs look as the header's ASSUMES block says (types, keys, missing values).
4. **Transform:** one logical step at a time. Before each filter, merge, reshape or aggregation, write:
   - an `INTENT:` comment (what and why)
   - a `REASONING:` comment for any non-obvious choice (join type, threshold, exclusion)
   - an `ASSUMES:` comment for data properties the step relies on

   An `EXPECTED:` comment for the numbers you expect is also welcome. Print the before and after numbers.
5. **Validate:** final checks against expectations: row counts, unique keys, conserved totals, valid ranges.
   Print each result. When a must-hold check fails, stop the script or print a clearly marked `ERROR:` line. A
   check whose input is missing or empty (a column not found, a table with no rows) fails. It never passes.
6. **Write:** save outputs to `data/processed/` and `output/`, named after the script.
7. **Versions:** print the interpreter and package versions ("Printing versions").

**Print the validation numbers.** A script's printed output is its evidence: row counts before and after each
step, match rates, totals, and check results, each with a plain label (`Rows after filter: 41,233 (was 98,500;
-58.1%)`). The `data-scientist` skill (if installed) explains what to check. When a check must name records,
name them only by codes that do not identify a person (`CLAUDE.md`, "Sensitive data").

Comments explain *why*, not *what*. Skip comments on obvious lines, and spend them on decisions, assumptions
and expectations. Here is a merge step in R, for example (the same step in SAS is in `references/sas.md`):

```r
# INTENT:    Attach county population so step 04 can compute rates per 1,000 residents.
# REASONING: Keep every enrollment row (left join); a county with no population row is flagged
#            and counted below, not dropped silently.
# ASSUMES:   county_fips is 5-character text and unique in pop (checked above).
# EXPECTED:  98,500 rows in and out; fewer than 1% flagged no_pop.
enroll_pop <- dplyr::left_join(enroll, pop, by = "county_fips") |>
  dplyr::mutate(no_pop = is.na(population))
cat("Rows in:", nrow(enroll), " Rows out:", nrow(enroll_pop), "\n")
print(table(enroll_pop$no_pop, useNA = "ifany"))
```

The same labels work in any language's comment syntax (`#` in R and Python, `*` or `/* */` in Stata, SAS and
SPSS).

## Printing versions

So that a result can be reproduced later, the last section of every script prints the software versions used.
In R:

```r
# --- Versions ---
sessionInfo()
```

Each language reference shows its own version lines (Python's `sys.version` and package versions, SAS's
`&SYSVLONG4`, Stata's `about`).

## Running scripts

Save the code to a file and run it from there with a log (`CLAUDE.md`). This section shows how. The folder open
in the Code tab is the kit folder (the top folder, holding `CLAUDE.md`), and scripts use paths relative to
their project folder. So run each script from inside its project folder, in one command that steps in, runs the
script and steps back out. Every run keeps its printed output as a log in the logs folder, named after the
script. Read the log after the run: it is the evidence a reviewer or a later session will read.

**Use the form for the team's computers** in Team settings ("Computers and shell"): the PowerShell form on
Windows, the macOS or Linux form on a Mac. If it is not set, or says both, use the form for the shell tool you
have: PowerShell on Windows (even where Git for Windows also gives you Bash), Bash on a Mac.

**The pattern, in R.** On Windows:

```powershell
Push-Location research/2026-11-04_Topic; cmd /c "Rscript scripts\03_merge_b.R > output\logs\03_merge_b.log 2>&1"; Pop-Location
```

On macOS or Linux, use a subshell:

```bash
(cd research/2026-11-04_Topic && Rscript scripts/03_merge_b.R > output/logs/03_merge_b.log 2>&1)
```

**PowerShell notes.** `cmd /c` writes the log as the program's own plain text, with both output streams in it.
It is worth checking once on a laptop that it also passes the script's exit code back as `$LASTEXITCODE`.
Never keep logs with `Tee-Object` or a PowerShell `>`. Windows PowerShell turns every line R prints to its error
stream (package start-up messages included) into a red error record that looks like a failure. In PowerShell,
join commands with `;`, because Windows PowerShell 5.1 rejects `&&` (PowerShell 7 accepts it). In a macOS or
Linux shell, `&&` is right.

**Long runs and unfinished logs.** If a run may take more than a few minutes, say so before starting it.
Claude Code's shell tool has a time limit, and a run that outlasts it may be stopped or left running in the
background. Read a log only after the run has ended. A log that never reaches its versions section comes from a
run that failed or did not finish. For SAS, also check the two signs in `references/sas.md`. If the shell tool
returned an error, or the script stopped on a failed check, report that. Otherwise, report the run as
unfinished, never as a result. Do not start the same script again until you know the first run has stopped. If
you cannot tell, ask the user. If you must wait for a run, give the wait a time limit and say so. Never leave a
loop running that waits for it. Why: a half-written log looks like a result, and a second run on top of the
first can overwrite its outputs.

**In git mode,** every run of a script in `scripts/` uses this checking command, not only the runs whose
results will be reported. Lettered review and debug scripts, and probes in `scripts/scratch/`, use the plain
command. The checking command does three things in order:

1. It checks that the script has no uncommitted changes. `git status --porcelain` prints nothing for a
   committed, unchanged file, and `??` for one git does not track yet.
2. It writes the current commit (`git rev-parse --verify HEAD`) as the first line of the log.
3. It runs the script.

In R, on Windows:

```powershell
Push-Location research/2026-11-04_Topic; $d = git status --porcelain -- scripts/03_merge.R; if ($LASTEXITCODE -ne 0 -or $d) { "Not run: commit scripts/03_merge.R first (or this folder is not in git)." } else { cmd /c "git rev-parse --verify HEAD > output\logs\03_merge.log & Rscript scripts\03_merge.R >> output\logs\03_merge.log 2>&1" }; Pop-Location
```

On macOS or Linux:

```bash
(cd research/2026-11-04_Topic && if d=$(git status --porcelain -- scripts/03_merge.R) && [ -z "$d" ]; then { git rev-parse --verify HEAD; Rscript scripts/03_merge.R; } > output/logs/03_merge.log 2>&1; else echo "Not run: commit scripts/03_merge.R first (or this folder is not in git)."; fi)
```

SAS, Stata and SPSS write their own logs. For them, the commit goes into a companion file in the logs folder.
The same command writes it just before the program starts, after the same check: on Windows
`cmd /c "git rev-parse --verify HEAD > output\logs\04_x_commit.txt"`, on a Mac
`git rev-parse --verify HEAD > output/logs/04_x_commit.txt`. If a script sources or includes other scripts,
check those in the same `git status` command. `references/stata.md` shows one such command in full, for
Windows and a Mac. (The git commands were checked against git's documentation, git-scm.com, on 2026-11-25;
none of these commands has yet been run on a team laptop.)

**Read the reference for the script's language** before running it:

| Script in | Read | It holds |
|-----------|------|----------|
| R | `references/r.md` | When `Rscript` is not found; R environments; R notes, including the pipe |
| Python | `references/python.md` | The Python command (`-X utf8 -u`); venv and conda; Python notes |
| Stata | `references/stata.md` | Batch runs on Windows and a Mac; moving the log; Stata notes |
| SAS | `references/sas.md` | The waiting `sas.exe` command; the two signs a run finished; the folder probe; the SAS hand-off when SAS cannot run here; SAS naming and notes |
| SPSS | `references/spss.md` | The production-job batch line; the SPSS hand-off; SPSS notes |
| Excel workbooks, SAS exports, Word documents or slide decks (read or written) | `references/excel-exports.md` | Why code must never save over them, and what to do instead; turning a Markdown draft into a Word document |
| Any other language | (none) | Apply this skill with that language's comment syntax, ask the user how it is run, and suggest recording it under "Per-language style" |

**Tools** from `tools/` are the exception. They run from the kit folder, with paths into the project as
arguments, and keep a log in that project's logs folder the same way (see `tools/README.md`).

**Packages:** check that the package is installed, and never install it without asking (`CLAUDE.md`). Never
install from inside a script.

## Inputs and outputs

- **Inputs are read-only.** Read from `inputs/` and `data/raw/` (or the path in a `POINTER.md`), and never
  write, rename or delete there.
- **Write only** to `data/processed/`, `output/tables/`, `output/figures/`, `output/reports/` and the logs
  folder (or the folders Team settings name). The project's data dictionary, `data/DATA_DICTIONARY.md`, is a
  document written by hand or by Claude as it learns the data, never by a script.
- **Never save over** a workbook, Word document or slide deck that the user gave you or that someone has edited
  by hand. `references/excel-exports.md` explains why and what to do instead. With lettered versions, never
  overwrite an output made by an earlier letter. The naming rule prevents this.
- **Temporary files that outlive the run go in the project's scratch folder** (`scripts/scratch/`, or the one
  Team settings name), never the system temp folder. In R, use `tempfile(tmpdir = "scripts/scratch")`. In
  Python, use `tempfile.mkdtemp(dir="scripts/scratch")`; Python never removes a `mkdtemp` folder by itself. In
  other languages, use a named file there. Temporary files the language removes by itself when the run ends are
  fine: R's default `tempfile()`, Python's `TemporaryDirectory()`, Stata's `tempfile`, SAS's WORK library. A
  run stopped part-way can leave those behind in the system temp folder: say so when it happens. Why: a data
  extract left in the system temp folder escapes the team's data rules, and nobody knows to delete it.
- **Never write a password, token or API key into a script, a log or a note.** Read it from the environment or
  the user's credentials file, and ask the user to put it there. In R, use `Sys.getenv("CENSUS_API_KEY")` with
  the key in the user's `.Renviron`; in Python, use `os.environ.get("CENSUS_API_KEY")`. Never print it
  (`CLAUDE.md`, "Sensitive data"). On Windows, after the user sets an environment variable, they quit and reopen
  the Claude Desktop app, so the scripts it runs can see it. `.Renviron` is read at each R start and needs no
  restart. Why: scripts and logs are shared, and in git mode committed.
- **Person-level data stays in files.** Print summaries and counts. When a check must name records, name them
  only by codes that do not identify a person (`CLAUDE.md`, "Sensitive data"). Apply the disclosure rules in
  Team settings (`CLAUDE.md`) to every table made from data about people that is not public, whether printed
  or saved.

## Review and debug scripts

- **Review scripts** belong to the `adversarial-reviewer` agent (if installed). They live in `scripts/review/`
  and are named `NN_slug_review_<letter>.<ext>` after the script they examine (`03_merge_review_a.R`). They read
  the reviewed files and outputs and never edit them.
- **Debug scripts** isolate a problem while fixing it: `NN_slug_debug_<letter>.<ext>` in `scripts/`
  (`03_merge_debug_a.py`). They are lettered like any script, because their output is evidence for the fix.
  Quick one-off probes go in `scripts/scratch/` instead.
- **Review and debug scripts keep their letters in git mode too:** they are short-lived evidence, and lettering
  them needs no commit.
- The fix itself is a new letter of the original script (with lettered versions) or a committed edit to it (git
  mode).

## Before calling a script done

- [ ] Saved under `scripts/` with a correct name for the team's mode; with lettered versions, earlier letters
      untouched
- [ ] Header complete, including what changed from the previous version (in git mode, the commit message says it)
- [ ] Every filter, merge, reshape and aggregation has an `INTENT:` comment, and every non-obvious choice
      (join type, threshold, exclusion) a `REASONING:` comment, as in "Script structure"
- [ ] Ran from the file, from inside its project folder, as in "Running scripts"; in git mode, from committed
      code, with the commit in its log
- [ ] Its log is in the logs folder and was read, with the checks in its language's reference (for SAS, the
      closing `NOTE: The SAS System used:` lines and a return code of 0 or 1)
- [ ] Its log reaches the versions section (a log without it comes from a failed or unfinished run)
- [ ] Later scripts that read its outputs, if it changed, were rerun in order ("File naming and versions")
- [ ] Outputs named after the script, written only to `data/processed/` or `output/`
- [ ] Versions printed at the end
- [ ] What ran and what it showed is reported. The main conversation records it in `SESSION_NOTES.md` at the
      next milestone (see `research-orchestrator`, if installed). An agent never edits the notes; it says in
      its report what should be added.

## About this skill
- Source: new for daaf-copilot-lite, drawing on DAAF's Inline Audit Trail and script-execution conventions (DAAF commit 99ac264, 2026-11-03); adapted for Claude Code (the Claude Desktop app's Code tab); ported from daaf-copilot-lite.
- Last updated: 2026-12-03. Written against: n/a.
- Owner: <team to assign>. Boundaries: methods and validation checks are in `data-scientist`; R syntax is in `tidyverse`, `ggplot2`, `fixest`, `r-stats` and `tidymodels`; the project folder and `SESSION_NOTES.md` are in `research-orchestrator`.
- Content beyond this skill is general model knowledge. Say so, and offer to check against the installed version's documentation.
