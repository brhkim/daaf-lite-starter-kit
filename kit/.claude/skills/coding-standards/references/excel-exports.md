# Excel workbooks, SAS exports, Word documents and slide decks

Read this when a script reads or writes an Excel workbook, reads a file exported from SAS or another program,
or produces a Word document or slide deck. The rule behind all of it is in `CLAUDE.md`. The user's originals
stay read-only, and you never save over a workbook, Word document or slide deck that the user gave you or that
someone has edited by hand. This file explains why, and what to do instead.

## Excel workbooks and SAS exports

- An `.xls` file written by `ODS HTML` or `ODS TAGSETS.EXCELXP` is really HTML or XML with an Excel
  name. Excel opens it with a warning, but readxl and openpyxl fail on it or misread it. Check its first
  line (`<html` or `<?xml`) before choosing a reader. For new exports, prefer `ODS EXCEL` or
  `PROC EXPORT ... DBMS=XLSX`, which write a real `.xlsx`. `PROC EXPORT ... DBMS=XLSX` needs the PC Files
  license.
- Formulas in a workbook written by code are not calculated until Excel recalculates it. Code that reads
  a workbook (readxl, openpyxl with `data_only=True`) sees the values Excel last saved, which are blank
  or stale in a workbook that code wrote.
- Inserting or deleting rows from code does not update the formulas, named ranges or charts that point
  at them.
- Writing a workbook from code (writexl, openpyxl, PROC EXPORT) can drop formatting, charts, pivot
  tables, validation and macros. So never save over a workbook. Always write a new workbook under
  `output/tables/`, named after the script. Verify it cell by cell against its source (the data set, data
  frame or listing that produced it) before anyone uses it.
- When a result must go inside a formatted workbook with formulas and charts, stop and ask how the team
  wants it placed.

## Word documents and slide decks

- Code that edits a Word document or slide deck rewrites the whole file. It can drop tracked changes,
  comments and formatting it does not understand. So never save over one. Write a new file under
  `output/reports/` (or the folder Team settings name), named after the script that made it, and let the
  user copy the content into the edited document by hand.
- Drafts written in conversation (summaries, memos, methods notes) also go in `output/reports/`, in the
  deliverable formats in Team settings (`CLAUDE.md`). Letter them like scripts (`results_memo_a.md`, then
  `results_memo_b.md`), so an earlier draft is never overwritten. This holds in git mode too, because someone
  may have edited the earlier draft by hand.
- When a result must go into a formatted template the user has, stop and ask how they want it placed.

### From a Markdown draft to a Word document

When the deliverable formats in Team settings include Word, first write the draft in Markdown in
`output/reports/`. Then make a new `.docx` beside it with the same name and letter (`results_memo_b.md` becomes
`results_memo_b.docx`), using a tool that is already installed. Check first (`pandoc --version`, or a short
scratch script that loads the R or Python package), and never install one without asking (`CLAUDE.md`). The
tools:

- Pandoc converts the draft directly, choosing the formats from the file extensions:
  `pandoc output/reports/results_memo_b.md -o output/reports/results_memo_b.docx`, run from the project folder.
  `--reference-doc` with a copy of the team's Word file takes its styles.
- In R, the `officer` package builds a document in a script (`read_docx()`, `body_add_par()`,
  `body_add_table()`, then `print(doc, target = "output/reports/results_memo_b.docx")`).
- In Python, `python-docx` does the same (`Document()`, `add_heading()`, `add_paragraph()`, `add_table()`, then
  `save()`).

A script that builds the document follows `coding-standards` like any other. If none of these is installed,
give the user the Markdown draft. Formatting that must match a team template is finished by hand in Word.

<!-- Sources, checked 2026-11-25 (web_fetches/verify_2026-11-25/): pandoc User's Guide, pandoc.org/MANUAL.html
(*_pandoc-org_pandoc-pandoc-users-guide_3b604171.md and .html: formats guessed from file extensions, -o,
--reference-doc for docx styles, -v/--version); officer reference, read_docx
(*_davidgohel-github-io_create-a-word-document-object-read-docx-officer_7cbf085a.md: read_docx(), the
body_add_*() family, print(x, target = ...)); python-docx 1.2.0 Quickstart and Document objects
(*_quickstart-8212-python-docx-1-2-0-documentation_791f111f.md: Document(), add_heading(), add_paragraph(),
add_table(); *_document-objects-8212-python-docx-1-2-0-documentation_a0535085.html: save(path_or_stream)).
None of these commands has been run on a team laptop. -->
