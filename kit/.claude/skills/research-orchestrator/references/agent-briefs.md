# Briefing an agent and reading its report

Read this when the user has agreed to launch one of the kit's helper agents. `SKILL.md` ("Agent management")
says when delegating earns its cost and what to set up before launching. This file covers the brief itself and
what to do with the report.

## Writing a good brief

An agent knows only what you tell it, plus `CLAUDE.md` and the skills its file preloads. It cannot ask the user
anything mid-run, so the brief is the confirmed request. Before writing it, finish the setup in `SKILL.md`
("Agent management"): the project folder exists, the inputs are copied in, and the report path is chosen.

A good brief has five parts:

```text
Goal: <one or two sentences: what the user needs and why>
Files: <paths to read, each marked read-only; the project folder path>
Constraints: <decisions already made: population, years, join keys, language; anything not to touch>
Write to: <exact report path for code-scout or adversarial-reviewer; script folder if any>
Return: <what the final message must contain: outcome, files created, evidence, open questions>
```

Name the inputs by their project-relative paths, and existing code by the folder it lives in. Existing code is
read in place, not copied. Say which language to use when the team works in more than one. Also say whether the
team uses lettered versions or git mode, so the agent names files the right way.

Example, for a review:

```text
Goal: Check whether the county rate table is right before the user sends it to a colleague.
Files: research/2026-11-03_County_Rates/scripts/02_rates_b.R and its output
  output/tables/02_rates_b.csv, and its log output/logs/02_rates_b.log; data/raw/POINTER.md says where the
  source extract lives; inputs/2025_county_rates_final.csv is last year's known-good table. All read-only.
Constraints: The user chose county-month as the unit and excludes counties with fewer than 30 cases; those are
  settled. Language is R; lettered versions. Do not rerun 02_rates_b.R; read its log.
Write to: research/2026-11-03_County_Rates/reviews/01_county_rates_review.md; diagnostics in scripts/review/.
Return: verdict, the findings with evidence, and every file you created.
```

## Reading an agent's report

Treat a report as evidence to weigh, not a verdict to pass on.

- Open the report file (for `coding-assistant`, its final message) and read it in full.
- Check one or two claims yourself: open a cited file:line, or reread a quoted output.
- Check the list of files it created: they should all be inside the project folder, where the brief said.
- Relay the findings to the user with framing: what was checked, what was not, and what it means for their next
  decision. A PASS means "this reviewer found nothing in what it checked", not "this is correct".
- If the report is thin, contradicts what you know, or claims a check without showing its output, say so.
- Note in `SESSION_NOTES.md` what the agent produced and anything its report says should be added. Agents never
  edit the notes themselves.
