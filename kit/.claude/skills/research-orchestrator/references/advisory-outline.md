# The advisory outline

Read this when ad-hoc work is turning into a formal analysis (the signs are in `SKILL.md`, "Formal analysis
outlines") and the user has accepted the offer of an outline.

## How to use it

- Offer it, and do not impose it. The user may prefer to carry on informally.
- Load `data-scientist` first, if it is installed: the outline's approach and risks draw on it.
- If the user wants the outline saved, write it to the project folder as `ADVISORY_OUTLINE_a.md`. A revision
  becomes `ADVISORY_OUTLINE_b.md`, and earlier letters are kept.
- When the outline is agreed, record its key decisions in `SESSION_NOTES.md` and carry on with the working loop.

## The template

The outline has five sections:

```markdown
# Advisory outline: <topic>  (YYYY-MM-DD)

## Recommended approach
The method in plain language, why it fits the question, and the main alternative considered.

## Data requirements
Each source, the unit (person, case, county-month), years, key variables, how sources join, known gaps.

## Key risks
What could make the answer wrong: coverage gaps, changed definitions, small cells, selection, join losses.
For each: how we would detect it and what we would do.

## Methodology notes
Decisions already made (with dates), decisions still open, checks planned at each step.
The main comparison, and what result would change the conclusion, written down before results are seen. A
change the researcher makes after seeing results is fine with a stated reason: record it, report it, and
report the original result alongside unless the change fixed an error.

## Open questions
What only the user, a data owner or a colleague can answer.
```
