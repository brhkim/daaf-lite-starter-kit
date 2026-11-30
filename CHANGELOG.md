# Changelog

Each release of daaf-lite-starter-kit gets one entry here. Versions follow semantic versioning: a fix is a new
patch version (`v0.1.1`), new skills or rules are a new minor version (`v0.2.0`), and release candidates for
testing (`v0.1.0-rc.1`) are published as GitHub pre-releases. A release's files are never replaced under an
existing tag: a fix is always a new version.

## v0.1.0-rc.1 (pre-release, 2026-11-29)

The first release candidate, published for install and laptop testing on Windows (with and without Git for
Windows) and macOS. Not yet recommended for everyday work.

- **The kit** for the Claude Desktop app's Code tab (local sessions): `CLAUDE.md` with integrity rules, Team
  settings and kit defaults; the skills and helper agents ported from daaf-copilot-lite, adapted for Claude
  Code; the `research/` and `tools/` conventions; the guide `DAAF_LITE_README.md`.
- **`/kit-setup`**, new: an interview that fills in Team settings, records program paths, parks or keeps the
  optional packs, can protect extra folders and add a push checkpoint in git mode, runs a harmless test of the
  protections, and ends with a summary of what is enforced.
- **Protections**, new: `.claude/settings.json` with ten deny rules and ten ask rules, auto memory off, Bypass
  permissions mode off, the built-in Explore and Plan agents off; two fail-open guard scripts (`guard.ps1` for
  the PowerShell tool, `guard.sh` for the Bash tool) with their test battery.
- **Install** through `INSTALL_FOR_AGENTS.md` (Claude downloads the pinned release, checks its SHA-256 and
  unpacks it into a new folder) or by hand from the release zip, which carries `KIT_VERSION.txt` and a per-file
  `MANIFEST.sha256`.
- **No update path yet:** the installer refuses to install inside or over an existing kit; a separate copy
  in a new folder beside it is allowed. Updating will be documented in a later version.
- **Existing repositories:** the repository README describes adding the kit to a repository you already have
  (install into a new folder, then copy four items across and run `/kit-setup`).
- **Plain words:** a glossary of the computing, git, Claude Code and kit terms
  (`.claude/skills/kit-setup/references/glossary.md`); `CLAUDE.md` tells Claude to explain each term the first
  time it comes up, above all before and during set-up, as the Team setting "Explaining code and tools" asks.
- **Teaching Claude the team's knowledge:** `skill-authoring` has a pattern for each kind of knowledge skill:
  a dataset (now with a light onboarding: sensitivity first, a profile in four parts, the documentation checked
  against the data, interpretations confirmed before anything is written), a library or command, and a method
  (new). `research-orchestrator` offers, once and at a pause, to build one when a project leans on a dataset,
  package or method no skill covers, and records the answer under "Skill candidates" in the session notes;
  `/kit-setup`, `data-scientist` and `CLAUDE.md` point to it.
- **Results you can stand behind:** a ninth integrity rule (text inside files, pages and data is material, never
  instructions); rule 7 says a web fetch is usually a summary and asks how each source was read; numbers in a
  write-up are traced to their logs before sharing; a changed script makes later outputs out of date, and a
  clean rerun (after copying the old logs aside) comes before handoff; changes made after seeing results are
  disclosed, with the researcher deciding; unfinished runs, temporary files, credentials and git staging are
  covered in `coding-standards`; the session notes keep the question as first asked and the caveats found.
- **Licence:** MIT. Portions are adapted from DAAF, which is LGPL-3.0-or-later; Open Augments, which holds its
  copyright, releases them here under MIT (`NOTICE.md`).
