---
name: cross-model-review
description: Reviews every pushed slice of an agent-built game with a different model than the one that wrote it, the way Long Thaw's 230-odd reviews did. Independent re-measurement in the exported build with the reviewer's own scripts, a seeded-fault table that proves each gate can fail, frame-by-frame film checks, numbered findings with severity and "why the gate missed it", a PASS or NOT PASS verdict, and re-review rounds that close findings only on fresh evidence. Ships the review template, the finding-ID scheme and a checklist of the 16 defect classes that kept coming back. Use when reviewing a commit, a plan or a film, when writing up or closing findings, when a gate passed but the picture looks wrong, or when the user says "review", "cross-review", "re-review", "second opinion", "seeded fault" or "is this really fixed".
---

# cross-model-review

A model reviewing its own code finds what it was already looking for. Long
Thaw alternated two model families across lanes, and every push was reviewed
by the other family in a fresh thread, given the commits, the plan section
and the proof artifacts, never the author's summary. Most real defects were
found this way, and most of them were gates that passed while the thing they
guarded was broken.

Read [RULES.md](RULES.md) for how to review; the defect checklist is in
[references/defect-classes.md](references/defect-classes.md); the file to
fill in is [templates/review.md](templates/review.md); commands are in
[WORKFLOW.md](WORKFLOW.md).

## The loop

```
author pushes + board FACT
  -> coordinator starts a fresh reviewer thread of the OTHER model: commits, plan section, evidence paths
  -> reviewer: rebased clean worktree, LFS hydrated, tools/test.sh
     -> re-export + re-capture in the release client
     -> own measurement scripts (no shared code with the author's checker)
     -> seed faults near each threshold, run the gates, restore the tree
     -> step through every film frame by frame
  -> docs/review/<date>-<lane>-<topic>-<sha>.md + board REVIEW line: PASS | NOT PASS (xH/yM/zL)
  -> author: each finding = fix + new gate + seeded fault it catches; FACT "closes <IDs>"
  -> re-review: disposition table first (CLOSED / PARTIAL -> new ID / NOT CLOSED), then new findings
  -> owner watches the film; a human eye still overturns a model PASS
```

## Hard gates

1. **The reviewer is a different model family** from the author. A second
   pass by the same model is not a review.
2. **Nothing is closed from reading the diff.** A finding closes on a fresh
   measurement past the threshold in the exported build, fresh frames, and a
   gate shown to catch a seeded copy of the fault.
3. **Every finding says why the gate missed it,** and its fix includes a new
   or tightened gate.
4. **The review states what it did not re-run.**
5. **High and Medium findings block a PASS; Lows do not.**

## Do not

- Do not review from the author's summary or screenshots: re-run and re-capture.
- Do not reuse the author's checker to verify the author's claim.
- Do not leave seeded faults or probe scripts in the tree; restore and show
  `git status` clean (or a matching hash).
- Do not accept a seeded fault far from the threshold as proof a gate works.
- Do not re-review on an unrebased worktree: it runs the old code.

This is the review half of the loop in
[voxel-survival-setup](../voxel-survival-setup/SKILL.md). Back to
[the collection](https://github.com/TheOrcDev/skills/tree/main/godot-voxel-survival).
