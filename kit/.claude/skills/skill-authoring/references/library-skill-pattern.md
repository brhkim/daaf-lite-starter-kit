# Pattern: a library skill

A **library skill** carries the team's working knowledge of one tool: an R package (`survey`, `did`,
`data.table`), a Stata command (`csdid`, `reghdfe`), or a family of SAS procedures (the SURVEY procedures,
PROC GLIMMIX). Without one, Claude writes that tool's code from general knowledge, which is usually
close but can be wrong on exactly the details that change results: an argument name, a default, what a
newer version renamed. A library skill fixes those details for the versions the team actually runs, and
records the team's traps next to them.

Read this before Step 2 of `SKILL.md`. The general method (decide, collect, propose rules, draft, test)
still applies. This file adds what is specific to library skills.

## When a library skill earns its place

Write one when **most** of these are true:

- The team uses the tool often, across projects.
- Its defaults matter for the numbers (standard errors, weights, missing-value handling, which category is
  the reference).
- Versions differ across laptops, or the tool changed recently (renamed arguments, new defaults).
- The team often needs the same result from two tools (SAS and R, or Stata and R), and the two disagree
  unless options are set.

If the tool is used once, or its defaults never matter, general knowledge plus a check against the
documentation is enough.

## Before you write: pin the versions

A library skill is only true for particular versions. Find out which ones the team runs, with a saved
script run the way `coding-standards` shows (never an inline command):

- **R:** `packageVersion("survey")` for the version, and `args(survey::svydesign)` to print the actual
  arguments of a function the skill will describe.
- **SAS:** `%put &SYSVLONG4;` for the release, `proc product_status; run;` for the installed products and
  their versions, and `proc setinit; run;` for the licensed ones. A procedure that is installed but not
  licensed will not run.
- **Stata:** `about` shows the Stata version. `which <command>` shows where the command's file is and its
  lines beginning `*!`, which is where authors put the version line; that matters most for
  community-contributed commands from SSC.

Record the versions in the skill's footer ("Written against: R 4.5.3, survey 4.5"). Then check that the
version you are writing against really exists in the official channel (the package's CRAN page or archive,
the SAS release notes, the SSC listing). A version number taken from a blog or a development site may never
have been released.

## Sources

Use the tool's own documentation for every argument name, default and behavior:

- **R:** the CRAN reference manual or the package's official site, and its NEWS (changelog) for what
  changed between versions.
- **SAS:** documentation.sas.com for the release in use, and SAS notes on support.sas.com.
- **Stata:** the PDF manuals at stata.com/manuals. For SSC commands, the command's own help file.

Next to each rule, record where it came from: *the user said*, *documentation* (page or section, with the
date you read it), or *general knowledge* (unverified). Anything still marked general knowledge when the
skill is saved gets "(verify against your version)" in the text.

## The shape that works

Use the kit's own library skills as models: `fixest` for a hub with topic references, and `r-stats` for a
table that matches results across SAS, Stata and R. Open one before drafting.

`SKILL.md` (100 to 250 lines):

1. **What the tool is for here,** in one paragraph, and when to use a neighboring tool instead.
2. **A quick start:** one complete, short example in the team's style (header, file name, log), on data
   that exists: a built-in example data set or a team file the skill names.
3. **A decision tree:** which function, procedure or option for which task.
4. **The defaults that change results,** as a table (below). This is the most valuable section.
5. **Gotchas,** each next to the step where it bites.
6. **Matching another tool** (when the team needs it): a short table, each row checked on both sides.
7. **A table of reference files** with "read when…", and the "About this skill" footer.

`references/` holds the detail, one topic per file: function arguments, diagnostics, reporting, the
equivalents table if it is long.

### The defaults table

List each default that changes a number, what the team uses instead, and the source. Then write the team's
choice into every example, so code copied from the skill never relies on a default by accident (the kit's
`fixest` skill does this with "write `vcov` every time"). For example, from the documentation checked for this
kit:

| Setting | Default | Team choice | Why | Source |
|---|---|---|---|---|
| R `t.test()` variances | Unequal (Welch) | `var.equal = TRUE` when matching Stata's `ttest` | Stata's `ttest` assumes equal variances unless told otherwise | R `?t.test`; Stata [R] ttest |
| R `chisq.test()` on a 2 × 2 table | Continuity correction on | `correct = FALSE` when matching Stata's `chi2` | Stata's and SAS's main chi-squared row have no correction | R `?chisq.test`; Stata [R] tabulate twoway |

### Matching another tool

Cross-tool tables are where general knowledge fails most often, because each side has its own defaults.
Check every cell against its own tool's documentation, not against the other column. Before the team relies
on a row, run both programs on one small shared data set and compare the numbers (coefficients first, then
standard errors, then the number of rows each used). Write in the skill which rows were compared that way and
which rest on documentation only.

## Checkpoint

> **Checkpoint — the defaults table.** Before drafting the rest, show the user the defaults table with
> its sources. The expert confirms each team choice. Rows from general knowledge are marked as such and
> either checked, changed or dropped.

## Gotchas when writing library skills

- **Version drift.** The skill describes one version, and the laptops run another. The footer's "Written
  against" line, and a version check at the start of the skill's workflow, make the mismatch visible.
- **Examples that cannot run.** An example that names columns its data set does not have, or reads a
  file with the wrong reader, teaches the wrong thing. Use data that exists, and show printed output only
  if it came from a real run (otherwise describe what to look for).
- **Removed packages.** R packages can be removed from CRAN. When a skill recommends one, say what to use
  if it cannot be installed.
- **"Verified" without a source.** Write "documented" with the source, or "observed on version X" with
  the date. A reader cannot tell what "verified" meant.
- **Installing to try something.** The skill tells Claude to check that a package is installed and stop
  if it is not. It never installs (`CLAUDE.md`).

## Keeping it current

After an upgrade of the tool, or once a year:

1. Rerun the version script and compare with the footer.
2. Read the changelog (R NEWS, SAS "What's New", Stata update notes or the SSC help) between the two
   versions, looking for "default", "deprecated", "removed" and "renamed".
3. Recheck every row of the defaults table and every argument name in the examples against the new
   documentation. For a larger skill, list each checkable claim with its file and line, give each a verdict
   (verified, wrong, partly right, or cannot be checked from documentation), and fix or soften accordingly.
   Claims that documentation cannot settle become short tests on a laptop.
4. Update the footer's date and versions.
