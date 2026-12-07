# The kit's guard scripts

This folder holds the kit's two **guards**: small scripts that check every shell command Claude is about to run,
and stop a few costly ones before they happen. (Claude Code calls such scripts "hooks".) The folder holds:

- `guard.ps1`, which checks commands Claude runs with the **PowerShell** tool (Windows).
- `guard.sh`, which checks commands Claude runs with the **Bash** tool (macOS, or Windows with Git for Windows).
  Its checks are in `guard.awk`, which `guard.sh` runs with `awk -f`. The two files work only together.
- `protected-paths.txt`, which lists the folders whose files count as **originals** (your own data, documents
  and existing code, which Claude must not change without asking).
- `tests/`, which holds the test battery: `cases.tsv` (the test cases), `run-tests.ps1` and `run-tests.sh`.

Claude Code starts the right guard for each command, as set in `.claude/settings.json`. A guard can answer in one
of three ways:

- **No opinion** (most commands). The command goes to your **permission mode** as usual: the setting that
  decides how often Claude Code asks you. In Auto mode, Claude Code's **classifier** decides (a separate check
  that Claude Code runs). In Manual mode, you do.
- **Ask.** You see a permission prompt labeled `[settings]` whose text begins `daaf-lite:` and says what the
  command would do. This is a **kit prompt**. It happens in every mode, Auto included, and "Yes, and don't ask
  again" cannot silence it.
- **Refuse.** The command does not run. Claude receives a reason beginning `daaf-lite blocked this`, which tells
  it not to try another way and to explain to you what it wanted.

The guards never approve anything on their own. They look only at the command Claude types, never at what a
script does once it runs.

**They fail open.** If a guard fails, it lets the command through to your permission mode instead of blocking
your work. Usually Claude Code shows a short "hook error" notice, but not always:

- Under a locked-down PowerShell ("Constrained Language Mode"), `guard.ps1` lets commands through silently.
- An organization setting that turns off project hooks (`allowManagedHooksOnly`) stops both guards without a
  word.

The permission rules in `.claude/settings.json` need no script and keep working. The exception is an
organization that also turns off project permission rules (`allowManagedPermissionRulesOnly`). The `/kit-setup`
self-test shows whether the guards and the rules work on a computer.

## What the kit enforces, in short

Together, the guards and the permission rules are the kit's **protections**. This is what they do.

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

If a guard fails, it lets the command through to your permission mode instead of blocking your work (on a
locked-down Windows computer, silently). The rest of this file gives the details.

## What each check does

Each check has a short name. "D" checks refuse (deny) the command; "A" checks ask you first.

- **D1 Download and run: refuse.** It catches downloading code and running it straight away:
  - a download piped into a shell or interpreter (`irm ... | iex`, `curl ... | sh`, `curl ... | python3`)
  - a download run as code (`iex (iwr ...)`, `bash -c "$(curl ...)"`, `bash <(curl ...)`, `eval "$(curl ...)"`)
  - a later step of the same command that starts the file it just downloaded, whether saved with `-o`,
    `-OutFile` or `>` (`& .\setup.exe`, `Start-Process`, `msiexec /i`, `sh x.sh`, `./x.sh`, `installer -pkg`)

  Downloading a file and unpacking it (`Expand-Archive`, `ditto -x`, `unzip`, `tar -x`) or checking it
  (`Get-FileHash`, `shasum`) is fine.
- **D2 Hidden code: refuse.** Encoded commands (`powershell -EncodedCommand`, `-enc`, `-e`),
  `[scriptblock]::Create(...)`, `Invoke-Expression` (`iex`), and base64 text decoded into a shell
  (`base64 -d | sh`).
- **D3 Administrator rights: refuse.** `Start-Process ... -Verb RunAs` in any spelling, `runas`, `sudo`,
  `gsudo` and `su`. It also catches them inside `cmd /c "..."` or `bash -c '...'`, or after a wrapper such as
  `env`, and it catches `osascript ... with administrator privileges`.
- **A1 Deleting a folder: ask.** A recursive delete (`Remove-Item -Recurse`, `rm -r`, `rd /s`, `del /s`,
  `find ... -delete`, `rsync --delete`, `robocopy /MIR` or `/PURGE`, also after `xargs` with options such as
  `xargs -0 rm -rf`). It does not ask when every target is inside a `scripts/scratch/` folder. A target the
  guard cannot read, such as a variable or a wildcard outside scratch, counts as outside.
