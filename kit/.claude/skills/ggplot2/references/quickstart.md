# Quickstart

## Essential Setup

```r
library(ggplot2)
library(scales)  # label_comma(), label_percent(), etc.
```

## Basic Plot Anatomy

Every ggplot2 plot follows this pattern:

```r
ggplot(data, aes(x = column_x, y = column_y)) +  # Data + aesthetics
  geom_point()                                     # Geometry layer
```

### Key Components

| Component | Purpose |
|-----------|---------|
| `ggplot()` | Initialize plot with data |
| `aes()` | Map columns to visual properties |
| `geom_*()` | Define how to represent data |
| `+` | Add layers/components |

## Minimal Example

```r
library(ggplot2)

ggplot(mtcars, aes(x = wt, y = mpg)) +
  geom_point()
```

## Column References: Bare Names

R uses **bare column names** (unquoted) in `aes()`, not strings:

```r
aes(x = wt, y = mpg, color = factor(cyl))
```

Strings are never needed for column references in ggplot2 `aes()`. When a column
name is held in a variable, use `.data[[col_name]]` inside `aes()`.

## Adding Layers

Layers are added with `+`. Put the `+` at the end of each line, not the start of
the next, or R will treat the next line as a new statement:

```r
ggplot(mtcars, aes(x = wt, y = mpg)) +
  geom_point() +
  geom_smooth(method = "lm") +
  theme_minimal()
```

## Assigning to Variables

```r
p <- ggplot(mtcars, aes(x = wt, y = mpg)) +
  geom_point() +
  theme_minimal()

# Print to display
print(p)
```

## Saving Plots with ggsave()

The short snippets below show the function. In a project script, save under
`output/figures/` with names that start with the script's name and letter, as in
"Saving From a Project Script" below.

```r
p <- ggplot(mtcars, aes(x = wt, y = mpg)) +
  geom_point()

# Basic save
ggsave("plot.png", p)

# With dimensions and resolution
ggsave("plot.png", p, width = 10, height = 8, dpi = 300)

# Different formats
ggsave("plot.pdf", p, width = 10, height = 8)
ggsave("plot.svg", p, width = 10, height = 8)
```

### ggsave() Parameters

| Parameter | Description | Default |
|-----------|-------------|---------|
| `filename` | Output path (format from extension) | Required |
| `plot` | Plot object | Last plot |
| `width` | Width in inches (or `units`) | Size of the current graphics device (7 × 7 in for R's default PDF device in a script) |
| `height` | Height in inches (or `units`) | As `width` |
| `dpi` | Resolution | 300 |
| `units` | "in", "cm", "mm", "px" | "in" |
| `bg` | Background color | The theme's `plot.background` fill (white for most built-in themes; transparent for `theme_void()`) |
| `scale` | Scaling factor | 1 |

### Saving From a Project Script

Save to the project's `output/figures/` folder, with paths relative to the project
folder (the script is run from there). Name the figure after the script that makes
it, letter included, and save the plotted data under the same name in
`output/tables/`. In a script saved as `scripts/05_fig_enrollment_a.R`:

```r
# --- Config ---
library(ggplot2)
library(readr)

# --- Transform / Analyze ---
p <- ggplot(df, aes(x = year, y = enrollment)) +
  geom_line() +
  theme_minimal()

# --- Save ---
write_csv(df, "output/tables/05_fig_enrollment_a_trend_data.csv")
ggsave("output/figures/05_fig_enrollment_a_trend.png",
       p, width = 10, height = 8, dpi = 300, bg = "white")
cat("Saved: output/figures/05_fig_enrollment_a_trend.png and its data table\n")
```

### Multi-Page PDFs (4.0+ feature)

```r
plots <- list(p1, p2, p3)
ggsave("multi_page.pdf", plots, width = 10, height = 8)
```

## Built-in Datasets

```r
# Available without loading extra packages
mtcars      # Motor Trend car data
iris        # Fisher's iris data
diamonds    # From ggplot2 package
mpg         # Fuel economy data (ggplot2)
economics   # US economic time series (ggplot2)
```

## Data Requirements

ggplot2 works with:
- **data.frame** (base R)
- **tibble** (tidyverse)
- **data.table** (automatically converted)

Arrow tables and other formats should be converted to data.frame first.

## Quick Examples

### Scatter with Color

```r
ggplot(mtcars, aes(x = wt, y = mpg, color = factor(cyl))) +
  geom_point(size = 3) +
  labs(color = "Cylinders")
```

### Line Plot

```r
ggplot(economics, aes(x = date, y = unemploy)) +
  geom_line()
```

### Bar Chart

```r
ggplot(mtcars, aes(x = factor(cyl))) +
  geom_bar()
```

### Histogram

```r
ggplot(diamonds, aes(x = price)) +
  geom_histogram(bins = 30)
```

### Scatter with Trend Line

```r
ggplot(mtcars, aes(x = wt, y = mpg)) +
  geom_point() +
  geom_smooth(method = "lm", se = TRUE)
```

### Complete Publication Example

```r
p <- ggplot(mtcars, aes(x = wt, y = mpg, color = factor(cyl), shape = factor(cyl))) +
  geom_point(size = 3) +
  geom_smooth(method = "lm", se = FALSE) +
  scale_color_brewer(palette = "Dark2") +   # colorblind-safe at 3 groups
  labs(
    title = "Fuel Efficiency vs Weight",
    x = "Weight (1000 lbs)",
    y = "Miles per Gallon",
    color = "Cylinders",
    shape = "Cylinders"   # same title merges the two legends
  ) +
  theme_minimal() +
  theme(
    plot.title = element_text(size = 16, face = "bold"),
    legend.position = "top"
  )

ggsave("output/figures/mpg_vs_wt.png", p, width = 10, height = 8, dpi = 300)
```

## Next Steps

- [Geoms](./geoms.md) -- chart types
- [Scales](./scales.md) -- axis and color control
- [Facets](./facets.md) -- multi-panel layouts
- [Themes](./themes.md) -- styling and polish
- [Extensions](./extensions.md) -- patchwork, ggrepel, ggridges, ggdist
- [Accessible charts and rounding](./accessible-charts.md) -- palettes, labels, numbers on charts
