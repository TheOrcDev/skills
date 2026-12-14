# 03. A different model reviews the work

## Exact prompt

`never let the model that wrote the code review it. use a different model`

## What it really asks

A model reviewing its own code looks for what it already expected. A different model has different blind spots, so it finds different bugs. This prompt is also the review rule for every other prompt in this skill.

## How to measure

- Count findings per review, by severity, and how many were real.
- Count findings the author model did not catch in its own checks.
- For each finding, record whether a test or gate had missed it, and why.
- A review "passes" only when the reviewer re-ran the checks itself.

## Guardrails

- The reviewer is a different model family when one is available. If not, a fresh session on a different model. Never the same session.
- Give the reviewer the commits, the plan and the proof files. Do not give it the author's summary of how well it went.
- The reviewer re-measures. It does not trust the author's numbers.
- Findings are numbered, with a severity and a verdict: PASS or NOT PASS.
- A finding closes only on fresh evidence, such as a new run or a new test, never on the author's say-so.
- If no second model is available, say so in the report and mark the work as unreviewed. Do not review it yourself and call it reviewed.

## Example

Videorc PR #3085 fixed Windows file lock handling. The review by a different model caught Windows lock bugs, including a wait on `EPERM` that could hang. They were fixed and the PR merged.

Long Thaw, a game built by agent lanes: a different model caught a bow mounted 180 degrees backwards that the author's checks had passed.

Back to the [skill](../SKILL.md).