- **A2 Originals: ask.** A shell command that deletes, moves or renames an original, or writes over an existing
  one. That covers `Copy-Item`, `Move-Item`, `cp`, `mv`, `Set-Content`, `Add-Content`, `Out-File`,
  `Export-Csv`, `Tee-Object`, `tee`, `sed -i`, `>` and `>>`, and `copy`, `move`, `ren` and `del` inside
  `cmd /c`.
  - It also asks when files arrive in a protected folder that **already holds files** and the guard cannot
    tell their names. Examples are a copy or move with a wildcard, a variable or a loop
    (`cp ~/Downloads/*.csv data/raw/`), a whole folder's contents (`cp -R src/ data/raw`), unpacking
    (`tar -x -C`, `unzip -d`, `Expand-Archive -Force`) and syncing (`rsync`, `robocopy`).
  - An original is anything in a folder listed in `protected-paths.txt` (shipped: `data/raw/` and `inputs/`,
    anywhere in the kit folder). Any existing Excel workbook (`.xlsx`, `.xlsm`, `.xls`), Word document (`.docx`)
    or slide deck (`.pptx`) is an original too, including one a script of yours made.
  - Copying *from* an original, copying a *new* file into `data/raw/`, and a first copy into an empty
    `data/raw/` do not ask.
- **A3 Installs: ask.** Installing, updating or removing software:
  - Python and JavaScript tools: `pip install`, `python -m pip install`, `conda install`, `uv add`, `uv sync`,
    `uvx`, `pipx install`, `pipx run`, `poetry install`, `pdm install`, `pixi install`, `npm install`,
    `npm ci`, `npx`
  - system installers: `winget install`, `choco install`, `scoop install`, `brew install`, `Install-Module`,
    `msiexec`
  - R: `R CMD INSTALL`, and R code that installs packages (`install.packages`, `remotes::`, `pak::`,
    `renv::restore`, `renv::init`, `BiocManager::install`, ...) passed to `Rscript -e` or `R -e`

  Running a script with `uv run`, `poetry run` or `npm run` does not ask.
- **A4 Git commands that discard work: ask.** `git reset --hard`, `git clean -f`, `git checkout -- <files>` or
  `git checkout .`, `git restore` (without `--staged`, or with `--worktree`), `git push --force` (or `+branch`),
  `git branch -D`, `git stash drop` and `git stash clear`.

If one command triggers several checks, a refusal wins over a question. Words inside quotes, commit messages,
`echo` text and here-documents are never read as commands. So a note that mentions `rm -rf` or `sudo` does not
trigger anything.

**What the permission rules add** (in `.claude/settings.json`, no script needed):

- **Refused:**
  - `Invoke-Expression`, `runas`, `sudo` and `gsudo` typed directly in PowerShell
  - `sudo` and `su` typed directly in Bash
  - web fetches from four paste and file-drop sites (pastebin.com, paste.ee, transfer.sh, 0x0.st)
  - Bypass permissions mode, which is switched off
- **Asks, in every mode, when Claude uses its own file tools:**
  - changing anything in `data/raw/` or `inputs/`, and in any folder added with `/kit-setup`
  - editing `CLAUDE.md`, `.claude/settings.json` or anything in this folder
  - reading `.env`, `.Renviron`, `~/.Renviron` or `~/.netrc`

  A shell command that does the same may not ask (see "Known gaps (accepted)"). The guards cover shell commands
  only for originals, folder deletes, installs and git.
- **Asks before** `Set-ExecutionPolicy` in PowerShell. If `/kit-setup` added the push checkpoint, it also asks
  before `git push` in either shell.
- **Also set:**
  - auto memory off
  - the built-in `Explore` and `Plan` agents off
  - helper agents cannot launch agents of their own
  - Claude Code never loads `CLAUDE.md` or rules files from the folders a kit update uses,
    `_daaf_lite_update/` and `_update_backup_*/` (the `claudeMdExcludes` setting). It can still find skills
    there if Claude works on files inside them.

  These are not protections, but they are defaults in the same file: extended thinking on, and the Explanatory
  output style (short "Insight" notes that explain choices as Claude works).

This file is the one complete list of what the kit enforces. Other files point here or restate parts of it:

