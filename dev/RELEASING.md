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

**3. Fill in `INSTALL_FOR_AGENTS.md`, but do not commit it yet.** In its "Current release" block, set the
version, the archive address, the SHA-256 and the file count. Replace the hash in the two commands of step 5
too (they say `PENDING_SHA256` before the first release, and the previous hash after that). Then run the full
check:

```bash
bash dev/check_kit.sh
```

Gates G9 (the archive) and G10 (the install document against the archive) now run as well. All must pass.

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

**6. Commit `INSTALL_FOR_AGENTS.md` to `main` and push.** Only now does `main` name the new release. Until this
commit lands, `main` keeps naming the previous release, which still installs (before the first release, the
installer stops at "this release is not ready").

**7. Test the install.** On each machine type, follow the laptop checklist in the brief (section 10), starting
with the install checks L-I1 to L-I6, from the published release. Record the results in `qa/`.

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
- **Updating installed kits:** v0.1 has no update path; the installer refuses to install inside or over an
  existing kit, and allows a separate copy in a new folder beside it (how a tester tries the next release
  candidate beside the previous one). Designing updates is future work (brief question N2).
- **Changing an install command:** every changed command in `INSTALL_FOR_AGENTS.md` needs its case in
  `kit/.claude/hooks/tests/cases.tsv` changed to match (gate G10), and the battery rerun on all three machine
  types.
