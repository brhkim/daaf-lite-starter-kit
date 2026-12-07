# SPSS: running, logs and conventions

Read this when a script is SPSS Statistics command syntax (`.sps`). This kit has SPSS at starter depth: the
header comment syntax, one batch-run line checked against IBM's documentation but never run on a laptop, and
the SPSS hand-off, which is the fallback and the safer first choice. The language-neutral rules are in
`SKILL.md`.

<!-- Sources, checked 2026-11-25 against IBM's SPSS Statistics documentation (builder's
web_fetches/verify_2026-11-25/):
- "Running production jobs from a command line", SPSS Statistics 31.0.0 and 30.0.0
  (*_running-production-jobs-from-a-command-line-ibm-spss-statist_bb3532d2.md and *_4115a67d.md): the
  command forms, the silent keyword and the default Mac folder of the stats program.
- "Production jobs", SPSS Statistics 31.0.0 (*_production-jobs-ibm-spss-statistics-31-0-0-ibm-documentation_966d688f.md):
  a production job runs unattended and ends after the last command; the job names its syntax files and its
  output file name, location and format.
- "Text options (production jobs)", SPSS Statistics 31.0.0 (*_text-options-production-jobs-ibm-spss-statistics-31-0-0-ibm_652b74e8.md):
  text is one of the output formats.
IBM's page writes the switch both as -production and as --production; the forms below copy its worked
example. The Windows install folder is not given there: check it on your machine. -->

## Why SPSS needs a job file

The way IBM documents to run SPSS Statistics unattended from a command line is a **production job**. A
production job is a small `.spj` file that names one or more syntax files and the output file's name, folder
and format. It is made once in SPSS's production jobs dialog (check the menu on your version). The job then
runs unattended, and SPSS ends after the last command.

For a lettered script, make one job per script with the same name (`scripts/05_tabulate_a.spj` for
`scripts/05_tabulate_a.sps`). Set its output to **text**, saved in the logs folder (Team settings in
`CLAUDE.md`; default `output/logs/`) as `output/logs/05_tabulate_a.txt`. Because the job holds full paths, a
new letter needs a new job file. Making the job is the user's step, in the SPSS window. Until it exists, use
the SPSS hand-off below. **In practice, then, SPSS work with lettered versions is a hand-off** unless a
production job already exists for that script version. Plan for the user to run each new letter. In git mode
the script keeps one name (`scripts/05_tabulate.sps`), so one job per script serves every rerun.

## The batch-run line

**Windows.** The command is one line. IBM's documentation does not give the folder of `stats.exe`, so record
it as "Program paths and environments" in `SKILL.md` says, in `CLAUDE.local.md` for this computer. Check on
your machine that the command waits until the job ends:

```powershell
Push-Location research/2026-11-04_Topic; $p = (Get-Location).ProviderPath; Start-Process -FilePath "<folder of stats.exe>\stats.exe" -ArgumentList "--production `"$p\scripts\05_tabulate_a.spj`" silent" -WorkingDirectory $p -Wait -NoNewWindow; Pop-Location
```

**Mac.** IBM gives `/Applications/IBM SPSS Statistics/SPSS Statistics.app/Contents/MacOS` as the default
folder of the `stats` program. Check it on your Mac:

```bash
(cd research/2026-11-04_Topic && "/Applications/IBM SPSS Statistics/SPSS Statistics.app/Contents/MacOS/stats" --production "$PWD/scripts/05_tabulate_a.spj" silent)
```

`silent` stops SPSS from opening the dialog that asks for run-time values. After the run, check that the text
output's time stamp is from this run. An older file means the job did not run. Read the output in the logs
folder, and look for error and warning messages before reporting anything from it.

In git mode, write the commit file first, in the same command, as `SKILL.md` ("Running scripts") shows for
programs that write their own logs.

## The hand-off (the fallback)

Use the SPSS hand-off when there is no job file yet, when the command above has not been checked on this
machine, or when SPSS runs somewhere Claude's shell cannot reach. In git mode, first check the syntax file is
committed and write the commit file, exactly as "Running scripts" in `SKILL.md` shows, so the run stays
traceable. Then:

1. Write the lettered syntax file as usual: header, outputs named after the script, and file paths that
   resolve where the user runs it. Check once whether relative paths work there. If not, ask for the project's
   full path.
2. Ask the user to run it in SPSS and export the output as text into the project's logs folder, named after
   the script (`output/logs/05_tabulate_a.txt`).
3. Check that the file's time stamp is from this run, then read it exactly as you would a log you made
   yourself.

Record which case applies in the project's `SESSION_NOTES.md` on first use.

## The header in SPSS

Write the standard header from `SKILL.md` as comment lines that start with `*` and end with a period, or in
one `/* */` block. Record the SPSS Statistics version in `SESSION_NOTES.md` when the project starts, because
no version-printing command has been checked for this kit yet.

## SPSS notes

Defaults until the team writes its SPSS style under "Per-language style" in the Team choices of `SKILL.md`:

- SPSS syntax beyond these notes comes from general model knowledge: check it against IBM's Command Syntax
  Reference for the installed version.
- Some procedures belong to add-on modules (for example Complex Samples); check that the site has the module
  before relying on it.
