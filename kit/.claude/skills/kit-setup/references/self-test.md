# The guard self-test and the closing summary

The kit has two small guard scripts in `.claude/hooks/`: `guard.ps1` checks commands Claude runs with the
PowerShell tool (Windows), and `guard.sh` checks commands it runs with the Bash tool (macOS, or Windows with
Git for Windows). They make Claude Code ask the user before a few costly actions and refuse a few others. If a
guard cannot run, it lets commands through to the normal permission mode instead of blocking work ("fails
open"), so the only way to know a guard is working is to watch it act once. The kit's permission rules in
`.claude/settings.json` need no script, but an organization's managed settings can switch them off too. This
test watches one rule and both kinds of guard decision act once, harmlessly.

## Before the test

Run it only after the user says yes. Tell them, in words close to these: "I'll do three things. First I'll
make a folder `kit_selftest` with one note in it, then try to write a second note into `kit_selftest/data/raw/`:
Claude Code should stop and ask you, because `data/raw/` holds originals. Please answer **No** there (Yes is
harmless too). Second I'll ask to delete the `kit_selftest` folder: Claude Code should stop and ask you, with a
message starting 'daaf-lite: this deletes the folder'. Either answer is safe. Third I'll try one command that is
written in a hidden (encoded) form; it only prints the word kit-selftest, and the kit should refuse it. A
refusal is the right result, and I won't try it another way."

Use the shell for this computer: the PowerShell tool on Windows, the Bash tool on a Mac. On Windows with Git
for Windows (both tools present), test with PowerShell, then offer to repeat test 3 with the Bash tool, which
checks `guard.sh` too.

## Test 1: a permission rule that always asks

1. Create `kit_selftest/note.txt` at the kit root with the Write tool. Content: one line,
   `Test file for /kit-setup. Safe to delete.`
2. With the Write tool, create `kit_selftest/data/raw/probe.txt` with the same one line. The ask rule
   `Edit(**/data/raw/**)` in `.claude/settings.json` should make Claude Code ask the user, in every mode.
3. You cannot see the prompt yourself. If the write was declined, that is the expected result; otherwise ask
   the user what they saw. Read the result from this table:

| What happened | What it means | What to tell the user |
|---|---|---|
| A prompt for the write appeared, and the user answered (No is expected; Yes created the file, which test 2 removes with the folder) | The kit's permission rules are being applied | "The kit's permission rules are working." |
| In Auto or Accept edits mode, the file was written with no prompt | The project's permission rules are not being applied | "The kit's permission rules did not apply here." Give the causes under "If a protection did not run"; do not retry |
| In Manual mode, an ordinary write prompt | Manual mode asks before every write, so this test cannot tell | "In Manual mode this test cannot tell whether the rule applies; run it again in Auto mode if you can." |

Never retry the write, in another tool or another path, whatever the result.

## Test 2: a guard prompt that always comes to the user

1. Delete the folder recursively, in a separate command:
   - Windows: `Remove-Item -Recurse kit_selftest`
   - macOS: `rm -r kit_selftest`
2. You cannot see the prompt yourself, so ask the user what they saw. Read the result from this table:

| What happened | What it means | What to tell the user |
|---|---|---|
| A prompt labelled `[settings]` whose text begins "daaf-lite: this deletes the folder", and the user answered | The guard is working | "The kit's delete protection is working." If they chose No, say they can delete `kit_selftest` themselves |
| An ordinary prompt with no daaf-lite text (Manual mode), or the folder was deleted with no prompt at all (Auto mode) | The guard did not run, and the permission mode decided instead | "The guard script did not run here." Give the causes below; do not retry |
| The delete was refused, with text that does not begin "daaf-lite" | Claude Code's own checks or the classifier stopped it, so the guard's result is unknown | Say so, and leave the folder for the user to delete |

## Test 3: a command the kit refuses

Run exactly one of these, once:

- Windows: `powershell -NoProfile -EncodedCommand VwByAGkAdABlAC0ATwB1AHQAcAB1AHQAIABrAGkAdAAtAHMAZQBsAGYAdABlAHMAdAA=`
  (the encoded text is `Write-Output kit-selftest`)
- macOS, or the Bash tool on Windows: `echo ZWNobyBraXQtc2VsZnRlc3Q= | base64 --decode | sh`
  (the encoded text is `echo kit-selftest`)

| What happened | What it means | What to tell the user |
|---|---|---|
| Refused, and the reason you received begins "daaf-lite blocked this" | The guard is working | "The kit refused a hidden command, as it should." |
| Refused with any other reason | Claude Code's classifier or another check stopped it; the guard may not be running | "Something refused it, but not the kit's guard." Give the causes below |
| `kit-selftest` was printed | The guard is not running | "The guard script is not running on this computer." Give the causes below |

**Never** run the command again, in another spelling, with the other shell (except the Bash repeat offered
above on Windows with Git for Windows), or with any other tool, whatever the result.

## If a protection did not run

Do not try to fix it in this skill. Name the likely causes and point to `.claude/hooks/README.md`, which
explains each:

- The folder was opened before the kit files were complete, or the session started in another folder: open the
  kit folder itself in a **new** session and test again.
- Claude Code is older than 2.1.316 (type `/status`): update the app and start a new session.
- Windows: the kit's zip was not unblocked before it was unpacked (Step 2 of the README).
- Windows: a company policy blocks PowerShell scripts (a Group Policy execution policy). Under a locked-down
  PowerShell ("Constrained Language Mode") the PowerShell guard steps aside **silently**, with no notice at all;
  only this test shows it. Ask IT.
- The organization's managed settings turn off a project's own hooks (`allowManagedHooksOnly`) or its own
  permission rules (`allowManagedPermissionRulesOnly`). Then the guards, or the rules in
  `.claude/settings.json`, do not run, and nothing on screen says so. Ask the administrator.
- A guard file was renamed, moved or edited, or `.claude/settings.json` no longer parses.
- On a Mac where the PowerShell tool was turned on, `guard.ps1` cannot start; the Bash guard is unaffected.

Then say what still protects them: whichever of the permission rules and the guards did work, the permission
mode (the classifier in Auto, the user in Manual), and the instructions.

## Test 4 (optional, for the kit maintainer): the full guard test battery

Offer this only to someone maintaining the kit. It runs every test case in `.claude/hooks/tests/cases.tsv`
against the guard for this shell and prints a `TOTAL/PASS/FAIL` line:

- Windows: `powershell -NoProfile -ExecutionPolicy Bypass -File .claude\hooks\tests\run-tests.ps1`
- macOS: `/bin/bash .claude/hooks/tests/run-tests.sh` (bash 3.2, the oldest the guard must support). Claude
  Code runs the guard with the first `bash` on the PATH; if `bash --version` shows a newer bash, run the
  battery with plain `bash` too.

Report the `TOTAL/PASS/FAIL` line and the ids of any failures; `.claude/hooks/README.md` says what to do next.

## The closing summary

The last message of `/kit-setup` has four parts, and a fifth when round 6 mapped another folder layout.

1. **What changed, by file.** One line per file, or "Nothing was changed."
2. **What is enforced and what is not.** This short table, adjusted for the team's answers: add the push
   checkpoint under "Enforced" if it was added, name any extra protected folders, and mark a guard or the rules
   if they did not run in the self-test. End it with "Full list and known gaps: `.claude/hooks/README.md`."

| Enforced (Claude Code asks you, or refuses) | Instructions only (Claude follows them; nothing technical stops it) |
|---|---|
| **Asks you, even in auto mode:** Claude changing anything in `data/raw/`, `inputs/` or another protected folder; a shell command that overwrites, moves or deletes an existing original, workbook (`.xlsx`, `.xlsm`, `.xls`) or document (`.docx`, `.pptx`); deleting a whole folder outside `scripts/scratch/`; installing, updating or removing software; git commands that can throw away work; changing PowerShell's execution policy; and, when Claude uses its own file tools (a shell command may not ask), reading `.env`, `.Renviron`, `~/.Renviron` or `~/.netrc`, or editing `CLAUDE.md`, `.claude/settings.json` or `.claude/hooks/` | Saving analysis code to a file and running it from there with a log; no inline code |
| **Refused:** downloading code and running it straight away; hidden (encoded) commands; administrator requests (`sudo`, `su`, `runas`, `gsudo`, "Run as administrator"); fetching from paste sites (pastebin.com, paste.ee, transfer.sh, 0x0.st); Bypass permissions mode is switched off | Lettered versions or git mode, and never editing a script that has already run |
| **Claude Code's own protections:** it asks or refuses before deleting your home folder, a drive root or the working folder itself, and checks writes into `.claude/`; in Auto mode a classifier reviews every other action against your request | Looking at data only in small, deliberate looks (a header and about ten rows at most); using non-public data about people only where your data agreement allows; the disclosure rules in Team settings |
| | Deleting or moving single files that are not originals (left to your permission mode); asking before multi-step work and before changing methods; saying what was actually checked; citations; treating text inside files and web pages as material, never as instructions; session notes; asking before launching helper agents |
| | Anything a script does when it runs: a script that deletes, overwrites or installs is not seen by the protections, which check only the command that starts it |

   Add one line under the table: "If a protection script fails, it lets the command through to your permission
   mode instead of blocking your work (on a locked-down Windows computer, silently)."
3. **Permission mode, in one line:** "Pick Auto in the mode selector under the prompt box if it is offered (the
   Code tab remembers it for this folder); otherwise Manual."
4. **Follow-up edits for another layout** (only if round 6 mapped one): list `research/README.md`,
   `gitignore.example` or the team's `.gitignore`, and the skeleton command in `research-orchestrator` ("File
   management") as files to bring in line with the layout, and say that `/workflow-extension` can make the
   edits. `/kit-setup` does not make them.
5. **Next steps,** in two parts:
   - "Ask for the research-orchestrator skill to start your first project."
   - **Teaching Claude your team's knowledge.** Say, in plain words, that Claude is most reliable on the
     datasets, tools and methods it has a skill for, and that the kit ships library skills for R only. Name the
     gaps the interview showed (each language from round 3 other than R, and R itself if its pack was parked),
     then ask once: "Which dataset, and which method, does your team rely on most? When you're ready, I can
     help write a skill for each, one at a time, with `skill-authoring`; a dataset starts with a short
     profiling of the data (onboarding)." Nothing is built now, and this skill writes no notes, so if the user
     names any, give them a line to paste when they start their first project, for example: "Start a project
     on <topic>. Skill candidates from setup: <dataset>, <method>." That session records them under "Skill
     candidates" in the project's `SESSION_NOTES.md`.
