---
name: tidymodels
description: >-
  Predictive machine learning in R with tidymodels: train/test splits and cross-validation (rsample), recipes, models (glmnet, ranger, xgboost, kknn), workflows, tuning, and out-of-sample metrics (yardstick); also permutation importance, partial dependence and SHAP, group fairness checks, and PCA, UMAP and k-means. Use when the goal is to predict or classify and the model is judged on held-out data, or when building, tuning or debugging a tidymodels workflow. Not for inferential regression with coefficients, standard errors and p-values (use r-stats, or fixest for fixed effects, panel, IV and difference-in-differences), or deciding whether prediction suits the question (use data-scientist).
license: MIT
---

# tidymodels

tidymodels is R's framework for predictive modeling. It separates a modeling job into objects
that fit together:

- a **recipe** (preprocessing such as imputation, dummy coding and scaling)
- a **model specification** from parsnip (the algorithm, the engine package that computes it, and
  the mode, regression or classification)
- a **workflow** that bundles the two, so the recipe is always learned from training data only

rsample makes train/test splits and cross-validation folds, tune and dials search hyperparameters,
and yardstick scores predictions on data the model has not seen. This skill covers that pipeline
with the ranger, glmnet, xgboost and kknn engines. It also covers model interpretation (permutation
importance, partial dependence, SHAP), group fairness checks with fairmodels, and unsupervised tools
(PCA in a recipe, UMAP with uwot, k-means). It is for **prediction**. Questions about how much X
changes Y, with standard errors and p-values, belong to `r-stats` or `fixest`. Whether a predictive
model is the right tool at all is a method question for `data-scientist` (all if installed).

**Part of the optional R pack.** This skill is one of the kit's R skills (`tidyverse`, `ggplot2`,
`fixest`, `r-stats` and `tidymodels`). A team that does not use R can park them: `/kit-setup` moves
their folders out of `.claude/skills/` without deleting anything (see "Making it yours" in
`DAAF_LITE_README.md`). Other skills mention them only "if installed", so nothing else breaks.

## Prediction, not inference

tidymodels optimizes predictive accuracy on new data. Its models do not report standard errors
or p-values. Regularization deliberately biases coefficients. Feature importance says what the
model leans on, not what would change if a policy changed. Use it when the deliverable is a
prediction or a classification (who is likely to need support, which records are likely errors)
and the evidence is held-out performance. If a user asks for "the effect of X", route to
`r-stats` or `fixest` and say why.

## Before you start

**Packages.** Check that the package is installed, and never install it without asking (`CLAUDE.md`).
Here that means tidymodels plus the engine the model needs (`ranger`, `glmnet`, `xgboost`, `kknn`)
and any extras (`DALEX`, `fairmodels`, `uwot`, `future`). Check at the top of the script, as in
the example below, so a missing package stops the run with a plain message.

**Work file-first.** Save every modeling step to a script under the project's `scripts/` folder.
Run it from its file with a log, as `coding-standards` shows (if installed; "Running scripts"),
and name it as `coding-standards` says (if installed). The `tidyverse` skill (if installed) adds
what is specific to running R.

**Record the modeling choices in the header.** `INTENT` and `ASSUMES` should say:

- what is being predicted and for whom
- why this split and resampling scheme fit the data (independent rows, students nested in
  schools, years)
- which class is the event of interest
- why this algorithm

### Example script

`scripts/06_rf_predict_a.R`:

