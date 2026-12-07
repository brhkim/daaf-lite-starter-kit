---
name: ggplot2
description: >-
  Static R charts with ggplot2 4.0: geoms, aesthetics, scales and labels,
  facets, themes, saving figures, and the patchwork, ggrepel, ggridges and
  ggdist extensions, plus default rules for honest, accessible charts: round once
  at display time, colorblind-safe palettes, color paired with shape or labels,
  direct labels, and a CSV of the plotted data saved with every figure. Use when
  writing, fixing or reviewing R plotting code, or whenever a chart's labels must
  match a table. Not for preparing the data (use tidyverse), choosing the chart
  type or the analysis (use data-scientist), wording findings for an audience
  (use science-communication), or interactive web charts.
license: MIT
---

# ggplot2

This skill covers R visualization with the grammar of graphics, ggplot2 4.0.x: geoms
(point, line, bar, histogram, boxplot, violin, ribbon, tile, text), aesthetics, scales,
coordinates, facets and themes. It also covers the extensions patchwork (multi-panel
figures), ggrepel (non-overlapping labels), ggridges (ridgeline plots) and ggdist
(distributions and uncertainty). Use it for static, publication-quality figures from R.
Two default rules apply to every chart: numbers are rounded once, at display time, from
unrounded data, and charts are accessible by default. They are the kit's defaults, and a
team with its own figure standards may replace them. Data preparation belongs to
`tidyverse`, chart-type and method choice to `data-scientist`, and audience framing to
`science-communication` (each if installed).

**Part of the optional R pack.** This skill is one of the kit's R skills (`tidyverse`, `ggplot2`,
`fixest`, `r-stats` and `tidymodels`). A team that does not use R can park them: `/kit-setup` moves
their folders out of `.claude/skills/` without deleting anything (see "Making it yours" in
`DAAF_LITE_README.md`). Other skills mention them only "if installed", so nothing else breaks.

## What is ggplot2?

- **Declarative:** describe what to show, not how to draw it.
- **Layered:** a plot is data + aesthetic mappings + geoms, added with `+`.
- **Publication-ready:** themes and scales give full control of the finished look.
- **Extensible:** hundreds of extension packages share the same `+` grammar.

## Before You Start

- **Running a script.** Plot code lives in a script under `scripts/` (for example
  `scripts/05_fig_region_shares_a.R`). Run it from its file with a log, as
  `coding-standards` shows (if installed; "Running scripts"), and name it as
  `coding-standards` says (if installed). The `tidyverse` skill (if installed)
  adds what is specific to running R.
- **Save with `ggsave()`** to `output/figures/`. In a script, nothing appears on
  screen. An unsaved plot is lost (or lands in a stray `Rplots.pdf`).
- **Packages.** Check that the package is installed, and never install it without
  asking (`CLAUDE.md`). ggplot2 and scales usually come with the tidyverse. The
  packages patchwork, ggrepel, ggridges, ggdist and colorspace often do not. Check
  with `packageVersion("ggrepel")` in a script.

## The Two Default Rules

**1. Round once, at the end.** A label computed from already-rounded numbers, or
rounded twice, can disagree with its table in the last digit (2.449 is 2.4, but
2.449 → 2.45 → 2.5). AI-written chart code has made exactly this error before.
So:

- compute every share, difference and total at full precision
- round only in the `scales` labeller (`label_percent(accuracy = 0.1)`) or in one
  label column built right before plotting
- never round a rounded number
- use one precision per chart
- print the label table from the script

R's `round()` rounds an exact half to even (`round(2.5)` is 2). SAS's `ROUND` rounds it away from zero and
adjusts ("fuzzes") near-halves, so 0.15 gives 0.2 in SAS where R may give 0.1.
Stata's `round()` rounds an exact half up to the larger value (`round(-4.5)` is
-4). Microsoft's documentation does not state Excel's rule for exact halves, so
check `=ROUND(2.5, 0)` and `=ROUND(-2.5, 0)` in the team's Excel. All of this
matters when a chart must match their tables. Details and a matching helper:
`references/accessible-charts.md` § 1. Rounding or suppressing small numbers to
protect people is a separate step, set by the disclosure rules in Team settings
(`CLAUDE.md`). The plotted data and its CSV follow them like any published table.

