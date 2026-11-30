# Team governance for skills

When one person writes a skill for themselves, governance is unnecessary. Once several people rely on the
same skill, three things go wrong unless the team agrees how skills are owned and shared:

- **Conflicting copies.** Two analysts each "improve" their own copy, and the agent behaves differently
  depending on whose folder it runs in.
- **Silent staleness.** The skill was written for last year's package version, and nobody can tell.
- **Overlap.** Two skills both claim the same task, and the agent picks one unpredictably.

The habits below prevent all three with or without git, without special tools, and without much overhead.

## 1. The footer is the skill's label

Every team skill ends with this footer. It is how both people and the agent know who owns the skill, how
fresh it is, and where its edges are:

```markdown
## About this skill
- Source: <written by the team / adapted from …>.
- Last updated: <YYYY-MM-DD>. Written against: <software and package versions, or "n/a">.
- Owner: <person or role>. Boundaries: <neighbouring skills and when to use them instead>.
- Content beyond this skill is general model knowledge. Say so, and offer to check against the installed version's documentation.
```

Field by field:

| Field | What to write | Why it matters |
|---|---|---|
| Source | Who wrote it, and anything it was adapted from | Tells readers where the authority comes from |
| Last updated | The date the content last changed (not the date it was copied) | The quickest way to tell whether a copy is current |
| Written against | Exact versions: `SAS 9.4M8`, `R 4.4.1, fixest 0.12.1, data.table 1.15.4`, `Stata 18` | Behaviour and defaults change between versions; after an upgrade, these are the skills to recheck |
| Owner | A person or a role ("the methods lead") | Someone approves changes and answers "is this still right?" |
| Boundaries | The neighbouring skills and the line between them | Keeps the agent from mixing two skills' rules |
| Last line | Keep as written | Reminds the agent to say when it is going beyond what the team wrote |

The agent reads the footer too. When a user's installed version differs from "Written against", the agent
should mention it and offer to check the documentation for the installed version.

## 2. Ownership and changes

- **One owner per skill.** Anyone may suggest a change; the owner decides and edits the master copy.
- **Change the master first, then copy out.** Never fix a kit folder's copy and leave the master behind.
- **Record what changed.** A short `CHANGES.md` beside `SKILL.md` in the master folder: date, what changed,
  why, who approved. (Claude reads it only if asked; it costs nothing in normal
  use.)
- **Review after upgrades.** When the team moves to a new version of SAS, R, Stata or a key package, the
  owner looks at every skill whose "Written against" names it.
- **Retire deliberately.** A skill nobody uses, or one replaced by a script, is removed from the master
  location and from every kit folder's copy. Leaving a stale skill in place is worse than having none, because the agent
  still follows it.

## 3. Boundaries between overlapping skills

When two skills could both apply, write the line into **both** descriptions and both footers, in the same
words:

```yaml
# In coding-standards
description: >-
  … Not for SAS-specific conventions (library references, merge checks, log review): use sas-conventions.

# In sas-conventions
description: >-
  … Not for script headers, script versions or the project folder layout: use coding-standards.
```

If you cannot state the line in one sentence, the two skills probably should be one skill, or one should
explicitly build on the other ("Follow `coding-standards` first; this skill adds only…").

## 4. Personal skills extend team skills; they never fork them

People will have personal preferences: a favourite way of laying out a table, extra checks they like.
Those belong in a **personal skill with its own name** in `~/.claude/skills/` (on Windows,
`%USERPROFILE%\.claude\skills\`), never in an edited copy of the team skill.

Two reasons:

- **A same-named copy hides the team skill.** When a personal skill and a team skill in the kit folder have
  the same name, Claude Code uses the personal one and silently drops the team skill for that person, so
  the team's later fixes never reach them.
- **A renamed copy drifts.** If you copy `sas-conventions` to `my-sas-conventions` and edit it, the team's
  later fixes never reach you, and the agent now sees two skills claiming the same task.

The pattern that works is a small add-on skill:

```yaml
---
name: my-sas-extras
description: >-
  Personal additions to the team's sas-conventions skill: my preferred PROC TABULATE layout and an extra
  frequency check on new county files. Use together with sas-conventions when I write SAS. The team skill
  wins where the two disagree.
---
```

Its body lists only the additions, and says at the top: "Follow `sas-conventions` (team skill) first.
These are extras; where they conflict, the team skill wins." If an addition turns out to be useful to
everyone, propose it to the owner for the team skill.

## 5. Sharing skills without git

The kit's default is lettered versions, or git mode if Team settings say git (`CLAUDE.md`, "Script
versions"). Without git, skills are shared as plain folders. The rule is **one canonical copy**:

1. **Agree one master location** for team skills: a folder on the team's shared drive, for example
   `<shared drive>/claude-skills/`, with one subfolder per skill exactly as it appears in a kit folder
   (`sas-conventions/SKILL.md`, `sas-conventions/references/…`).
2. **Each kit folder gets a copy.** Copy the skill folder into the kit folder's `.claude/skills/` (the
   kit folder is the top folder, holding `CLAUDE.md`; never a project folder under `research/`) when the
   kit is set up or the skill is needed. Copy the whole folder, not just `SKILL.md`, so the references
   come too.
3. **Check currency by the footer.** Before relying on a kit folder's copy, compare its "Last updated"
   date (and "Written against" versions) with the master's. If the master is newer, replace that copy
   with a fresh one.
4. **Never edit a kit folder's copy in place.** Propose the change to the owner, who updates the master;
   then refresh the copy. If something must change urgently for one kit folder, tell the owner the same
   day.
5. **Personal skills stay personal.** They live in your own `~/.claude/skills/`, not in the master folder.

Avoid putting the master in a cloud-synced folder that can create "conflicted copy" duplicates; a plain
network share or a single owner's controlled folder is safer.

**In git mode.** If Team settings say git, the team's repository can be the master location instead. The
owner commits each change to a skill, and everyone updates their kit folder from the repository rather than
copying folders by hand. Rules 4 and 5 still hold: propose changes to the owner, and keep personal skills
out of the shared copy. Keep the footer's date current too, since it is what Claude and readers see.

**Linking to the master instead of copying (optional, check in your version).** Claude Code reads a skill
folder in `.claude/skills/` that is a symbolic link to a folder elsewhere, so a team could link each kit
folder's skill to the master. This has trade-offs: on Windows, creating links may need rights a team does
not have, network drives may be slow or unavailable offline, and a change to the master reaches everyone at
once. Test it on your laptops with `/skills` before adopting it.

## 6. A quick health check for a team's skills

Once a quarter, or after an upgrade, the owners can go through this list:

- Does every skill have an owner, a date and "Written against" versions in its footer?
- Do the kit folders' copies match the master (dates agree)?
- Do any two skills claim the same task without a stated boundary?
- Has any skill gone unused? Retire it or fix its description.
- Has any skill's task become identical every time? Replace the judgment parts with a script, and shrink
  the skill to "run this script and check its output."
