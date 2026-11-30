# The kit's guard scripts

This folder holds two small scripts that check every shell command Claude is about to run, and stop a few
costly ones before they happen:

- `guard.ps1` checks commands Claude runs with the **PowerShell** tool (Windows).
- `guard.sh` checks commands Claude runs with the **Bash** tool (macOS, or Windows with Git for Windows). Its
  checks are in `guard.awk`, which `guard.sh` runs with `awk -f`; the two files work only together.
- `protected-paths.txt` lists the folders whose files count as originals.
- `tests/` holds the test battery: `cases.tsv` (the test cases), `run-tests.ps1` and `run-tests.sh`.

Claude Code starts the right script for each command, as set in `.claude/settings.json`. A guard can answer in
one of three ways:

- **No opinion** (most commands): the command goes to your permission mode as usual. In Auto mode, Claude Code's
  classifier decides; in Manual mode, you do.
- **Ask:** you see a permission prompt labelled `[settings]` whose text begins `daaf-lite:` and says what the
  command would do. This happens in every mode, Auto included. "Yes, and don't ask again" cannot silence it.
- **Refuse:** the command does not run, and Claude receives a reason beginning `daaf-lite blocked this`,
  which tells it not to try another way and to explain to you what it wanted.

The guards never approve anything on their own, and they look only at the command Claude types, never at what a
script does once it runs.

**They fail open.** If a guard cannot start or hits an error, it lets the command through to your permission
mode instead of blocking your work. Usually Claude Code shows a short "hook error" notice, but not always: under
a locked-down PowerShell ("Constrained Language Mode") `guard.ps1` steps aside silently, and an organization
setting that turns off project hooks (`allowManagedHooksOnly`) stops both guards without a word. The permission
rules in `.claude/settings.json` need no script and keep working, unless the organization also turns off project
permission rules (`allowManagedPermissionRulesOnly`). The `/kit-setup` self-test shows whether the guards and
the rules work on a computer.

## What each check does

| Check | Decision | What it catches |
|---|---|---|
| D1 Download and run | Refuse | Downloading code and running it straight away: a download piped into a shell or interpreter (`irm ... \| iex`, `curl ... \| sh`, `curl ... \| python3`), a download run as code (`iex (iwr ...)`, `bash -c "$(curl ...)"`, `bash <(curl ...)`, `eval "$(curl ...)"`), or a later step of the same command that starts the file it just downloaded, whether saved with `-o`, `-OutFile` or `>` (`& .\setup.exe`, `Start-Process`, `msiexec /i`, `sh x.sh`, `./x.sh`, `installer -pkg`). Downloading a file and unpacking it (`Expand-Archive`, `ditto -x`, `unzip`, `tar -x`) or checking it (`Get-FileHash`, `shasum`) is fine. |
| D2 Hidden code | Refuse | Encoded commands (`powershell -EncodedCommand`, `-enc`, `-e`), `[scriptblock]::Create(...)`, `Invoke-Expression` (`iex`), and base64 text decoded into a shell (`base64 -d \| sh`). |
| D3 Administrator rights | Refuse | `Start-Process ... -Verb RunAs` in any spelling, `runas`, `sudo`, `gsudo`, `su`, also inside `cmd /c "..."` or `bash -c '...'` or after a wrapper such as `env`, and `osascript ... with administrator privileges`. |
| A1 Deleting a folder | Ask | A recursive delete (`Remove-Item -Recurse`, `rm -r`, `rd /s`, `del /s`, `find ... -delete`, `rsync --delete`, `robocopy /MIR` or `/PURGE`, also after `xargs` with options such as `xargs -0 rm -rf`) unless every target is inside a `scripts/scratch/` folder. A target the guard cannot read (a variable, a wildcard outside scratch) counts as outside. |
| A2 Originals | Ask | A shell command that deletes, moves or renames an original, or writes over an existing one (`Copy-Item`, `Move-Item`, `cp`, `mv`, `Set-Content`, `Add-Content`, `Out-File`, `Export-Csv`, `Tee-Object`, `tee`, `sed -i`, `>` and `>>`, and `copy`, `move`, `ren`, `del` inside `cmd /c`). It also asks when files arrive in a protected folder that **already holds files** and the guard cannot tell their names: a copy or move with a wildcard, a variable or a loop (`cp ~/Downloads/*.csv data/raw/`), a whole folder's contents (`cp -R src/ data/raw`), unpacking (`tar -x -C`, `unzip -d`, `Expand-Archive -Force`) or syncing (`rsync`, `robocopy`). An original is anything in a folder listed in `protected-paths.txt` (shipped: `data/raw/` and `inputs/`, anywhere in the kit folder), and any existing Excel workbook (`.xlsx`, `.xlsm`, `.xls`), Word document (`.docx`) or slide deck (`.pptx`), including one a script of yours made. Copying *from* an original, copying a *new* file into `data/raw/`, and a first copy into an empty `data/raw/` do not ask. |
| A3 Installs | Ask | Installing, updating or removing software: `pip install`, `python -m pip install`, `conda install`, `uv add`, `uv sync`, `uvx`, `pipx install`, `pipx run`, `poetry install`, `pdm install`, `pixi install`, `npm install`, `npm ci`, `npx`, `winget install`, `choco install`, `scoop install`, `brew install`, `Install-Module`, `msiexec`, `R CMD INSTALL`, and R code that installs packages (`install.packages`, `remotes::`, `pak::`, `renv::restore`, `renv::init`, `BiocManager::install`, ...) passed to `Rscript -e` or `R -e`. Running a script with `uv run`, `poetry run` or `npm run` does not ask. |
| A4 Git commands that discard work | Ask | `git reset --hard`, `git clean -f`, `git checkout -- <files>` or `git checkout .`, `git restore` (without `--staged`, or with `--worktree`), `git push --force` (or `+branch`), `git branch -D`, `git stash drop`, `git stash clear`. |

