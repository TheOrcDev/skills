# 07. Find every hidden rule

## Exact prompt

`find every hidden rule in this project. prove each one, or show me where it breaks`

## What it really asks

Every project has rules nobody wrote down: "this list is always sorted", "these two values must match", "this runs only on the main thread", "the host decides". These are implicit invariants. Find them, state each one, and then try to break it.

## How to measure

- Read the code, the tests and the bug history for assumptions. Bugs fixed twice usually hide a rule.
- Write each rule as one sentence that can be true or false.
- For each rule, write a check: a property test, an assertion, a fuzz run or a cross-machine comparison.
- Report each rule as proven (the check holds), broken (here is the input that breaks it) or unknown (and why).

## Guardrails

- A rule counts as proven only with a check that ran, not an argument.
- Try to break each rule with hostile input, not friendly input.
- A broken rule becomes a bug report with the smallest input that breaks it.
- Keep the proven rules as checks in the test suite, so they stay true.
- Do not "fix" a rule by deleting the check.

## Example

Long Thaw, a game with a host and clients. One rule: every machine must build the same world from the same data. A Mac host and a Linux client built identical worlds, and their chunk hashes matched.

Back to the [skill](../SKILL.md).
