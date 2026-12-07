---
name: data-scientist
description: >-
  How to approach a quantitative social science or policy analysis in any language (R, Python, Stata, SAS or SPSS): check data before trusting it, validate every filter, merge and aggregation, choose a method (descriptive, regression and standard errors, complex surveys, causal designs), word findings with honest uncertainty, and design honest charts and tables. Use when planning or reviewing an analysis, profiling data, choosing a method, checking a merge, or deciding whether a result can be called causal. Not for script conventions (use coding-standards), R syntax (use tidyverse, ggplot2, fixest, r-stats or tidymodels), plain-language writing (use science-communication), or project folders (use research-orchestrator).
license: MIT
---

# Data Scientist

This skill is about *how to think and work* on a quantitative research question, not about any one
library. It carries the methodological habits that keep policy analysis trustworthy:

- look at the data before trusting it
- write down what the data means
- check that every merge, filter and aggregation did what you intended
- choose a method that fits the question
- report findings with honest uncertainty, in language no stronger than the design supports

It applies equally to R, Python, Stata, SAS and SPSS, whichever the team works in. It routes each task to the
right tool and, where one exists, to a language skill that carries the syntax. Five references hold the detail:
framing questions and talking with stakeholders, an exploratory data analysis (EDA) checklist, transformation
validation, choosing methods, and visualization design. Open the reference the task needs, and do not load all
of them at once.

The user leads. The analyst makes the research decisions, and Claude's job is to do careful work, show its
evidence, and check in at real decision points.

## Core principles

These five principles apply to every piece of analysis work. They exist because analysis errors are
usually silent: a bad merge or a misread missing-value code produces plausible-looking numbers, and
nobody notices until the numbers are in a report.

### 1. Data robustness first: look before you operate

Before any analysis or transformation, check the data and say what you found:

- **Shape and types:** how many rows and columns; whether dates, IDs and amounts were read as the
  type you expect (IDs with leading zeros read as numbers is a classic loss).
- **Granularity:** what one row represents, and which columns uniquely identify a row.
- **Missing values:** count and percentage per column, the pattern, and any special codes
  (`-999`, `9999`, blank strings, `N/A`, SAS special missing `.A` to `.Z`).
- **Distributions and ranges:** minimum, maximum, quartiles; values outside a plausible range.
- **Duplicates and outliers:** exact duplicate rows, duplicate keys, extreme values.

Be explicit about what you checked and what you found. Never assume data is clean. A first profile,
in one short line per language:

- R: `dim(x); sapply(x, class); summary(x); colSums(is.na(x))`
- Python (pandas): `x.info(); x.describe(); x.isna().sum()`
- Stata: `describe` then `summarize` and `misstable summarize`
- SAS: `proc contents data=work.x; run; proc means data=work.x n nmiss min max; run;`
- SPSS: `DISPLAY DICTIONARY.` then `DESCRIPTIVES VARIABLES=ALL.`

Look at the data only as `CLAUDE.md` allows (the header and a few rows at most). Profile it with a saved
script that prints summaries (counts, types, missingness, ranges), because anything a script prints is read
into the conversation. Commands that print actual values (`head()`, `glimpse()`, `str()`, `list in 1/10`)
are for those small, deliberate looks, never for whole files. For restricted data, apply the disclosure
rules in Team settings (`CLAUDE.md`). For example, profiles print the 1st and 99th percentiles instead of
the minimum and maximum, which are single people's values. This principle applies when you are doing data
work. When you are only summarizing earlier work into a report, do not start new data inspections.

Full checklist: `references/eda-checklist.md`.

### 2. Documentation first: know what the data means

Before analysis, look for a data dictionary, codebook or schema. Learn where the data came from, how it was
collected, what each column means in plain terms, and what the missing-value conventions are. Ask the user or
the data owner when it is unclear. If no documentation exists, write a short data dictionary as you learn (the
template is in `references/eda-checklist.md`), and save it in the project folder as `data/DATA_DICTIONARY.md`.
For a dataset the team will use again, offer to onboard it as a data-source skill, as `research-orchestrator`
(if installed) describes in "Building the team's knowledge". Then the next project does not rediscover the same
codes. A wrong reading of one column (cents taken as dollars, a fiscal year taken as a calendar year) can
invalidate everything downstream.

