# Pattern: a method skill

A **method skill** carries the team's working knowledge of one analytical method or research design: modern
difference-in-differences with staggered adoption, regression discontinuity, complex survey estimation,
multiple imputation, multilevel models, measurement models, or coding open-ended text. A close cousin, the
**domain-context skill**, carries what an analyst must know about a field to read its data correctly: how a
graduation rate is defined and why the definition changed, or how a policy's eligibility rules shape a poverty
measure.

Without one, Claude advises from general knowledge, which is usually plausible and sometimes out of date in
exactly the way that matters. The literature on a method moves. For example, two-way fixed effects with
staggered treatment was standard practice until a run of papers from 2018 to 2021 showed how it can mislead.
And general knowledge rarely says which assumptions the team's data can and cannot support. A method skill
records the team's chosen approach, the assumptions it rests on, how to check them, and what must be
reported, with a source for each.

Read this before Step 2 of `SKILL.md`. The general method (decide, collect, propose rules, draft, test)
still applies. This file adds what is specific to method skills. The `data-scientist` skill (if installed)
decides which method fits a question and names the methods it does not cover. A method skill picks up where
it stops.

## When a method skill earns its place

Write one when **most** of these are true:

- The team uses the method in more than one project, or a project that will run for months depends on it.
- `data-scientist` lists it under "Not covered here", or Claude has said "no skill covers this" about it.
- The method has assumptions that the data can violate quietly, or choices (estimator, weights, bandwidth,
  number of imputations) that change the answer.
- Reviewers, funders or journals in the team's field expect particular checks or reporting.

For a one-off use, general knowledge plus a specialist's review of the design is enough. Say so instead.

## Method skill, library skill, or both

Keep the method separate from the syntax:

- **The method skill** says what the method estimates, when it fits, its assumptions, how to check them,
  how to choose among variants, and what to report. It names no function arguments, so it serves every
  language the team uses.
- **A library skill** (`references/library-skill-pattern.md`) says how to run it in one tool: the package,
  its arguments and defaults, and the version.

The method skill points to the library skill for code ("for R syntax, load `fixest`"), and the library skill
points back for the design. A team that runs a method in Stata and R needs one method skill and, if it wants,
a library skill for each tool.

## Collect the inputs

1. **The expert's practice:** "Walk me through the last time you used this method. Which variant did you
   choose, and why? What did you check before trusting the estimate? What did a reviewer ask for?"
2. **The sources the expert trusts:** a textbook chapter, the methods papers that define the current
   approach, a practitioner's guide, the official documentation of the software, and the reporting standards
   the team answers to (a journal's guidelines, a funder's evidence standards, an agency's statistical
   standards). Ask for files or addresses, not memories.
3. **Past work:** a past project's code, methods section or review comments that used the method well (or
   badly).
4. **The gotchas:** "What do people get wrong with this method? Which result made you suspicious, and what
   was the cause?"

