# Research Questions

Framing analytical questions, scoping the work, checking in with stakeholders, choosing honest
causal or associational language, documenting limitations, and keeping a decision log.

## Contents

- [From a policy question to an analytical question](#from-a-policy-question-to-an-analytical-question)
- [Scoping](#scoping)
- [Rigor versus practicality](#rigor-versus-practicality)
- [Proposing an approach](#proposing-an-approach)
- [Stakeholder check-ins](#stakeholder-check-ins)
- [Causal language](#causal-language)
- [Presenting uncertainty](#presenting-uncertainty)
- [Limitations](#limitations)
- [Decision log and assumption register](#decision-log-and-assumption-register)
- [Handoff checklist](#handoff-checklist)
- [Sources](#sources)

## From a policy question to an analytical question

Questions arrive vague. The first job is to translate them into something precise enough to answer
and to confirm the translation with the person who asked.

| Question as asked | Problem | Analytical translation (illustrative) |
|-------------------|---------|---------------------------------------|
| "How is the program doing?" | No metric, time frame or comparison | "What share of eligible households enrolled in program year 2025, compared with 2024?" |
| "Why are participants leaving?" | "Why" asks for a cause; a predictive model only says who is at risk | "Which participant characteristics predict exit within 12 months?" (who, not why; a causal "why" needs a causal design) |
| "Did the rule change work?" | No success measure, no counterfactual | "Did average processing time fall by more than 10% after the rule change, relative to offices the rule did not cover?" |

The metrics, years and thresholds above are illustrative, not recommendations.

### Translation framework

1. **Metric:** what exactly is measured, in what unit?
2. **Population:** who or what is measured (households, counties, claims)? Which are excluded?
3. **Time frame:** which period, and is it a calendar, fiscal or program year?
4. **Comparison:** compared with what baseline, group, or earlier period?
5. **Threshold:** what size of difference would matter for the decision?

## Scoping

Ask these before starting, and record the answers in the project's `SESSION_NOTES.md`:

```markdown
## Analysis scoping

1. Decision: what decision will this analysis inform?
2. Action: what will be done differently depending on the result?
3. Success: what would a useful answer look like?
4. Timing: when is it needed, and what does waiting cost?
5. Precision: how precise must the answer be?
6. Confidence: how certain must the user be before acting?
7. History: has this been analyzed before, and what was learned?
```

Questions grow as work proceeds. Guard against scope creep by writing the scope down:

```markdown
## Scope

In scope:      [what will be analyzed]
Out of scope:  [what will not, including tempting adjacent questions]
Assumptions:   [what we are taking as given]
Dependencies:  [data, access, people, software]
```

## Rigor versus practicality

Different decisions need different levels of rigor. This matrix is a working convention, not a
published standard.

| Situation | Rigor | Why |
|-----------|-------|-----|
| Exploratory or directional | Lower | Only need to know whether something is worth pursuing |
| Operational decision | Medium | Need confidence, but speed matters |
| Strategic or high-stakes | Higher | Being wrong is costly |
| Publication, testimony, regulation | Highest | External scrutiny requires defensibility |

**Simplify when** speed matters more than precision, the decision would be the same whatever the exact
number, data quality limits achievable precision anyway, or it is an early iteration.

**Be rigorous when** stakes are high, results will be scrutinized externally, findings are surprising,
the work is a foundation for later work, legal or regulatory requirements apply, or small differences
matter.

## Proposing an approach

When a methodological choice is needed, write a short proposal and let the user decide:

```markdown
## Proposed approach: [name]

Question:          [precise analytical question]
Approach:          [method in a sentence or two]
Why this approach: [why this rather than the alternatives]
Pros:              [what it gives us]
Cons:              [what it costs or cannot do]
Alternatives not taken: [and why]
Rigor level:       [low / medium / high, because ...]
Deliverable:       [table, chart, memo, model output]
Decision needed:   [what the user needs to approve]
```

## Stakeholder check-ins

| Phase | Check-in | What to clarify |
|-------|----------|-----------------|
| Scoping | Problem definition | "Is this the right question?" |
| Scoping | Success criteria | "How will we know this was useful?" |
| Scoping | Rigor | "How confident do you need to be?" |
| Data | Data selection | "These are the sources and their limits. Acceptable?" |
| Data | Key definitions | "I am defining [term] as ... Correct?" |
| Analysis | Method | "I am choosing X because Y. OK to proceed?" |
| Analysis | Surprises | "I found something unexpected. Does it make sense to you?" |
| Analysis | Scope change | "Answering this needs more scope. Should we?" |
| Results | Draft findings | "Here is what I see. Does it match your understanding?" |
| Results | Limitations | "These are the caveats. Are there others?" |

**How to frame a check-in.** Offer options with their tradeoffs and a recommendation: "I've reached a
decision point. I could do A, which gives us [benefit] but [cost], or B, which gives us [benefit] but
[cost]. I recommend A because [reason]. Does that fit your priorities?"

**Avoid** dumping technical detail without a decision, asking an open "what should I do?" without
options, proceeding on a major assumption without writing it down, and revealing limitations only at
the end.

**Check in whenever:**

- several valid methods exist
- an assumption affects the conclusions
- findings contradict expectations
- scope is expanding
- you are unsure the analysis answers the actual question
- results depend heavily on a methodological choice
- you have found a significant data quality issue

## Causal language

**Default to associational language** unless the research design earns a causal claim.

| Causal (avoid unless justified) | Associational |
|---------------------------------|---------------|
| X causes Y | X is associated with Y |
| X increases Y | Higher X corresponds to higher Y |
| X affects / impacts / drives Y | X and Y move together |
| X leads to Y | X tends to occur with Y |
| X reduced Y | Y was lower where (or after) X was in place |

**Swapping verbs is not enough.** In a review of articles in high-profile health journals, Haber et
al. (2022) found that over half of reviewers read "association" as carrying at least some causal
implication. State explicitly when an estimate is not causal, and keep recommendations no stronger
than the design supports. "X predicts Y" implies tested out-of-sample predictive performance; use it
only when a model was evaluated on held-out data.

**Causal language is earned only when:**

- the design credibly addresses selection (a randomized experiment, or a quasi-experimental design
  such as difference-in-differences, regression discontinuity or instrumental variables, or a
  selection-on-observables design whose assumptions you can defend);
- you can say where the identifying variation comes from;
- the assumptions needed for a causal reading are stated and defensible; and
- you have tested or bounded how sensitive the result is to violations of those assumptions.

A plausible mechanism, or a stakeholder's request for a causal answer, does not earn causal language.
When a causal answer is needed and the design cannot support it, say so, document the gap, and name
the design that would be needed.

**The hidden causal claim.** Recommending that a program "should be expanded" on the strength of a
cross-sectional correlation is a causal claim in disguise. Either commit to a causal design or present
the descriptive finding as suggestive, not conclusive.

**Scope the claim.** Causal estimates describe a specific population: the treated units (average
effect on the treated), the people whose treatment the instrument changed (a local average effect), or
units near a cutoff. Say which, next to the claim. Aggregate data supports statements about the
aggregate units ("counties with higher X had higher Y"), not about individuals in them.

For wording aimed at non-technical readers, use the `science-communication` skill (if installed).

## Presenting uncertainty

Every key number travels with its uncertainty and its context:

```markdown
## Key finding

Estimate: 62% of eligible households enrolled (illustrative)

Uncertainty:
- 95% confidence interval: 59% to 65%
- Based on 1,240 sampled households; survey weights and design used
- Assumes the frame covers all eligible households

Caveats:
- Excludes households that applied after the cutoff date
- "Enrolled" means at least one benefit month in the program year
- Not broken out by region (cells too small)
```

Prefer confidence intervals to bare p-values; they show both size and precision. Report sample sizes
for every group shown. When N is small, say so and say what that means for the reader.

## Limitations

Every analysis documents its limitations, organized so readers can find them. Start from "Caveats found" in
the project's `SESSION_NOTES.md`, if it has one, so nothing found along the way is lost:

```markdown
## Limitations

Data:              [what was unavailable or excluded; known quality issues; time restrictions]
Method:            [assumptions; approaches not taken and why; known weaknesses of the method]
Generalizability:  [who and what this applies to, and does not]
Cannot answer:     [adjacent questions; causal claims we cannot make]
```

## Decision log and assumption register

Record each methodological decision as one line under "Key decisions" in the project's
`SESSION_NOTES.md` (the `research-orchestrator` skill, if installed, owns that file and its template):
the date, the decision, who made it, and why. A decision with real alternatives that a later reader
will need to weigh can get a longer block in the same section:

```markdown
### 2026-11-03 Decision: [what needed deciding]
Options:   A [pros and cons]; B [pros and cons]
Decision:  [what was chosen]
Rationale: [why]
Approved by: [the user, if applicable]
```

Track assumptions explicitly, with how each was checked:

| ID | Assumption | Justification | Risk if wrong | Checked? |
|----|------------|---------------|---------------|----------|
| A1 | Household ID is unique per program year | Data dictionary says so | High: duplicates inflate counts | Yes, script 02 |
| A2 | Missing income is unrelated to enrollment, given region and household size | Complete and incomplete cases look similar on observed variables | Medium: could bias rates | Partly: consistent with that, but it cannot be proven from observed data |
| A3 | Enrollment definition unchanged across years | Confirmed with the data owner | High: trends invalid | Yes, by email |

## Handoff checklist

When an analysis is finished, make sure these are written down:

- [ ] **Question:** the precise analytical question answered
- [ ] **Data:** sources, coverage, limits, quality issues
- [ ] **Method:** what was done and why
- [ ] **Decisions:** each methodological choice and its rationale
- [ ] **Assumptions:** each one, and how it was checked
- [ ] **Results:** findings with uncertainty and sample sizes
- [ ] **Limitations:** what the analysis cannot answer
- [ ] **Reproducibility:** which scripts, in which order, produce each output (lettered versions, or the
      commit in git mode). Also a clean rerun of the final scripts in that order, each reading the outputs
      of the final version before it (the `coding-standards` skill, if installed, says how)
- [ ] **Next steps:** recommended follow-up, if any

## Sources

- Haber, N. A., Wieten, S. E., Rohrer, J. M., et al. (2022). Causal and associational language in
  observational health research: a systematic evaluation. *American Journal of Epidemiology*,
  191(12), 2084–2097. https://doi.org/10.1093/aje/kwac137
- Huntington-Klein, N. (2022). *The Effect: An Introduction to Research Design and Causality*.
  https://theeffectbook.net/