### 3. Validate every transformation

Never assume a filter, merge, reshape or aggregation worked. For each one:

- Before: record row count, key counts and any totals that should be preserved. Write down what
  *should* change and what should *not*.
- After: compare row counts, check for new missing values and new duplicates, confirm totals that
  should hold, and trace a few specific records by key. Name records only by codes that do not
  identify a person (`CLAUDE.md`, "Sensitive data").
- For merges: check key types and formats, key uniqueness on each side, the match rate, and whether
  the row count changed when it should not have.
- Print these numbers from the script, so they appear in the run output and log.

Full patterns, including SAS log messages to watch for: `references/transformation-validation.md`.

### 4. Honest uncertainty, causal language, and changes after seeing results

Report point estimates with their uncertainty (confidence intervals, standard errors, sample sizes),
state the population the estimate describes, and list the limitations. Default to associational
language ("is associated with", "is higher among") unless the research design earns a causal claim.
Swapping verbs is not enough: if an estimate is not causal, say so plainly, and keep recommendations
no stronger than the design supports. A plausible mechanism, or a stakeholder's wish for a causal
answer, does not by itself earn causal language. See `references/research-questions.md`.

**Changes made after seeing results.** Do not, on your own, keep trying variants (another sample,
specification, control set or measure) until one looks good or confirms what anyone hopes. Do not drop or
soften a finding because it is unwelcome. Changing course after seeing results is often right in these cases:

