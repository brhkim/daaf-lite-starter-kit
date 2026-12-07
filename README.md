# daaf-lite-starter-kit

**A research starter kit for Claude Code in the Claude Desktop app.** It is a folder of plain-text files that a
research team installs once. You open it in the Desktop app's **Code tab**, in a **Local** session (one that runs
on your own computer, with your own files). The files teach Claude to work as a careful research collaborator:

- you lead
- your original files stay untouched
- analysis is saved as scripts before it runs
- every version is kept
- Claude says what it actually checked

A small set of protections makes Claude Code ask you, or refuse, before the few actions that can destroy work or
change your computer. Claude is the AI model that does the work; Claude Code is the app that runs Claude, shows
you permission prompts and enforces the kit's rules.

**Who it fits:** social science research teams doing quantitative work in R, Python, Stata, SAS or SPSS. That
includes academic, government, nonprofit and think tank teams, on Windows or macOS, with or without git, from
one analyst to a small team. Qualitative analysis and manuscript writing are not its focus yet.

**Deciding for a team?** Read three parts of the kit's guide, `DAAF_LITE_README.md`. They are the "If you are
deciding for a team" box in section 2, "Your data and Anthropic" in section 4, and "Working as a team" in
section 6.

**Sensitive data:** the kit is not built for it. Use it only if your data agreement allows this AI service to
process it. Sensitive data here means two things. The first is data about people that is not public, numbers or
text, identifiable or de-identified. The second is restricted or confidential data, licensed data included. By
"data agreement" the kit means
whatever governs your data. That can be a data use agreement or license, an ethics or IRB approval, or a ruling
by your privacy or security office.

