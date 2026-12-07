# Pattern: a data-source skill

A **data-source skill** carries what the team knows about one dataset it uses again and again: a national
survey, a program's administrative file, a recurring extract from a partner. It saves every new project from
rediscovering the same things: which variables hold what, which codes mean "missing" or "not asked", which
weight to use, how the file changed between years, and the traps that produced wrong numbers before.

Read this before Step 2 of `SKILL.md`. The general method (decide, collect, propose rules, draft, test)
still applies; this file adds what is specific to data-source skills. A toy worked example for the
public-use CPS ASEC is at the end.

## Caution: private data

Treat a data-source skill about private, restricted or confidential data with caution. A skill's text is
copied into every copy of the kit folder, travels with the kit's zip, and is sent to the AI service each time
Claude loads it, like anything else in the conversation. So, for any dataset that is not public:

- **No data values.** No rows, no examples taken from real records, no person-level values, no small-cell
  counts, no lists of real identifiers. Describe structure: variable names, types, code lists published in
  the documentation, row counts at most when the data owner allows them.
- **Check the data agreement first** (a data use agreement or license, an ethics or IRB approval, or a ruling
  by your privacy or security office). Work with such data at all only if Team settings in `CLAUDE.md` allow
  it. Some agreements treat the file layout, the variable list or suppression thresholds as confidential
  too. If the agreement does not settle it, ask the data owner before writing anything down.
- **Limit who gets the skill.** Keep it out of any copy of the kit shared outside the people the agreement
  covers: as a personal skill (`~/.claude/skills/`), or only in those people's kit folders. Do not put it in
  a kit zip that goes to others.
- **Say so in the footer:** "Describes [dataset] under [agreement]; contains no data values. Do not share
  outside [group]."

For public data, the skill can quote the public documentation freely; still never paste rows.

## When a data-source skill earns its place

Write one when the same dataset comes up in several projects, and the team keeps re-explaining its codes,
universes, weights or quirks. A one-off file needs only the project's `data/DATA_DICTIONARY.md` (see the
`data-scientist` skill's EDA checklist, if installed). The onboarding below produces that dictionary either
way. The skill is the extra step for data that recurs.

## Onboarding a dataset: the light version

This is a pared-down form of DAAF's Data Onboarding mode: the same order and the same checks, run in one
project folder by the main conversation, with no helper agents. It is for tabular data (rows and columns:
CSV, Excel, Stata, SAS or SPSS files, database extracts). Interview transcripts and other text about people
follow `CLAUDE.md`'s rules for such text instead. Do the steps in order: each feeds the next.

1. **Sensitivity first.** Before opening any data file, check Team settings (`CLAUDE.md`, "Data rules"): may
   this data be processed here? Data about people that is not public needs the data agreement even when it
   is de-identified: a de-identified copy lowers the risk but is not a way around the agreement. If nobody
   has answered yet, ask once, as Team settings say. If the data may not be processed here, take the
   **local route**: Claude writes the profile scripts from the public documentation, and the user runs them
   and reads the summaries outside Claude Code. The user brings summaries back into the conversation only if
   Team settings record that the data agreement allows aggregate summaries of this data to be sent to this
   service, and only after checking them against the minimum cell size. To record that permission, fill in
   "Data agreement" with `/kit-setup`. Otherwise onboard from the public documentation alone. Never ask the
   user to paste rows.
2. **Intake,** in one message, covering:
   - the files and their format
   - how they relate: one file, or several with the same columns (one per year or per state), or several
     linked files at different levels, such as schools and districts or persons and households, with the
     keys that link them
   - the documentation (codebook, user guide, record layout, errata and release notes), with each one's
     title, date or version, and location
   - the columns that matter most, and known exclusions (populations, years or places the data does not
     cover)
   - what the team uses the data for
   - past projects' `data/DATA_DICTIONARY.md` files and profile scripts for this data
   - the expert's gotchas ("Which codes have tripped people up? Which years cannot be compared? Which weight
     do we use, and why? What does a wrong number from this file usually look like?")

   Skim the documentation's contents now, so the scope checkpoint can name it. Check that no skill of the
   intended name exists.
3. **Checkpoint: scope** (below). Then copy the files into the project's `data/raw/` (or write a
   `POINTER.md`), as `research-orchestrator` describes.
