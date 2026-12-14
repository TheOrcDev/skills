# cross-model-review workflow

## 1. Start the reviewer

The coordinator (or the author's lane) starts a fresh thread of the other
model family with:

- the commit range (`<base>..<head>`) and the board FACT;
- the plan section the slice implements;
- the evidence paths (captures, films, metrics);
- the prior review file, if this is a re-review.

Not the author's summary.

## 2. Set up a clean place to verify

```sh
git fetch origin
git worktree add ../<game>-review origin/main     # or rebase an existing review worktree
cd ../<game>-review
git lfs pull                                      # hydrate everything; count the objects
git log --oneline -1                              # the main commit you verify against
tools/heavy.sh tools/test.sh                      # full suite
```

## 3. Re-run the proof

```sh
tools/capture.sh <scenario>                       # exported release client, exclusive lock
scripts/contact_sheet.sh build/capture/<scenario>-movie/movie.mp4
```

Then write your own measurement in a scratch directory outside the tree (a
Python or Blender script reading the shipped model, a GDScript probe in a
copied scenario), and compare its numbers with the author's.

## 4. Seed faults

For each gate the slice relies on:

```sh
cp <file> /tmp/review-backup/<file>.orig
# change one thing to just past the threshold: 2.1 mm where the gate allows 2.0
tools/heavy.sh tools/test.sh > /tmp/review-sf1.log 2>&1; echo "rc=$?"
cp /tmp/review-backup/<file>.orig <file>
```

Record every seed, CAUGHT or MISSED. Then graft the author's new test onto
the commit before the fix and confirm it fails there:

```sh
git stash -u                                  # only in the review worktree
git checkout <parent-of-fix> -- <code paths>  # old code, new test
tools/heavy.sh tools/test.sh                  # must fail on the new test
git checkout HEAD -- <code paths> && git stash pop
git status                                    # clean
```

## 5. Look at the film

Every frame of each film the author submitted, and of your own capture: a
contact sheet first, then frame by frame around every contact, hand-off and
state change. Several angles. Note frame numbers.

## 6. Write it up

Copy [templates/review.md](templates/review.md) to
`docs/review/<YYYY-MM-DD>-<lane>-<topic>-<sha>.md`, fill it in, commit, and
append the board line:

```
<YYYY-MM-DDTHH:MMZ> R REVIEW <commits>: NOT PASS (1H/2M/1L; GR-H1 GR-M1 GR-M2 blocking)
```

## 7. The author's fix round

For each finding: the fix, a new or tightened gate, and a seeded fault the
gate catches (run it, record it). Push, then a FACT: `closes GR-H1, GR-M1;
GR-M2 narrowed to GR2-L1 (why)`.

## 8. Re-review

A new file `-rereview[N].md` (or appended to the first): the disposition
table first, re-measure every closure on the new commit, re-seed, re-check
earlier closures, then new findings. Repeat until PASS.

## 9. The owner watches

Post the film and the verdict to the owner. A model PASS is necessary, not
sufficient.
