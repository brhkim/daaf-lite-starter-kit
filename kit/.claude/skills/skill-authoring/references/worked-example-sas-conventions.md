# Worked example: building a team SAS conventions skill

A complete, start-to-finish example of the five steps in `SKILL.md`. The team, people and programs are
synthetic. Use it to show a user what each step produces, or as a model when the user's own skill is
similar. SAS is one example among languages: the same steps produce a Stata, R or Python conventions skill,
or a survey-weights skill.

## The situation

Suppose a small policy research team writes most of its analysis in SAS. Every new Claude session has to be told
the same things: how permanent libraries are referenced, to check merges, to read the log properly. The
kit's `coding-standards` skill already covers script headers, file names and versions, and the folder layout, so
the new skill should add only what is specific to SAS.

## Step 1: skill, script or neither?

The agent's recommendation to the user (Checkpoint 1):

> This should be a skill. It applies to every SAS program (frequent), the senior analyst can describe it
> (definable), a draft that gets most conventions right is still useful, and the work involves reading
> logs and judging which merges are risky, which a script cannot decide. One part *is* the same every
> time, scanning the log for a fixed list of messages, so the skill could later call a small log-check
> script. For now, a list of messages in a reference file is enough. Shall I go ahead?

The user agrees.

## Step 2: the three inputs

**The process**, from a 20-minute walkthrough with the senior analyst of a recent program:

1. Set the library references at the top, with paths relative to the project folder.
2. Read raw inputs into `WORK`; never write back to the raw library.
3. Sort, then merge, then check the counts.
4. Run, then read the whole log before looking at any output.
5. Save permanent outputs under a new dataset name; never overwrite a permanent dataset in place.

**Reference material:** the team's one-page library-naming memo; a past program the analyst considers a
good model; the team runs SAS 9.4M8.

**Gotchas**, from "what does a new person get wrong?":

- A many-to-many merge mismatches rows (it pairs them in order instead of matching them), and SAS
  reports it only as a NOTE.
- A merge with no `BY` statement silently matches rows by position.
- When two datasets in a merge share a non-key variable, the later one silently overwrites the earlier one
  (in a one-to-many merge, only on the first row of each key, so the column ends up mixed).
- `PROC SORT NODUPKEY` drops rows, and people forget to look at how many.
- Character-to-numeric conversion notes hide coding problems (for example "N/A" turned into missing).

## Step 3: research and proposed rules

The agent checked the installed version with a two-line saved program (`%put &SYSVLONG4;`), looked up the
SAS 9.4 documentation for the MERGE statement, the `MERGENOBY=` and `MSGLEVEL=` system options and the
`DUPOUT=` option of PROC SORT, and proposed:

```
Proposed rules for "sas-conventions"
1. Start every program with  options mergenoby=error msglevel=i;
   Why: makes a merge without BY an error, and makes SAS report variables overwritten in a merge.
   Source: SAS 9.4 documentation (system options). → User: KEEP
2. Set libraries at the top of the program with paths relative to the project folder
   (libname derived "data/processed";), never a hard-coded full path, so the program still runs when
   the folder is renamed or copied. Source: the team memo; the kit's coding-standards. → User: KEEP
3. Never write to the raw library; read into WORK.
   Source: the user. → User: KEEP
4. After every merge, compare the observation counts in the log with the inputs and state whether the
   result is what you expected. Source: the user (two past incidents). → User: KEEP
5. Use DUPOUT= with every PROC SORT NODUPKEY, and report how many rows were dropped.
   Source: SAS documentation (PROC SORT). → User: KEEP, reworded: "and summarize the dropped rows"
6. Treat the log messages in references/log-messages.md as problems to resolve or explain, never ignore.
   Source: the user + SAS documentation. → User: KEEP
7. Prefer PROC SQL for joins on non-unique keys.
   Source: general knowledge (unverified for this team). → User: DROP ("we decide case by case")
8. Write permanent outputs under a new dataset name, named after the program that writes it with a
   leading d (d04_panel_b_county from 04_panel_b.sas), never in place.
   Source: the user; matches coding-standards' naming rule. → User: KEEP
```

Six kept, one reworded, one dropped. Only the approved rules go into the skill (Checkpoint 2).

## Step 4: the finished skill

`.claude/skills/sas-conventions/SKILL.md`:

````markdown
---
name: sas-conventions
description: >-
  Team conventions for writing and reviewing SAS programs: library references, merge checks with
  observation counts, PROC SORT NODUPKEY handling, permanent dataset naming, and the log messages that
  must be read and resolved. Use when writing, editing, running or reviewing any .sas program or its
  log, or when a SAS result looks wrong. Not for script headers, script versions or the project folder
  layout: use coding-standards.
---

# SAS conventions

How this team writes SAS. Follow `coding-standards` (if installed) for the script header and script
versions; this skill adds what is specific to SAS. A good result is a program that runs with a clean
log, or whose remaining log notes are each explained.

## Workflow