- `CLAUDE.md`, in the enforcement note after the integrity rules
- the "What is enforced, and what is not" section of `DAAF_LITE_README.md`, and of the repository's
  `README.md` if your team keeps one
- `/kit-setup`'s closing summary and its glossary
- the helper agents' "An honest limit" sections
- `agent-authoring`'s "The honest limit: what is enforced inside an agent", and the honest-limit lines in its two
  agent templates (the "Template" section of its `SKILL.md` and section 4 of `references/agent-template.md`)
- the refused items under "Ask by default" in `workflow-extension`'s `references/mechanisms.md`

When a protection changes, change this list first and then those copies. The **ripple check** in
`workflow-extension` (Step 6, a search for every place a change must reach) names each one.

## How to change them

- **Protect another folder of originals.** Add one line to `protected-paths.txt` (for example `legacy_code/`).
  **Also** add a matching ask rule, `"Edit(**/legacy_code/**)"`, to the `ask` list in `.claude/settings.json`,
  so that Claude's own file tools ask too. Or run `/kit-setup`, which does both.
- **Change a list** (another installer, another R install call):
  1. In `guard.ps1`, the R install calls and the install cmdlets are in the section marked `@@ CONFIG`
     (`RInstallTokens` and `InstallCmdlets`). The other installer words are in the section marked
     `@@ SHARED_RULES` (`Get-InstallHit`).
  2. For the Bash guard, they are in `guard.awk` (not `guard.sh`), in the section marked `@@ AWK_CHECKS`
     (`installcheck` and `rtok`).
  3. Change both, so Windows and Mac behave the same. Then run the tests below.

  A mistake in either file makes that guard let everything through, which the tests show.
- **Turn the guards off** (not recommended): remove the two groups under `"hooks"` in `.claude/settings.json`.
  The permission rules keep working.
- Edits to this folder and to `.claude/settings.json` ask for your approval when Claude makes them with its own
  file tools. A shell command may not ask (see "Known gaps (accepted)"). Changes to `.claude/settings.json` take
  effect in the running session, and a changed guard takes effect at the next command.
- See "Making it yours" in `DAAF_LITE_README.md` before loosening anything.

## How to test them

The battery runs every case in `tests/cases.tsv` and prints a `TOTAL / PASS / FAIL` line. The cases are the
kit's own run commands, the install commands, and commands each check must ask about or refuse. Nothing in the
battery runs the commands themselves: it only asks the guard what it would decide.

- **Windows** (in a PowerShell window opened in the kit folder, or ask Claude to run it):
  `powershell -NoProfile -ExecutionPolicy Bypass -File .claude\hooks\tests\run-tests.ps1`
  If PowerShell 7 is installed, also run it with `-Shell pwsh` at the end. It reports the median time per case.
  Under 1 second is the target, and over 2 seconds is worth reporting. One case simulates a locked-down
  ("Constrained Language Mode") session. It is skipped, with a note, where that cannot be simulated.
- **macOS** (Terminal, in the kit folder): `/bin/bash .claude/hooks/tests/run-tests.sh` tests bash 3.2, the
  oldest the guard must support. Claude Code runs the guard with the first `bash` on your PATH. If
  `bash --version` shows a newer one, also run `bash .claude/hooks/tests/run-tests.sh`.
- **Windows with Git for Windows** (Git Bash, in the kit folder): `bash .claude/hooks/tests/run-tests.sh`
- To try another awk with the bash guard: `DAAF_LITE_GUARD_AWK=gawk bash .claude/hooks/tests/run-tests.sh`.
- To see what a guard decided while you work, set `DAAF_LITE_GUARD_DEBUG=1` before starting the Desktop app.
  Each guard then writes one line about its decision to the hook's error output.

`/kit-setup` also runs a three-step self-test: one write a permission rule should ask about, one command the
guard should ask about, and one it should refuse.

## When a guard is not running ("hook error")

A "hook error" notice means the guard did not run, and your permission mode decided instead. So does a self-test
that ran without the expected `daaf-lite` prompt or refusal. Common causes:

- **The wrong folder is open.** The guards load only when the session starts in the kit folder itself, the
  folder that holds `CLAUDE.md`. Open that folder in a **new** session in the Code tab.
