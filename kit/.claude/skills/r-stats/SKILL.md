---
name: r-stats
description: >-
  Statistical models and tests in base R and its companions: lm() for OLS and
  WLS, glm() for logit, probit, Poisson and other families, MASS for negative
  binomial and ordered logit; robust, clustered, Newey-West and bootstrap
  standard errors (sandwich, lmtest); diagnostics; classical tests; base time
  series; tables and marginal effects (broom, modelsummary, marginaleffects). Use
  when fitting, checking, testing or reporting such models in R, or matching a
  SAS or Stata regression in R. Not for fixed effects, panel or
  difference-in-differences regressions (use fixest), predictive machine learning
  (use tidymodels), data preparation (use tidyverse), or choosing the method (use
  data-scientist).
license: MIT
---

# R Stats

This skill covers R's statistical modeling toolkit: base `stats` (`lm()`, `glm()`,
classical tests, time series) and the packages that complete it:

- `sandwich` for robust and clustered variance estimators
- `lmtest` for testing coefficients with any covariance matrix
- `car` for diagnostics and hypothesis tests
- `MASS` for negative binomial, ordered logit and robust regression
- `broom` for tidy output, and `modelsummary` for regression tables
- `marginaleffects` for effects on the response scale

Use it for estimation and inference with these models. Use `fixest` when the model
absorbs fixed effects or is a panel or difference-in-differences design. Use
`tidymodels` when the goal is predicting new cases, and `data-scientist` to decide
which method answers the question (each if installed).

**Part of the optional R pack.** This skill is one of the kit's R skills (`tidyverse`, `ggplot2`,
`fixest`, `r-stats` and `tidymodels`). A team that does not use R can park them: `/kit-setup` moves
their folders out of `.claude/skills/` without deleting anything (see "Making it yours" in
`DAAF_LITE_README.md`). Other skills mention them only "if installed", so nothing else breaks.

## Which Skill Owns the Model?

| The task | Skill |
|----------|-------|
| OLS, WLS, GLMs (logit, probit, Poisson, negative binomial, Gamma), ordered logit | `r-stats` |
| Robust, clustered, Newey-West or bootstrap SEs on those models | `r-stats` |
| Diagnostics, joint tests, classical tests, ARIMA | `r-stats` |
| Many fixed effects absorbed (entity, time), panel regressions, DiD and event studies, IV with fixed effects | `fixest` |
| Predicting outcomes for new cases: train/test splits, cross-validation, tuning, model comparison on held-out data | `tidymodels` |
| Which model, which assumptions, whether the design identifies an effect | `data-scientist` |
| Survey weights with strata and clusters | the `survey` package; no skill in this kit covers it, so say the guidance is general knowledge |
| Random effects or multilevel models | the `lme4` package; no skill in this kit covers it |

A few dummy variables (`factor(region)`) in `lm()` are fine here. When the fixed
effects number in the hundreds, or the question is a panel or DiD design, switch
to `fixest`. `references/gotchas.md` § 7 lists the boundary in detail.

## Before You Start

