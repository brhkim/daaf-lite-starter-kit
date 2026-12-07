# Plain words: a glossary of the terms this kit uses

Many people who use this kit write research code but are new to Claude Code. Some have never needed git,
environment variables or the PATH. This file gives one plain definition for each term Claude is likely to use
while setting up and working. That keeps explanations accurate and the same every time. It is written for
Claude, and people can read it too.

## How to use it

- **The first time a term comes up in a session, explain it in one plain sentence,** just before or just after
  using it. Then say why it matters for what the user is doing now. For example: "Rscript isn't on your PATH,
  the list of folders Windows looks in when you type a program's name. So I'll use its full location instead."
- **During `/kit-setup`, and in any session while "Set up" in `CLAUDE.md` says "not yet", explain every term
  the first time it comes up.** The Team setting "Explaining code and tools" may not be chosen yet. If the user
  says they are comfortable with these terms, explain less, but still define the kit's own words (ask rule,
  guard, protected folder, parking), as `kit-setup`'s "Plain words throughout" says.
- **In those sessions, say once: "Tell me whenever I use a word you don't know."** `/kit-setup` already says
  this in its first message, so do not say it again there.
- **Whenever the user seems unsure of a term, explain it,** whatever the Team setting says.
- **Otherwise, follow the Team setting "Explaining code and tools"** in `CLAUDE.md`. Its default is to explain
  a term the first time it comes up. The other choice is to explain only when asked.
- **Never talk down, and do not stack definitions.** Explain one term at a time, at the moment it matters.
  Offer more ("Want me to say more about git?") rather than giving a lesson nobody asked for.
- **A term missing from this list:** explain it the same way, from general knowledge. The kit's own terms
  (under "This kit's own words") have meanings that general knowledge will not supply, so use these.

## Claude Code and the Desktop app

- **Claude:** the AI model that does the work. Claude Code is the app that runs it, asks your permission and
  applies the kit's rules.
- **Claude Code:** the app in the Code tab of the Claude Desktop app that runs Claude. It works in one folder on
  your computer, where Claude reads files, writes files and runs commands with your permission.
- **Local session:** a session that runs on your own computer, with your own files. You get one by choosing the
  **Local** environment when you start a session.
- **Session:** one conversation in the Code tab, opened on one folder. A new session starts fresh: Claude
  remembers only what is written in files, such as `CLAUDE.md` and session notes.
- **Context:** everything Claude has read or said in the current session. As it fills, Claude gets slower and
  less sharp, and older parts are condensed ("compacted") and can lose detail. `/context` shows how full it is,
  and this is why the kit suggests one task per session.
- **Slash command:** a word typed after `/` at the start of a message, such as `/kit-setup` or `/status`. It
  starts a skill or a built-in command.
- **Permission prompt:** the box where Claude Code asks you before Claude acts, with choices such as Yes and
  No. Saying No is always fine.
- **Permission mode:** how often Claude Code asks you, chosen in the selector under the prompt box. There are
  four:
  - **Manual mode** asks before every command and every file change.
  - **Accept edits mode** lets file changes through and still asks before most commands.
  - **Auto mode** lets routine steps run. A separate check, the classifier, reviews the rest against what you
    asked for, and blocks risky actions by default.
  - **Bypass permissions mode** would remove every prompt. This kit switches it off.
- **Classifier:** in Auto mode, a separate check that Claude Code runs to judge whether an action fits what you
  asked for. Routine steps, such as writing scripts in your project, skip it. It is not you and not this kit: the
  kit's own prompts always come to you.
- **Skill:** a folder of written guidance in `.claude/skills/` that Claude reads when a task calls for it. Examples
  are how your team writes scripts, or how to choose a statistical method. Skills are instructions, not programs.
