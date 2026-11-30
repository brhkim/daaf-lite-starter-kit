# daaf-lite-starter-kit

**A research starter kit for Claude Code in the Claude Desktop app.** It is a folder of plain-text files that a
research team installs once and opens in the Desktop app's **Code tab**, in a local session. The files teach
Claude to work as a careful research collaborator: you lead, your original files stay untouched, analysis is
saved as scripts before it runs, every version is kept, and Claude says what it actually checked. A small set
of protections makes Claude Code ask you, or refuse, before the few actions that can destroy work or change
your computer. It is adapted from DAAF, the Data Analyst Augmentation Framework, by way of the GitHub Copilot
version of the same kit.

**Who it fits:** social science research teams (academic, government, nonprofit or think tank) doing
quantitative work in R, Python, Stata, SAS or SPSS, on Windows or macOS, with or without git, from one analyst
to a small team. Qualitative analysis and manuscript writing are not its focus yet. It is not built for
sensitive data unless your data agreement allows this AI service to process it.

**Status:** `v0.1.0-rc.1` is a **pre-release for testing**. Its run commands were checked against the vendors'
documentation but have not yet been run on every kind of laptop.

## Install it

You need the Claude Desktop app with the Code tab (a paid Claude plan), on Windows 10 or later or macOS 13 or
later. You do not need administrator rights, git or Node.js.

### Option 1: let Claude install it

1. Install Claude Desktop, sign in, and open the **Code** tab. Choose a **Local** session.
2. Make an empty folder for your research work outside any synced folder, for example `C:\Work\Research` on
   Windows or `~/Research` on a Mac. Not your home folder itself, and not a OneDrive, iCloud, Dropbox or Box
   folder: on work laptops, Documents and Desktop are often synced even when the path does not say so. Open
   it with the project-folder control.
3. Paste this message:

   > Install the research starter kit for me by following
   > https://github.com/brhkim/daaf-lite-starter-kit/blob/main/INSTALL_FOR_AGENTS.md

Claude explains what it will do and waits for your yes. It downloads the release with its own shell commands,
checks the file's fingerprint (its SHA-256 hash) against the published one, and unpacks the kit into a **new**
subfolder. It never runs anything from the download, and it stops and asks rather than overwrite anything.
Expect a few permission prompts, one per step in Manual mode. When it is done, open the new folder in a **new
session** and type `/kit-setup`. The installer never installs inside or over a kit that is already there; a
second, separate copy in a new folder beside it is fine (for example to try a newer release).

### Option 2: install it yourself

1. From the [Releases page](https://github.com/brhkim/daaf-lite-starter-kit/releases), download
   `daaf-lite-starter-kit-<version>.zip` and `SHA256SUMS.txt`.
2. If you can, check the fingerprint: on Windows,
   `Get-FileHash -Algorithm SHA256 .\daaf-lite-starter-kit-<version>.zip` in PowerShell; on a Mac,
   `shasum -a 256 daaf-lite-starter-kit-<version>.zip` in Terminal. The result must equal the line in
   `SHA256SUMS.txt` (letter case does not matter).
3. On Windows, right-click the zip, choose **Properties**, tick **Unblock**, and click OK, before unzipping.
4. Unzip it into a folder of your own. It holds one folder, `daaf-lite-starter-kit`. On a Mac, check that the
   hidden `.claude` folder came across (in Finder, press Command-Shift-. to show hidden files). Never unzip it
   over a folder that already holds your files; to add the kit to a repository you already have, see the next
   section.
5. In the Code tab, open the `daaf-lite-starter-kit` folder itself in a new session, and type `/kit-setup`.

If your network blocks downloads from GitHub, a colleague or your IT department can download the zip and
`SHA256SUMS.txt` and pass them on; check the fingerprint as in step 2 before you unzip.

### Adding the kit to an existing repository

If your team already keeps one repository per paper or project, the kit can live in that repository's top
folder. Neither route above writes there, so you copy the kit in yourself; your own files are never moved:

1. Install the kit into a new folder **outside** the repository, with either option above.
2. Check that the repository's top folder has no `CLAUDE.md`, `.claude` folder or `tools` folder yet. If it has
   one, do not copy over it: merge by hand, with your kit maintainer if you have one.
3. Copy `CLAUDE.md`, the `.claude` folder and the `tools` folder from the installed kit folder into the
   repository's top folder. On a Mac, show hidden files first (**Command + Shift + .** in Finder) so `.claude`
   comes across. Copying the kit's guide (`DAAF_LITE_README.md`) and the licence files (`LICENSE`,
   `NOTICE.md`) too is recommended: the licence files matter if the repository is shared,
   and `/kit-setup` updates the guide's "Remove what you do not use" table when it parks a pack. The kit's
   `research/` folder is not needed: your own layout takes its place.