4. **Read the documentation, never the data rows.** The profile scripts read the rows. List the claims you
   can check against the file: the number of columns and rows, each column's type, the meaning of each code,
   and the universe of each item (the people or units it applies to).
5. **Profile in four parts,** each a numbered script in `scripts/` that prints summaries only, with lettered
   versions, or committed in git mode (ask before each commit, as "Script versions" in `CLAUDE.md` says).
   Follow the `data-scientist` EDA checklist:
   - **A. Structure:** how the file loads: encoding, delimiter or sheet, value labels in Stata, SAS or SPSS
     files, and identifiers kept as text so leading zeros survive. Also files and record types, row and
     column counts, types, missing rates and unique counts.
   - **B. Content:** distributions and ranges of the columns that matter, every category, time coverage and
     gaps, outliers, and coverage: which places, groups and years appear, against the known exclusions.
   - **C. Relationships and quality:** the keys that identify a record and whether they are unique, how
     files link and the match rates, duplicates, and coded values that mean "missing", "not asked" or
     "suppressed" (often -1, -2, -9, 99 or 999) rather than real numbers.
   - **D. Interpretation:** what each column means, its unit, its reference period and its universe, taken
     from the documentation and confirmed against the profile. Mark each interpretation **preliminary**
     until the expert confirms it: a column of 0s and 1s may be "yes", "male" or "urban".
6. **Reconcile the documentation with the data.** Give each claim from step 4 a verdict: matches,
   contradicts, or cannot be checked from the file. Documentation often describes a different release from
   the file in hand. Every contradiction becomes a gotcha in the skill.
7. **Checkpoint: interpretations** (below). Then write the project's `data/DATA_DICTIONARY.md` from the
   confirmed results. If the data recurs, draft the skill from it, keeping only what holds across projects
   and years.

## The shape that works

`SKILL.md` (100 to 250 lines):

1. **What the source is:** who produces it, the population and unit (and who is not covered), the years the
   team uses, how often it is released, and the version of the documentation the skill was written from.
2. **Getting the files:** where the team's copy lives, the file names, and the formats.
3. **Records and keys:** the record types, the identifiers, and how to link them, with a check to print.
4. **Reference periods and universes:** when each item was measured and who was asked.
5. **The variables the team uses most,** as a table: name, meaning, universe, units, special codes, and the
   trap for each.
6. **Missing, "not in universe" and top-codes:** the exact codes, and how to recode them before analysis.
7. **Weights and variance:** which weight for which purpose, and how to get correct standard errors.
8. **Comparability across years:** questionnaire, processing and coding changes, each with the years it
   affects.
9. **Gotchas,** a checkpoint or two, a table of reference files, and the footer: data years covered,
   documentation versions and dates, last verified, owner.

`references/` holds what is long or changes by year: the full variable list, code lists, a year-by-year
change log.

Every fact in the skill names its source document (title, year, page or section). Facts from the expert
with no document behind them are marked "(team practice)". Facts from general knowledge are checked or left
out.

## Checkpoints for data-source skills

> **Checkpoint — scope.** After the intake, restate the files and how they relate, the documentation, the
> columns that matter, the answer on sensitivity (and the route that follows), and what the result will be:
> a project data dictionary only, or a skill as well. Wait for the user's yes before copying or profiling.

> **Checkpoint — interpretations.** Before writing the dictionary or the skill, show the user the table of
> key variables with their meanings, special codes and universes, each marked confirmed or preliminary and
> each with its source, and the list of documentation claims the data contradicted. The expert confirms or
> corrects each row. Only confirmed rows go into the skill.

> **Checkpoint — private data.** If the dataset is not public, confirm with the user what the data
> agreement allows to be written down, and where the skill will be saved, before drafting anything.

## Keeping it current

With each new data release:

1. Read the release notes and the data dictionary's change list.
2. Rerun the profile script on the new year (as a new letter).
3. Compare the results with the skill.
4. Update the variable table, the comparability section and the footer.

A data-source skill without a "last verified" date and the data years it covers cannot be trusted on a new
year's file.

## Worked example (a toy): a CPS ASEC skill for earnings and age

