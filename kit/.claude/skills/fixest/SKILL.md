---
name: fixest
description: >-
  Fixed-effects, panel and difference-in-differences regression in R with fixest: feols, fepois and feglm with many absorbed fixed effects, instrumental variables, Sun-Abraham event studies, clustered and HAC standard errors, and etable and coefplot output. Use when an R analysis needs a regression with fixed effects, panel data, an instrument or a DiD or event-study design, when translating Stata reghdfe, xtreg or ivreghdfe code, or when fixest output looks wrong (singletons removed, collinear variables dropped, changed standard errors). Not for lm or glm without fixed effects (use r-stats), predictive machine learning (use tidymodels), or choosing the method or design (use data-scientist).
license: MIT
---

# fixest

fixest is the standard R package for regressions with many fixed effects. It estimates OLS
(`feols`), Poisson (`fepois`), GLMs such as logit and probit (`feglm`), negative binomial
(`fenegbin`) and custom nonlinear models (`feNmlm`) while absorbing any number of fixed-effect
dimensions quickly. The same formula handles instrumental variables, difference-in-differences
(two-way fixed effects and the Sun-Abraham estimator through `sunab()`), and event studies.
Standard errors can be switched after estimation (IID, robust, one- or two-way clustered,
Newey-West, Driscoll-Kraay, Conley spatial), and `etable()`, `coefplot()` and `iplot()` turn
results into tables and plots. This skill carries the syntax and the traps. It does not decide
whether a fixed-effects or DiD design is credible for the question. That judgment belongs to the
`data-scientist` skill (if installed) and, above all, to the analyst.

**Part of the optional R pack.** This skill is one of the kit's R skills (`tidyverse`, `ggplot2`,
`fixest`, `r-stats` and `tidymodels`). A team that does not use R can park them: `/kit-setup` moves
their folders out of `.claude/skills/` without deleting anything (see "Making it yours" in
`DAAF_LITE_README.md`). Other skills mention them only "if installed", so nothing else breaks.

## What fixest is good at

- **One formula, three parts:** regressors, then fixed effects after `|`, then
  `endogenous ~ instruments` after a second `|`.
- **Fast absorption:** fixed effects are demeaned away rather than estimated as dummies, so a
  model with thousands of districts and years runs in seconds.
- **Post-estimation inference:** estimate once, then try `summary(fit, vcov = ~state)` or
  `vcov = "hetero"` without re-estimating.
- **Many models at once:** `sw()`, `csw()` and `c(y1, y2)` estimate a grid of specifications
  in one call, and `etable()` lines them up side by side.
- **Staggered DiD:** `sunab()` implements Sun and Abraham (2021), which avoids the bias two-way
  fixed effects can show when treatment timing varies and effects differ.

## Before you start

**Packages.** Check that the package is installed, and never install it without asking
(`CLAUDE.md`). Put the check at the top of the script, as in the example below. Then a missing
fixest stops the run with a plain message instead of a confusing error later.

**Work file-first.** Save every regression to a script under the project's `scripts/` folder. Run
it from its file with a log, as `coding-standards` shows (if installed; "Running scripts"), and
name it as `coding-standards` says (if installed). The `tidyverse` skill (if installed) adds what
is specific to running R.

**Record the specification choices in the header.** For regressions, `INTENT` and `ASSUMES`
should say why this estimator, why these fixed effects, why this clustering level, and what
identifying assumption the result rests on.

### Example script

`scripts/04_fe_main_a.R`:

```r
# 04_fe_main_a.R : policy and outcome, district and year fixed effects (2026-11-03)
# INTENT: Estimate the association between the policy and the outcome, net of
#         stable district differences and statewide year shocks.
# INPUTS: data/processed/03_build_panel_a_district_panel.csv (written by 03_build_panel_a.R;
#         one row per district-year)
# OUTPUTS: output/tables/04_fe_main_a.csv
# ASSUMES: policy varies within district over time; errors are correlated within
#          district, the level at which the policy was assigned, so standard
#          errors are clustered by district.
# CHANGED FROM PREVIOUS VERSION: none (first version).

if (!requireNamespace("fixest", quietly = TRUE)) {
  stop("Package 'fixest' is not installed. Ask the user how they want to install it.")
}
library(fixest)

df <- read.csv("data/processed/03_build_panel_a_district_panel.csv",
               colClasses = c(district_id = "character"))   # keep leading zeros in IDs
cat("Rows read:", nrow(df), " Districts:", length(unique(df$district_id)), "\n")

fit <- feols(outcome ~ policy + enrollment | district_id + year,
             data = df, vcov = ~district_id)

# Validation numbers: rows used, rows dropped, and the estimate itself
cat("Observations used:", nobs(fit), "of", nrow(df), "\n")
cat("Rows dropped (missing values or singleton fixed effects):", nrow(df) - nobs(fit), "\n")
print(summary(fit))

dir.create("output/tables", recursive = TRUE, showWarnings = FALSE)
write.csv(etable(fit), "output/tables/04_fe_main_a.csv")
cat("Table saved: output/tables/04_fe_main_a.csv\n")

sessionInfo()
```