4. Merge the lines of the kit's `gitignore.example` into your `.gitignore` (or copy it in as `.gitignore` if
   you have none), and check its paths against your layout.
5. Open the repository's top folder in a new **Local** session and type `/kit-setup`. When it asks how your
   project folders are laid out, describe your repository (for example `code/`, `data/`, `output/`,
   `paper/`); Claude then works in those folders.

## AI assistants: start here

If a user asked you to install this kit, download `INSTALL_FOR_AGENTS.md` from
`https://raw.githubusercontent.com/brhkim/daaf-lite-starter-kit/main/INSTALL_FOR_AGENTS.md` with your shell,
read the saved copy, and follow it exactly. Do not clone this repository; it is not the kit.

## What is inside

- `CLAUDE.md`, the working agreement Claude reads at the start of every session: integrity rules, your team's
  settings, and kit defaults you can change.
- Skills for the working method, methods advice, coding standards for each language, writing for non-technical
  readers, an optional R pack and funder prospecting, and skills for extending the kit yourself.
- Helper agents that map existing code, build and run scripts, and try to break a result.
- `/kit-setup`, a short interview that fills in your team's settings, keeps or parks the optional packs, and
  shows the protections working.
- `.claude/settings.json` and two small guard scripts, the protections below.
- `DAAF_LITE_README.md`, the full guide, written in the order of a first demo.

## What is enforced, and what is not

The kit is designed for Claude Code's **Auto** permission mode, where routine steps run without prompts and a
classifier checks the rest against your request. It works in **Manual** mode too, with more prompts.

| Claude Code asks you, even in Auto mode | Refused | Instructions only |
|---|---|---|
| Changing anything in `data/raw/` or `inputs/`; overwriting, moving or deleting an existing original, workbook or Word or PowerPoint file with a shell command; deleting a whole folder outside `scripts/scratch/`; installing, updating or removing software; git commands that can throw away work; changing the computer's script policy (`Set-ExecutionPolicy`); and, when Claude uses its own file tools, reading `.env`, `.Renviron`, `~/.Renviron` or `~/.netrc` and editing `CLAUDE.md`, `.claude/settings.json` or `.claude/hooks/` | Downloading code and running it straight away; hidden (encoded) commands; administrator requests; paste sites; Bypass permissions mode | Saving code to files and running it with a log; lettered versions or git mode; small, deliberate looks at data; the data agreement; asking before method changes; saying what was checked; never printing credentials; anything a script does once it runs |

The credential and kit-file rules cover Claude's own file tools: a shell command that reads or writes those
files goes to your permission mode instead. If a protection script fails, it lets the command through to your
permission mode instead of blocking your work. The full list is in the kit's `.claude/hooks/README.md`, and the
table with its caveats in the kit's `DAAF_LITE_README.md`.

## Your data

Claude Code sends what Claude reads (file contents, command output, column names, summaries) to Anthropic's
service. The kit keeps data looks small and profiles data with saved scripts, keeps Claude's auto memory off,
and asks you to check your data agreement before any restricted data comes near it. The kit's
`DAAF_LITE_README.md` ("Your data and Anthropic") explains what is sent and kept.

## Updating

`v0.1` has no update path. The installer refuses to install inside or over an existing kit. To try a newer
release, install it as a separate copy in a new folder beside the old one (for example
`daaf-lite-starter-kit-v0.2.0`); nothing in the old folder is moved or changed. Updating will be documented in a
later version; see `CHANGELOG.md`.

## This repository is not the kit

The kit is the `kit/` folder, packaged with two generated files as each release's zip. There is no `CLAUDE.md`
or `.claude/` folder at this repository's top level, on purpose: opening a clone or the source download in
Claude Code gives you no kit. Install from a release.

## Licence and attribution

Distributed under the MIT License: see `LICENSE`. Portions are adapted from DAAF (Data Analyst Augmentation
Framework) by Open Augments, which releases them here under the MIT License; `NOTICE.md` gives the details.

## Problems and suggestions

Open an issue at https://github.com/brhkim/daaf-lite-starter-kit/issues. Say which computer (Windows or Mac),
which permission mode, and the Claude Code version (`/status` in the Code tab). Never paste data, credentials
or file contents you are not allowed to share.

Maintainers: `dev/RELEASING.md` describes how a release is built and published.
