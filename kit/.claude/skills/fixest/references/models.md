# Model Families

## Contents

- [fepois: Poisson Regression](#fepois-poisson-regression)
- [feglm: Generalized Linear Models with FE](#feglm-generalized-linear-models-with-fe)
- [fenegbin: Negative Binomial](#fenegbin-negative-binomial)
- [feNmlm: Nonlinear Models](#fenmlm-nonlinear-models)
- [Model Selection Guide](#model-selection-guide)

## fepois: Poisson Regression

Poisson regression with absorbed high-dimensional fixed effects. Uses iteratively
reweighted least squares (IRLS/IWLS) for estimation.

### Basic Usage

```r
library(fixest)

# Poisson with FE
fit <- fepois(count_y ~ x1 + x2 | entity + year, data = df)
summary(fit)

# Poisson without FE
fit <- fepois(count_y ~ x1 + x2, data = df)
```

### When to Use fepois

- **Count data**: Outcomes that are non-negative integers (counts)
- **Log-linear models**: Poisson pseudo-maximum likelihood (PPML) is the
  standard estimator for gravity-type models (trade, migration) even when the
  dependent variable is continuous
- **Multiplicative models**: When the conditional expectation is multiplicative
  rather than additive

### Gravity Model Example

```r
data(trade, package = "fixest")

# Santos Silva & Tenreyro (2006) PPML gravity estimator
fit_ppml <- fepois(Euros ~ log(dist_km) | Origin + Destination + Year,
                   data = trade, vcov = ~Origin + Destination)
summary(fit_ppml)

# Compare with log-linear OLS
fit_ols <- feols(log(Euros) ~ log(dist_km) | Origin + Destination + Year,
                 data = trade, vcov = ~Origin + Destination)

etable(fit_ols, fit_ppml, headers = c("Log-OLS", "PPML"))
```

### Convergence Parameters

```r
fit <- fepois(count_y ~ x1 | entity + year, data = df,
              glm.iter = 25,         # Max IRLS iterations (default 25)
              glm.tol = 1e-08)       # Convergence tolerance
```

If convergence fails, see `gotchas.md` for troubleshooting separation and
convergence issues.

### Interpreting Poisson Coefficients

Poisson coefficients are semi-elasticities (in the log-linear model):
- A coefficient of 0.05 on x1 means a one-unit increase in x1 is associated
  with approximately a 5% increase in E[Y|X]
- For exact interpretation: `exp(beta) - 1` gives the proportional change

## feglm: Generalized Linear Models with FE

`feglm()` supports GLM families with absorbed high-dimensional fixed effects.

### Supported Families

| Family | Link | Use Case |
|--------|------|----------|
| `binomial` (logit) | logit | Binary outcomes |
| `binomial(link = "probit")` | probit | Binary outcomes (normal CDF) |
| `Gamma` | inverse | Positive continuous, heteroskedastic |
| `gaussian` | identity | Linear model (same as feols) |

### Logit with Fixed Effects

```r
# Logit with entity FE
fit <- feglm(binary_y ~ x1 + x2 | entity, data = df, family = binomial)
summary(fit)

# Logit with two-way FE
fit <- feglm(binary_y ~ x1 + x2 | entity + year, data = df, family = binomial)
```

### Probit with Fixed Effects

```r
fit <- feglm(binary_y ~ x1 + x2 | entity, data = df,
             family = binomial(link = "probit"))
summary(fit)
```

### Key Differences from feols

| Aspect | feols (OLS) | feglm (GLM) |
|--------|-------------|-------------|
| Estimation | Closed-form (demeaning + OLS) | Iterative (IRLS) |
| Speed | Very fast | Slower (iterative) |
| Coefficients | Linear effects | Log-odds (logit), probit-index units (probit) |
| Marginal effects | Coefficients ARE marginal effects | Need `marginaleffects` package |
| SE switching | Free (post-estimation) | Free (post-estimation) |

### Marginal Effects for feglm

feglm coefficients are not directly interpretable as marginal effects. Use the
`marginaleffects` R package (check that it is installed; if not, tell the user):

```r
library(marginaleffects)

# --- With fixed effects: point estimates only ---
# marginaleffects (0.28 and later) does not compute standard errors for
# predictions() on any fixest model, and may refuse slopes()/comparisons() on
# non-linear fixest models (feglm, fepois). With absorbed fixed effects, use
# vcov = FALSE: the result is the AME point estimate with NO standard error.
fit <- feglm(binary_y ~ x1 + x2 | entity, data = df, family = binomial)

avg_slopes(fit, variables = "x1", vcov = FALSE)                 # point estimate only

slopes(fit, variables = "x1",
       newdata = datagrid(x2 = c(0, 1)), vcov = FALSE)          # point estimates only

# --- FE-free feglm: standard errors may be available ---
# Without absorbed FE, marginaleffects may return AMEs WITH standard errors;
# check on your version before relying on them.
fit_nofe <- feglm(binary_y ~ x1 + x2, data = df, family = binomial)
avg_slopes(fit_nofe, variables = "x1")                          # estimate + std.error?
```

> **Caveat.** When the model has fixed effects, `vcov = FALSE` is the safe
> setting and you get point estimates without SEs. If you need standard errors
> on the AMEs, there are two ways. Drop the FE (as in `fit_nofe`, after checking
> that your marginaleffects version reports them). Or compute marginal effects on
> a comparison model without absorbed FE, for example `glm()` (see the `r-stats`
> skill). This is a limitation of how marginaleffects treats fixest models, not
> of the AME itself. marginaleffects 0.32.0 narrowed the restriction and 1.0.0
> (September 2026) is the current release, so re-check this on your version.

### Incidental Parameters Problem

With short panels (few time periods per entity), logit/probit with entity FE
suffer from the incidental parameters problem: FE estimates are inconsistent
with fixed T, biasing coefficient estimates. The bias shrinks roughly like 1/T
but is not negligible at T = 20:

| T | Approximate bias, logit coefficient (Greene 2004 simulations) |
|---|-----------------|
| 2 | ~100% |
| 3 | ~70% |
| 5 | ~40% |
| 10 | ~15% |
| 20 | ~7% |

Probit is worse (about 60%, 25% and 10% at T = 5, 10, 20). These figures come
from one simulation design; treat them as an order of magnitude, not a
correction factor.

**Mitigations:**
- Conditional logit (not available in fixest; use `survival::clogit()`)
- Linear probability model (`feols()` with robust/clustered SEs)
- Bias correction (Fernandez-Val & Weidner, 2016)
- Treat feglm with entity FE as biased unless T is well above 20, or apply the
  bias correction above

## fenegbin: Negative Binomial

Negative binomial regression with FE, for overdispersed count data.

### Basic Usage

```r
# Negative binomial with FE
fit <- fenegbin(count_y ~ x1 + x2 | entity + year, data = df)
summary(fit)
```

### When to Use fenegbin vs fepois

| Criterion | fepois (Poisson) | fenegbin (Neg. Binomial) |
|-----------|-----------------|------------------------|
| Variance = Mean | Yes (equidispersion) | No (overdispersion) |
| Overdispersed counts | Robust but may be inefficient | More efficient (if its variance model is right) |
| Many zeros | Fine: PPML handles zeros naturally (Santos Silva & Tenreyro 2006) | Not specifically better; consider it only if you model the dispersion |
| Robust to misspecification | Yes (PPML is consistent) | Depends on the variance being right (verify for your case) |

In practice, Poisson pseudo-ML (fepois) is often preferred because:
- It is consistent for the conditional mean even if the variance is misspecified
- With clustered SEs, inference is valid regardless of overdispersion
- Santos Silva & Tenreyro (2006) show PPML outperforms alternatives for
  gravity-type models

Use fenegbin when modeling the dispersion parameter itself is of interest, or
when the Poisson model shows severe convergence issues due to overdispersion.

## feNmlm: Nonlinear Models

`feNmlm()` is the most general estimation function in fixest, supporting custom
nonlinear specifications with FE.

### Basic Syntax

```r
# Custom nonlinear model
fit <- feNmlm(y ~ x1 + x2, data = df,
              NL.fml = ~ a * exp(b * x3),  # Nonlinear component
              NL.start = list(a = 1, b = 0.5))
```

### Available Families

| Family | Description | Example |
|--------|-------------|---------|
| `"poisson"` | Same as fepois | Count data |
| `"negbin"` | Same as fenegbin | Overdispersed counts |
| `"logit"` | Same as feglm(binomial) | Binary outcomes |
| `"gaussian"` | Same as feols | Linear model |

The `family` argument admits only these four values (`formals(feNmlm)$family` =
`poisson, negbin, logit, gaussian`) — there is no user-supplied-likelihood family.
What makes feNmlm "nonlinear" is the `NL.fml` argument, which lets you specify a
custom nonlinear predictor (e.g. `~ a * exp(b * x3)`) fitted by maximum likelihood
under one of the four families above — not an arbitrary user-defined likelihood.

### When to Use feNmlm

- Nonlinear specifications that don't fit into feols/fepois/feglm/fenegbin
- A custom nonlinear predictor (`NL.fml`) under one of the four built-in likelihoods
- Models combining linear and nonlinear components

For standard models, prefer the specialized functions (feols, fepois, feglm,
fenegbin) — they are faster and have better diagnostics.

## Model Selection Guide

```
What outcome type?
│
├─ Continuous → feols (OLS)
│   ├─ With fixed effects → feols(y ~ x | fe)
│   └─ Without FE → feols(y ~ x) or lm(y ~ x)
│
├─ Count / Non-negative → Consider Poisson first
│   ├─ fepois(count ~ x | fe)
│   ├─ Overdispersed? → fenegbin(count ~ x | fe)
│   └─ Gravity model → fepois (PPML, Santos Silva & Tenreyro 2006)
│
├─ Binary (0/1) → Consider options:
│   ├─ LPM: feols(binary ~ x | fe, vcov = "hetero")
│   │   Pro: Fast, easy interpretation, handles many FE
│   │   Con: Can predict outside [0,1], heteroskedastic by construction
│   ├─ Logit: feglm(binary ~ x | fe, family = binomial)
│   │   Pro: Proper binary model, bounded predictions
│   │   Con: Incidental parameters problem with short panels
│   └─ Probit: feglm(binary ~ x | fe, family = binomial("probit"))
│       Pro: Normal CDF link
│       Con: Same incidental parameters concern as logit
│
├─ Ordinal / Multinomial → Not in fixest
│   └─ Use nnet::multinom() or MASS::polr() (no FE absorption)
│
└─ Custom nonlinear → feNmlm()
```

### Quick Function Reference

| Function | Model | FE Support | IV Support |
|----------|-------|-----------|-----------|
| `feols()` | OLS / linear | Yes | Yes |
| `fepois()` | Poisson | Yes | No |
| `feglm()` | GLM (logit, probit, Gamma, ...) | Yes | No |
| `fenegbin()` | Negative binomial | Yes | No |
| `feNmlm()` | General nonlinear | Yes | No |

## References

- Santos Silva, J.M.C. and Tenreyro, S. (2006). "The Log of Gravity."
  *Review of Economics and Statistics*, 88(4), 641-658.
- Greene, W. (2004). "The behaviour of the maximum likelihood estimator of
  limited dependent variable models in the presence of fixed effects."
  *Econometrics Journal*, 7, 98-119.
- Fernandez-Val, I. and Weidner, M. (2016). "Individual and time effects in
  nonlinear panel models with large N, T." *Journal of Econometrics*, 192(1),
  291-312.
- fixest documentation — GLM and nonlinear models:
  https://lrberge.github.io/fixest/reference/feglm.html