If one command triggers several checks, a refusal wins over a question. Words inside quotes, commit messages,
`echo` text and here-documents are never read as commands, so a note that mentions `rm -rf` or `sudo` does not
trigger anything.

**What the permission rules add** (in `.claude/settings.json`, no script needed):

- **Refused:** `Invoke-Expression`, `runas`, `sudo` and `gsudo` typed directly in PowerShell; `sudo` and `su`
  typed directly in Bash; web fetches from four paste and file-drop sites (pastebin.com, paste.ee, transfer.sh,
  0x0.st); and Bypass permissions mode, which is switched off.
- **Asks, in every mode, when Claude uses its own file tools:** changing anything in `data/raw/` or `inputs/`
  (and any folder added with `/kit-setup`); editing `CLAUDE.md`, `.claude/settings.json` or anything in this
  folder; reading `.env`, `.Renviron`, `~/.Renviron` or `~/.netrc`. A shell command that does the same may not
  ask (see "Known gaps"); the guards cover shell commands only for originals, folder deletes, installs and git.
- **Asks before** `Set-ExecutionPolicy` in PowerShell, and, if `/kit-setup` added the push checkpoint, before
  `git push` in either shell.
- **Also set:** auto memory off; the built-in `Explore` and `Plan` agents off; helper agents cannot launch agents
  of their own. Not protections, but defaults in the same file: extended thinking on, and the Explanatory output
  style (short "Insight" notes that explain choices as Claude works).

This file is the one complete list of what the kit enforces. `CLAUDE.md` (the sentence after the integrity
rules), the two READMEs' tables, `/kit-setup`'s closing summary and its glossary, and the helper agents
point here or restate parts of it; when a
protection changes, change this list first and then those copies (`workflow-extension`'s ripple check names
each).

## How to change them

- **Protect another folder of originals.** Add one line to `protected-paths.txt` (for example `legacy_code/`),
  **and** add a matching ask rule `"Edit(**/legacy_code/**)"` to the `ask` list in `.claude/settings.json`, so
  that Claude's own file tools ask too. Or run `/kit-setup`, which does both.
- **Change a list** (another installer, another R install call): in `guard.ps1` the R install calls and the
  install cmdlets are in the section marked `@@ CONFIG` (`RInstallTokens` and `InstallCmdlets`), and the other
  installer words in the section marked `@@ SHARED_RULES` (`Get-InstallHit`); for the Bash guard they are in
  `guard.awk` (not `guard.sh`), in the section marked `@@ AWK_CHECKS` (`installcheck` and `rtok`). Change both, so Windows and Mac behave the same, then run the
  tests below. A mistake in either file makes that guard let everything through, which the tests show.
- **Turn the guards off** (not recommended): remove the two groups under `"hooks"` in `.claude/settings.json`.
  The permission rules keep working.
- Edits to this folder and to `.claude/settings.json` ask for your approval when Claude makes them with its own
  file tools (a shell command may not ask; see "Known gaps").
  Settings changes take effect in the running session; a changed guard takes effect at the next command.
- See "Making it yours" in `DAAF_LITE_README.md` before loosening anything.

## How to test them

The battery runs every case in `tests/cases.tsv` (the kit's own run commands, the install commands, and
commands each check must ask about or refuse) and prints a `TOTAL / PASS / FAIL` line. Nothing in it runs the
commands themselves: it only asks the guard what it would decide.

- **Windows** (in a PowerShell window opened in the kit folder, or ask Claude to run it):
  `powershell -NoProfile -ExecutionPolicy Bypass -File .claude\hooks\tests\run-tests.ps1`
  If PowerShell 7 is installed, also run it with `-Shell pwsh` at the end. It reports the median time per case
  (under 1 second is the target; over 2 seconds is worth reporting). One case simulates a locked-down
  ("Constrained Language Mode") session and is skipped, with a note, where that cannot be simulated.
- **macOS** (Terminal, in the kit folder): `/bin/bash .claude/hooks/tests/run-tests.sh` tests bash 3.2, the
  oldest the guard must support. Claude Code runs the guard with the first `bash` on your PATH; if
  `bash --version` shows a newer one, also run `bash .claude/hooks/tests/run-tests.sh`.