**2. Accessible by default.** By default, every chart has:

- colorblind-safe palettes, never rainbow: viridis or cividis for ordered data, BrBG
  or RdBu for diverging, Okabe-Ito for categories, gray plus one accent for emphasis
- color always paired with shape, line type, labels or position
- direct labels instead of legends where feasible
- units on axes, and bars from zero
- a title, subtitle and source note, with caption text `grey40` or darker
- a CSV of the plotted data with the same name, in `output/tables/`
- alt text that states the finding

Details, code and a checklist: `references/accessible-charts.md`.

## A Project Script, End to End

```r
# 05_fig_region_shares_a.R : Figure 3, share of students by region (2026-11-03)
# INTENT: Figure 3, share of students by region, labeled horizontal bars
# INPUTS: data/processed/03_region_counts_a.csv (written by 03_region_counts_a.R)
# OUTPUTS: output/figures/05_fig_region_shares_a_bars.png
#          output/tables/05_fig_region_shares_a_bars_data.csv
# ASSUMES: one row per region; students is a count with no missing values
# CHANGED FROM PREVIOUS VERSION: none (first version).

library(dplyr)
library(readr)
library(forcats)
library(ggplot2)
library(scales)

df <- read_csv("data/processed/03_region_counts_a.csv", show_col_types = FALSE)
stopifnot(!anyNA(df$students), !anyDuplicated(df$region))

# Full precision for the math; one rounding step, for display only
plot_data <- df |>
  mutate(
    share       = students / sum(students),
    share_label = label_percent(accuracy = 0.1)(share),
    region      = fct_reorder(region, share)
  )
stopifnot(abs(sum(plot_data$share) - 1) < 1e-9)
print(plot_data)   # exactly what the chart will show

p <- ggplot(plot_data, aes(x = share, y = region)) +
  geom_col(fill = "#0072B2", width = 0.7) +
  geom_text(aes(label = share_label), hjust = -0.15, size = 3.8) +
  scale_x_continuous(labels = label_percent(accuracy = 1),
                     expand = expansion(mult = c(0, 0.12))) +   # bars start at zero
  labs(
    title    = "Share of students by region",   # a declarative title must match the printed numbers
    subtitle = "Synthetic example data, school year 2022-23",
    x = "Share of students", y = NULL,
    caption  = "Source: synthetic example. Percentages may not sum to 100 because of rounding."
  ) +
  theme_minimal(base_size = 13) +
  theme(
    panel.grid.major.y = element_blank(),
    panel.grid.minor   = element_blank(),
    plot.caption       = element_text(color = "grey40", hjust = 0)
  )

write_csv(plot_data, "output/tables/05_fig_region_shares_a_bars_data.csv")
ggsave("output/figures/05_fig_region_shares_a_bars.png", p,
       width = 8, height = 5, dpi = 300, bg = "white")
cat("Saved: output/figures/05_fig_region_shares_a_bars.png and its data table\n")

sessionInfo()
```

Horizontal bars come from mapping the category to `y`; no `coord_flip()` needed.
The single color needs no legend, and the value labels carry the numbers. Both
outputs start with the script's name, letter included, so a `_b` version of the
script writes new files instead of overwriting these.

## Version Notes: ggplot2 4.0.x

ggplot2 4.0.0 was a major release. Code written for 3.x may need updates; check
the installed version with `packageVersion("ggplot2")` when behavior surprises you.

### `linewidth` vs `size` (the change that bites most)

The `size` aesthetic for lines was deprecated in 3.4.0. In 4.0.x:

- `geom_line(size = 1)` still works but warns
- `geom_bar(size = 1)` / `geom_col(size = 1)` **ignore** `size` (fallback removed)
- use **`linewidth`** for lines, borders, outlines and `element_line()`/`element_rect()`
- `size` is still right for points (`geom_point(size = 3)`) and text

```r
# WRONG in 4.0
geom_line(size = 1)
geom_bar(size = 0.5)

# RIGHT
geom_line(linewidth = 1)
geom_bar(linewidth = 0.5)
```

### Other 4.0.x changes

