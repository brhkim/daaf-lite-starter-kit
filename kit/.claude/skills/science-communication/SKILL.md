---
name: science-communication
description: >-
  Turns technical findings into clear writing for policy readers and other non-specialists: audience analysis, narrative structures (Pyramid Principle, SCQA, So What), plain-language translation of statistics, hedging and causal language matched to the design, executive summaries, policy briefs, presentations and talking points, a pre-release checklist, and accessible, equity-aware framing. Use when drafting or reviewing a summary, brief, memo, slides or talking points, or checking whether a sentence claims more than the design supports. Not for building charts (use ggplot2 and data-scientist), choosing or running the analysis (use data-scientist), or academic manuscripts (out of scope).
license: MIT
---

# Science Communication

This skill translates technical data science findings for non-technical audiences, especially policy readers. They include legislative and agency staff, program leaders and decision makers who need the bottom line, how sure we are, and what it means for their decision. The skill covers audience analysis, narrative frameworks (Pyramid Principle, SCQA, AIDA), plain-language translation, executive summaries, policy briefs, causal language guidance, hedging and uncertainty communication, and accessibility standards. Use it when presenting findings to stakeholders, writing executive summaries or policy briefs, communicating statistical results to non-statisticians, or reviewing a draft deliverable for clarity and audience fit. **Boundary with `data-scientist` and `ggplot2`:** the `data-scientist` skill handles chart design, encoding, color palettes and honest uncertainty in the analysis itself. The `ggplot2` skill handles chart code. Both apply if installed. This skill covers *what story the chart tells and to whom*, not *how to build the chart*.

**Out of scope:** this kit does not cover long-form academic manuscript voice (journal articles, working papers, dissertation chapters). The academic audience profile in `audience-analysis.md` is there so you can tell a policy deliverable apart from a paper, not as manuscript guidance. If the user needs a manuscript, say that the guidance would come from general model knowledge. A team that writes papers can add its own manuscript skill with `workflow-extension` (if installed).

## How to Use This Skill

### Reference File Structure

The references live in `.claude/skills/science-communication/references/`. Open only the one the task needs.

| File | Purpose | When to Read |
|------|---------|--------------|
| `audience-analysis.md` | Five audience types with strategy tables | Identifying who you're writing for |
| `narrative-frameworks.md` | Six narrative structures with selection guide | Choosing how to structure your story |
| `plain-language.md` | Jargon translation, hedging, uncertainty, causal language | Writing findings in accessible language |
| `deliverable-templates.md` | Executive summary, policy brief, presentation, talking points | Formatting a specific deliverable type |
| `communication-review.md` | 10-point checklist, common pitfalls, seven deadly sins | Reviewing a deliverable before finalization |
| `accessibility-equity.md` | WCAG standards, people-first language, equity-aware framing | Ensuring inclusive, accessible communication |

### Reading Order

1. **Writing a report or brief?** Start with `audience-analysis.md`, then `narrative-frameworks.md`, then `deliverable-templates.md`
2. **Translating technical findings?** Read `plain-language.md` first
3. **Reviewing a draft?** Go straight to `communication-review.md`
4. **Concerned about equity or accessibility?** Read `accessibility-equity.md`

**The reference-file routing in this skill applies to advisory and brainstorming turns as much as implementation.** Recommending an approach, reviewing a plan, or answering a question that touches a routed topic calls for reading the routed reference file, just as drafting the deliverable does. The reference files carry curated caveats and audience-tested frameworks that this overview and general knowledge lack.

## Quick Decision Trees

### "Who am I writing for?"

```
Identifying your audience?
├─ Academic researchers or peer reviewers
│   └─ ./references/audience-analysis.md (Academic section)
├─ Policymakers or legislative staff
│   └─ ./references/audience-analysis.md (Policy section)
├─ Executives or board members
│   └─ ./references/audience-analysis.md (Executive section)
├─ General public or community members
│   └─ ./references/audience-analysis.md (Public section)
├─ Journalists or media
│   └─ ./references/audience-analysis.md (Media section)
└─ Mixed or unclear audience
    └─ ./references/audience-analysis.md (Assessment checklist)
```

