# 08. Two models argue

## Exact prompt

`let two different models decide on their own. then make them argue`

## What it really asks

For a big decision, ask two different models separately, with no shared answer. Then show each one the other's answer and make them argue. The argument is where hidden facts come out.

## How to measure

- Write the decision as one question with the constraints and the facts you know.
- Ask each model in its own fresh session, so neither sees the other's answer.
- Record both answers and their reasons.
- Round two: give each the other's answer and ask for the strongest objection.
- Record what changed, what facts surfaced, and the final pick with the reason.

## Guardrails

- Fresh sessions. No shared context between the first answers.
- Different model families when possible.
- The arguments must be checked against evidence. A confident model can still be wrong. Test the claims that matter.
- The user makes the final call. The models advise.
- Write the decision down (what, why, what was rejected) in the repo.
- Use it for decisions that are expensive to reverse. Do not use it for small ones.

## Example

Long Thaw, choosing an engine. One model said keep Bevy, another said Godot. The argument surfaced a bug in the godot_voxel module (issue #915) that mattered for the plan. The final pick was Godot plus a Rust voxel core.

Back to the [skill](../SKILL.md).