| Change | 3.x | 4.0.x |
|--------|-----|-------|
| Internals | S3 classes | S7 classes (affects extension authors, not users) |
| `coord_trans()` | Primary name | Renamed `coord_transform()`; old name still works |
| `theme_set()` and friends | Primary names | `set_theme()`, `get_theme()`, `update_theme()`, `replace_theme()`; old names still work |
| `geom_errorbarh()` | Primary | Deprecated; use `geom_errorbar(orientation = "y")` |
| `geom_violin(draw_quantiles)` | Parameter | Deprecated; use `quantiles = c(...)` with `quantile.linetype = 1` (quantiles are hidden by default) |
| `fatten` | In boxplot/crossbar/pointrange | Deprecated |
| `borders()` | Active | Deprecated; use `annotation_borders()` |
| Pre-3.0 deprecations | Warnings | Errors |
| Binning defaults | Old boundary selection | Follows `bins` more closely; may change existing histograms |
| `mgcv`, `tibble` | Imported | Suggested only; `mgcv` ships with R, so `method = "gam"` normally works |

New in 4.0: `theme(geom = element_geom(...))` for global geom defaults;
`from_theme()` inside `aes()`; `theme_*(ink, paper, accent)` for quick color
schemes; `labs(dictionary = ...)`; `theme(panel.widths, panel.heights)`; and
multi-page PDFs from `ggsave()` with a list of plots.

ggplot2 4.0.3 (newer than the version this skill was written against) adds
`geom_boxplot(quantile.type = 2)`. It is documented as matching SAS's default
percentile definition (PCTLDEF=5), so box plots can show the same quartiles as
SAS. It needs ggplot2 4.0.3 or later; check `packageVersion("ggplot2")`.

## How to Use This Skill

| File | Covers | Read when |
|------|--------|-----------|
| `references/accessible-charts.md` | Rounding rules, colorblind-safe palettes, redundant encoding, direct labels, contrast, alt text, release checklist | **Before any chart leaves the project**, and whenever numbers appear on a chart |
| `references/quickstart.md` | Plot anatomy, `ggsave()`, saving from a project script | Starting out, or a quick reminder |
| `references/geoms.md` | Every common geom, positions, error bars, text | Choosing or building a chart type |
| `references/scales.md` | Axes, color scales, label formatters, limits, legends, coordinates | Formatting axes, colors or labels |
| `references/facets.md` | `facet_wrap()`, `facet_grid()`, labellers, strips | Small multiples |
| `references/themes.md` | Built-in themes, `theme()` elements, a reusable publication theme | Styling and polish |
| `references/extensions.md` | patchwork, ggrepel, ggridges, ggdist | Multi-panel figures, crowded labels, distributions |
| `references/gotchas.md` | 4.0 migration, common errors, factor order, saving and sizing | Debugging or reviewing plot code |

The references apply to advice as much as to code. When recommending a chart or
reviewing someone's figure, open the relevant reference rather than relying on
memory, because the references carry the version-specific details.

## Quick Decision Trees

### "What chart do I need?" (syntax only; `data-scientist` owns the design choice)

```
What are you showing?
├─ Relationship (x vs y)
│   ├─ Two continuous variables → geom_point() (+ geom_smooth())
│   ├─ Change over time         → geom_line()
│   └─ Estimates with intervals → geom_pointrange() or geom_ribbon()
├─ Distribution
│   ├─ One variable             → geom_histogram() or geom_density()
│   ├─ By group, few groups     → geom_boxplot() or geom_violin()
│   ├─ By group, many groups    → ggridges::geom_density_ridges()
│   └─ Full shape + interval    → ggdist::stat_halfeye()
├─ Comparison
│   ├─ Counts of rows           → geom_bar()
│   ├─ Precomputed values       → geom_col() (category on y for long names)
│   └─ Grouped                  → geom_col(position = "dodge") or facets
├─ Composition
│   ├─ Parts of a whole         → geom_col(position = "fill")
│   └─ Over time                → geom_area()
├─ Grid of values               → geom_tile()
└─ Several plots in one figure  → patchwork: (p1 | p2) / p3
```

### "How do I save it?"

