# delusional-prompts

One skill that plans, then runs, ten deliberately over-ambitious prompts on any project. Say "use the delusional-prompts skill and plan all ten" and your agent will scan the project, write a plan for each prompt with a measured baseline, rank them by impact versus effort, and stop so you can pick. Then it runs the plans you chose with proof: a measurement before and after, a different model reviewing, and a test that fails on the old code for every fix.

The idea and the first prompt list come from [@poteto](https://x.com/poteto/status/2126754224843473374). The "be empirical" prompt comes from [another post by @poteto](https://x.com/poteto/status/2127183911050690606).

## Install

For Codex, Claude Code, Cursor and other supported agents:

```bash
npx skills add TheOrcDev/skills --skill delusional-prompts
```

Into Claude Code through the shadcn registry:

```bash
npx shadcn@latest add TheOrcDev/skills/delusional-prompts
```

Call it with `/delusional-prompts`, "run the delusional prompts on this project", or "make plans for all ten".

## The ten prompts

1. `make this 100x faster`
2. `delete half the codebase without breaking anything`
3. `never let the model that wrote the code review it. use a different model`
4. `go study how the real thing works`
5. `be empirical. prove it with numbers`
6. `find every memory leak`
7. `find every hidden rule in this project. prove each one, or show me where it breaks`
8. `let two different models decide on their own. then make them argue`
9. `turn every bug we fixed into a test that fails on the old code`
10. `turn everything we learned into skills and push it to main`

Each one has a file in [references/](references/) with the exact prompt, what it really asks, how to measure it, its guardrails and a short real example.

## What you get

After the plan step, in your project:

```
plans/delusional/
  README.md                      scan, ranked table, skipped prompts and why
  01-make-it-100x-faster.md
  02-delete-half-the-code.md
  ...
  10-lessons-into-skills.md
```

Nothing in your code changes until you pick the plans to run.

## Layout

- [SKILL.md](SKILL.md): the workflow (scan, plan, rank, stop, run with rules).
- [references/](references/): one file per prompt.
- [templates/plan.md](templates/plan.md): the shape of each plan file.

## The rule that matters most

The target is delusional on purpose. The report is not. If the prompt said 100x and the project got 2x, the report says 2x.
