# Plain words: a glossary of the terms this kit uses

Many people who use this kit write research code but are new to Claude Code, and some have never needed git,
environment variables or the PATH. This file gives one plain definition for each term Claude is likely to use
while setting up and working, so explanations are accurate and the same every time. It is written for Claude,
and people can read it too.

## How to use it

- **The first time a term comes up in a session, explain it in one plain sentence** before or right after
  using it, then say why it matters for what the user is doing now. "Rscript isn't on your PATH, the list of
  folders Windows looks in when you type a program's name, so I'll use its full location instead."
- **During `/kit-setup`, while "Set up" in `CLAUDE.md` says "not yet", and whenever the user seems unsure of a
  term, explain every term,** whatever the Team setting says: the setting has not been chosen yet, or the user
  is still finding their feet. In those sessions, add once: "Tell me whenever I use a word you don't know."
- **Otherwise, follow the Team setting "Explaining code and tools"** in `CLAUDE.md`: the first time a concept
  comes up (the default), or only when asked.
- **Never talk down, and do not stack definitions.** One term at a time, in the moment it matters; offer more
  ("Want me to say more about git?") rather than giving a lesson nobody asked for.
- **A term missing from this list:** explain it the same way, from general knowledge. The kit's own terms (the
  ones under "This kit's own words") have meanings that general knowledge will not supply: use these.

## Claude Code and the Desktop app

- **Claude Code:** the coding assistant in the Code tab of the Claude Desktop app. It works inside one folder on
  your computer: it can read files, write files and run commands there, with your permission.
- **Session:** one conversation in the Code tab, opened on one folder. A new session starts fresh: Claude
  remembers nothing from earlier sessions except what is written in files, such as `CLAUDE.md` and session
  notes.
- **Context:** everything Claude has read or said in the current session. It has a limit; as it fills, Claude
  gets slower and less sharp, and older parts are condensed ("compacted") and can lose detail. `/context`
  shows how full it is. This is why the kit suggests one task per session.
- **Slash command:** a word typed after `/` at the start of a message, such as `/kit-setup` or `/status`, that
  starts a skill or a built-in command.
- **Permission prompt:** the box where Claude Code asks you before it acts, with choices such as Yes and No.
  Saying No is always fine.
- **Permission mode:** how often Claude Code asks you, chosen in the selector under the prompt box. **Manual**
  asks before every command and every file change. **Accept edits** lets file changes through and still asks
  before most commands. **Auto** lets routine steps run and has a separate checker, the **classifier**, review
  the rest against what you asked for; it blocks risky actions by default. **Bypass permissions** would remove
  every prompt; this kit switches it off.
- **Classifier:** in Auto mode, a separate check that Claude Code runs on actions that are not routine (routine
  steps, such as writing scripts in your project, run without it), to judge whether each fits what you asked
  for. It is not you, and it is not this kit: the kit's own prompts always come to you.
- **Skill:** a folder of written guidance (in `.claude/skills/`) that Claude reads when a task calls for it,
  for example how your team writes scripts or how to choose a statistical method. Skills are instructions,
  not programs.
- **Helper agent (also "subagent"):** a second Claude that the main conversation sends off with a written brief
  to do one job, such as mapping old code, and that reports back. It starts without the conversation's
  history and uses more of your plan, so Claude asks before launching one.
- **Fork:** a copy of the current conversation that Claude can start to work on a side task. Like a helper
  agent, it uses more of your plan.
- **Plan usage:** how much of your Claude subscription's allowance you have used. Long sessions and helper
  agents use more.
- **Auto memory:** a Claude Code feature that saves notes between sessions on its own. This kit turns it off,
  so nothing is remembered that you cannot see in a file.
- **Tool:** one of the actions Claude can take, such as reading a file, editing a file, or running a command
  in PowerShell or Bash. "Claude's own file tools" means its read and edit actions, as opposed to commands.
- **Web fetch:** Claude Code's tool for reading a web page. It usually hands Claude another model's summary of
  the page, not the page itself, so a quotation or figure from it is checked on the page before it is used.