If many rows were dropped, find out why before interpreting the estimate (see
`references/gotchas.md`): a quiet loss of a fifth of the sample changes what the coefficient
describes.

## Reference files

The references live in `.claude/skills/fixest/references/`. Open only the one the task needs,
and do not load them all. The routing below applies to advice as much as to code. Recommending a
standard-error choice or reviewing a DiD plan calls for the reference just as writing the script
does. The references carry exact argument names and defaults that general knowledge gets wrong.

| File | Read when… |
|------|------------|
| `quickstart.md` | Writing a first fixest model; formula syntax; multi-estimation (`sw`, `csw`); loading SAS, Stata, Excel or CSV data; translating Stata commands |
| `fixed-effects.md` | Choosing or interacting fixed effects (`^`), varying slopes, recovering fixed effects with `fixef()`, singleton removal |
| `standard-errors.md` | Choosing or switching standard errors; clustering level; two-way clustering; Newey-West, Driscoll-Kraay, Conley; small-sample corrections; matching Stata |
| `iv.md` | Instrumental variables: three-part formula, first-stage diagnostics, weak-instrument tests |
| `did.md` | Two-way fixed-effects DiD, event studies with `i()`, Sun-Abraham `sunab()`, pre-trend checks, other staggered-DiD packages |
| `reporting.md` | Regression tables (`etable`), coefficient and event-study plots, saving tables and figures to the project's `output/` folder |
| `models.md` | Poisson, logit and probit, negative binomial and nonlinear models with fixed effects; marginal effects |
| `gotchas.md` | Anything surprising: changed standard errors, singletons, collinear variables, Poisson separation, formula parsing, coming from pyfixest |

## Quick decision trees

### "I need to run a regression"

```
What kind of regression?
├─ OLS with fixed effects            → references/quickstart.md
├─ IV / 2SLS (with or without FE)    → references/iv.md
├─ Count outcome with FE (Poisson)   → references/models.md (fepois)
├─ Binary outcome with FE            → references/models.md (LPM with feols, or feglm)
├─ Several specifications at once    → references/quickstart.md (sw, csw)
├─ No fixed effects, plain lm/glm    → the r-stats skill (if installed)
└─ Prediction judged on held-out data → the tidymodels skill (if installed)
```

### "I need difference-in-differences"

```
DiD design?
├─ One treatment date (2×2 or common timing) → references/did.md (TWFE)
├─ Staggered treatment timing                → references/did.md (sunab first;
│                                               TWFE can be badly biased here)
├─ Event-study plot                          → references/did.md + references/reporting.md
├─ Pre-trend evidence                        → references/did.md (and its caveats)
└─ Which estimator is right for the design?  → the data-scientist skill (if installed)
```

### "I need to choose standard errors"

```
What structure do the errors have?
├─ Independent observations, unequal variance → vcov = "hetero"
├─ Grouped (students in schools, policy by state) → vcov = ~group, at the level of assignment
├─ Correlated along two dimensions           → vcov = ~g1 + g2
├─ Serial correlation in a panel             → Newey-West, needs panel.id
├─ Shocks shared across units                → Driscoll-Kraay, needs panel.id
└─ Spatial correlation                       → conley()
All of these: references/standard-errors.md. Fewer than about 50 clusters? As rules of thumb (no
single source sets these cut-offs), consider a small-cluster correction from 20 to 49 and a wild
cluster bootstrap below 20. Raise it with the user; the data-scientist skill covers small-cluster
corrections.
```

### "Something isn't working"

```
Having issues?
├─ Different SEs from older code        → references/gotchas.md (default changed in 0.13)
├─ Note about singletons removed       → references/gotchas.md
├─ Variable dropped as collinear        → references/gotchas.md
├─ Poisson will not converge            → references/gotchas.md
├─ Formula error, or x^2 gave just x    → references/gotchas.md
└─ Results differ from Stata            → references/standard-errors.md (Matching Stata Results)
```

## Quick reference

### Core estimation functions

| Function | Purpose |
|----------|---------|
| `feols(y ~ x \| fe, data)` | OLS with fixed effects (also IV) |
| `fepois(y ~ x \| fe, data)` | Poisson with fixed effects (also PPML gravity models) |
| `feglm(y ~ x \| fe, data, family)` | GLM such as logit or probit with fixed effects |
| `fenegbin(y ~ x \| fe, data)` | Negative binomial with fixed effects |
| `feNmlm(fml, data, family)` | Custom nonlinear predictor with fixed effects |

### Formula syntax

