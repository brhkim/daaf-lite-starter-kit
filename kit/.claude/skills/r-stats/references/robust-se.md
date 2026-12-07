# R Stats Robust Standard Errors Reference

Robust, clustered, and HAC standard errors using `sandwich` and `lmtest`.
Covers `vcovHC()` (HC0-HC5), `vcovCL()` (clustered), `vcovHAC()` and `NeweyWest()` (HAC),
`vcovBS()` (bootstrap), and `coeftest()` for inference with custom covariance
matrices. sandwich 3.1-1, lmtest 0.9-40.

---

## Contents

- [The sandwich + lmtest Pattern](#the-sandwich--lmtest-pattern)
- [Heteroskedasticity-Consistent (HC) SEs](#heteroskedasticity-consistent-hc-ses)
- [Clustered Standard Errors](#clustered-standard-errors)
- [HAC Standard Errors (Newey-West)](#hac-standard-errors-newey-west)
- [Bootstrap Standard Errors](#bootstrap-standard-errors)
- [Using Robust SEs with Other Functions](#using-robust-ses-with-other-functions)

---

## The sandwich + lmtest Pattern

R's standard approach for robust SEs uses two packages together:

1. **sandwich**: Computes the robust variance-covariance matrix (`vcovHC`,
   `vcovCL`, `vcovHAC`, etc.)
2. **lmtest**: Provides `coeftest()` to display coefficients with any
   user-supplied vcov matrix

```r
library(sandwich)
library(lmtest)

# Step 1: Fit the model with standard (non-robust) SEs
fit <- lm(y ~ x1 + x2, data = df)

# Step 2: Compute robust vcov matrix
V <- vcovHC(fit, type = "HC1")

# Step 3: Display coefficients with robust SEs
coeftest(fit, vcov = V)
```

This pattern works with `lm()`, `glm()`, and many other model classes. The
point estimates (coefficients) do not change -- only the standard errors,
t-statistics, and p-values change.

---

## Heteroskedasticity-Consistent (HC) SEs

### vcovHC() Types

```r
library(sandwich)

fit <- lm(y ~ x1 + x2, data = df)

# HC0: White (1980) -- no degrees-of-freedom correction
V0 <- vcovHC(fit, type = "HC0")

# HC1: White with small-sample correction (n/(n-k) scaling)
# Equivalent to Stata's "robust" option
V1 <- vcovHC(fit, type = "HC1")

# HC2: Uses leverage weights (1 - h_ii)
V2 <- vcovHC(fit, type = "HC2")

# HC3: Jackknife-like correction -- most conservative
# Recommended for small samples
V3 <- vcovHC(fit, type = "HC3")

# HC4: Further refinement of HC3
V4 <- vcovHC(fit, type = "HC4")

# HC4m and HC5: additional variants
V4m <- vcovHC(fit, type = "HC4m")
V5  <- vcovHC(fit, type = "HC5")
```

`vcovHC(fit)` with no `type` gives HC3, not Stata's HC1; always write `type =`.

### Which HC Type to Use

| Type | Formula | When to Use |
|------|---------|-------------|
| HC0 | White (1980) | Large samples; matches asymptotic theory |
| HC1 | HC0 * n/(n-k) | **Default recommendation** -- matches Stata's `robust` |
| HC2 | Leverage-adjusted | Medium samples; accounts for high-leverage points |
| HC3 | Jackknife-approximation | **Small samples** (a few hundred or fewer); most conservative |
| HC4 | Further HC3 refinement | Small samples with high-leverage outliers |

HC1 is the most commonly used in empirical work. HC3 is preferred for samples
of a few hundred or fewer (a rule of thumb, not a sharp cut-off).

### Displaying Results

```r
library(lmtest)

# Full coefficient table with HC1 robust SEs
coeftest(fit, vcov = vcovHC(fit, type = "HC1"))

# Compare standard vs robust SEs side by side
cat("Standard SEs:\n")
print(coeftest(fit))
cat("\nRobust SEs (HC1):\n")
print(coeftest(fit, vcov = vcovHC(fit, type = "HC1")))
```

---

## Clustered Standard Errors

### One-Way Clustering

```r
library(sandwich)
library(lmtest)

fit <- lm(y ~ x1 + x2, data = df)

# Cluster by state (variable in the data)
V_cl <- vcovCL(fit, cluster = df$state)
coeftest(fit, vcov = V_cl)

# Using a formula interface
V_cl <- vcovCL(fit, cluster = ~ state)
coeftest(fit, vcov = V_cl)

# coeftest() uses t(n - k) df for lm fits; Stata and fixest use t(G - 1).
# With few clusters, pass the cluster df explicitly:
coeftest(fit, vcov = V_cl, df = length(unique(df$state)) - 1)
```

For glm fits `coeftest()` always uses normal (z) tests, so a `df = G - 1`
argument has no effect there.

### Two-Way Clustering

```r
# Cluster by both state and year (multiway)
V_2way <- vcovCL(fit, cluster = ~ state + year)
coeftest(fit, vcov = V_2way)

# Using a data frame with multiple cluster variables
V_2way <- vcovCL(fit, cluster = df[, c("state", "year")])
coeftest(fit, vcov = V_2way)
```

sandwich applies G/(G-1) per clustering dimension and `coeftest()` then uses
n - k degrees of freedom. Stata's multiway `regress`, `reghdfe` and fixest's
default use the minimum cluster count instead (one G_min/(G_min-1) factor and
G_min - 1 degrees of freedom). So two-way results from sandwich will not match
them. Use fixest (see the `fixest` skill) when you need to reproduce `reghdfe`.

### vcovCL Options

```r
# type: "HC0" through "HC3" for the within-cluster adjustment
# (default: "HC1" for lm objects, "HC0" otherwise, e.g. for glm)
V_cl <- vcovCL(fit, cluster = ~ state, type = "HC1")

# cadjust: apply small-cluster correction (G/(G-1) where G = number of clusters)
# Default is TRUE
V_cl <- vcovCL(fit, cluster = ~ state, cadjust = TRUE)

# fix: if TRUE, ensure positive semi-definiteness via eigenvalue adjustment
V_cl <- vcovCL(fit, cluster = ~ state, fix = TRUE)
```

### Clustering for GLMs

The same pattern works for `glm()` objects:

```r
fit_logit <- glm(y ~ x1 + x2, data = df, family = binomial)

# Clustered SEs for logistic regression
coeftest(fit_logit, vcov = vcovCL(fit_logit, cluster = df$state))
```

---

## HAC Standard Errors (Newey-West)

For time series data with heteroskedasticity AND autocorrelation:

### Basic Newey-West

```r
library(sandwich)
library(lmtest)

fit <- lm(y ~ x1 + x2, data = df)

# Newey-West with automatic lag selection (Bartlett kernel, lag from
# bwNeweyWest(), prewhitening on by default)
V_nw_auto <- NeweyWest(fit)
coeftest(fit, vcov = V_nw_auto)

# vcovHAC() is NOT Newey-West by default: it is the Andrews (1991)
# quadratic-spectral HAC with automatic bandwidth, no prewhitening
V_hac <- vcovHAC(fit)
coeftest(fit, vcov = V_hac)

# Newey-West with manual bandwidth (maxlag)
V_nw <- NeweyWest(fit, lag = 4, prewhite = FALSE)
coeftest(fit, vcov = V_nw)
```

Note the finite-sample adjustment differs: `NeweyWest()` defaults to
`adjust = FALSE` (no n/(n-k) factor), while `vcovHAC()` and `kernHAC()` default
to `adjust = TRUE`.

### Choosing Kernel and Bandwidth: use kernHAC(), not vcovHAC()

`vcovHAC()` has NO `kernel` or `bw` arguments — passing them is a silent
no-op (by its documented signature they vanish into `...` and you get the
default estimator back, a wrong-inference hazard). Kernel and bandwidth control lives in
`kernHAC()`:

```r
# Bartlett kernel
V_hac <- kernHAC(fit, kernel = "Bartlett")

# Quadratic Spectral kernel (the kernHAC default; prewhitening on by default)
V_hac <- kernHAC(fit, kernel = "Quadratic Spectral")

# Parzen kernel
V_hac <- kernHAC(fit, kernel = "Parzen")

# Custom bandwidth
V_hac <- kernHAC(fit, bw = 5)

# For the classic Newey-West estimator with a chosen lag, use NeweyWest()
V_nw <- NeweyWest(fit, lag = 4, prewhite = FALSE)
```

### Rule of Thumb for Bandwidth

A common starting point: `floor(0.75 * T^(1/3))` where T is the number of
observations. But automatic bandwidth selection (the default in `vcovHAC()`
and `NeweyWest()`) is generally preferred.

---

## Bootstrap Standard Errors

### vcovBS (sandwich 2.4+; `jackknife` type needs 3.1+)

```r
library(sandwich)
library(lmtest)

fit <- lm(y ~ x1 + x2, data = df)

# Pairs bootstrap (resample observations)
V_bs <- vcovBS(fit, R = 999, type = "xy")
coeftest(fit, vcov = V_bs)

# Residual bootstrap (resample residuals)
V_bs_resid <- vcovBS(fit, R = 999, type = "residual")
coeftest(fit, vcov = V_bs_resid)

# Wild bootstrap
V_bs_wild <- vcovBS(fit, R = 999, type = "wild")
coeftest(fit, vcov = V_bs_wild)

# Cluster bootstrap
V_bs_cl <- vcovBS(fit, R = 999, cluster = df$state, type = "xy")
coeftest(fit, vcov = V_bs_cl)
```

### Bootstrap Types

| Type | Description | When to Use |
|------|-------------|-------------|
| `"xy"` | Pairs bootstrap (resample rows) | General heteroskedasticity |
| `"residual"` | Resample residuals | Homoskedastic errors assumed |
| `"wild"` | Wild bootstrap (Rademacher weights) | Heteroskedasticity + small samples |
| `"jackknife"` | Leave-one-out (or leave-one-cluster-out) jackknife; in linear models the clustered jackknife equals CR3 | Conservative small-sample inference |

`"residual"` and `"wild"` exist only for `lm()` fits; for `glm()` and other
models the types are `"xy"`, `"fractional"` and `"jackknife"`. The default is
`R = 250` replications.

---

## Using Robust SEs with Other Functions

### waldtest() with Robust Covariance

```r
library(lmtest)

fit_full <- lm(y ~ x1 + x2 + x3, data = df)
fit_reduced <- lm(y ~ x1, data = df)

# Wald test with robust vcov
waldtest(fit_full, fit_reduced, vcov = vcovHC(fit_full, type = "HC1"))
```

### car::linearHypothesis() with Robust Covariance

```r
library(car)
library(sandwich)

fit <- lm(y ~ x1 + x2 + x3, data = df)

# Joint test: x2 = 0 AND x3 = 0, using robust SEs
linearHypothesis(fit, c("x2 = 0", "x3 = 0"),
                 vcov. = vcovHC(fit, type = "HC1"))

# Test: x1 = x2, using clustered SEs
linearHypothesis(fit, "x1 = x2",
                 vcov. = vcovCL(fit, cluster = df$state))
```

### confint() with Robust Covariance

```r
library(lmtest)

# Robust confidence intervals
coefci(fit, vcov. = vcovHC(fit, type = "HC1"))

# Clustered CI
coefci(fit, vcov. = vcovCL(fit, cluster = df$state))
```

### broom::tidy() with Robust SEs

broom does not natively accept a custom vcov. Use `lmtest::coeftest()` first:

```r
library(broom)
library(lmtest)
library(sandwich)

robust_test <- coeftest(fit, vcov = vcovHC(fit, type = "HC1"))
tidy(robust_test, conf.int = TRUE)
```

### modelsummary with Robust SEs

```r
library(modelsummary)

# Specify vcov in modelsummary (preferred approach)
modelsummary(fit, vcov = "HC1")
modelsummary(fit, vcov = ~state)   # clustered
modelsummary(fit, vcov = ~state + year)  # two-way clustered

# Multiple models with different SEs
modelsummary(
  list("OLS" = fit, "Robust" = fit, "Clustered" = fit),
  vcov = list("iid", "HC1", ~state)
)
```

---

## References

- Zeileis, A. (2004). "Econometric Computing with HC and HAC Covariance Matrix
  Estimators." *Journal of Statistical Software*, 11(10), 1-17.
- Zeileis, A. (2006). "Object-Oriented Computation of Sandwich Estimators."
  *Journal of Statistical Software*, 16(9), 1-16.
- Zeileis, A., Koell, S., & Graham, N. (2020). "Various Versatile Variances:
  An Object-Oriented Implementation of Clustered Covariances in R." *Journal of
  Statistical Software*, 95(1), 1-36.
- White, H. (1980). "A Heteroskedasticity-Consistent Covariance Matrix Estimator
  and a Direct Test for Heteroskedasticity." *Econometrica*, 48(4), 817-838.
- Newey, W. & West, K. (1987). "A Simple, Positive Semi-Definite,
  Heteroskedasticity and Autocorrelation Consistent Covariance Matrix."
  *Econometrica*, 55(3), 703-708.
