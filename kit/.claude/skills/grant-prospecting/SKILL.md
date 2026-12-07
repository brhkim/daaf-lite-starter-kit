---
name: grant-prospecting
description: >-
  Finds and ranks United States funders for a policy or social science research project: private
  foundations, federal and state programs, and association grants and fellowships. Starts from a concept paper or project scope,
  team CVs and the organization's mission; screens eligibility, award size against scope, deadlines,
  invitation-only routes, geography and competitiveness; reads each funder's own language and recent grants;
  and writes a ranked briefing tied to each funder's exact words, with a pitch per funder.
  Use when asked to find grants, funders, foundations or RFPs, check funding fit, or update the funder list.
  Not for writing the proposal or outreach emails, and not for data analysis (use research-orchestrator).
license: MIT
---

# Grant prospecting

This skill finds the funders most likely to support a specific research project and explains each match
in the funder's own words. It works in five phases with two pauses for the user's decisions:

- an intake
- a deliberately wide scan that produces a scored longlist
- a narrowing conversation
- a closer look at the shortlist (current calls, recent grants, program officers, exact language, calendar)
- a ranked briefing

It starts from a funder library of slow-changing facts in `references/`, and re-checks those facts on the
web every time, because deadlines, calls and staff change faster than any list. It ends at the ranked,
justified list of targets: writing the proposal or contacting funders is the team's next step, not this
skill's.

**Optional and removable.** The funder library covers United States funders only, and its facts date
quickly, which is why every run re-checks them. A team that does not seek United States funding can take
this folder out of `.claude/skills/`. `/kit-setup` parks it without deleting anything (see the README's
"Making it yours"). The other skills mention it only "if installed", so nothing else breaks.

## 1. Before the first use: fill in your organization's details

The lines below are read at every intake. Fill them in once (open this file in any text editor), keep them
short and current, and replace the italic marker and the description with the answer. Until a line is
filled in, Claude asks for it at the start of each run.

- **Organization:** _not filled in._ Name, legal type (for example a 501(c)(3) public charity or a university center), and website. Until filled in: ask at intake.
- **Mission and policy areas:** _not filled in._ The official mission wording, and the policy areas the organization works in. Until filled in: ask at intake, and read the website's mission page.
- **Location:** _not filled in._ Where the organization is based, and where its work usually takes place. Until filled in: ask at intake.
- **Indirect-cost rate:** _not filled in._ The overhead rate the organization needs, and whether it accepts lower foundation caps. Until filled in: ask at intake, and flag every cap in the briefing.
- **Funder relationships:** _not filled in._ Who owns them (the development office contact), and the rule for contacting funders. Until filled in: suggest no contact at all, and say who should decide.
- **Current and excluded funders:** _not filled in._ Current and recent funders (or where the list is), and funders the organization will not approach. Until filled in: ask at intake, and read the website's funders page.
- **Briefing style:** _not filled in._ Length, any template, and who reviews briefings. Until filled in: `references/briefing-template.md`, reviewed by the user.

## 2. Reference files

The references live in `.claude/skills/grant-prospecting/references/`. Open each when its phase comes
up.

| File | Contents | Read when |
|---|---|---|
| `intake.md` | Intake questions, applicant types and eligibility, the project fingerprint | Phase 1, always |
| `funders-index.md` | One table of every library funder; how to add or update one | Phase 2, always |
| `funders-education.md` | Full profiles: education funders (K-12, early childhood, postsecondary) | When the project touches education |
| `funders-mobility-workforce.md` | Full profiles: economic mobility, poverty, labor, workforce, family, multi-issue | For those areas |
| `funders-research-health-tech.md` | Full profiles: social-science generalists, health, justice, democracy, technology and AI | For those areas |
| `funders-public-fellowships.md` | Full profiles: federal and state funders, association grants, fellowships; public search tools | Whenever public money or fellowships are in scope |
| `research-playbook.md` | Where and how to search: discovery, peers' funders, tax-filing grants lists, grants databases, open calls, program officers | Phases 2 and 3 |
| `fit-and-attainability.md` | Scoring rubric, knock-out checks, tiers, reading between the lines | Phases 2 to 4 |
| `language-and-pitch.md` | Capturing a funder's vocabulary, the crosswalk table, writing the pitch | Phase 4 |
| `grant-seeking-practice.md` | Sourced advice on fit, program officers, scope, overhead, timing | Phases 3 and 4, and when advising |
| `briefing-template.md` | Longlist and briefing structure, the shortlist table, good and bad entries | Pause 1 and Phase 5 |

