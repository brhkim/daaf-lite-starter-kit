# SAS: running, logs and conventions

Read this when a script is in SAS. It holds the SAS run command and its checks, the SAS hand-off for when SAS
cannot run from Claude's shell, SAS naming, the SAS header, and SAS notes. The language-neutral rules (naming,
header fields, structure, the log rule) are in `SKILL.md`. This file adds only what is particular to SAS.

<!-- Sources: the run command, return codes, -sasinitialfolder and the finished-run lines were checked against
SAS's documentation in the 2026-11-04 verification pass (builder's DECISIONS.md, 2026-11-04 entry; saved
pages in the builder's web_fetches/verify_run/ and web_fetches/verify_sas/). Moved here unchanged on
2026-11-25. -->

## Contents

- [Running SAS on Windows](#running-sas-on-windows)
- [When SAS cannot run from Claude's shell: the hand-off](#when-sas-cannot-run-from-claudes-shell-the-hand-off)
- [SAS data set names](#sas-data-set-names)
- [The header and versions in SAS](#the-header-and-versions-in-sas)
- [A commented merge step in SAS](#a-commented-merge-step-in-sas)
- [SAS notes](#sas-notes)

## Running SAS on Windows

SAS runs by its full path, and PowerShell must wait for it. `sas.exe` is usually not on the PATH, and SAS's own
documentation starts it with a waiting command when the result matters. SAS does not take its current folder
from the folder it was started in. When a command that contains the path to `sas.exe` starts SAS, its current
folder is that path (the SAS 9.4 Companion for Windows, "Determining the Current Folder When SAS Starts"). So
the command passes full paths built from the project folder, and `-sasinitialfolder` makes the project folder
SAS's current folder once it has started. Use this form, on one line:

```powershell
Push-Location research/2026-11-04_Topic; $p = (Get-Location).ProviderPath; $sas = Start-Process -FilePath "C:\Program Files\SASHome\SASFoundation\9.4\sas.exe" -ArgumentList "-sysin `"$p\scripts\03_merge_b.sas`" -log `"$p\output\logs\03_merge_b.log`" -print `"$p\output\logs\03_merge_b.lst`" -sasinitialfolder `"$p`" -nosplash" -WorkingDirectory $p -Wait -NoNewWindow -PassThru; Pop-Location; "SAS return code: $($sas.ExitCode)"
```

- **What each part does.** `$p` is the project folder as a plain Windows path (`.ProviderPath`, which
  Windows can always use). `-Wait` holds the prompt until SAS and anything it started have finished.
  The backtick-quotes keep paths with spaces intact. `-PassThru` keeps SAS's return code, printed at
  the end. Keep `[` and `]` out of kit and project folder names: `-WorkingDirectory` reads them as
  wildcards.
- **Use the `sas.exe` path recorded for this computer** in `CLAUDE.local.md` (see "Program paths and
  environments" in the Team choices of `SKILL.md`). If none is recorded and the default path does not exist
  (`Test-Path` on it), ask the user where SAS is installed. Record the path in the project's `SESSION_NOTES.md`
  on first use, and suggest the user record it with `/kit-setup`. Never start SAS without `-sysin`: it opens its
  interactive windows and the command hangs.
- **Two signs that a run finished.** First, a SAS batch log normally ends with the `NOTE: The SAS System used:`
  timing lines. Check this once on your installation: a site that sets `NOSTIMER` may not print them. Second,
  the return code is 0 for a clean run, 1 when there were warnings, 2 when there were errors, and 3 or more
  after an ABORT or an internal error. If the closing lines are missing or the code is above 1, the run failed
  or did not finish: never report results from it. Then search the log for `ERROR`, `WARNING`, and the notes
  listed in the `data-scientist` skill's transformation validation reference (repeats of BY values, converted
  values, uninitialized variables, missing values generated). A SAS run is not done until its log has been
  checked. A missing `.lst` file is normal when the program prints nothing.
- **Running the same script again overwrites its log.** With lettered versions, rerun a script that has run
  only for the clean rerun before results are handed over or shared, after copying its log as `SKILL.md` says
  ("File naming and versions"). A change is always a new letter. In git mode, commit first, as "Running
  scripts" in `SKILL.md` shows. If SAS did not start, an older log of the same name is still there. So before
  reading a log, check that its time stamp is from this run (`(Get-Item output\logs\03_merge_b.log).LastWriteTime`).
- **SAS programs use relative paths** (`libname procd "data/processed";`), never a hard-coded absolute
  project path, so a copied project still runs. They resolve inside the project only because the command
  passes `-sasinitialfolder`. On each new laptop, before the first real run, confirm this with a scratch SAS
  program. The program is `data _null_; file "output/logs/sas_folder_probe.txt"; put "probe"; run;`, run with
  the command above. Then `Test-Path output\logs\sas_folder_probe.txt` (from the project folder) must be true.
  If it is not, tell the user, and run no lettered SAS scripts until the command is fixed. Record the result
  in `SESSION_NOTES.md`.
- **In git mode,** write the commit file first, in the same command, as `SKILL.md` ("Running scripts")
  shows for programs that write their own logs.

## When SAS cannot run from Claude's shell: the hand-off

This applies on a Mac, where SAS 9.4 does not run: there is no Mac version, and Apple-silicon Macs cannot run
the Windows version. It also applies when SAS is reached only through SAS Studio, SAS OnDemand, Enterprise
Guide, a remote desktop or a server. Hand the run to the user. In git mode, first check the program is
committed and write the commit file, exactly as "Running scripts" in `SKILL.md` shows, so the run stays
traceable.

1. Write the lettered program as usual: header, relative paths, versions at the end. At the top, add a
   marked line the user can fill in, because SAS Studio and servers start in a different folder:
   `%let proj = .; /* TEAM: set to this project's folder as your SAS environment sees it */`, and build
   paths from it (`libname procd "&proj/data/processed";`).
2. Ask the user to run it in their SAS environment and save the log into the logs folder (Team settings in
   `CLAUDE.md`; default `output/logs/`) with the script's name (`03_merge_b.log`), replacing any older copy.
   SAS Studio and Enterprise Guide show results as HTML and make no listing file by default. When a listing
   is needed (for example for a `tools/` check), add `ods listing file="&proj/output/logs/03_merge_b.lst";`
   after the `%let proj` line and `ods listing close;` at the end of the program. Verify this in your SAS
   environment.
3. Check that the log's time stamp is from this run, then read and scan it exactly as for a local run, and
   check that it ends with the `NOTE: The SAS System used:` lines.

Record which case applies (local `sas.exe`, or the SAS hand-off and where SAS runs) in the project's
`SESSION_NOTES.md` on first use, so later sessions do not ask again.

## SAS data set names

SAS data set names cannot start with a digit, and they are limited to 32 characters. So SAS data sets add a
leading `d`: `d03_merge_b_enroll_pop.sas7bdat`. Keep slugs and descriptors short enough that the name stays
within 32 characters, and shorten the descriptor first. Other SAS outputs (Excel, CSV, PNG files) follow the
general rule in `SKILL.md`.

Assign input libraries read-only: `libname raw "data/raw" access=readonly;`.

## The header and versions in SAS

```sas
/* 03_merge_b.sas : attach county population to enrollment records (2026-11-03)
   INTENT:   Add county population so step 04 can compute rates per 1,000 residents.
   INPUTS:   data/processed/d02_clean_b_enrollment.sas7bdat
             inputs/county_population.xlsx (sheet "pop"; read-only)
   OUTPUTS:  data/processed/d03_merge_b_enroll_pop.sas7bdat
             output/tables/03_merge_b_match_rates.xlsx
   ASSUMES:  county_fips is 5-character text in both files; one population row per county.
   CHANGED FROM PREVIOUS VERSION (03_merge_a.sas): read county_fips as text to keep
             leading zeros; in _a, 312 counties failed to match because of them.
*/
```

End every SAS program by printing the version:

```sas
/* --- Versions --- */
%put NOTE: SAS version &SYSVLONG4;
```

## A commented merge step in SAS

The labels from `SKILL.md` ("Script structure") in SAS comment syntax:

```sas
/* INTENT:    Attach county population so step 04 can compute rates per 1,000 residents.
   REASONING: Keep every enrollment row (if in_e); a county with no population row is flagged
              and counted below, not dropped silently.
   ASSUMES:   county_fips is 5-character text and unique in work.pop (checked above); both data
              sets are sorted by county_fips.
   EXPECTED:  98500 rows in and out; fewer than 1% flagged no_pop. */
data work.enroll_pop;
  merge work.enroll(in=in_e) work.pop(in=in_p);
  by county_fips;
  if in_e;
  no_pop = (in_p = 0);
run;
proc freq data=work.enroll_pop; tables no_pop / missing; run;
```

A check that must hold prints a clear `ERROR:` line, with `abort;` inside the failing branch of a DATA step, or
`%abort` inside a macro, when a hard stop is wanted.

## SAS notes

Defaults until the team writes its SAS style under "Per-language style" in the Team choices of `SKILL.md`
(indentation, case, macro use, standard options and autoexec, shared macro libraries, date handling,
missing-value and special-missing conventions).

- Start with `options msglevel=i;` so the log reports when a merge overwrites a variable.
- Read Excel with PROC IMPORT naming the sheet (and range when there are extra header rows), then
  check the first and last rows read. PROC IMPORT and PROC EXPORT with `DBMS=XLSX` need the SAS/ACCESS
  Interface to PC Files license: `proc setinit; run;` lists it in the log if the site has it.
- Declare character lengths before `set` or `merge` so values are not truncated.
- Handle missing values explicitly in conditions: SAS treats missing as smaller than any number
  (`if not missing(x) and x < 5`).
- Dates: keep them as SAS date values with a format such as `yymmdd10.`; write ISO dates
  (`2026-11-03`) to outputs.
- Write SAS programs in plain ASCII: straight quotes, and no dashes or symbols outside ASCII, even in
  comments. An English Windows SAS session reads code as WLATIN1 by default, and SAS does not accept
  curly quotes as quotation marks. So they can break a program or print garbled (verify on your
  installation).
- Excel files written by SAS have their own pitfalls: see `excel-exports.md`.