| Pattern | Meaning | Example |
|---------|---------|---------|
| `y ~ x1 + x2` | No fixed effects | `y ~ educ + exper` |
| `y ~ x \| fe1 + fe2` | Fixed effects | `y ~ educ \| state + year` |
| `y ~ x \| fe1^fe2` | Interacted fixed effects | `y ~ educ \| state^year` |
| `y ~ x \| fe \| x_endo ~ z` | Fixed effects plus IV | `y ~ exper \| state \| educ ~ distance` |
| `y ~ x \| 0 \| x_endo ~ z` | IV without fixed effects | |
| `i(factor, ref = val)` | Categorical with a reference level | `y ~ i(year, ref = 2015) \| state` |
| `sunab(cohort, period)` | Sun-Abraham DiD | `y ~ sunab(first_year, year) \| id + year` |
| `sw(x1, x2)` / `csw(x1, x2)` | Alternative / cumulative specifications | `y ~ csw(educ, exper) \| state` |
| `c(y1, y2) ~ x` | Several outcomes | `c(wage, hours) ~ educ \| state` |
| `I(x^2)` | A squared term (bare `x^2` is read as just `x`: no squared term) | `y ~ x + I(x^2)` |

### After estimation

```r
fit <- feols(y ~ x1 + x2 | fe, data = df, vcov = ~fe)

summary(fit)                     # results with the vcov chosen above
summary(fit, vcov = "hetero")    # same coefficients, robust standard errors
coef(fit); se(fit); confint(fit) # pieces
nobs(fit)                        # observations actually used
fixef(fit)                       # recovered fixed effects
r2(fit, type = "wr2")            # within R-squared
fitstat(fit, type = "ivf")       # first-stage F (IV models only)

etable(fit1, fit2)               # side-by-side table
coefplot(fit)                    # coefficient plot
iplot(fit)                       # event-study or i() plot
```

## Habits that keep fixest results trustworthy

1. **Write `vcov` every time.** Since fixest 0.13 the default is IID standard errors. Before
   0.13, models with fixed effects were clustered by the first fixed effect (models without
   fixed effects were IID). Old code that relied on the default now usually gives smaller
   standard errors. The only notice is a startup message after an upgrade, not a warning at
   estimation time. An explicit `vcov` also tells a reviewer what you assumed.
2. **Cluster at least at the level of assignment.** A state policy calls for state clusters, even
   when the rows are schools. Say in `ASSUMES` why you chose the level.
3. **Count what was dropped.** Print `nobs(fit)` against the input rows. Missing values,
   singleton fixed-effect groups and Poisson separation all remove rows silently.
4. **Check that the variable of interest survived.** A regressor with no variation within the
   fixed effects is dropped as collinear. If it is the one you care about, the specification
   cannot answer the question.
5. **Use `sunab()` (or another heterogeneity-robust estimator) for staggered timing.** Two-way
   fixed effects with staggered adoption can give estimates with the wrong sign.
6. **Report the first stage for IV.** Show the first-stage F or Wald statistic alongside the
   IV estimate.
7. **Describe the estimate honestly.** Fixed effects remove stable differences. They do not by
   themselves make an estimate causal. Wording findings is covered by `science-communication`
   (if installed).

## Naming what you relied on

Name the method paper or package you relied on, and say whether you opened it in this
conversation (`CLAUDE.md`, "Say what you actually checked"). For fixest itself that is Bergé,
Butts and McDermott (2026), the paper `citation("fixest")` prints, and the package documentation.
For staggered DiD with `sunab()`, it is Sun and Abraham (2021). The reference files list the method
papers for each topic.

## Related skills

| Skill | Use it for |
|-------|------------|
| `data-scientist` | Choosing the method, the design and the standard-error approach; validating merges and counts |
| `r-stats` | `lm()` and `glm()` without fixed effects; diagnostics and tests |
| `tidymodels` | Prediction and machine learning judged on held-out data |
| `tidyverse` | Reading, cleaning and reshaping the data before estimation |
| `ggplot2` | Custom figures beyond `coefplot()` and `iplot()` |
| `science-communication` | Writing the findings for policy readers |
| `coding-standards` | Script headers, file names and versions, and how to run scripts |

All are part of this kit; use each one if installed.

## About this skill
- Source: ported from DAAF (Data Analyst Augmentation Framework) `fixest` skill, commit 99ac264 (2026-11-03); adapted for Claude Code (the Claude Desktop app's Code tab); ported from daaf-copilot-lite.
- Last updated: 2026-12-03. Written against: fixest 0.14.0 (R 4.5.3). Checked against the package documentation on 2026-11-03; newer releases then: fixest 0.14.2, R 4.6.2. fixest 0.14.0 also fixed a degrees-of-freedom bug in models with several fixed effects, so p-values can differ slightly from 0.13.x (verify against your version).
- Owner: <team to assign>. Boundaries: `r-stats` for regression without fixed effects; `tidymodels` for predictive machine learning; `data-scientist` for choosing the method or design; `ggplot2` for custom figures.
- Content beyond this skill is general model knowledge. Say so, and offer to check against the installed version's documentation.