- **`/status`, `/context`, `/skills`, `/compact`:** built-in commands that show the version and plan, show how
  full the session is, list the skills, and condense a long session.

## Files that steer Claude

- **`CLAUDE.md`:** the working agreement Claude reads at the start of every session in this folder: the
  integrity rules, your Team settings and the kit's defaults. Plain text; any text editor opens it.
- **`CLAUDE.local.md`:** your own notes for Claude on this computer only, such as where Stata is installed.
  In git mode, the kit's `gitignore.example` keeps it out of git, so colleagues never inherit your computer's
  details.
- **Team settings:** the block in `CLAUDE.md` that records your team's choices (languages, data rules, git or
  not). `/kit-setup` fills it in.
- **`.claude` folder:** the folder that holds the kit's skills, helper agents, settings and guard scripts. Its
  name starts with a dot, so Finder on a Mac (and sometimes Windows) hides it until you show hidden files.
- **`settings.json`:** the file in `.claude/` that holds the kit's permission rules and switches (auto memory
  off, Bypass mode off). Claude Code itself applies it, so its rules hold whatever Claude decides.
- **Permission rule:** a line in `settings.json` that makes Claude Code always ask you (an **ask rule**) or
  always refuse (a **deny rule**) for one kind of action, such as changing a file in `data/raw/`.
- **Hook, or guard:** a small script Claude Code runs before each command Claude wants to run. This kit's two
  guards (`guard.ps1` for PowerShell on Windows, `guard.sh` for Bash on a Mac or on Windows with Git for
  Windows) ask you, or refuse, before a few costly commands, such as deleting a folder or installing software.
  If a guard breaks, it steps aside rather than block your work.

## This kit's own words

- **Kit folder:** the top folder of the kit, the one that holds `CLAUDE.md`. Open this folder itself in the
  Code tab, or the kit does not load.
- **Project folder:** one folder per piece of work, under `research/` by default (for example
  `research/2026-11-04_Caseload_By_Region/`), with the same subfolders every time. Team settings may map
  another layout.
- **Originals:** your own data, documents and existing code. Claude never changes them; it works on copies.
- **Protected folder:** a folder whose files count as originals, so changing them asks you first. `data/raw/`
  and `inputs/` are protected; `/kit-setup` can add more (listed in `.claude/hooks/protected-paths.txt`).
