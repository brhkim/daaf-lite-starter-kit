# Choosing Methods

When each family of methods fits, the assumptions that matter, and what to report: descriptive
analysis, regression, complex survey data, prediction, and causal questions. This is a decision guide,
not a textbook; for syntax, use the language routing table in `SKILL.md`. Implementing advanced causal
designs is out of scope for this kit (see [Causal questions](#causal-questions)).

## Contents

- [Start from the question](#start-from-the-question)
- [Descriptive analysis](#descriptive-analysis)
- [Missing data](#missing-data)
- [Regression](#regression)
- [Standard errors](#standard-errors)
- [Interpreting and stress-testing a model](#interpreting-and-stress-testing-a-model)
- [Complex survey data](#complex-survey-data)
- [Prediction](#prediction)
- [Causal questions](#causal-questions)
- [What to report](#what-to-report)
- [Sources](#sources)

## Start from the question

Analysis runs along a spectrum: **description** (what is there?), **association** (what moves with
what?), **causal identification** (does X change Y?), with **prediction** (who will have Y?) as a
separate goal. Match the method to the question, not to what seems most sophisticated. A careful
descriptive analysis with proper subgroups, weights, missing-data handling and honest uncertainty is
more credible and useful than a weak causal design. Two failure modes to avoid: overstating causal
claims from data that cannot support them, and dismissing descriptive findings as "merely
descriptive" when they are exactly what the question needs.

## Descriptive analysis

**Description is the contribution** when the question is about prevalence (what share of offices
meet the standard?), trends (how has enrollment changed?), disparities (how large is the gap at each
income percentile?), benchmarking, or characterizing a distribution. It also comes first in causal
work: it shows whether there is enough variation, which confounders matter, and which patterns are
worth explaining.

**Choosing summary statistics.**

| Use | When | Avoid when |
|-----|------|------------|
| Mean | Roughly symmetric data; when totals matter (mean × N) | Strongly skewed data (income, spending) |
| Median | Skewed data; the "typical" value | You need values that add up |
| Percentiles (10th, 25th, 50th, 75th, 90th) | Describing the whole distribution; inequality | Very small groups (tails need data) |
| Standard deviation | Symmetric data | Skewed or heavy-tailed data (use IQR) |
| Interquartile range | Skewed data; robust to outliers | You need a single scale-free number (use the coefficient of variation) |

As a working rule, if mean and median differ by more than about 20%, report both, or percentiles.
Investigate bimodal distributions instead of summarizing them with one mean. For right-skewed,
strictly positive data where ratios matter more than differences, logs help; log differences
approximate percentage differences only when small (0.5 log points is a 65% difference, not 50%).

**Subgroup comparisons.**

- **Cell sizes.** Report N for every cell. As rules of thumb, means and shares need at least about 30
  observations and percentiles about 100. Collapse sparse categories, and suppress or flag tiny cells,
  both for precision and to follow the disclosure rules in Team settings (`CLAUDE.md`).
- **Multiple comparisons.** Many subgroup tests produce some "significant" differences by chance.
  Pre-specify the main comparisons, report all comparisons tried, and use the Benjamini-Hochberg
  procedure (false discovery rate) for exploratory sets, or Bonferroni when any false positive is
  costly.
- **Unit of analysis.** Aggregate data supports statements about the aggregate units. "Counties with
  higher poverty rates had lower completion rates" is supported by county data; "poor people complete
  less often" is not (the ecological fallacy).
- **Simpson's paradox.** An aggregate trend can reverse within every subgroup when group composition
  shifts. Before reporting a surprising aggregate, check it within the main subgroups.

**Rates and tables.**

- Always report the denominator. Counts without a population base are not comparable.
- In a cross-tabulation, percentage in the direction of the question: to compare groups, compute
  percentages within each group.
- With large administrative files, almost every test is "significant". Report effect sizes
  (differences in rates, ratios, Cramér's V) and judge practical importance.
- When groups differ in composition (age, size, case mix), consider direct or indirect
  standardization before comparing rates.

**Trends.** Use consistent definitions across years. Check for definition changes, which are common in
administrative data. Report both levels and changes. Ask whether a trend reflects change within units or
change in which units are present (composition, and survivorship: entities that closed or left drop out
of later years).

**Weights.** Different weights do different jobs:

- sampling weights (complex surveys, see below)
- population or frequency weights (each row stands for several units, such as district-level data
  weighted by enrollment)
- analytic weights (rows are averages with different precision)
- inverse probability weights (correcting for modeled selection or attrition)

Do not apply survey weights to a full census or administrative file.

**Describe the sample.** State the target population, the sampling frame, the sample, and the
analytic sample after exclusions. Report the sample flow (N after each exclusion step), and compare the
analytic sample with known benchmarks where possible. A "Table 1" of key characteristics by group
(means with SDs or medians with IQRs; categorical variables as N and %) helps readers judge it.

## Missing data

Missingness is a modeling decision. Severity bands below are a working convention, not a standard.

| Share missing | Concern | Usual action |
|---------------|---------|--------------|
| Under 5% | Low | Dropping incomplete cases is usually fine if plausibly MCAR; document it |
| 5% to 15% | Moderate | Investigate the mechanism; under MAR consider multiple imputation |
| 15% to 30% | High | Results depend on assumptions; multiple imputation and sensitivity analysis |
| Over 30% | Very high | Avoid as a primary outcome or key covariate; if unavoidable, bound the results |

Simple mean or median imputation shrinks variance and biases relationships; prefer multiple
imputation (R `mice`; Stata `mi impute` with `mi estimate`; SAS PROC MI with PROC MIANALYZE) when
imputation is warranted. Always report
missingness by variable, the assumed mechanism and why, how it was handled, and how conclusions would
change under other assumptions. Report the full-sample N and the analytic N, and compare the two
samples on key variables.

## Regression

**Choose the model by outcome type.**

| Outcome | Default | Alternatives | Watch for |
|---------|---------|--------------|-----------|
| Continuous | OLS | Quantile regression, log outcome | Residual patterns, heteroskedasticity, influential points |
| Binary | Linear probability model or logit | Probit | LPM needs robust SEs and can predict outside 0 to 1; report average marginal effects for logit |
| Count | Poisson with robust SEs | Negative binomial | Overdispersion (robust SEs handle it for the mean) |
| Ordered categories | Ordered logit or probit | | Proportional odds assumption |
| Unordered categories | Multinomial logit | | Independence of irrelevant alternatives |
| Repeated observations of units | Fixed effects | Random effects, correlated random effects | See below |

**Start simple, add complexity when diagnostics or theory demand it.** Let theory, not the search for
the best-looking result, drive the specification; running many specifications and reporting the one
that "works" invalidates inference. Other traditions start from a model matched to the data structure
(for example multilevel models for nested data); either way, write down why.

**Fixed versus random effects.** Fixed effects use only within-unit variation and remove all
time-invariant differences between units; they are the safer default when unobserved unit
characteristics could be related to the variable of interest. Random effects are more efficient but
biased if that relationship exists. Use them when there is a strong reason to believe it does not, or
when effects of time-invariant characteristics are central. The correlated random effects approach of
Mundlak (1978) offers a middle path.

**What "controlling for" means.** Adding a control compares units that look alike on that control,
using only the variation in the variable of interest that the control does not explain. Many controls
can leave little variation and wide standard errors.

**Bad controls.** Never control for something the treatment itself affects (an outcome of the
treatment). Controlling for occupation when estimating a gender pay gap removes the part of the gap
that works through occupational sorting. Test: could the variable of interest plausibly change this
control? If yes, leave it out, or show results with and without it and discuss.

**Diagnostics, in order.**

1. Residuals versus fitted values: a fan shape means heteroskedasticity (use robust SEs); a curve means
   nonlinearity (add flexibility); clusters suggest a missing grouping variable.
2. Multicollinearity (variance inflation factors above about 10 are a concern).
3. Influential observations (Cook's distance, leverage). If a few points change the conclusion, the
   result is fragile; report that, do not quietly drop them.
4. Normality of residuals only for small samples (roughly under 50).
5. Independence only for panel, time-series or spatial data.

Heteroskedasticity is nearly universal and is handled by robust standard errors; non-normal residuals
rarely matter in large samples; multicollinearity matters only if you need the separate effects of the
correlated variables.

**Sample size heuristics (rules of thumb).** About 10 to 20 observations per regressor for OLS. About
10 outcome events per predictor for logistic regression; use Firth's penalized logit when events are
few or there is separation. Interactions multiply the required N.

## Standard errors

The sample-size and cluster-count cut-offs below are rules of thumb, not results from a single source;
how few clusters is "too few" depends on the design (Cameron and Miller, 2015).

| Data | Default | Note |
|------|---------|------|
| Independent cross-section | Heteroskedasticity-robust (HC1) | HC3 for samples of a few hundred or fewer |
| Grouped data, or treatment assigned by group | Cluster-robust at the assignment or sampling level | Need roughly 50 or more clusters |
| 20 to 49 clusters | Small-sample corrected cluster-robust (CR3) or wild cluster bootstrap | |
| Fewer than about 20 clusters | Wild cluster bootstrap | Under about 5: aggregate, or randomization inference |
| Time series | Newey-West (HAC) | Choose the lag length deliberately |
| Complex survey | Survey design-based variance | See [Complex survey data](#complex-survey-data) |

Cluster when treatment is assigned to groups (cluster at that level) or units were sampled in groups;
correlated outcomes alone are not a reason to cluster (Abadie et al., 2023). Estimate once, then
compare standard errors under different assumptions; the coefficients do not change, only the
precision.

## Interpreting and stress-testing a model

**Coefficients.**

| Specification | A one-unit change in X is associated with… |
|---------------|--------------------------------------------|
| Y on X | a β-unit change in Y |
| log(Y) on X | roughly a 100·β % change in Y; exactly 100·(exp(β) − 1) % |
| log(Y) on log(X) | (for a 1% change in X) a β % change in Y |
| Y on log(X) | (for a 1% change in X) a β/100 unit change in Y |
| Logit | a β change in log-odds; report average marginal effects for probabilities |
| Poisson | multiplying the expected count by exp(β) |

The "100·β percent" shortcut is reasonable only when |β| is below about 0.1; for dummy variables in
log models it usually fails, so use the exact formula. In logit and Poisson models, an interaction
coefficient is not the interaction effect on the probability or count scale; compute marginal effects.
Prefer average marginal effects to effects "at the mean", since the average person may not exist.

**Size before significance.** Report effects in meaningful units with confidence intervals. Decide in
advance what size of effect would matter for the decision. A non-significant result may reflect low
power, not no effect.

**Multiple testing.** One pre-specified primary analysis needs no correction. Many outcomes or
subgroups do (Benjamini-Hochberg, or Bonferroni). Robustness checks of the same hypothesis are not
multiple tests.

**Robustness checks.** Vary what a skeptical reader would question: controls (short to long),
functional form, variable definitions and cutoffs, sample restrictions, subgroups, and alternative
estimators. Present them side by side in a specification table. For confounding by unobserved
variables, Oster (2019) and Cinelli and Hazlett (2020) quantify how strong it would need to be to
overturn the result.

**When a check fails, report it.** If the sign flips in a defensible specification, the result is not
robust; say so with equal prominence. If significance is lost but the size holds, investigate whether
it is a precision issue. Never report only the specifications that work.

## Complex survey data

Most large surveys are not simple random samples. Ignoring the design gives **wrong point estimates**
(unequal selection probabilities and oversampling) and **standard errors that are too small**
(clustering), so confidence intervals and p-values overstate precision.

**Design elements to find in the documentation:**

- **Weights:** how many population members each respondent represents. Choose the weight that matches
  the unit of analysis (person or household), the waves analyzed (cross-sectional or longitudinal),
  and the respondents included. The survey's user guide usually has a "which weight" section; read it.
- **Strata:** groups sampled separately.
- **Primary sampling units (PSUs):** the clusters sampled first (areas, schools, offices).
- **Replicate weights:** sets of alternative weights for variance estimation. When the file provides
  them, prefer them to linearization with strata and PSUs.

**Rules.**

1. Use survey procedures for every estimate, including simple means and tables. Passing survey
   weights to an ordinary regression's weight option gets the point estimates right but the standard
   errors wrong.

   | Language | Declare the design | Estimate |
   |----------|--------------------|----------|
   | R | `svydesign()` in the `survey` package | `svymean()`, `svytotal()`, `svyglm()` |
   | Stata | `svyset` (weights, strata, PSUs) | the `svy:` prefix (`svy: mean`, `svy: regress`) |
   | SAS | STRATA, CLUSTER, WEIGHT (or REPWEIGHTS) statements in each procedure | PROC SURVEYMEANS, SURVEYFREQ, SURVEYREG, SURVEYLOGISTIC |
   | SPSS | a plan file from `CSPLAN` (Complex Samples module) | `CSDESCRIPTIVES`, `CSTABULATE`, `CSGLM`, `CSLOGISTIC`, each with `/PLAN FILE=` |
   | Python | limited support | prefer R, Stata, SAS or SPSS |

2. **Never subset the rows before estimating for a subgroup.** Use domain estimation:
   - in R, `subset()` on the design object or `svyby()`
   - in Stata, the `subpop()` option of the `svy` prefix (`svy, subpop(if region==4): regress ...`)
   - in SAS, the DOMAIN statement in PROC SURVEYMEANS, SURVEYREG and SURVEYLOGISTIC, and in PROC
     SURVEYFREQ (which has no DOMAIN statement) the domain variable in the TABLES request
     (`tables region*enrolled;`)
   - in SPSS, the `/SUBPOP` subcommand of `CSDESCRIPTIVES` and `CSTABULATE`, and `/DOMAIN` in `CSGLM`
     and `CSLOGISTIC`

   Subsetting rows, or a BY statement, drops strata and PSUs that the variance calculation needs.
3. Do not use the ordinary bootstrap on survey data; use replicate weights or a survey bootstrap.
4. Report effective sample sizes or design effects alongside the nominal N.
5. When pooling survey years, follow the survey's guidance on adjusting the weights.
6. Assessment data with plausible values: analyze each plausible value separately and combine them
   (Rubin's rules); never average them into one score first.

**Weighting a regression.** Weights are needed for population descriptive statistics. For regression
the answer depends on the goal (Solon, Haider and Wooldridge, 2015). Weights recover the population
regression, and are needed when sampling depends on the outcome. But they do not in general recover a
population average effect when effects vary. Report weighted and unweighted results. A large difference
is a sign of misspecification or heterogeneous effects worth investigating.

## Prediction

When the goal is to predict who will have an outcome (risk scores, early warning flags), the logic
differs from explanation. Judge models on data they were not fitted to: hold out a test set, and split
by group or time when rows are related or the model will be used on future cases. Start from a simple
baseline (logistic regression) before more flexible models. Feature importance describes the model,
not causes in the world. Check performance across groups before anyone uses the scores for
decisions. For R syntax, use the `tidymodels` skill (if installed).

## Causal questions

Deciding whether a causal claim is possible is in scope; implementing advanced causal designs is
**not**. When the user needs one of these:

- regression discontinuity or synthetic control
- matching or weighting estimators
- modern difference-in-differences estimators
- instrumental variables beyond a standard two-stage least squares
- causal machine learning, or mediation analysis in depth

say that the guidance would come from general model knowledge rather than this kit, name the key
sources below, and suggest a specialist review the design. If the team will use the design again, offer
to build a method skill for it, as `research-orchestrator` (if installed) describes in "Building the
team's knowledge".

**Four framing questions** (after Angrist and Pischke): What is the causal relationship of interest?
What experiment would ideally answer it? How does the available data approximate that experiment
(where does the identifying variation come from)? How will inference be done?

**Designs at a glance.**

| Design | Fits when | Key assumptions | Estimates | Main threats |
|--------|-----------|-----------------|-----------|--------------|
| Randomized experiment | Treatment was randomly assigned | Randomization held; no spillovers | Average effect | Attrition, non-compliance |
| Regression or matching on observables | All confounders are measured | No unmeasured confounding; overlap | Average effect if assumptions hold | Unmeasured confounders, bad controls |
| Fixed effects (panel) | Confounders are fixed over time | No time-varying confounding; no feedback | Within-unit effect | Time-varying confounders |
| Difference-in-differences | A policy reached some units and not others | Parallel trends; no anticipation | Effect on the treated | Diverging pre-trends; staggered timing |
| Instrumental variables | A variable shifts treatment but affects the outcome only through it | Relevance; exclusion; monotonicity | Effect for those the instrument moved | Weak instruments; exclusion violations |
| Regression discontinuity | Treatment assigned by a score cutoff | No manipulation at the cutoff; continuity | Effect at the cutoff | Sorting; bandwidth sensitivity |
| Synthetic control | Few treated units, long pre-period | A weighted mix of untreated units tracks the treated unit before treatment | Effect for the treated unit(s) | Poor pre-period fit |

**Two warnings worth knowing.** Two-way fixed effects difference-in-differences with treatment
starting at different times can give badly biased answers when effects change over time; modern
estimators exist for this (see Roth et al., 2023). An instrument with a weak first stage gives
unreliable estimates. A first-stage F-statistic around 10 or below is the well-known warning sign, but
current guidance asks for more, or recommends weak-instrument-robust (Anderson-Rubin) confidence
intervals. Lee, McCrary, Moreira and Porter (2022) show that with one instrument an F of about 105
(104.7) is needed for the usual 5% t-test with ±1.96. Below that, their tF adjustment widens the
confidence interval.

**Minimum checks for any causal claim:**

- state the estimand and the population it describes
- show the evidence for the key assumption (pre-trends plot, first stage, density at the cutoff,
  balance table)
- run a sensitivity analysis (how large a violation would overturn the result?)
- keep the language within what the design supports (see `research-questions.md` § Causal language)

## What to report

| Family | Always report |
|--------|---------------|
| Descriptive | Definitions, denominators, N per cell, weights used or not, missingness, sample flow |
| Regression | Specification and why; N and how it was reached; standard error type and cluster level; effect sizes with confidence intervals; diagnostics; robustness table |
| Survey | Weight variable, design variables or replicate method, domain estimation, effective N |
| Prediction | Evaluation design (how held-out data was chosen), performance on held-out data, performance by group |
| Causal | Design, estimand and its population, evidence for assumptions, sensitivity analysis, limits on generalizing |

In every case, name the method papers and software packages you relied on, so a reader can check them,
and say whether you opened each one in this conversation (`CLAUDE.md`, "Say what you actually checked").

## Sources

- Abadie, A., Athey, S., Imbens, G. W., & Wooldridge, J. M. (2023). When should you adjust standard
  errors for clustering? *Quarterly Journal of Economics*, 138(1), 1–35.
- Angrist, J. D., & Pischke, J.-S. (2009). *Mostly Harmless Econometrics*. Princeton University Press.
- Cameron, A. C., & Miller, D. L. (2015). A practitioner's guide to cluster-robust inference. *Journal of
  Human Resources*, 50(2), 317–372.
- Cinelli, C., & Hazlett, C. (2020). Making sense of sensitivity: extending omitted variable bias.
  *Journal of the Royal Statistical Society Series B*, 82(1), 39–67.
- Cunningham, S. (2021). *Causal Inference: The Mixtape*. Yale University Press. https://mixtape.scunning.com/
- Huntington-Klein, N. (2022). *The Effect*. https://theeffectbook.net/
- Lee, D. S., McCrary, J., Moreira, M. J., & Porter, J. (2022). Valid t-ratio inference for IV.
  *American Economic Review*, 112(10), 3260–3290.
- Lumley, T. (2010). *Complex Surveys: A Guide to Analysis Using R*. Wiley.
- Mundlak, Y. (1978). On the pooling of time series and cross section data. *Econometrica*, 46(1), 69–85.
- Oster, E. (2019). Unobservable selection and coefficient stability: theory and evidence. *Journal of Business & Economic
  Statistics*, 37(2), 187–204.
- Roth, J., Sant'Anna, P. H. C., Bilinski, A., & Poe, J. (2023). What's trending in
  difference-in-differences? A synthesis of the recent econometrics literature. *Journal of Econometrics*, 235(2), 2218–2244.
- Solon, G., Haider, S. J., & Wooldridge, J. M. (2015). What are we weighting for? *Journal of Human
  Resources*, 50(2), 301–316.