Library facts carry a "last verified" date. Treat each one, its quoted wording included, as a lead to re-check,
never as current.

The library is a starting point across the social sciences:

- education, health, housing and criminal justice
- labor and workforce, and economic mobility and poverty
- family and child well-being
- democracy and governance
- technology and AI
- research methods and data

For a topic it covers thinly (for example environmental policy or international development), lean on web
discovery and peers' funders, and add what the run finds (section 7).

## 3. Where the work goes

Each run is a project in the project folder (Team settings in `CLAUDE.md`; default
`research/YYYY-MM-DD_Topic/`), named `research/YYYY-MM-DD_Grants_<Project>/`. Create the project folder
with its whole skeleton (`research-orchestrator`, if installed). This skill uses four parts of it:

| Path | What goes there |
|---|---|
| `inputs/` | Copies of the concept paper, CVs and other documents the user hands over. Never changed |
| `output/reports/` (or the folder Team settings name) | The work, as lettered documents: `01_project_fingerprint_a.md`, `02_longlist_a.md`, `03_deep_dive_<funder>_a.md`, `04_briefing_a.md`. A revision is saved as the next letter, never over the old one |
| `output/reports/sources_log.md` | Every page read, including pages the user opened in a browser and pasted or saved: the address, the date, the sentences quoted from it, and how each was captured ("via web fetch", "pasted by the user" or the saved file in `inputs/`). Add to it as you go. Never rewrite earlier entries |
| `output/tables/` | The shortlist table, `04_shortlist_a.csv` |
| `SESSION_NOTES.md` | Progress and handoff, as in every kit project |

**Why the sources log matters:** Claude's web tools do not save the pages they read either, so the log is
the only record of what a funder actually said and when. The briefing may quote only sentences that are in the
log, and the final check confirms them.

**Web fetches are summaries** (`CLAUDE.md`, "Say what you actually checked"): Claude Code's web fetch usually
hands Claude a separate model's extraction of the page, not the page itself. Here, for any sentence you will
quote, ask the fetch to return that passage word for word, and mark it in the log as "via web fetch". Treat it
as unverified until it is confirmed from the page itself: the user pastes the passage or saves the page into
`inputs/` (`research-playbook.md` section 9). Never quote a sentence that only a summary contains, and never
present an unconfirmed one as the funder's exact words.

Documents the user supplies as PDF may not be readable here. If Claude cannot read one, ask for a Word,
text or Markdown copy, or for the key pages pasted in.

## 4. The workflow

### Phase 1: Intake and project fingerprint

Read everything supplied first, then follow `intake.md`: ask only what is missing, in one message, with a
default for each. The user may also redirect the run at the start (add policy areas or funder types,
exclude funders, cap the number of targets). Record that in `SESSION_NOTES.md` and follow it. Read the
organization's details from section 1, and fetch its website's mission and funders pages if they are not
filled in. Write `output/reports/01_project_fingerprint_a.md` and confirm it with the user in two or three
sentences before scanning.

### Phase 2: Wide scan to a longlist

Cast a wide net on purpose. Narrowing comes later, together. Combine five sources (`research-playbook.md`):

1. **The library:** every funder in `funders-index.md` whose policy areas touch the fingerprint.
2. **Web discovery:** searches for funders and open calls beyond the library, using the fingerprint's words.
3. **Peers' funders:** who funds the researchers doing the closest work.
4. **Existing relationships:** funders named in the team's CVs and the organization's funder list.
5. **Public money:** federal, state and association programs, with their current status checked.

Apply the knock-out checks in `fit-and-attainability.md` (eligibility, geography, funds research at all,
required features, closed), then score the survivors quickly. Expect 25 to 40. Write
`output/reports/02_longlist_a.md` in the format in `briefing-template.md`, with a "considered and excluded"
table giving the reason for each exclusion.

### Pause 1: Narrow together

Show the longlist by tier with one line of reasons each, plus the exclusions. Recommend a shortlist of 5 to
10 and say why. Wait for the user's choices.

### Phase 3: A closer look at each shortlisted funder

For each funder, re-check everything on the web and look into:

- the current strategy and its exact wording
- open calls, deadlines and the way in (open call, letter of inquiry, invitation only)
- award size, length and overhead cap (against the rate the organization needs), and
  one-application-at-a-time rules
- evidence on competitiveness (awards per round, applications, success rates, years running)
- five to ten recent grants most like this project
- the program officers responsible for the area (recent grants, posts, talks and press mentions), using
  public professional information only