**Status:** `v0.1.0-rc.2` is a **pre-release for testing** (a release candidate). Its run commands for R,
Python, Stata, SAS and SPSS were checked against each software maker's documentation. They have not yet been
run on every kind of laptop. An update to a later version keeps your Team settings and your edits (see "Update
it").

## Install it

You need the Claude Desktop app with the Code tab, which comes with a paid Claude plan. Your computer needs
Windows 10 or later, or macOS 13 or later. You do not need administrator rights, git or Node.js.

### Option 1: let Claude install it

1. Install Claude Desktop, sign in, and open the **Code** tab. Choose a **Local** session. If your laptop does
   not let you install apps, ask IT to install Claude Desktop for you.
2. Make an empty folder for your research work, for example `C:\Work\Research` on Windows or `~/Research` on a
   Mac. If your laptop does not let you create a folder there, a new folder inside your user folder, such as
   `C:\Users\<you>\Research`, is fine. Keep it out of synced folders such as OneDrive, iCloud, Dropbox or Box.
   On work laptops, Documents and Desktop are often synced even when the path does not say so, so do not put the
   folder there. If you are unsure whether a folder is synced, ask IT. Do not use your home folder itself
   (`C:\Users\<you>` on Windows, `/Users/<you>` on a Mac).
3. Open that folder with the folder control beside the environment selector (**Open folder…**).
4. Read the note on permission prompts just below, then paste this message:

   > Install the research starter kit for me by following
   > https://github.com/brhkim/daaf-lite-starter-kit/blob/main/INSTALL_FOR_AGENTS.md

**What the permission prompts are.** While Claude installs the kit, Claude Code may stop and show you a box
with a command and **Yes** / **No**. That box is a permission prompt. Before each one, Claude says in one
sentence what the command does. The installer's commands only do these things:

- download the kit and check its fingerprint
- look at which folders exist
- unpack the kit into a new folder
- delete its own temporary download folder, after asking you

Choose **Yes** if Claude's sentence matches one of those. Choose **No** if a command mentions installing
software, administrator rights or your existing files, and ask Claude why. Saying No stops that step and breaks
nothing. How many prompts you see depends on the permission mode, which the kit's guide explains (Step 4). In
Manual mode, the mode where Claude Code asks before every step, expect one per step.

Claude explains what it will do and waits for your yes. It downloads the release with its own shell commands.
It checks the file's fingerprint (its SHA-256 hash) against the published one. Then it unpacks the kit into a
**new** subfolder. It never runs anything from the download, and it stops and asks rather than overwrite
anything. When it is done, open the new folder in a **new session** and type `/kit-setup`. The installer never
installs inside or over a kit that is already there. To update an installed kit, see "Update it" below.

### Option 2: install it yourself

1. From the [Releases page](https://github.com/brhkim/daaf-lite-starter-kit/releases), download
   `daaf-lite-starter-kit-<version>.zip` and `SHA256SUMS.txt`.
2. If you can, check the fingerprint. On Windows, run
   `Get-FileHash -Algorithm SHA256 .\daaf-lite-starter-kit-<version>.zip` in PowerShell. On a Mac, run
   `shasum -a 256 daaf-lite-starter-kit-<version>.zip` in Terminal. The result must equal the line in
   `SHA256SUMS.txt` (letter case does not matter).
3. On Windows, right-click the zip, choose **Properties**, tick **Unblock**, and click OK, before unzipping.
4. Unzip it into a folder of your own. It holds one folder, `daaf-lite-starter-kit`. On a Mac, check that the
   hidden `.claude` folder came across: in Finder, press **Command + Shift + .** to show hidden files. Never
   unzip it over a folder that already holds your files. To add the kit to a repository you already have, see
   the next section.
5. In the Code tab, open the `daaf-lite-starter-kit` folder itself in a new session, and type `/kit-setup`.

If your network blocks downloads from GitHub, a colleague or your IT department can download the zip and
`SHA256SUMS.txt` and pass them on. Check the fingerprint as in step 2 before you unzip.

### Adding the kit to an existing repository

Your team may already keep one repository (a folder whose history git keeps) per paper or project. The kit can
live in that repository's top folder. Neither route above writes there, so you copy the kit in yourself. Your
own files are never moved.

1. Install the kit into a new folder **outside** the repository, with either option above.
2. Check that the repository's top folder has no `CLAUDE.md`, `.claude` folder or `tools` folder yet. If it has
   one, do not copy over it. Merge by hand instead, with your kit maintainer if you have one.
3. Copy these from the installed kit folder into the repository's top folder:
   - `CLAUDE.md`, the `.claude` folder and the `tools` folder
   - `.gitattributes`. If your repository already has one, add the kit's lines to it. Without them, a teammate
     on Windows can silently lose one of the kit's guards.
   - `KIT_VERSION.txt` and `MANIFEST.sha256`, so a later update can tell which kit files you changed

   On a Mac, show hidden files first, as in Option 2, step 4: `.claude` and `.gitattributes` are both hidden.
   Copying the kit's guide (`DAAF_LITE_README.md`) and the license files (`LICENSE`, `NOTICE.md`) is also
   recommended. The license files matter if the repository is shared. `/kit-setup` updates the guide's "Remove
   what you do not use" table when it parks a pack. You do not need the kit's `research/` folder: your own
   layout takes its place.
4. Merge the lines of the kit's `gitignore.example` into your `.gitignore`, or copy it in as `.gitignore` if you
   have none. Check its paths against your layout.
5. Open the repository's top folder in a new **Local** session and type `/kit-setup`. When it asks how your
   project folders are laid out, describe your repository (for example `code/`, `data/`, `output/`, `paper/`).
   Claude then works in those folders.

## Update it

If you installed an earlier version, Claude can update your kit for you. In the Code tab, start a new **Local**
session and open **your kit folder itself**: the one with `CLAUDE.md` in it, not the folder above it. Then paste:

> Update my research kit by following
> https://github.com/brhkim/daaf-lite-starter-kit/blob/main/UPDATE_FOR_AGENTS.md

Claude downloads the new version and a fresh copy of the version you have, and checks both fingerprints. It
compares them with your kit to find the files you changed. Then it shows you one plan and changes nothing until
you say yes. Your Team settings, your own edits, your research projects and your own files are kept. Before
anything changes, Claude copies every file it will replace into a backup folder, so the update can be undone.
Expect a few permission prompts in Auto mode, and about twenty in Manual mode. The kit's guide
(`DAAF_LITE_README.md`, "Updating the kit") has the details.

You can also update by hand. Install the new version as a separate folder beside the old one, and run
`/kit-setup` there. Tell it you have another kit folder whose answers you want to reuse. Then move your
`research/` projects across, and copy any skills you wrote and your `CLAUDE.local.md`.

## AI assistants: start here

If a user asked you to install this kit, read `INSTALL_FOR_AGENTS.md` at
`https://raw.githubusercontent.com/brhkim/daaf-lite-starter-kit/main/INSTALL_FOR_AGENTS.md` and follow it
exactly. A web summary is enough to begin. Run no command before the user's yes in its step 1; its step 2 then
saves the exact copy with your shell. Do not clone this repository; it is not the kit.

If a user asked you to update an installed kit, work only from a session opened in the kit folder itself. Read
`UPDATE_FOR_AGENTS.md` at `https://raw.githubusercontent.com/brhkim/daaf-lite-starter-kit/main/UPDATE_FOR_AGENTS.md`
and follow it exactly. A web summary is enough to begin. Run no command before the user's yes in its step 1;
its step 2 then saves the exact copy into the kit's temporary folder.

## What is inside

- `CLAUDE.md`, the working agreement Claude reads at the start of every session. It holds the integrity rules,
  your Team settings, and kit defaults you can change.
- Skills, which are guidance Claude loads when a task calls for it. They cover:
  - the working method and methods advice
  - coding standards for each language
  - writing for non-technical readers
  - an optional R pack and funder prospecting
  - extending the kit yourself
- Helper agents that map existing code, build and run scripts, and try to break a result.
- `/kit-setup`, a short interview that fills in your Team settings, keeps or parks the optional packs, and shows
  the protections working.
- `.claude/settings.json` and two small guard scripts, which are the protections below.
- `DAAF_LITE_README.md`, the kit's guide, written in the order of a first demo.

## What is enforced, and what is not

The kit is designed for Claude Code's **Auto** permission mode. In Auto mode, routine steps run without
prompts. The classifier, a separate check that Claude Code runs, reviews the other steps against your request.
The kit works in **Manual** mode too, with more prompts.

**Claude Code asks you, in every mode (Auto included):**

1. Claude changing anything in `data/raw/`, `inputs/` or another protected folder.
2. A shell command that overwrites, moves or deletes an existing original, workbook, Word document or slide deck.
3. Deleting a whole folder outside `scripts/scratch/`.
4. Installing, updating or removing software.
5. Git commands that can throw away work.
6. Changing PowerShell's script policy (`Set-ExecutionPolicy`).
7. Claude's own file tools reading `.env`, `.Renviron`, `~/.Renviron` or `~/.netrc`, or editing `CLAUDE.md`,
   `.claude/settings.json` or `.claude/hooks/`. (A shell command that does the same may not ask.)
8. Only if `/kit-setup` added it: `git push` (the push checkpoint).

**Claude Code refuses:**

1. Downloading code and running it straight away.
2. Hidden (encoded) commands.
3. Requests for administrator rights (`sudo`, `su`, `runas`, `gsudo`, "Run as administrator").
4. Web fetches from four paste and file-drop sites (pastebin.com, paste.ee, transfer.sh, 0x0.st).
5. Bypass permissions mode, which the kit switches off.

**Instructions only** (Claude follows them, but nothing enforces them):

- saving code to files and running it with a log
- lettered versions or git mode
- small, deliberate looks at data
- the data agreement
- asking before method changes
- saying what was checked
- never printing credentials
- anything a script does once it runs

**Does anything stop data leaving your organization?** Everything Claude reads goes to Anthropic (see "Your
data" below). Beyond that, the kit does not block uploads in general. Its only related rule stops Claude's
web-fetch tool from opening the four paste and file-drop sites; a shell command that uploads to them is not
refused. In Auto mode, Claude Code's classifier blocks sending sensitive data to outside services by default. In Manual
mode, you approve each command yourself.

If a guard fails, it lets the command through to your permission mode instead of blocking your work. The full
list of checks is in the kit's `.claude/hooks/README.md`. The kit's guide (`DAAF_LITE_README.md`) has the same
lists, with their caveats.

## Your data

Claude Code sends what Claude reads to Anthropic's service: file contents, command output, column names and
summaries. The kit keeps data looks small and profiles data with saved scripts. It keeps Claude's auto memory
off, so Claude saves no notes of its own between sessions. It asks you to check your data agreement before any
sensitive data comes near it. Each computer also keeps full transcripts of its sessions, with no time limit
unless you set one. The kit's guide (`DAAF_LITE_README.md`, "Your data and Anthropic") explains what is sent
and kept.

## This repository is not the kit

The kit is the `kit/` folder, packaged with two generated files as each release's zip. This repository has no
`CLAUDE.md` or `.claude/` folder at its top level, on purpose. Opening a clone or the source download in Claude
Code gives you no kit. Install from a release.

## License and attribution

Distributed under the MIT License: see `LICENSE`. Portions are adapted from DAAF (Data Analyst Augmentation
Framework) by Open Augments, which releases them here under the MIT License. The kit came to Claude Code by way
of the GitHub Copilot version of the same kit; you do not need GitHub Copilot to use it. `NOTICE.md` gives the
details.

## Problems and suggestions

Open an issue at https://github.com/brhkim/daaf-lite-starter-kit/issues. Say which computer you use (Windows or
Mac), which permission mode, and the Claude Code version (`/status` in the Code tab). Never paste data,
credentials or file contents you are not allowed to share.

Maintainers: `dev/RELEASING.md` describes how a release is built and published.
