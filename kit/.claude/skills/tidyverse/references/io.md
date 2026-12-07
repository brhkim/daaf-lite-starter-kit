# I/O: Reading and Writing Data

> File names in the snippets below are placeholders that show the function. In a project script,
> save under the project's `output/` or `data/processed/` folders, with names that start with the
> script's name and letter (`03_merge_b_rates.csv`), as the `coding-standards` skill (if installed)
> describes.

This reference covers data I/O in R: CSV via readr, Excel via readxl, SAS and
Stata files via haven, parquet via arrow, and R's own formats.

Two rules apply to every read and write in a project:

- **Inputs are read-only.** Read from `inputs/` or `data/raw/` (or from the network
  share named in `data/raw/POINTER.md`), and write results to `data/processed/` or
  `output/tables/` under a new name. Never write over a file the user handed you.
- **Check before relying on a package.** readxl, haven, arrow, writexl and httr2 are
  not part of base R. Check that the one you need is installed (`packageVersion("haven")`
  in a script); if it is missing, tell the user and let them decide how to install it.

### Which format for intermediate files?

| Need | Format | Why |
|------|--------|-----|
| Others will open it in Excel or SAS | CSV (or `.xlsx`) | Universally readable; lose type information, so re-declare types on read |
| Fast, typed, compact, R-to-R or R-to-Python | Parquet (arrow) | Keeps column types; good for large intermediates |
| One R object exactly as it was (a model, a list) | RDS | Perfect fidelity, but only R can read it |

---

## Parquet Files

Parquet is a fast, compact, typed format, good for intermediate files when the
`arrow` package is installed. The `arrow` package provides `read_parquet()` and
`write_parquet()`.

### Read Parquet

```r
library(arrow)

# Basic read -- returns a tibble
df <- read_parquet("data/schools.parquet")

# Read specific columns only (more memory-efficient)
df <- read_parquet("data/schools.parquet", col_select = c(school_id, state, enrollment))

# Using tidyselect in col_select
df <- read_parquet("data/schools.parquet", col_select = starts_with("enroll"))
```

#### View-Safe Read for Parquet Written by Other Tools

