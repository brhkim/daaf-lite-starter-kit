# Stata: running, logs and conventions

Read this when a script is a Stata do-file. It holds the batch-run commands for Windows and a Mac, how to
handle the log Stata writes, the header and version lines, and Stata notes. The language-neutral rules are in
`SKILL.md`.

<!-- Sources: the Windows /e form and the Mac -b and -e forms were checked on 2026-11-04 against Stata's own
manuals: "Getting Started with Stata for Windows", appendix B.5 "Stata batch mode"; "Getting Started with
Stata for Mac", appendix B.3 "Stata batch mode" and C.4 "Stata(console) for Mac" (builder's
web_fetches/verify_run/, files *_www-stata-com_untitled_cc86849d_pymupdf.txt (Windows),
*_2ff1f3ba_pymupdf.txt (Mac B) and *_8a1200e9_pymupdf.txt (Mac C)). Reused unchanged on 2026-11-25. Never run
on a laptop: check the path and edition on yours.
Added 2026-11-25 (web_fetches/verify_2026-11-25/): Move-Item raises an error when the destination file exists
and overwrites it only with -Force (Microsoft Learn, Move-Item, PowerShell 5.1 and 7.5:
*_move-item-microsoft-powershell-management-powershell-microso_c5506f34.md and *_934fe379.md); Get-Item
returns a file object whose LastWriteTime is the time the file was last written (Microsoft Learn, Get-Item
5.1, *_411d5818.md; FileSystemInfo.LastWriteTime, *_2e384cfa.md); ls -l prints each file's date and time of
last modification (POSIX ls, *_pubs-opengroup-org_ls_3a1e422e.md). -->

## Running a do-file in batch

Stata runs by full path and is waited for, with `/e` to run a do-file in batch and exit without a prompt.
Unlike SAS, Stata works in the folder it was started in, so relative paths are fine. The executable is
`StataSE-64.exe`, `StataMP-64.exe` or `StataBE-64.exe` by edition, usually in `C:\Program Files\Stata19`
(or `StataNow19`). Record the path as "Program paths and environments" in `SKILL.md` says (in
`CLAUDE.local.md`).

**Windows** (one line):

```powershell
Push-Location research/2026-11-04_Topic; Start-Process -FilePath "C:\Program Files\Stata19\StataSE-64.exe" -ArgumentList '/e do scripts\04_x_a.do' -WorkingDirectory (Get-Location).ProviderPath -Wait -NoNewWindow; Move-Item -Force 04_x_a.log output\logs\04_x_a.log; (Get-Item output\logs\04_x_a.log).LastWriteTime; Pop-Location
```

**Mac.** With Stata/SE or Stata/MP, use the console program (`stata-se`, or `stata-mp` inside `StataMP.app`)
with `-b`:

```bash
(cd research/2026-11-04_Topic && "/Applications/Stata/StataSE.app/Contents/MacOS/stata-se" -b do scripts/04_x_a.do)
```

Stata/BE has no console program: use

```bash
(cd research/2026-11-04_Topic && "/Applications/Stata/Stata.app/Contents/MacOS/StataBE" -e do scripts/04_x_a.do)
```

Never use `-b` with the application programs (`StataSE`, `StataMP`, `StataBE`): it leaves a dialog open
and the command never returns. Verify the path and edition on your Mac.

## The log

Stata writes its log, `04_x_a.log`, into the folder it ran in. On a Mac, check once whether that is the
project folder or `scripts/`. Move the log to the logs folder (Team settings in `CLAUDE.md`; default
`output/logs/`), replacing any older log of the same name. Use `Move-Item -Force` on Windows and `mv` on a Mac.
Without `-Force`, PowerShell refuses to replace an existing file, and the old log stays in place. Then check
that the log's time stamp is from this run. The Windows command above prints it; on a Mac, use
`ls -l output/logs/04_x_a.log`. An older time means Stata did not run or the move failed, so the log is the
previous run's. Only then read it and look for `r(` error codes. Never report results from a run whose log
shows one.

## A complete run in git mode

In git mode the do-file keeps one name (`04_x.do`), so every rerun writes a log of the same name. The commit
goes into a companion file first, as `SKILL.md` ("Running scripts") explains for programs that write their own
logs. The whole run is one command. On Windows:

```powershell
Push-Location research/2026-11-04_Topic; $d = git status --porcelain -- scripts/04_x.do; if ($LASTEXITCODE -ne 0 -or $d) { "Not run: commit scripts/04_x.do first (or this folder is not in git)." } else { cmd /c "git rev-parse --verify HEAD > output\logs\04_x_commit.txt"; Start-Process -FilePath "C:\Program Files\Stata19\StataSE-64.exe" -ArgumentList '/e do scripts\04_x.do' -WorkingDirectory (Get-Location).ProviderPath -Wait -NoNewWindow; Move-Item -Force 04_x.log output\logs\04_x.log; (Get-Item output\logs\04_x.log).LastWriteTime }; Pop-Location
```

On a Mac, with Stata/SE (use the console or application program for your edition, as above):

```bash
(cd research/2026-11-04_Topic && if d=$(git status --porcelain -- scripts/04_x.do) && [ -z "$d" ]; then git rev-parse --verify HEAD > output/logs/04_x_commit.txt && "/Applications/Stata/StataSE.app/Contents/MacOS/stata-se" -b do scripts/04_x.do; mv 04_x.log output/logs/04_x.log; ls -l output/logs/04_x.log; else echo "Not run: commit scripts/04_x.do first (or this folder is not in git)."; fi)
```

If Stata on your Mac leaves its log in `scripts/`, move it from there. Then check the printed time stamp and
read the log as above. The commit file and the log together say which version produced the results.

## The header and versions in Stata

Write the standard header from `SKILL.md` in `*` comments (one per line) or one `/* */` block. End every
do-file by printing the version with `about` or `display c(stata_version)`.

## Stata notes

Defaults until the team writes its Stata style under "Per-language style" in the Team choices of `SKILL.md`:

- Read IDs and codes as strings, so leading zeros survive.
- Check that a community-contributed command (for example from SSC) is installed before relying on it, and
  never install one without asking (`CLAUDE.md`).
- Stata syntax beyond these notes comes from general model knowledge: check it against Stata's own help files
  (`help <command>`).
