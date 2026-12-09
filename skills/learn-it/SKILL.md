---
name: learn-it
description: Learning loop for any topic, doc, library, codebase, article or concept, grounded in the learner's own work. Builds a small reusable learner profile, says why the topic matters to their current projects, turns it into ordered questions and visualizes it (Mermaid or a self-contained HTML page), then answers them one by one with explain-back checks, looping back when new questions appear. Use when the user wants to study a topic, doc, library or repo and says "learn it", "learn-it", "teach me X", "help me learn X", "walk me through this doc/repo", or invokes /learn-it. Do not trigger for quick lookups, error explanations, or one-off debugging questions.
---

# Learn It

Teach a topic through the learner's own work, in three cycles: **why it matters to you → questions + visualize → answers, checked**. Repeat cycles 2–3 until the questions that matter are answered.

Reading more is not learning. If the material feels smooth and there is nothing to ask, the learner is not connecting it to anything yet. The loop forces that connection: tie the topic to their work, turn the friction into questions, answer those.

## 0. Pin the material

Name what is being learned and where it lives: a URL, a doc, a file, a repo path, a library, or just a concept. Read it (or the parts that matter) before teaching. If the source is missing and it matters, ask for it. Never teach from a guess you could check.

Give the topic a short kebab-case slug. If `~/.learn-it/topics/<slug>.md` already exists, read it and ask whether to resume from the open questions or start fresh.

## 1. How does this help me with the work I'm doing?

**Gather learner context before teaching anything.** Use what already exists, in this order:

1. The learner profile at `~/.learn-it/profile.md` (format below).
2. The agent's own memory, and `CLAUDE.md` / `AGENTS.md` (global and project).
3. The current repo: README, manifest (`package.json`, `Cargo.toml`, `pyproject.toml`, ...), recent `git log`, open work.
4. This conversation.

Then ask **1–3 short questions, only for what is still missing.** The one that matters most: *"What do you want to do with this?"* Skip questions the context already answers.

**Output: Why this matters to you** — 3–5 concrete bullets tied to their real projects, not generic benefits:

- Where it plugs into their work (name the project, file or workflow).
- What it replaces or overlaps with in their current stack, and how it compares.
- What it unlocks, and what it costs (time, complexity, migration).
- What they already know that transfers.

If it honestly does not help their work right now, say so and ask whether to continue anyway.

## 2. Turn it into questions and visualize it

**List the questions that, once answered, remove the confusion.** Pull them from the gaps between the material and the learner's work: how does it compare to what I use, how does it fit my workflow, how do I implement it, what are the catches, what does it cost, what does a real example look like.

- **Order them** foundations → mechanics → applying it in their work → trade-offs and edge cases. A question never depends on a later one.
- **5–12 core questions.** Park the rest under **Later** — interesting, but not needed for their goal.
- **Ask the learner to add their own:** "Anything you're confused about that isn't here?" Their questions outrank yours.

**Visualize it.** Pick the kind of visual that shows the topic best — a diagram, a flow, a comparison, a timeline, a chart, a sketch of the learner's own system, or a concept/question map. Highlight where the learner's project connects, and keep it readable (at most ~15 nodes for a diagram).

- **Default (works everywhere):** a Mermaid diagram (`flowchart`, `sequenceDiagram`, `stateDiagram`, `timeline`, etc.) in a code block.
- **If the host can render richer surfaces** (artifacts, live pages, a canvas): a self-contained HTML page or artifact with the visual as inline SVG (Mermaid from a pinned CDN version only where the page may load from the network), the question list with status, and the why-it-matters bullets. Update it in place as the loop moves.

```mermaid
flowchart LR
  you[["Your project: checkout API"]]:::you
  A[Core concept] --> B[Mechanism]
  B --> C[Integration point]
  C --> you
  Q1(["Q1 What problem does it solve?"]) -.-> A
  Q4(["Q4 Where does it go in my code?"]) -.-> C
  classDef you fill:#fde68a,stroke:#b45309,color:#1c1917
```

## 3. Answer the questions

One question at a time, in order. For each:

1. **Learner first.** Ask them to answer or guess in a line ("a guess is fine"), then **stop and wait for their reply** — never put the question and its answer in the same message. Skip this for pure facts they could not know (an API name, a version number) or when they say "just tell me".
2. **Answer it.** Short, grounded in the source (cite the doc section or `file:line`), tied to their project with a concrete example from their own code or workflow. Correct their guess directly; say what they got right.
3. **Check it** only where it pays: the 2–4 pivotal questions, or when their guess missed. Have them explain it back or apply it ("in your repo, where would this go?"). If their guess already showed understanding, skip the check.
4. **Mark it:** ✅ got it · 🟡 shaky (note the gap) · ❓ raised a new question. On an HTML page, update the visual in place. In chat, show a one-line marker (`Q2/7 ✅`) and redraw the visual only when the question list changes or at the recap.

**New questions loop back to cycle 2:** add them, re-order, park what is off-goal. If the list keeps growing, finish the core first.

Pace to the learner: "skip", "go deeper", "just tell me" (drop the checks) and "stop" are always honoured. Do not lecture past the question asked.

## Stop when

- Every core question is ✅, or
- What is left does not change what they will do in their work, or
- The learner stops.

## Recap

End with:

- **What you can now do in your work** — 3–5 concrete actions in their projects.
- **Gaps** — each 🟡 with one next step to close it.
- **Later** — the parked questions.
- **First move** — one small real task to apply it now (a file to change, a command to run).

## What to save

**Learner profile** — `~/.learn-it/profile.md`, reused by every run. Create it on the first run and update it at the end of each run. Keep it under ~25 lines: keep the last ~5 "Learned" entries and fold older ones into "Already knows". Tell the learner what you saved; they can edit or delete it.

```markdown
# Learner profile
Updated: YYYY-MM-DD
- Role:
- Level: (by area, e.g. "senior TypeScript, new to Rust")
- Stack:
- Current projects: (name: one line, local path if any)
- Goals right now:
- Already knows (transfers well):
- Prefers: (examples first or theory first, depth, visuals)
- Learned with learn-it: (topic, date, one-line takeaway)
```

**Topic notes** — `~/.learn-it/topics/<slug>.md` (plus `<slug>.html` if you made a page): the source, why it matters, the question list with status, the visual, gaps and Later. A rerun on the same topic resumes from here.

Everything under `~/.learn-it/` holds work context only: never secrets, credentials, tokens, private URLs or personal details, including in code examples.

If `~/.learn-it/` is not writable (sandboxed host) or the learner prefers no files, keep the profile and notes in the chat instead. Never fall back to writing inside the repo being learned, unless the learner asks.

## Rules

- Context before content: never start teaching before cycle 1 is done.
- Their work is the anchor: every answer points back to a real project, file or task.
- Questions are the unit: no answer without a question on the list.
- Learner answers first where it fits; checks on what matters, not on every line.
- Verify against the source; if unsure, read it or say you are unsure. Never invent an API, a flag or a number.