```r
# 06_rf_predict_a.R : random forest for follow-up support, held-out test (2026-11-03)
# INTENT: Predict which students will need follow-up support next term, and
#         report performance on a held-out test set.
# INPUTS: data/processed/05_build_features_a_students.csv (written by 05_build_features_a.R;
#         one row per student; needs_support is "yes" or "no")
# OUTPUTS: output/tables/06_rf_predict_a_metrics.csv
# ASSUMES: rows are independent students (no school grouping in the split);
#          "yes" is the event of interest; random forest because predictors mix
#          numeric and categorical columns with likely interactions.
# CHANGED FROM PREVIOUS VERSION: none (first version).

needed <- c("tidymodels", "ranger")
missing_pkgs <- needed[!vapply(needed, requireNamespace, logical(1), quietly = TRUE)]
if (length(missing_pkgs) > 0) {
  stop("Not installed: ", paste(missing_pkgs, collapse = ", "),
       ". Ask the user how they want to install them.")
}
library(tidymodels)

df <- read.csv("data/processed/05_build_features_a_students.csv",
               colClasses = c(student_id = "character"))   # keep leading zeros in IDs
df$needs_support <- factor(df$needs_support, levels = c("yes", "no"))  # event first
cat("Rows read:", nrow(df), "\n")
print(table(df$needs_support, useNA = "ifany"))

set.seed(2026)
split <- initial_split(df, prop = 0.8, strata = needs_support)
train_data <- training(split)
cat("Training rows:", nrow(train_data), " Test rows:", nrow(testing(split)), "\n")

rec <- recipe(needs_support ~ ., data = train_data) |>
  update_role(student_id, new_role = "id") |>      # kept, but not a predictor
  step_impute_median(all_numeric_predictors()) |>
  step_impute_mode(all_nominal_predictors()) |>
  step_dummy(all_nominal_predictors())

spec <- rand_forest(trees = 500) |>
  set_engine("ranger") |>
  set_mode("classification")

wf <- workflow() |> add_recipe(rec) |> add_model(spec)
model_metrics <- metric_set(roc_auc, accuracy)

set.seed(2026)
folds <- vfold_cv(train_data, v = 5, strata = needs_support)
cv_results <- fit_resamples(wf, resamples = folds, metrics = model_metrics)
print(collect_metrics(cv_results))     # cross-validated estimate on training data

final <- last_fit(wf, split, metrics = model_metrics)
test_metrics <- collect_metrics(final) # the one look at the test set
print(test_metrics)

dir.create("output/tables", recursive = TRUE, showWarnings = FALSE)
write.csv(test_metrics, "output/tables/06_rf_predict_a_metrics.csv", row.names = FALSE)
cat("Metrics saved: output/tables/06_rf_predict_a_metrics.csv\n")

sessionInfo()
```

## Reference files

The references live in `.claude/skills/tidymodels/references/`. Open only the one the task needs,
and do not load them all. The routing applies to advice as much as to code. Recommending a
resampling scheme or reviewing a tuning plan calls for the reference just as writing the script
does. The references carry exact argument names, defaults and known traps.

| File | Read when… |
|------|------------|
| `quickstart.md` | First tidymodels workflow end to end; checking packages; the recipe, model, workflow pattern; `augment()` |
| `recipes.md` | Preprocessing: imputation, dummy coding, scaling, interactions, roles, step order, `prep()` and `bake()` |
| `models.md` | Choosing a model type: `linear_reg`, `logistic_reg`, `multinom_reg`, `rand_forest`, `boost_tree`, `nearest_neighbor` |
| `engines.md` | Engine-specific arguments and parameter mappings for ranger, glmnet, xgboost, kknn |
| `workflows.md` | Building, fitting, predicting with and extracting from workflows |
| `resampling.md` | Train/test splits, v-fold, grouped and time-ordered cross-validation, validation sets |
| `tuning.md` | `tune()`, grids, `tune_grid()`, selecting and finalizing, parallel tuning |
| `evaluation.md` | yardstick metrics, `metric_set()`, ROC curves, confusion matrices, event level |
| `interpretation.md` | Permutation importance, partial dependence and ICE, SHAP, engine importance, and the caveats to state |
| `fairness.md` | Group fairness metrics with fairmodels, group-wise yardstick metrics, mitigation |
| `unsupervised.md` | PCA, UMAP, k-means |
| `gotchas.md` | Errors and surprises: mode not set, step order, leakage, prediction column names, event level, coming from caret |

## Quick decision trees

### "I need to build a predictive model"