- **Helper agent (Claude Code's documentation says "subagent"):** a second Claude that the main session sends
  off with a written brief to do one job, then report back. It starts without the session's history and uses
  more of your plan, so Claude asks before launching one.
- **Custom agent:** a helper agent your team writes.
- **Fork:** a copy of the current conversation that Claude can start to work on a side task. Like a helper
  agent, it uses more of your plan.
- **Workflow (in the Desktop app):** a Claude Code feature, also called a dynamic workflow, that runs several
  helper agents for one task inside a session. It uses more of your plan, so Claude asks before starting one.
- **Plan usage:** how much of your Claude subscription's allowance you have used. Long sessions and helper agents
  use more. It is counted in **tokens**, small pieces of text of about three-quarters of a word each.
- **Auto memory:** a Claude Code feature that saves notes between sessions on its own. This kit turns it off, so
  nothing is remembered that you cannot see in a file.
- **Tool:** an action Claude can take, such as reading a file, editing a file or running a command in
  PowerShell or Bash. "Claude's own file tools" means its read and edit actions, as opposed to commands.
- **Web fetch:** Claude Code's tool for reading a web page. It usually hands Claude another model's summary, not
  the page itself. So a quotation or figure from it is checked on the page before it is used.
- **`/status`, `/context`, `/skills`, `/compact`:** built-in commands. They show the version and plan, show how
  full the session is, list the skills, and condense a long session.

## Files that steer Claude

- **`CLAUDE.md`:** the working agreement Claude reads at the start of every session in this folder. It holds the
  integrity rules, your Team settings and the kit's defaults, as plain text any text editor opens.
- **`CLAUDE.local.md`:** your own notes for Claude on this computer only, such as where Stata is installed. In
  git mode, the kit's `gitignore.example` keeps it out of git, so colleagues never inherit your computer's
  details.
- **Team settings:** the block in `CLAUDE.md` that records your team's choices, such as languages, data rules,
  and git or not. `/kit-setup` fills it in.
- **`.claude` folder:** the folder that holds the kit's skills, helper agents, settings and guards. Its name
  starts with a dot, so Finder on a Mac (and sometimes Windows) hides it until you show hidden files.
- **`.claude/settings.json`:** the file that holds the kit's permission rules and switches, such as auto memory
  off and Bypass permissions mode off. Claude Code itself applies it, so its rules hold whatever Claude decides.
  It is not the same as Team settings, which live in `CLAUDE.md`.
- **Permission rule:** a line in `.claude/settings.json` that makes Claude Code always ask you (an **ask rule**)
  or always refuse (a **deny rule**). Each covers one kind of action, such as changing a file in `data/raw/`.
- **Guard (Claude Code calls it a hook):** one of the kit's two scripts that check each command before it runs:
  `guard.ps1` for PowerShell, `guard.sh` for Bash. It asks you, or refuses, before a few costly commands; if it
  breaks, it lets the command through to your permission mode.

## This kit's own words

- **Kit folder:** the top folder of the kit, the one that holds `CLAUDE.md`. Open this folder itself in the Code
  tab, or the kit does not load. Claude Code's own help calls this folder the project folder; in this kit, a
  project folder is one piece of work under `research/`.
- **`DAAF_LITE_README.md` (the kit's guide):** the full guide to the kit for people, from setup to
  troubleshooting. The kit has other README files, so name this one by its file name.
- **Project folder:** one folder per piece of work, under `research/` by default, for example
  `research/2026-11-04_Caseload_By_Region/`. It has the same subfolders every time, and Team settings may map
  another layout.
- **Originals:** your own data, documents and existing code. Claude never changes them without your approval;
  it works on copies.
  Every existing workbook, Word document and slide deck counts as an original too, even one a script made.
- **Protected folder:** a folder whose files count as originals, so Claude Code asks you before Claude changes
  them. `data/raw/` and `inputs/` are protected, and `/kit-setup` can add more. They are listed in
  `.claude/hooks/protected-paths.txt`.
- **Protections:** the kit's permission rules and its guards, together. The rules need no script and keep
  working; a guard is a script, so it can fail open (below).
- **Kit prompt:** a permission prompt that the kit's protections raise. A guard's prompt starts `daaf-lite:`
  and says what the command would do; an ask rule's prompt looks like an ordinary one.
- **Fails open:** what a broken guard does. It lets the command through to your permission mode instead of
  blocking your work. On a locked-down Windows computer, it does so silently.
- **Scratch folder:** `scripts/scratch/` in a project, or the probe folder Team settings name, for throwaway
  test scripts and temporary files. Nothing in it is ever reported, and the guard skips its folder-delete prompt
  only in `scripts/scratch/`, though Claude still asks you first.
- **Probe:** a throwaway test script in the scratch folder, for trying something out. It is never the source of
  a reported number.
- **Lettered versions:** the kit's way to keep every version without git. A script that has run is never edited;
  a change is saved as the next letter (`03_merge_a.R`, then `03_merge_b.R`).
- **Git mode:** the alternative to lettered versions: scripts keep one name, and git (below) records each
  version. Each run of a changed script comes from a commit, and Claude asks before each commit unless Team
  settings say otherwise.
- **Log:** the file that captures everything a script printed when it ran, saved in the project's
  `output/logs/`. It is the record of what a number came from.
- **Out of date (outputs):** outputs made by later scripts from an earlier version of a script that has since
  changed. Claude reruns those later scripts before reporting their results.
- **Clean rerun:** rerunning the scripts behind the reported results, in step order, before results are handed
  over or shared. Claude copies the current logs and outputs first, then compares the new numbers with the old.
- **Profile script:** a script that prints a summary of a data file, such as its columns, counts and missing
  values. It lets Claude understand the data without reading its rows.
- **Data dictionary (`data/DATA_DICTIONARY.md`):** a project's note of what each column means, its units and its
  missing-value codes. It is written as the data is learned.
- **Onboarding a dataset:** a short, scripted first look at a new dataset: its structure, contents, keys, coded
  values and what each column means. It is checked against the documentation and confirmed with you. It always
  ends in a data dictionary and, for data the team uses again and again, a skill.
- **Dataset, library and method skills:** skills that teach Claude what your team knows: one dataset's codes and
  quirks, one package's details for your versions, or one method's assumptions, checks and reporting. Claude
  offers to help build one when a project leans on something no skill covers.
- **Skill candidates:** the section of a project's session notes that records each such offer and its outcome
  (built, declined or later). It keeps Claude from asking again and again.
- **Session notes (`SESSION_NOTES.md`):** a running note in each project folder, so a later session or a
  colleague can pick up. It records the question as first asked, what was done, decided and left to do, and the
  caveats found.
- **Handoff (session notes):** the part of `SESSION_NOTES.md` written before a session ends or grows long. It
  says what a new session should read first and the single next step.
- **Brief:** the written instructions the main session gives a helper agent. It states the goal, the files, the
  decisions already made, where to write and what to report back.
- **Briefing:** the summary Claude writes at the end of substantial work. The outcome comes first, then findings,
  files and decisions needed.
- **Data agreement:** a data use agreement or license, an ethics or IRB approval, or a ruling by your privacy or
  security office. Team settings must record that it allows Anthropic's AI service before Claude works with
  data about people that is not public (numbers or text, even de-identified). The same holds for restricted,
  confidential or licensed data. Public text about people, such as news articles, does not need it, but Claude
  still reads it only in short excerpts.
- **Minimum cell size:** the smallest count a table may show, so that small groups cannot identify people.
- **Skill pack, parking:** a group of optional skills, such as the R pack or `grant-prospecting`. Parking one
  moves it to `_parked_skills/`, where Claude stops reading it. Nothing is deleted, and it can be moved back.
- **Kit maintainer:** the person who approves changes to the kit's rules and skills for the team.
- **SAS or SPSS hand-off:** the route for software Claude cannot run here, such as SAS on a server and usually
  SPSS. Claude writes the program, and you run it where the software lives. You then save the log or output
  into the project for Claude to read.
- **Update (of the kit):** moving your kit folder to a newer release while keeping your Team settings and your
  own edits. Claude does it only by following `UPDATE_FOR_AGENTS.md` from the kit's repository, which shows you
  the plan first.
- **Backup folder:** a folder such as `_update_backup_2026-12-03/` that an update makes in your kit folder. It
  holds an exact copy of every file the update replaced or moved, and the update's report (`UPDATE_REPORT.md`).
  Claude never deletes it.
- **Fingerprint list (`MANIFEST.sha256`):** a file in the kit folder that lists the SHA-256 fingerprint of every
  file in the release you installed. An update compares your files with it, and with a fresh, checked download
  of that release, to tell which kit files you changed.

## Computers, folders and programs

- **Terminal, shell, command:** a terminal is a text window where you type commands instead of clicking.
  **PowerShell** is the shell on Windows, and **Bash** (or zsh) on a Mac. Claude runs commands in one of them for
  you, and in Manual mode each one appears in a permission prompt.
- **File path:** a file's address. A **full path** starts from the drive or the top of the disk
  (`C:\Work\data.csv`, `/Users/you/Work/data.csv`); a **relative path** starts from the current folder, and
  Windows writes `\` between folders where a Mac writes `/`.
- **PATH:** the list of folders the computer searches when you type a program's name, such as `Rscript`. If a
  program's folder is not on it, Claude uses the program's full path (recorded in `CLAUDE.local.md`); changing
  the PATH is a job for you or IT, never Claude.
- **Environment variable:** a named setting the computer passes to every program it starts. Examples are
  `R_LIBS_USER` (where R keeps packages) and an API key. Claude may check that one exists but never prints its
  value, because some hold passwords.
- **Credentials file:** a file that holds passwords or keys, such as `.env`, `.Renviron` or `.netrc`. Claude
  Code asks you before Claude's own file tools open one, and Claude never prints what is in it.
- **Package (library):** add-on code for R, Python, Stata and the like (`dplyr`, `pandas`, `reghdfe`).
  **Installing** one changes your computer, so Claude asks first and never installs on its own.
- **Virtual environment (Python `venv` or conda) and `renv` (R):** a project's own private set of package
  versions, so that one project's updates cannot break another. If you are not sure whether you use one, you
  probably do not; Anaconda's default "base" environment counts as none.
- **Administrator rights:** permission to change the whole computer, such as installing system software or
  changing security settings. The kit refuses any request for them.
- **SHA-256 fingerprint (hash):** a long code computed from a file's exact contents. If one byte changes, the code
  changes, so a matching code shows that a download is exactly what was published.
- **Hidden files:** files and folders whose names start with a dot (`.claude`, `.gitignore`). File browsers hide
  them by default.

## Version control and git

- **Version control:** keeping every version of your files, with who changed what and when. Lettered versions do
  this by hand; git does it with a program.
- **Git:** free version-control software, common among programmers and research teams. It needs installing (on a
  Mac it comes with Apple's developer tools), and the kit works fine without it.
- **Repository ("repo"):** a folder whose history git keeps.
- **Staging:** choosing which changed files go into the next commit (`git add`). The kit stages and commits files
  by name, so nobody else's changes are swept in.
- **Commit:** a saved snapshot of chosen files in git's history, with a short message. In git mode, every reported
  result comes from committed code. The commit in the log ties each number to one version.
- **Push:** sending commits to a shared copy of the repository, on GitHub or a server, where colleagues can see
  them. The kit's git mode never pushes unless you ask.
- **`.gitignore`:** a file listing what git must never record, such as data and outputs. The kit ships a starter,
  `gitignore.example`.
- **Discarding work:** some git commands, such as `git reset --hard`, throw away changes that were never
  committed, with no undo. Claude Code asks you before any of them.
- **GitHub:** a website that hosts git repositories. The kit itself is published there; your work never goes
  there unless your team sets that up.