- **Windows: the kit's zip was not unblocked.** Files from a downloaded zip carry a "came from the internet"
  mark. The kit starts PowerShell with `-ExecutionPolicy Bypass`, which usually makes this harmless, but some
  computers still refuse marked scripts. To fix it, run `Get-ChildItem -Recurse -File | Unblock-File` in
  PowerShell, in the kit folder. Or right-click the zip, choose Properties, tick Unblock, and unzip it again.
- **Windows: a company policy blocks scripts.** An execution policy set by Group Policy stops `guard.ps1`, with
  a "hook error" notice. The permission rules still apply. Ask IT. The kit cannot change this, and Claude must
  not try.
- **Windows: a locked-down PowerShell ("Constrained Language Mode").** `guard.ps1` lets commands through
  **silently**, with no notice at all. Only the self-test shows it. The permission rules still apply.
- **Your organization turned off project hooks or rules.** With `allowManagedHooksOnly`, neither guard runs.
  With `allowManagedPermissionRulesOnly`, the rules in `.claude/settings.json` are ignored. Neither shows a
  notice. Ask your administrator.
- **The Claude Code version is too old.** The guards need Claude Code 2.1.316 or later (type `/status`).
- **A guard file was renamed, moved or edited,** or an edit left a mistake in it. The same happens when
  `guard.awk` is not next to `guard.sh`, or when `guard.sh` or `guard.awk` was saved with Windows line endings.
  In each case the guard lets everything through on purpose. Restore the file from the release zip, or run the
  kit update, which puts the release's copy back. Or run the tests to find the mistake. If your team keeps the
  kit folder in git, the kit's `.gitattributes` file keeps git on Windows from adding Windows line endings to
  these files, so keep it.
- **A Mac with the PowerShell tool turned on:** `guard.ps1` cannot start there. `guard.sh` is unaffected.

## Known gaps (accepted)

- The guards aim at an honest, over-eager assistant, not at someone trying to get around them. They cover the
  common, costly mistakes, not every disguise. A full path to an unlisted installer, a .NET file call, or a
  command built at run time is not caught. In Auto mode the classifier is the second line; in Manual mode you
  see every command.
- They see the command, not what a script does when it runs. An R, Python, Stata, SAS or SPSS script that
  deletes, overwrites or installs is not seen.
- Commands nested two levels deep (`cmd /c` inside `powershell -Command` inside another shell) are read only
  one level down.
- A command may change folder (`cd`, `Push-Location`) and then write to a relative path inside a protected
  folder. The guard then assumes the file exists and asks, which can mean one extra click.
- A copy, unpack or sync into a protected folder that already holds files asks even when no file would be
  replaced. The guard cannot see which file names arrive. Copy into a new, empty folder to avoid it.
- A broken or missing guard fails open, usually with a "hook error" notice. Under Constrained Language Mode, or
  when an organization allows only its own hooks, there is no notice at all. In Auto mode the classifier then
  decides.
- On a locked-down Windows computer (Group Policy execution policy or Constrained Language Mode), `guard.ps1`
  does not run. The permission rules in `.claude/settings.json` still apply, unless the organization also
  ignores project permission rules (`allowManagedPermissionRulesOnly`).
- The ask rules for `CLAUDE.md`, `.claude/settings.json` and `.claude/hooks/` cover Claude's own file tools. A
  shell command that writes those files (`Add-Content CLAUDE.md`, `echo … >> CLAUDE.md`) is not checked by the
  guards and goes to your permission mode. In Auto mode the classifier decides; it treats writes into `.claude/`
  as protected-path writes, but not writes to `CLAUDE.md`. In Manual mode you decide. Claude is told to make
  these edits with its file tools and never to route around a declined prompt.
- The ask rules for reading `.env`, `.Renviron`, `~/.Renviron` and `~/.netrc` cover Claude's own file tools. A
  shell read (`cat .env`, `Get-Content .env`) may not ask. Claude Code documents only deny rules, not ask rules,
  as reaching shell file commands, and neither guard checks credential reads. The instruction never to print
  credentials still applies.
- In Auto mode, the classifier also blocks printing a live credential or token into the transcript or a file,
  by default. Claude Code's permission-modes page says so, under "What the classifier blocks by default".
- Boundaries you state in conversation ("don't touch the survey file") guide Claude and the classifier. But they
  can be lost when a long conversation is compacted. Lasting boundaries belong in Team settings in `CLAUDE.md`,
  in `protected-paths.txt`, or in a permission rule.