- **Scratch folder:** `scripts/scratch/` inside a project, for throwaway test scripts and temporary files
  (kept here rather than in the computer's own temporary folder); nothing in it is ever reported.
- **Lettered versions:** the kit's way to keep every version without git. A script that has run is never
  edited; a change is saved as the next letter (`03_merge_a.R`, then `03_merge_b.R`).
- **Git mode:** the alternative to lettered versions, for teams that use git (below). Scripts keep one name,
  and git records each version.
- **Log:** the file that captures everything a script printed when it ran, saved in the project's
  `output/logs/`. It is the record of what a number came from.
- **Profile script:** a script that prints a summary of a data file (columns, counts, missing values) so Claude
  can understand the data without reading its rows.
- **Data dictionary (`data/DATA_DICTIONARY.md`):** a project's note of what each column means, its units and
  its missing-value codes, written as the data is learned.
- **Onboarding a dataset:** a short, scripted first look at a new dataset (its structure, contents, keys and
  coded values, and what each column means), checked against its documentation and confirmed with you. It
  always ends in a data dictionary and, for data the team uses again and again, a skill.
- **Dataset, library and method skills:** the kinds of skill that teach Claude what your team knows: one
  dataset's codes and quirks, one package's or command's details for the versions you use, or one method's
  assumptions, checks and reporting. Claude offers to help build one when a project leans on something no
  skill covers.
- **Skill candidates:** the section of a project's session notes that records each such offer and its outcome
  (built, declined or later), so Claude does not keep asking.
- **Session notes (`SESSION_NOTES.md`):** a running note in each project folder of the question as first
  asked, what was done, decided and left to do, and the caveats found, so a later session or a colleague can
  pick up.
- **Briefing:** the summary Claude writes at the end of substantial work: the outcome first, then findings,
  files and decisions needed.
- **Data agreement:** whatever governs your data (a data use agreement, an ethics or IRB approval, a security
  office's ruling). The kit asks whether it allows sending data details to Anthropic's AI service.
- **Minimum cell size:** the smallest count a table may show, so that small groups cannot identify people.
- **Skill pack, parking:** a group of optional skills (the R pack, `grant-prospecting`). Parking one moves it to
  `_parked_skills/`, where Claude stops reading it; nothing is deleted, and it can be moved back.
- **Kit maintainer:** the person who approves changes to the kit's rules and skills for the team.
- **Hand-off:** for software Claude cannot run here (SAS on a server, usually SPSS), Claude writes the program,
  you run it where the software lives, and you save the log or output into the project for Claude to read.

## Computers, folders and programs

- **Terminal, shell, command:** a text window where you type commands instead of clicking. **PowerShell** is the
  shell on Windows; **Bash** (or zsh) on a Mac. Claude runs commands in one of them for you, and each one
  appears in a permission prompt in Manual mode.
- **File path:** a file's address. A **full path** starts from the drive or the top of the disk
  (`C:\Work\Research\data.csv`, `/Users/you/Work/data.csv`); a **relative path** starts from the current
  folder (`research/2026-11-04_Topic/data/raw/data.csv`). Windows writes `\` between folders, a Mac `/`.
- **PATH:** the list of folders the computer searches when you type a program's name, such as `Rscript`. If a
  program is installed but its folder is not on the PATH, typing its name fails ("not recognized" on Windows,
  "command not found" on a Mac), and Claude uses the program's full path instead (recorded in
  `CLAUDE.local.md`). Changing the PATH is a job for you or IT, never Claude.
- **Environment variable:** a named setting the computer passes to every program it starts, such as
  `R_LIBS_USER` (where R keeps packages) or an API key. Claude may check that one exists but never prints its
  value, because some hold passwords.
- **Credentials file:** a file that holds passwords or keys, such as `.env`, `.Renviron` or `.netrc`. Claude
  Code asks you before Claude's own file tools open one, and Claude never prints what is in it.
- **Package (library):** add-on code for R, Python, Stata and the like (`dplyr`, `pandas`, `reghdfe`).
  **Installing** one changes your computer, so Claude asks first and never installs on its own.
- **Virtual environment (Python `venv` or conda) and `renv` (R):** a project's own private set of package
  versions, so that one project's updates cannot break another. If you are not sure whether you use one, you
  probably do not (Anaconda's default "base" environment counts as none).
- **Administrator rights:** permission to change the whole computer (install system software, change security
  settings). The kit refuses any request for them.
- **SHA-256 fingerprint (hash):** a long code computed from a file's exact contents. If one byte changes, the
  code changes, so a matching code shows that a download is exactly what was published.
- **Hidden files:** files and folders whose names start with a dot (`.claude`, `.gitignore`), which file
  browsers hide by default.

## Version control and git

- **Version control:** keeping every version of your files, with who changed what and when. Lettered versions
  do this by hand; git does it with a program.
- **Git:** free version-control software, common among programmers and research teams. It needs installing (on
  a Mac it comes with Apple's developer tools); the kit works fine without it.
- **Repository ("repo"):** a folder whose history git keeps.
- **Staging:** choosing which changed files go into the next commit (`git add`). The kit stages and commits
  files by name, so nobody else's changes are swept in.
- **Commit:** a saved snapshot of chosen files in git's history, with a short message. In git mode, every
  reported result comes from committed code, so the commit in the log ties each number to one version.
- **Push:** sending commits to a shared copy of the repository (on GitHub or a server), where colleagues can
  see them. The kit's git mode never pushes unless you ask.
- **`.gitignore`:** a file listing what git must never record, such as data and outputs. The kit ships a
  starter, `gitignore.example`.
- **Discarding work:** some git commands (for example `git reset --hard`) throw away changes that were never
  committed, with no undo. The kit asks before any of them.
- **GitHub:** a website that hosts git repositories. The kit itself is published there; your work never goes
  there unless your team sets that up.
