# 04. Study the real thing

## Exact prompt

`go study how the real thing works`

## What it really asks

Do not invent how something works. Find the real system (a human motion, a protocol, a file format, a competitor's behavior, a standard) and build from how it actually works.

## How to measure

- Name the real thing and the source you studied: a guide, a spec, a reference implementation, a recording.
- Turn what you learned into numbers or rules the code can be checked against: timings, ranges, sequences, limits.
- Compare the result with the source after building, side by side.

## Guardrails

- Cite the source in the plan and in a code comment. "Studied it" with no source does not count.
- Extract rules from the source, then write the check that enforces them. Do not rely on looks.
- If the source and the project disagree, show both and ask. Do not pick quietly.
- Respect licenses. Learn from a source, do not copy code you may not copy.
- The rule must be guarded by a test, so a later change cannot undo it quietly.

## Example

Long Thaw, a game. The digging looked wrong. The agent studied a real shovelling guide and rebuilt the dig as a 2.6 second loop driven from the legs, the way a person digs. A test now guards it.

Back to the [skill](../SKILL.md).
