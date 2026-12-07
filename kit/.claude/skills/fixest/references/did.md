# Difference-in-Differences

## Contents

- [TWFE DiD](#twfe-did)
- [Event Study Specification](#event-study-specification)
- [Sun-Abraham Saturated Estimator (sunab)](#sun-abraham-saturated-estimator-sunab)
- [Event Study Plotting with iplot](#event-study-plotting-with-iplot)
- [Parallel Trends Assessment](#parallel-trends-assessment)
- [Other Staggered-DiD Estimators](#other-staggered-did-estimators)

## TWFE DiD

### Basic TWFE DiD

```r
library(fixest)
data(base_did, package = "fixest")

# Classic 2x2 DiD with entity + time FE
fit <- feols(y ~ treat:post | id + period, data = base_did, vcov = ~id)
summary(fit)

# Or with a pre-computed treatment indicator (base_did has treat and post, not treated)
base_did$treated <- base_did$treat * base_did$post
fit <- feols(y ~ treated | id + period, data = base_did, vcov = ~id)
```

### When TWFE Works

TWFE DiD estimates the average effect on the treated (ATT) when:
- **Single treatment date**: All treated units start treatment at the same date
- **Parallel trends**: Treated and comparison groups would have followed
  parallel trends without treatment
- **No anticipation**: Units do not change behavior before treatment

Effects may differ across units in this canonical case (Roth, Sant'Anna,
Bilinski and Poe, 2023); the problems start when timing is staggered and
effects vary.

### When TWFE Fails

With **staggered treatment timing** and **heterogeneous treatment effects**, TWFE
can produce severely biased estimates including sign reversals. This occurs
because TWFE implicitly uses already-treated units as controls for newly-treated
units, so some comparisons receive negative weights (Goodman-Bacon, 2021;
de Chaisemartin & D'Haultfoeuille, 2020; Borusyak, Jaravel and Spiess call
these "forbidden comparisons").

**When you have staggered treatment:** Use `sunab()` for the Sun-Abraham
saturated estimator. See the section below.

## Event Study Specification

### Manual Event Study with `i()`

```r
# Create relative-time variable: periods since treatment
df$rel_year <- df$year - df$treatment_year

# Event study: i() creates dummies for each relative year, omitting -1
fit <- feols(y ~ i(rel_year, ref = -1) | entity + year, data = df,
             vcov = ~entity)

# Plot the event study
iplot(fit)
```

The `ref = -1` normalizes to the period immediately before treatment, which is
the standard convention.

### i() Operator Details

```r
# Basic categorical with reference level
y ~ i(year, ref = 2000) | entity

# Numeric interaction with categorical
y ~ i(group, x1, ref = "control")

# Binning distant periods (to reduce noise at extremes)
y ~ i(rel_year, ref = -1, bin = list("-5" = ~x <= -5, "5" = ~x >= 5))
# Bins all periods <= -5 into "-5" and all >= 5 into "5"
# (a plain vector such as bin = c(-5, 5) merges the listed values into ONE level)

# Keeping specific range
y ~ i(rel_year, ref = -1, keep = -5:10)
# Levels outside [-5, 10] get no dummy: they pool into the reference (estimates change)
```

### The `keep` and `bin` Arguments

| Argument | Purpose | Example |
|----------|---------|---------|
| `ref` | Omitted reference level | `ref = -1` |
| `keep` | Estimate dummies only for these levels (others join the reference) | `keep = -5:10` |
| `bin` | Combine extreme levels | `bin = list("-5" = ~x <= -5, "5" = ~x >= 5)` |

These are particularly useful for event studies where very early or very late
periods have few observations and noisy estimates.

## Sun-Abraham Saturated Estimator (sunab)

### What is sunab?

`sunab()` implements the Sun & Abraham (2021) interaction-weighted estimator for
staggered DiD. It fully saturates the model with cohort-by-relative-time
indicators, then aggregates using appropriate weights. This avoids the negative
weighting problem of TWFE.

### Basic Usage

```r
data(base_stagg, package = "fixest")

# sunab(cohort_var, time_var)
# cohort_var = year unit first treated (0 or Inf for never-treated)
# time_var = calendar time period
fit <- feols(y ~ x1 + sunab(year_treated, year) | id + year,
             data = base_stagg, vcov = ~id)
summary(fit)
iplot(fit)
```

`sunab()` is meant to be used inside the `feols()` formula, where the
cohort-by-period coefficients are aggregated automatically; called on its own it
only returns the matrix of interaction dummies.

### sunab Arguments

| Argument | Purpose | Example |
|----------|---------|---------|
| 1st positional | Cohort variable (year of treatment) | `year_treated` |
| 2nd positional | Time variable (calendar period) | `year` |
| `ref.p` | Reference period(s) | `ref.p = -1` (default) |
| `ref.c` | Reference cohort | `ref.c = min(cohort)` |
| `bin.rel` | Bin relative periods (`bin` bins cohorts and calendar periods alike) | `bin.rel = "bin::2"` |
| `att` | Report ATT only | `att = TRUE` |

### Aggregation

```r
# Dynamic event study (default)
fit <- feols(y ~ sunab(year_treated, year) | id + year,
             data = base_stagg, vcov = ~id)
summary(fit)

# Aggregate to overall ATT
summary(fit, agg = "ATT")

# Aggregate by cohort
summary(fit, agg = "cohort")

# Aggregate by period
summary(fit, agg = "period")
```

The `agg` argument in `summary()` provides different levels of aggregation:

| `agg` Value | What It Reports |
|-------------|-----------------|
| (none) | ATT by relative period (the default aggregation) |
| `FALSE` | All cohort-by-period estimates (`summary(fit, agg = FALSE)`) |
| `"ATT"` | Single overall treatment effect |
| `"cohort"` | Treatment effect by cohort (treatment-year group) |
| `"period"` | Treatment effect by relative time period |

### Data Requirements for sunab

1. **Cohort variable**: Must indicate the year (or period) the unit first
   received treatment. Never-treated units should have a value that is never
   observed as a treatment time (e.g., 0 or Inf or 10000). Careful: any cohort
   outside the observed periods counts as never treated, so a cohort earlier
   than the first observed period (always treated) is also treated as never
   treated; recode such units before estimating.
2. **Time variable**: Calendar time period.
3. **Unit identifier**: In the FE specification (e.g., `| id + year`).
4. **Never-treated units**: Strongly recommended. Without them, `sunab()`
   appears not to fall back to the last-treated cohort as the reference. It
   creates dummies for every cohort, and fixest drops the collinear cohort x
   period terms (observed; not stated in the documentation, so verify against
   your version). To use the last-treated cohort as the control, name it in `ref.c`
   (no dummies are created for it, but its observations stay in the sample,
   including its own treated periods).

### Complete sunab Example

```r
library(fixest)
data(base_stagg, package = "fixest")

# Examine the data structure
cat("Cohort values:", sort(unique(base_stagg$year_treated)), "\n")
# year_treated: 10000 (never-treated), 2-10 (treatment cohorts); year: 1-10

# Estimate Sun-Abraham
fit_sa <- feols(y ~ x1 + sunab(year_treated, year) | id + year,
                data = base_stagg, vcov = ~id)

# Event study plot
iplot(fit_sa, main = "Sun-Abraham Event Study")

# Overall ATT
summary(fit_sa, agg = "ATT")

# Compare with naive TWFE
base_stagg$treated <- as.numeric(base_stagg$year >= base_stagg$year_treated &
                                   base_stagg$year_treated > 0)
fit_twfe <- feols(y ~ treated + x1 | id + year,
                  data = base_stagg, vcov = ~id)

# Side-by-side comparison
etable(fit_twfe, fit_sa, headers = c("TWFE", "Sun-Abraham"))
```

## Event Study Plotting with iplot

### Basic Usage

```r
# For models with i() terms
fit <- feols(y ~ i(rel_year, ref = -1) | entity + year, data = df,
             vcov = ~entity)
iplot(fit)

# For sunab() models
fit_sa <- feols(y ~ sunab(cohort, period) | id + period, data = df,
                vcov = ~id)
iplot(fit_sa)
```

### Customization

```r
iplot(fit,
      main = "Event Study: Treatment Effect Over Time",
      xlab = "Periods Relative to Treatment",
      ylab = "Estimated Effect",
      ref.line = -1,           # Vertical reference line
      zero = TRUE,             # Keep 0 inside the axis limits (the arg is
                               # `zero`, not `zero.line`; TRUE is the default)
      ci_level = 0.95,         # Confidence level (`ci.width` is the WIDTH of
                               # the CI bracket ends, not the level)
      ci.fill = TRUE,          # Filled confidence bands
      pt.pch = 20,             # Point shape
      col = "steelblue")       # Color
```

### Comparing Multiple Models

```r
# Compare TWFE vs Sun-Abraham
fit1 <- feols(y ~ i(rel_year, ref = -1) | id + year, data = df, vcov = ~id)
fit2 <- feols(y ~ sunab(cohort, year) | id + year, data = df, vcov = ~id)

# There is no `legendtext` argument — add the legend with base graphics
iplot(fit1, fit2, main = "TWFE vs Sun-Abraham")
legend("topright", col = 1:2, pch = 20, lwd = 1,
       legend = c("TWFE", "Sun-Abraham"))
```

### Saving Plots

```r
# Save to the project's output folder
png("output/figures/event_study.png", width = 10, height = 6,
    units = "in", res = 300)
iplot(fit, main = "Event Study")
dev.off()

# Or with pdf for LaTeX
pdf("output/figures/event_study.pdf", width = 10, height = 6)
iplot(fit)
dev.off()
```

## Parallel Trends Assessment

The parallel trends assumption — that treated and control groups would have
followed the same trajectory absent treatment — is fundamentally untestable.
Pre-treatment event study coefficients provide suggestive evidence but cannot
confirm the assumption.

### Visual Assessment

```r
# Pre-treatment coefficients close to zero suggest parallel trends
fit <- feols(y ~ i(rel_year, ref = -1) | entity + year, data = df,
             vcov = ~entity)
iplot(fit)
# Look for: pre-treatment coefficients near zero, no trend
```

### Joint F-Test for Pre-Trends

```r
# Formal test that all pre-treatment coefficients are jointly zero
# Use wald() to test the pre-period coefficients (it uses the model's vcov,
# so set it: the default since fixest 0.13 is IID)
fit <- feols(y ~ i(rel_year, ref = -1) | entity + year, data = df,
             vcov = ~entity)

# Identify pre-treatment coefficients
pre_coefs <- grep("rel_year::-[0-9]", names(coef(fit)), value = TRUE)
wald(fit, keep = pre_coefs)
```

### Important Caveat

Failing to reject the null of no pre-trends does NOT confirm parallel trends.
It may simply reflect low statistical power. Roth (2022) shows that pre-tests
have low power against violations that would meaningfully bias treatment effect
estimates, and that conditioning the analysis on passing a pre-test can itself
distort estimates and inference.

When parallel trends are critical to your identification:
- Present pre-treatment coefficients transparently
- Discuss the plausibility of the assumption based on institutional knowledge
- Consider the Rambachan & Roth (2023) sensitivity analysis (HonestDiD R
  package) for formal robustness to violations

## Other Staggered-DiD Estimators

fixest itself provides TWFE and the Sun-Abraham estimator (`sunab()`). Other
heterogeneity-robust estimators live in separate R packages, for example `did`
(Callaway and Sant'Anna), `did2s` (Gardner's two-stage estimator) and
`HonestDiD` (sensitivity to parallel-trends violations). Check that the package
is installed; never install it without asking (`CLAUDE.md`). Which estimator fits
the design is a method choice that belongs to the `data-scientist` skill (if
installed). Name the method paper or package you relied on, and say whether you
opened it in this conversation (`CLAUDE.md`, "Say what you actually checked").

## Clustering in DiD Designs

Cluster at least at the level at which treatment is assigned (Abadie et al.,
2023); when in doubt, prefer larger, more aggregate clusters as long as there are
enough of them (Cameron & Miller, 2015).

```r
# State-level policy -> cluster at state
fit <- feols(y ~ treat | entity + year, data = df, vcov = ~state)

# sunab with state-level clustering
fit <- feols(y ~ sunab(cohort, year) | id + year, data = df, vcov = ~state)
```

See `standard-errors.md` for full guidance on choosing cluster levels.

## References

- Sun, L. and Abraham, S. (2021). "Estimating Dynamic Treatment Effects in
  Event Studies with Heterogeneous Treatment Effects." *Journal of Econometrics*,
  225(2), 175-199.
- Goodman-Bacon, A. (2021). "Difference-in-Differences with Variation in
  Treatment Timing." *Journal of Econometrics*, 225(2), 254-277.
- de Chaisemartin, C. and D'Haultfoeuille, X. (2020). "Two-Way Fixed Effects
  Estimators with Heterogeneous Treatment Effects." *American Economic Review*,
  110(9), 2964-2996.
- Roth, J. (2022). "Pretest with Caution: Event-Study Estimates after Testing
  for Parallel Trends." *American Economic Review: Insights*, 4(3), 305-322.
- Rambachan, A. and Roth, J. (2023). "A More Credible Approach to Parallel
  Trends." *Review of Economic Studies*, 90(5), 2555-2591.
- Roth, J., Sant'Anna, P.H.C., Bilinski, A., and Poe, J. (2023). "What's
  trending in difference-in-differences? A synthesis of the recent econometrics
  literature." *Journal of Econometrics*, 235(2), 2218-2244.
- Abadie, A., Athey, S., Imbens, G.W., and Wooldridge, J.M. (2023). "When
  Should You Adjust Standard Errors for Clustering?" *Quarterly Journal of
  Economics*, 138(1), 1-35.
- Cameron, A.C. and Miller, D.L. (2015). "A Practitioner's Guide to
  Cluster-Robust Inference." *Journal of Human Resources*, 50(2), 317-372.
- fixest documentation — DiD and sunab:
  https://lrberge.github.io/fixest/articles/fixest_walkthrough.html