- **Running a script.** Model code lives in a script under `scripts/`. Run it
  from its file with a log, as `coding-standards` shows (if installed; "Running
  scripts"), and name it as `coding-standards` says (if installed). The
  `tidyverse` skill (if installed) adds what is specific to running R.
- **Packages.** Check that the package is installed, and never install it without
  asking (`CLAUDE.md`). `stats` ships with R, and `MASS` is a recommended package
  that comes with it. The packages sandwich, lmtest, car, broom, modelsummary,
  marginaleffects, tseries and forecast may not be installed. Check with
  `packageVersion("sandwich")` in a script.
- **Print what a reviewer needs.** Rows in the file versus observations used
  (`nobs(fit)`), the reference level of each factor, the covariance estimator, and
  the full coefficient table. Model functions drop incomplete rows silently.
- **Base R plots in a script** go to a stray `Rplots.pdf` unless you open a device:
  `png("output/figures/06_completion_logit_a_resid.png", width = 1600, height = 1200, res = 200)`, plot,
  then `dev.off()`. For publication figures use `ggplot2`.

## A Project Script, End to End

```r
# 06_completion_logit_a.R : logit of program completion, clustered by site (2026-11-03)
# INTENT: Logit of program completion on prior score and income group,
#         with standard errors clustered by site, and average marginal effects
# INPUTS: data/processed/04_build_analysis_a.csv (written by 04_build_analysis_a.R)
# OUTPUTS: output/tables/06_completion_logit_a_coefs.csv (unrounded)
#          output/tables/06_completion_logit_a_table.md
# ASSUMES: completed is coded 0/1; one row per student; enough sites to cluster
#          (rule of thumb: about 50 or more; with 20 to 49, a small-sample correction)
# CHANGED FROM PREVIOUS VERSION: none (first version).

library(readr)
library(dplyr)
library(sandwich)
library(lmtest)
library(broom)
library(marginaleffects)
library(modelsummary)

df <- read_csv("data/processed/04_build_analysis_a.csv", show_col_types = FALSE)
stopifnot(all(df$completed %in% c(0, 1)))
df <- df |> mutate(income_group = relevel(factor(income_group), ref = "middle"))
cat("Reference level for income_group:", levels(df$income_group)[1], "\n")

fit <- glm(completed ~ prior_score + income_group, data = df, family = binomial)
cat("Rows in file:", nrow(df), "| used:", nobs(fit),
    "| dropped for missing values:", nrow(df) - nobs(fit), "\n")
cat("Sites (clusters):", n_distinct(df$site), "\n")

# Clustered covariance (glm default: HC0 with the G/(G-1) cluster adjustment)
V <- vcovCL(fit, cluster = ~ site)
ct <- coeftest(fit, vcov = V)
print(ct)

# Unrounded coefficients for the reviewer; odds ratios alongside
coefs <- tidy(ct, conf.int = TRUE) |>
  mutate(odds_ratio = exp(estimate),
         or_low = exp(conf.low), or_high = exp(conf.high))
write_csv(coefs, "output/tables/06_completion_logit_a_coefs.csv")

# Effects on the probability scale, with the same clustered covariance
ame <- avg_slopes(fit, vcov = V)
print(ame)

# Formatted table: rounding happens once, here (fmt), never earlier
modelsummary(list("Completion (logit, odds ratios)" = fit),
             vcov = ~ site, exponentiate = TRUE, fmt = 2,
             output = "output/tables/06_completion_logit_a_table.md")

sessionInfo()
```

## Version Notes

Written against R 4.5.3 with sandwich 3.1-1, lmtest 0.9-40, car 3.1-5, broom
1.0.12, MASS 7.3-65, modelsummary 2.6.0 and marginaleffects 0.32.0. The team's
versions may differ; marginaleffects in particular changes its interface between
releases, so check `packageVersion()` when an example fails.

Checked against the package documentation on 2026-11-03; newer releases then: R
4.6.2, sandwich 3.1-3, broom 1.0.13, MASS 7.3-66 and marginaleffects 1.0.0
(verify against your version). marginaleffects 1.0.0 (September 2026) removed the
`byfun` argument and `autodiff()`, which this skill does not use. The functions,
arguments and output columns used here are documented as unchanged. But joint tests
by name are stricter, so re-run the `hypotheses(..., joint = )` examples.
R 4.6.0 changed `wilcox.test()` p-values for small samples with ties (see
`references/tests.md`).

| Package | Role |
|---------|------|
| `sandwich` | `vcovHC()` (HC0-HC5), `vcovCL()` (clustered), `vcovHAC()`/`NeweyWest()`/`kernHAC()` (time series), `vcovBS()` (bootstrap) |
| `lmtest` | `coeftest()`, `coefci()`, `waldtest()`, `bptest()`, `dwtest()`, `bgtest()`, `resettest()` |
| `car` | `vif()`, `linearHypothesis()`, `Anova()` type II/III, `ncvTest()`, influence plots |
| `broom` | `tidy()`, `glance()`, `augment()` for 100+ model classes |
| `MASS` | `glm.nb()`, `polr()`, `rlm()`, `stepAIC()` |
| `modelsummary` | Multi-model tables to Markdown, Word, LaTeX, PNG or a data frame |
| `marginaleffects` | `avg_slopes()`, `avg_comparisons()`, `avg_predictions()`, `hypotheses()` |

## How to Use This Skill

| File | Covers | Read when |
|------|--------|-----------|
| `references/quickstart.md` | `lm()`, `summary()`, `confint()`, `predict()`, formula syntax, WLS, contrasts, `anova()`, `rlm()`, `stepAIC()` | Starting any model, or a formula question |
| `references/glm.md` | Families and links, logit/probit, Poisson with offsets, negative binomial, Gamma, ordered logit, deviance, overdispersion, odds ratios | Binary, count, ordinal or skewed outcomes |
| `references/robust-se.md` | HC types, clustered (one- and two-way), HAC/Newey-West, bootstrap, robust SEs in tests and tables | Any non-classical standard error |
| `references/diagnostics.md` | VIF, heteroskedasticity, normality, RESET, serial correlation, joint tests, influence, residual plots | Checking assumptions |
| `references/reporting.md` | broom, modelsummary tables (including Excel output and rounding), marginaleffects | Tables, effects, or anything a reader will see |
| `references/tests.md` | t, chi-squared, Fisher, Wilcoxon, proportion, Kolmogorov-Smirnov, correlation tests | Classical hypothesis tests |
| `references/time-series.md` | `ts`, ACF/PACF, `arima()`, decomposition, stationarity tests, forecasting | Time series |
| `references/gotchas.md` | `I()` in formulas, contrasts, `na.action`, `predict()` type, convergence, r-stats vs fixest | Debugging or reviewing |

The references apply to advice as much as to code. When recommending a model,
reviewing an analysis plan, or answering a question that touches one of these
topics, open the reference. It carries caveats and exact function signatures that
general knowledge gets wrong (for example, `vcovHAC()` silently ignores a
`kernel =` argument).

## Quick Decision Trees

### "I need to fit a regression"

```
What kind of outcome?
├─ Continuous
│   ├─ OLS                          → references/quickstart.md
│   ├─ Known unequal precision      → WLS, references/quickstart.md
│   │   (WLS is not survey weighting: see the table above)
│   ├─ Resistant to outliers        → MASS::rlm(), references/quickstart.md
│   └─ Many fixed effects or panel  → use fixest instead
├─ Binary (0/1)                     → logit or probit, references/glm.md
├─ Count (0, 1, 2, ...)             → Poisson, or negative binomial if overdispersed, references/glm.md
├─ Ordered categories               → MASS::polr(), references/glm.md
├─ Positive and right-skewed        → Gamma with log link, references/glm.md
└─ Then: robust or clustered SEs?   → references/robust-se.md
```

### "I need to check the model"

```
Which assumption?
├─ Constant variance        → lmtest::bptest(), car::ncvTest()   (diagnostics.md)
├─ Normal residuals         → shapiro.test(), car::qqPlot()      (diagnostics.md)
├─ Multicollinearity        → car::vif()                         (diagnostics.md)
├─ Functional form          → lmtest::resettest()                (diagnostics.md)
├─ Serial correlation       → lmtest::dwtest(), bgtest()         (diagnostics.md)
├─ Influential observations → cooks.distance(), influencePlot()  (diagnostics.md)
└─ Count overdispersion     → dispersion check                   (glm.md)
```

### "I need a classical test"

```
├─ Two means           → t.test() (Welch by default); wilcox.test() if non-normal
├─ Paired measurements → t.test(paired = TRUE); wilcox.test(paired = TRUE)
├─ Proportions         → prop.test()
├─ Two categoricals    → chisq.test(); fisher.test() for small expected counts
└─ Correlation         → cor.test(method = "pearson" / "spearman" / "kendall")
All in references/tests.md.
```

## Quick Reference

| Operation | Code |
|-----------|------|
| OLS | `lm(y ~ x1 + x2, data = df)` |
| WLS | `lm(y ~ x1 + x2, data = df, weights = w)` |
| Logit | `glm(y ~ x1 + x2, data = df, family = binomial)` |
| Probit | `glm(y ~ x1 + x2, data = df, family = binomial(link = "probit"))` |
| Poisson | `glm(count ~ x1 + x2, data = df, family = poisson)` |
| Negative binomial | `MASS::glm.nb(count ~ x1 + x2, data = df)` |
| Robust SE (HC1) | `coeftest(fit, vcov = vcovHC(fit, type = "HC1"))` |
| Clustered SE | `coeftest(fit, vcov = vcovCL(fit, cluster = ~ group))` |
| Tidy coefficients | `broom::tidy(fit, conf.int = TRUE)` |
| Predicted probabilities | `predict(fit, newdata = new_df, type = "response")` |
| Joint test | `car::linearHypothesis(fit, c("x1 = 0", "x2 = 0"))` |
| Average marginal effects | `marginaleffects::avg_slopes(fit)` |
| Table of models | `modelsummary::modelsummary(list(fit1, fit2), vcov = "HC1")` |

### Formula syntax

```r
y ~ x1 + x2            # additive terms
y ~ x1 * x2            # main effects plus interaction: x1 + x2 + x1:x2
y ~ x1:x2              # interaction only
y ~ factor(region)     # categorical
y ~ x1 + I(x1^2)       # I() protects arithmetic: ^ means something else in formulas
y ~ log(income) + age  # functions work directly
y ~ 0 + x1             # no intercept
```

### Five mistakes to catch in review

1. `predict()` on a `glm` returns log-odds by default; probabilities need
   `type = "response"`.
2. `y ~ x^2` is just `y ~ x`; a squared term needs `I(x^2)`.
3. Two models fitted on different rows (different missing values) are not
   comparable with `anova()`; fit both on the same complete cases.
4. `anova(fit)` is sequential (order-dependent); use `car::Anova(type = "II")`.
5. Clustered SEs with few clusters are unreliable. No single source sets these
   cut-offs, but as rules of thumb: about 50 or more clusters is fine. With 20 to
   49, use a small-sample correction (such as CR3) or a wild cluster bootstrap.
   With fewer than about 20, use a wild cluster bootstrap. Say so, and ask
   `data-scientist` (if installed) about the alternatives.

## Matching SAS or Stata Output

Added for this kit as general knowledge: confirm against the SAS or Stata log on
the same data (coefficients first, then standard errors) before relying on it.

| Goal | SAS | Stata | R |
|------|-----|-------|---|
| OLS, classical SEs | `PROC REG`, `PROC GLM` | `regress y x` | `lm(y ~ x)` |
| Heteroskedasticity-robust | `PROC REG` with `HCC HCCMETHOD=1` | `regress y x, robust` | `vcovHC(fit, type = "HC1")` |
| Clustered (linear) | `PROC SURVEYREG` with `CLUSTER` | `regress y x, vce(cluster g)` | `vcovCL(fit, cluster = ~ g, type = "HC1")` and `coeftest(..., df = G - 1)` |
| Logit | `PROC LOGISTIC` with `(EVENT='1')` | `logit y x` | `glm(y ~ x, family = binomial)` |
| Poisson / negative binomial | `PROC GENMOD` `DIST=POISSON` / `NEGBIN` | `poisson` / `nbreg` | `glm(family = poisson)` / `MASS::glm.nb()` (its `theta` is 1 / alpha: compare `1 / fit$theta` with Stata's alpha or SAS's Dispersion) |
| Ordered logit | `PROC LOGISTIC` (ordinal outcome; its slopes have the opposite sign to Stata and R unless you add `DESCENDING`) | `ologit` | `MASS::polr()` |
| Two-sample t-test | `PROC TTEST` (prints both the Pooled and the Satterthwaite rows) | `ttest x, by(g)` (equal variances; add `unequal` for Satterthwaite) | `t.test(x ~ g, data = df, var.equal = TRUE)` matches Stata's default; R's default is the unequal-variance test, which corresponds to Stata's `unequal`, not its `welch` option |
| Chi-squared / Fisher | `PROC FREQ` with `CHISQ` / `FISHER` | `tab a b, chi2 exact` | `chisq.test(table(a, b), correct = FALSE)` / `fisher.test()` (R's default corrects 2 × 2 tables, matching SAS's "Continuity Adj. Chi-Square" row instead) |

Where results usually disagree, and why:

- **Which outcome level is modeled.** `PROC LOGISTIC` models the lowest ordered
  value by default, so with a 0/1 outcome it models Y = 0 unless you add
  `(EVENT='1')` or `DESCENDING`. R models y = 1. Signs flip. For an ordinal
  outcome, `PROC LOGISTIC` models the cumulative probability of the lower levels
  with intercept *plus* x′β. `ologit` and `polr()` use cutpoint *minus* xβ, so the
  slope signs differ. Check one coefficient's sign against the other program.
- **Reference categories.** R and Stata use the first level as the reference.
  SAS `CLASS` variables use the last level by default, and `PROC LOGISTIC` uses
  effect coding unless `PARAM=REF`. Coefficients differ until these match.
- **Small-sample adjustments and degrees of freedom** for robust and clustered
  SEs (see `references/robust-se.md`, which documents R's defaults).
- **Rows used.** All three drop rows with a missing value in the model. haven
  reads SAS special and Stata extended missings as tagged `NA`, which R drops
  like any other `NA`. The usual mismatch is a missing-value code stored as a
  number (-9, 999), or a CSV export that writes `.a` or `.` as text. Compare the
  number of observations each program used before comparing coefficients.

## Naming What You Relied On

Name the estimator and the package that computed the standard errors in the
methods note. Name the method paper or package you relied on, and say whether you
opened it in this conversation (`CLAUDE.md`, "Say what you actually checked").
`citation("sandwich")` prints the reference for the installed version. The main
ones:

> R Core Team. R: A Language and Environment for Statistical Computing. R
> Foundation for Statistical Computing, Vienna, Austria. https://www.R-project.org/

> Zeileis, A. (2004). "Econometric Computing with HC and HAC Covariance Matrix
> Estimators." *Journal of Statistical Software*, 11(10), 1-17. (sandwich)

> Zeileis, A. & Hothorn, T. (2002). "Diagnostic Checking in Regression
> Relationships." *R News*, 2(3), 7-10. (lmtest)

> Fox, J. & Weisberg, S. (2019). *An R Companion to Applied Regression*, 3rd ed.
> Sage. (car)

> Arel-Bundock, V. (2022). "modelsummary: Data and Model Summaries in R."
> *Journal of Statistical Software*, 103(1), 1-23.

> Arel-Bundock, V., Greifer, N., & Heiss, A. (2024). "How to Interpret
> Statistical Models Using marginaleffects for R and Python." *Journal of
> Statistical Software*, 111(9), 1-32.

## About this skill
- Source: ported from DAAF (Data Analyst Augmentation Framework) `r-stats` skill, commit 99ac264 (2026-11-03); adapted for Claude Code (the Claude Desktop app's Code tab); ported from daaf-copilot-lite.
- Last updated: 2026-12-03. Written against: R 4.5.3 stats; sandwich 3.1-1, lmtest 0.9-40, car 3.1-5, broom 1.0.12, MASS 7.3-65, modelsummary 2.6.0, marginaleffects 0.32.0. Checked against the package documentation on 2026-11-03; newer releases then: R 4.6.2, sandwich 3.1-3, broom 1.0.13, MASS 7.3-66, marginaleffects 1.0.0 (verify against your version; see Version Notes).
- Owner: <team to assign>. Boundaries: `fixest` for absorbed fixed effects, panel and difference-in-differences regressions; `tidymodels` for predictive machine-learning workflows; `tidyverse` for data preparation; `ggplot2` for figures; `data-scientist` for method choice and assumptions (each if installed).
- Content beyond this skill is general model knowledge. Say so, and offer to check against the installed version's documentation.