### "How should I structure this?"

```
Choosing a narrative structure?
├─ Need to deliver a recommendation quickly
│   └─ Pyramid Principle → ./references/narrative-frameworks.md
├─ Framing a problem that needs solving
│   └─ SCQA → ./references/narrative-frameworks.md
├─ Walking through a discovery journey
│   └─ Three-Act Data Story → ./references/narrative-frameworks.md
├─ Translating findings into action
│   └─ "So What?" Framework → ./references/narrative-frameworks.md
├─ Presenting data with narrative and visuals together
│   └─ Data-Narrative-Visual Triad → ./references/narrative-frameworks.md
├─ Persuading stakeholders to act
│   └─ AIDA → ./references/narrative-frameworks.md
└─ Not sure which to use
    └─ Selection guide table → ./references/narrative-frameworks.md
```

### "How do I say this in plain language?"

```
Translating technical language?
├─ Statistical jargon (p-value, confidence interval, etc.)
│   └─ Jargon translation table → ./references/plain-language.md
├─ Expressing how certain you are
│   └─ Hedging language scale → ./references/plain-language.md
├─ Using calibrated uncertainty terms
│   └─ IPCC uncertainty framework → ./references/plain-language.md
├─ Describing causal vs correlational findings
│   └─ Causal language guide → ./references/plain-language.md
├─ General readability improvement
│   └─ Reading level guidance → ./references/plain-language.md
└─ Replacing formal/bureaucratic words
    └─ Word replacement list → ./references/plain-language.md
```

### "What format should this take?"

```
Choosing a deliverable format?
├─ One-page summary for decision makers
│   └─ Executive summary → ./references/deliverable-templates.md
├─ Informing policy decisions
│   └─ Policy brief → ./references/deliverable-templates.md
├─ Presenting to a room
│   └─ Stakeholder presentation → ./references/deliverable-templates.md
├─ Talking to a journalist
│   └─ Media talking points → ./references/deliverable-templates.md
└─ Full research report
    └─ No template in this kit: use the team's own report template if it has one;
       structure each finding with "So What?" + the Triad (./references/narrative-frameworks.md),
       distill the summary with ./references/deliverable-templates.md (How to Distill),
       and review with ./references/communication-review.md
```

### "Is this ready to share?"

```
Reviewing before finalization?
├─ Does every number match its source? (always first)
│   └─ Check each figure in the draft against the output table or log line it came from (after the
│      team's rounding), or the source it cites; name that file or source beside it in your note to
│      the user, and list any number you could not trace. If scripts changed since the numbers were
│      produced, check that the clean rerun was done (coding-standards, if installed)
├─ Are the caveats found during the work in the limitations?
│   └─ Compare the draft with "Caveats found" in the project's SESSION_NOTES.md, if it has one
├─ Comprehensive quality check
│   └─ 10-point checklist → ./references/communication-review.md
├─ Statistical interpretation errors
│   └─ Seven deadly sins → ./references/communication-review.md
├─ Common communication pitfalls
│   └─ Pitfall catalog → ./references/communication-review.md
├─ Accessibility compliance
│   └─ WCAG checklist → ./references/accessibility-equity.md
└─ Equity and framing review
    └─ Do No Harm checklist → ./references/accessibility-equity.md
```

## The Communication Gap

Research findings fail to reach their audience not because they lack rigor, but because they lack translation. The core challenge is bridging two worlds:

| Researcher Instinct | Audience Need |
|---------------------|---------------|
| Lead with methodology | Lead with the finding |
| Hedge everything | State what you know, clearly |
| Use precise technical language | Use familiar words |
| Present all caveats upfront | Present the insight, then appropriate caveats |
| Show comprehensive data | Show the data that answers the question |
| Write for peer reviewers | Write for the person making a decision |