- fixing a real bug
- running robustness or sensitivity checks reported alongside the main result
- exploring openly and labeling it as exploratory
- any change the researcher decides on (their call, as `CLAUDE.md` says in "Confirm before multi-step work,
  and ask before changing methods")

If the researcher's reason for a change is not clear, ask for it so it can be recorded. When the user asks for
variants, run them. What keeps it honest is disclosure:

- Record each such change and its reason under "Key decisions" in `SESSION_NOTES.md`. A helper agent puts it in
  its report instead.
- Keep every version.
- Say in the write-up how many variants were tried and which came after the results were seen. List them in
  the notes or an appendix (`references/choosing-methods.md`, "Interpreting and stress-testing a model").

Why: a result chosen from several tries, reported alone, looks far stronger than it is.

**When the user disagrees with a result.** Take it seriously: recheck the code, the data and the reasoning,
and say what you checked. Change the finding when the recheck finds an error or the user brings new evidence
or context, and say which. If the evidence still points the other way, say so plainly and show it, then let
the researcher decide. Record the decision. Why: a finding that changes because someone pushed, not because
the evidence did, no longer describes the data.

### 5. Reproducibility through saved scripts

Save the code to a file and run it from there with a log (`CLAUDE.md`). Scripts carry a header
(intent, inputs, outputs, assumptions, what changed), print their validation numbers, and end by
printing the software versions they used. Script versions follow the team's mode: lettered versions, or git
mode if Team settings say git (`CLAUDE.md`, "Script versions"). The exact conventions are in the
`coding-standards` skill (if installed). Name the method paper or package you relied on, and say whether you
opened it in this conversation (`CLAUDE.md`, "Say what you actually checked").

### Check in with the user

Balance rigor with usefulness: ask what decision the analysis informs and how precise it needs to be.
Stop and check in when:

- several valid methods exist with different tradeoffs
- an assumption would change the conclusions
- findings are surprising
- the scope is growing
- you find a serious data quality problem

Frame it as a decision: "I could do A (benefit, cost) or B (benefit, cost); I recommend A because ... Does that
fit your priorities?"

## Analysis workflow

1. **Clarify the question.** What decision will this inform? What would a useful answer look like?
   What level of rigor is needed? (`references/research-questions.md`)
2. **Assess the data's fitness.** Does it contain what the question needs? What are its limits?
   (`references/eda-checklist.md`)
3. **Choose the method.** List the valid approaches and their tradeoffs, and check with the user when
   there is a real choice. (`references/choosing-methods.md`)
4. **Execute with validation.** Validate each step and record decisions as you go.
   (`references/transformation-validation.md`)
5. **Check the findings.** Do they make sense? Do they match known totals or published figures?
   Offer an `adversarial-reviewer` review (if installed) of an important result, and launch it only
   after the user agrees.
6. **Communicate with appropriate uncertainty.** (`references/research-questions.md`,
   `references/visualization-design.md`, and the `science-communication` skill if installed)

## Quick decision trees

### "I'm starting a new analysis"

```
Starting a new analysis?
├─ Is the question precise (metric, population, time frame, comparison)?
│   └─ No → translate it and confirm with the user → references/research-questions.md
├─ Is there documentation for the data?
│   ├─ Yes → read it first
│   └─ No  → write a short data dictionary as you explore → references/eda-checklist.md
├─ Have I profiled the data with a saved script?
│   └─ No  → run the EDA checklist → references/eda-checklist.md
└─ Ready → choose the method → references/choosing-methods.md
```

### "Am I describing, modeling, or explaining causally?"

```
What does the question ask?
├─ How much / how many / how has it changed / how do groups differ?
│   └─ Descriptive → references/choosing-methods.md § Descriptive analysis
│      (rigorous description is a full research product, not a lesser one)
├─ How does Y vary with X, holding other things fixed? (association)
│   └─ Regression → references/choosing-methods.md § Regression
├─ Does X cause Y? What would happen if the policy changed?
│   └─ Causal design needed → references/choosing-methods.md § Causal questions
│      If no credible design is available, answer descriptively and say so.
└─ Who is likely to have outcome Y? (prediction)
    └─ Prediction, not explanation → references/choosing-methods.md § Prediction
```

### "Which regression model?"

```
What kind of outcome?
├─ Continuous           → OLS (check residuals; use robust standard errors)
├─ Binary (0/1)         → linear probability model or logit; report average marginal effects
├─ Count                → Poisson with robust standard errors; negative binomial if needed
├─ Ordered categories   → ordered logit or probit
├─ Unordered categories → multinomial logit
└─ Repeated observations of the same units → fixed effects (default) or random effects
Details and diagnostics: references/choosing-methods.md § Regression
```

### "Which standard errors?"

```
How is the data structured?
├─ One observation per unit, independent → heteroskedasticity-robust (HC1; HC3 for samples of a few hundred or fewer)
├─ Units grouped (students in schools, counties in states), or treatment assigned by group
│   ├─ ~50 or more clusters → cluster-robust at the level of assignment or sampling
│   ├─ ~20 to 49 clusters   → small-sample corrected cluster-robust (CR3) or wild cluster bootstrap
│   └─ fewer than ~20       → wild cluster bootstrap; fewer than ~5: aggregate or randomization inference
├─ Time series with serial correlation → Newey-West (HAC)
└─ Complex survey (strata, PSUs, weights) → survey procedures, not regression weights
   → references/choosing-methods.md § Complex survey data
```

### "Is this a complex survey?"

```
Does the file have sampling weights, strata or primary sampling unit (PSU) variables,
or does its documentation describe a multistage or stratified sample?
├─ Yes → use survey procedures for every estimate (means, tables, regressions);
│        never subset rows before estimating a subgroup: use domain estimation
│        → references/choosing-methods.md § Complex survey data
└─ No  → is it a full census or administrative file? Then do not apply survey weights.
```

### "I need to communicate findings"

```
Before sharing results:
├─ Are limitations written down?            → references/research-questions.md § Limitations
├─ Is every causal word earned by the design? → references/research-questions.md § Causal language
├─ Is uncertainty shown (CIs, N, cell sizes)?  → references/choosing-methods.md § What to report
├─ Are numbers rounded once, at display time? → references/visualization-design.md § Rounding
└─ Does the reader need plain language?       → the science-communication skill (if installed)
```

### Not covered here

These are outside this skill:

- deep causal methods (implementing regression discontinuity, synthetic control, matching and weighting
  estimators, modern staggered difference-in-differences estimators, causal machine learning, mediation)
- Bayesian modeling and survival analysis
- geospatial and network analysis
- qualitative analysis of interviews or open-ended text
- coding free text with a model

If the user needs one of them, say that no skill covers it. Name the method papers and packages to consult,
and say whether you opened them in this conversation, as `CLAUDE.md` asks in "Say what you actually checked".
Suggest that a specialist review the design. If the team will use the method again, offer to build a method
skill for it, as `research-orchestrator` (if installed) describes in "Building the team's knowledge". Then later
work starts from checked sources. Text about people is handled as `CLAUDE.md` says, whatever the method.

## Language routing

Teams differ: some work mainly in R or Python, others mainly in a statistical package such as Stata, SAS or
SPSS. Use the language the user is working in. When it is unclear, ask, and suggest the first of the team's
languages in Team settings (`CLAUDE.md`), or the language of the existing code for work that will join it.
Where a language skill exists, open it before giving tool-specific advice or writing code. Check that the
package is installed, and never install it without asking (`CLAUDE.md`). Some products are licensed modules
(SAS/ETS, SPSS Complex Samples): check that the site has the module before relying on it. In SAS,
`proc setinit; run;` lists the licensed products and their expiry dates in the log, and
`proc product_status; run;` lists the installed products and their versions.

The R column routes to skills. The other columns name commands at table depth. No skill carries Python, Stata,
SAS or SPSS syntax. So check a command in the program's own documentation (Python package docs, Stata's help
files, SAS's documentation, IBM's Command Syntax Reference for SPSS) before relying on it.