- the calendar from today to the project's start

Write one `output/reports/03_deep_dive_<funder>_a.md` per funder.

This phase reads many web pages. Work through two or three funders per session, write the handoff into
`SESSION_NOTES.md`, and suggest a new session for the next batch. That keeps answers sharp and uses less of
the plan (the usage ring in the Desktop app shows how much is left). In Manual mode, Claude Code asks before
each fetch. Choosing "don't ask again" for a funder's site stops repeat prompts there. In Auto mode, web
fetches run without a prompt.

### Phase 4: Crosswalk and pitch

Follow `language-and-pitch.md`. For each funder, build a table setting its exact phrases (with addresses)
beside the parts of the project that answer them, at program and organization level. Then write a
three-to-five sentence pitch in the funder's frame with a specific ask. Say plainly where the fit is stretched.

### Phase 5: The ranked briefing

Write `output/reports/04_briefing_a.md` in `briefing-template.md`'s structure, strongest and most
attainable first, and `output/tables/04_shortlist_a.csv`. Use plain language for a decision-maker
(`science-communication` helps, if installed). Run the final check below. Then close with the briefing that
`CLAUDE.md` asks for after substantive work ("After substantive work, close with a briefing").

## 5. Final check before the briefing is shared

- Every quoted funder sentence is in `output/reports/sources_log.md` and has been confirmed from the page
  itself (pasted by the user or saved into `inputs/`), not only from a web fetch. List any quote still marked
  "via web fetch" as unverified in the briefing, and say which quotes were confirmed.
- Every deadline, award size, success rate and eligibility rule has an address and a date and belongs to
  the current round. Anything older is labeled as from a past round.
- What a page says is kept apart from what you infer ("the program page says X"; "recent grants suggest Y").
- Every program officer named appears on the funder's current staff page.
- Each award range is compared with the project's budget and length, and every mismatch is stated.

## 6. Common mistakes

- **"Research" on the website, programs in the grants.** Many funders describe research priorities but
  mostly fund services or advocacy. Recent grants are the best evidence. Check them before scoring fit high.
- **Old pages look current.** Last year's call often stays online. Date every fact.
- **Invitation only, stated quietly** ("we do not accept unsolicited proposals"). Keep such funders as
  relationship targets and say how organizations usually get in.
- **Eligibility and geography fine print:** state- or region-bound funders, no for-profits or individuals,
  funding only through institutions.
- **Federal programs changed sharply in 2025 and 2026.** Check each one's current status and date it.
- **A shared word is not a shared goal.** "Equity", "AI" or "workforce" can hide a different idea of how
  change happens. Compare the project with what the funder believes causes change.
- **Never state an amount, deadline, success rate or name that did not come from a page read in this
  run.** Write "not published" instead.
- **A peer's funder is a lead, not a match:** a grant from five years ago may predate a new strategy.
- **Some once-free sources are gone.** Philanthropy News Digest's RFP listings now sit behind Candid's paid
  search (free only on site at partner libraries, often university libraries), and GlassPockets is retired.
  Use funders' own pages and newsletters and the federal search pages (`research-playbook.md` section 6).
- **Some pages will not open for Claude.** Many funder sites refuse automated requests, and some grants
  databases are built by JavaScript. Ask the user to open them in a browser and paste the relevant text or
  save the page into `inputs/`. Log it in `output/reports/sources_log.md` as for any other page. Never guess
  what a page says. APIs that need POST requests (`research-playbook.md` sections 6 and 7) are for tools that
  can send them. Use the search pages instead.
- **Your development office comes first.** Check who already talks to which funders (section 1) before
  suggesting any contact. The briefing never suggests contacting anyone on the team's behalf.

## 7. Updating the funder library

When a run finds a funder worth keeping, or a library fact that has changed, propose the edit (which file,
what changes, the source address) and make it only after the user agrees, with a new "last verified" date.
`funders-index.md` describes how.

## About this skill
- Source: new for daaf-copilot-lite (2026-11-12); adapted for Claude Code (the Claude Desktop app's Code tab).
- Last updated: 2026-12-03. Written against: n/a (research guidance; no packages). Funder library verified 2026-11-11.
- Owner: <team to assign>. Boundaries: `research-orchestrator` for data analysis projects, and `science-communication` for polishing the briefing's language. Writing proposals and contacting funders are outside this skill.
- Content beyond this skill is general model knowledge. Say so, and check funder facts on the funder's own website before relying on them.
