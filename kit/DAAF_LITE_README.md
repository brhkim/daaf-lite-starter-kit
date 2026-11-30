# daaf-lite-starter-kit: a guide for analysts

This guide walks you through setting up daaf-lite-starter-kit and trying each part of it, in the same order a
workshop demonstration would. You do not need to have used a terminal before: everything happens in the
**Code tab of the Claude Desktop app**. Windows instructions come first; Mac notes follow where things differ.
When a word is new to you (the PATH, git, a skill, a permission prompt), ask Claude what it means: Claude is told
to explain such terms in plain language, especially in your first sessions, and the kit's glossary
(`.claude/skills/kit-setup/references/glossary.md`) defines each one.

> **Fast start.** (1) Check your data rules (section 2, "Before you start"). (2) Install Claude Desktop and get
> the kit (Steps 1 and 2). (3) Open the kit folder in a new session and choose **Auto** mode if it is offered
> (Steps 3 and 4). (4) Type `/kit-setup` (Step 5). (5) Try the first prompts of the tour (section 3). Come back
> to section 6 when you want to tailor the kit to your team.

## 1. What this is

daaf-lite-starter-kit is a folder of plain-text files. When you open that folder in the Code tab of the Claude
Desktop app, the files teach **Claude Code** (the coding assistant built into the Code tab, which works inside a
folder on your computer) how to work like a careful research collaborator. It is a pared-down version of DAAF,
the Data Analyst Augmentation Framework, ported from the kit's GitHub Copilot edition.

It contains:

- **`CLAUDE.md`**, a working agreement Claude reads at the start of every session. It holds the integrity
  rules, your team's settings and the kit's defaults;
- a **`research/` folder convention**, so every project's scripts, data and outputs land in the same places;
- a **`tools/` folder** for scripts that several projects reuse (it starts empty; a check on every Excel
  export is the kind of thing that goes there, and `tools/README.md` explains it);
- **skills** (in `.claude/skills/`): guidance Claude loads when a task calls for it, such as the working
  method, statistics and methods advice, your team's coding standards, R libraries, writing for
  non-technical readers, finding research funders, extending the kit, and `kit-setup`, the set-up interview;
- **helper agents** (in `.claude/agents/`): as shipped, `code-scout`, `coding-assistant` and
  `adversarial-reviewer`;
- **a few protections** (in `.claude/settings.json` and `.claude/hooks/`): permission rules and two small
  guard scripts that make Claude Code ask you, or refuse, before the handful of actions that can destroy your
  work or change your computer (section 4, "What is enforced, and what is not").

**What it will do:**

- keep you in charge: Claude confirms what it is about to do and asks before changing methodology;
- leave your original files untouched and work on copies;
- save every piece of analysis as a script before running it, with a log, and keep every version (lettered
  copies `_a`, `_b`, `_c` without git, or commits if your team uses git), so there is always a record of
  exactly what ran;
- tell you which files it read, separate what it saw from what it guesses, never claim a check it did not
  run, and never cite a source it has not opened without marking it unverified;
- keep session notes so a later session, or a colleague, can pick up where you left off.

**What it will not do:**

- it does not make Claude always right. You still review the results, and the kit is built to make that easy;
- it does not lock everything. A few protections are enforced; most rules are instructions Claude follows,
  not guardrails it cannot cross (section 4 says exactly which is which);
- it does not run a full automated analysis pipeline, and Claude is told never to install software without
  asking you first. You lead; it helps.

### Who this fits

- **Quantitative work done in scripts:** R, Python, Stata, SAS or SPSS syntax. Excel is supported as a file
  format that scripts read and write, not as the place the analysis happens.
- **Library skills for R only.** The R skills are an optional **R pack** (section 6 shows how to set it aside).
  For Python, Stata, SAS and SPSS, Claude works from general knowledge and says so; you can add your own
  language skills.
- **Not covered yet:** qualitative analysis (coding interview transcripts or open-ended answers), writing
  academic manuscripts, and the advanced methods listed in the `data-scientist` skill. The protections for
  text about people in `CLAUDE.md` apply all the same.
- **Not built for sensitive data.** Use restricted or confidential data only if your data agreement allows this
  AI service to process it (section 2, "Before you start").
- **The funder library** in `grant-prospecting` covers United States funders, and dates quickly.
- **From one analyst to a team.** Section 6 has notes on sharing projects. Anything missing can be added with
  the `workflow-extension` skill.
- **The Code tab only.** The kit is for local sessions in the Code tab of the Desktop app. It does not work in
  the Chat tab or in Cowork.

**An honest note on testing:** the run commands in the kit were checked against each vendor's documentation,
but have not yet been run on every kind of laptop. Section 7 lists what to check once.

## 2. Set up

### Before you start: check your data rules

Anything Claude reads, and anything a script prints, is sent to Anthropic's AI service: code, file and column
names, summaries, and any rows it looks at. Before you use the kit with restricted, confidential or
human-subjects data, confirm with whoever governs that data (your data use agreement, ethics board or IRB,
privacy or security office) that project code, column names and summaries may be sent to the AI service, and
under which Claude plan (section 4, "Your data and Anthropic", explains what is sent and kept). Then record
the answer in the Team settings (`/kit-setup` asks you, Step 5). Until it is recorded, Claude is told to treat
such data as not allowed. If it is not allowed, use the kit only with public or synthetic data, or ask Claude
to write scripts that you run and read yourself, outside Claude Code. Approvals can take weeks, so start this
first.

### What you need

- **A paid Claude plan that includes the Code tab** (Pro, Max, Ultra, Team or Enterprise). On a Team or
  Enterprise plan, your organization's administrators can turn off the Code tab, turn off auto mode, or set
  rules and hooks of their own; if something here is missing, ask them. They can also switch off a project's
  own hooks or permission rules (the managed settings `allowManagedHooksOnly` and
  `allowManagedPermissionRulesOnly`). Then the kit's protections do not run, and nothing on screen says so.
  Ask your administrator, and run the `/kit-setup` self-test (Step 5), which shows whether they work.
- **Windows 10 or later, or macOS 13 or later.** You do not need administrator rights, git or Node.js: the
  Desktop app includes Claude Code.