| Task | R | Python | Stata | SAS | SPSS |
|------|---|--------|-------|-----|------|
| Read, clean, reshape, merge | `tidyverse` skill (dplyr, tidyr, readr, readxl) | pandas | `import delimited`, `import excel`, `merge`, `append`, `reshape`, `collapse` | DATA step, PROC SQL, PROC SORT, PROC TRANSPOSE, PROC IMPORT | `GET DATA`, `GET FILE`, `MATCH FILES`, `ADD FILES`, `AGGREGATE`, `VARSTOCASES` |
| Profile data | `str()`, `summary()`, `dplyr::count()` | `info()`, `describe()`, `value_counts()` | `describe`, `summarize`, `codebook`, `tabulate`, `misstable summarize` | PROC CONTENTS, PROC MEANS, PROC FREQ, PROC UNIVARIATE | `DISPLAY DICTIONARY`, `DESCRIPTIVES`, `FREQUENCIES`, `EXAMINE` |
| Descriptive and weighted tables | `tidyverse` skill; `r-stats` skill | pandas `groupby` | `tabstat`, `table`, `tabulate` with weights | PROC MEANS or SUMMARY (WEIGHT), PROC FREQ, PROC TABULATE | `MEANS`, `CROSSTABS`, `CTABLES`, after `WEIGHT BY` |
| Static charts | `ggplot2` skill | matplotlib (or seaborn) | `graph twoway`, `graph bar` | PROC SGPLOT, PROC SGPANEL | `GGRAPH` (Chart Builder) |
| OLS, logit, Poisson, GLM | `r-stats` skill | statsmodels | `regress`, `logit`, `poisson`, `glm`; `margins` for marginal effects | PROC REG, PROC LOGISTIC, PROC GENMOD, PROC GLM | `REGRESSION`, `LOGISTIC REGRESSION`, `GENLIN` |
| Robust and clustered standard errors | `r-stats` skill (sandwich) for `lm`/`glm` models; `fixest` skill for fixed-effects models | statsmodels `cov_type=` | `vce(robust)`, `vce(hc3)`, `vce(cluster id)` | PROC REG (`/ hcc hccmethod=1` for HC1), PROC SURVEYREG (CLUSTER), PROC GENMOD (REPEATED) | `UNIANOVA` with `/ROBUST`; `GENLIN` with `/REPEATED` (clustered) |
| Fixed effects, difference-in-differences, IV | `fixest` skill | pyfixest or linearmodels | `xtreg, fe`, `areg`, `didregress`, `ivregress`; community-contributed `reghdfe` | PROC GLM (ABSORB), PROC PANEL and PROC SYSLIN (SAS/ETS) | no dedicated fixed-effects command (indicator variables in `UNIANOVA` or `REGRESSION`); `2SLS` |
| Random effects, multilevel | `plm` or `lme4` package (no skill) | linearmodels, statsmodels | `xtreg, re`, `mixed` | PROC PANEL, PROC MIXED | `MIXED`, `GENLINMIXED` |
| Complex survey estimation | `survey` package (no skill) | limited support; prefer another column | `svyset`, then the `svy:` prefix with `subpop()` | PROC SURVEYMEANS, SURVEYFREQ, SURVEYREG, SURVEYLOGISTIC | Complex Samples: `CSPLAN`, `CSDESCRIPTIVES`, `CSTABULATE`, `CSGLM`, `CSLOGISTIC` |
| Multiple imputation | `mice` package (no skill) | limited support; prefer another column | `mi impute`, `mi estimate` | PROC MI, PROC MIANALYZE | `MULTIPLE IMPUTATION` |
| Prediction, clustering, PCA | `tidymodels` skill | scikit-learn | `lasso`, `cluster kmeans`, `pca` | PROC HPSPLIT, PROC FASTCLUS, PROC PRINCOMP | `TREES`, `QUICK CLUSTER`, `FACTOR` |
| Time series | `r-stats` skill | statsmodels | `tsset`, `arima`, `newey` | PROC ARIMA, PROC AUTOREG (SAS/ETS) | `TSMODEL` |
| Tables to Excel | `writexl` or `openxlsx` package | pandas `to_excel` | `putexcel`, `export excel` | ODS EXCEL, PROC REPORT, PROC EXPORT | `OUTPUT EXPORT`, `SAVE TRANSLATE` |

