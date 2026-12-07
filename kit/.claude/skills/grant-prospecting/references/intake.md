# Intake and the project fingerprint

Phase 1 decides everything after it: which funders the applicant can apply to, which award sizes make
sense, which words the search uses, and which relationships already exist. A rushed intake produces a long
list of plausible funders the applicant cannot actually apply to.

## Contents

1. What to read before asking anything
2. The intake questions
3. Applicant types and eligibility
4. When the applicant is a for-profit or has no institutional home
5. The project fingerprint (output of Phase 1)
6. Redirections at the start

## 1. What to read before asking anything

Read every supplied input first, then ask only about gaps. Copy the user's files into the project's
`inputs/` folder (a shell copy, never by rewriting them).

| Input | What to look for |
|---|---|
| Concept paper, working paper, project outline or scope | Research questions, policy problem, populations, geography, data, methods, outputs, audiences, timeline, budget hints |
| Team CVs | Disciplines, methods, track record, **past funders** (existing relationships), institutions, past work with funders' grantees |
| The organization's details (`SKILL.md` section 1) and website | Mission wording, legal type, programs, **current funders** (annual report, "our supporters" page), where it works |
| Earlier proposals or reports, if offered | Language the team already uses; funders already approached and how they responded |

## 2. The intake questions

Ask the missing ones in one message, grouped, each with a sensible default so the user can answer
"defaults are fine":

**Applicant and role**
- Who is the lead applicant (the organization that would receive the money), and what legal type is it:
  university, 501(c)(3) public charity, other nonprofit, for-profit, individual, government, non-US?
- Who else is on the team, at which institutions, and in what roles?

**Project scope**
- Total budget range and length. Default: estimate from the scope, say so, and ask to confirm.
- Can the project be split? A pilot or first phase that a smaller grant could cover is often the realistic
  way into a large multi-year study.
- Desired start date, and any fixed deadline (a data-access window, a legislative session).
- The overhead (indirect-cost) rate the organization needs. Many foundations cap it.

**Boundaries**
- Policy areas to emphasize or avoid, and funder types in or out (private, federal, state, association,
  corporate, international).
- Applications the team already has pending or planned, by funder: some funders allow only one pending
  application per investigator or one letter per cycle, so a new bid can block another.
- Funders to leave out (conflicts, a recent decline, mission mismatch) and funders already in
  conversation, so the search does not cut across an existing relationship.
- Where the work takes place and where the applicant is based (many funders are bound to places).

**Relationships**
- Who in the organization owns each funder relationship (usually the development office), and the rule for
  contacting funders. Section 1 of `SKILL.md` may already say.

**Ambition**
- How many final targets are wanted, and appetite for long shots. Default: a longlist of 25 to 40, a
  shortlist of 5 to 10, long shots kept on a watch list rather than dropped.

## 3. Applicant types and eligibility

| Applicant | Usually eligible for | Usually not eligible for | Watch |
|---|---|---|---|
| University research team | Most foundation research grants; federal research grants; association grants | Some funders that support only nonprofits' operations | Foundation overhead caps versus the university's rate; the sponsored-programs office submits; internal limits on how many proposals a university may send to one program |
| Nonprofit research organization or think tank, 501(c)(3) | Most foundation grants, including general operating support; many federal grants | Some fellowships limited to academics | Funders that fund research only through universities; limits on using foundation money for lobbying |
| Small nonprofit or community organization | Program and capacity grants; research partnerships as a partner | Large research grants as lead without a research partner | Pair with a university or research organization as lead |
| Individual researcher | Fellowships, some small grants, prizes | Most institutional grants | Many fellowships require an institutional home |
| For-profit | Federal contracts and small-business research programs, some corporate funders, subcontracts | Most private foundation grants as lead | Section 4 |
| Non-US organization | International funders; some US funders' global programs | Most US domestic programs | Extra paperwork for US funders |

Record the applicant's eligibility in the fingerprint. The first knock-out check in Phase 2 uses it.

## 4. When the applicant is a for-profit or has no institutional home

This covers for-profit applicants and independent researchers applying without an institutional home. US
private foundations can grant to for-profits only under extra rules, so most say they fund only
501(c)(3)s, universities or government. Treat foundation eligibility as **not eligible as lead unless the
funder's page says otherwise**. Consider these routes, and name in the briefing which one each opportunity
uses:

1. **A partner institution leads, and the independent researcher or company is paid through its budget**
   as a contractor, subrecipient or co-investigator. Usually the strongest route.
2. **Fiscal sponsorship:** a nonprofit sponsor receives the grant for a charitable project and takes a fee.
   Some funders accept it. Check each funder's policy.
3. **Programs open to for-profits or individuals:** federal small-business research programs (if active),
   some corporate and technology-company research grants, prizes, individual fellowships. Check each
   program's current status and terms.
4. **Funders that say they fund for-profits.** Quote the eligibility sentence.

## 5. The project fingerprint (output of Phase 1)

Write `output/reports/01_project_fingerprint_a.md` with these headings. Every later phase works from it.

```markdown
# Project fingerprint: <project short name> (<date>)

## Applicant and roles
Lead applicant, legal type, location; team members, institutions and roles.

## Eligibility facts
Applicant types this project can use; for-profit or individual limits; where the applicant and the work
are; overhead needs.

## The project in one paragraph
Plain language: the problem, what the project does, and why it matters now.

## Research questions
## Policy areas             (use the library's words: K-12 education, postsecondary access and success,
                              workforce and skills, economic mobility and poverty, ...)
## Populations and places
## Data and methods         (descriptive, causal, qualitative, mixed, measurement, tool-building, ...)
## Outputs and audiences    (papers, briefs, tools, data, guidance for practitioners; who uses them)
## How the work would make a difference   (the route from findings to policy or practice)
## Team strengths and track record
## Funding history and existing relationships   (team CVs and the organization's funders)
## Scope                    (budget range, length, phases, desired start, fixed deadlines)
## The team's own words     (10 to 20 phrases the team uses to describe the work)
## Exclusions and redirections  (from the user)
```

Confirm it in two or three sentences ("I read this as a two-year, roughly $400,000 mixed-methods study of
X for state policymakers, led by Y. Is that right?") before Phase 2.

## 6. Redirections at the start

The user may steer the run when starting it: add policy areas, add funder types (international,
corporate, regional), leave funders out, cap the number of targets, or focus on one deadline window.
Record each in `SESSION_NOTES.md` under "Key decisions" and in the fingerprint's last section, and follow
it over this skill's defaults.
