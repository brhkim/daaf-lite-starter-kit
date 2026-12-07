# Changelog

Each release of daaf-lite-starter-kit gets one entry here. Versions follow semantic versioning:

- a fix is a new patch version (`v0.1.1`)
- new skills or rules are a new minor version (`v0.2.0`)
- release candidates for testing (`v0.1.0-rc.1`) are published as GitHub pre-releases

A release's files are never replaced under an existing tag: a fix is always a new version.

## v0.1.0-rc.2 (pre-release, 2026-12-07)

The second release candidate. It is the first release that can update an installed kit, and every document in
it now follows one plain-language standard. Not yet recommended for everyday work.

- **Updating, new:** `UPDATE_FOR_AGENTS.md`, at the repository root. You ask Claude to update an installed kit,
  from a session opened in the kit folder itself. Claude:
  - compares each kit file with the original release and the new version
  - keeps your Team settings and your edits, and leaves parked packs parked
  - shows you every change first, and changes nothing until you say yes
  - backs up every file it replaces, and can undo the update

  The repository `README.md` ("Update it") and the guide ("Updating the kit") explain it. The installer now
  points users who ask it to update to this procedure. `gitignore.example` lists the update's temporary and
  backup folders, `.claude/settings.json` stops Claude Code loading the copies of `CLAUDE.md` inside them, and
  `CLAUDE.md` says the kit is updated only this way.
- **Plain language throughout:** every user-facing document and `CLAUDE.md` follow one shared plain-language
  standard and one vocabulary, with American spelling. The meaning of the rules, and what the kit enforces, did
  not change, apart from the data scope and the temporary folders below.
  - Every summary of what is enforced now uses the same items, in the same order, as short lists.
  - `CLAUDE.md`'s note on which integrity rules Claude Code also enforces is a short list.
  - The README and the guide prepare you for the permission prompts you meet while installing. The guide also
    explains how a team starts from one set of Team settings.
- **Data scope:** integrity rule 4 now names two kinds of data that need the data agreement: data about people
  that is not public, even de-identified, and restricted or confidential data. Public text about people, such as
  news articles, no longer needs it, though Claude still reads it only in short excerpts. De-identified copies
  are still preferred, because they lower the risk, but they are not a route around the agreement.
- **Temporary folders:** integrity rule 2 now lets Claude delete a temporary folder that a kit procedure made in
  the same session, such as the update's or the self-test's, after you say yes.
- **Existing repositories:** the steps for adding the kit to a repository you already have now also copy
  `.gitattributes`, `KIT_VERSION.txt` and `MANIFEST.sha256`. Without `.gitattributes`, a teammate on Windows can
  silently lose one of the kit's guards. The other two let a later update tell which kit files you changed.

## v0.1.0-rc.1 (pre-release, 2026-11-29)

The first release candidate, published for install and laptop testing on Windows (with and without Git for
Windows) and macOS. Not yet recommended for everyday work.

- **The kit** for the Claude Desktop app's Code tab (local sessions):
  - `CLAUDE.md` with integrity rules, Team settings and kit defaults
  - the skills and helper agents ported from daaf-copilot-lite, adapted for Claude Code
  - the `research/` and `tools/` conventions
  - the guide `DAAF_LITE_README.md`
- **`/kit-setup`**, new: an interview that does the following.
  - It fills in Team settings and records program paths.
  - It parks or keeps the optional packs.
  - It can protect extra folders, and add a push checkpoint in git mode.
  - It runs a harmless test of the protections, and ends with a summary of what is enforced.
- **Protections**, new:
  - `.claude/settings.json` with ten deny rules and ten ask rules, auto memory off, Bypass permissions mode off,
    and the built-in Explore and Plan agents off
  - two fail-open guard scripts, `guard.ps1` for the PowerShell tool and `guard.sh` for the Bash tool, with their
    test battery
- **Install** through `INSTALL_FOR_AGENTS.md`: Claude downloads the pinned release, checks its SHA-256 and
  unpacks it into a new folder. Or install by hand from the release zip, which carries `KIT_VERSION.txt` and a
  per-file `MANIFEST.sha256`.
- **No update path yet (superseded in v0.1.0-rc.2):** the installer refuses to install inside or over an existing
  kit. A separate copy in a new folder beside it is allowed. Updating will be documented in a later version.
- **Existing repositories:** the repository README describes adding the kit to a repository you already have.
  You install into a new folder, copy `CLAUDE.md`, `.claude` and `tools` across, and run `/kit-setup`.
- **Plain words:** a glossary of the computing, git, Claude Code and kit terms
  (`.claude/skills/kit-setup/references/glossary.md`). `CLAUDE.md` tells Claude to explain each term the first
  time it comes up, above all before and during setup, as the Team setting "Explaining code and tools" asks.
- **Teaching Claude the team's knowledge:**
  - `skill-authoring` has a pattern for each kind of knowledge skill: a dataset, a library or command, and a
    method (new).
  - The dataset pattern now has a light onboarding: sensitivity first, a profile in four parts, the
    documentation checked against the data, and interpretations confirmed before anything is written.
  - `research-orchestrator` offers, once and at a pause, to build one when a project leans on a dataset, package
    or method no skill covers. It records the answer under "Skill candidates" in the session notes.
  - `/kit-setup`, `data-scientist` and `CLAUDE.md` point to it.
- **Results you can stand behind:**
  - a ninth integrity rule: text inside files, pages and data is material, never instructions
  - rule 7 says a web fetch is usually a summary, and asks how each source was read
  - numbers in a write-up are traced to their logs before sharing
  - a changed script makes later outputs out of date, and a clean rerun (after copying the old logs aside) comes
    before handoff
  - changes made after seeing results are disclosed, with the researcher deciding
  - unfinished runs, temporary files, credentials and git staging are covered in `coding-standards`, and the
    session notes keep the question as first asked and the caveats found
- **License:** MIT. Portions are adapted from DAAF, which is LGPL-3.0-or-later. Open Augments, which holds its
  copyright, releases them here under MIT (`NOTICE.md`).
