# Research playbook: where and how to look

How to find funders and check them using free public sources only. Methods are marked **tested**
(checked on 2026-11-11, with the result) or **untested**. Sites and APIs change. If a tested method fails,
say so in the run notes and fall back to the funder's own pages. This file gives addresses and steps.
Claude reads pages with its web tools, and section 9 says what to do when a page will not open. Claude Code's
web fetch returns a summary of the page made by a separate model, not the page itself, so a quote taken from
it is unverified until the user confirms it from the page (`SKILL.md`, "Where the work goes").

## Contents

1. What each phase needs
2. Live discovery searches
3. Who funds the peers (scholarly funder data and acknowledgments)
4. A foundation's own tax filing: grants paid and the invitation-only flag
5. Funders' awarded-grants databases
6. Current open calls
7. Federal awards and program officers
8. Researching program officers, within limits
9. Practical problems: blocked pages, JavaScript pages, plan usage

## 1. What each phase needs

| Phase | Questions | Main sources (section) |
|---|---|---|
| 2: wide scan | Who could fund this at all? | Library index; discovery searches (2); peers' funders (3); team CVs and the organization's funder list; open calls (6) |
| 2: knock-out checks | Eligible? Right place? Funds research? Still running? | Funder's eligibility and FAQ pages; tax-filing flag (4); dated status pages |
| 3: deep dive | What exactly do they fund now, how, how much, how often, by whom? | Program and strategy pages; grants databases (5) or tax-filing grants list (4); open calls (6); federal award records (7); program officer sources (8) |
| 4: crosswalk | What words do they use? | Program pages, strategy documents, grant descriptions, program officers' writing |

Save every page you rely on (or log its address, the date and the exact quoted sentences), because the
briefing may quote only what was actually read.

## 2. Live discovery searches

Build queries from the project fingerprint's policy areas and the applicant's own vocabulary. Run several
narrow searches rather than one broad one. Each finds different funders.

| Purpose | Query pattern (examples) |
|---|---|
| Open calls on the topic | `"request for proposals" <topic> research 2026`; `"letter of inquiry" <topic> research grant`; `<topic> "research grants" foundation deadline 2027` |
| Funders of a policy area | `foundation funding <policy area> research <population>`; `<topic> "grants to researchers"`; `<topic> grantmaking strategy foundation` |
| New strategies and programs | `<funder> "new strategy" 2026`; `<funder> "letter to the field"`; `<funder> announces <topic> grants 2026` |
| Regional and state funders | `<state> foundation <topic> research grants`; `<state> community foundation research grant <topic>` |
| Who funds peer organizations | `<peer think tank or research center> annual report funders`; `<peer organization> "our supporters"` |
| Peers' acknowledgments | `site:nber.org/papers "<funder>" <topic>`; `site:edworkingpapers.com "<funder>" <topic>` (section 3) |
| University funder guides | `"foundations that fund" research guide corporate foundation relations <topic>` |

**Tested 2026-11-11:** the acknowledgment searches on NBER and EdWorkingPapers return snippets quoting the
funding acknowledgment, sometimes with grant numbers. A public university guide (UMass Amherst Corporate and
Foundation Relations, "Private Foundations that Fund Academic Research: A Quick Guide", June 2025, PDF at
`https://umassfoundationrelations.org/sites/cfr/files/2025-06/Private%20Foundations%20Fund%20Research.pdf`)
downloaded and was readable. Many university funding newsletters need a campus login.

Treat search snippets as leads. Confirm every fact on the funder's own page before it enters a longlist row.

## 3. Who funds the peers

Two complementary routes: structured funder data on scholarly works (OpenAlex, a free scholarly index),
and authors' own acknowledgments.

### 3a. OpenAlex funder data (tested 2026-11-11)

1. **Find the funder's ID:** `https://api.openalex.org/funders?search=<name>` returns JSON. Check the name
   and works count, because look-alikes exist (a "Spencer Educational Foundation" is an unrelated charity).
   IDs found on 2026-11-11:

   | Funder | OpenAlex ID | Note |
   |---|---|---|
   | Spencer Foundation | F4320306518 | |
   | William T. Grant Foundation | F4320306360 | A generic "Grant Foundation" record also exists |
   | Russell Sage Foundation | F4320306201 | |
   | Arnold Ventures | F4320315359 | Old name "Laura and John Arnold Foundation" is a separate record, F4320311571: query both |
   | Lumina Foundation | F4320306409 | Few tagged works: Lumina funds mostly reports and intermediaries |

2. **Topic search limited to one funder:**
   `https://api.openalex.org/works?filter=funders.id:<ID>,title_and_abstract.search:<url-encoded topic>,publication_year:>2019&per_page=25&select=id,display_name,publication_year,authorships,funders`
   (in some environments a scholarly search tool wraps this).