Survey methods in each language are compared in `references/choosing-methods.md` ("Complex survey data").

## Related skills

All of these are part of this kit; use each one "if installed". The R skills form a removable R pack.

| Skill | Use it for |
|-------|------------|
| `tidyverse` | R syntax for reading, cleaning, reshaping and merging data |
| `ggplot2` | R syntax for charts, after `references/visualization-design.md` has settled the design |
| `fixest` | R fixed effects, difference-in-differences, IV, and the standard errors of those models |
| `tidymodels` | R prediction and machine learning workflows |
| `r-stats` | Base R models (`lm`, `glm`) with robust and clustered standard errors, tests, and time series |
| `science-communication` | Writing findings for non-technical readers: briefs, memos, slides |
| `coding-standards` | Script headers, file naming and versions, running scripts in each language, printing versions |
| `research-orchestrator` | The project folder, `SESSION_NOTES.md`, and when to use the helper agents |

## References

| File | Read when… |
|------|------------|
| `references/research-questions.md` | Scoping a question, proposing an approach, deciding when to check in, writing up causal or associational findings, limitations, or a decision log |
| `references/eda-checklist.md` | Meeting a new or unfamiliar dataset; writing a data dictionary; deciding whether data is fit for the question |
| `references/transformation-validation.md` | Writing or reviewing any filter, merge, reshape, aggregation or type conversion; reading a SAS log for silent problems |
| `references/choosing-methods.md` | Choosing between descriptive analysis, regression, survey methods, prediction, or a causal design; choosing standard errors; deciding what to report |
| `references/visualization-design.md` | Before making any chart or display table; rounding numbers for display; checking accessibility |

## About this skill
- Source: ported from DAAF (Data Analyst Augmentation Framework) `data-scientist` skill, commit 99ac264 (2026-11-03); adapted for Claude Code (the Claude Desktop app's Code tab); ported from daaf-copilot-lite.
- Last updated: 2026-12-03. Written against: n/a (methodology only; no package versions assumed).
- Owner: <team to assign>. Boundaries: script conventions are in `coding-standards`; R syntax is in `tidyverse`, `ggplot2`, `fixest`, `tidymodels` and `r-stats`; plain-language reporting is in `science-communication`; project folders and session notes are in `research-orchestrator`.
- Content beyond this skill is general model knowledge. Say so, and offer to check against the installed version's documentation.
