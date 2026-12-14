# held-gear rules

## Selection and sockets

1. **The gear selector is a pure function shared by host and clients.**
   (inventory, content, held item, race, previous view) to a gear view:
   fixed priority (held, signature, clothing, pack and quiver, toolbelt, camp
   kit, hung items, bundles heaviest first, pack fullness), sticky socket
   assignment with item-id tie-breaks, at most 22 visible instances cut from
   the lowest priority, and abstract socket roles mapped to bones. Because it
   is pure, every peer draws the same thing and it is unit-testable headless.
2. **Gear attaches only through sockets:** rigid meshes on bone attachments.
   Odd-sized items need no new clip: the pose is close and IK closes the gap.
3. **Grip frames are explicit, oriented markers on the item.** Origin in the
   middle of the fist, +Y along the handle the way the thumb points, +Z
   toward the wrist; separate markers for each use (right grip, left grip,
   trailed, on the shoulder, hanging, a bow's nock). A bounding-box draft is
   allowed, but accepted only when the hands stay within 1.5 cm in motion. In
   the game before Long Thaw, bounding-box grips put a club 15 cm underground
   and gripped axes at the blade. Here one shared marker served both the hand
   and the shoulder carry: a 185 mm gap until it got its own.
4. **The grip socket sits in the fist centre.** A socket at the wrist and a
   runtime target in a different convention gave a constant 108 mm and 62
   degree error; mounting the axe where the clip's fist keys it gave 4.4 mm.
   Don't fight the clip at runtime.
5. **Shaft thickness follows the fist; tool scale only sets reach.** A spade
   scaled 1.3 times for the big race kept a 3.6 cm shaft and the fists closed
   on air. The generated axe's haft was 2.04 to 2.17 cm while several gates
   assumed 1.8 cm. One function reads a tool's radius from the asset at its
   scale; a big race gets a re-proportioned variant, chosen by race id, never
   by a scale threshold (a threshold sent the stout spade to the slender Elf).
6. **Fit loads against the posture, not only the rest pose.** A rest-pose fit
   left a shouldered log 13 to 16 cm above a hunched idle; a surface fit
   brought it to 2.7 cm. Exact surface fits put a pack 2.5 cm into a walking
   back, so worn loads keep a whole-item lattice as margin and only shoulder
   sockets use the surface fit. Sample across triangles, not just corners.
   The uncached fit cost 22 to 31 ms: cache it.

## Hands

7. **Hands go to the item; the item never goes to the hands.** A tool in the
   right hand is parented to the right grip socket and the left hand IKs to
   its left grip; a log rides the shoulder socket; a front load is hugged.
   TwoBoneIK3D never turns the hand: a rotation-only copy aligns the wrist.
   Every chain needs a pole, or the solver skips it.
8. **A closed power grip, measured on skin against the haft.** "Fingers are
   not good while chopping": four fingers curled round the haft with the
   thumb the other way, on every frame and between frames; the fist across the
   forearm; the elbow goes where the wrist needs it, out of the coat. Per
   finger: gap at most 1 cm, pressed in at most 0.5 cm, curl at least 110
   degrees; thumb within 1 cm; at least 9 of 12 sectors wrapped. Mittened
   hands curl as one.
9. **One seat per fist, the same on every frame of every clip with that
   tool.** Fists free to turn round the haft rolled an axe 99 degrees in an
   overhead strike and back over 20 frames with the hands nearly still: "the
   axe rotated just by itself". Whatever the tool rolls, the wrists and
   forearms roll it; a firm grip lets it turn at most 3 degrees. A guide hand
   (a spade's lower hand) is declared in clip meta and may slip at most 12
   degrees a frame. If a wrist cannot follow, the keys are wrong, not the
   grip.
10. **Grip sockets are never cross-faded.** Work clips key the socket at the
    tool's seat (94 degrees round the haft for axes, end over end for the
    spade); base clips key it at rest; any fade turns the tool in the fist (47
    degrees in one frame). While an action plays, including its fades, each
    socket it keys takes the clip's rotation unblended; only the arm fades.
    Gate: the haft turns less than 1 degree a frame through stance, walk, run
    and stance.
11. **IK weight has one owner per purpose.** A revive touch and a tool hold
    shared one IK weight; the faded touch kept the hand a metre off the axe.
    Weapon poses that called `touch()` every frame clobbered revive and carry
    on 30 of 30 frames. Separate weights; poses yield to other touches.
12. **Don't straight-blend two holds that cross the body.** Walk-to-run
    interpolated an axe through the thighs for 4 frames; stills looked clean;
    only a 3D probe caught it. Author transition one-shots.

## Rule 41: carried gear moves with the gait

13. **What it says, and its scope.** A tool trailed in the hand, and other
    settled two-handed carries, show bounded, gait-driven lag and swing
    relative to the chest while the character moves. Nothing rides the body
    rigidly like a rail, and the motion never touches the skin. It covers the
    trailed-tool hold only; worn packs, the mallet on the belt, a torch, work
    holds and the wrist spring (rule 20) are separate systems with their own
    rules, and nothing drives an item twice. The general clip gates (hand and
    forearm burial at most 3%, no tool through the body, planted feet) still
    apply on top, as in [race-rigs](../race-rigs/RULES.md).
14. **How it was found.** An offline diagnostic at 60 fps measured each item
    relative to the chest after settling: 19 of 36 cases rigid on the Orc
    (nine two-handed tools at a run and sprint, the double axe at a sprint),
    the spade moving 0.004 to 0.011 mm.
15. **The solver.** A fixed-step spring (see
    [templates/trail_spring.gd](templates/trail_spring.gd)) driven by an
    immutable marker on the chest at the item's rest grip point, never by the
    item or the hand (no IK feedback). The marker's frame is resampled at 60
    Hz and its accelerations low-passed with a 0.05 s time constant. Linear
    acceleration in chest axes drives a translation spring (3.6 Hz, damping
    ratio 0.65, axis weights 0.35 across, 0.65 up, 1.0 fore-aft); angular
    acceleration about the chest's X axis drives a pitch spring about the
    grip point (2.6 Hz, 0.65), so the fist does not move when the item
    pitches. The equilibrium is limited smoothly before integration and the
    state is hard-clamped inside the loop (velocity slides along the limit),
    so a sustained push cannot wind it up. No canned gait wave. Signs, in
    Godot's convention (-Z forward): 5 m/s squared forward gives 9.1 mm of lag
    backward; 6 rad/s squared of pitch gives about -1.2 degrees.
    The template is a fresh rewrite of that design; Long Thaw's solver also
    shifts its history on network corrections and fades on exit.
16. **Limits come from the body, per tool.** From 40 mesh slices of each item
    against the posed skin: short tools 24 mm and 1.9 degrees, the double axe
    14 mm and 1.0, the spade 5 mm and 0.18. An Orc-tuned fit left 0.0 mm of
    skin gap on the Dwarf until per-race lateral clearance was added.
17. **Ownership.** The physics side owns `track_trail(node, item, grip)`,
    `untrack_trail(node)` and `trail_offset(node)` (identity when absent).
    The character side registers settled items only and composes
    `fitted_rest * offset` once, before hand IK, solving the grip from the same
    posed bone in the same modifier. Never move a shared body marker; never
    drive one item from two systems.
18. **Proof.** Every race at 30, 60 and 144 fps, every item through walk, run,
    sprint and walk, the first second ignored; per item and gait: travel,
    pitch, skin gap, floor, reach room, grip gap, twist. Long Thaw's runs:
    0 rigid of 36 on the Orc, 0 of 108 on the other three races at 60 fps,
    and 219 of 219 live cases across four races at 30, 60 and 144 fps with
    minimum skin gaps of 8.9 to 13.8 mm per race. The rigid floor
    (travel under 1 mm and turn under 0.1 degree) is a noise floor, not proof
    the timing looks right: the timing is judged on film. At 144 fps the
    trail was first sampled at 48 Hz, cutting travel from 7.3 to 4.6 mm; it is
    now resampled at 60 Hz.

## Springs in general

19. **Secondary motion is client-only, cosmetic, fixed-step.** 240 Hz with a
    step cap, so 30 and 144 fps feel the same (under 1% spread); never on the
    wire; zero references from host or network code; reset on a teleport over
    1 m or a hitch over 0.1 s; shifted, not reset, on a network correction;
    faded to rest on exit. Semi-implicit Euler on a damped spring is stable
    when `(w*dt)^2 + 4*zeta*(w*dt) < 4`, with `w` the spring's angular
    frequency (2*pi*Hz) and `dt` the step: at 3.6 Hz and 1/240 s, `w*dt` is
    0.094, far inside.
20. **Key the arm, simulate the wrist.** The owner rejected a rigid trailed
    axe at a run twice. The axe is gripped 3.6 cm under its centre of mass,
    so gravity barely restores it: the wrist is the spring (one degree of
    freedom, 1.8 Hz, damping 0.5), applied after the grip hold, off while the
    other hand holds the haft. "Item weight is the truth; the mesh only says
    where the mass sits."
21. **Never zero a spring or a weight in one frame.** A hard-zeroed wrist
    spring snapped the hand 9 degrees, 15 cm at the axe head.

## Carry and rescue

22. **The host moves a carried player with the carrier every tick** and drops
    them on disconnect, downed or water, at a ground-safe offset.
23. **The carried rig stays in its own tree and follows the carrier's
    shoulder.** Reparenting it under the carrier's skeleton crashed on free.
    Ignore a follow sample more than 3 m away: one snapped the camera 7.9 m.
24. **Gates for a carry:** carrier arm into friend at most 2 cm, body overlap
    at most 5 cm, shoulder rest gap -2.5 to +3.5 cm, signed palm gap under 12
    mm, hand burial under 3%, wrist step under 180 mm a frame at release. An
    early check tested the carried limbs against the carrier's spine line and
    never the carrier's own forearm, which went through the friend's thighs on
    all three races.
25. **Squash shapes are authored, ramped and found by name.** The carrier's
    shoulder under the friend and the friend's belly at the hip, ramped over
    0.25 s; gates: positive Jacobian, no new self-crossings, limb vertices
    unmoved, every other byte of the model unchanged.

## Actions on the network

26. **Released items fire on an edge, once.** A level-triggered "released"
    hid a newly equipped pick. Every action bumps a 16-bit sequence compared
    with `!=` after masking, never `>`. Use simulation time for combo windows
    (wall clock drifted 0.39 s), and keep each swing's recovery longer than
    its combo window.
