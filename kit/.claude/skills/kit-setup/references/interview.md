# The kit-setup interview: commands, questions and the text each answer writes

Read this before round 0. Ask one round per message and wait for the answer. Show the default (on a re-run,
the current value from Team settings) with every question, and accept "keep it". Quote Team settings keys by
their bold names, exactly as they appear in `CLAUDE.md`.

## Contents

- Round 0: facts about this computer
- Rounds 1 to 10: the questions
- Writing the answers (exact forms)
- Checking settings.json
- Moving skill folders

## Round 0: facts about this computer

These commands only read. Run the set for the shell you have: if you have the PowerShell tool you are on
Windows, so use PowerShell (even if Bash also exists); otherwise use Bash (macOS). Say in one sentence what the
commands check before running them.

**Windows (PowerShell tool).** Which programs are on the PATH:

```powershell
$PSVersionTable.PSVersion.ToString(); foreach ($c in 'git', 'Rscript', 'py', 'python') { $x = Get-Command $c -ErrorAction SilentlyContinue | Select-Object -First 1; if ($x) { "$c : $($x.Source)" } else { "$c : not found" } }
```

Then run `git --version`, `Rscript --version` and `py --version` (or `python --version`) only for the ones
found. If `python` is found only under `...\WindowsApps\`, that is the Microsoft Store shortcut, not Python:
report "Python not installed" and do not run it. Then the usual install folders:

```powershell
Get-ChildItem -Path "$env:ProgramFiles\R", "$env:LOCALAPPDATA\Programs\R" -Directory -ErrorAction SilentlyContinue | Select-Object -ExpandProperty FullName; Get-ChildItem -Path $env:ProgramFiles -Directory -Filter 'Stata*' -ErrorAction SilentlyContinue | Select-Object -ExpandProperty FullName; "SAS 9.4 found: $(Test-Path -LiteralPath 'C:\Program Files\SASHome\SASFoundation\9.4\sas.exe')"; Get-ChildItem -Path "$env:ProgramFiles\IBM" -Filter stats.exe -Recurse -Depth 3 -ErrorAction SilentlyContinue | Select-Object -ExpandProperty FullName
```

**macOS (Bash tool).** First check whether Apple's developer tools are installed, because without them the
`git` and `python3` in `/usr/bin` are placeholders that open an install dialog when run:

```bash
sw_vers -productVersion; xcode-select -p 2>/dev/null || echo "Apple developer tools: not installed"; for p in git python3 Rscript; do command -v "$p" || echo "$p: not found"; done
```

Run `git --version` or `python3 --version` only if the path found is not in `/usr/bin`, or `xcode-select -p`
printed a folder. Run `Rscript --version` if it was found. Then the usual install folders:

```bash
ls -d /Library/Frameworks/R.framework/Resources/bin/Rscript /Applications/Stata* /Applications/Stata/*.app "/Applications/IBM SPSS Statistics"* 2>/dev/null
```

SAS has no Mac version, so on a Mac SAS work uses the hand-off in
`.claude/skills/coding-standards/references/sas.md`. Report the facts in a few lines before round 1, in plain
words: say "found, and Claude can start it by name" rather than "on the PATH", and explain the PATH (glossary)
only if a program was found but is not on it.

## Rounds 1 to 10: the questions

**Round 1. Data agreement (a precondition, so it comes first).**
Ask: "Will you use data about people that is not public (restricted, confidential or licensed data, or text
about people you could identify, such as interview transcripts or case notes)? If so, has your data agreement,
ethics board or security office confirmed that this AI service may process it?"
Choices: (a) public or non-sensitive data only; (b) yes, and it is allowed for: *which data, under which
agreement*; (c) not checked yet, or not sure.
Default: (c).
Under (c), add: "Then sensitive data waits until you have checked. A good question for your data office is:
'May we send column names, summaries and short excerpts of this data to Anthropic's Claude service for
analysis help, under our current agreement?' The README's 'Your data and Anthropic' section says what the
service receives."
Under (b), ask who confirmed it and when, and record their words, not your summary.

**Round 2. Disclosure rules** (they apply to data about people that is not public).
Ask: "What is the smallest count you may print or save? Do published numbers need rounding? Should profiles of
restricted data show the 1st and 99th percentiles instead of the minimum and maximum?"
Defaults: flag any count below 10 and ask; no rounding; percentiles yes. After answer (a) in round 1, say the
defaults are fine for public data and offer to skip.

**Round 3. Languages.**
Ask: "Which of these does your team use, most used first: R, Python, Stata, SAS, SPSS, Excel, or something
else?" Default: what round 0 found, in that order.
If the answer includes a language other than R, say in one sentence: "The kit's skills for specific packages
cover R only, so for <language> I'll work from general knowledge and say so; you can teach me your team's
<language> commands with a skill later, and I'll suggest it at the end."

**Round 4. Computers.**
Ask: "Does your team work on Windows, on Macs, or both?" Default: this computer's system.

**Round 5. Versions.**
Ask: "How should the kit keep old versions of your scripts: lettered copies, or git?" Explain both in plain
words: "Lettered versions: once a script has run, a change is saved as a new file (`03_merge_a.R`, then
`03_merge_b.R`), so every version stays on disk. It needs no extra software. Git is a version-control program
that many programmers and research teams use: a script keeps one name, and git keeps every saved snapshot of it
(a 'commit'), so any result can be traced to the exact version that made it. If you don't already use git, or
aren't sure what it is, choose lettered versions; you can switch later."
Default: lettered (or git, if Team settings already say git). If round 0 found no git, say git mode needs git
installed, which is the user's or IT's job, never this skill's.
If git: ask "Should Claude save snapshots (commits) of your scripts without asking each time? Either way it
commits only scripts and documentation, never data or outputs." Default: no. Then explain a push and ask:
"A 'push' sends your commits to a shared copy of the repository, for example on GitHub, where colleagues can
see them. Should Claude Code ask you before every push? I'd recommend yes." Default: yes. Yes adds two ask
rules (see "Writing the answers").
If git and the kit folder has no `.gitignore`, mention the kit's `gitignore.example` and that
`research-orchestrator` proposes a `.gitignore` when the first project is set up; do not create one here.

**Round 6. Folders and originals.**
Ask: "Keep the standard project layout, `research/YYYY-MM-DD_Topic/` with its subfolders as in
`research/README.md`? Or does your team keep work another way (for example one repository per paper)?" Then:
"Inside this kit folder, are there other folders of originals I should never change without asking (for example
`legacy_code/` or `shared_data/`)? `data/raw/` and `inputs/` are already protected."
Defaults: keep the layout; no extra folders.
For a different layout, write the user's mapping in their words, and offer to protect the folders in it that
hold raw data or the user's own files. Say plainly: "The kit's guard skips its folder-delete prompt only in
`scripts/scratch/` (Claude still asks you first, as the rules say); with another probe folder, deleting a whole
folder there will show the kit's prompt each time."
Each extra folder must be a folder name or a relative path inside the kit folder (no `..`, no drive letter or
leading `/`, no `*`). Say that a protected folder name applies wherever a folder of that name appears.

**Round 7. Deliverables and roles.**
Ask, in one message: "What do you hand over: Word documents, Excel workbooks, slides, PDF, HTML or Markdown?
Who approves changes to these rules and skills (a name or a role; for a lone analyst, that is you)? And how
much should Claude explain code and computer terms (such as git or the PATH): the first time each comes up, or
only when asked? (Either way, ask me any time a word is unfamiliar.)"
Defaults: CSV or Excel tables, PNG figures and Markdown drafts; the user; the first time.

**Round 8. Optional packs.**
Ask: "Keep the R pack (`tidyverse`, `ggplot2`, `fixest`, `r-stats`, `tidymodels`)? Keep `grant-prospecting`
(finding United States funders)? Parking a pack moves it to `_parked_skills/`, where Claude stops loading it;
nothing is deleted and you can move it back."
Defaults: keep the R pack if R is in round 3's answer, otherwise suggest parking it; keep `grant-prospecting`.
If `_parked_skills/` already holds packs, offer to restore each.

**Round 9. Program paths and environments.**
Ask: "Here is where I found your programs: ... Are these right? Is anything installed somewhere else, or run on
a server?" Then explain and ask: "Some teams give each project its own private set of package versions, so
that updating a package for one project cannot break another: a 'virtual environment' or 'conda environment'
in Python, or 'renv' in R. Do you use one? If you're not sure, you probably don't, and that's fine."
If a program was found but cannot be started by name, explain in one sentence: "Windows (or your Mac) looks for
programs in a list of folders called the PATH; this one is installed elsewhere, so I'll record its full
location instead." Never offer to change the PATH: that is the user's or IT's job.
Default: the paths round 0 found; nothing for programs not found.
Sort the answer into two parts. **This computer's paths** (where Rscript, Stata or `sas.exe` is installed here,
a venv on this laptop) go into `CLAUDE.local.md` in the kit folder, which is this person's own file (the kit's
`gitignore.example` keeps it out of git), so a colleague's computer never inherits them. **Team-wide choices**
that hold on every computer ("SAS runs on the server", "our R projects use renv") go into the `coding-standards`
bullet. If the kit folder is shared on a team drive, say that everyone opening it reads the same
`CLAUDE.local.md`, so record there only what is the same on every computer, or leave paths out and let Claude
ask.

**Round 10. Permission mode (advice only; nothing is written).**
Explain in about four sentences: "Claude Code has permission modes, picked in the selector under the prompt
box; they decide how often it stops to ask you before acting. This kit is designed for **Auto**: routine steps
run without prompts, a separate automatic checker that Claude Code runs (the 'classifier') reviews the rest
against what you asked for, and the kit's own prompts (changing originals, deleting folders outside scratch,
installing software, discarding git work, and Claude's own file tools reading credential files or editing the
kit's rules) still come to you,
while download-and-run, hidden commands and administrator requests are refused. **Manual** asks before every
edit and command; it is the fallback, and everything in the kit works there too. Bypass permissions is
switched off by the kit, and Claude's auto memory is off, so nothing is remembered between sessions except the
files you see."
Then: "Pick **Auto** in the mode selector if it is there; the Code tab remembers the choice for this folder. If
it is missing, the model may not support it or your organization may have turned it off; use Manual
meanwhile." A project cannot set the mode, so this round writes nothing.

## Writing the answers (exact forms)

Edit only what the answer changes. If the user keeps a default, leave that line exactly as it is (its
"not set" means the default holds), **except** "Version control" and "Data rules" (a), which always get an
explicit value, because Claude is told to ask about them while they say "not set", and "Project folders",
whose kept default is written out as the table below shows. Keep the bold key names and
the trailing explanation of each line unchanged. Write the user's own words for free-text answers.

The table shows the text after each bold key name. Values are in double quotes; copy them without the quotes.

| Key (bold name in `CLAUDE.md`) | Fresh kit (before) | After (examples) |
|---|---|---|
| **Set up** | "not yet. Type /kit-setup to fill in …" | "set up 2026-12-03 with /kit-setup. Type /kit-setup to fill in …" (only "not yet" changes) |
| **Languages, most used first** | "not set (default: the language the user is working in)." | "Stata, R." |
| **Computers and shell** | "not set (default: …); it picks the form of the run commands …" | "Windows, where Claude uses PowerShell; it picks the form of the run commands …" (or "macOS, where Claude uses Bash", or "both: Windows, where Claude uses PowerShell, and macOS, where Claude uses Bash") |
| **Version control** | "not set (default: none, with lettered versions; …). Write git here …" | "none, with lettered versions (chosen 2026-12-03). Write git here to use git mode …", keeping the rest of the line; or "git (git mode; see "Script versions")." |
| **Commit scripts without asking** | "no (default) \| yes. Either way, …" | "no. Either way, …" or "yes. Either way, …" |
| **Data rules** | "not set. (b) to (d) apply …" | "recorded 2026-12-03. (b) to (d) apply …" |
| (a) **Data agreement** | the question, then "Until answered: no; …" | Answer (a): "public or non-sensitive data only: no restricted or confidential data and no text about identifiable people." Answer (b): "allowed for <which data>, under <which agreement> (confirmed by <who>, <date>); anything else: no." Answer (c): "not checked yet. Until the team checks: no restricted or confidential data and no text about identifiable people; ask once when data looks restricted." |
| (b) **Minimum cell size** | "… until set, flag any count below 10 and ask." | "… 11; flag smaller counts and ask." |
| (c) **Rounding** | "… until set, none." | "… round published counts to the nearest 5." |
| (d) **Percentiles** | "… until set, yes." | "… yes." or "… no: print the minimum and maximum." |
| **Project folders** | "not set (default: research/YYYY-MM-DD_Topic/ …). For another layout, …" | Kept: delete "not set (default: " and its closing parenthesis, so the line states the layout. Changed: the user's mapping sentence, in their words |
| **Deliverable formats** | "not set (default: …)." | "Word reports and Excel tables; coding-standards shows the conversion." |
| **Kit maintainer** | "not set (default: the user)." | "the team's methods lead." (a name or a role, as the user gives it) |
| **Explaining code and tools** | "default: explain each code concept, and each computing or Claude Code term, …" | "only when asked." |

**`.claude/hooks/protected-paths.txt`**: one line per extra folder, lower-case, forward slashes, ending in
`/`, for example `legacy_code/`. Above the new lines, add one comment line `# added by /kit-setup YYYY-MM-DD`.

**`.claude/settings.json`**, at the end of `permissions.ask` (after the current last entry, which needs a
comma added):

- For each extra folder: `"Edit(**/<folder>/**)"`, with the folder name spelled as it is on disk, for example
  `"Edit(**/legacy_code/**)"`.
- For the push checkpoint (git mode, answer yes): `"Bash(git push *)"` and `"PowerShell(git push *)"`. Both
  forms, because the kit cannot know which shell tool a team member's computer gives Claude. Mention that a
  push spelled with options before `push` (`git -C <folder> push`) is not matched; the classifier and the
  instruction "never push unless asked" cover that case.

**`CLAUDE.local.md`** (this computer's paths): if the file does not exist, create it with the content below. If
it exists, replace only its "This computer's programs" section, or add the section at the end, and leave
everything else in it unchanged. For example:

```markdown
# This computer's programs

Recorded with /kit-setup on 2026-12-03, on a Windows laptop: Rscript
`C:\Program Files\R\R-4.5.1\bin\Rscript.exe`; Stata `C:\Program Files\Stata19\StataSE-64.exe`; python on
the PATH, no environment; SAS and SPSS not installed (use the hand-off).
```

**`coding-standards` "Program paths and environments"** (team-wide choices only, and only if the user gave
one): replace the italic marker `_not filled in._` and the first sentence after it (from "Record team-wide
choices only" up to the closing parenthesis of its example) with the answer, keeping the rest of the bullet,
for example:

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

Check first that the destination does not exist; then move one folder per command.

- Windows: `New-Item -ItemType Directory -Force _parked_skills | Out-Null; Move-Item -LiteralPath .claude\skills\tidyverse -Destination _parked_skills\tidyverse`
- macOS: `mkdir -p _parked_skills && mv .claude/skills/tidyverse _parked_skills/tidyverse`
- To restore: `Move-Item -LiteralPath _parked_skills\tidyverse -Destination .claude\skills\tidyverse`, or
  `mv _parked_skills/tidyverse .claude/skills/tidyverse`.

Never use `-Force` or an overwrite flag on the move itself.
