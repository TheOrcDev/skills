---
name: delusional-prompts
description: Plans, then runs, ten deliberately over-ambitious "delusional" prompts on any software project, each with a measured baseline, a real proof and a report of the real gain against the target. Scans the project, writes one plan per prompt in plans/delusional/, ranks them by impact versus effort, stops for the user to pick, then runs the picked plans with rules (measure before and after, a different model reviews, every fix gets a test that fails on the old code). Use when asked to improve a project ambitiously, run delusional prompts, plan big wins, make a project 100x faster, delete half the code, hunt leaks or hidden rules, or "use the delusional-prompts skill and plan all ten".
---

# delusional-prompts

Reasonable prompts get average results. "Fix this bug" gets a patch. "Find every
hidden rule in this project and prove each one" gets a map of the project you
did not know you needed. This skill takes ten big, slightly unreasonable
prompts and turns each into a plan with numbers, then runs the ones the user
picks, with proof.

Idea and the first list: [@poteto](https://x.com/poteto/status/2126754224843473374).
The "be empirical" prompt: [@poteto](https://x.com/poteto/status/2127183911050690606).

The prompt is the ambition. The method is what keeps it real: a baseline before,
a measurement after, a different model checking the work, and a report that
states the real gain even when it is far below the target.

## The ten prompts

Each has a reference file with the exact prompt, what it really asks, how to
measure it, its guardrails and a short real example. Read the file before
planning or running that prompt.

| # | Prompt | Reference |
|---|---|---|
| 1 | `make this 100x faster` | [01](references/01-make-it-100x-faster.md) |
| 2 | `delete half the codebase without breaking anything` | [02](references/02-delete-half-the-code.md) |
| 3 | `never let the model that wrote the code review it. use a different model` | [03](references/03-different-model-reviews.md) |
| 4 | `go study how the real thing works` | [04](references/04-study-the-real-thing.md) |
| 5 | `be empirical. prove it with numbers` | [05](references/05-be-empirical.md) |
| 6 | `find every memory leak` | [06](references/06-find-every-memory-leak.md) |
| 7 | `find every hidden rule in this project. prove each one, or show me where it breaks` | [07](references/07-find-every-hidden-rule.md) |
| 8 | `let two different models decide on their own. then make them argue` | [08](references/08-two-models-argue.md) |
| 9 | `turn every bug we fixed into a test that fails on the old code` | [09](references/09-bugs-into-tests.md) |
| 10 | `turn everything we learned into skills and push it to main` | [10](references/10-lessons-into-skills.md) |

## Workflow

Five steps. Steps 1 to 4 change no project code. They only write plan files.

### 1. Scan

Map the project before planning anything. Record it in one short block at the
top of `plans/delusional/README.md`:

- Stack, languages, frameworks, size (files and lines, from a tool, not a guess).
- How to build, how to run the tests, how long each takes.
- Existing benchmarks, profilers, CI, coverage, lint and type checks.
- Recent history: commit count, open PRs, known flaky tests.
- What runs in production and what the user cares about most.

Run the build and the tests once. If they fail on a clean checkout, say so in
the README. Every later number depends on this.

### 2. Plan all 10

Write one file per prompt: `plans/delusional/NN-<slug>.md`, using the same slug
as the reference file (for example `plans/delusional/01-make-it-100x-faster.md`).
Copy [templates/plan.md](templates/plan.md). Every plan has:

1. **Measured baseline.** A number you actually measured, with the command that
   produced it. If it cannot be measured here, write "not measurable" and what
   would make it measurable. Never estimate a baseline.
2. **Delusional target.** The prompt taken literally (100x, half, every, zero).
3. **Steps.** Ordered, small, each one verifiable.
4. **Risks.** What could break, and the guardrail from the reference file.
5. **Proof to show when done.** The exact before and after the user will see.

Plan for the literal prompt, then say plainly where the target is real and
where it is not. A plan that says "100x is real for the build step, about 2x for
runtime" is a good plan.

### 3. Rank

Write `plans/delusional/README.md` with the scan block and a table of all ten,
ordered by impact versus effort (best first): prompt, baseline, target, likely
real gain, effort (S, M, L), risk, and the plan link.

Mark every prompt that does not fit this project as **Skipped** and give the
reason in one line. Examples: a static site has no memory leak hunt; a project
with no tests needs prompt 9 turned into "write the first tests"; a solo project
cannot run a two-model argument without a second model available. A skipped
prompt still gets a plan file that says why. Never force a fit.

### 4. Stop

Show the user the ranked table and stop. Change no code until the user picks the
plans to run (any subset, in any order). Do not start the "obvious" one. If the
user says "do all of them", still run them one at a time, in the ranked order.

### 5. Run with rules

For each picked plan, one at a time, on its own branch or commit series:

1. **Measure before.** Re-run the baseline. If it moved since planning, update the plan.
2. **Do the work** in small steps from the plan.
3. **Measure after** with the same command, same machine, same input.
4. **A different model reviews.** The author model never reviews its own work.
   Use a different model family when one is available, otherwise at least a fresh
   session on a different model. Give the reviewer the commits, the plan and the
   proof files, not the author's summary. See [references/03-different-model-reviews.md](references/03-different-model-reviews.md).
5. **Every fix gets a test that fails on the old code.** Prove it by running the
   test against the code before the fix and showing the failure.
6. **Report the real gain against the target.** Use the table below. Never round up.
7. **Update the plan file** with the final numbers, then the ranked README.

Report format, one block per prompt:

```
Prompt: make this 100x faster (example report)
Baseline: 11.67 redraws/s (command: ...)
After: 1.00 redraws/s (same command)
Target: 100x. Real gain: about 12x on this metric, about 2x on total CPU.
Why the gap: <one line>
Reviewed by: <other model>, findings closed: <n>
Tests added: <names>, fail on old code: yes
```

Finish by running prompt 10: turn the lessons into a project skill (see its
reference), after the user has seen the reports.

## Rules that apply to every prompt

- **Baseline first.** No change without a measured before.
- **Same measurement after.** Same command, input and machine. Say what changed if anything did.
- **Real gain, stated plainly.** If the target was 100x and you got 2x, write "2x, not 100x".
- **No invented numbers.** Every figure comes from a command you ran or a source you link.
- **Guardrails are not optional.** Each reference lists them. A broken guardrail means the work is not done.
- **One prompt at a time.** Mixed changes make the numbers meaningless.
- **Small commits, tests green at each one.**
- **Stop and ask** before anything destructive, anything that touches production, or any push or merge the user did not ask for.

## Files

- [templates/plan.md](templates/plan.md): the plan file shape.
- [references/](references/): one file per prompt.
- [README.md](README.md): install and usage.
