# 06. Find every memory leak

## Exact prompt

`find every memory leak`

## What it really asks

Look for memory that grows and never comes back, in every long-running path: listeners, timers, caches, handles, buffers, native resources, closures that hold big objects.

## How to measure

- Build a repeatable run that does the same work many times (open and close a view, start and stop a job, a long soak).
- Record memory at the start, after each round and at the end, with the same tool each time (a profiler, a heap snapshot, the OS's process memory).
- Look at growth between rounds. A flat line after warm-up is healthy. A climbing line is a leak.
- Re-run after each fix and compare.

## Guardrails

- Compare growth from the second round on, so one-time warm-up does not look like a leak.
- Use the same input and the same number of rounds before and after.
- Do not hide a leak with a bigger limit, a restart or a cache that is never read.
- Each leak fix gets a test or a soak check that fails on the old code.
- State what was measured and what was not. Leaks in code the run never reaches are still unknown.

## Example

Videorc PR #3080. In a repeated run, memory growth in the second round went from +16.7 MB to -43.0 MB, and memory at the end of the run went from 496.0 MB to 452.8 MB.

Back to the [skill](../SKILL.md).
