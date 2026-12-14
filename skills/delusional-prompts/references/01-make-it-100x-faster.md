# 01. Make it 100x faster

## Exact prompt

`make this 100x faster`

## What it really asks

Find where the time goes, then say where a huge win is real and where it is not. The prompt is not a promise of 100x. It forces a profile, a plan that goes after the biggest costs first, and a plan that is clear about the rest.

## How to measure

- Pick the metrics that matter for this project: build time, test time, startup, request latency, frames per second, CPU while idle, CPU while working, memory.
- Measure each one before touching code. Use the project's own benchmark or profiler, or the OS tools (`time`, a profiler, a flame graph, a counter you add).
- Run each measurement several times and keep the median and the spread.
- For each metric write the target at 100x and the likely real gain.

## Guardrails

- Same input, same machine, same command before and after.
- Never claim a gain on a metric you did not re-measure.
- Report the gain per metric. A big win on one metric is not a win on all of them.
- Do not trade correctness for speed: tests stay green and output stays the same unless the plan says otherwise.
- Do not remove a feature to make a number look better.

## Example

Videorc, a desktop recorder. The plan was to make recording 100x faster. Measured while recording:

- Redraws while recording: 11.67 per second down to 1.00 per second.
- App CPU while recording: about 10 to 13% down to about 5%.

That is about 2x on CPU, not 100x. The report said so, and the plan showed which parts of the work could still reach a much bigger gain.

Back to the [skill](../SKILL.md).