This example is illustrative. The team and its projects are invented; the CPS facts are real. Imagine a
social science team that studies earnings and income across age groups and uses the public-use CPS ASEC
(the Census Bureau's Annual Social and Economic Supplement to the Current Population Survey) every year.
Each new project rediscovered the same things: how the files link, which weight to use and how to scale it,
that the top ages are bands, which years cannot be compared. Every CPS fact below was checked against the
Census Bureau's 2026 documentation on 2026-11-04; recheck them against the release your team uses.

- **Step 1 decision:** a skill. The file is used in several projects a year, an expert can describe the
  traps, and judgment is needed (which universe, which years compare).
- **Inputs:** the 2026 ASEC Technical Documentation (`cpsmar26.pdf`), the 2026 public-use data dictionary,
  the 2026 replicate weight usage instructions, the Census note on the 2014 income redesign, and two past
  projects' `data/DATA_DICTIONARY.md` files. The expert's gotchas: "weights summed without scaling" and
  "age 80 treated as 80".
- **Profile:** a lettered profile script on the 2026 person file that checks the documented record count
  (134,729 persons), the keys, the range of `A_AGE`, how many earnings amounts are 0, negative or flagged
  as top-coded or imputed, and the scale of `MARSUPWT`. It prints counts only.
- **Conflicts the profile and documents turned up,** each now a gotcha in the skill:
  1. The Source and Accuracy Statement says to divide the full weight by 10,000. The data dictionary and the
     2026 CSV data show two implied decimals: `MARSUPWT` is divided by 100. (Dividing by 10,000 is right
     only for the ASCII replicate weight file.)
  2. Census's replicate weight instructions use old variable names (`fmwgt1-fmwgt160`) in their SAS
     example. The 2026 file calls them `PWWGT1` to `PWWGT160`.
  3. In the 2026 file, the current-job earnings variables (`A_HRSPAY`, `A_GRSWK`, `A_HERNTF`, `A_WERNTF`)
     are all 0 because of a processing error that Census documents.
- **Proposed rules** went to the expert with their sources (Checkpoint 2), for example:

  ```
  1. Divide MARSUPWT by 100 before estimating totals.
     Why: two implied decimals. Source: 2026 data dictionary (MARSUPWT example "255212 = 2552.12");
     confirmed in the 2026 CSV against PWWGT0. Note the Source and Accuracy Statement's "10,000" applies
     to the ASCII replicate file. → User: KEEP
  2. Treat A_AGE 80 and 85 as bands (80 to 84, 85 and over), never as single years.
     Source: 2026 data dictionary, A_AGE. → User: KEEP
  3. Use replicate weights for every standard error.
     Source: 2026 Technical Documentation, Appendix G ("The Census Bureau recommends the use of
     replicate weights to estimate standard errors"). → User: KEEP
  ```

The finished skill, `.claude/skills/cps-asec/SKILL.md` (shortened here; its references would hold the full
variable list and a year-by-year change log):

````markdown
---
name: cps-asec
description: >-
  Team reference for the public-use CPS ASEC person file (Census Annual Social and Economic Supplement)
  for earnings and age: files and linking keys, the income reference year, age bands, zero versus not in
  universe, top-coded and imputed earnings, MARSUPWT and its implied decimals, replicate-weight standard
  errors, and which years compare. Use when reading, profiling or analyzing CPS
  ASEC files in SAS, R or Stata. Not for the basic monthly CPS, or for choosing a method: use data-scientist.
---

# CPS ASEC (public use): earnings and age

Written from the 2026 ASEC (collected February to April 2026; income year 2025). Codes, thresholds and file
names change by release: check which release you have before relying on any row below.

## Workflow

1. **Confirm the release and format** (CSV, SAS or ASCII) and record it in `SESSION_NOTES.md`.
2. **Link records:** person `PH_SEQ` = household `H_SEQ`; `PPPOS` identifies the person in the household.
   Across years, use `PERIDNUM` (22 characters, read as text: it has leading zeros); at most about half the
   sample can appear in two consecutive years.
3. **Apply universes before computing anything.** In the earnings amounts, 0 means "none" or "not in
   universe": use `ERN_YN` (0 = not in universe, 1 = yes, 2 = no) or age to say who is in the denominator.
4. **Scale the weight:** `MARSUPWT / 100` for persons (`HSUP_WGT`, `FSUP_WGT` for households and families,
   also two implied decimals). `A_FNLWGT` is the basic monthly CPS weight, not for ASEC income estimates.
5. **Standard errors from the 160 replicate weights** `PWWGT1` to `PWWGT160` (successive difference
   replication, Fay's method with k = 0.5: variance = 4/160 × the sum of squared differences between each
   replicate estimate and the full-sample estimate). Merge the replicate file on `H_SEQ` = `PH_SEQ` and
   `PPPOS`. Set up your software's replicate-weight method so it reproduces that formula, and check the
   setting against the software's documentation (team practice: confirm on one simple total by hand).

> **Checkpoint — comparing years.** Before any comparison across years, list the years and the breaks
> below that fall between them, and agree with the user how each is handled.

## Key variables (2026 ASEC)

| Variable | Meaning | Universe and codes | Trap |
|---|---|---|---|
| `A_AGE` | Age at the interview | 0 to 79 single years; 80 = 80 to 84; 85 = 85 and over | Bands at the top; income refers to the previous year, so age in the income year is usually one less (our reading) |
| `PEARNVAL` | Total person earnings, previous year | Persons 15 and over; can be negative (self-employment losses) | 0 is "none" for everyone 15 and over |
| `WSAL_VAL` | Wage and salary earnings | `ERN_YN = 1` or `WAGEOTR = 1`; never negative | |
| `SEMP_VAL`, `FRSE_VAL` | Net nonfarm and farm self-employment earnings | Can be negative | |
| `MARSUPWT` | ASEC person weight | Two implied decimals | Divide by 100 |

## Gotchas

- **Weights by the wrong factor.** Unscaled `MARSUPWT` overstates totals a hundredfold. Dividing by 10,000,
  as the Source and Accuracy Statement says, understates them a hundredfold (the dictionary gives two implied
  decimals, and the 2026 CSV person file matches it); that factor is for the ASCII replicate file only. In the CSV replicate file, `pwwgt0` to `pwwgt160` are
  plain decimals with lowercase names.
- **Top-coded earnings.** Amounts at or above each source's threshold are swapped among nearby-ranked people
  and rounded to two significant digits (2026: `ERN_VAL` from $458,000). Flags: `TCERNVAL`, `TCWSVAL`,
  `TCSEVAL`, `TCFFMVAL`. Thresholds change yearly: read chapter 8 of the release's Technical Documentation.
- **Imputed earnings.** Flags `I_ERNVAL`, `I_WSVAL`, `I_SEVAL`, `I_FRMVAL`: 0 = not imputed, 1 to 8 = levels
  of a statistical match, 9 = the whole supplement record imputed (`FL_665` not 1). The totals (`PEARNVAL`,
  `WSAL_VAL`) have no flag: check their components. In 2026 the combined response rate for main-job
  earnings was 41.8 percent, so report the imputed share alongside any earnings estimate.
- **Blanked current-job earnings in 2026.** `A_HRSPAY`, `A_GRSWK`, `A_HERNTF` and `A_WERNTF` are all 0 (a
  processing error Census documents). Use the previous-year annual amounts.
- **Old names in Census's own example.** The replicate weight instructions' SAS example says
  `fmwgt1-fmwgt160`; the file has `PWWGT1` to `PWWGT160`.

## Comparability across years

- **2014 income redesign:** the earnings questions did not change, so earnings compare across the whole
  series.
- **2019 processing system** (income year 2018 on): income editing and imputation changed, so compare with
  the 2018 bridge files and 2017 research files that Census provides, not with the legacy files.
- **Income years 2019 to 2021:** Census advises caution (pandemic-era interviewing and response).
- **Public use versus Census reports:** estimates can differ, because the published reports use the internal
  file without the public-use disclosure protections.

## About this skill
- Source: Census Bureau, 2026 CPS ASEC Technical Documentation (www2.census.gov/programs-surveys/cps/techdocs/cpsmar26.pdf),
  2026 public-use data dictionary, 2026 Replicate Weight Usage Instructions, and the 2014 split-panel
  guidance (P60-249 description); all retrieved 2026-11-04.
- Data years covered: the 2026 ASEC (income year 2025). Last verified: 2026-11-04.
- Public data; this skill contains no values from the files beyond what the documentation publishes.
- Owner: <team to assign>. Boundaries: method choices in data-scientist; script conventions in coding-standards.
````

Two lessons from building it carry over to any data-source skill:

- The documentation can contradict itself (the weight scale, the replicate names), so profile the actual file.
- A release can carry a one-off defect (the blanked 2026 variables), so read the release's user notes every
  year.