The AAAS communication framework captures this as **Goal → Audience → Message**: define your purpose first, identify who can act on it, then craft language for that specific reader. This inverts the typical scientific structure where content comes first and audience comes last.

## Core Principles

1. **Audience determines everything.** The same finding requires different structure, vocabulary, detail level, and uncertainty communication for each audience type. Always identify your audience before drafting.

2. **Lead with the "so what."** In scientific communication, conclusions come last. In stakeholder communication, the bottom line comes first. The reader's time and attention are scarce — earn continued reading with immediate relevance.

3. **Translate, don't simplify.** Plain language is not dumbing down. It is precise communication calibrated to the reader's vocabulary. A well-translated finding preserves its meaning while making it accessible.

4. **Show uncertainty honestly.** Hedging is not weakness — it is intellectual honesty. But hedge appropriately: too much hedging obscures the finding; too little overstates the evidence. Match your language to your inferential capacity.

5. **Every deliverable gets reviewed.** Use the 10-point communication checklist before sharing anything. Communication errors — jargon leakage, causal overclaiming, missing the "so what" — are as consequential as analytical errors. Before that, trace every number in the draft to the output table or log it came from (the first branch of "Is this ready to share?"). Say in your briefing which numbers you checked and which you could not trace. A draft is not ready to share until this is done. Why: a number rounded from memory, swapped with its neighbor or found in no output can slip in at the drafting step, after every script was sound.

6. **Equity is not optional.** How you frame data about people reflects values. People-first language, equity-aware color choices, inclusive framing, and accessible design are baseline requirements, not enhancements.

7. **Name your sources.** Name the method paper or package you relied on, so a reader can check it, and say whether you opened it in this conversation (`CLAUDE.md`, "Say what you actually checked"). That rule also covers citing other sources and quoting people and documents.

## Where drafts go

Save drafts and finished documents in `output/reports/` (or the folder Team settings name), in the deliverable formats in Team settings (`CLAUDE.md`). Until those are set, write a Markdown draft that the user turns into a Word document or slides. Save each revision as a new file with the next letter (`policy_brief_b.md` after `policy_brief_a.md`), so earlier drafts stay as the record. The user's originals stay read-only (`CLAUDE.md`). When the user hands over a Word document or slide deck to revise, write the revision as a new file in `output/reports/`, and never save over theirs. Why: code that rewrites an Office file can drop formatting and tracked changes, and the user's copy may be the official record. Numbers in a deliverable follow the disclosure rules in Team settings (`CLAUDE.md`).

## Team voice and house rules

When the team has filled in the lines below, its house rules come first and override the general
guidance in this skill. Fill them in once, in any text editor, and keep them short: replace the
italic marker and the description with the team's answer.

- **House style:** _not filled in._ Spelling, how numbers and percentages are written, and tone. Until filled in: follow `references/plain-language.md`.
- **Required hedges and caveats:** _not filled in._ Wording the team always uses, for example its standard sentence on data limitations. Until filled in: the hedging scale and causal-language guide in `references/plain-language.md`.
- **Claims the team never makes:** _not filled in._ For example causal verbs for descriptive work, or rankings of named places. Until filled in: only the limits in `references/plain-language.md` and `references/communication-review.md`.
- **Sign-off:** _not filled in._ Who approves a deliverable before it leaves the team. Until filled in: the user who asked for it decides, and nothing is sent on without their go-ahead.

## About this skill
- Source: ported from DAAF (Data Analyst Augmentation Framework) `science-communication` skill, commit 99ac264 (2026-11-03); adapted for Claude Code (the Claude Desktop app's Code tab); ported from daaf-copilot-lite.
- Last updated: 2026-12-03. Written against: n/a (writing guidance; no packages).
- Owner: <team to assign>. Boundaries: `data-scientist` for the analysis, honest uncertainty in the numbers and chart design; `ggplot2` for chart code; long-form academic manuscripts are out of scope for this kit (a team can add a manuscript skill with `workflow-extension`); each if installed.
- Content beyond this skill is general model knowledge. Say so, and offer to check against the installed version's documentation.
