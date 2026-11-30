# Accessible Charts and Honest Numbers

How to make a ggplot2 chart that every reader can decode and whose numbers match
the analysis exactly. The principles come from DAAF's visualization and
accessibility standards; the code shows how to apply them in ggplot2 4.0.

Read this before producing any chart that leaves the project folder: a report
figure, a slide, or a chart pasted into a workbook.

---

## Contents

1. [Numbers on Charts: Round Once, at the End](#1-numbers-on-charts-round-once-at-the-end)
2. [Color That Survives Color-Vision Deficiency and Grayscale](#2-color-that-survives-color-vision-deficiency-and-grayscale)
3. [Never Rely on Color Alone](#3-never-rely-on-color-alone)
4. [Labels, Titles, Legends, and Axes](#4-labels-titles-legends-and-axes)
5. [Text Size and Contrast](#5-text-size-and-contrast)
6. [Text Alternatives and the Data Behind the Chart](#6-text-alternatives-and-the-data-behind-the-chart)
7. [Pre-Release Checklist](#7-pre-release-checklist)

---

## 1. Numbers on Charts: Round Once, at the End

A chart label is a claim. If it was computed from numbers that were already
rounded, or rounded twice, it can disagree with the table it came from by one in
the last digit, and a careful reviewer will (rightly) stop trusting the rest.
This is one of the most common errors in AI-written chart code, so treat these
rules as non-negotiable.

### The rules

1. **Keep full precision through every calculation.** Shares, differences, ratios,
   growth rates and totals are computed from unrounded values. Never compute a
   percentage from rounded counts, or a difference from two rounded rates.
2. **Round exactly once, for display.** Axis labels are rounded by the `scales`
   labeller (`accuracy =`); text labels are rounded in one label column created
   right before plotting. The data column stays unrounded.
3. **Never round an already-rounded number.** 2.449 rounds to 2.4 at one decimal.
   Rounded first to 2.45 and then to one decimal, it becomes 2.5. That is double
   rounding, and it is how a chart ends up disagreeing with its table.
4. **Use one precision per chart and per table column** (a common default: 0
   decimals for counts, 1 for percentages, 2 for standard deviations). Set
   `accuracy` explicitly; the labeller's automatic choice can differ between
   charts in the same report.
5. **Let rounded percentages not sum to 100.** If 33.3 + 33.3 + 33.3 shows 99.9,
   say so in the caption ("Percentages may not sum to 100 because of rounding").
   Never nudge a value to force the total.
6. **One source for chart and table.** The labels on the chart and the numbers in
   `output/tables/` come from the same unrounded data frame through the same
   rounding call. Print the label table from the script so the run's output shows
   exactly what the chart displays.
7. **Proportion or percent?** `label_percent()` expects proportions (0.45 shows as
   45%). If the column already holds percentages (45), use
   `label_percent(scale = 1)`, or the chart will read 4500%.

### Right and wrong, side by side

```r
library(dplyr)
library(ggplot2)
library(forcats)
library(scales)

# RIGHT: compute at full precision, round once into a label column
plot_data <- df |>
  count(region, wt = students, name = "students") |>
  mutate(
    share = students / sum(students),                      # unrounded
    share_label = label_percent(accuracy = 0.1)(share)     # rounded once, display only
  )
stopifnot(abs(sum(plot_data$share) - 1) < 1e-9)           # shares are exact before rounding
print(plot_data)                                          # what the chart will show

# WRONG: rounding the data early, then computing from it
# plot_data <- plot_data |> mutate(share = round(share, 3))
# gap_pp <- (plot_data$share[1] - plot_data$share[2]) * 100   # difference of rounded values

# WRONG: rounding a rounded number
# mutate(label = round(round(share * 100, 1)))                 # double rounding
```

### When numbers must match SAS, Stata or Excel exactly

R's `round()` follows the IEC 60559 rule for an exact half: it goes to the even
digit, so `round(2.5)` is 2 and `round(0.5)` is 0. Many decimals cannot be
stored exactly in binary, and R rounds the stored value, so `round(0.15, 1)` may
give 0.1 (R's own help says it "could be either 0.1 or 0.2").

The other tools differ:

- **SAS.** `ROUND` rounds an exact half away from zero (2.5 becomes 3) and
  adjusts ("fuzzes") values near a half to agree with decimal arithmetic, so
  0.15 gives 0.2 in SAS where R may give 0.1.
- **Stata.** `round()` rounds an exact half up to the larger value (`round(4.5)`
  is 5 but `round(-4.5)` is -4), and like R it rounds the stored binary value.
- **Excel.** Microsoft's documentation does not state Excel's rule for exact
  halves. Check `=ROUND(2.5, 0)` and `=ROUND(-2.5, 0)` in the team's Excel
  before assuming it matches SAS.

Inside R, the `scales` labellers (`label_number()`, `label_percent()`) round with
R's `round()`. `sprintf()` and `format()` round through the platform's C library
rather than with `round()`'s algorithm (R's `?round` notes the two can differ),
and neither is documented to round halves away from zero; check a few exact
halves on your own laptop before relying on them to match SAS or Excel.

Usually this changes nothing visible. When a chart or table must reproduce a SAS
table (or an Excel table whose rule you have checked) to the last digit, round
with an explicit half-away-from-zero rule and say in the script header which rule
you used:

```r
# Rounds an exact half away from zero, like SAS ROUND.
# The tiny fuzz term handles values such as 1.005 that binary storage holds
# slightly low. Unlike SAS's relative fuzz it is a fixed amount, so a value a
# hair (about 1.5e-8 of the last digit) below a half also rounds up; that does
# not matter for display tables. Spot-check a few values against the SAS output.
round_half_away <- function(x, digits = 0) {
  m <- 10^digits
  sign(x) * floor(abs(x) * m + 0.5 + sqrt(.Machine$double.eps)) / m
}
round_half_away(c(2.5, -2.5, 1.005), c(0, 0, 2))   # 3, -3, 1.01
```

This helper is general knowledge rather than tested library code: compare its
output with the other tool on a handful of real values before relying on it.

---

## 2. Color That Survives Color-Vision Deficiency and Grayscale

Red-green color-vision deficiency affects about 8% of men and 0.4% of women of
European ancestry (Birch 2012). In a room of 50 such readers, half of them men,
expect about two who cannot separate a red-green scheme. Choose palettes that
work for them and in a grayscale printout.

### Which palette

```
What kind of data are you coloring?
├─ Ordered, low → high (income, rates)        → sequential: viridis or cividis
├─ Ordered around a meaningful center (+/-)  → diverging: BrBG or RdBu
├─ Unordered categories (regions, programs)  → qualitative: Okabe-Ito (≤ 8 groups)
└─ Only one thing matters                    → gray for everything + one accent color
```

| Use | ggplot2 code |
|-----|--------------|
| Sequential, continuous | `scale_fill_viridis_c()`, or `option = "cividis"` (avoids red-green entirely) |
| Sequential, binned | `scale_fill_viridis_b()` |
| Diverging, continuous | `scale_fill_distiller(palette = "BrBG", direction = 1)` or `scale_fill_gradient2(low = "#B2182B", mid = "white", high = "#2166AC", midpoint = 0)` |
| Diverging, discrete | `scale_fill_brewer(palette = "BrBG")` or `"RdBu"` |
| Categorical, ≤ 8 groups | `scale_color_manual(values = okabe_ito)` (below) |
| Categorical, 2-3 groups | `scale_color_brewer(palette = "Dark2")` is also fine |
| Highlight | gray for the rest, one saturated color for the focus (example in section 4) |

The Okabe-Ito palette, designed for color-vision deficiency (orange, sky blue,
bluish green, yellow, blue, vermilion, reddish purple, black):

```r
okabe_ito <- c("#E69F00", "#56B4E9", "#009E73", "#F0E442",
               "#0072B2", "#D55E00", "#CC79A7", "#000000")
# Base R 4.0+ also has it: palette.colors(palette = "Okabe-Ito")
# (that version puts black first and adds a gray)

ggplot(df, aes(x = year, y = rate, color = program)) +
  geom_line(linewidth = 1) +
  scale_color_manual(values = okabe_ito)
```

The yellow (`#F0E442`) is hard to see on a white background; skip it for thin
lines and small points (`values = okabe_ito[-4]`).

### Color restraint

- **Five to seven categories at most** (a rule of thumb). Beyond that, lump small
  groups into "Other" (`forcats::fct_lump_n()`), facet, or label directly.
- **Gray is the default.** Color only what carries information or needs attention.
- **No rainbow or jet scales**, including viridis's `option = "turbo"` and
  `scale_*_gradientn(colors = rainbow(n))`: they are perceptually uneven (bright
  bands read as false peaks), hostile to color-vision deficiency, and lose their
  order in grayscale.
- **Muted fills, vivid accents.** Desaturated colors for large areas (bars,
  maps); saturated colors for small marks that must stand out.

### Checking a palette

The simplest test is a grayscale printout: if information disappears, the design
leans on hue alone. If the `colorspace` package is installed, a script can show a
palette as people with color-vision deficiency see it:

```r
library(colorspace)
swatchplot(
  "Original"  = okabe_ito,
  "Deutan"    = deutan(okabe_ito),
  "Grayscale" = desaturate(okabe_ito)
)
```

---

## 3. Never Rely on Color Alone

Pair every color difference with at least one other channel, so the chart still
works in grayscale and for color-vision deficiency:

| Chart | Add |
|-------|-----|
| Scatter | `shape` (3-4 shapes at most) |
| Line | `linetype`, point markers, and end-of-line labels |
| Bar | direct value or category labels; facets instead of stacked colors |
| Any | small multiples (`facet_wrap()`) instead of overlaid colored series |

```r
ggplot(df, aes(x = year, y = rate,
               color = program, linetype = program, shape = program)) +
  geom_line(linewidth = 0.9) +
  geom_point(size = 2.5) +
  scale_color_manual(values = okabe_ito[-4]) +
  labs(color = "Program", linetype = "Program", shape = "Program")  # one merged legend
```

Giving the color, linetype and shape scales the same title merges their legends
into one.

---

## 4. Labels, Titles, Legends, and Axes

### Prefer direct labels to legends

A legend sends the reader back and forth between the data and the key. Label the
data instead when there are few series.

```r
library(dplyr)
library(ggplot2)

ends <- df |> filter(year == max(year))     # last point of each line

ggplot(df, aes(x = year, y = rate, color = program)) +
  geom_line(linewidth = 1) +
  geom_text(data = ends, aes(label = program), hjust = 0, nudge_x = 0.3,
            show.legend = FALSE) +
  scale_color_manual(values = okabe_ito[-4]) +
  scale_x_continuous(expand = expansion(mult = c(0.02, 0.2))) +   # room for labels
  theme_minimal(base_size = 13) +
  theme(legend.position = "none")
```

For crowded points, `ggrepel::geom_text_repel()` (see `extensions.md`) keeps
labels from overlapping; set `seed =` so the layout is reproducible.

| Situation | Recommendation |
|-----------|----------------|
| Line chart, 2-4 series | Label line ends; no legend |
| Bar chart, few categories | Label bars with values or names |
| More than 5 categories | Consider facets before a legend |
| Legend needed | Inside the plot in an empty corner, or on top for 2-4 items; avoid the bottom |

### Highlight one thing

```r
df |>
  mutate(focus = if_else(region == "Northeast", "Northeast", "Other regions")) |>
  ggplot(aes(x = year, y = rate, group = region, color = focus)) +
  geom_line(linewidth = 0.9) +
  scale_color_manual(values = c("Northeast" = "#D55E00", "Other regions" = "grey75")) +
  theme(legend.position = "none")
```

### Titles, captions, and axes

```r
labs(
  title    = "Completion rates rose fastest in the Northeast",   # declarative: the finding
  subtitle = "Share of entrants completing within 6 years, 2015-2022",
  x = NULL,                                                      # years need no axis title
  y = "Completion rate",
  caption  = "Source: synthetic example data. N = 1,240 institutions."
)
```

- **Descriptive titles** ("Completion rate by region, 2015-2022") suit technical
  reports; **declarative titles** (the finding) suit briefs and slides.
- **Always give units** on axes, and a source note with N in the caption.
- **Abbreviate large numbers:** `scale_y_continuous(labels = label_number(scale_cut = cut_short_scale()))`
  shows 1.2K, 3.4M.
- **If you would rotate the tick labels, rotate the chart instead:** map the
  category to `y` for a horizontal bar chart.
- **Bars start at zero.** Do not set `limits` that cut off a bar's base; a
  non-zero baseline is acceptable on line and dot charts only if clearly labeled.
  Zoom with `coord_cartesian()`, which keeps all data in the statistics.
- **Annotations:** one or two per chart (reference lines, an event marker, one
  callout); each must earn its place.

---

## 5. Text Size and Contrast

- **Sans-serif text throughout.** Nothing smaller than about 7 pt in print.
- **Size for the export.** Text size is relative to the saved dimensions: use
  `base_size = 14` or more for figures 10+ inches wide, 10-12 for narrow ones or
  panels in a patchwork.
- **Contrast:** text needs at least 4.5:1 against its background (3:1 for large
  text), and marks that carry data need 3:1 against neighbors and background
  (WCAG 2.1, criteria 1.4.3 and 1.4.11). On white, `grey40` (#666666) or darker
  passes for text; `grey50` and lighter do not (grey40 is 5.7:1; grey50 is 4.0:1,
  enough only for large text). Light gridlines are fine because
  they carry no data.
- **Typical hierarchy:** title 14-18 pt bold, subtitle 11-14 pt, axis titles
  10-12 pt, tick labels and annotations 8-10 pt, source note 7-8 pt in dark gray.

```r
theme_minimal(base_size = 13) +
  theme(
    plot.title = element_text(face = "bold", size = rel(1.3)),
    plot.caption = element_text(color = "grey40", hjust = 0),   # source note bottom-left
    panel.grid.minor = element_blank(),
    panel.grid.major.x = element_blank()
  )
```

---

## 6. Text Alternatives and the Data Behind the Chart

- **Alt text states the finding, not just the chart type.** Not "Bar chart of
  completion rates" but "Bar chart: completion rates are 61% in the Northeast and
  48% in the South." In a document, the adjacent text can carry this.
- **Save the plotted data with the figure's name.** Every chart gets a CSV, in
  `output/tables/`, of exactly the rows it plots, with the unrounded values and the
  label column. Tables are
  readable by screen readers and let a reviewer check every number.

  ```r
  # in scripts/05_fig_region_shares_a.R: outputs start with the script's name
  readr::write_csv(plot_data, "output/tables/05_fig_region_shares_a_bars_data.csv")
  ggsave("output/figures/05_fig_region_shares_a_bars.png", p,
         width = 8, height = 5, dpi = 300, bg = "white")
  ```

- **Refer to elements by label or position, never by color alone**, in captions
  and prose: "the dashed line (Program B)", not "the red line".
- **Export:** PNG at 300 dpi for reports, 150 for slides; SVG or PDF when the
  figure must scale. Never JPEG: compression blurs lines and text.

---

## 7. Pre-Release Checklist

- [ ] Every number on the chart was rounded once, from unrounded data, with an explicit `accuracy`
- [ ] The label table printed by the script matches the table in `output/tables/`
- [ ] Rounding rule stated when the numbers must match SAS, Stata or Excel output
- [ ] Palette is colorblind-safe (viridis/cividis, BrBG/RdBu, Okabe-Ito, or gray + accent); no rainbow
- [ ] Color is paired with shape, line type, labels, or position
- [ ] The chart still reads in grayscale
- [ ] Direct labels where feasible; any legend is inside or on top
- [ ] Axis units present; bar charts start at zero
- [ ] Title, subtitle (what and when), and source note with N
- [ ] Text contrast at least 4.5:1 (captions `grey40` or darker on white)
- [ ] A CSV of the plotted data is saved with the same name in `output/tables/`, and alt text states the finding
- [ ] Saved as PNG (300 dpi) or a vector format, white background

---

## References

- Okabe, M. & Ito, K. (2002, modified 2008). *Color Universal Design (CUD): How to
  make figures and presentations that are friendly to Colorblind people.*
- Birch, J. (2012). "Worldwide prevalence of red-green color deficiency." *Journal
  of the Optical Society of America A* 29(3):313.
- Nuñez, J.R., Anderton, C.R., & Renslow, R.S. (2018). "Optimizing colormaps with
  consideration for color vision deficiency to enable accurate interpretation of
  scientific data." *PLOS ONE* 13(7):e0199239.
- W3C (2018). *Web Content Accessibility Guidelines (WCAG) 2.1*, success criteria
  1.4.1, 1.4.3, 1.4.11.
- Wilke, C. (2019). *Fundamentals of Data Visualization.* O'Reilly.
