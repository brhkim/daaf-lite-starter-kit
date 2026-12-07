# The kit-setup interview: commands, questions and the text each answer writes

Read this before round 0. Ask one round per message and wait for the answer. Show the default with every
question (on a re-run, the current value from Team settings), and accept "keep it". Quote Team settings keys by
their bold names, exactly as they appear in `CLAUDE.md`.

The quoted words in each round are what to say, in words close to these, in short sentences. Define each term
in the sentence that uses it, from the glossary.

## Contents

- Round 0: facts about this computer
- Rounds 1 to 10: the questions
- Writing the answers (exact forms)
- Checking settings.json
- Moving skill folders

## Round 0: facts about this computer

These commands only read. Run the set for the shell you have. If you have the PowerShell tool, you are on
Windows, so use PowerShell, even if Bash also exists. Otherwise use Bash (macOS). Before running the commands,
say in one sentence what they check.

**Windows (PowerShell tool).** Which programs are on the PATH:

```powershell
$PSVersionTable.PSVersion.ToString(); foreach ($c in 'git', 'Rscript', 'py', 'python') { $x = Get-Command $c -ErrorAction SilentlyContinue | Select-Object -First 1; if ($x) { "$c : $($x.Source)" } else { "$c : not found" } }
```

Then run `git --version`, `Rscript --version` and `py --version` (or `python --version`) only for the ones
found. If `python` is found only under `...\WindowsApps\`, that is the Microsoft Store shortcut, not Python.
Report "Python not installed" and do not run it. Then check the usual install folders:

```powershell
Get-ChildItem -Path "$env:ProgramFiles\R", "$env:LOCALAPPDATA\Programs\R" -Directory -ErrorAction SilentlyContinue | Select-Object -ExpandProperty FullName; Get-ChildItem -Path $env:ProgramFiles -Directory -Filter 'Stata*' -ErrorAction SilentlyContinue | Select-Object -ExpandProperty FullName; "SAS 9.4 found: $(Test-Path -LiteralPath 'C:\Program Files\SASHome\SASFoundation\9.4\sas.exe')"; Get-ChildItem -Path "$env:ProgramFiles\IBM" -Filter stats.exe -Recurse -Depth 3 -ErrorAction SilentlyContinue | Select-Object -ExpandProperty FullName
```

**macOS (Bash tool).** First check whether Apple's developer tools are installed. Without them, the `git` and
`python3` in `/usr/bin` are placeholders that open an install dialog when run:

```bash
sw_vers -productVersion; xcode-select -p 2>/dev/null || echo "Apple developer tools: not installed"; for p in git python3 Rscript; do command -v "$p" || echo "$p: not found"; done
```

Run `git --version` or `python3 --version` only if the path found is not in `/usr/bin`, or if `xcode-select -p`
printed a folder. Run `Rscript --version` if it was found. Then check the usual install folders:

```bash
ls -d /Library/Frameworks/R.framework/Resources/bin/Rscript /Applications/Stata* /Applications/Stata/*.app "/Applications/IBM SPSS Statistics"* 2>/dev/null
```

SAS has no Mac version, so on a Mac, SAS work uses the SAS hand-off in
`.claude/skills/coding-standards/references/sas.md`. Report the facts in a few lines before round 1, in plain
words. Say "found, and Claude can start it by name" rather than "on the PATH". Explain the PATH (glossary) only
if a program was found but is not on it.

## Rounds 1 to 10: the questions

**Round 1. Data agreement (a precondition, so it comes first).**
Ask: "First, your data. Will you work with data about people that is not public, or with restricted,
confidential or licensed data? Data about people counts whether it is numbers or text. It counts even when
de-identified, such as interview transcripts or case notes. Licensed data counts whether or not it is about
people. Public text about people, such as news articles, speeches or court records, does not count. I'll still
read it only in short excerpts. Is that yes, no, or not sure?"

- On "no", the answer is (a).
- On "yes" or "not sure", ask: "Has your data agreement confirmed that this AI service may process that data?
  By data agreement I mean a data use agreement or license, or an ethics or IRB approval. It can also be a
  ruling by your privacy or security office. Is that yes, no, or not checked yet?" Yes is answer (b). Anything
  else is (c).
- Under (b), ask: "Which data, under which agreement? And who confirmed it, and when?" Record their words, not
  your summary.

The recorded choices are: (a) public or non-sensitive data only; (b) yes, and it is allowed for: *which data,
under which agreement*; (c) not checked yet, or not sure.
Default: (c).
Under (c), say: "Then that data waits until you've checked, and that's a normal place to start. Until then, I
can work with public or made-up data, or write scripts that you run and read yourself, outside Claude Code. A
good question for your data office is: 'May we send column names, summaries and short excerpts of this data to
Anthropic's Claude service for analysis help, under our current agreement?' The kit's guide,
`DAAF_LITE_README.md`, says what the service receives, in 'Your data and Anthropic'."

**Round 2. Disclosure rules** (they apply to data about people that is not public).
Ask: "Next, three disclosure rules for data about people that is not public. Defaults are in brackets.
1. What is the smallest count you may print or save? [Flag any count below 10 and ask.]
2. Do published numbers need rounding? [No rounding.]
3. Should profiles of restricted data show the 1st and 99th percentiles instead of the minimum and maximum? A
   minimum or maximum is often one person's value, so it can identify them. [Yes.]"

After answer (a) in round 1, say the defaults are fine for public data and offer to skip.

**Round 3. Languages.**
Ask: "Which of these does your team use, most used first: R, Python, Stata, SAS, SPSS, Excel, or something
else?" Default: what round 0 found, in that order.
If the answer includes a language other than R, say: "The kit's library skills, written guidance for specific
packages, cover R only. For <language>,
I'll work from general knowledge and say so. You can teach me your team's <language> commands with a skill
later, and I'll suggest that at the end."
If the answer includes Excel, also say: "I'll read Excel workbooks and write new ones from scripts, so every
number can be traced. The analysis itself happens in a script, not in the workbook."

**Round 4. Computers.**
Ask: "Does your team work on Windows, on Macs, or both?" Default: this computer's system.

**Round 5. Versions.**
Ask, in words close to these:
"Next, how to keep old versions of your scripts. There are two ways:
(a) Lettered versions: after a script has run, each change is saved as a new file, such as `03_merge_b.R`.
(b) Git: a version-control program that keeps every saved snapshot of a script, called a commit.
If you don't already use git, or aren't sure what it is, choose (a). You can switch later. Which would you
like: lettered versions or git?"
If the user asks for more, add that lettered versions need no extra software and keep every version on disk.
With git, a script keeps one name, and any result can be traced to the exact version that made it.
Default: lettered (or git, if Team settings already say git). If round 0 found no git, say that git mode needs
git installed. Installing it is the user's or IT's job, never this skill's.
If git, ask: "In git mode, a changed script is committed before it runs. Either way, Claude commits only
scripts and documentation, never data or outputs. Should Claude save snapshots (commits) of your scripts
without asking you each time?" Default: no.
Then explain a push and ask: "A 'push' sends your commits to a shared copy of the repository, for example on
GitHub, where colleagues can see them. I'd recommend yes here. Should Claude Code ask you before every push?"
Default: yes. Yes adds two ask rules (see "Writing the answers (exact forms)").
If git and the kit folder has no `.gitignore`, mention the kit's `gitignore.example`. Say that
`research-orchestrator` proposes a `.gitignore` when the first project is set up. Do not create one here.

**Round 6. Folders and originals.**
Ask: "Two questions about folders.
1. Keep the standard project layout, `research/YYYY-MM-DD_Topic/` with its subfolders as in
   `research/README.md`? Or does your team keep work another way, for example one repository per paper?
2. `data/raw/` and `inputs/` are already protected. Inside this kit folder, are there other folders of
   originals I should never change without asking, such as `legacy_code/` or `shared_data/`?"

If the user has not seen the standard layout, show its subfolders from `research/README.md` before asking.
Defaults: keep the layout; no extra folders.
For a different layout, write the user's mapping in their words. Offer to protect the folders in it that hold raw
data or the user's own files. Say plainly: "The kit's guard skips its folder-delete prompt only in
`scripts/scratch/`. I still ask you first, as the rules say. With another probe folder, deleting a whole folder
there will show the kit's prompt each time."
Each extra folder must be a folder name or a relative path inside the kit folder: no `..`, no drive letter or
leading `/`, and no `*`. Say that a protected folder name applies wherever a folder of that name appears.
If the user names a folder outside the kit folder, such as a network drive, say: "I can only protect folders
inside this kit folder. For your files elsewhere, my rule never to change your originals still applies, and so
does asking before I read outside this folder. But that is an instruction I follow, not a lock. If you copy the
files into a project's `data/raw/`, Claude Code asks you before Claude changes them."

**Round 7. Deliverables and roles.**
Ask, in one message: "Three short questions about your work.
1. What do you hand over: Word documents, Excel workbooks, slides, PDF, HTML or Markdown?
2. Who approves changes to these rules and skills? A name or a role is fine; for a lone analyst, that is you.
3. How much should I explain code and computer terms, such as git or a file path: the first time each comes
   up, or only when asked?"

Defaults: CSV or Excel tables, PNG figures and Markdown drafts; the user; the first time.

**Round 8. Optional packs.**
Ask: "Two optional skill packs come with the kit. Parking a pack moves it to `_parked_skills/`, where Claude Code
stops loading it. Nothing is deleted, and you can move it back.
1. Keep the R pack, the kit's library skills for R (`tidyverse`, `ggplot2`, `fixest`, `r-stats`, `tidymodels`)?
2. Keep `grant-prospecting`, which finds United States funders?"

Defaults: keep the R pack if R is in round 3's answer, otherwise suggest parking it; keep `grant-prospecting`.
If `_parked_skills/` already holds packs, offer to restore each.

**Round 9. Program paths and environments.**
Ask: "Here is where I found your programs: ... Are these right? Is anything installed somewhere else, or run on
a server?" Then explain and ask: "Some teams give each project its own private set of package versions. That way,
updating a package for one project cannot break another. In Python this is a 'virtual environment' or 'conda
environment', and in R it is 'renv'. If you're not sure, you probably don't use one, and that's fine. Do you use
one?"
If a program was found but cannot be started by name, and you have not already explained the PATH in the
round 0 report, explain: "Windows (or your Mac) looks for programs in a
list of folders called the PATH. This one is installed elsewhere, so I'll record its full location instead."
Never offer to change the PATH: that is the user's or IT's job.
Default: the paths round 0 found; nothing for programs not found.
Sort the answer into two parts:

- **This computer's paths** go into `CLAUDE.local.md` in the kit folder, such as where Rscript, Stata or
  `sas.exe` is installed here, or a venv on this laptop. That file is this person's own: the kit's
  `gitignore.example` keeps it out of git, so a colleague's computer never inherits these paths.
- **Team-wide choices** that hold on every computer ("SAS runs on the server", "our R projects use renv") go into
  the `coding-standards` bullet.

If the kit folder is shared on a team drive, say that everyone opening it reads the same `CLAUDE.local.md`. So
record there only what is the same on every computer, or leave paths out and let Claude ask.

**Round 10. Permission mode (advice only; nothing is written).**
Explain in short sentences, in words close to these. Do not list the kit's prompts and refusals here; the
closing summary lists them. "Claude Code has permission modes. You pick one in the selector under the prompt
box. They decide how often Claude Code stops to ask you before acting.
This kit is designed for **Auto** mode. In Auto mode, routine steps run without asking you. A separate
automatic check that Claude Code runs, called the classifier, reviews the other steps against what you asked
for. The kit's own prompts still come to you, in every mode, and a few commands are always refused. I'll list
both in my summary at the end.
**Manual** mode asks before every edit and command. It is the fallback, and everything in the kit works there
too. The kit switches off Bypass permissions mode. Claude's auto memory is off too, so nothing is remembered
between sessions except the files you see."
Then: "Pick **Auto** in the mode selector if it is there. The Code tab remembers the choice for this folder. If
it is missing, the model may not support it, or your organization may have turned it off. Use Manual
meanwhile. Do you see Auto in the mode selector?" A project cannot set the mode, so this round writes nothing.

## Writing the answers (exact forms)

Edit only what the answer changes. If the user keeps a default, leave that line exactly as it is: its "not set"
means the default holds. There are three exceptions:

- "Version control" and "Data rules" (a) always get an explicit value, because Claude is told to ask about them
  while they say "not set".
- "Project folders" gets its kept default written out, as the table below shows.

Keep the bold key names and the trailing explanation of each line unchanged. Write the user's own words for
free-text answers.

The table shows the text after each bold key name. Values are in double quotes; copy them without the quotes.

| Key (bold name in `CLAUDE.md`) | Fresh kit (before) | After (examples) |
|---|---|---|
| **Set up** | "not yet. Type /kit-setup to fill in …" | "set up 2026-12-03 with /kit-setup. Type /kit-setup to fill in …" (only "not yet" changes) |
| **Languages, most used first** | "not set (default: the language the user is working in)." | "Stata, R." |
| **Computers and shell** | "not set (default: …); it picks the form of the run commands …" | "Windows, where Claude uses PowerShell; it picks the form of the run commands …" (or "macOS, where Claude uses Bash", or "both: Windows, where Claude uses PowerShell, and macOS, where Claude uses Bash") |
| **Version control** | "not set (default: none, with lettered versions; …). Write `git` here …" | "none, with lettered versions (chosen 2026-12-03). Write `git` here to use git mode …", keeping the rest of the line; or "git (git mode; see "Script versions")." |
| **Commit scripts without asking** | "no (default) \| yes. Either way, …" | "no. Either way, …" or "yes. Either way, …" |
| **Data rules** | "not set. (b) to (d) apply …" | "recorded 2026-12-03. (b) to (d) apply …" |
| (a) **Data agreement** | the question, then "Until answered: no; …" | Answer (a): "public or non-sensitive data only: no data about people that is not public (numbers or text, identifiable or de-identified), and no restricted, confidential or licensed data." Answer (b): "allowed for <which data>, under <which agreement> (confirmed by <who>, <date>); anything else: no." Answer (c): "not checked yet. Until the team checks: no data about people that is not public (numbers or text, identifiable or de-identified), and no restricted, confidential or licensed data; ask once when data looks restricted." |
| (b) **Minimum cell size** | "… until set, flag any count below 10 and ask." | "… 11; flag smaller counts and ask." |
| (c) **Rounding** | "… until set, none." | "… round published counts to the nearest 5." |
| (d) **Percentiles** | "… until set, yes." | "… yes." or "… no: print the minimum and maximum." |
| **Project folders** | "not set (default: `research/YYYY-MM-DD_Topic/` …). For another layout, …" | Kept: delete "not set (default: " and its closing parenthesis, so the line states the layout. Changed: the user's mapping sentence, in their words |
| **Deliverable formats** | "not set (default: …)." | "Word reports and Excel tables; coding-standards shows the conversion." |
| **Kit maintainer** | "not set (default: the user)." | "the team's methods lead." (a name or a role, as the user gives it) |
| **Explaining code and tools** | "default: explain each code concept, and each computing or Claude Code term, …" | "only when asked." |

**`.claude/hooks/protected-paths.txt`**: one line per extra folder, lower-case, with forward slashes, ending in
`/`, for example `legacy_code/`. Above the new lines, add one comment line `# added by /kit-setup YYYY-MM-DD`.

**`.claude/settings.json`**, at the end of `permissions.ask`, after the current last entry (which needs a comma
added):

- For each extra folder: `"Edit(**/<folder>/**)"`, with the folder name spelled as it is on disk, for example
  `"Edit(**/legacy_code/**)"`.
- For the push checkpoint (git mode, answer yes): `"Bash(git push *)"` and `"PowerShell(git push *)"`. Add both
  forms, because the kit cannot know which shell tool a team member's computer gives Claude. Mention that a push
  spelled with options before `push` (`git -C <folder> push`) is not matched. The classifier and the instruction
  "never push unless asked" cover that case.

**`CLAUDE.local.md`** (this computer's paths): if the file does not exist, create it with the content below. If
it exists, replace only its "This computer's programs" section, or add the section at the end. Leave everything
else in it unchanged. For example:

```markdown
# This computer's programs

Recorded with /kit-setup on 2026-12-03, on a Windows laptop: Rscript
`C:\Program Files\R\R-4.5.1\bin\Rscript.exe`; Stata `C:\Program Files\Stata19\StataSE-64.exe`; python on
the PATH, no environment; SAS and SPSS not installed (use the hand-off).
```

**`coding-standards` "Program paths and environments"** (team-wide choices only, and only if the user gave
one): replace the italic marker `_not filled in._` and the first sentence after it with the answer. That sentence
runs from "Record team-wide choices only" up to the closing parenthesis of its example. Keep the rest of the
bullet. For example:

```markdown
- **Program paths and environments:** SAS runs on the server (hand-off); the team's R projects use renv.
  Machine-specific paths live in each person's `CLAUDE.local.md` …
```

## Checking settings.json

After writing `.claude/settings.json`, check that it still parses, read-only:

- Windows: `Get-Content -Raw -LiteralPath .claude\settings.json | ConvertFrom-Json | Out-Null; 'settings.json parses'`
- macOS, if `python3` is usable (round 0): `python3 -m json.tool .claude/settings.json > /dev/null && echo "settings.json parses"`
- Otherwise read the file back and check the brackets and commas by eye, and say that the check was by eye.

## Moving skill folders

Check first that the destination does not exist. Then move one folder per command.

- Windows: `New-Item -ItemType Directory -Force _parked_skills | Out-Null; Move-Item -LiteralPath .claude\skills\tidyverse -Destination _parked_skills\tidyverse`
- macOS: `mkdir -p _parked_skills && mv .claude/skills/tidyverse _parked_skills/tidyverse`
- To restore: `Move-Item -LiteralPath _parked_skills\tidyverse -Destination .claude\skills\tidyverse`, or
  `mv _parked_skills/tidyverse .claude/skills/tidyverse`.

Never use `-Force` or an overwrite flag on the move itself.