```
Saving a plot?
├─ Report figure      → ggsave("output/figures/05_fig_rates_a.png", p, width = 8, height = 5, dpi = 300, bg = "white")
├─ Slide              → same, dpi = 150
├─ Must scale cleanly → ggsave("output/figures/05_fig_rates_a.pdf", p, width = 8, height = 5)  (or .svg)
└─ Several pages      → ggsave("output/figures/05_fig_rates_a_all.pdf", list(p1, p2, p3))
File names start with the script's name and letter (here `05_fig_rates_a.R`).
Avoid JPEG for charts: it blurs lines and text.
```

## Quick Reference

### Basic pattern

```r
p <- ggplot(df, aes(x = col_x, y = col_y)) +
  geom_point() +
  labs(title = "Title", x = "X label (units)", y = "Y label (units)") +
  theme_minimal()

ggsave("output/figures/05_fig_rates_a.png", p, width = 8, height = 5, dpi = 300, bg = "white")
```

### Common geoms

| Geom | Use |
|------|-----|
| `geom_point()` | Scatter plots |
| `geom_line()` | Lines over time |
| `geom_bar()` | Bars from row counts |
| `geom_col()` | Bars from values |
| `geom_histogram()` / `geom_density()` | Distributions |
| `geom_boxplot()` / `geom_violin()` | Distributions by group |
| `geom_smooth()` | Trend lines |
| `geom_pointrange()` / `geom_errorbar()` | Estimates with intervals |
| `geom_text()` / `geom_label()` | Labels on the data |
| `geom_tile()` | Heatmaps |

### Common aesthetics

| Aesthetic | Controls | Note |
|-----------|----------|------|
| `x`, `y` | Position | Put long category names on `y` |
| `color` | Point and line color | Pair with `shape` or `linetype` |
| `fill` | Area fill | Bars, areas, tiles |
| `size` | Point and text size | Not for lines in 4.0 |
| `linewidth` | Line width | Lines and borders |
| `shape` | Point shape | 3-4 shapes at most |
| `linetype` | Line pattern | Redundant encoding for lines |
| `alpha` | Transparency | Overplotting |
| `group` | Which points connect | `group = 1` for one line |

### Mistakes to catch in review

- `aes(color = "blue")` maps a constant and makes a legend; a fixed color goes
  outside `aes()`: `geom_point(color = "blue")`.
- `geom_bar(aes(y = value))` errors or miscounts; precomputed values need `geom_col()`.
- `scale_y_continuous(limits = ...)` drops data before statistics are computed;
  zoom with `coord_cartesian()` instead.
- `label_percent()` on data already in percent shows 4500%; use `scale = 1`.
- Categories in alphabetical order; reorder with `forcats::fct_reorder()`.
- "Removed N rows containing missing values": check how many and why before
  silencing it with `na.rm = TRUE`.

`references/gotchas.md` has the full list with fixes.

## Naming What You Relied On

When figures in a deliverable come from ggplot2, name it in the software note
(`citation("ggplot2")` prints the reference for the installed version). Name the
method paper or package you relied on, and say whether you opened it in this
conversation (`CLAUDE.md`, "Say what you actually checked"). A chart's own source
note follows the same rule. Cite only a source that was opened in this
conversation or that the user provided, and mark any other "unverified: check
before citing".

> Wickham, H. (2016). *ggplot2: Elegant Graphics for Data Analysis* (2nd ed.).
> Springer-Verlag New York. https://ggplot2.tidyverse.org

## About this skill
- Source: ported from DAAF (Data Analyst Augmentation Framework) `ggplot2` skill, commit 99ac264 (2026-11-03); adapted for Claude Code (the Claude Desktop app's Code tab); ported from daaf-copilot-lite. The rounding and accessibility guidance draws on DAAF's `data-scientist` visualization standards and `science-communication` accessibility guidance.
- Last updated: 2026-12-03. Written against: ggplot2 4.0.2 (R 4.5.3); extension package versions were not stated in the source.
- Owner: <team to assign>. Boundaries: `tidyverse` to prepare the plotted data; `data-scientist` to choose the chart type and analysis; `science-communication` for audience, framing and alt-text wording; `r-stats` for the models behind plotted estimates (each if installed).
- Content beyond this skill is general model knowledge. Say so, and offer to check against the installed version's documentation.
