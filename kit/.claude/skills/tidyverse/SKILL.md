---
name: tidyverse
description: >-
  R data wrangling with the tidyverse: dplyr verbs and joins, tidyr reshaping,
  readr and readxl for CSV and Excel, haven for SAS, Stata and SPSS files,
  stringr, lubridate, forcats and purrr, plus arrow for parquet and data.table for
  very large files. Use when writing, reviewing or debugging R code that loads,
  cleans, joins, reshapes or aggregates data, including translating SAS DATA steps
  or Stata code into R, and when a pipeline misbehaves
  (joins that multiply rows, sticky group_by, NA handling). Not for charts (use
  ggplot2), models or tests (use r-stats; fixest for fixed effects, panel and
  difference-in-differences; tidymodels for prediction), or choosing the analysis
  (use data-scientist).
license: MIT
---

# Tidyverse

This skill covers R data manipulation with the core tidyverse packages: dplyr (verb-based
transformation), tidyr (reshaping and tidying), readr (delimited files), purrr (iteration
over lists), stringr (strings), forcats (factors) and lubridate (dates). It also covers
readxl for Excel, haven for SAS/Stata/SPSS files, arrow for parquet, and data.table as a
high-performance alternative for very large data. Use it whenever the work is in R and
involves loading, cleaning, joining, reshaping or summarizing data. Charts belong to
`ggplot2`, models and tests to `r-stats`, `fixest` or `tidymodels`, and the choice of method
to `data-scientist` (each if installed).

**Part of the optional R pack.** This skill is one of the kit's R skills (`tidyverse`, `ggplot2`,
`fixest`, `r-stats` and `tidymodels`). A team that does not use R can park them: `/kit-setup` moves
their folders out of `.claude/skills/` without deleting anything (see "Making it yours" in
`DAAF_LITE_README.md`). Other skills mention them only "if installed", so nothing else breaks.

## What is the tidyverse?

A set of R packages that share one design:

- **Verbs that read like sentences:** `filter()`, `select()`, `mutate()`,
  `summarize()` say what happens to the data.
- **Pipe-friendly:** every verb takes a data frame first and returns one, so steps
  chain with `|>` and read top to bottom like a recipe.
- **Tidy data:** one observation per row, one variable per column.
- **Consistent helpers:** the same column-selection helpers (`starts_with()`,
  `where(is.numeric)`) work across packages.

## Before You Start: R in a Project

The kit's general rules apply to R as to any language. This section adds only
what is specific to R.

- **Running a script.** Run it from its file with a log, as `coding-standards`
  shows (if installed; "Running scripts"). That section also gives the macOS form,
  and the R reference it points to says what to do when Windows cannot find
  `Rscript`.