```
What kind of outcome?
├─ Continuous (regression mode)
│   ├─ Linear baseline              → linear_reg() with "lm"     (references/models.md)
│   ├─ Many predictors, shrinkage   → linear_reg(penalty, mixture) with "glmnet"
│   └─ Nonlinear, interactions      → rand_forest() or boost_tree()
├─ Two classes (classification mode)
│   ├─ Interpretable baseline       → logistic_reg() with "glm" or "glmnet"
│   └─ Flexible                     → rand_forest() or boost_tree()
├─ Three or more classes            → multinom_reg() or a tree model (logistic_reg is binary only)
└─ The question is "what is the effect of X?" → not this skill: r-stats or fixest
```

### "How do I split and resample?"

```
How are the rows related?
├─ Independent rows                  → initial_split(strata = outcome) + vfold_cv()
├─ Rows nested in groups (schools)   → group_vfold_cv(); keep whole groups together
├─ Rows ordered in time (years)      → hold out the last period; sliding_period()
└─ Very large data                   → initial_validation_split() + validation_set()
All in references/resampling.md. Which scheme matches how the model will be used is a
method question: the data-scientist skill (if installed).
```

### "I need to tune or evaluate"

```
├─ Mark parameters to tune        → tune() placeholders        (references/tuning.md)
├─ Search them                    → tune_grid() over folds     (references/tuning.md)
├─ Pick and lock the best         → select_best() + finalize_workflow()
├─ Score on held-out data         → last_fit() or augment() + yardstick (references/evaluation.md)
└─ Imbalanced classes             → ROC AUC, precision, recall, not accuracy alone
```

### "I need to explain the model or check fairness"

```
├─ Which features matter (any model)  → DALEX model_parts()      (references/interpretation.md)
├─ How predictions change with x      → model_profile() PDP/ICE  (references/interpretation.md)
├─ Per-row attributions (SHAP)        → kernelshap / predict_parts (references/interpretation.md)
└─ Performance by protected group     → fairmodels fairness_check() (references/fairness.md)
Which fairness criterion matters is a policy decision: raise it with the user.
```

### "Something isn't working"

```
├─ "Please set the mode"            → references/gotchas.md
├─ Odd preprocessing results        → references/gotchas.md (step order)
├─ Test metrics suspiciously good   → references/gotchas.md (leakage)
├─ Metrics seem inverted            → references/gotchas.md (event level)
├─ Engine argument ignored          → references/gotchas.md (goes in set_engine())
└─ "No variable importance found"   → references/engines.md (ranger needs importance =)
```

## Quick reference

### The five steps

```r
rec  <- recipe(outcome ~ ., data = train_data) |>
  step_impute_median(all_numeric_predictors()) |>
  step_dummy(all_nominal_predictors()) |>
  step_normalize(all_numeric_predictors())
spec <- rand_forest(trees = 500) |> set_engine("ranger") |> set_mode("classification")
wf   <- workflow() |> add_recipe(rec) |> add_model(spec)
fit  <- wf |> fit(data = train_data)
res  <- fit |> augment(new_data = test_data)   # predictions joined to the truth
```

### Common operations

| Operation | Code |
|-----------|------|
| Stratified split | `initial_split(df, prop = 0.8, strata = outcome)` |
| V-fold CV | `vfold_cv(train_data, v = 10, strata = outcome)` |
| Grouped CV | `group_vfold_cv(train_data, group = school_id, v = 10)` |
| Lasso / ridge | `linear_reg(penalty = tune(), mixture = 1 or 0) \|> set_engine("glmnet")` |
| Random forest | `rand_forest(trees = 500) \|> set_engine("ranger")` |
| Boosted trees | `boost_tree(trees = 500) \|> set_engine("xgboost")` |
| Evaluate fixed workflow | `fit_resamples(wf, resamples = folds)` then `collect_metrics()` |
| Tune | `tune_grid(wf, resamples = folds, grid = 20)` |
| Best parameters | `select_best(tune_results, metric = "roc_auc")` |
| Finalize | `finalize_workflow(wf, best_params)` |
| Final test evaluation | `last_fit(final_wf, split)` then `collect_metrics()` |
| RMSE | `rmse(res, truth = y, estimate = .pred)` |
| ROC AUC | `roc_auc(res, truth = y, .pred_yes)` |
| Confusion matrix | `conf_mat(res, truth = y, estimate = .pred_class)` |

