# Transformation Validation

How to check that a filter, merge, reshape, aggregation or type conversion did what you intended.
Most data errors are silent: the script runs, the numbers look plausible, and the mistake surfaces
only when someone compares against a published figure. The defense is to state what should happen
before each step, and print evidence that it did.

The short code lines below illustrate checks in SAS, R and Python (pandas). They belong in a saved
script (see the `coding-standards` skill, if installed), and their printed numbers are the evidence.

## Contents

- [The before/after pattern](#the-beforeafter-pattern)
- [Expected row counts by operation](#expected-row-counts-by-operation)
- [Merges and joins](#merges-and-joins)
- [Reshaping](#reshaping)
- [Aggregation](#aggregation)
- [Spot-checking specific records](#spot-checking-specific-records)
- [Inline checks that stop the script](#inline-checks-that-stop-the-script)
- [Comparing with a known-good earlier run](#comparing-with-a-known-good-earlier-run)
- [Reading the SAS log](#reading-the-sas-log)
- [Common silent errors](#common-silent-errors)
- [Validation checklist](#validation-checklist)

## The before/after pattern

Every transformation follows three steps:

1. **Record the state before.** Row count, number of distinct keys, missing counts for the columns
   involved, and totals of any additive measure (amounts, counts) that should be preserved. Keep a
   handful of IDs to trace.
2. **State the intent in a comment, then transform.**
   ```
   INTENT:     keep active cases in the 2025 program year
   EXPECTED:   roughly 40% of rows remain; columns unchanged
   INVARIANTS: one row per case; no new missing values in case_id or amount
   ```
3. **Record the state after and compare.** Print the before and after numbers side by side, the change,
   and whether it matches the expectation. Investigate any surprise before moving on.

In SAS, the log reports rows read and written for each step ("NOTE: The data set WORK.X has 41233
observations and 12 variables.", with no thousands separator). But print your own comparison too, so the
numbers are explicit and labeled.

## Expected row counts by operation

| Operation | Expected row count |
|-----------|--------------------|
| Filter / subset (`where`, `filter`, boolean mask) | Fewer, or the same if nothing matched the exclusion |
| Select or drop columns | Same |
| Add or derive columns | Same |
| Inner join | At most the left count if right keys are unique; more if a matching right key repeats |
| Left join | Exactly the left count if right keys are unique; more if a matching right key repeats |
| Full outer join | At least the larger of the two inputs |
| Aggregate by group | Number of distinct groups |
| Stack / append | Sum of the inputs |
| Remove duplicates | Same or fewer |
| Wide to long | Rows × number of columns stacked (fewer if empty cells are dropped) |
| Long to wide | Number of distinct IDs |

Print the change as a count and a percentage: `before → after (change, % change)`.

## Merges and joins

Merges are the single most common source of silent errors. Check before and after.

**Before the merge:**

- **Key types and formats match.** A numeric `1003` will not match a text `"01003"`; text keys may
  differ by case or trailing spaces. Print a few key values from each side.
- **Key uniqueness on each side.** If the side you expect to be "one" has duplicate keys, every
  matching row on the other side is duplicated (fan-out). Count rows and distinct keys on each side.
- **Missing keys.** Count them on each side. SAS (PROC SQL, and the MERGE statement; verify MERGE on your installation), R's dplyr
  joins (by default) and pandas `merge` all treat missing keys as equal to each other, so missing
  keys can join unrelated records. Decide what should happen to them before merging.
- **Overlap.** How many keys appear on both sides, as a share of each side? A low match rate usually
  means a format or coverage problem, not reality.

**After the merge:**

- Row count compared with the expectation from the table above.
- Matched and unmatched counts on each side, using a merge indicator:
  - SAS: `merge a(in=in_a) b(in=in_b); by id;` then count the combinations of `in_a` and `in_b`
  - R: `dplyr::anti_join(a, b, by = "id")` for unmatched rows; `left_join(a, b, by = "id", relationship = "many-to-one")` makes R stop if the right side repeats a key
  - Python: `a.merge(b, on="id", how="left", validate="m:1", indicator=True)` then `value_counts()` on the `_merge` column
- New missing values in columns that came from the other side (expected for unmatched rows only).
- Columns that existed on both sides: which value was kept? (see below)
- A few specific IDs traced through the merge.

**SAS MERGE specifics** (whenever a merge is written in SAS):

- **MERGE without a BY statement** matches rows by position, not by key. It runs without error and is
  almost never what is wanted.
- **Many-to-many MERGE** does not form all combinations; it pairs rows in order within each BY
  group. The log says "NOTE: MERGE statement has more than one data set with repeats of BY values."
  Treat that note as an error unless you intended it; use PROC SQL if you need all combinations.
- **Same-named columns that are not BY variables:** in a one-to-one match the value from the data set
  listed last overwrites the earlier one, silently. In a one-to-many match it overwrites only the first
  row of each BY group; later rows keep the value from whichever data set was read most recently, so one
  column can mix values from both data sets. `options msglevel=i;` makes SAS log an INFO line when a
  merge overwrites a variable. Rename or drop columns before merging.
- **Character length:** the first data set to define a variable sets its length; longer values from
  later data sets are truncated, with a "Multiple lengths were specified" warning (unless the site has
  set `VARLENCHK=NOWARN`).

## Reshaping

- **Long to wide:** first confirm the ID and time (or category) pair is unique. Otherwise SAS PROC
  TRANSPOSE stops with an error that an ID value occurs twice; R `tidyr::pivot_wider` warns and
  produces list-columns; and pandas `pivot_table` silently averages the duplicates (its default
  aggregation is the mean). Check the count of distinct IDs equals the output row count.
- **Wide to long:** check that the output row count equals input rows times the number of columns
  stacked, minus any empty cells you chose to drop. Also check that the values in the new column add
  up to the same total as the wide columns did.

## Aggregation

- **Totals are conserved.** The sum of an additive measure before aggregation equals the sum of the
  group totals after (up to floating-point tolerance; compare the difference with a small relative
  tolerance, not exact equality).
- **Group count.** The output has one row per distinct group; compare with a count of distinct group
  values in the input.
- **Row accounting.** Add a row count to the aggregation (`n` in PROC MEANS output, `n = n()` in
  dplyr, `size()` in pandas) and check the counts sum to the input row count. If they do not, rows
  were dropped, usually because of missing group values (see below).
- **Weights.** If estimates should be weighted, confirm the weight was actually used, and that
  weighted totals match a known population total where one exists.

**Missing group values are dropped silently in several tools:**

- SAS PROC MEANS and PROC SUMMARY drop rows with missing CLASS variables unless you add the `missing`
  option
- PROC FREQ leaves missing values out of percentages unless you add `/ missing`
- pandas `groupby` drops missing keys unless you pass `dropna=False`

R's dplyr `group_by` keeps them as their own group. Decide which you want and check.

## Spot-checking specific records

Automated counts miss logic errors. Trace a few records by hand:

- Pick a small sample: a few random IDs, the first and last rows, a record with missing values, an
  extreme value, and one from each important group.
- Have the script print the checks on those records before and after the step (the values you
  expect against the values it produced, as match or mismatch). Name the records only by codes that do
  not identify a person (`CLAUDE.md`, "Sensitive data"); a printed record is one of the small looks
  `CLAUDE.md` allows, with only the columns needed.
- For one or two of them, compute the expected output by hand (or in a separate small calculation)
  and confirm the script got the same answer.
- Hand-calculate one aggregate cell of the final table from the underlying rows.

## Inline checks that stop the script

When a condition must hold, make the script stop (or shout) when it fails, so a broken result cannot
flow downstream unnoticed:

- SAS: compute the check in a step, then `data _null_; set work.check; if n_dup > 0 then put "ERROR: " n_dup= "duplicate keys"; run;`. For a hard stop, put `abort;` inside the failing branch: `if n_dup > 0 then do; put "ERROR: " n_dup= "duplicate keys"; abort; end;`. In a batch run this stops the step and makes later steps write empty data sets, so nothing wrong flows downstream
- R: `stopifnot("duplicate keys" = !anyDuplicated(x[c("id", "year")]))`
- Python: `if x.duplicated(["id", "year"]).any(): raise ValueError("duplicate keys")`

Typical checks: required columns exist; key is unique; no missing keys; row count within an expected
range; totals conserved; no values outside valid ranges.

## Comparing with a known-good earlier run

When code, inputs or software change, a known-good earlier run is the best test data there is. Run the
new code on the same inputs the earlier run used, then compare the two outputs cell by cell in a saved
script:

- **Same keys on both sides.** Report the keys found in only one output, with counts.
- **Every cell compared.** List each difference larger than a stated tolerance by key and column, and
  print the number of cells compared, so "no differences" is shown to mean something. Set the
  tolerance before looking (for example half a unit in the last digit shown); when the two sides came
  from different tools (SAS, Excel, Stata, R or Python), remember they can round exact halves
  differently (`visualization-design.md` § Rounding).
- **Tools** (check the option names against your installed version):
  - SAS: `proc compare base=work.old compare=work.new method=absolute criterion=1e-9 listall; id key; run;`.
    Sort both by the ID first. The output reports unequal values and unmatched keys.
  - R: `waldo::compare(old, new, tolerance = 1e-9, max_diffs = Inf)`. Its tolerance is a relative,
    `all.equal()`-style test, not a per-cell absolute limit. Without `max_diffs = Inf` it may show only the
    first 10 differences. For a per-cell absolute check, use a join on the key with a difference column.
  - Python: `pandas.testing.assert_frame_equal(old, new, check_exact=False, rtol=1e-9)` or a merge with
    `indicator=True`.
- **An unexplained difference is a finding,** even a small one. A difference the change was meant to
  cause is expected; say which differences those are before running the comparison.
- **Keep the reference read-only.** Copy the earlier output into `inputs/` (or point to it with
  `data/raw/POINTER.md`), never overwrite it, and name it in the comparison script's `INPUTS:` line.

## Reading the SAS log

A SAS program can finish with plausible output while its log records a serious problem. After every
SAS run, search the log for these and explain or fix each one (search for the start of each message;
check the exact wording in your own logs):

| Log text (start of message) | What it usually means |
|-----------------------------|-----------------------|
| `ERROR:` | The step failed; output may be missing or stale |
| `WARNING:` | Often serious (for example truncation, or a data set that may be incomplete) |
| `MERGE statement has more than one data set with repeats of BY values` | Many-to-many merge; rows paired in order |
| `Character values have been converted to numeric values` | Implicit type conversion; check for new missing values |
| `Numeric values have been converted to character values` | Implicit conversion; numbers may be formatted unexpectedly |
| `Missing values were generated as a result of performing an operation on missing values` | Arithmetic on missing; check how many and why |
| `Variable ... is uninitialized` | A misspelled or missing variable name |
| `Invalid data for` | Values that could not be read in the expected format |
| `Division by zero detected` | Rates with zero denominators |
| `Multiple lengths were specified` | Character values may be truncated (for a key the message says `for the BY variable`) |
| `Cartesian product joins` (PROC SQL) | A join condition is missing or incomplete |

The `adversarial-reviewer` agent (if installed) can check a log and a result independently.

## Common silent errors

| Error | How it happens | How to catch it |
|-------|----------------|-----------------|
| Type conversion creates missing values | Text such as `N/A` or `1,200` converted to a number becomes missing | Count missing before and after the conversion |
| Decimals truncated | Converting to an integer type drops the fraction without creating missing values | Count values that change when converted |
| Leading zeros lost | IDs or area codes read as numbers (common from Excel) | Check key lengths; read keys as text |
| Missing values treated as numbers | SAS sorts missing below every number, so `if x < 5` keeps missing rows | Handle missing explicitly in every condition |
| Rows silently dropped by a filter | R's `dplyr::filter` drops rows where the condition is `NA`; pandas comparisons with `NaN` are false | Count rows with missing values in the filter columns |
| Filter matches nothing, or everything | Misspelled value, different case, trailing space | Print the distinct values of the filter column |
| Missing keys join each other | All three languages match missing keys to missing keys by default | Count and handle missing keys before merging |
| Missing groups dropped | PROC MEANS CLASS, PROC FREQ percentages, pandas `groupby` defaults | Row accounting after aggregation |
| Columns overwritten | Same-named columns in a merge; reusing a column name for a new derived value | List columns before and after; SAS `options msglevel=i;` |
| Off-by-one periods | Inclusive versus exclusive date bounds; fiscal versus calendar years | Print the minimum and maximum date kept |
| Order-dependent results | Keeping the "first" duplicate, or SAS `first.`/`last.` logic, depends on sort order | Sort explicitly by a full key before order-dependent steps |
| Appending mismatched files | Column names differ slightly between years; types differ | Compare column lists and types before stacking |
| Floating-point equality | `0.1 + 0.2 == 0.3` is false | Compare with a tolerance |

## Validation checklist

Before the step:

- [ ] Recorded row count, distinct keys, and totals that should be preserved
- [ ] Wrote down what should change and what should not
- [ ] Checked key types, formats, uniqueness and missing keys (merges)
- [ ] Chose a few IDs to trace

After the step:

- [ ] Row count matches the expectation
- [ ] No unintended new missing values or duplicates
- [ ] Totals conserved (or the difference explained)
- [ ] Traced records look right; one value checked by hand
- [ ] Output compared with a known-good earlier run, if one exists
- [ ] Column types as intended
- [ ] For SAS, the log is free of the messages listed above, or each one is explained
- [ ] The validation numbers are printed by the script, so they are in the run output