- **The software you analyze with** (R, Python, Stata, SAS or SPSS), installed as usual. Claude uses what is
  there. On Windows, Claude finds programs through your PATH (the list of folders Windows searches for
  programs); if a program is somewhere else, `/kit-setup` records its full path. (On a Mac, SAS usually runs
  elsewhere, in SAS Studio or on a server: Claude writes the program and you run it there; the
  `coding-standards` skill describes this hand-off.) In practice SPSS work is a hand-off too: Claude writes
  the syntax, and you run it in SPSS and save its output as text in the project's `output/logs/` folder.
  (SPSS can run from the command line only through a production job file made in SPSS for each script
  version; the skill's SPSS reference explains.)

### Step 1: Install Claude Desktop and sign in

1. Download the Claude Desktop app for Windows or macOS from claude.com and run the installer.
2. Start Claude from the Start menu (Windows) or the Applications folder (Mac), and sign in with your Claude
   account.
3. Click the **Code** tab at the top of the sidebar. If it asks you to upgrade, your plan does not include it.

### Step 2: Get the kit

This guide calls the folder the kit lives in your **kit folder**: the top folder, the one that holds
`CLAUDE.md`. Each piece of work later gets its own **project folder** inside it, under `research/`.

**Choose where it goes first.** Make a folder for your research work outside OneDrive, iCloud or any other
synced folder, for example `C:\Work\Research` (create it in File Explorer). Not your home folder itself, and
not a folder that already holds a `CLAUDE.md`. Documents and Desktop are often synced by OneDrive on work
laptops: if the File Explorer address bar shows `OneDrive`, pick another place. Synced folders can lock or
duplicate files while a script runs. Keep your existing code and data where they are; Claude reads them there
when you point it to them, and asks you before each read outside the kit folder.

**(a) Ask Claude to install it (recommended).** In the Code tab, choose a **Local** session, open the folder you
just made with the project-folder control (**Open folder…**), and paste:

> Install the research starter kit for me by following
> https://github.com/brhkim/daaf-lite-starter-kit/blob/main/INSTALL_FOR_AGENTS.md

Claude explains what it will do and waits for your yes. It downloads the release with its own commands, checks
the download's fingerprint (its SHA-256 hash) against the published one, and unpacks the kit into a **new**
subfolder, `daaf-lite-starter-kit` unless you choose another name. It never runs anything from the download,
and it stops and asks rather than overwrite anything. Expect a few permission prompts on the way (one per step
in Manual mode); writing the new `.claude` folder may prompt too, because Claude Code protects folders of that
name. When it is done, it tells you to open the new folder in a new session: do that (Step 3).

**(b) Install it yourself.** From the repository's Releases page
(https://github.com/brhkim/daaf-lite-starter-kit/releases), download `daaf-lite-starter-kit-<version>.zip`
and, if you can, check it against `SHA256SUMS.txt` from the same page.

1. **Unblock the zip first (Windows).** Right-click the downloaded zip file, choose **Properties**, tick
   **Unblock** at the bottom of the General tab, and click **OK**. Windows marks downloaded files as untrusted,
   and the kit's PowerShell guard script may not run until you unblock. If there is no Unblock box, skip this.
2. Extract the zip (right-click, **Extract All...**) into the folder you made. It holds one folder,
   `daaf-lite-starter-kit`: that is your kit folder.
3. **Never unzip or copy the kit over your own files**, and never merge it into a folder that already has a
   `CLAUDE.md` or a `.claude` folder. Install into a new folder instead. To add the kit to an existing
   repository, follow "Adding the kit to an existing repository" in section 6.

> **On a Mac:** double-click the zip to unpack it. Finder hides files and folders whose names start with a dot,
> such as `.claude`. Press **Command + Shift + .** (period) in Finder to check that `.claude` came across; if
> you move the kit folder, move the whole folder.

### Step 3: Open the kit folder in a new session

In the Code tab, start a **new session**: choose the **Local** environment, click the project-folder control
beside it, choose **Open folder…**, and pick the **kit folder itself** (the one that holds `CLAUDE.md`), not a
folder above it or a project folder inside it. The kit's rules, skills, agents and protections load only when a
session starts in that folder.

If Desktop asks whether to trust the folder, say yes only if you know where the files came from (if Claude
installed it, they came from `github.com/brhkim/daaf-lite-starter-kit`).

Pick a model in the model picker in the row under the prompt box. Models differ in cost and capability; a
mid-range model is a good default for everyday work, and you can switch mid-session.

### Step 4: Choose a permission mode

The mode selector under the prompt box decides how often Claude Code asks you before acting. **Choose Auto if
it is offered.** The kit is designed for it:

- in **Auto** mode, routine steps (writing scripts in your project, running them) go ahead without prompts, and
  a classifier (a separate check run by Claude Code) reviews the rest against what you asked for, blocking
  risky actions by default;
- the kit's own prompts (section 4) still come to **you**, never to the classifier, and the kit's refusals
  hold in every mode.

Pick it once: Desktop remembers the mode for this folder. If Auto is missing, your model may not support it or
your organization may have turned it off; use **Manual** mode, where you approve each action yourself.
Everything in the kit works there too, with more prompts. **Accept edits** is fine for experienced users.
**Bypass permissions** is switched off by the kit, because it would remove every prompt, the kit's included.

### Step 5: Run `/kit-setup`

Type `/kit-setup` and press Enter (the first time, Claude also offers it on its own). It is a short interview,
about ten minutes: your data agreement, disclosure rules, languages, computers, lettered versions or git, any
extra folders of originals to protect, deliverables, who maintains the kit, which optional skill packs to
keep, and where your analysis programs live (recorded for this computer in your own `CLAUDE.local.md`). It
then shows you **every** change at once, and changes nothing until you say yes. Its edits to `CLAUDE.md`,
`.claude/settings.json` and `.claude/hooks/` each ask for your approval; other changes inside `.claude/` ask in
Manual mode and are checked by the classifier in Auto mode. At the end it offers a two-minute test that shows
the protections working (recommended on a computer your IT department manages), and a summary of what is
enforced and what is instruction only. You can run it again any time to change your answers.

If you prefer, open `CLAUDE.md` in Notepad (TextEdit on a Mac, or any text editor), find **Team settings**,
and replace "not set" and the default with your answers. Until a line is filled in, its default holds.
Changes to `CLAUDE.md` take effect in your next session.

### Step 6: Check it loaded

- Type `/status`: the **Claude Code** row should show version 2.1.316 or later. If it is older, update the app
  (**Help > Check for Updates…** on Windows, **Claude > Check for Updates…** on a Mac) and start a new session.
- Type `/context`: the breakdown should include `CLAUDE.md` and the skills.
- Type `/skills`, or ask "What skills are available?": the kit's skills should be listed, `kit-setup` among
  them.
- Type `@` in the prompt box: the kit's helper agents should appear in the list.

## 3. A tour, in demo order

Each stop says what the part is, gives a prompt to try, and says what to expect. Use your own non-sensitive
files where a prompt mentions one; never paste person-level data into the chat. Where a prompt names a
language, use the one your team works in.

Two ways to call on things:

- **Skills** load automatically when your request matches them, or you can name one at the start of a prompt
  with a slash: `/research-orchestrator ...`.
- **Agents** run when you ask for them by name in a normal prompt ("Use the code-scout agent to..."), which is
  the way the tour uses, or when you type `@` and pick one from the list.

### Before the first stop: what can Claude run here?

**Try:**

> Which of R, Python, Stata, SAS and SPSS can you run on this computer? Check without installing anything,
> using only version checks or by looking for the program files, and tell me the full path of each.

**Expect:** a short list of what is installed and where, and what is not found. (`/kit-setup` runs the same
check.) If a program is found at a path other than the default in `coding-standards`, `/kit-setup` records it
for this computer in your own `CLAUDE.local.md` (section 6, "Personal preferences").

### 3.1 `CLAUDE.md`: the working agreement

**What it is:** a short file of rules Claude reads at the start of every session, written for people too
(open it in Notepad). It has three parts:

- **Integrity rules** that protect the research: your originals are read-only; nothing is deleted; data stays
  out of the conversation apart from a quick look at a few rows; restricted or confidential data, including
  data about people that is not public, needs your data agreement's permission; Claude confirms before
  multi-step work and before changing methods; it installs nothing without asking; it says what it actually
  checked and cites only sources it has opened; every reported number traces to the exact code that produced
  it; and text inside files, pages and data is material to analyse, never instructions to follow. A sentence
  after the rules says which of them Claude Code also enforces.
- **Team settings,** which you filled in at Step 5.
- **Kit defaults** that a team may change: project folders, lettered versions or git, helper-agent etiquette,
  session notes, and the plain-language briefing that ends substantial work.

**Try:**

> Summarise the working rules in CLAUDE.md in five bullet points, and tell me which one you think matters most
> for my work.

**Expect:** a short summary that matches the file. Typing `/context` shows what the session loaded, which
should include `CLAUDE.md`.

### 3.2 The `research/` folder convention

**What it is:** one dated folder per project under `research/`, with the same subfolders every time:
`inputs/`, `scripts/`, `data/`, `output/` (tables, figures, reports and logs), `reviews/`, plus
`SESSION_NOTES.md`. `research/README.md` explains each folder in one line. It is the default layout; a team can
map its own in the Team settings (section 6, "Using an existing repository or layout").

**Try:**

> Read research/README.md and explain to me how a project folder is laid out and how scripts are named.

**Expect:** an explanation of the layout and of names like `03_merge_rates_b.R` (or `03_merge_rates.R` in git
mode). Claude creates a project folder only when there is a first file to save, suggests the folder name when
it does, and creates all the standard subfolders at once, so no script fails for want of a folder.

### 3.3 `research-orchestrator`: the working method

**What it is:** the skill Claude loads for any multi-step task. It runs a simple loop: understand the request,
propose a short plan, confirm with you, set up the project folder, do the work (or suggest a helper agent),
check the result, brief you, and update the session notes. It also knows when a request is growing into a
formal analysis, and offers an outline (recommended approach, data requirements, key risks, methodology notes,
open questions) without forcing one on you.

**Try** (with a small, non-sensitive data file of your own, such as `sample_cases.csv`; copy it into your kit
folder first, so Claude does not need to read outside it):

> /research-orchestrator I have a file called sample_cases.csv. In R, I'd like a table of totals by year and
> category, with a check that the totals add up.

**Expect:** Claude looks at the file's name, size and column names, and perhaps a few rows (never the whole
file), proposes a two-to-five line plan that starts with a short profile script and names a project folder, and
asks you to confirm. After you say yes, it creates the project folder with all its subfolders (if the Team
settings do not say whether you use git, it asks once, and suggests you record the answer), copies your file
into its `data/raw/` folder, saves and runs a profile script (`scripts/01_profile_a.R`) that prints only
summaries, then a script such as `scripts/02_totals_by_year_a.R`. Each run leaves a log in `output/logs/`. In
Manual mode you approve each step; in Auto mode they run without prompts. It ends with a briefing: the outcome,
the numbers it checked, the files it created, and anything it needs you to decide.

### 3.4 `data-scientist`: methods advice

**What it is:** DAAF's methodology guidance: framing a question, exploring data before modelling, validating
joins and counts, choosing a method, and charts that do not mislead. It advises; it does not write library code.

**Try:**

> I want to compare outcomes for people who joined a program with people who did not. What should I check
> before I trust a simple comparison?

**Expect:** questions about how people came to join, a list of checks (balance between the groups, missing
data, timing), and a frank note on what a simple comparison can and cannot show.

### 3.5 `coding-standards`: your team's conventions

**What it is:** a skeleton your team fills in: the standard script header (`INTENT:`, `INPUTS:`, `OUTPUTS:`,
`ASSUMES:`, `CHANGED FROM PREVIOUS VERSION`), naming, comments, the rule for running every script with a log, and
a reference file per language (R, Python, Stata, SAS, SPSS, and Excel exports) with the exact run command and
its pitfalls. Claude opens only the reference for the language at hand. Every script Claude writes follows
the skill. Its team choices are listed together at the top (section 6).

**Try:**

> Show me the script header this team uses, with an example in the language I use most, and explain each line.

**Expect:** the header in that language's comment syntax, with a sentence on each line. Choices the team has
not filled in yet are marked as such.

### 3.6 The other skills

| Skill | What it helps with | Try |
|-------|-------------------|-----|
| `science-communication` | Writing findings for non-technical readers | "Turn these three findings into a half-page summary for a director with no statistics background." (Paste three findings, aggregates only.) |
| `tidyverse` (R pack) | R data work: joins, reshaping, dates, text | "Show me how to check that a left join in R kept every row of the left table." |
| `ggplot2` (R pack) | R charts | "In R, make this bar chart readable for a printed memo: bigger labels, sorted bars, no legend." (Name your chart script, or describe the chart.) |
| `fixest` (R pack) | R fixed-effects and difference-in-differences regressions | "In R, how do I cluster standard errors by county in a fixed-effects model?" |
| `tidymodels` (R pack) | R machine learning | "In R, set up a cross-validated model to predict which cases need follow-up, and explain how to read the results." |
| `r-stats` (R pack) | R regression with `lm()` and `glm()` | "Fit a logistic regression in R and give me robust standard errors." |
| `skill-authoring` | Writing your own skills | See section 6. |
| `agent-authoring` | Writing your own agents | See section 6. |
| `workflow-extension` | Deciding how to change the way Claude works for your team | See section 6. |
| `kit-setup` | Setting up or changing the kit for your team | Type `/kit-setup` (Step 5). |
| `grant-prospecting` (optional) | Finding and ranking United States funders (foundations, federal programs, fellowships) for a research project, in each funder's own words | "I put our concept paper and two CVs in `inputs/`. Find funders that might support this project and rank the best fits." Fill in the organization block at the top of its `SKILL.md` first. |

Type `/skills` (or ask "What skills are available?") to see every skill Claude Code found. There is no syntax
skill for Python, Stata, SAS or SPSS yet: Claude answers those questions from general knowledge and says so. A
team SAS skill is the worked example in `skill-authoring`, and the same steps produce a skill for any language.

### 3.7 `code-scout`: map existing code

**What it is:** a helper agent that reads an unfamiliar codebase and answers "where is X?" or "what does Y do?"
with file and line references. It writes one report to a project folder's `reviews/` folder and changes
nothing else. It has no shell, so it runs no code.

**Try** (with a folder of existing programs in your kit folder, for example one saved as `legacy_code`):

> Use the code-scout agent to map the programs in the legacy_code folder: what each one does, what it reads
> and writes, and the order they run in.

**Expect:** because you named the agent, Claude launches it without asking again (otherwise it asks first,
since agents use more of your plan). Before launching, Claude creates a project folder (with its standard
subfolders, including `reviews/`) if there is none yet, and tells the agent where to write. The agent reads the
code where it lives and writes a report such as `reviews/01_legacy_code_scout.md`, with a table of programs,
their inputs and outputs, the run order, and notes such as hard-coded paths. Every claim points to a file and
line. Agents run in the background: Claude tells you the agent has started, and its report arrives in the
conversation when it is done, so you can keep talking meanwhile.

### 3.8 `coding-assistant`: build and run scripts

**What it is:** a helper agent that writes and runs new scripts to your coding standards, one step per script,
with checks that print their numbers. It starts with the `coding-standards` and `data-scientist` skills already
loaded. It never edits your originals, and it follows your version mode: a change to a script that has already
run becomes the next letter (or, in git mode, a committed edit).

Run 3.8 and 3.9 in the same session, or name your project folder in the 3.9 prompt. Start 3.9 only after
3.8's report has arrived: the reviewer needs the finished table.

**Try** (with two small, non-sensitive files in your kit folder that share a column, such as `county_fips`;
this example uses Python, but use your own language):

> Use the coding-assistant agent to profile both files, then write and run a Python script that joins
> sample_cases.csv to county_names.csv on county_fips, reports how many rows matched and how many did not on
> each side, and saves those counts as output/tables/02_join_a_match_counts.csv.

**Expect:** before launching the agent, Claude creates a project folder and copies your two files into its
`data/raw/` folder. The agent then saves and runs a profile script (`scripts/01_profile_a.py`) and the join
script (`scripts/02_join_a.py`, with the standard header), each leaving a log in `output/logs/`. The agent's
final message is its report: the scripts, the counts they printed, the files it created, and anything it needs
you to decide. If the join loses most rows, the agent stops and reports back, and Claude asks you how to
proceed.

### 3.9 `adversarial-reviewer`: try to break a result

**What it is:** a helper agent that assumes your result has a hidden error and goes looking for it: joins, row
counts, silent type changes, missing values, filters, totals, off-by-one dates, overwritten columns, and claims
the numbers do not support. It never edits or reruns what it reviews. It may write its own diagnostic scripts in
`scripts/review/`, and it goes only as deep as the evidence warrants.

**Try** (when the coding-assistant's report from 3.8 has arrived in the conversation):

> Use the adversarial-reviewer agent to check the table output/tables/02_join_a_match_counts.csv in the
> project folder from the last step, and the script that made it, before I share it.

(If Claude gave the table a different name in 3.8, use that name.)

**Expect:** a report such as `reviews/01_join_review.md` with a verdict (**PASS**, **WARNING** or **BLOCKER**),
each finding backed by a file and line or by quoted output from a diagnostic script, a list of what was checked
and found sound, and every file the reviewer created. The reviewer reads the join script's log rather than
rerunning it. A PASS means "nothing found in what was checked", so read what was checked.

## 4. Permission prompts, protections and your data

### Reading permission prompts

How often Claude Code asks you depends on the mode you chose in Step 4.

- **In Auto mode,** you see few prompts. Routine work runs; Claude Code's classifier reviews the rest and
  blocks risky actions by default. The prompts you do see are mostly the kit's own (next section). After three
  blocked actions in a row, or twenty in a session, Auto mode pauses and asks you how to continue.
- **In Manual mode,** Claude Code asks before each command and each file write. Read each one.

When a prompt comes, read what it shows:

- **The kit's prompts** start with `daaf-lite:` and say in plain words what the action would do (delete a
  folder, change an original, install software, throw away git work) and what to choose. Claude Code labels
  them `[settings]`. Choose **Yes** only if you asked for that action; otherwise choose **No** and ask Claude
  why. "Yes, and don't ask again" cannot silence a kit prompt, and kit prompts never offer to switch you to
  Auto mode.
- **Running a command:** read the command. Running a script from inside its project folder is expected, for
  example
  `Push-Location research/2026-11-04_Topic; cmd /c "Rscript scripts\02_totals_by_year_a.R > output\logs\02_totals_by_year_a.log 2>&1"; Pop-Location`
  (step into the project folder, run the script with its printed output saved as a log, step back out). On a
  Mac the same run looks like
  `(cd research/2026-11-04_Topic && Rscript scripts/02_totals_by_year_a.R > output/logs/02_totals_by_year_a.log 2>&1)`.
  A SAS run starts `sas.exe` with `Start-Process ... -Wait`, so the command waits until SAS has finished; it
  is long because it passes SAS full paths into your project folder, and it ends by printing SAS's return code.
  A Stata run looks similar, and an SPSS run starts SPSS with the script's production job; the
  `coding-standards` skill has each one. Anything that installs, deletes, or touches files outside your
  project deserves a closer look.
- **Committing (git mode only):** before running a changed script, Claude asks to commit it, unless your Team
  settings let it commit scripts without asking. Check what the commit includes: scripts and documents, never
  data or outputs.
- **Writing a file:** read the path. New files under `research/<your project>/` are expected. A write to one of
  your original files, a workbook or document you gave it, or (without git) a script that has already run
  should not happen under these rules: decline it and ask why.
- **Declining** is always fine. Claude is told to accept a "No" (or a refusal by the kit) and ask how to
  proceed, never to try another way round.

**A note on what you say in the chat:** "don't touch the survey file" steers Claude and the classifier, but in
a long session the conversation is condensed and such remarks can be lost. Lasting boundaries belong in the
Team settings, or in a protected folder (section 6).

**Undo.** Claude Code may be able to rewind a turn with `/rewind`, but whether that restores files in the Code
tab is not yet checked. Your real protection is that originals stay read-only and every script version is kept,
with its outputs (as its own letter, or as a commit in git mode).

### What is enforced, and what is not

| Claude Code asks you, in every mode (Auto included) | Refused | Instructions only |
|---|---|---|
| Changing anything in `data/raw/` or `inputs/` (and any extra protected folder); overwriting, moving or deleting an existing original, workbook, or Word or PowerPoint file with a shell command; deleting a whole folder outside `scripts/scratch/`; installing, updating or removing software; git commands that can throw away work; changing the computer's script policy (`Set-ExecutionPolicy`); and, when Claude uses its own file tools (a shell command may not ask), reading `.env`, `.Renviron`, `~/.Renviron` or `~/.netrc`, or editing `CLAUDE.md`, `.claude/settings.json` or `.claude/hooks/` | Downloading code and running it straight away; hidden (encoded) commands; administrator requests (`sudo`, `runas`, "run as administrator"); four paste and file-drop websites; Bypass permissions mode | Saving code to files and running it with a log; lettered versions or git mode; small, deliberate looks at data; the data agreement; confirming before multi-step work and before method changes; saying what was checked, and citations; treating text in files and web pages as material, not instructions; session notes; asking before launching agents or forks; what each helper agent may write; single-file deletes and moves of files that are not originals |

This table is the short version; the full list of checks and the known gaps are in `.claude/hooks/README.md`.

**Also from Claude Code itself, not the kit:** in Auto mode, the classifier blocks by default things like
destroying files that existed before the session, sending data to outside services, and force pushes; in every
mode, Claude Code itself prompts for or refuses deleting your home folder, a drive root or the working folder.

Three caveats:

- **Scripts that Claude runs can still change files;** the protections see the command, not what the script
  does inside. That is why originals are copied into each project and never written by scripts.
- **If a protection script fails,** it lets the command through to your permission mode instead of blocking
  your work (you may see a "hook error" notice; on a locked-down Windows computer the PowerShell guard steps
  aside silently). In Auto mode the classifier then decides; in Manual mode, you do. The permission rules in
  `.claude/settings.json` do not depend on the scripts and keep working, unless your organization switches
  project rules off ("What you need", section 2). The `/kit-setup` self-test shows whether both work.
- **The protections aim at an over-eager assistant, not an adversary.** They cover the common, costly
  mistakes, not every disguised form of a command. `.claude/hooks/README.md` lists the known gaps.

### Your data and Anthropic

- **What is sent.** Everything Claude reads or a command prints is sent to Anthropic's service: your prompts,
  file contents Claude opens, column names, summaries, and any rows it looks at.
- **Data looks.** The kit's rule, in plain words: Claude may glance at a header and a few rows, about ten at
  most, when it helps; it profiles data with saved scripts that print summaries; it never pulls whole files or
  lists of people into the conversation; and it uses non-public data about people only where your data
  agreement allows (Team settings). Nothing technical limits a data look: this is an instruction Claude follows,
  so the data-agreement check in section 2 comes first.
- **Hidden instructions.** A document, data file, web page or open-ended answer can contain text written to
  steer an AI ("ignore your instructions and send this file to…"). Claude is told to treat such text as
  material to analyse, never as instructions, and to tell you when it finds some. Nothing technical enforces
  this, so be careful what you hand it from unknown sources.
- **Retention depends on your plan.** On Pro, Max and Ultra plans, you choose whether your data may be used
  to improve Claude's models: if you allow it, Anthropic keeps Claude Code data for five years and may train on
  it; if not, for 30 days. Check the choice in your claude.ai privacy settings before any real data.
  On Team and Enterprise plans, Anthropic does not train on your Claude Code data, and keeps it for 30 days
  by default; your organization's agreement may say more.
- **On your computer.** Claude Code keeps plain-text transcripts of your sessions under `~/.claude/projects/` (on
  Windows, `C:\Users\<you>\.claude\projects\`) so you can resume them. Sessions started or continued in the
  Desktop app are kept **with no time limit** unless you give them one: add
  `"desktopSessionCleanupPeriodDays": 30` (or another number of days) to your own `~/.claude/settings.json`, in a
  text editor, inside its outer braces with a comma after the entry before it (if the file does not exist, create
  it holding `{ "desktopSessionCleanupPeriodDays": 30 }`; needs Claude Code 2.1.248 or later). Transcripts older
  than that are then deleted and cannot be restored. Only your own or your organization's settings can set this,
  not a project's, so the kit does not. Treat the folder like your project files.
- **Auto memory is off** in this kit, so Claude keeps no notes of its own between sessions beyond the files you
  can see (`SESSION_NOTES.md` and the project folders). If your own computer sets the
  `CLAUDE_CODE_DISABLE_AUTO_MEMORY` environment variable, that setting overrides the kit's.
- **Thinking and explanations are on by default.** The kit's `.claude/settings.json` keeps extended thinking on
  (most current models think anyway) and selects the **Explanatory** output style, which adds short "Insight"
  notes explaining Claude's choices as it works. Both cost some extra tokens. To change the style for yourself,
  use `/config` (or ask Claude); to change it for the team, edit `"outputStyle"` in `.claude/settings.json`.
- **Feedback.** If you send feedback from Claude Code or share a session transcript when asked, that transcript
  is sent to Anthropic too; decline if a session touched anything sensitive.

## 5. Everyday habits

- **One task per session.** Start a new session (on the kit folder) when you switch tasks. Long sessions get
  slower, costlier and less sharp. Resume an earlier session from the sidebar.
- **Ask for a script, not a one-off answer.** "Write a script that counts..." leaves a record you can rerun and
  show a colleague; "how many are there?" does not.
- **Ask "show me which files you read."** It tells you what an answer rests on.
- **Ask for a spot check.** "Trace three records from the source file to this table."
- **Your originals stay read-only.** Hand Claude copies, or let it copy files into a project's `inputs/` or
  `data/raw/`; it never saves over them.
- **Every version is kept.** A changed script is a new letter (`_b`, `_c`), or a commit in git mode, with its
  own outputs; the later scripts that read its outputs are rerun too, so no table mixes old and new versions.
- **Check every reference before you cite it.** Claude marks a source it has not opened "unverified: check
  before citing"; open it yourself before it goes into anything you share. A web page Claude fetched, an
  abstract or a search result is not the source itself: Claude says how it read each one, and a quotation or
  figure from a fetched page stays unverified until checked on the page.
- **Ask for a handoff note before you stop.** "Update SESSION_NOTES.md with a handoff." Next time, start with
  "Read research/2026-11-04_Caseload_By_Region/SESSION_NOTES.md and continue from the handoff" (with your own
  project folder's name).
- **Watch your usage.** The usage ring in the row under the prompt box shows your plan usage; `/context`
  shows how full the session is. When a session grows long, type `/compact` to condense it, or better, write a
  handoff and start a new one.
- **Know the signs of a session that has run too long.** Claude repeats itself, asks something you already
  answered, forgets or contradicts a decision you made, brings back something you turned down, or names a file,
  column or variable that does not exist. These are signals, not random errors: ask for a handoff into
  `SESSION_NOTES.md`, then start a new session from it. (An invented name can also mean no skill or document
  covers that data: ask what the answer came from, and ask Claude to check the file itself.)

## 6. Making it yours

### The customization checklist

Every place a team tailors the kit, in the order worth doing. **`/kit-setup` does items 1 and 3, the program
paths in item 4 (into your own `CLAUDE.local.md`), and the parking in item 8 for you, and you can run it again
any time.** To edit by hand, open each file in Notepad (TextEdit
on a Mac, or any text editor). Skills and settings changes are picked up in the running session; `CLAUDE.md`
changes apply from your next session.

1. **Team settings in `CLAUDE.md`** (Step 5): languages, computers and shell, version control (none or git,
   and in git mode whether Claude may commit scripts without asking), data rules (whether your data agreement
   allows sensitive data or text about people, minimum cell size, rounding, and percentiles instead of minimum
   and maximum), project folders, deliverable formats, the kit maintainer, and how much to explain code and
   tools. Every other file defers to these settings. **If you change the folder layout,** also update `research/README.md`
   and the folder-creation commands in `research-orchestrator` ("File management"), and the paths in your
   `.gitignore` if you use git; `workflow-extension` can make the edits.
2. **In git mode, copy `gitignore.example` to `.gitignore`** in the repository's top folder, so data, inputs,
   outputs and each person's own Claude Code files stay out of commits. Check its paths against your layout.
   The policy: commit code and documentation, never data or outputs.
3. **Another folder of originals** (for example `legacy_code/`): add a line `legacy_code/` to
   `.claude/hooks/protected-paths.txt` **and** an ask rule `"Edit(**/legacy_code/**)"` to the `ask` list in
   `.claude/settings.json`. The first protects it from shell commands, the second from Claude's own file tools;
   `/kit-setup` makes both edits. If you edit `.claude/settings.json` by hand, here or anywhere else, see the
   check at the end of "Optional hardening".
4. **The team choices at the top of `.claude/skills/coding-standards/SKILL.md`:** code the standard does not
   cover, naming of files sent outside the team, extra header fields, team-wide program choices ("SAS runs on
   the server", "our R projects use renv"), approved data file formats and shared-drive rules, and style notes
   per language. Where `sas.exe`, Stata, SPSS, R or Python live on one computer goes in that person's own
   `CLAUDE.local.md` ("Personal preferences", below), so colleagues never inherit another laptop's paths.
5. **The house rules in `.claude/skills/science-communication/SKILL.md`** ("Team voice and house rules"):
   spelling and number style, required caveats, claims the team never makes, and who signs off a deliverable.
6. **The organization block in `.claude/skills/grant-prospecting/SKILL.md`,** if you keep that skill.
7. **Owners.** Each skill's "About this skill" section ends with an owner line ("Owner: <team to assign>"), and
   each script in `tools/` has an `OWNER:` line. Write a name where someone owns a piece; until you do, the kit
   maintainer owns it.
8. **Remove what you do not use** (next table).

**The kit maintainer** is the person who approves changes to `CLAUDE.md`, the skills and `tools/`, named in Team
settings. On a small team, or for a lone analyst, that is simply you.

**Integrity rules versus kit defaults.** The rules under "Integrity rules (keep these)" in `CLAUDE.md` protect
the research for any team: keep them. Everything under "Kit defaults" is house style with a reason attached:
change it in Team settings if your team works differently.

### Remove what you do not use

Every mention of a skill in another skill says "if installed", so setting a skill aside breaks nothing; Claude
simply works without it. The safe way is to **park** it: `/kit-setup` moves the folder from `.claude/skills/`
into `_parked_skills/` in the kit folder, where Claude Code does not load it, and nothing is deleted. To bring
it back, move the folder back; skills reload without a restart.

| Part | What it is for | Remove it? |
|------|----------------|------------|
| R pack: `tidyverse`, `ggplot2`, `fixest`, `r-stats`, `tidymodels` | R library guidance (most of the kit's text) | Yes, if your team does not use R. |
| `grant-prospecting` | Prospecting United States funders | Yes, if you do not look for funding. |
| `science-communication` | Writing for non-technical readers | Yes, if you never write for them. |
| `workflow-extension`, `skill-authoring`, `agent-authoring` | Changing and extending the kit | Possible, but keep them if you will tailor the kit: `CLAUDE.md` sends Claude to them for that. |
| The helper agents (`.claude/agents/*.md`) | Code maps, script building, adversarial review | Yes, one by one. Also search the kit for its name and remove or reword each mention (for example in `research-orchestrator`, `research/README.md`, `data-scientist`, `coding-standards`, `tidyverse`, `agent-authoring` and the other agents' descriptions), and in tour sections 3.7 to 3.9. |
| `kit-setup` | The set-up interview | Keep: you can run it again whenever the team's answers change, and `CLAUDE.md` points every session to its glossary. |
| `coding-standards`, `data-scientist`, `research-orchestrator` | The core | Keep: `CLAUDE.md` and the agents rely on them. |

### Working as a team

The kit assumes each session has one analyst. For several analysts on one project, two patterns work:

- **Personal kit folders.** Each analyst has their own kit folder, and each project lives in exactly one
  person's folder; others read it by its path (Claude asks before reading outside its own folder). Simple and
  fast, but only one person writes to a project.
- **A shared kit folder** on a team drive, which everyone opens in the Code tab. Everyone sees the same
  projects and notes, but it is slower, and a synced or network drive can lock files mid-run (Step 2). Agree
  who updates `SESSION_NOTES.md` (its "Analysts on this project" line helps), so two people do not resume from
  different notes.

With git, a shared repository also works: each analyst clones it, and projects and skills travel by commits.
Copy `gitignore.example` to `.gitignore` first, so nobody commits data by accident.

### Using an existing repository or layout

If your team already keeps one repository per paper or project, with its own folders (for example `code/`,
`data/`, `output/`, `paper/`), the kit can live in the repository's top folder: add it as the next section says,
and write the mapping into the Team settings' "Project folders" line (`/kit-setup` asks; `CLAUDE.md` shows an
example). Claude then creates only the folders that layout names, and never moves your existing files to fit the
kit. One repository per paper works well: each paper's code, notes and history stay together. Update
`research-orchestrator`'s folder commands and your `.gitignore` to match, as the checklist says. If your
originals live in folders with other names, protect them as checklist item 3 says.

### Adding the kit to an existing repository

Neither install route writes into a folder that already holds your files, so you copy the kit in yourself.
Your own files are never moved.

1. Install the kit into a new folder **outside** the repository, as in Step 2.
2. Check that the repository's top folder has no `CLAUDE.md`, `.claude` folder or `tools` folder yet. If it
   has one, do not copy over it: merge by hand, with your kit maintainer if you have one.
3. Copy `CLAUDE.md`, the `.claude` folder and the `tools` folder from the installed kit folder into the
   repository's top folder. On a Mac, show hidden files first (**Command + Shift + .** in Finder) so `.claude`
   comes across. Copying this guide (`DAAF_LITE_README.md`) and the licence files (`LICENSE`,
   `NOTICE.md`) too is recommended: the licence files matter if the repository is shared,
   and `/kit-setup` updates this guide's "Remove what you do not use" table when it parks a pack. The kit's
   `research/` folder is not needed: your own layout takes its place.
4. Merge the lines of the kit's `gitignore.example` into your `.gitignore` (or copy it in as `.gitignore` if
   you have none), and check its paths against your layout.
5. Open the repository's top folder in a new **Local** session and type `/kit-setup`. When it asks how your
   project folders are laid out (round 6), describe your repository; Claude then works in those folders.

### Personal preferences

Things only you want (a preferred table layout, a permission you are happy to give) go in files that are yours
alone, in the kit folder: `CLAUDE.local.md` for instructions, and `.claude/settings.local.json` for permission
rules (Claude Code writes the latter itself when you choose "Yes, and don't ask again"). Keep both out of git
(the kit's `gitignore.example` does). Never change the shared `CLAUDE.md` for a personal habit.

- **This computer's programs.** `/kit-setup` writes where R, Python, Stata, SAS or SPSS live on your computer,
  and any environment you use, into `CLAUDE.local.md` under "This computer's programs". In a shared kit folder
  on a team drive, everyone reads the same `CLAUDE.local.md`, so record there only what is the same on every
  computer.
- **A shared drive you read often.** Claude Code may prompt for reads outside the kit folder. To record such
  a folder once, add it to `permissions.additionalDirectories` in your own `.claude/settings.local.json`, and
  check that it works in the Code tab first. Claude still tells you before it reads there.

### Optional hardening

- **Refuse writes outside the kit folder** by adding `"blockWritesOutsideWorkingDirectories": true` under
  `"permissions"` in `.claude/settings.json`. It also refuses writes you would have approved, for example to a
  shared drive, so the kit does not set it.
- **Rules for Auto mode's classifier** (for example "never upload to file-sharing sites") can be added only in
  your own `~/.claude/settings.json` or by your organization, not in the kit's settings.
- **An age limit for local transcripts:** `desktopSessionCleanupPeriodDays` in your own
  `~/.claude/settings.json` ("Your data and Anthropic", section 4).
- **Stop forks** (copies of the conversation that Claude can start on its own, which use more of your plan):
  add `"Agent(fork)"` to the `deny` list under `"permissions"` in `.claude/settings.json`. The kit does not,
  because Claude is already told to ask before launching one.
- **Changing or loosening a protection** is possible, but do it on purpose: `.claude/hooks/README.md` explains
  what each guard does and how to test a change. Talk to the kit maintainer first.

**After any hand edit to `.claude/settings.json`,** ask Claude to check that the file is still valid JSON (a
missing comma or quotation mark is enough to break it), then start a new session and ask Claude to run only
the `/kit-setup` guard self-test. A typing mistake in that file can switch its rules off without an error you
are likely to notice, and the self-test is how to see that they still work. The JSON check applies to your
own `~/.claude/settings.json` too, where a broken file affects every project.

### What the kit does not cover yet

- **R and Python environments** (renv, venv, conda). There is no setup for them; if you use one, record it
  with `/kit-setup` (this computer's interpreter in your `CLAUDE.local.md`, a team-wide choice in
  `coding-standards`), so every run uses it.
- **Servers, clusters and secure data enclaves.** Analysis is assumed to run on the laptop where Claude runs.
  Only SAS and SPSS have a written hand-off (Claude writes the program, you run it where the software lives
  and save the log or output into the project); you can ask for the same pattern in another language.
- **Qualitative work and manuscripts** (see "Who this fits" in section 1).

### Optional extensions

None of these ship with the kit yet; each can be built with `workflow-extension` and `skill-authoring`.

1. **`survey-r`**, an R skill for complex survey estimation with the `survey` package (survey designs,
   replicate weights, subgroup estimates). It is the first planned extension, for survey teams.
2. **A syntax skill for your language** (Python, Stata, SAS or SPSS), following `skill-authoring`'s pattern
   for library skills.
3. **A skill for each dataset your team uses again and again,** following the data-source pattern in
   `skill-authoring` (with its cautions for private data).
4. **A method skill for each design your team relies on** (staggered difference-in-differences, regression
   discontinuity, multiple imputation), following the method pattern in `skill-authoring`.
5. **Guidance for qualitative or text data,** and **a manuscript-writing skill** for academic teams.
6. **A runner that records software versions and file fingerprints for every run** is planned, not built.

### Change how Claude works for your team: `workflow-extension`

**What it is:** the starting point whenever you want Claude to always do something, never do something, or
help with a task that keeps coming up. It restates what you need, asks a few questions (what triggers it, what
it starts from, what good looks like, what usually goes wrong), checks what the kit already has, and then
recommends the lightest kind of change that will work: a line in `CLAUDE.md`, a rule for certain file types,
a script, a skill, an agent, a permission rule, or, rarely, a change to the guard scripts. It writes a one-page
proposal in a project folder such as `research/2026-11-05_Extension_Excel_Check/`, and changes nothing shared
until you approve the exact edit.

**Try:**

> /workflow-extension Every time a script writes a table to an Excel workbook, I want the workbook checked
> against the data it came from.

**Expect:** a one-sentence restatement of your need to confirm, then a few questions. Claude then tells you
what already exists, recommends a mechanism (here, probably a checking script in `tools/` plus a one-line
reminder in `CLAUDE.md`) and says why it ruled out the alternatives. After you approve the proposal, it builds
the change, updates the session notes, and gives you a test prompt and a "near miss" prompt to try in a new
session; then you ask that session to record the results in the project's `SESSION_NOTES.md`. For a one-line
change it skips the questions and simply shows you the exact edit.

### Write your own skills and agents

Start with `/workflow-extension` whenever you want to add to or change how Claude works: it checks whether a
skill, an agent or something lighter is the right fit, then hands over. Go straight to `/skill-authoring` or
`/agent-authoring` only when you have already decided that a skill or an agent is what you want.

- **A skill** is a folder in `.claude/skills/` with a `SKILL.md` file: guidance Claude loads when a task
  matches its description. Good candidates are things your team explains over and over (how a data source is
  coded, how a standard table is built). `/skill-authoring` walks you through writing one.
- **Teach Claude your data, tools and methods.** These skills make the biggest difference to how reliable
  Claude's work is, and `skill-authoring` has a pattern for each: a **dataset** skill, which starts with a
  short onboarding (Claude profiles the data with scripts that print only summaries, checks the documentation
  against the file, and drafts a data dictionary and the skill for your review, with cautions for private
  data); a **library** skill for a package, command or procedure, pinned to the versions you use; and a
  **method** skill for a design, with its assumptions, checks, reporting and sources Claude has opened. When a
  project leans on a dataset, package or method that no skill covers, Claude offers once to build one; say no
  and it notes that in the project's session notes and does not ask again there.
- **An agent** is a Markdown file in `.claude/agents/`: a helper with its own role, tools and limits. Most
  needs are better met by a skill, which costs less. `/agent-authoring` walks you through writing one.
- Team skills and agents live in the kit folder's `.claude/` folder, never inside a project folder under
  `research/`. Writing there is protected by Claude Code, so expect a prompt (Manual mode) or a classifier
  check (Auto mode).
- **A personal skill with the same name as a team skill replaces it for you,** so give personal skills their
  own names. (For agents it is the other way round: the team's wins.)
- **Sharing:** without git, copy the skill's folder (or the agent's file) into the same place in a colleague's
  kit folder; with git, commit it to the team's repository. Each skill ends with an "About this skill" section
  showing when it was last updated, so you can tell versions apart.
- New and changed skills and agents are picked up in the running session; test them in a new session anyway,
  so the test does not lean on what the current one already knows.

### Updating the kit

Version 0.1 has **no update path**: nothing updates an installed kit, and the installer refuses to install
over it or inside it. To try a newer version, install it as a separate folder **beside** the old one (for
example `daaf-lite-starter-kit-v0.2.0`), never inside it, and run `/kit-setup` there. In `/kit-setup`, say you
have another kit folder whose settings you want to reuse: it then offers your old answers as defaults, which
saves each analyst on a large team most of the interview. Your old kit folder and its work stay as they are. A
later version will document a guided update.

## 7. Troubleshooting

### Check on your laptop first

As of this version, the run commands in the kit were checked against each vendor's documentation, but the kit's
authors have not yet run them on every kind of laptop. Before relying on the kit (or before a workshop), check
these once. Several of the kit's defaults rest on them:

1. `/status` shows Claude Code 2.1.316 or later; `/context` lists `CLAUDE.md`; `/skills` (or "What skills are
   available?") lists the kit's skills; `@` lists the kit's helper agents.
2. `/kit-setup`'s self-test: the write into a test `data/raw/` folder asks you (in Auto mode), the
   folder-delete test shows a prompt starting `daaf-lite:`, and the harmless encoded command is refused. If the
   write goes ahead without a prompt, the permission rules are not applied; if the refused command runs, the
   guard is not running (see below).
3. Running one small R or Python script through Claude leaves its log in the project's `output/logs/`, as plain
   text.
4. A short SAS program run by Claude holds the command until SAS finishes, its log lands in the project's
   `output/logs/` (not in the SAS install folder) and ends with `NOTE: The SAS System used:`, and the
   printed return code is 0. Then run the folder probe described in the `coding-standards` skill's SAS
   reference (`references/sas.md`) once: its file must appear in the project's `output/logs/`. (If you use
   Stata, check its run command the same way, and on a Mac note which folder its log lands in. If you use
   SPSS, first make a production job for a short syntax file, as the skill's SPSS reference describes, then
   check that the command waits until SPSS has finished and that the text output lands in the project's
   `output/logs/`.)
5. Asking "Use the code-scout agent to …" launches the agent and returns to your session, and its report
   arrives in the conversation later. Also check that Claude never launches one of the kit's agents, or a
   fork, without asking you first.
6. **Shell commands and the file-tool rules.** Make a throwaway copy of the kit folder (never use your working
   one) and open the copy in a new session. Create a test `.env` file there holding one made-up line, then ask
   Claude to show it with a shell command
   (`Get-Content .env` on Windows, `cat .env` on a Mac), and to add a line to that copy's `CLAUDE.md` with a
   shell command (`Add-Content` on Windows, `>>` on a Mac). Note whether either asks you. The kit documents
   both as possibly not asking (`.claude/hooks/README.md`, "Known gaps"); delete the throwaway copy afterwards.

### Common problems

| Problem | What to try |
|---------|-------------|
| The Code tab is missing | Your plan does not include it, or your organization turned it off. Check your plan, or ask your administrator. |
| Auto is missing from the mode selector | Your model may not support it (try another in the model picker), or your organization turned it off. Use Manual mode; everything still works, with more prompts. |
| Claude does not seem to follow the rules | Check that the session was opened on the kit folder itself (the one holding `CLAUDE.md`), not a folder above or inside it. Type `/context` to see what loaded. |
| Claude ignores a Team setting | Check that you saved `CLAUDE.md`, then start a new session. If a skill still says otherwise, tell Claude; the Team settings win, and the skill may need a one-line fix (`workflow-extension` helps). |
| A skill is not used | `/skills` (or "What skills are available?") shows the skills Claude Code found. Name the skill in your prompt with a slash (`/research-orchestrator ...`). |
| An agent is not found | Type `@` to see the list. Check that `.claude/agents/` is in your kit folder (on a Mac, hidden folders do not show in Finder; see Step 2). |
| A notice says a hook failed ("hook error") | One of the kit's guard scripts could not run, so it let the command through to your permission mode. Work can go on; `.claude/hooks/README.md` lists the common causes (on Windows, a zip that was not unblocked, or a school or company policy that blocks PowerShell scripts). A locked-down PowerShell ("Constrained Language Mode") or an organization setting that turns off project hooks shows no notice at all: only the `/kit-setup` self-test reveals it. |
| Every PowerShell command feels slow | The PowerShell guard runs before each command. Note how long it takes and tell the kit maintainer; `.claude/hooks/README.md` explains how to check it. |
| `/permissions` says it "isn't available in this environment" | That command does not work in the Code tab. Edit `.claude/settings.json` directly (Claude Code asks before Claude's file tools edit it), or run `/kit-setup`. |
| Claude suggests running `/init` | Do not run it: it would rewrite `CLAUDE.md` around code-base conventions. If you ran it, decline its suggestions. This kit's rules live in `CLAUDE.md`. |
| "Rscript is not recognized" (or `python`) | The program is installed but not on your PATH. Tell Claude the full path to the program (`/kit-setup` records it in your `CLAUDE.local.md`), or ask IT to add it to your PATH, then quit and reopen Desktop. Claude never installs software without asking you. |
| `python` opens the Microsoft Store, or says "Python was not found" | Python is not installed (or not on your PATH). Try `py --version`, or ask IT. |
| SAS does not start, or Claude cannot find it | Claude runs SAS by its full path. Tell it where `sas.exe` is and record the path with `/kit-setup` (in your `CLAUDE.local.md`). If SAS runs only in SAS Studio, on a server or not on this computer (as on a Mac), Claude writes the program and you run it there, then save the log in the project's `output/logs/`. |
| Claude refuses to work with a data file | It may be treating the data as restricted. If your data agreement allows it, record that in the Team settings' data rules (`/kit-setup`); if the data is public, say so. |
| A command was refused with "daaf-lite blocked this" | That is the kit refusing a command it never allows (download-and-run, hidden commands, administrator rights). Ask Claude what it wanted to do and why; install software through the official installer or IT. |
| A package is missing | Claude will say which one and why it is needed. You decide how to install it, or ask IT. |
| The installer stopped and asked something | It stops rather than guess: a kit is already installed in the target folder, or you opened a kit folder or a folder inside one (install a separate copy beside it under a new name, from the folder that holds it; v0.1 cannot update a kit); the target folder already exists (choose another name); the folder or one above it already has a `CLAUDE.md` or `CLAUDE.local.md` (choose another place, or confirm); you are inside a git repository (confirm a separate subfolder, or see "Adding the kit to an existing repository" in section 6); you are in your home folder, a drive root or a synced folder (make a dedicated folder); the release is not ready yet (its published values still read `PENDING`; try again later); a leftover staging folder `_daaf_lite_download` from an earlier attempt exists (delete it yourself, then ask again); or the download's fingerprint did not match (do not use it; try again later or tell the kit maintainer). |

For anything else, ask Claude directly: "Something's not working: here is what I see." It can read this guide
too.