## Habits that keep predictive results trustworthy

1. **Split first, and touch the test set once.** Make the train/test split before any
   preprocessing or tuning. Choose everything with cross-validation on the training data, then
   evaluate the final workflow on the test set one time. Looking at test metrics repeatedly
   turns the test set into training data.
2. **Let the workflow do preprocessing.** A recipe prepped on the full dataset leaks test
   information into the model. Inside a workflow, the recipe is learned from training folds only.
3. **Match resampling to the data's structure.** Students in the same school, or later years of
   the same panel, must not sit on both sides of a split. Use grouped or time-ordered resampling.
4. **Set the seed before every random step.** `initial_split()`, `vfold_cv()`, `tune_grid()`
   and some engines are random. Set the seed before each, so the run can be repeated.
5. **Name the event class.** yardstick treats the first factor level as the event. Put the class
   you care about first, or set `event_level = "second"`.
6. **Report more than accuracy.** With imbalanced classes, accuracy flatters a model that
   always predicts the majority. Report ROC AUC, precision and recall, the class balance, and
   the size of the test set.
7. **Describe importance as the model's, not the world's.** Feature importance and SHAP values
   describe what the model uses. They are not causal effects.

## Naming what you relied on

Name the method paper or package you relied on, and say whether you opened it in this
conversation (`CLAUDE.md`, "Say what you actually checked"). Here that means tidymodels (Kuhn and
Wickham), the engine that did the work (for example ranger, Wright and Ziegler 2017; glmnet,
Friedman, Hastie and Tibshirani 2010; xgboost, Chen and Guestrin 2016), and any interpretation or
fairness package.

## Related skills

| Skill | Use it for |
|-------|------------|
| `data-scientist` | Whether prediction fits the question, how to validate it, fairness criteria |
| `r-stats` | Inferential regression without fixed effects: `lm()`, `glm()`, tests |
| `fixest` | Fixed-effects, panel, IV and difference-in-differences regression |
| `tidyverse` | Reading, cleaning and reshaping the data before modeling |
| `ggplot2` | Custom plots of predictions, importance and tuning results |
| `science-communication` | Explaining model performance to policy readers |
| `coding-standards` | Script headers, file names and versions, and how to run scripts |

All are part of this kit; use each one if installed.

## About this skill
- Source: ported from DAAF (Data Analyst Augmentation Framework) `tidymodels` skill, commit 99ac264 (2026-11-03); adapted for Claude Code (the Claude Desktop app's Code tab); ported from daaf-copilot-lite.
- Last updated: 2026-12-03. Written against: tidymodels 1.4.1 (R 4.5.3); recipes 1.3.2, parsnip 1.5.0, workflows 1.3.0, tune 2.0.1, rsample 1.3.2, yardstick 1.4.0, dials 1.4.3; engines ranger 0.18.0, glmnet 4.1-10, xgboost 3.2.1.1, kknn 1.4.1; DALEX 2.5.3, fairmodels 1.2.2, uwot 0.2.4.
- Checked against the package documentation on 2026-11-03; newer releases then: tidymodels 1.5.0, recipes 1.4.0, parsnip 1.6.1 (`logistic_reg()` now errors, instead of warning, when the outcome has more than two levels), tune 2.1.0, dials 1.4.4, and glmnet 5.2 (a 5.x series released in 2026; parsnip's NEWS and issue tracker showed no known incompatibility, but confirm that fits and predictions behave as described here). vip was archived from CRAN on 2026-07-08 (see `references/interpretation.md`). Verify against your versions.
- Owner: <team to assign>. Boundaries: `r-stats` and `fixest` for inferential regression; `data-scientist` for deciding whether a predictive model fits the question; `ggplot2` for custom figures.
- Content beyond this skill is general model knowledge. Say so, and offer to check against the installed version's documentation.
