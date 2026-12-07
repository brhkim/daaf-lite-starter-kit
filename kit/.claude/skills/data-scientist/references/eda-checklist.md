# EDA Checklist

Exploratory data analysis (EDA): what to check, in what order, before any analysis or transformation,
and how to write down what you learn. Run these checks from a saved profiling script (for example
`scripts/01_profile_a.R` or `scripts/01_profile_a.do`) so the results are reproducible and appear in the
run output. The short code lines below illustrate each check in SAS, R and Python (pandas); Stata and SPSS
have equivalents (see the routing table in `SKILL.md`). They belong inside that script, never typed
directly into an interpreter.

## Contents

- [Before you profile: questions to ask](#before-you-profile-questions-to-ask)
- [Sensitive data](#sensitive-data)
- [Step 1: shape, types and the ends of the file](#step-1-shape-types-and-the-ends-of-the-file)
- [Step 2: granularity, keys and duplicates](#step-2-granularity-keys-and-duplicates)
- [Step 3: missing values](#step-3-missing-values)
- [Step 4: distributions and ranges](#step-4-distributions-and-ranges)
- [Step 5: outliers](#step-5-outliers)
- [Step 6: relationships between columns](#step-6-relationships-between-columns)
- [Red flags checklist](#red-flags-checklist)
- [Writing it down: data dictionary and concerns](#writing-it-down-data-dictionary-and-concerns)

## Before you profile: questions to ask

Look for a codebook, data dictionary or schema first, and ask the user or data owner what it does not
answer. These questions catch the most consequential misreadings.

| About | Ask | Why it matters |
|-------|-----|----------------|
| Source | Which system produced this? Who maintains it? When was it extracted? | Staleness, whom to ask, how much to trust it |
| Collection | Survey, administrative records, manual entry, model output? Which period? | Each method has its own biases and gaps |
| Coverage | Which population does it represent? Was anything filtered out before export? | Missing subsets silently change conclusions |
| Quality | Known issues? Has it already been cleaned? What codes mean missing or invalid? | Avoid rediscovering known problems or cleaning twice |
| Meaning | What does each column mean in plain terms? What unit? Calendar or fiscal year? | Cents read as dollars, or a fiscal year read as a calendar year, invalidates everything after it |
| Context | What decisions are made with this data? What would be surprising in it? | Domain knowledge is the best error detector |

For each important column, know: what it represents, its unit, what a missing value means (unknown,
not applicable, zero?), its valid values, whether it is recorded directly or derived (and from what),
and whether it can change over time.

**Provenance.** Write down the chain from source system to your copy: extraction method, any joins,
filters or aggregation applied upstream, the file you received and when. Unknown upstream filtering is
one of the commonest causes of results that do not match published figures.

## Sensitive data

Look at the data only as `CLAUDE.md` allows (the header and a few rows at most), and profile it with a
saved script. Anything a script prints is read into the conversation and sent to the AI service, exactly
like text pasted into the chat, so profiling scripts print summaries (counts, types, missingness, ranges,
distributions), not records. A small, deliberate look at a few rows, from the top, the bottom or a random
sample, with only the columns needed, is fine when it helps; whole files and person-level dumps never are.
Restricted or confidential data, and any data about people that is not public (numbers or text, identifiable
or de-identified), are used only if Team settings record that the team's data agreement allows it (`CLAUDE.md`). The data
agreement is a data use agreement or license, an ethics or IRB approval, or a ruling by your privacy or
security office. De-identified copies are still preferred because they lower risk, but they are not a route
around the agreement. When such data is used, profiles follow the disclosure rules in Team settings (for
example, the 1st and 99th percentiles instead of the minimum and maximum). Text about people (transcripts,
case notes, open-ended answers) is treated the same way as rows: short excerpts at most.

## Step 1: shape, types and the ends of the file

Check row and column counts against what you expected (a documented count, a published total, or the
row count of the source file). Check that each column's type is what it should be.

- SAS: `proc contents data=work.x varnum; run;`
- R: `dim(x); sapply(x, class)` (`str(x)` also prints the first values of each column)
- Python: `x.shape; x.dtypes`

**Type problems to look for:**

- dates stored as text or as plain numbers
- numbers stored as text (often because of a stray `N/A`, comma or footnote marker in one cell)
- IDs with leading zeros read as numbers (`01003` becomes `1003`, and later merges fail)
- codes stored as numbers that are really categories

**Check the ends of the file with summaries, not by printing rows.** The bottom of a file often holds
totals rows, footnotes or truncated records, and sorted data can fool a check that looks only at the
top. Have the script print what would reveal them:

- the number of rows whose key is missing or not in the expected format (here, an 8-character text ID)
- the minimum and maximum of each key and date
- a count of rows whose text columns contain words such as "Total", "Note" or "Source"

- SAS: `proc sql; select count(*) as bad_keys from work.x where missing(id) or length(id) ne 8; quit;`
- R: `sum(is.na(x$id) | nchar(x$id) != 8); range(x$id, na.rm = TRUE)`
- Python: `(x["id"].isna() | (x["id"].str.len() != 8)).sum(); x["id"].min(), x["id"].max()`

When a look at actual rows would help, keep it to the small look `CLAUDE.md` allows, with only the
columns needed (`proc print data=work.x(obs=10); var id year; run;`, `head(x[c("id", "year")])`,
`x[["id", "year"]].head()`), and include the last rows or a random sample, not only the top.

**Excel workbooks** deserve extra suspicion: several header rows, merged cells, notes rows at the
bottom, hidden rows or columns, one sheet per year with slightly different layouts, and numbers
stored as text. Read the specific sheet and cell range you mean, and check the first and last rows
that came in with the summaries above (key format, missing keys, "Total" or "Note" rows).

**Column names:** watch for leading or trailing spaces, inconsistent case, special characters, and
names that differ slightly across years or sheets.

## Step 2: granularity, keys and duplicates

The most important question: **what does one row represent?** A household, a household in a month,
a claim, a county in a year? Test candidate keys until you find the combination that uniquely
identifies rows.

- SAS: `proc sql; select count(*) as rows, count(distinct id) as ids from work.x; quit;`
- R: `nrow(dplyr::distinct(x, id, year)) == nrow(x)`
- Python: `x.duplicated(subset=["id", "year"]).sum()`

For a composite key in SAS, `proc sort data=work.x out=work.x_sorted nodupkey dupout=work.dupkeys;
by id year; run;` writes the rows it drops (every row after the first for each key) to `work.dupkeys` and
leaves the input untouched, because `out=` names a new data set. The row count of `work.dupkeys` is the
number of extra rows, not the number of duplicated keys.

**Duplicates.** Distinguish exact duplicate rows (often an export or append error) from duplicate
keys with different values (often a real data issue: two records for one person, a correction that
did not replace the original). Count each kind and summarize how the duplicates differ (which columns
disagree, and how often) before deciding anything, and record the decision.

**Cardinality.** Count distinct values per column. A column with one value is constant; a column
with nearly as many distinct values as rows is probably an ID or free text; a category with far fewer
values than expected may be truncated.

## Step 3: missing values

Count missing values and their percentage for every column used in the analysis.

- SAS: `proc means data=work.x n nmiss; run;` (numeric) and `proc freq data=work.x; tables charvar / missing; run;` (character)
- R: `colSums(is.na(x))`
- Python: `x.isna().sum()`

**Special missing codes are invisible to these counts.** Look for `-1`, `-9`, `-99`, `-999`, `9999`,
`0` used as "unknown", blank strings, `N/A`, `NA`, `.`, `?`, `--`, and documented reserve codes. A
frequency table of each column, with missing values shown, finds them.

- SAS: `proc freq data=work.x; tables status / missing; run;`
- R: `table(x$status, useNA = "ifany")`
- Python: `x["status"].value_counts(dropna=False)`

**Language-specific behavior worth knowing:**

- **SAS:** numeric missing is `.`, and special missing values `.A` to `.Z` and `._` may carry
  meaning ("refused", "not applicable"). Missing values sort *lower than any number*, so a condition
  like `if income < 1000` is true for missing incomes. Character missing is a blank.
- **R:** `NA` propagates through arithmetic, and `sum(x)` returns `NA` unless `na.rm = TRUE`;
  silently adding `na.rm = TRUE` everywhere hides how much data is missing.
- **Python (pandas):** missing may be `NaN`, `None` or `pd.NA`; `sum()` skips missing by default,
  which hides the problem the opposite way.

**Patterns.** Check whether columns tend to be missing together (a skipped survey section, a source
that did not report for some years), and whether missingness differs by group, place or period.

**Mechanism.** Why data are missing determines what you can do about it:

| Mechanism | Meaning | Implication |
|-----------|---------|-------------|
| Missing completely at random (MCAR) | Unrelated to anything | Complete cases are a random subsample; dropping them loses precision but not validity |
| Missing at random (MAR) | Depends on observed variables only | Weighting or multiple imputation using those variables can correct it |
| Missing not at random (MNAR) | Depends on the missing value itself | No full fix; bound the results under alternative assumptions |

You cannot prove which mechanism holds from the data alone; compare complete and incomplete cases on
observed variables, use domain knowledge about why values go missing, and state the assumption you
make. Handling and reporting rules are in `choosing-methods.md` § Missing data.

## Step 4: distributions and ranges

**Numeric columns:** minimum, maximum, mean, median, quartiles, and the 1st and 99th percentiles. For
restricted data, leave out the minimum and maximum (single people's values) unless the disclosure rules in
Team settings (`CLAUDE.md`) say otherwise.

- SAS: `proc means data=work.x n nmiss min p1 p25 median p75 p99 max mean std; var amount; run;`
- R: `quantile(x$amount, c(0, .01, .25, .5, .75, .99, 1), na.rm = TRUE)`
- Python: `x["amount"].describe(percentiles=[.01, .25, .5, .75, .99])`

Red flags:

- a mean far from the median (skew)
- extremes far from the quartiles
- a standard deviation of zero
- negative values where only positive ones make sense
- values that look like they are in a different unit (an annual amount among monthly ones)
- suspiciously round or repeated values

**Categorical columns:** the number of distinct values and the most common ones. Look for the same
category spelled several ways (`Male`, `M`, `male`), unexpected codes, and categories that appear or
disappear across years.

**Date columns:** minimum and maximum, gaps in time series, future dates, very old dates, and dates
that are really numbers.

- SAS dates are numbers of days since 1 January 1960; without a date format they print as integers.
- Excel dates arrive as serial numbers (days counted from the end of 1899). Converting: SAS
  `sasdate = exceldate - 21916;`, R `as.Date(n, origin = "1899-12-30")`, Python
  `pd.to_datetime(n, unit="D", origin="1899-12-30")`. Check a few converted values against the
  workbook.
- Two-digit years and mixed formats (`03/04/2025`: March or April?) need an explicit rule, written
  in the script header's ASSUMES block.

## Step 5: outliers

Two common screens, both rules of thumb:

- **Interquartile range (IQR):** flag values below Q1 − 1.5 × IQR or above Q3 + 1.5 × IQR.
- **Z-score:** flag values more than 3 standard deviations from the mean (not useful for skewed data).

**Never remove outliers automatically.** Instead:

1. Count the flagged values and summarize them by column, group and period. Name them only by codes that
   do not identify a person, as `CLAUDE.md` says in "Sensitive data".
2. Work out why they are extreme (data entry error, unit error, a genuinely large entity, a real event).
   Ask the user or a domain expert when unsure.
3. Record the decision and its reason.

Report results with and without the outliers when they could change a conclusion.

## Step 6: relationships between columns

- **Numeric pairs:** a correlation matrix (`proc corr` in SAS, `cor()` in R, `x.corr()` in pandas) and
  scatter plots for the important pairs. Very high correlations (above about 0.7 to 0.9) warn of
  redundancy and multicollinearity later.
- **Categorical pairs:** cross-tabulations with missing values shown (`proc freq; tables a*b /
  missing;`, `table(x$a, x$b, useNA = "ifany")`, `pd.crosstab(x.a, x.b, dropna=False)`). Look for
  impossible combinations (a closed office with current activity, a child with an employer).
- **Totals against known figures:** compare your counts and sums with published or documented totals.
  A mismatch usually means a filter, unit or definition difference worth understanding before going on.

## Red flags checklist

- [ ] High missingness (more than about 10%) in a critical column
- [ ] Unexpected types (dates or numbers stored as text; IDs that lost leading zeros)
- [ ] Constant or near-constant columns (one value in 99% or more of rows)
- [ ] Duplicates where the key should be unique
- [ ] Extreme values, possibly in a different unit
- [ ] Future or implausibly old dates
- [ ] Negative values where only positive values make sense
- [ ] High cardinality where low was expected (an ID mixed in), or low where high was expected (truncation)
- [ ] Distributions that are too perfect, too uniform, or full of round numbers
- [ ] The same thing encoded several ways
- [ ] Row counts or totals that do not match documented or published figures
- [ ] Footer, totals or notes rows read in as data

## Writing it down: data dictionary and concerns

If no documentation exists, write a minimum data dictionary as you learn and save it in the project
folder as `data/DATA_DICTIONARY.md`. Do not save it in `inputs/`, which holds only the user's originals:

```markdown
## Data dictionary: [dataset name]

Source:       [system, owner, extraction date, file received]
Granularity:  [what one row represents; the unique key]
Coverage:     [population and period; known exclusions]
Rows:         [count, and the date it was checked]

| Column | Type | Meaning | Unit | Missing means | Valid values | Notes |
|--------|------|---------|------|---------------|--------------|-------|
| hh_id | text | Household identifier | n/a | never missing | 8 characters, leading zeros | Key with prog_year |
| prog_year | number | Program year (July to June) | year | never missing | 2019 to 2025 | Not calendar year |
| benefit_amt | number | Monthly benefit | dollars | not enrolled | 0 to 2,000 | -999 means suppressed |

Known issues:  [list]
Change log:    [date: what was learned or corrected]
```

When you find problems, report them to the user in a structure they can act on:

```markdown
## Data quality concerns

Critical issues:    [issue, its effect on the analysis, recommendation]
Important findings: [finding, what it implies]
Questions for the data owner: [specific questions]
Assumptions made:   [assumption, why it was necessary]
```