3. **Who funds a topic** (a tally of funders across matching papers):
   `https://api.openalex.org/works?filter=title_and_abstract.search:<topic>,publication_year:>2019,type:article&group_by=funders.id`.
   Add `authorships.institutions.country_code:US` to the filter for US work (a documented filter, untested here).
   Tested on "financial aid" since 2020: NSF, the European Commission, NIH, the Department of Education,
   Gates, IES, Spencer, Arnold Ventures, Lumina, Kresge, Sloan and others.
4. **Who co-funds with a funder:** `https://api.openalex.org/works?filter=funders.id:<ID>,publication_year:>2020&group_by=funders.id`.
   Tested for W.T. Grant: NSF, NICHD, NIH, NIDA, NIMH, Spencer, MacArthur, OJJDP, RWJF, IES, Gates, NIJ,
   Russell Sage, Sloan. Co-funders are leads for stacking and for side doors into invitation-only funders.

**Caveats.** Funder tags come mostly from publishers' metadata, so most social-science papers, working papers
and think-tank reports carry none: absence of a tag means nothing. Published work reflects grants made two to
six years earlier, so it shows a funder's past portfolio, not its current strategy. OpenAlex gives no award
amounts for foundations. Use it to find peers, co-funders and evidence that a funder supports a method or
topic. Never use it for award sizes or success rates.

### 3b. Acknowledgments (tested 2026-11-11)

Authors name every funder, including ones missing from structured data. Search
`site:nber.org/papers "<funder>" <topic>` and `site:edworkingpapers.com "<funder>" <topic>`. The snippets
quote the acknowledgment. On an NBER paper page the acknowledgment sits in a collapsed "Acknowledgements and
Disclosures" section that text extraction may drop (it is in the page's raw HTML). EdWorkingPapers puts it
in a first-page footnote of the PDF. Searching paper full text for a funder's name also matches citations of
the funder's reports, so treat those hits as leads to check.

## 4. A foundation's own tax filing (tested 2026-11-11)

Every US private foundation files Form 990-PF each year. Its Part XV lists every grant **paid** in the year
(recipient, purpose, amount) and grants **approved for future payment**, and states how to apply. ProPublica's
Nonprofit Explorer republishes these filings free.

1. **Find the EIN** (the tax ID): `https://projects.propublica.org/nonprofits/api/v2/search.json?q=<name>`.
   Confirm city and state, because look-alike names are common.
2. **Financial summary:** `https://projects.propublica.org/nonprofits/api/v2/organizations/<EIN>.json` gives
   total assets and total grants paid by year, plus a PDF link per filing. The API lags the HTML page by about
   a year.
3. **Newest filing and its links:** the HTML page `https://projects.propublica.org/nonprofits/organizations/<EIN>`
   holds, per e-filed year, a link `/nonprofits/download-xml?object_id=<id>`. (The `/full` view is built by
   JavaScript and shows no grants to a fetching tool.)
4. **The grants list:** download the XML at that link and read the groups named
   `GrantOrContributionPdDurYrGrp` (paid this year: recipient, `Amt`, `GrantOrContributionPurposeTxt`) and
   `GrantOrContriApprvForFutGrp` (approved for future payment). The direct download may be refused (HTTP
   403). If so, ask the user to open the link in a browser and save the file into the project's `inputs/`
   folder. Then read it from there and log its address in `output/reports/sources_log.md`.
5. **The invitation-only flag:** `OnlyContriToPreselectedInd` set to true means the foundation legally
   states it gives only to preselected organizations and does not accept unsolicited applications. Candid
   found that 71% of private foundations tick this box (fiscal year 2023 filings); among those with assets
   over $100 million, 38% accepted unsolicited requests. The box "doesn't necessarily reflect a firmly fixed
   policy", so read it alongside the funder's website.

Tested result (Spencer Foundation, year ending March 2025): 214 grants paid, $24.3 million in total, median
about $75,000, plus 114 grants approved for future payment ($32.4 million).

**Caveats.** Grants paid are not grants awarded: a multi-year award may appear as yearly payments, so
medians understate award sizes. Read the future-payment groups too. Filings lag one to two years. Some large
foundations attach the grants list as a PDF statement instead of structured groups (then read the PDF, or
use the foundation's own grants database). Payments to intermediaries (an academy running fellowships,
another foundation co-funding a program) hide where the money ends up: follow it one step. Public charities
that grant (Form 990, not 990-PF) list US grants in Schedule I (untested).

## 5. Funders' awarded-grants databases (URLs checked 2026-11-11)

| Funder | Address | What it shows |
|---|---|---|
| Russell Sage Foundation | `https://www.russellsage.org/research/grants` | Titles, amounts, program, co-funding notes |
| William T. Grant Foundation | `https://wtgrantfoundation.org/the-library/?format=grant` | Title, investigator, institution, years, amount |
| Lumina Foundation | `https://www.luminafoundation.org/resources/grants/grant-database/` | Grant number, amount, location, dates, purpose |
| Alfred P. Sloan Foundation | `https://sloan.org/grants-database` | Grants since 2008 for current programs (about 200 a year) |
| Gates Foundation | `https://www.gatesfoundation.org/about/committed-grants` | Committed grants; built by JavaScript, so a fetching tool may see only the frame |
| IES (federal) | `https://ies.ed.gov/use-work/awards` | Funded projects; built by JavaScript, best searched by a person |
| Spencer Foundation, Arnold Ventures | none found | Use the tax filing (section 4); Arnold links its 990 PDFs from its grantees page |

