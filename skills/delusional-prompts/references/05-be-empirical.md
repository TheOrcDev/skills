# 05. Be empirical

## Exact prompt

`be empirical. prove it with numbers`

## What it really asks

Replace "looks fine" and "should work" with a measurement. Every claim in the project gets a number from a command, and every number gets a threshold that can fail.

## How to measure

- List the claims the work depends on ("it is fast", "it looks right", "it never leaks").
- For each one, define a metric, how to measure it, and a pass threshold.
- Run the measurement on real data and on the real build, not a mock.
- Run it over a whole set of cases, and report how many would fail the new gate.

## Guardrails

- A gate must be able to fail. Seed a known fault and show that the gate catches it.
- Thresholds come from measured data, not from taste.
- Report the number and the threshold together, and the count of cases that fail.
- Prefer the real exported build and real inputs over a developer shortcut.
- Do not tune a threshold to make the failures go away.

## Example

Long Thaw, a game. A character's hand was 95% buried inside his coat while gathering, and nobody had seen it. The new gate allows at most 3% of the hand inside the body in any frame. When it ran over the existing clips, 20 of 32 would fail. Pickaxe lag of up to 185 mm went to 0.

Back to the [skill](../SKILL.md).
