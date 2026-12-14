# cross-model-review rules

## Who reviews what

1. **The other model reviews.** Implementation alternated between two model
   families, and each lane's pushes went to the other family. A second pass by
   the same model shares its blind spots; across more than 230 reviews, the other
   family repeatedly caught install gaps, crashes and gates that could not
   fail.
2. **A fresh thread with the artifacts, not the story.** The reviewer gets the
   commit range, the plan section and the evidence paths. The author's summary
   anchors the reviewer on the author's conclusion.
3. **Plans get reviewed too.** A plan can be NOT PASS. Paid generation credits
   stay held until the plan passes; a calibration pilot comes first, with a 25
   to 35% retake reserve.

## How to verify

4. **Rebase, hydrate, then test.** State the `main` commit you verified
   against. Worktrees that were not rebased ran the old code; a worktree with
   LFS pointers produced 14 false test failures.
5. **Re-run the proof yourself in the exported release build.** Editor or
   headless numbers are labelled "logic numbers, not proof".
6. **Write your own measurement, sharing no code with the author's checker.**
   An independent Blender BVH audit of the shipped model found what the
   author's grid estimator hid (24 mm reported, 0 mm real, and the other way
   round elsewhere). Independent re-measurement of a claimed +1.61 ms GPU cost
   gave +1.58 ms: that is what confirmation looks like.
7. **Seed faults near the threshold and record every one.** A table: ID,
   fault, gate, exit code, CAUGHT or MISSED. A MISSED row is a finding. A
   construction shader with emission injected passed 11 of 11 checks and
   became a finding; the fix added a shader-text test and the re-review
   re-seeded two variants and both were caught. A seed 150 times past the
   threshold proves nothing: a gate loosened a hundredfold still catches it.
8. **Graft the new test onto the old commit.** It must fail there. A test that
   passes before and after the fix does not test the fix.
9. **Step through the film frame by frame.** Reviewers found a bow mounted 180
   degrees backwards at one frame of the author's own film, a bird pecking air
   where a tree trunk was missing, white clouds at midnight. Use several
   camera angles: one three-quarter view hid a UV scar, one front view hid a
   wing gap.
10. **Compare motion with real references,** not "looks fine": photographic
    motion studies, biomechanics measurements, coaching notes.
11. **Restore the tree.** Probe copies and instrumented tests are never
    committed; show `git status` clean or a matching file hash. Probes print
    counts and exit codes, never secret values. Downloads go in their own
    directory and are never executed.

## How to write it

12. **Every finding has: where (file and lines), what happens (numbers,
    frames), root cause, why the gate missed it, and the fix including a new
    gate and seeded fault.** "Why didn't the test catch it?" is required.
13. **Severity: High and Medium block, Low does not.** Verdict strings:
    `PASS (0H / 0M / 3L)`, `NOT PASS (3H / 3M / 3L)`.
14. **Finding IDs carry a topic prefix, a round and a severity:** `GR-M2`,
    `AX-H1 -> AX2-M1 -> AX3-M1`. IDs travel across files and lanes: a FACT
    says "closes AX-H1..H3", and a later review re-raises a carry-over by its
    old ID.
15. **State what you did not re-run,** and why (quiet hours, the lock was
    busy, no access).
16. **An exception must be tightly bounded and shown unable to hide a
    defect,** and is written as "coordinator-approved exception, not counted".

## Closing and re-reviewing

17. **A finding closes on three things:** a re-measured value past the
    threshold on the new commit in the exported build; fresh frames; and a new
    or tightened gate shown to catch the seeded fault. Reading the diff closes
    nothing.
18. **Re-reviews start with a disposition table** for every prior finding:
    CLOSED, PARTIALLY CLOSED (narrowed to a new ID), accepted Low,
    pre-existing, carry-over, NOT CLOSED.
19. **Re-check earlier closures for regressions.** Long threads (animation,
    creatures) ran 3 to 7 rounds; each fix round typically closed most findings
    and introduced one new Medium or High. One build-animation thread went
    `3H/3M/3L -> 0H/1M/2L -> 0H/1M/1L -> PASS`.
20. **A hazard flagged as Low in one lane gets checked in its siblings.** A
    Low in one lane became a Medium in another lane a day later, because the
    same pattern had been copied.
21. **Human eyes still overturn model PASSes.** Three reviewer passes in a row
    on one film chain were each followed by defects a human found in a
    reshoot. The owner (or the coordinator) watches the film before it is
    called done.
