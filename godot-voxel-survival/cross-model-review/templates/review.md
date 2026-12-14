# Cross-model review: <lane> <topic> (<short sha>)

- Reviewer: <lane or thread> (<model family>, cross-model)
- Author lane: <lane> (<model family>)
- Date: <YYYY-MM-DD>
- Reviewed commits: <sha> <subject>; <sha> <subject>
- Author's board FACT: <quote the line>
- Prior review and verdict: <file> <verdict> | none
- Verified against: main at <sha>, rebased, LFS hydrated (<n> objects)
- Environment: exported release client, <GPU / driver>, <resolution> @ <fps>

**Verdict: PASS | NOT PASS (<x>H / <y>M / <z>L; blocking: <IDs>)**

## Prior findings

| ID | Sev | Status | Evidence (new commit, measured value, frames) |
|---|---|---|---|
| <ID> | M | CLOSED / PARTIAL -> <new ID> / NOT CLOSED / accepted Low / carry-over | |

## Independent verification

What I ran myself, with my own scripts (no code shared with the author's
checker), and the numbers.

| Check | Author's number | My number | Threshold | Result |
|---|---|---|---|---|
| | | | | |

`tools/test.sh`: <== ALL PASSED | FAILED: what>

## Seeded faults

| ID | Fault (near the threshold) | Gate | rc | Result |
|---|---|---|---|---|
| SF1 | | | | CAUGHT / MISSED |

Tree restored: `git status` clean | hash <sha256> matches.

## Film and stills

Frames stepped through: <which files, how many frames, which angles>.
Anything seen: <frame number, what, where>.

## Findings

### <ID>-H1 (High, blocking): <one line>

- **Where:** `<file>:<lines>`
- **What happens:** <numbers, frames, a repro command>
- **Root cause:** <why the code does this>
- **Why the gate missed it:** <the gate's blind spot>
- **Fix:** <the change, plus the new or tightened gate and the seeded fault it must catch>

### <ID>-M1 (Medium, blocking): ...

### <ID>-L1 (Low, non-blocking): ...

## Not reviewed or not re-run

- <what, and why: quiet hours, lock busy, out of scope>

## Board line

`<YYYY-MM-DDTHH:MMZ> <lane> REVIEW <commits>: <PASS|NOT PASS> (<x>H/<y>M/<z>L; <IDs> CLOSED)`
