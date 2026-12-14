# 09. Every bug becomes a test

## Exact prompt

`turn every bug we fixed into a test that fails on the old code`

## What it really asks

Go through the bugs already fixed and make sure each one has a test that would catch it coming back. A test that never failed proves nothing, so each test must fail on the old code.

## How to measure

- List fixed bugs from the history: commits, closed issues, PRs with "fix" in them.
- For each one, find the test that covers it. If there is none, write one.
- Run the test against the code from before the fix and show the failure. Then run it on the fixed code and show the pass.
- Report: bugs reviewed, tests added, tests proven to fail on old code.

## Guardrails

- The failure on the old code is part of the proof. Save the output.
- Test the cause, not the symptom, so the next bug in the same spot is caught too.
- Keep tests fast and not flaky. A flaky test is a bug of its own.
- Do not change the fix to make the test pass. Change the test only if it was wrong, and say so.
- Skip bugs that cannot be reproduced in a test and list them with the reason.

## Example

Videorc #3085. The new tests fail on the old code and pass on the fix.

Back to the [skill](../SKILL.md).