- **Names and versions.** Name it as `coding-standards` says (if installed), in
  lettered versions, or git mode if Team settings say git (`CLAUDE.md`, "Script
  versions").
- **What reaches the log.** The standard run command keeps both of R's output
  streams, so everything the script prints reaches the log. That includes `cat()`
  and `print()` output, and also `message()` text and warnings, which R writes to
  its error stream. Print every check a reviewer should see: a value that is
  computed but never printed leaves no evidence. End with `sessionInfo()`, which records
  the R version and every attached package's version.
- **New folders.** A script that writes to a folder outside the standard project
  layout creates it first:
  `dir.create("output/maps", recursive = TRUE, showWarnings = FALSE)`.
- **Packages.** Check that the package is installed, and never install it without
  asking (`CLAUDE.md`). In R, a small probe saved in `scripts/scratch/` does it:

```r
# scripts/scratch/00_check_packages.R
pkgs <- c("dplyr", "tidyr", "readr", "readxl", "haven", "arrow")
for (p in pkgs) {
  v <- tryCatch(as.character(packageVersion(p)), error = function(e) "NOT INSTALLED")
  cat(sprintf("%-10s %s\n", p, v))
}
```

- **Data.** The user's originals stay read-only (`CLAUDE.md`). Read from
  `inputs/` or `data/raw/`, and write new files under `data/processed/` or
  `output/tables/`. Look at the data only as `CLAUDE.md` allows (the header and a
  few rows at most), and profile it with a saved script.

## A Project Script, End to End

```r
# 02_state_poverty_a.R : average school poverty rate by state (2026-11-03)
# INTENT: State poverty rates from the cleaned school file
# INPUTS: data/processed/01_clean_a_schools.parquet (written by 01_clean_a.R)
# OUTPUTS: data/processed/02_state_poverty_a.csv
# ASSUMES: enrollment > 0 for all rows (checked in 01_clean_a.R)
# CHANGED FROM PREVIOUS VERSION: none (first version).

# --- Config ---
library(dplyr)
library(arrow)
library(readr)

# --- Load ---
df <- read_parquet("data/processed/01_clean_a_schools.parquet")
cat("Loaded:", nrow(df), "rows,", ncol(df), "columns\n")

# --- Transform ---
result <- df |>
  mutate(poverty_rate = frl_count / enrollment) |>
  summarize(
    avg_poverty = mean(poverty_rate, na.rm = TRUE),
    n_schools   = n(),
    n_missing   = sum(is.na(poverty_rate)),
    .by = state
  ) |>
  arrange(desc(avg_poverty))

# --- Validate (printed, so the numbers appear in the run's output) ---
stopifnot(nrow(result) > 0)
stopifnot(all(result$avg_poverty >= 0 & result$avg_poverty <= 1, na.rm = TRUE))
cat("States:", nrow(result), "\n")
cat("Range:", range(result$avg_poverty, na.rm = TRUE), "\n")
cat("Schools with missing rate:", sum(result$n_missing), "\n")

# --- Save ---
write_csv(result, "data/processed/02_state_poverty_a.csv")
cat("Saved: data/processed/02_state_poverty_a.csv\n")

# --- Versions used ---
sessionInfo()
```

The script carries the standard header from `coding-standards` (if installed), and
its file names follow that skill's naming, so a later version of the script never
overwrites these outputs.

## Version Notes

Written against dplyr 1.2.1, tidyr 1.3.2, readr 2.2.0, purrr 1.2.2, stringr 1.6.0,
forcats 1.0.1, lubridate 1.9.5, data.table 1.18.2.1 and arrow 23.0.1.2 on R 4.5.3.
The team's installed versions may differ: when behavior surprises you, check
`packageVersion()` first.

Modern dplyr (1.1+) features these skills rely on:

- `.by =` inside `mutate()`, `summarize()`, `filter()` and `slice_*()` groups for
  one step only, so nothing stays grouped by accident
- `reframe()` when a summary returns several rows per group
- `pick()` to hand a set of columns to a function
- `join_by()` for inequality, range and rolling joins
- `relationship =` and `unmatched =` in joins, to make cardinality errors loud
- `consecutive_id()` for run-length grouping
- `recode_values()` (dplyr 1.2) for value-to-value mapping; it supersedes
  `case_match()`. On an older dplyr, use `case_match()` or `case_when()`.
- readr 2.2.0 warns (a deprecation warning) unless literal inline CSV text is
  wrapped in `I()`: `read_csv(I("x,y\n1,2"))`

## How to Use This Skill

Open the reference that matches the task; each holds the full detail and examples.

| File | Covers | Read when |
|------|--------|-----------|
| `references/quickstart.md` | filter, select, mutate, group_by + summarize, arrange, slice, count, across, pipe | Starting any pipeline or basic wrangling |
| `references/io.md` | CSV (readr), Excel (readxl, writexl), SAS/Stata/SPSS (haven), parquet (arrow), RDS, HTTP (httr2) | Reading or writing any file |
| `references/joins.md` | left/inner/full/anti/semi joins, keys, `relationship`, join validation | Combining data frames |
| `references/reshaping.md` | pivot_longer, pivot_wider, separate, unite, nest, complete, fill | Changing between wide and long |
| `references/strings-dates.md` | stringr, regex, lubridate parsing and arithmetic | Text cleaning or dates |
| `references/factors.md` | forcats: relevel, reorder, lump, collapse | Category order and grouping |
| `references/window-ranking.md` | row_number, ranks, lag/lead, cumulative and rolling values | Within-group calculations that keep every row |
| `references/purrr-functional.md` | map family, list-columns, reading many files, safe error handling | Iterating over files, groups or lists |
| `references/data-table.md` | `DT[i, j, by]`, fread/fwrite, keys | Data too large or slow for dplyr |
| `references/gotchas.md` | data masking, sticky groups, NA, type coercion, join pitfalls | Debugging unexpected results |

## Quick Decision Trees

### "I need to manipulate data"

```
Data manipulation task?
├─ Select/drop columns          → references/quickstart.md (select)
├─ Filter rows                  → references/quickstart.md (filter)
├─ Create/modify columns        → references/quickstart.md (mutate)
├─ Aggregate by group           → references/quickstart.md (summarize with .by)
├─ Reshape wide ↔ long          → references/reshaping.md
├─ Join two data frames         → references/joins.md
├─ Lag, rank, running totals    → references/window-ranking.md
└─ Very large data              → references/data-table.md
```

### "I need to read or write data"

```
Data I/O?
├─ CSV                          → references/io.md (readr)
├─ Excel workbook               → references/io.md (readxl; write with writexl)
├─ SAS .sas7bdat / .xpt         → references/io.md (haven::read_sas, read_xpt)
├─ Stata .dta / SPSS .sav       → references/io.md (haven)
├─ Parquet                      → references/io.md (arrow)
├─ Many files at once           → references/purrr-functional.md
└─ Huge CSV                     → references/data-table.md (fread)
```

## Coming From SAS or Stata

A starting map for translating data-management code. This table was added for this
kit and is general knowledge: check the R result against the SAS or Stata output
(row counts, a few totals) before trusting a translation.

| SAS | Stata | dplyr / tidyr |
|-----|-------|---------------|
| `WHERE` / subsetting `IF` | `keep if` | `filter()` |
| `KEEP` / `DROP` | `keep` / `drop` varlist | `select()` |
| assignment in a DATA step | `gen` / `replace` | `mutate()` |
| `PROC SORT` | `sort` | `arrange()` |
| `PROC MEANS` / `SUMMARY` with `CLASS` | `collapse (mean) x, by(g)` | `summarize(..., .by = g)` |
| group statistic kept on every row | `egen ... , by(g)` | `mutate(..., .by = g)` |
| `PROC FREQ` (one-way) | `tab` (add `, missing` to count missings) | `count()` (counts `NA` as its own row) |
| `MERGE` with `BY` | `merge 1:1` / `m:1` (keeps unmatched rows from both files; see `_merge`) | `full_join()` matches the default; `left_join()` / `inner_join()` match `IF a;` or `keep(master match)` / `keep(match)`; add `relationship = "one-to-one"` or `"many-to-one"` |
| `IN=` flags to find non-matches | `_merge` | `anti_join()` |
| `PROC TRANSPOSE` | `reshape long` / `wide` | `pivot_longer()` / `pivot_wider()` |
| `FIRST.` / `LAST.` by group | `bysort g (t): keep if _n == 1` (`t` orders rows within `g`) | `slice_head(n = 1, by = g)` after `arrange()` |
| `LAG()` / `RETAIN` | `x[_n-1]` | `lag()`, `cumsum()` (see window-ranking.md) |
| `PROC SQL` joins | `joinby` (all pairs within a key) | `inner_join()` / `left_join()`; `joinby` is `inner_join(..., relationship = "many-to-many")` |
| value formats | value labels | factors (`factors.md`) or haven labels (`io.md`) |

Three differences that silently change results:

- **Missing values in comparisons.** In SAS a missing number is smaller than every
  number, so `where x < 5` keeps missings. In Stata a missing number is larger than
  every number, so `keep if x > 5` keeps missings. In R, `NA < 5` is `NA` and
  `filter()` drops the row. To reproduce the SAS or Stata result, say so
  explicitly: `filter(x < 5 | is.na(x))`.
- **Many-to-many merges.** A SAS `MERGE` with duplicate keys on both sides pairs
  rows by position within the BY group. So does Stata's `merge m:m`, which Stata's
  own manual calls "a bad idea" (`joinby` gives every combination). dplyr returns
  every combination, and warns. Declare the expected cardinality with
  `relationship = "many-to-one"`, so a surprise duplicate stops the script.
- **Grouping persists.** `group_by()` stays on until removed, unlike a `BY`
  statement that ends with its step. Prefer `.by =`, which applies to one step.

## Quick Reference

| Operation | Code | Package |
|-----------|------|---------|
| Filter rows | `filter(df, x > 5)` | dplyr |
| Select columns | `select(df, a, b, c)` | dplyr |
| Create column | `mutate(df, y = x * 2)` | dplyr |
| Sort | `arrange(df, desc(x))` | dplyr |
| Summarize by group | `summarize(df, m = mean(x, na.rm = TRUE), .by = g)` | dplyr |
| Rename | `rename(df, new = old)` | dplyr |
| Distinct rows | `distinct(df, a, b)` | dplyr |
| Count | `count(df, group_col)` | dplyr |
| Left join (checked) | `left_join(df1, df2, by = "key", relationship = "many-to-one")` | dplyr |
| Pivot longer | `pivot_longer(df, cols, names_to = "k", values_to = "v")` | tidyr |
| Pivot wider | `pivot_wider(df, names_from = k, values_from = v)` | tidyr |
| Read CSV with typed IDs | `read_csv("f.csv", col_types = cols(id = col_character()))` | readr |
| Read Excel sheet | `read_excel("f.xlsx", sheet = "Data")` | readxl |
| Read SAS dataset | `read_sas("f.sas7bdat")` | haven |
| Read / write parquet | `read_parquet()` / `write_parquet()` | arrow |
| String detect | `str_detect(x, "pattern")` | stringr |
| Parse date | `ymd("2024-01-15")` | lubridate |

**The pipe.** The table shows the function-call form. In a pipeline the data frame
moves in front: `filter(df, x > 5)` is `df |> filter(x > 5)`. Follow the pipe
choice in `coding-standards` (if installed); these examples use `|>`.

## Checks Worth Printing in Every Script

Most wrangling bugs are silent. Print the numbers that would reveal them, so they
appear in the run's output where a reviewer (or the `adversarial-reviewer` agent,
if installed) can see them:

1. **Row counts** before and after every filter and join (`nrow()`), with the
   expected relationship stated in a comment.
2. **Duplicate keys** before a join: `df |> count(key) |> filter(n > 1)`.
3. **Unmatched rows** after a join: `anti_join()` in both directions, or a count of
   NAs in a column that should have come across.
4. **NA counts** per column (`colSums(is.na(df))`) and how many rows a
   `na.rm = TRUE` summary silently skipped.
5. **Types** with `sapply(df, class)`: IDs read as numbers lose leading zeros,
   and numbers read as text sort wrongly. `glimpse(df)` also prints the first
   values of every column, so it is a look at the data, not only at its types.
   Use it only as `CLAUDE.md` allows.
6. **Grouping** with `group_vars(df)` if anything looks computed "within" groups.

`references/gotchas.md` explains each failure mode with examples.

## Naming What You Relied On

When the tidyverse is the core of an analysis, name it in the methods or software
note. Name the method paper or package you relied on, and say whether you opened it
in this conversation (`CLAUDE.md`, "Say what you actually checked").
`citation("dplyr")` in R prints the reference for the installed version. The
collection's paper:

> Wickham, H. et al. (2019). Welcome to the Tidyverse. *Journal of Open Source
> Software*, 4(43), 1686. https://doi.org/10.21105/joss.01686

## About this skill
- Source: ported from DAAF (Data Analyst Augmentation Framework) `tidyverse` skill, commit 99ac264 (2026-11-03); adapted for Claude Code (the Claude Desktop app's Code tab); ported from daaf-copilot-lite.
- Last updated: 2026-12-03. Written against: dplyr 1.2.1, tidyr 1.3.2, readr 2.2.0, purrr 1.2.2, stringr 1.6.0, forcats 1.0.1, lubridate 1.9.5, data.table 1.18.2.1, arrow 23.0.1.2 (R 4.5.3).
- Owner: <team to assign>. Boundaries: `ggplot2` for charts; `r-stats` for base-R models and classical tests; `fixest` for fixed-effects, panel and difference-in-differences regressions; `tidymodels` for predictive machine-learning workflows; `data-scientist` for choosing the analysis; `coding-standards` for script conventions (each if installed).
- Content beyond this skill is general model knowledge. Say so, and offer to check against the installed version's documentation.
