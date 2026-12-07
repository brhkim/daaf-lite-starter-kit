# Releasing daaf-lite-starter-kit

How the maintainer builds, checks and publishes a release of `brhkim/daaf-lite-starter-kit`
(https://github.com/brhkim/daaf-lite-starter-kit). Publishing is always a person's action: the scripts in
`dev/` build and check, and never push, tag or upload anything.

## What a release is

- **A version tag**, following semantic versioning: `v0.1.0`; a fix is `v0.1.1`; new skills or rules are
  `v0.2.0`. Release candidates for laptop testing are `v0.1.0-rc.1`, `v0.1.0-rc.2`, …, published as GitHub
  **pre-releases**.
- **Two assets** on the GitHub release, both built by `dev/build_release.sh`:
  - `daaf-lite-starter-kit-<version>.zip`: one top folder `daaf-lite-starter-kit/` holding the contents of
    `kit/` plus two generated files, `KIT_VERSION.txt` (one line, `daaf-lite-starter-kit <version> (<date>)`)
    and `MANIFEST.sha256` (the SHA-256 of every other file). Hidden `.claude/` included, LF line endings, no
    executable bits, entries sorted, nothing from `dev/`.
  - `SHA256SUMS.txt`: `<sha256>  daaf-lite-starter-kit-<version>.zip`, for people who install by hand.
- **The pinned address** the installer uses, always the per-tag form:
  `https://github.com/brhkim/daaf-lite-starter-kit/releases/download/<version>/daaf-lite-starter-kit-<version>.zip`
- **Assets are never replaced under an existing tag.** If anything is wrong after publishing, build a new
  version (`v0.1.0-rc.2`, or `v0.1.1`). The installer pins one hash per version, so a replaced asset would make
  every install of that version stop at the fingerprint check.

## What you need

`bash`, `python3` 3.8 or later (standard library only), `git`, and `shasum` (macOS) or `sha256sum` (Linux).
`shellcheck` and `jq` are used by `dev/check_kit.sh` when present. To run the guard battery fully, you need a
Windows laptop without Git for Windows, a Windows laptop with Git for Windows, and a Mac.

## Steps

**1. Check the kit while it is being written.**

```bash
bash dev/check_kit.sh --pre-build
```

This runs gates G1 to G8 and G11, and the parts of G10 that need no archive (brief section 12). Every FAIL must
be fixed or, if it is a justified exception, added to `dev/check_allowlist.tsv` with its reason. The guard
battery runs here once per `awk` the machine has; run it on the other two machine types too:

- Windows (both laptops), in PowerShell from the kit folder:
  `powershell -NoProfile -ExecutionPolicy Bypass -File .claude\hooks\tests\run-tests.ps1`
- Windows with Git for Windows, in Git Bash, and the Mac with `/bin/bash` and the system `awk`:
  `bash .claude/hooks/tests/run-tests.sh`

Each prints a `TOTAL/PASS/FAIL` line; all must pass. Record the results in the project's `qa/` folder.

**2. Commit `kit/` and the `CHANGELOG.md` entry, then build from that commit.** Check that nothing under `kit/`
is uncommitted (`git status --porcelain -- kit/` prints nothing), so the tag will match what you build. Then:

```bash
bash dev/build_release.sh v0.1.0-rc.1
```

It writes the archive and `SHA256SUMS.txt` to the output folder (by default the project's `out/` folder two
levels above the repository; elsewhere pass `--out DIR`), adds a letter-versioned copy
(`YYYY-MM-DDa-daaf-lite-starter-kit-<version>.zip`) for the local record, and prints the **SHA-256** and the
**file count**. `--dry-run` lists what would be packed and writes nothing. Pass `--date YYYY-MM-DD` to rebuild an
identical archive later. If it says the archive already existed with a different SHA-256 and that earlier file
was published, stop: build a new version instead.

**3. Fill in `INSTALL_FOR_AGENTS.md` and `UPDATE_FOR_AGENTS.md`, but do not commit them yet.** In both
"Current release" blocks, set the version, the archive address, the SHA-256 and the file count; the two blocks
must be identical (gate G12). Replace every copy of the hash in their commands too: the two commands of the
installer's step 5 and the two of the updater's step 5 (they say `PENDING_SHA256` until filled in). The
updater's "Earlier releases" table must already list every published release before this one, as
`dev/releases.tsv` does. If the release adds, renames or removes a Team settings key, or renames or moves a kit
file, add a row to the updater's "Team settings changes" or "Files renamed or moved" table (keep the older
rows). If any command changed, regenerate the battery (`python3 dev/gen_cases.py <path of
kit/.claude/hooks/tests/cases.tsv>`) and rerun it. Then run the full check:

```bash
bash dev/check_kit.sh
```

Gates G9 (the archive), G10 (the install document against the archive) and G12 (the update document) now run
as well, and G13 runs the update harness. All must pass.

**3a. Run the update harness against the previous release** (G13 runs it too; run it by hand to read its
output):

```bash
bash dev/test_update.sh --base-zip <previous release zip> --emit-fixture <folder>
```

It installs the previous release into a fixture, customizes it the way a team would, and runs every Bash
command of `UPDATE_FOR_AGENTS.md` on it twice: once to a synthetic next release with exact expectations, and
once to `kit/` as built. Then, on the Windows laptop, run the PowerShell twin on the fixture it wrote, with
Windows PowerShell 5.1 (and again with `-Shell pwsh` if PowerShell 7 is installed):

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File dev\test_update.ps1 -Fixture <folder>\update_fixture_A.zip
```

Both print a `TOTAL` line; all checks must pass. Record the results in `qa/`. For a release that changes the
update commands, also work through "Testing the update on Windows and on a Mac" below.

**4. Tag and publish.**

```bash
git tag -a v0.1.0-rc.1 -m "daaf-lite-starter-kit v0.1.0-rc.1"
git push origin v0.1.0-rc.1
```

On GitHub, create the release for that tag (Releases, then "Draft a new release"), title it
`daaf-lite-starter-kit v0.1.0-rc.1`, paste the `CHANGELOG.md` entry as its notes, tick **Set as a pre-release**
for a release candidate, and upload exactly the two assets: `daaf-lite-starter-kit-v0.1.0-rc.1.zip` and
`SHA256SUMS.txt` (never the letter-versioned copy). With the GitHub command-line tool, the same is:

```bash
gh release create v0.1.0-rc.1 --repo brhkim/daaf-lite-starter-kit --prerelease --title "daaf-lite-starter-kit v0.1.0-rc.1" --notes-file RELEASE_NOTES.md out/daaf-lite-starter-kit-v0.1.0-rc.1.zip out/SHA256SUMS.txt
```

(`RELEASE_NOTES.md` is a file you write with the changelog entry; leave out `--prerelease` for a final release.)

**5. Verify from a clean machine, or at least a clean folder.** The pinned address must resolve and the
download must match:

```bash
curl -fsIL https://github.com/brhkim/daaf-lite-starter-kit/releases/download/v0.1.0-rc.1/daaf-lite-starter-kit-v0.1.0-rc.1.zip
curl -fL --proto '=https' -o check.zip https://github.com/brhkim/daaf-lite-starter-kit/releases/download/v0.1.0-rc.1/daaf-lite-starter-kit-v0.1.0-rc.1.zip
shasum -a 256 check.zip
```

The last line must print the SHA-256 from step 2. If the address does not resolve or the hash differs, delete
the GitHub release (not the tag's history), fix the cause, and publish the next version.

**6. Commit `INSTALL_FOR_AGENTS.md`, `UPDATE_FOR_AGENTS.md` and the new `dev/releases.tsv` line to `main`
together, and push.** Append the release to `dev/releases.tsv` first (version, date, SHA-256, file count,
tab-separated; never edit an older line): the next release's "Earlier releases" table gets this row. Only now does
`main` name the new release. Until this commit lands, `main` keeps naming the previous release, which still
installs and updates (before the first release, the installer stops at "this release is not ready").

**7. Test the install.** On each machine type, follow the laptop checklist in the brief (section 10), starting
with the install checks L-I1 to L-I6, from the published release. Add the update dry runs from the previous
release (update design, section 7.6: D1 to D8, from local copies before publishing and once from GitHub after).
Record the results in `qa/`.

## Testing the update on Windows and on a Mac

The PowerShell commands of `UPDATE_FOR_AGENTS.md` and `dev/test_update.ps1` were written without access to
Windows, and the Mac-only parts of the Bash commands were never run on a Mac. Before publishing a release that
changes the update commands (first `v0.1.0-rc.2`), check the points below, most important first, and record
each result in `qa/`.

**The shell rule changed in rc.2.** Both `INSTALL_FOR_AGENTS.md` and `UPDATE_FOR_AGENTS.md` now choose the shell
by the computer, not by the tools Claude has: on Windows, Claude uses the PowerShell tool for every step and
stops if it is missing; on macOS, Claude uses Bash for every step, even if a PowerShell tool exists. Before
rc.2, having the PowerShell tool meant "Windows", so a Mac with that tool ran the PowerShell commands, and a
Windows laptop offering only Bash ran the Mac commands.

### On Windows

1. **Run `dev/test_update.ps1`** on the fixture from step 3a, with Windows PowerShell 5.1 and again with
   `-Shell pwsh`. Every check should pass, `step13-fail` included. Before 2026-12-03 the PowerShell backup
   counted a file it could not read (here, one held open with no sharing) as backed up, because both
   fingerprints came back empty and compared equal; the backup, restore, put-back and protection check now treat
   an empty fingerprint as a failure, never a match, and steps 8, 10 and 19 print "Could not read" for a kit
   file they cannot read. `step13-fail`, `restore-unreadable`, `protect-unreadable`, `putback-unreadable` and
   the three `unreadable-step*` checks test that; if any fails, record its output in `qa/`. `restore-unique` checks that a
   restore rerun within the same second saves into a new `before_restore_…_2` folder. If the script itself
   stops with an error, record the message: its rc.2 checks have never run.
2. **Failure paths.** Make one kit file read-only, one hidden, and lock one by opening it in a program that
   locks files (for example Excel or Word). Check that step 14 prints "Not copied" and stops (that is, that `$?`
   is false after a failed `Copy-Item`), and that the restore prints "Not restored", "failed: 1" and "Restore
   incomplete." for the same files, and "Restore complete." once they are fixed. Check that step 13 prints "Not
   backed up" and "failed: 1" for the locked file (see item 1).
3. **An interrupted update, and a declined protection edit** (dry runs D5 and D7). Decline the `settings.json`
   Edit, and close the app after step 15. Check what the user is told about their protected folders and ask
   rules, and that step 16's put-back command and protection check bring them back. Then start a new update
   after editing a file that the interrupted update had already replaced: step 3 must offer to restore first,
   and the edit must survive in `before_restore_<date and time>/`.
4. **The `settings.json` check.** In Windows PowerShell 5.1, run `'{"a":[1,2,],}' | ConvertFrom-Json` and see
   whether it parses. The commands also refuse a comma before a closing bracket, so they should say "does not
   parse" either way; check that `settings-parse` and `check-protection` both do.
5. **Links.** Test a skill folder that is a junction to a live folder, and one whose target has been renamed or
   is offline (an unplugged drive or a disconnected share). Both must sort as LINKED, and nothing may be written
   through either. In particular, check that `Get-Item -Force` still reports the offline junction as a link.
   Also test a kit in a OneDrive "files on demand" folder, to confirm that cloud placeholders are not taken for
   links.
6. **The shell rule on a laptop with Git for Windows.** Note which shell tools Claude Code offers there, and
   check that Claude uses PowerShell, or stops if that tool is missing, and never runs the Bash commands.
7. **No prompt from `guard.ps1` on the new commands.** Run `.claude\hooks\tests\run-tests.ps1` (step 1) and, in a
   real session, the guard parse check (`[System.Management.Automation.Language.Parser]::ParseFile`) and
   `undo-version-files` (`Move-Item` to a destination held in a variable): neither may raise a guard prompt.
8. **Run the commands through Claude Code's PowerShell tool, not only through `dev/test_update.ps1`.** The script
   writes each command to a `.ps1` file with a byte-order mark and runs it with `-File`; Claude Code may pass it
   differently. Check that the 2,000-character one-liners arrive intact, including double quotes inside single
   quotes (`'**If "Set up" says "not yet"**'`), backticks (`` "`t" ``, `` "`r" ``) and `$( … )`. Check that the
   `Write-Host` line "Unsafe path skipped" reaches Claude.
9. **Windows PowerShell 5.1 and PowerShell 7 both,** and Constrained Language Mode: on a laptop in that mode, the
   first failure must mention "language mode" and come before step 13 (expected at step 8), and nothing in the
   kit may have changed.
10. **The merge on Windows.** With a user edit that adds one line under a heading, one that moves a line, and one
    that deletes one of several blank lines, see whether Claude places each change correctly from the three
    versions of the file (the PowerShell "what you changed" output gives no line positions).
11. **Awkward kit folder paths:** spaces, square brackets (`Research [2026]`), an apostrophe, a non-ASCII letter
    (é), a OneDrive path, and a path long enough that `_daaf_lite_update\base\…\funders-research-health-tech.md`
    passes 260 characters. Watch `New-Item -Path` and `Copy-Item -Destination`, which are not `-LiteralPath`, and
    the `Substring` arithmetic in the restore command.
12. **Encodings.** Use files with a UTF-8 byte-order mark, with Windows line endings, and one saved as UTF-16
    ("Unicode" in Notepad). Expect REFRESH or UPDATE, never KEEP. Read `user.block.txt` (written with Windows
    line endings) and confirm that the Edit into `CLAUDE.md` adds no carriage returns.
13. **The network route** (the scripts test only the local-files route): `Invoke-WebRequest` behind a
    corporate proxy. After a failed download, a rerun must say "Staging folder already exists", and the leftover
    folder must be handled as step 2 says. Check whether the downloaded zip or the unpacked `guard.ps1` carries
    a "came from the internet" mark, and that the guard runs after step 15 (the guard self-test).
14. **Auto mode's classifier** on `Expand-Archive` writing `.claude` folders, on steps 13 to 15 and 17 copying
    into `.claude\`, and on the restore. Check that Claude asks to switch to Manual mode before step 15 and
    before a restore. Count the prompts in Auto mode and in Manual mode (about twenty), and compare them with
    what step 1 and the plan tell the user.
15. **Step 3 on unusual reports:** a one-line `UPDATE_REPORT.md`, an empty one, and two backup folders made on
    one day.

### On a Mac

1. **Run the update harness with the Mac's own tools:** `bash dev/test_update.sh --base-zip <previous release
   zip> --bash /bin/bash`. This runs every Bash command with the Mac's bash 3.2, BSD tools and system `awk`, and
   uses `ditto` for step 6.
2. **The JSON check reads a relative path.** `settings-parse` and `check-protection` call `osascript -l
   JavaScript` with the relative path `.claude/settings.json`. In a real session, check that both print
   "settings.json parses" for the kit's file, and "does not parse" after you add a comma before a closing
   bracket. If `osascript` resolves the path against another folder, both would report a failure for a good
   file.
3. **Undoing by hand:** in Terminal, in the kit folder, `ditto "<backup folder>/files" .` must merge the
   folders and keep the team's own skills and `.claude/settings.local.json`.
4. **The shell rule:** with a PowerShell tool turned on, check that Claude still uses Bash.

## When something goes wrong

- **`check_kit.sh` fails G9 with "kit/ changed since the build":** you edited `kit/` after building. Commit and
  rebuild.
- **G10 fails with "install command not in the battery":** every command in `INSTALL_FOR_AGENTS.md` must also be
  a must-allow or must-ask case in `kit/.claude/hooks/tests/cases.tsv`, so an install run from inside an
  existing kit folder is known to pass the guards. Add the case (with the release address written as the
  battery writes it) and rerun the battery.
- **The installer reports a fingerprint mismatch for a published release:** do not replace the asset. Check
  whether the file on GitHub matches `SHA256SUMS.txt`; if it does not, delete that release and publish a new
  version.
- **Updating installed kits:** a user updates through `UPDATE_FOR_AGENTS.md`, from a session opened in the kit
  folder. It downloads the new release and a fresh copy of the installed one, compares every kit file with
  both, backs up what it replaces, and keeps the team's settings and edits. It is tested by G12 (the document),
  G13 (`dev/test_update.sh`), the PowerShell twin `dev/test_update.ps1` on Windows, and the laptop dry runs. The
  installer still refuses to install inside or over an existing kit, and allows a separate copy beside it.
- **Changing an update command:** change its battery case too (G12; regenerate with `dev/gen_cases.py`), then
  rerun the harness and both batteries. Keep the `<!-- cmd: NAME -->` comment before each pair of blocks: the
  harness finds the commands by it.
- **Changing an install command:** every changed command in `INSTALL_FOR_AGENTS.md` needs its case in
  `kit/.claude/hooks/tests/cases.tsv` changed to match (gate G10), and the battery rerun on all three machine
  types.