- **Windows with Git for Windows** (Git Bash, in the kit folder): `bash .claude/hooks/tests/run-tests.sh`
- To try another awk with the bash guard: `DAAF_LITE_GUARD_AWK=gawk bash .claude/hooks/tests/run-tests.sh`.
- To see what a guard decided while you work, set `DAAF_LITE_GUARD_DEBUG=1` before starting the Desktop app;
  each guard then writes one line about its decision to the hook's error output.

`/kit-setup` also runs a three-step self-test: one write a permission rule should ask about, one command the
guard should ask about and one it should refuse.

## When a guard is not running ("hook error")

A "hook error" notice, or a self-test that ran without the expected `daaf-lite` prompt or refusal, means the
guard did not run and your permission mode decided instead. Common causes:

- **The wrong folder is open.** The guards load only when the session starts in the kit folder itself. Open
  that folder in a **new** session in the Code tab.
- **Windows: the kit's zip was not unblocked.** Files from a downloaded zip carry a "came from the internet"
  mark. The kit starts PowerShell with `-ExecutionPolicy Bypass`, which usually makes this harmless, but some
  computers still refuse marked scripts. Fix: in PowerShell, in the kit folder, run
  `Get-ChildItem -Recurse -File | Unblock-File`, or right-click the zip, choose Properties, tick Unblock, and
  unzip it again.
- **Windows: a company policy blocks scripts.** An execution policy set by Group Policy stops `guard.ps1`,
  with a "hook error" notice. The permission rules still apply. Ask IT; the kit cannot change this, and Claude
  must not try.
- **Windows: a locked-down PowerShell ("Constrained Language Mode").** `guard.ps1` steps aside **silently**: no
  notice at all; only the self-test shows it. The permission rules still apply.
- **Your organization turned off project hooks or rules.** With `allowManagedHooksOnly` neither guard runs;
  with `allowManagedPermissionRulesOnly` the rules in `.claude/settings.json` are ignored. Neither shows a
  notice. Ask your administrator.
- **The Claude Code version is too old.** The guards need Claude Code 2.1.316 or later (type `/status`).
- **A guard file was renamed, moved or edited,** an edit left a mistake in it, `guard.awk` is not next to
  `guard.sh`, or `guard.sh` or `guard.awk` was saved with Windows line endings. In each case the guard lets
  everything through on purpose. Restore the file from the release zip, or run the tests to find the mistake.
  If your team keeps the kit folder in git, the kit's `.gitattributes` file keeps git on Windows from adding
  Windows line endings to these files; keep it.
- **A Mac with the PowerShell tool turned on:** `guard.ps1` cannot start there; `guard.sh` is unaffected.

## Known gaps (accepted)

- The guards aim at an honest, over-eager assistant, not at someone trying to get around them. They cover the
  common, costly mistakes, not every disguise: a full path to an unlisted installer, a .NET file call, or a
  command built at run time is not caught. In Auto mode the classifier is the second line; in Manual mode you
  see every command.
- They see the command, not what a script does when it runs. An R, Python, Stata, SAS or SPSS script that
  deletes, overwrites or installs is not seen.
- Commands nested two levels deep (`cmd /c` inside `powershell -Command` inside another shell) are read only
  one level down.
- When a command changes folder (`cd`, `Push-Location`) and then writes to a relative path inside a protected
  folder, the guard assumes the file exists and asks, which can mean one extra click.
- A copy, unpack or sync into a protected folder that already holds files asks even when no file would be
  replaced, because the guard cannot see which file names arrive. Copy into a new, empty folder to avoid it.
- A broken or missing guard fails open, usually with a "hook error" notice; under Constrained Language Mode, or
  when an organization allows only its own hooks, with no notice at all. In Auto mode the classifier then
  decides.
- On a locked-down Windows computer (Group Policy execution policy or Constrained Language Mode), `guard.ps1`
  does not run; the permission rules in `.claude/settings.json` still apply, unless the organization also
  ignores project permission rules (`allowManagedPermissionRulesOnly`).
- The ask rules for `CLAUDE.md`, `.claude/settings.json` and `.claude/hooks/` cover Claude's own file tools. A
  shell command that writes those files (`Add-Content CLAUDE.md`, `echo … >> CLAUDE.md`) is not checked by the
  guards and goes to your permission mode: in Auto mode the classifier (which treats writes into `.claude/` as
  protected-path writes, but not `CLAUDE.md`), in Manual mode you. Claude is told to make these edits with its
  file tools and never to route around a declined prompt.
- The ask rules for reading `.env`, `.Renviron`, `~/.Renviron` and `~/.netrc` cover Claude's own file tools. A
  shell read (`cat .env`, `Get-Content .env`) may not ask: Claude Code documents only deny rules, not ask rules,
  as reaching shell file commands, and neither guard checks credential reads. The instruction never to print
  credentials still applies.
- In Auto mode, the classifier also blocks by default printing a live credential or token into the transcript
  or a file (Claude Code's permission-modes page, "What the classifier blocks by default").
- Boundaries you state in conversation ("don't touch the survey file") guide Claude and the classifier, but
  can be lost when a long conversation is compacted. Lasting boundaries belong in Team settings in
  `CLAUDE.md`, in `protected-paths.txt`, or in a permission rule.
