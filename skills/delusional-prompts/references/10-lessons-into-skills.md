# 10. Lessons become skills

## Exact prompt

`turn everything we learned into skills and push it to main`

## What it really asks

Write down what this project taught you in a form an agent can load next time: a skill with rules, each one with the failure that set it. The mistakes are already paid for, so they should not be paid for again.

## How to measure

- Collect the lessons from this run: each finding, each surprise, each gate added.
- Group them into a small number of skills by task (setup, review, testing, one per area).
- Check every skill: its links resolve, its frontmatter parses, it has no secrets, no private paths and no personal data.
- Count the skills and the links checked.

## Guardrails

- Every rule carries the failure behind it. A rule with no story gets cut.
- No secrets, tokens, private paths, machine names or personal data in a skill.
- Every relative link must resolve. Check them with a script.
- The skill description says when to use it, in plain words.
- Keep each `SKILL.md` short and move detail into reference files.
- Push to the default branch only if the user asked for that. Otherwise open a PR and stop.

## Example

TheOrcDev/skills, the godot-voxel-survival collection: 14 skills written from building Long Thaw, with 198 links checked and all of them resolving.

Back to the [skill](../SKILL.md).
