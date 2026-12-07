# Python: running, logs and conventions

Read this when a script is in Python. It holds the Python run command, Python environments, the version lines,
and Python notes. The language-neutral rules, and the same command in R, are in `SKILL.md` ("Running
scripts").

## Running a Python script

Run it like R, through `cmd /c` on Windows, adding `-X utf8 -u`. `-X utf8` stops non-ASCII text from crashing
the redirected output, and `-u` keeps printed lines and errors in order.

```powershell
Push-Location research/2026-11-04_Topic; cmd /c "python -X utf8 -u scripts\03_merge_b.py > output\logs\03_merge_b.log 2>&1"; Pop-Location
```

On macOS or Linux:

```bash
(cd research/2026-11-04_Topic && python3 -X utf8 -u scripts/03_merge_b.py > output/logs/03_merge_b.log 2>&1)
```

## Environments (venv or conda)

A bare `python` can reach the wrong interpreter, and then every printed package version is wrong too. If the
team works in a virtual environment or a conda environment, record the interpreter as "Program paths and
environments" in `SKILL.md` says. This computer's path goes in `CLAUDE.local.md`. Then put that full path in
place of `python` in the command:

- for a venv, typically `.venv\Scripts\python.exe` on Windows and `.venv/bin/python` on a Mac
- for conda, the `python` inside the environment's folder

If nothing is recorded and the user mentions an environment, ask which interpreter to use. Never create or
change an environment without asking: it installs packages (`CLAUDE.md`).

## The header and versions in Python

The header uses `#` comments, as in R:

```python
# 01_load_a.py : read and profile the enrollment extract (2026-11-03)
# INTENT:   Read the enrollment extract and print a profile before any cleaning.
# INPUTS:   inputs/enrollment_extract.csv (read-only)
# OUTPUTS:  output/tables/01_load_a_profile.csv
# ASSUMES:  one row per household per program year; hh_id is 8-character text.
# CHANGED FROM PREVIOUS VERSION: none (first version).
```

End every Python script by printing the versions:

```python
# --- Versions ---
import sys
import importlib.metadata as md
print("Python", sys.version)
for pkg in ["pandas", "numpy"]:  # list the key packages this script imports
    print(pkg, md.version(pkg))
```

## Python notes

Defaults until the team writes its Python style under "Per-language style" in the Team choices of `SKILL.md`
(PEP 8 or other, preferred packages, date handling, missing-value conventions):

- Use pandas for data work, and `pathlib.Path` for paths, relative to the project folder. Do not use
  `os.chdir`.
- Read IDs and codes as text (`dtype={"county_fips": str}`), and declare missing codes with `na_values=`.
- Parse dates with an explicit `format=` in `pd.to_datetime`.
- Seed randomness (`random_state=`, `numpy.random.default_rng(seed)`).
- A must-hold check stops the script: `assert`.
- Create a folder outside the standard skeleton before writing to it: `os.makedirs(path, exist_ok=True)`.
