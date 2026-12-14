# 02. Delete half the code

## Exact prompt

`delete half the codebase without breaking anything`

## What it really asks

Find everything that does not earn its place: dead files, unused packages, duplicated code, features nobody uses, wrappers around wrappers. "Half" is the pressure. It is not a quota.

## How to measure

- Count first: lines of hand-written code (leave out generated files, lockfiles and vendored code), files, dependencies.
- Capture the behavior you must keep: the full test run, the build output, and any user-visible output (rendered docs, API responses, a CLI's output) saved to disk.
- After each deletion batch, run the tests and compare the saved output.
- Report lines removed, files removed, dependencies removed.

## Guardrails

- **The output stays byte for byte identical** wherever the project has output you can diff. Compare with `diff` or a hash, not by eye.
- Tests stay green after every batch, not just at the end.
- Delete in small batches with one commit each, so any batch can be reverted alone.
- Use tools that prove "unused" (a dead code finder, a dependency checker, a coverage run) and then confirm by building.
- Never delete something because the tests do not cover it. Uncovered code needs a test or a reason, not a delete.
- Ask before deleting public API, migrations, data or anything the user did not mention.

## Example

8bitcn, a component library. The agent removed about 6,600 hand-written lines. One lane alone removed 16 dead files and 5 unused packages. The generated docs output came out byte for byte identical. It did not literally cut the codebase in half, and the report said so.

Back to the [skill](../SKILL.md).
