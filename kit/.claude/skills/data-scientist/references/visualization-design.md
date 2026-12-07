# Visualization Design

How to *think* about charts and display tables: choosing the chart, keeping scales honest, rounding
numbers once and only for display, and making figures readable by everyone. This guide is
tool-neutral. Settle the design here first, then write the code: SAS PROC SGPLOT or SGPANEL, the
`ggplot2` skill for R (if installed), or matplotlib in Python. Figures are produced by saved scripts
and written to `output/figures/`; tables to `output/tables/`.

## Contents

- [Exploratory or explanatory?](#exploratory-or-explanatory)
- [One chart, one message](#one-chart-one-message)
- [How accurately people read encodings](#how-accurately-people-read-encodings)
- [Choosing the chart](#choosing-the-chart)
- [Honest scales](#honest-scales)
- [Rounding: round once, at display time](#rounding-round-once-at-display-time)
- [Labels, titles and captions](#labels-titles-and-captions)
- [Accessibility](#accessibility)
- [Export](#export)
- [Integrity checklist](#integrity-checklist)
- [Sources](#sources)

## Exploratory or explanatory?

| | Exploratory | Explanatory |
|-|-------------|-------------|
| Audience | The analyst | Decision makers, readers |
| Purpose | Find patterns; check data | Communicate one finding |
| Title | Descriptive ("Enrollment by region, 2019–2025") | Declarative ("Rural enrollment fell fastest after 2022") |
| Color | Functional; all series visible | Gray for context, one highlight color for the point |
| Annotation | Minimal | Strategic: one or two notes that explain the point |

Explore thoroughly first; move to explanatory charts only when you know what the story is.

## One chart, one message

Each explanatory chart should make one point you can state in a sentence. If it needs two messages,
make two charts. Warning signs: a dual-axis chart, more than about five colored series with a large
legend, or a chart that needs a paragraph to decode.

## How accurately people read encodings

Cleveland and McGill (1984) ranked how accurately people judge quantities from different visual
encodings. From most to least accurate: **position on a common scale** (dot plots, scatter plots,
aligned bars); position on separate but identical scales (small multiples); length, slope and angle;
area; volume and curvature; shading and color saturation. Color hue is for telling categories apart,
not for showing amounts.

Practical consequences: bars beat pies; dot plots and scatter plots are strong; bubble sizes are read
imprecisely; heatmaps show where values are high or low, not exact values.

## Choosing the chart

Start from the relationship you want to show.

| Relationship | Good choices | Key rule |
|--------------|--------------|----------|
| Comparison across categories | Horizontal bar (sorted), dot plot, grouped bar (2–3 subgroups) | Sort by value, not alphabetically; bars start at zero |
| Change between two points in time | Slope chart, dot plot with arrows | Show both endpoints |
| Trend over time | Line chart (1–5 series), small multiples (more series) | Lines imply continuity; use bars for independent periods |
| Distribution | Histogram, box plot, violin or strip plot, cumulative distribution | Try several bin widths; box plots hide bimodality |
| Relationship between two numbers | Scatter plot; binned or hexbin plot for large N | Add a fitted line only if it helps the message |
| Part of a whole | Stacked bar, 100% stacked bar | Only the bottom segment and the total read easily |
| Ranking | Sorted horizontal bar, lollipop | Let the sort do the work |
| Estimates with uncertainty | Dot (or point) with confidence-interval whiskers | Show the interval, not just the point |
| Map of rates | Choropleth of rates, never raw counts | Rates need denominators; small areas are noisy |

**Small multiples.** With more than about five series, give each its own small panel with **the same
axes** in every panel, ordered meaningfully (by value, not alphabetically), and labeled directly.

**Avoid:**

- pie charts with more than three or four slices
- dual axes: the scales create correlations that are not there, so use two panels or index both series
  to a common base
- 3D effects
- rainbow color scales (perceptually uneven and hard for colorblind readers)
- spaghetti charts of many lines

## Honest scales

- **Bars start at zero.** A bar encodes length; a truncated axis exaggerates differences. If zero
  squeezes the variation out, switch to a dot plot, which may use a non-zero baseline if it is labeled.
- **Same scale across panels** that are meant to be compared. If a panel needs its own scale, say so in
  the panel label.
- **Rates, not counts,** when the groups or places differ in size.
- **Show uncertainty** where it matters: confidence intervals on estimates, and N for each group.
- **Show the full context.** Do not choose a start date that manufactures a trend; if the series is
  cut, say why.
- **Area encodings proportional to value** (scale bubbles by area, not radius).
- **Note suppressed or missing values** rather than silently dropping them, so a gap is not read as
  zero.

## Rounding: round once, at display time

Rounding is a display decision, not a data operation. Errors from rounding too early are silent and
compound through every later step.

1. **Keep full precision in data and calculations.** Files in `data/processed/` and every intermediate
   result keep their full precision. Do not round in a transformation step.
2. **Compute from unrounded values.** Percentages come from unrounded counts; differences and ratios
   from unrounded estimates; totals from unrounded components. Rounding two estimates and then
   subtracting can report a gap that does not exist.
3. **Round once, in the step that produces the display table or chart label.** In SAS, use a display
   format (`format rate percent8.1;`) in the reporting step, which changes only how the value prints.
   Avoid `round()` in a DATA step that writes data others will use. In R and Python, round inside the
   table- or label-formatting step, not in the analysis data frame.
4. **Choose precision to match the uncertainty.** A rate from a sample of 300 does not have a meaningful
   second decimal. As defaults: whole numbers for counts, one decimal for percentages, and two
   significant figures or two decimals for coefficients and standard errors, adjusted to the
   precision the data supports. Use the same number of decimals within a column.
5. **Expect rounded parts not to add up.** Rounded shares may sum to 99.9% or 100.1%. Do not adjust
   individual values to force the total; add a table note ("Percentages may not sum to 100 because of
   rounding").
6. **Beware display rounding hiding real values.** Excel cell formats and SAS formats show rounded
   numbers while storing full values; a reviewer comparing tables should compare stored values, or
   both at the same display precision.
7. **Suppress small cells** according to the disclosure rules in Team settings (`CLAUDE.md`), and say
   in the notes that values were suppressed.
8. **Tools round exact halves differently.** R `round()`, Python `round()` and pandas/NumPy round an
   exact half to the even digit (2.5 becomes 2). SAS `ROUND` rounds it away from zero (2.5 becomes 3;
   SAS's `ROUNDE` rounds to even like R). Stata's `round()` rounds an exact half up to the larger value
   (`round(4.5)` is 5 but `round(-4.5)` is -4). Microsoft's documentation does not state Excel's rule
   for exact halves, so check `=ROUND(2.5, 0)` and `=ROUND(-2.5, 0)` in your Excel before relying on it.
   In R, Python and Stata, binary storage also makes some "halves" slightly low, so 0.15 may round to
   0.1; SAS `ROUND` corrects for this ("fuzzing") and gives 0.2, so the tools can also disagree on such
   values. When output must match another tool's table to the last digit, use that tool's rule, say which in the
   script header, and compare with a tolerance of half a unit in the last digit shown. An R helper that
   rounds away from zero is in the `ggplot2` skill (if installed).

## Labels, titles and captions

- **Direct labels beat legends.** Label lines at their right ends and bars at their tips. Use a legend
  only when direct labels would clutter, and then place it near the data.
- **Titles:** descriptive for exploratory and technical work; declarative (the finding) for briefs and
  presentations. Subtitles carry the scope: population, period, N.
- **Axis labels include units** ("Dollars per month", "Percent of eligible households"). If tick labels
  need rotating, turn the chart into a horizontal bar chart instead.
- **Annotations:** one or two per chart (a reference line labeled "State average: 42%", a policy
  date). Each must earn its place.
- **Source notes** on every figure, in smaller text at the bottom: data source, years, sample
  restrictions, and the rounding or suppression note if one applies.
- **Captions** make the figure self-contained: what is shown, units, period, coverage, N. Refer to
  figures by number ("Figure 3"), never by position ("the chart below").
- **Consistency across a report:** the same color means the same thing in every figure; one font family;
  one size and resolution; source notes in the same place.

## Accessibility

- **Never rely on color alone.** Pair color with a second cue: direct labels, line style (solid,
  dashed), marker shape, or separate panels. Red-green color vision deficiency affects roughly 8% of
  men of European ancestry.
- **Avoid red against green** and any pair of colors that differ only in hue at similar lightness.
- **Use colorblind-safe palettes:** viridis or cividis for sequential data; a diverging palette with a
  neutral midpoint for data above and below a reference; at most about five categorical colors.
- **Grayscale test:** convert the chart to grayscale; if information disappears, add redundant cues or
  vary lightness.
- **Readable text:** nothing smaller than about 7 point in print or 9 pixels on screen; good contrast
  between text and background.
- **Alternative text:** when a figure goes into a document or slide, write one or two sentences of alt
  text stating the finding, not just the chart type.
- **Tables as well as charts:** for readers using screen readers, and for anyone who needs exact values,
  provide the numbers behind a key chart in a table (in `output/tables/`).

## Export

| Use | Format | Notes |
|-----|--------|-------|
| Screen, email, web | PNG, about 150 dpi | |
| Reports and print | PNG at 300 dpi, or PDF | 300 dpi is a common minimum |
| Scalable or editable | SVG or PDF | Vector formats stay sharp at any size |

Never use JPEG for charts: compression blurs lines and text. Write figures to `output/figures/` with a
name that ties them to the script that made them (see the `coding-standards` skill, if installed).

## Integrity checklist

Before a figure or display table is final:

- [ ] Bars start at zero; panels meant for comparison share a scale
- [ ] No dual axes implying a relationship
- [ ] Rates rather than counts where group sizes differ
- [ ] Uncertainty shown where it matters; N disclosed for every group
- [ ] Numbers rounded once, at display, from full-precision values; rounding note where totals do not add
- [ ] Suppressed or missing values noted, not silently dropped
- [ ] Axis labels with units; source note present
- [ ] The message is stated in the title or obvious at a glance
- [ ] Color is not the only cue; the chart survives the grayscale test
- [ ] Someone has opened the saved image file and looked at it; checks in code cannot judge layout,
      overlapping labels or readability

## Sources

- Cleveland, W. S., & McGill, R. (1984). Graphical perception: theory, experimentation, and
  application to the development of graphical methods. *Journal of the American Statistical
  Association*, 79(387), 531–554.
- Knaflic, C. N. (2015). *Storytelling with Data*. Wiley.
- Schwabish, J. (2021). *Better Data Visualizations*. Columbia University Press.
- Tufte, E. R. (2001). *The Visual Display of Quantitative Information* (2nd ed.). Graphics Press.
- Wilke, C. O. (2019). *Fundamentals of Data Visualization*. O'Reilly. https://clauswilke.com/dataviz/
- Financial Times Visual Vocabulary: https://ft-interactive.github.io/visual-vocabulary/