1. **Start the program with the standard opening** (after the header):
   ```sas
   options mergenoby=error msglevel=i;
   libname raw     "data/raw" access=readonly;
   libname derived "data/processed";
   ```
   Why: `mergenoby=error` stops a merge with no BY statement (it would match rows by position);
   `msglevel=i` makes SAS report variables overwritten in a merge; `access=readonly` protects raw data.
   The paths are relative because the `coding-standards` run command makes the project folder SAS's
   working folder (`-sasinitialfolder`); a hard-coded full path breaks when the folder is renamed or copied.
2. **Read raw data into WORK**, never write to `raw`.
3. **Before each merge**, sort both inputs by the key, say whether the key should be unique in each, and
   check that it is (a `proc sql` count of rows against distinct keys).
4. **After each merge**, compare the observation counts in the log ("The data set WORK.X has N
   observations…") with the inputs. State whether the count is what you expected and why.
5. **For PROC SORT NODUPKEY**, always add `dupout=` and report how many rows were dropped, and summarize
   how the dropped rows differ from the kept ones. Print actual rows only if the user says the data is
   not sensitive.
6. **Run the program from its file, then read the whole log** before looking at any output. Run it as
   `coding-standards` shows (by full path, waiting for SAS to finish); the run is finished when the log
   ends with the `NOTE: The SAS System used:` lines and the return code is 0 or 1. Open `references/log-messages.md` and check for
   every message listed there.

> **Checkpoint — log review.** Before reporting results, list each log NOTE or WARNING from
> `references/log-messages.md` that appeared, with the line and your explanation. If any cannot be
> explained, say so and stop.

7. **Save permanent outputs under a new name**, named after the program that writes it with a leading
   `d` (`derived.d04_panel_b_county` from `04_panel_b.sas`, as `coding-standards` describes), never
   overwrite in place.

> **Checkpoint — permanent output.** Before writing to the `derived` library, show the user the dataset
> name, its observation and variable counts, and what it replaces. Wait for their go-ahead.

## Gotchas

- A many-to-many merge pairs rows in order instead of matching them, and gives only a NOTE ("more than
  one data set with repeats of BY values"); the row count can look right. Check key uniqueness before
  the merge (step 3) and treat the NOTE as an error.
- When both datasets carry a variable with the same name (not the key), the later one overwrites the
  earlier one; in a one-to-many merge only on the first row of each key, so the column can mix values
  from both. With `msglevel=i` the log says so; rename or drop before merging.
- "Character values have been converted to numeric values" usually means codes like "N/A" or "-" were
  turned into missing. Find them before continuing.

## Reference files

| File | Read when |
|---|---|
| `references/log-messages.md` | Every log review (workflow step 6) |

## About this skill
- Source: written by the team (synthetic example).
- Last updated: 2026-11-03. Written against: SAS 9.4M8.
- Owner: methods lead. Boundaries: script headers, script versions and folder layout are in
  `coding-standards`; statistical method choices are in `data-scientist`.
- Content beyond this skill is general model knowledge. Say so, and offer to check against the installed version's documentation.
````

`references/log-messages.md` (summary): a table of the log messages that must be resolved or explained,
each with what it usually means and what to do. Search for the wording shown, and check the exact text
in your own logs. For example:

| Log message (start) | Usually means | Do |
|---|---|---|
| `NOTE: MERGE statement has more than one data set with repeats of BY values.` | Many-to-many merge | Check key uniqueness; fix the key or aggregate first |
| `NOTE: Character values have been converted to numeric values` | Text codes in a numeric field | Find the values that became missing |
| `NOTE: Numeric values have been converted to character values` | Implicit conversion, possible format loss | Convert explicitly with `put()` |
| `NOTE: Variable <name> is uninitialized.` | Misspelled or missing variable | Check the spelling and the input dataset |
| `NOTE: Missing values were generated as a result of performing an operation on missing values.` | Missing inputs flowing into results | Count them; decide whether that is expected |
| `NOTE: Invalid data for <name>` / `Invalid argument to function` | Bad values in the input | Look at the listed rows |
| `WARNING: Multiple lengths were specified` | Possible truncation (also for BY variables) | Set the length explicitly before SET or MERGE |
| `NOTE: Division by zero detected` | Zero denominators | Decide how they should be handled |
| `INFO: The variable <name> on data set … will be overwritten by data set …` | Same-named variable in a merge | Rename or drop before merging |
| `observations with duplicate key values were deleted` (check the wording in your own log) | NODUPKEY dropped rows | Report the count; inspect the DUPOUT= dataset |

## Step 5: save, load and test

- The user approved the draft (Checkpoint 3). The agent saved both files under
  `.claude/skills/sas-conventions/`; the user had already read both files at Checkpoint 3.
- `/skills` showed `sas-conventions` without a restart; "When would you use the sas-conventions
  skill?" returned the description's triggers.
- **Real-work test, new session:** "the 2024 county file came in, can you add it to the panel program
  and tell me if anything looks off". The skill was picked up. The program was right, but the agent
  reported the merged counts *before* reading the log, and missed an overwritten variable.
- **Revision:** the log review was moved before any reporting and turned into a checkpoint (as shown
  above). Retested twice on different tasks; both came out right.
- **Near-miss test:** "what does PROC GLIMMIX estimate?" did not trigger the skill, which was the intent.
- The owner copied the folder to the team's master skills location and set the footer date.
