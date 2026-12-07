# Longlist and briefing templates

Two documents: the **longlist** shown at the first pause (wide, quick, scored) and the **briefing** at the
end (narrow, deep, ranked). Both put what matters most first and keep what a page says apart from what you
infer.

## Contents

1. The longlist (`output/reports/02_longlist_a.md`)
2. The briefing (`output/reports/04_briefing_a.md`)
3. The shortlist table (`output/tables/04_shortlist_a.csv`)
4. What makes an entry good or bad
5. Reasons to send a briefing back

## 1. The longlist

```markdown
# Longlist: <project> (<date>)

<Two or three sentences: how many funders were considered, from which sources (library, web discovery,
peers' funders, existing relationships, public programs), how many passed the checks, and the recommended
shortlist.>

## Recommended shortlist
<5 to 10 names, one sentence each on why.>

## Longlist by tier

### Pursue now
| # | Funder and program | Fit /15 | Attainability /18 | Way in | Award range | Next window | Why (one line) | Source |
|---|---|---|---|---|---|---|---|---|

### Cultivate
(same table)

### Long shots
(same table, plus a "Published odds" column)

### Watch
| Funder and program | Why it is on watch | When to look again |

## Considered and excluded
| Funder | Check failed, or reason | Evidence (address) |

## Where the candidates came from
Library: N · Web discovery: N · Peers' funders: N · Existing relationships: N · Public programs: N
```

## 2. The briefing

In this order. Sections 1 to 3 must make sense to a reader who stops after the first page.

1. **Title block:** project, applicant, prepared for and by, date, "facts checked as of <date>".
2. **Bottom line:** three to five sentences: the top two or three opportunities, the soonest action, and
   the overall outlook (for example, "two strong open calls in the next six months; the large multi-year
   funders work by invitation and need relationship-building starting now").
3. **Priority table:** every shortlisted funder, ranked: tier, program, award range, way in, next deadline,
   fit and attainability scores, one-line reason.
4. **Calendar:** the next 12 to 18 months, month by month: calls opening, letter-of-inquiry and proposal
   deadlines, decision dates, and the project's start. Each date with its source, and "expected, from past
   rounds" where the funder has not published it yet.
5. **One section per funder**, in rank order:
   - **Why this funder:** two or three sentences on the fit with the program and with the foundation's
     mission.
   - **Crosswalk table** (`language-and-pitch.md` section 2).
   - **The pitch**, and one line on what to emphasize or play down.
   - **Way in and timing:** what to submit first, deadlines with sources.
   - **Money and odds:** award range and length against the project's budget, overhead policy, evidence on
     competitiveness or "not published".
   - **Recent comparable grants:** three to five, with grantee, year, amount if published, one line each.
   - **Program officer notes:** who manages the area (current staff page) and what they have funded,
     written or spoken about recently, with sources. Public professional information only.
   - **Risks and gaps:** where the fit is stretched, eligibility caveats, strategy changes.
6. **Long shots and watch list:** short entries with the odds, or when to look again.
7. **Considered and excluded:** the longlist's table, so readers see what was ruled out.
8. **Method and limits:** sources used, what could not be checked, the date facts were checked, and a
   reminder to re-check deadlines before acting.
9. **Sources:** every address cited, grouped by funder (from `output/reports/sources_log.md`).

Format: Markdown, so it opens anywhere and pastes into Word or Google Docs with its headings and tables
intact. If the team has a house template (`SKILL.md` section 1), follow it. A revision is saved as
`04_briefing_b.md`, never over the earlier letter.

## 3. The shortlist table

`output/tables/04_shortlist_a.csv`, one row per shortlisted funder program, for the team's own tracking:

`rank, tier, funder, program, funder_type, way_in, award_min, award_max, length, next_deadline,
deadline_source, deadline_checked_on, fit_score, attainability_score, geography, eligibility_note,
program_page, staff_page, one_line_reason`

Leave unknown values empty, never guessed. Amounts are plain numbers in US dollars.

## 4. What makes an entry good or bad

**Good entry (made up for illustration):**

- names the exact program, not just the foundation
- quotes three phrases from the program page with addresses, and maps each to a named research question or
  output
- puts the award range ($150,000 to $500,000 over two to three years, from the call) beside the project's
  $400,000 budget
- gives the letter-of-inquiry deadline and the date it was checked
- lists three similar recent grants
- mentions the program director's recent talk on the same issue
- flags one stretch honestly

**Bad entry:** "The XYZ Foundation supports education equity and would be a great fit for this work. They
fund research and have a strong interest in data. Deadline: rolling." (No program, no quotes, no evidence
from grants, no amount, an unchecked deadline, and no reason a program officer would care.)

## 5. Reasons to send a briefing back

The final check in `SKILL.md` section 5 should catch these before a reader does:

- a quoted phrase is not on the page cited, or not in `output/reports/sources_log.md`
- a deadline or amount has no source, or comes from a past round without saying so
- famous names with long odds fill the top of the list without their odds stated
- an entry names a foundation but no program
- the crosswalk maps to "the project" instead of specific parts of it
- eligibility was not checked for the actual lead applicant
- an award range is far from the project's size and the briefing does not say so
