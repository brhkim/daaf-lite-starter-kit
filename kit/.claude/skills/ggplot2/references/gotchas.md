# Gotchas and Common Mistakes

> File names in the snippets below are placeholders that show the function. In a project script,
> save under the project's `output/` or `data/processed/` folders, with names that start with the
> script's name and letter (`03_merge_b_rates.csv`), as the `coding-standards` skill (if installed)
> describes.

## ggplot2 4.0.x Migration Guide

### linewidth vs size (Critical)

The `size` aesthetic for line-based geoms was deprecated in 3.4.0. In 4.0:

**For geom_line, geom_path, geom_step, geom_segment, geom_hline, geom_vline,
geom_abline, geom_smooth, geom_ribbon (outline):**
- `size` throws a deprecation warning
- Use `linewidth` instead

**For geom_bar, geom_col (border):**
- `size` is **ignored** -- the 3.x size-to-linewidth fallback was removed in 4.0
  (#4848); the border keeps its default width. Expect a warning such as
  `Ignoring unknown parameters: 'size'` (behaviour described for 4.0.2; check the
  warning on your version)
- Use `linewidth` for border width

**For geom_boxplot, geom_crossbar (border):**
- `size` still maps to line width in 4.0.2 (crossbar emits a lifecycle
  deprecation warning; boxplot converts silently; behaviour described for 4.0.2,
  so check the warning on your version) -- do not rely on this
- Use `linewidth` for border width

**For geom_point, geom_jitter, geom_count:**
- `size` remains correct for point size
- Do NOT use `linewidth` for points

**For element_line() and element_rect() in themes:**
- Use `linewidth`, not `size`

```r
# WRONG (4.0)
geom_line(size = 1)                    # Warning
geom_bar(size = 0.5)                   # Ignored (with a warning; wording varies by version)
element_line(size = 0.5)               # Deprecated

# CORRECT (4.0)
geom_line(linewidth = 1)
geom_bar(linewidth = 0.5)
element_line(linewidth = 0.5)
geom_point(size = 3)                   # size is correct for points
```

### Renamed Functions

| 4.0 Name (preferred) | Old Name (still works) | Type |
|----------------------|----------------------|------|
| `coord_transform()` | `coord_trans()` | Coord |
| `set_theme()` | `theme_set()` | Theme |
| `get_theme()` | `theme_get()` | Theme |
| `update_theme()` | `theme_update()` | Theme |
| `replace_theme()` | `theme_replace()` | Theme |
| `get_last_plot()` | `last_plot()` | Utility |
| `get_layer_data()` | `layer_data()` | Utility |
| `annotation_borders()` | `borders()` | Annotation |

### Deprecated Features

| Deprecated | Replacement |
|-----------|-------------|
| `geom_errorbarh()` | `geom_errorbar(orientation = "y")` |
| `geom_violin(draw_quantiles = ...)` | `geom_violin(quantiles = c(...), quantile.linetype = 1)` — in 4.0 quantiles are hidden unless `quantile.linetype` is set to a non-`0` value |
| `fatten` in boxplot/crossbar/pointrange | Use specific styling arguments |
| `facet_wrap(as.table = ...)` (superseded; NEWS: deprecated) | `facet_wrap(dir = ...)` two-letter codes |
| Pre-3.0 deprecated functions | Now throw errors (not just warnings) |

### New Dependencies

In 4.0, `mgcv` and `tibble` moved from Imports to Suggests upstream. `mgcv` ships
with R as a recommended package, so `geom_smooth(method = "gam")` normally works.
If it errors with a missing-package message, check what is installed
(`packageVersion("mgcv")` in a script) and tell the user; never install
packages yourself.

## Common Errors

### Literal vs Mapped Color

```r
# WRONG: maps the constant string "blue" as a category (default palette colour
# plus a legend), not the colour blue
aes(color = "blue")

# CORRECT: fixed color (outside aes)
geom_point(color = "blue")

# CORRECT: map to data column
aes(color = species)
```

### color vs fill

- **Points and lines**: use `color`
- **Bars, areas, polygons**: use `fill` (and optionally `color` for border)

```r
# Points -- color
geom_point(aes(color = group))

# Bars -- fill
geom_bar(aes(fill = group))

# Bars with both fill and border
geom_bar(aes(fill = group), color = "black", linewidth = 0.3)
```

### Missing Required Aesthetic

```
Error: geom_point requires the following missing aesthetics: x, y
```

Fix: ensure `aes()` provides all required aesthetics for the geom.

### Unexpected Grouping in geom_line

If `geom_line()` draws nothing, or separate pieces, instead of a connected line:

```r
# Problem: discrete x -- each x value is its own group, so no line is drawn
ggplot(df, aes(x = factor(year), y = value)) +
  geom_line()

# Fix: explicit group
ggplot(df, aes(x = factor(year), y = value, group = 1)) +
  geom_line(color = "steelblue")
```

The group aesthetic defaults to the interaction of all discrete variables in the
plot. When x is discrete, each x value becomes its own group; `group = 1` joins
them. (A constant string such as `color = "Series A"` is a single group, so it
does not break the line.)

### stat_count vs stat_identity

```r
# geom_bar() uses stat = "count" by default -- counts rows
ggplot(df, aes(x = category)) +
  geom_bar()

# geom_col() uses stat = "identity" -- uses y values directly
ggplot(df, aes(x = category, y = value)) +
  geom_col()

# Common error: providing y to geom_bar without stat = "identity"
# Fix: use geom_col() instead
```

### Factor Ordering for Categorical Axes

By default, categories appear in alphabetical order. Control order with:

```r
# Reorder by another variable (e.g., by mean value)
df$category <- reorder(df$category, df$value, FUN = mean)

# Or use forcats
library(forcats)
df$category <- fct_reorder(df$category, df$value)

# Manual order
df$category <- factor(df$category, levels = c("Low", "Medium", "High"))

# Reverse
df$category <- fct_rev(df$category)

# Reorder inside aes (quick)
aes(x = reorder(category, -value), y = value)
```

### coord_flip vs Orientation

Historically, horizontal bar charts required `coord_flip()`. In modern ggplot2,
use orientation directly:

```r
# Old approach (still works)
ggplot(df, aes(x = category, y = value)) +
  geom_col() +
  coord_flip()

# Modern approach (preferred in 4.0)
ggplot(df, aes(y = category, x = value)) +
  geom_col()
```

Mapping the categorical variable to `y` instead of `x` produces a horizontal
chart without `coord_flip()`.

### Overlapping Axis Labels

```r
# Rotate labels
theme(axis.text.x = element_text(angle = 45, hjust = 1))

# Or wrap with scales package
scale_x_discrete(labels = scales::label_wrap(15))

# Or use coord_flip / horizontal orientation for many categories
```

### Warning: Removed N rows containing non-finite values

This means your data contains `NA`, `Inf`, or `-Inf` in the plotted columns:

```r
# Check
sum(!is.finite(df$value))

# Filter before plotting
df_clean <- df[is.finite(df$value), ]

# Or suppress the warning if NAs are expected
ggplot(df, aes(x, y)) +
  geom_point(na.rm = TRUE)
```

### geom_bar() with a y value

`geom_bar()` counts rows (`stat_count()`); with x and y both mapped, it stops
with an error (exact wording varies). Use `geom_col()` for bar heights that are
already in the data:

```r
# WRONG: geom_bar counts rows, so a y value does not fit stat = "count"
geom_bar(aes(y = value))

# RIGHT: use geom_col for pre-computed values
geom_col(aes(y = value))
```

## Saving Tips

### Resolution and Dimensions

```r
# Screen display (presentations)
ggsave("plot.png", p, width = 10, height = 8, dpi = 150)

# Print quality (papers, reports)
ggsave("plot.png", p, width = 10, height = 8, dpi = 300)

# High-res (posters, large prints)
ggsave("plot.png", p, width = 10, height = 8, dpi = 600)

# Vector (scales perfectly, larger file)
ggsave("plot.pdf", p, width = 10, height = 8)
```

### Text Sizing

When using `ggsave()`, text size appears relative to the output dimensions.
A `base_size = 12` looks different at `width = 5` vs `width = 15`:

- For wide plots (10+ inches): use `base_size = 14` or higher
- For narrow plots (< 6 inches): use `base_size = 10-12`
- For multi-panel (patchwork): use `base_size = 10-12` since panels are smaller

### Background Color

```r
# White background (set it explicitly; the default comes from the theme)
ggsave("plot.png", p, bg = "white")

# Transparent background
ggsave("plot.png", p, bg = "transparent")
```

### Multi-Page PDF (4.0 Feature)

```r
# Save multiple plots as pages
ggsave("all_plots.pdf", list(p1, p2, p3), width = 10, height = 8)
```

## Performance Tips

### Large Datasets

1. **Sample for exploration:**
   ```r
   ggplot(df[sample(nrow(df), 5000), ], aes(x, y)) + geom_point()
   ```

2. **Use `geom_bin_2d()` or `geom_hex()`** instead of `geom_point()` for
   millions of points.

3. **Use `geom_raster()`** instead of `geom_tile()` for regular grids (faster).

### Memory

For very large plots or many plots in a script:

```r
p <- ggplot(...) + geom_point()
ggsave("plot.png", p)
rm(p)
gc()  # Garbage collect if memory is tight
```
