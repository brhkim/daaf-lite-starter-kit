# Fixed Effects Specification

## Contents

- [Multi-Way Fixed Effects](#multi-way-fixed-effects)
- [FE Interactions](#fe-interactions)
- [Varying Slopes](#varying-slopes)
- [Extracting Fixed Effects](#extracting-fixed-effects)
- [Singleton Removal](#singleton-removal)
- [When to Use Fixed Effects](#when-to-use-fixed-effects)

## Multi-Way Fixed Effects

### Syntax

```r
library(fixest)

# One-way FE
fit <- feols(y ~ x1 | entity, data = df)

# Two-way FE (entity + time)
fit <- feols(y ~ x1 | entity + year, data = df)

# Three-way FE
fit <- feols(y ~ x1 | entity + year + industry, data = df)
```

Each FE dimension listed after `|` with `+` is absorbed via iterative demeaning
(alternating projections). This is fast and memory-efficient — it avoids creating
dummy variable matrices.

### How FE Demeaning Works

fixest uses the Frisch-Waugh-Lovell theorem with a C++ implementation of
alternating projections. For one-way FE, this is exact demeaning (group means).
For multi-way FE, the algorithm iterates until convergence.

Key parameters:

| Parameter | Default | Purpose |
|-----------|---------|---------|
| `fixef.tol` | `1e-06` | Convergence tolerance for demeaning |
| `nthreads` | Half of the available threads | Number of threads for parallel computation (check with `getFixest_nthreads()`) |
| `fixef.rm` | `"perfect_fit"` | Remove singleton/perfect-fit FE groups; tokens: `"perfect_fit"`, `"singletons"`, `"infinite_coef"`, `"none"` (since v0.13) |
| `lean` | `FALSE` | If TRUE, stores less data (saves memory) |

```r
# Increase precision for very large models
fit <- feols(y ~ x1 | entity + year, data = df, fixef.tol = 1e-10)

# Use multiple threads explicitly
setFixest_nthreads(4)
```

## FE Interactions

### The `^` Operator

The `^` operator creates interacted fixed effects (all combinations of two or
more FE dimensions):

```r
# Entity-by-year FE (one intercept per entity-year combination)
fit <- feols(y ~ x1 | entity^year, data = df)

# Three-way interaction
fit <- feols(y ~ x1 | entity^year^industry, data = df)
```

`entity^year` absorbs N_entity * N_year intercepts (one per unique entity-year
pair). This is much more flexible than `entity + year` (which absorbs only
N_entity + N_year intercepts) but consumes more degrees of freedom.

### When to Use Interacted FE

| Specification | Controls For | Use When |
|---------------|-------------|----------|
| `entity + year` | Time-invariant entity effects + common time shocks | Standard panel |
| `entity^year` | A separate intercept for each entity-year cell | Only when there are several rows per entity-year (e.g. students within school-years); with one row per cell it absorbs everything |
| `entity + entity[year]` (or `entity[year]`) | Entity-specific linear time trends | Robustness check on parallel trends |
| `entity + year + industry` | Three separate additive dimensions | Multiple grouping structures |
| `entity^industry + year` | Entity-industry-specific intercepts + time shocks | Differentiated panels |

Interacted FE can absorb a lot of variation. Be cautious about:
- Degrees of freedom: many FE levels relative to observations
- Identification: your regressors need within-group variation after demeaning
- Collinearity: if a regressor is collinear with the FE, fixest will report it

## Varying Slopes

The `[var]` notation after a FE name allows entity-specific slopes on a
continuous variable:

```r
# Entity intercepts AND entity-specific slopes on x1 (absorbed, not estimated
# as coefficients)
fit <- feols(y ~ x2 | entity[x1], data = df)

# Slopes only, no entity intercepts (not recommended for convergence)
fit <- feols(y ~ x2 | entity[[x1]], data = df)

# Multiple varying slopes (entity[x1, x2] is the same as entity + entity[[x1]] + entity[[x2]])
fit <- feols(y ~ x3 | entity[x1, x2], data = df)
```

`entity[x1]` absorbs entity intercepts plus entity-specific slopes on `x1`;
`entity[[x1]]` absorbs only the slopes. fixest recommends always keeping the
fixed effect (single brackets). The absorbed slopes can be recovered via
`fixef()`.

### When to Use Varying Slopes

- Entity-specific time trends: `entity[year]` absorbs linear entity-specific
  trends — useful as a robustness check in DiD to relax parallel trends
- Heterogeneous responses: `entity[x1]` when you want to control for
  entity-specific responses to `x1` rather than estimate them

## Extracting Fixed Effects

The `fixef()` function recovers the absorbed FE estimates:

```r
fit <- feols(y ~ x1 | entity + year, data = df)

# Extract fixed effects
fe <- fixef(fit)

# fe is a list with one element per FE dimension
names(fe)          # c("entity", "year")
fe$entity          # Named vector: entity FE estimates
fe$year            # Named vector: year FE estimates

# Convert to data.frame for merging
entity_fe <- data.frame(
  entity = names(fe$entity),
  fe_entity = as.numeric(fe$entity)
)
```

### Recovery Precision

FE recovery uses the algorithm from Bergé (2018). With Q fixed-effect
dimensions the recovered values are identified only up to a normalization:
there are Q-1 references (none in the first dimension). If the panel is not
regular, more are needed and fixest warns that the values cannot be interpreted
directly. The `summary()` of `fixef()` shows, per dimension, the number of
coefficients, how many were set as references, their mean and standard
deviation, and the first few values:

```r
summary(fixef(fit))
```

### Plot Fixed Effects

```r
# The 5 highest and lowest fixed effects per dimension
# (most useful for fully regular panels)
plot(fixef(fit))
```

## Singleton Removal

### What Are Singletons?

Singleton fixed effects are FE groups with exactly one observation. Since the FE
intercept perfectly fits that observation's residual, singletons contribute nothing
to parameter estimation while consuming a degree of freedom.

### Default Behavior (v0.14.0)

Since fixest 0.13, singletons are dropped by default:

```r
# Default: singletons removed
fit <- feols(y ~ x1 | entity, data = df)
# fixest reports the removed observations (the exact wording varies by
# version); compare nobs(fit) with nrow(df)

# To keep singletons (not recommended, but possible)
fit <- feols(y ~ x1 | entity, data = df, fixef.rm = "none")
```

### Why Singletons Matter

Keeping singletons:
- Inflates R-squared (FE perfectly fits those observations)
- Can bias standard errors (spurious degrees of freedom)
- Wastes computation without improving estimation

The default `fixef.rm = "perfect_fit"` is the correct choice for almost all
applications. The fixest documentation notes that the coefficient estimates are
the same whatever the value of `fixef.rm`; only inference (the standard errors)
changes.

### Iterative Removal

Removing singletons in one FE dimension can create new singletons in another.
fixest handles this by iterating until no more singletons remain. The reported
count reflects the total number removed across all iterations.

## When to Use Fixed Effects

Fixed effects are appropriate when:

| FE Type | Controls For | Example |
|---------|-------------|---------|
| Entity FE | Time-invariant unobserved heterogeneity | State culture, firm management quality |
| Time FE | Common shocks affecting all units | Recessions, policy changes, seasonal effects |
| Two-way FE | Both entity-level and time-level unobservables | Standard panel regression |
| Interacted FE | A separate intercept for each combination (e.g. state-by-year shocks shared by the schools in a state) | Several rows per cell; for entity-specific trends use varying slopes (`entity[year]`) |

### Identification Requirement

After absorbing FE, your regressor of interest must still have variation. If
treatment varies only at the entity level and you include entity FE, treatment
is perfectly absorbed — you need within-entity (over-time) variation for
identification.

```r
# This identifies x1's effect using within-entity variation over time
fit <- feols(y ~ x1 | entity + year, data = df)

# This CANNOT identify x1 if x1 is constant within entity
# (x1 is collinear with entity FE)
```

fixest reports collinear variables and drops them. If your variable of interest
is dropped, reconsider your FE specification.

Whether fixed-effects identification is credible for the question is a
method choice: see the `data-scientist` skill (`references/choosing-methods.md`,
if installed).

## References

- Bergé, L. (2018). "Efficient estimation of maximum likelihood models with
  multiple fixed-effects: the R package FENmlm." DEM Discussion Paper Series, 18-13.
  https://ideas.repec.org/p/luc/wpaper/18-13.html
- Correia, S. (2016). "A Feasible Estimator for Linear Models with Multi-Way
  Fixed Effects." Working Paper.
- fixest documentation — Fixed Effects:
  https://lrberge.github.io/fixest/articles/fixest_walkthrough.html