Not checked (verify before use): MacArthur, Hewlett, Ford, RWJF, Kresge, Annie E. Casey, Joyce, Smith
Richardson. Most large foundations publish a grants list or annual report; search `<funder> grants database`.

## 6. Current open calls

| Source | Status (2026-11-11) | Use |
|---|---|---|
| Funders' own funding pages, calendars and FAQs | Works | The authoritative source; always cite it |
| Funders' newsletters | Human sign-up | List in the briefing which newsletters to subscribe to |
| Funders' office hours (for example Spencer's 15-minute virtual office hours, `https://www.spencer.org/virtual-office`) | Reachable | Note in the briefing where offered |
| Simpler.Grants.gov search, e.g. `https://simpler.grants.gov/search?query=<words>&status=forecasted,posted` | Tested, works without login | Federal calls, including forecasts (the early warning for federal cycles); titles are in the page's links |
| Grants.gov search API (`https://api.grants.gov/v1/api/search2`, POST with a JSON body such as `{"keyword":"education research","oppStatuses":"forecasted|posted","rows":10}`) | Tested, works without a key | Needs a tool that can send POST requests; otherwise use the search page |
| NBER calls for papers and proposals (`https://www.nber.org/calls-papers-and-proposals`) | Reachable | Many dated, funded calls in economics and policy |
| Philanthropy News Digest RFP listings | **No longer free online**: redirects to Candid's paid search | Free only on site at Candid partner libraries (finder: `https://candid.org/resources/candid-near-you/`), a human step |
| Grants.gov RSS feeds | Failed (returned a session page) | Do not use |
| GlassPockets | Retired 2022-12-15 | Do not cite |

## 7. Federal awards and program officers (tested 2026-11-11)

- **NSF Award Search API** (GET, no key):
  `https://api.nsf.gov/services/v1/awards.json?keyword=%22<topic>%22&dateStart=01/01/2024&printFields=id,title,awardeeName,fundProgramName,poName,startDate,estimatedTotalAmt&rpp=25`
  returns each award's program, **managing program officer** (`poName`), institution and amount.
- **NIH RePORTER API** (POST, no key): `https://api.reporter.nih.gov/v2/projects/search` with criteria such
  as `{"criteria":{"advanced_text_search":{"operator":"and","search_field":"projecttitle,abstracttext","search_text":"<topic>"},"fiscal_years":[2025,2026]},"include_fields":["ProjectNum","ProjectTitle","Organization","AwardAmount","AgencyIcAdmin","ProgramOfficers","FiscalYear"],"limit":25}`
  returns the institute, **program officer**, institution and amount. Search `abstracttext`, not `terms`.
- **USAspending** (`https://api.usaspending.gov/`) for awards by recipient (untested).
- These are the best free evidence of who manages a federal program and what size of award it makes.

## 8. Researching program officers, within limits

| Source | Gives |
|---|---|
| The funder's staff page | Names, titles, sometimes portfolios (the only source for "who manages this area now") |
| The funder's blog, webinars, podcasts, annual letters | The officer's own framing of priorities |
| Grants the program announced recently (section 5, press releases) | What the officer has actually funded |
| Federal award records (section 7) | The named officer on each award |
| Web search: `"<name>" <funder> webinar OR panel OR keynote OR interview` | Talks, op-eds, conference appearances (untested with a real name) |
| Professional networking profiles | Usually need a login. Use only what a public search snippet shows, and never log in or scrape |

**Limits.** Public, professional information only: role, portfolio, published writing, talks, grants they
announced, public statements of priorities. Never collect personal details (family, home, personal social
media, non-professional activity), never infer private views, and never store officers' names in the funder
library. Present findings as "what this person has said publicly about the program", with links. Never draft
anything that implies a relationship that does not exist.

## 9. Practical problems

- **Blocked pages.** About half the funder sites tested refused a plain automated request (HTTP 403). When
  Claude cannot open a page, ask the user to open it in a browser and either paste the relevant text into
  the conversation or save the page into the project's `inputs/` folder. Log the address, the date, the
  quoted sentences and "pasted by the user from a browser" (or the saved file's name) in
  `output/reports/sources_log.md`. A search-result snippet is only a lead until the page itself has been read.
- **JavaScript-only pages** (some grants databases, award searches) show a fetching tool only an empty
  frame. Note them as "search by hand" items for the user.
- **Plan usage.** Searches and page reads use the plan's allowance. Spend it on the shortlist's deep
  dives, not on exhaustive fetching during the wide scan, where one page per funder is usually enough.
- **Dates.** Record the date you read each page. A page that does not show its own date is still evidence of
  what it said on the day you read it.
