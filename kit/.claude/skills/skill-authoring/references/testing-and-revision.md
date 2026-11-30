# Testing and revision

A skill is a hypothesis: "with these instructions, the agent will do this task the way our expert would."
Testing on real work is how you find out whether that is true. This file covers how to build test prompts,
how to run a test that tells you something, what to watch for, and how to revise without the skill growing
out of control.

## 1. Start from one real task

The fastest route to a good skill is to work through **one real, moderately hard task** with the agent
first, without the skill, and notice what you keep having to tell it: table names, which log messages
matter, which merge keys are unique, how the output should look. That repeated context is exactly what the
skill should hold. Write the skill from it, then test it on a *different* real task.

If the team already knows the task well, a useful variation is a **before-and-after check**:

1. Run one real task in a new session without the skill. Note the specific mistakes or gaps.
2. Write just enough skill to address those gaps.
3. Run the same kind of task again with the skill. Compare.

This keeps the skill focused on problems that actually happen rather than ones you imagine.

## 2. Write realistic test prompts

Write two or three prompts the way a colleague would actually type them: casual, specific, with real
file names and a bit of context. Do not name the skill.

Good:

```
the 2024 county file came in, can you add it to the panel program and tell me if anything looks off

I need to put this year's results into the summary workbook, same layout as last time

can you check whether 04_merge_b.sas does the right thing with the counties that split in 2019
```

Weak (too generic to tell you anything):

```
help with SAS
update the spreadsheet
```

## 3. Test whether the skill is chosen, and whether it is chosen wrongly

**Should trigger.** Five or so different phrasings of requests the skill should handle: formal and casual,
with and without file names, and at least one where the user does not mention the obvious keyword.

**Should not trigger.** Five or so *near misses*: requests that share words with the skill but need
something else. For a SAS conventions skill: "convert this SAS program to R" (it may still apply, decide
which you want), "what does PROC GLIMMIX estimate?" (a methods question, not conventions), "fix the header
on 03_clean_a.R" (`coding-standards`). An obviously unrelated request ("write a poem") tests nothing.

Quick checks in the session:

- `/skills` shows that the skill is listed, and where it comes from (or ask "What skills are available?").
- Ask "When would you use the `<name>` skill?" and compare the answer with your intent.
- If a test request does not pick the skill up, the description is missing the user's words. If a near
  miss does pick it up, add a "Not for…" clause.

## 4. Run the real-work test

1. **Use a new session** (the user starts one on the kit folder in the Code tab). The authoring session
   knows too much, and a skill it already invoked stays there in its old form.
2. Give it one of your realistic prompts, on a copy of real project material.
3. Let it work. Answer its checkpoint questions as the user would.
4. Read the result as the expert would. Is it an 80–90% draft you would accept with light edits?

## 5. What to watch for

| You see | It usually means | Change |
|---|---|---|
| The skill is not used | Description lacks the user's words | Rewrite the description |
| A step is skipped | The step has no reason, or is buried in a paragraph | Give the reason; make it a numbered step; move it earlier |
| It does not stop at a checkpoint | The checkpoint is not visible or not specific | Use the checkpoint block format; say exactly what to show and what to wait for |
| It never opens a reference file | `SKILL.md` does not say when | Point to the file from the step that needs it ("Before recoding X, open …") |
| It opens the same reference every time | That content is needed every time | Move the key part into `SKILL.md` |
| It writes code a team script already does | The script is not named clearly | "Run `tools/fill_report_table_c.R`; do not rewrite it." |
| It follows a rule too literally | The rule has no reason | Add the reason so it can judge edge cases |
| Output is right but wordy or slow | Too much explanation in the skill | Cut what the model already knows; keep the team-specific parts |

## 6. Revise in small steps

- Bring specific observations back to an authoring session: "In the test it skipped the log review and
  never opened `references/log-messages.md`."
- Fix the smallest thing that explains the failure. One change per round makes it clear what helped.
- Claude Code picks up each edit by itself; retest in a new session.
- Keep a short revision log in a `CHANGES.md` file beside `SKILL.md`: date, what went wrong, what you
  changed. (See `team-governance.md` for why this helps when copies are shared.)
- Update the "Last updated" date in the footer whenever the content changes.

**When to stop.** Stop when a real task comes out right twice in a row, when the feedback has run dry, or
when the remaining problems are rare enough to document as gotchas rather than engineer around. A skill
that tries to handle every edge case becomes long, slow and harder to follow.

## 7. Try it with the models your team uses

Skills behave a little differently on different models. Cheaper, faster models usually need more explicit
steps; stronger models may need less. If the team switches models (the model picker under the prompt box), rerun one realistic test.
Aim for instructions that work on the model most people actually use.

## 8. Ask the people who use it

Once a skill is shared, ask two or three colleagues after a week: did it start when you expected? Was
anything unclear? What did you have to correct? Different people hit different edge cases. Route their
answers to the skill's owner, who decides what changes.