**Every source the skill cites must be one that was opened.** Integrity rule 7 in `CLAUDE.md` ("Say what you
actually checked") applies with extra force here, because a skill is reused for years. Open each paper or
page, check that it says what the skill claims, and record the date you checked. A reference you could not
open is marked "unverified: check before citing", or left out. Never add a citation from memory.

## The shape that works

`SKILL.md` (100 to 250 lines):

1. **What the method answers,** in one paragraph: the question it addresses, the quantity it estimates (for
   example the average effect on the treated), and when to use a neighboring method instead.
2. **A design summary table,** the most useful single block:

   | Element | Content |
   |---|---|
   | When to use | The situation the method fits |
   | Key assumptions | Each assumption in one plain sentence |
   | What it estimates | The estimand, and for whom |
   | Key threats | What breaks it in practice |
   | What to check | The diagnostics and sensitivity checks |
   | Software | The library skill or package for each language the team uses |

3. **Choosing among variants:** a table of the estimators or approaches (best for, key feature, source), the
   team's default, and why.
4. **Assumptions and how to probe them:** for each, the check, what a failure looks like, and what to do
   then (change the design, narrow the claim, or report it as a limitation).
5. **The workflow,** with a checkpoint before estimating: the user confirms the design, the comparison
   groups and the variant, as `CLAUDE.md` requires for method choices.
6. **Reporting:** what every write-up must include (the estimand, the sample, the diagnostics, the
   sensitivity checks), and plain wording for the result and its limits (`science-communication`, if
   installed, for causal language).
7. **Gotchas,** each next to the step where it bites.
8. **Sources:** each with what it is used for and the date it was checked. Then a table of reference files
   and the "About this skill" footer, with a line saying how far the literature was checked ("literature
   checked through 2026-11").

`references/` holds the detail: one file per variant or diagnostic, a longer reading list, a worked example.

## A worked example on known data

The best test of a method skill is a run on data where the right answer is known: a simulated dataset with
a built-in effect, or a published replication dataset whose results the paper reports. Ask Claude to write
the simulation or the replication as a script in a project folder, following the skill, with lettered
versions, or committed in git mode (ask before each commit, as "Script versions" in `CLAUDE.md` says). Check
that it recovers the known answer and that the diagnostics behave as the skill says. Keep the script, and cite
it in the skill as the example. Never show printed output in the skill that did not come from a real run.

## Domain-context skills

The same shape, with the design table replaced by the definitions that matter:

- what the measure counts and excludes
- how its definition changed and when
- which policies or practices shape it
- the misreadings that recur ("a rise after 2014 may reflect the new eligibility rule, not more poverty")

Sources are the agency's own definitions and technical notes, dated. When the context belongs to one dataset,
put it in that dataset's skill instead (`references/data-source-skill-pattern.md`).

## Checkpoints

> **Checkpoint — the design table and the default.** Before drafting the rest, show the user the design
> summary table and the variant the team will use by default, each row with its source. The expert confirms
> or corrects each row. Rows from general knowledge are checked, changed or dropped.

> **Checkpoint — the worked example.** Before saving, show the result of the run on known data next to the
> known answer. A skill whose example does not recover the answer is not ready.

## Gotchas when writing method skills

- **Out-of-date practice.** Methods literatures move. Check for recent practitioner guides and reviews, and
  say in the footer how far you checked.
- **Citations from memory.** The commonest way a method skill goes wrong. Only opened sources.
- **One default for every case.** State the team's default, and the conditions that call for another
  variant.
- **Syntax creeping in.** Argument names and defaults belong in the library skill, where versions are
  pinned.
- **Overclaiming.** A method skill that says "this identifies the causal effect" without its assumptions
  teaches overclaiming. Write each claim with its condition.
- **Packages that are not installed.** The skill says to check that a package exists and to stop if not. It
  never installs (`CLAUDE.md`).

## Keeping it current

Once a year, or when a new practitioner guide or review appears:

1. Reread the sources list.
2. Look for newer work that changes the default or adds a diagnostic.
3. Rerun the worked example.
4. Update the footer's date and "literature checked through" line.

## A short example: the opening of a `staggered-did` skill

This example is illustrative. The sources named are those a methods reference in DAAF (the framework this kit
is adapted from) cites for modern difference-in-differences. Open each one before relying on it, as above.

````markdown
---
name: staggered-did
description: >-
  Team method for difference-in-differences when units adopt a policy at different times: why two-way
  fixed effects can mislead, the team's default estimator, parallel-trends checks and sensitivity
  analysis, and what to report. Use when planning, running or reviewing a DiD or event-study analysis with
  staggered adoption. Not for treatment that switches off again, for choosing whether DiD fits the question (data-scientist), or for
  fixest syntax (fixest).
---

# Difference-in-differences with staggered adoption

| Element | Content |
|---|---|
| When to use | A policy reaches some units, at different times, and not others |
| Key assumptions | Parallel trends (without the policy, adopters and comparison units would have moved alike); no anticipation; once adopted, the policy stays on; a comparison group that is never treated (or treated last) |
| What it estimates | The average effect on adopters, by adoption cohort and time since adoption |
| Key threats | Different trends before adoption; anticipation; units entering or leaving the data |
| What to check | Pre-adoption event-study estimates; sensitivity to departures from parallel trends; composition by cohort |
| Software | R: `fixest` (`sunab`); Stata and Python: name the package, check that it is installed, and use the team's library skill if there is one |

**Team default:** a heterogeneity-robust estimator (for example Sun and Abraham's), not a plain two-way
fixed-effects regression, unless the team has reason to expect the effect to be the same for every cohort and
every year since adoption. Why: with staggered timing, the plain regression can use earlier adopters as the
comparison group for later ones, which biases the estimate when effects change over time (Goodman-Bacon 2021).

## Sources (unverified here: open each before citing)

- Goodman-Bacon, A. (2021). Difference-in-differences with variation in treatment timing. *Journal of
  Econometrics* 225(2), 254-277.
- Sun, L. and Abraham, S. (2021). Estimating dynamic treatment effects in event studies with heterogeneous
  treatment effects. *Journal of Econometrics* 225(2), 175-199.
````