`read_parquet()` works directly on parquet files written from R. But files written
by some other tools (Python's polars is the usual source) may declare string
columns as Arrow *view* types (`string_view`, `large_string_view`, `binary_view`).
The R `arrow` binding reads these at the C++ layer but cannot convert them to R
vectors directly. The plain `read_parquet(src)` call fails at the
Table -> data.frame step with:

```
Error: cannot handle Array of type <utf8_view>
```

This limitation is described for arrow 23.0.1.2, the version this skill was
written against. arrow's release notes do not say whether later releases convert
view types directly, so verify against your version. When that error appears, or
when reading parquet from an outside source you did not write, use the
**view-safe read**. Read as an Arrow Table, cast any view columns to their
materialized equivalents, then convert to a data frame. The cast
is a **no-op on files without view types**, so it is safe for every external read.

```r
library(arrow)

# INTENT: read external parquet robustly against Arrow "view" string/binary types
#   that some writers emit but the R arrow binding cannot convert to R vectors.
src <- "data/raw/external_file.parquet"

tbl <- read_parquet(src, as_data_frame = FALSE)   # C++ read tolerates view types
sch <- tbl$schema
fields <- lapply(seq_len(length(sch$names)), function(i) {
  fld <- sch$field(i - 1L)                         # $field() is 0-indexed (C++ convention)
  ts  <- fld$type$ToString()
  # Check large_string_view before string_view: the former's ToString() contains
  # the substring "string_view", so an unordered check would misclassify it.
  new_type <- if (grepl("large_string_view", ts, fixed = TRUE)) large_utf8()
    else if (grepl("string_view", ts, fixed = TRUE)) utf8()
    else if (grepl("binary_view", ts, fixed = TRUE)) binary()
    else fld$type
  field(fld$name, new_type)
})
df <- as.data.frame(tbl$cast(schema(fields)))      # cast view->materialized, then convert
```

Notes:
- **Do not** reach for `open_dataset(src) |> collect()` as a workaround — it hits
  the identical `utf8_view` conversion error.
- Non-view columns (including integer ID columns) pass through untouched, so there
  is no leading-zero or type-coercion risk from the cast.
- Python readers handle these files without any special step — this is an R
  `arrow`-binding limitation only.
- **Int64 column mapping (general R-arrow behavior — not caused by the view
  cast):** R `arrow` maps a parquet `Int64` column to base R
  `integer` when every value fits in 32 bits. It maps the column to
  `bit64::integer64` when any value exceeds that (e.g., 12-digit school IDs reach
  ~720 billion). This is value-exact, so no data is lost. But downstream joins and
  arithmetic on an `integer64` column need `bit64`-aware handling. Load
  `library(bit64)`: naive `as.integer()` or mixing with plain-integer keys will
  overflow or mis-compare.
- **Large HTTP reads can time out.** arrow opens an `http(s)` URL through R's
  `url()` connection, which is subject to `getOption("timeout")` (default 60
  seconds). readr uses the curl package when it is installed. For large or slow
  files, download first (`options(timeout = max(600, getOption("timeout")))`, then
  `download.file(url, "data/raw/<name>", mode = "wb")`, or
  `curl::multi_download()`), note the source URL and download date (for example
  in `data/raw/POINTER.md`), and read the local copy.

### Write Parquet

```r
library(arrow)

# Basic write
write_parquet(df, "data/output.parquet")

# With compression (default is snappy)
write_parquet(df, "data/output.parquet", compression = "zstd")
write_parquet(df, "data/output.parquet", compression = "gzip")
```

R `arrow` does not write Arrow *view* types, so parquet files you write from R
never contain `string_view`/`binary_view` columns. The view-safe read above is
only needed for parquet that came from somewhere else.

### Arrow Dataset for Large/Multi-File Data

For very large datasets or partitioned data:

```r
library(arrow)

# Read a directory of parquet files
ds <- open_dataset("data/partitioned/")

# Query with dplyr verbs (lazy -- only reads what's needed)
result <- ds |>
  filter(year == 2020) |>
  select(state, enrollment) |>
  collect()   # materialize the result

# Read with schema override
ds <- open_dataset("data/", schema = schema(
  id = int64(),
  name = utf8(),
  value = float64()
))
```

### Arrow-dplyr Integration

Arrow datasets support most dplyr verbs natively, enabling lazy evaluation on
parquet files (only the rows and columns you ask for are read):

```r
# This only reads the columns and rows actually needed
result <- open_dataset("data/schools.parquet") |>
  filter(year >= 2018, !is.na(enrollment)) |>
  select(state, year, enrollment) |>
  group_by(state) |>
  summarize(total = sum(enrollment)) |>
  collect()
```

Not all R functions are supported in Arrow compute -- if you get an error, add
`collect()` before the unsupported operation to materialize the data first.

---

## CSV Files

### Read CSV with readr

```r
library(readr)

# Basic read (returns tibble, shows column types)
df <- read_csv("data/schools.csv")

# With column type specification
df <- read_csv("data/schools.csv", col_types = cols(
  school_id = col_character(),   # prevent numeric coercion of IDs
  state = col_character(),
  enrollment = col_integer(),
  frl_rate = col_double()
))

# Common options
df <- read_csv(
  "data/schools.csv",
  skip = 2,                    # skip first 2 rows
  n_max = 1000,                # read only 1000 rows
  na = c("", "NA", "N/A", "."),  # values to treat as NA
  locale = locale(encoding = "UTF-8")
)

# Read from inline string (useful for testing)
# NOTE: readr 2.2.0+ warns unless literal data is wrapped in I()
df <- read_csv(I("
state,year,enrollment
CA,2020,6200000
TX,2020,5400000
NY,2020,2600000
"))
```

### Column Type Shortcuts

```r
# Compact column type specification
df <- read_csv("data.csv", col_types = "ccidn")
# c = character, i = integer, d = double, n = number, l = logical
# D = date, T = datetime, t = time, _ = skip column
```

### Write CSV

```r
library(readr)

# Basic write
write_csv(df, "output/result.csv")

# Without quoting
write_csv(df, "output/result.csv", quote = "none")

# Custom NA representation
write_csv(df, "output/result.csv", na = "")
```

### TSV and Other Delimited Files

```r
# Tab-separated
df <- read_tsv("data.tsv")
write_tsv(df, "output.tsv")

# Any delimiter
df <- read_delim("data.txt", delim = "|")
write_delim(df, "output.txt", delim = "|")
```

---

## Excel Files

```r
library(readxl)

# Read Excel file
df <- read_excel("data.xlsx")

# Specific sheet
df <- read_excel("data.xlsx", sheet = "Sheet2")
df <- read_excel("data.xlsx", sheet = 2)

# Cell range
df <- read_excel("data.xlsx", range = "A1:D100")

# Column types
df <- read_excel("data.xlsx", col_types = c("text", "numeric", "date", "skip"))

# List available sheets
excel_sheets("data.xlsx")
```

Excel pitfalls that matter for shared workbooks:

- **Types are guessed from the first rows.** `read_excel()` looks at the first
  1,000 rows by default. A column that is blank or numeric at the top and text
  further down gets the wrong type; raise `guess_max` or set `col_types`.
- **IDs stored as numbers have already lost their leading zeros.** Reading them
  as `"text"` gives `"1234"`, not `"01234"`: restore the width
  (`sprintf("%05d", as.integer(fips))`) and compare a few against the workbook.
  Set `col_types` per column: a single `"text"` is recycled to every column and
  turns date cells into Excel serial numbers.
- **Merged header cells and notes above the table** need `skip =` or `range =`.
- **Large workbooks:** read one sheet and range at a time rather than the whole
  file, and print `nrow()` against what the workbook shows.

Note: readxl is not part of core tidyverse but is commonly installed alongside it.
For writing Excel files, use the `writexl` package (check it is installed):

```r
library(writexl)
# Several sheets in one workbook: a named list of data frames
write_xlsx(list(summary = result, detail = df), "output/tables/review_table_a.xlsx")
```

Write a new workbook; never write into the user's original workbook.

---

## SAS, Stata, and SPSS Files (haven)

The `haven` package (part of the wider tidyverse, but check it is installed) reads
the statistical-package formats a mixed-language team will hand over:

```r
library(haven)

df_sas   <- read_sas("data/raw/claims.sas7bdat")                 # SAS dataset
df_sas2  <- read_sas("data/raw/claims.sas7bdat",
                     catalog_file = "data/raw/formats.sas7bcat")  # with a format catalog
df_xpt   <- read_xpt("data/raw/claims.xpt")                      # SAS transport file
df_stata <- read_dta("data/raw/panel.dta")                       # Stata
df_spss  <- read_sav("data/raw/survey.sav")                      # SPSS
```

Things to know:

- **Labeled values.** Variables with value labels arrive as `haven_labelled`
  columns: the codes are kept and the labels ride along. Use `as_factor()` to turn
  them into factors with the labels, or `zap_labels()` to drop the labels and keep
  plain codes. Decide deliberately; it changes what a join or a filter matches.
  For SAS files, value labels (user formats) come only from the format catalog:
  without `catalog_file =`, `read_sas()` returns plain codes.
- **Variable labels** (the descriptive text) are kept as an attribute; `glimpse()`
  does not show them, but `attr(df$var, "label")` does.
- **Dates.** Dates with a recognized SAS or Stata date format usually arrive as
  `Date` (date-times as `POSIXct`, read as UTC); numbers without a date format stay
  numeric. Check with `sapply(df, class)` before doing date arithmetic (verify
  against your haven version).
- **Missing values.** SAS and Stata special missing values (`.A` to `.Z` and `._`
  in SAS; `.a` to `.z` in Stata) are read
  as `NA`, so `is.na()` is `TRUE` for all of them. haven keeps the letter as a tag
  (`na_tag()`). If the distinction between kinds of missing matters, check the
  haven documentation for your installed version before relying on it.
- **Writing back.** `write_dta()` writes a Stata file and `write_xpt()` a SAS
  transport file. `write_xpt()` writes transport version 8 by default. If the SAS
  side reads it with `LIBNAME … XPORT`, which reads version 5, write
  `version = 5`, which needs column names of 8 characters or fewer; confirm the
  round trip in SAS. For a SAS colleague, a CSV with a short data dictionary is often
  the least surprising way to share the data.

---

## Remote Fetching: HTTP and String Interpolation

Code that pulls from APIs or remote files relies on two packages that are not part
of core tidyverse (check they are installed before relying on them):

| Package | Role |
|---------|------|
| `httr2` | HTTP requests with a pipeable request builder and automatic retry |
| `glue` | String interpolation for building URLs and query parameters |

```r
library(httr2)
library(glue)

# Build a URL with glue interpolation
year <- 2022
url <- glue("https://api.example.gov/data?year={year}&format=json")

# httr2 request pipeline with retry on transient failures
resp <- request(url) |>
  req_retry(max_tries = 3) |>   # retries 429 and 503 by default; set is_transient for other codes
  req_perform()

data <- resp |> resp_body_json()   # nested lists; simplifyVector = TRUE for table-like JSON
```

Use `req_retry()` for resilience against transient network errors, and prefer
`glue()` over `paste0()` for readable URL construction. For sources that deliver
Excel, combine `httr2` to download and `readxl::read_excel()` to parse.

---

## data.table I/O (High-Speed Alternative)

For very large CSV files, data.table's `fread()` is significantly faster:

```r
library(data.table)

# Fast CSV read
dt <- fread("data/large_file.csv")

# Convert to tibble for dplyr pipeline
df <- as_tibble(dt)

# fread with options
dt <- fread(
  "data.csv",
  select = c("school_id", "state", "enrollment"),   # read only these columns
  nrows = 10000,
  na.strings = c("", "NA", "N/A"),
  colClasses = c(school_id = "character")
)
```

See `data-table.md` for more on data.table I/O.

---

## R Native Formats

### RDS (Single Object)

```r
# Save
saveRDS(df, "data/schools.rds")

# Load
df <- readRDS("data/schools.rds")
```

RDS preserves R object types perfectly but only R can read it. Use CSV (or
parquet) when SAS, Stata, Excel or Python users need the file.

### RData / RDA (Multiple Objects)

```r
# Save multiple objects
save(df1, df2, model, file = "data/workspace.RData")

# Load (objects restored to original names)
load("data/workspace.RData")
# load() silently overwrites objects of the same name; prefer
# load(path, envir = e <- new.env()) or RDS
```

---

## Common I/O Patterns

Paths below are relative to the project folder, which is where scripts are run
from. Run it from its file with a log, as `coding-standards` shows (if installed;
"Running scripts"). On Windows, write paths with forward slashes
(`"data/raw/file.csv"`) or build them with `file.path()`; a single backslash in an
R string is an escape character, so `"data\raw"` silently breaks.

### Standard Load-and-Validate Pattern

```r
# --- Load ---
# INTENT: Load parquet data with validation
library(arrow)

path <- "data/processed/schools.parquet"
stopifnot(file.exists(path))

df <- read_parquet(path)
cat("Loaded:", nrow(df), "rows x", ncol(df), "cols\n")
cat("Columns:", paste(names(df), collapse = ", "), "\n")

# Validate expected columns exist
expected_cols <- c("school_id", "state", "year", "enrollment")
missing_cols <- setdiff(expected_cols, names(df))
stopifnot(length(missing_cols) == 0)
```

### Parquet Round-Trip

```r
# --- Save ---
# INTENT: Save processed data as parquet, under a new name in data/processed/
out_path <- "data/processed/state_enrollment.parquet"
write_parquet(df, out_path)
cat("Saved:", out_path, "\n")

# Verify round-trip
df_check <- read_parquet(out_path)
stopifnot(nrow(df_check) == nrow(df))
stopifnot(ncol(df_check) == ncol(df))
cat("Round-trip verified:", nrow(df_check), "rows\n")
```

### Reading Multiple Files

```r
library(purrr)
library(arrow)

# Read and combine multiple parquet files
files <- list.files("data/by_state/", pattern = "\\.parquet$", full.names = TRUE)
df <- map(files, read_parquet) |> list_rbind()
cat("Combined:", nrow(df), "rows from", length(files), "files\n")

# Or using arrow dataset (more efficient)
df <- open_dataset("data/by_state/") |> collect()
```
