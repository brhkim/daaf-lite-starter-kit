# Session notes: sections, updates, resuming and AI disclosure

Read this when creating or updating a project's `SESSION_NOTES.md`, when resuming a project, or when a
conversation is ending. The template is `templates/SESSION_NOTES.md` in this skill's folder. The main
conversation owns the notes: helper agents never edit them, and say in their reports what should be added.

## Sections

| Section | What goes in it |
|---------|-----------------|
| Question as first asked (header line) | The user's request in their own words, written when the notes are created and never rewritten, so a later session can tell whether the work still answers it |
| Current state | At most 15 lines, rewritten (not appended) at each update: where things stand right now |
| Accomplishments | What was finished, with file paths |
| Key decisions | Each dated, with who decided and why, including any change made after results were seen |
| Caveats found | Data gaps, changed definitions, coverage limits and other caveats found during the work, each dated with where it was found; every one goes into the limitations of any write-up |
| In progress | What was underway when the notes were last updated |
| Open questions | What is waiting on the user, a data owner or a colleague |
| Skill candidates | Datasets, packages or methods no skill covers, and whether a skill was offered, built, declined or put off until later |
| Handoff | What a fresh conversation needs to read and do first |
| AI disclosure | Which AI tool and model were used, for what, and who made the analytical decisions |

## When to update

Create the notes at the first milestone, with the question as first asked (copy the user's first request; if
the work has already moved on from it, write both). Update them when:

- a plan or advisory outline is agreed (accomplishments, key decisions);
- a methodology decision is made (key decisions);
- a caveat is found: a data gap, a changed definition, a coverage limit (caveats found);
- a deliverable is finished: a script run, a review returned (accomplishments);
- a skill is offered for a dataset, package or method, and the user answers (skill candidates);
- the user switches topic (in progress);
- the conversation is ending or growing long (every section, including handoff).

Never update them on every turn: notes that grow without editing become unreadable. Keep "Current state"
short; move detail into the other sections.

## Resuming

When the user resumes a project, read `SESSION_NOTES.md` first, then the newest scripts and reports it names.
Summarise in two or three sentences where things stand and what you propose next, and confirm before
continuing. If the work has drifted from the question as first asked, say so.

## One task per session

Suggest a new session when the task changes or the session has grown long. Before it ends, update the notes so
the next one can start from them, and give the user a one-line prompt to paste into the new session (opened on
the kit folder in the Code tab), such as:
"Read `research/2026-11-03_County_Rates/SESSION_NOTES.md` and continue from the handoff."

## AI disclosure

Name the tool and model, what they contributed, and who made the analytical decisions. Ask the user which
model they used if you cannot tell, and ask who made the decisions rather than assuming: the template leaves
it as a fill-in. For example: "Drafted and ran scripts 01 to 03 and reviewed script 02 with Claude Code in the Claude
Desktop app (model as shown in the model picker under the prompt box). Analytical decisions were made by: <who, for example the analyst, with which
decisions, if any, proposed by the AI and accepted>."
