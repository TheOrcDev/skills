# race-rigs rules

Rules for anyone who builds a body or authors, captures or reviews a clip,
for any race. Each one has the failure that set it. Most come from the review
where the owner sent the first generated Orc's moves back.

## Skeleton and body

1. **One skeleton for all bipeds; proportions are rest-pose joint offsets,
   never scale.** Bone directions and rolls stay identical, so one rotation
   clip plays on every profile. A profile moves each child head along its
   parent by a length factor plus an offset and then drops the pelvis so the
   lowest foot is on the ground. In the game before Long Thaw, retargeting
   without this put soles 20 cm under the floor and long arms 60 cm
   underground; one character took 21 versions. The skin lint fails any bone
   or object whose scale is not 1.0.
2. **Bind bones by name; contract versions only append leaf bones.** The
   contract grew from 37 to 50 to 62 bones (jaw, finger joints, cloth flaps).
   glTF orders bones depth-first, so a new leaf shifts later indices. Old clip
   data stayed byte-identical across every version. New bones stay unweighted
   unless a profile opts in.
3. **Mirror everything, including the roll hint.** An unmirrored roll vector
   gave one thumb the wrong axis; a mirror helper that returned nothing for
   right-side bones pooled body capsules across sides and left half the
   vertices outside them. Generated bodies are often asymmetric (one take's
   right hand hung 8 cm ahead of the left): allow explicit right-side joints.
4. **Rest pose is an A-pose with a bend side:** upper arms 45 degrees down,
   elbows about 8 degrees forward, knees about 3, so IK always knows which way
   to bend. A generated arm fitted bent slightly backward made the lint read
   every elbow as hyperextended.
5. **Fit the rig to the real shipped mesh, not to a profile, and gate the
   proportions.** The first generated Orc's shoulder sat 10 cm too low: the
   arm was 29% of his height (a real arm is about 33%), half his shoulders 64%
   of the arm (the Human rig: 41%), and a raised wrist topped out at 2.08 m
   beside a 2.07 m hood, so his hands could not meet in front or rise above
   his head. Worst-frame hand burial: gather 95%, throw 89%, chop 84%; 20 of
   32 clips would have failed. The gate measures height to the skull top, not
   the hood. Keep the first bad rig as a unit test that must fail. Readings
   after: Human arm 0.286 of height, Dwarf 0.319, Elf 0.292, Orc 0.342.
6. **Fit joints on orthographic sheets with a centimetre grid and an X-ray,
   not by eye.** Finger grooves read best from straight below at about 7 px
   per mm; cut slots between fingers must be wider than the topology lint's
   too-close rule.
7. **When the body changes, re-fit everything tuned on the old one.** Arm
   carriage, hand targets, sockets and capsules tuned on a thin early body
   landed inside the bulky parka of the next one.
8. **Weights by region flooding over the surface, never by nearest-surface
   transfer.** Each vertex joins the region whose seed reaches it first over
   the mesh (head, forearm and hand, shin and boot, trunk front and back), so
   an arm hanging against a coat never takes the coat. Earlier, nearest-surface
   weighting gave an arm 660 coat vertices (bat wings when raised), and silent
   truncation from 7 to 11 influences down to 4 moved robe vertices 36 cm in
   game for six weeks. Euclidean finger weights bled across the cut slots and
   tore spikes out of curled fists.
9. **Skin lint:** 1 to 4 influences, each at least 0.01, summing to 1; no
   weights on the root or socket bones; the head rigid on head and jaw (or
   only head-weighted vertices, on a body whose fur mantle stands round the
   hood).
10. **Topology lint before UVs or weights:** closed manifold, outward winding,
    no zero-area faces, no unwelded coincident vertices, a triangle budget per
    profile, no face joining bones more than two hops apart, no far regions
    closer than 5 mm, real face geometry (scaled to the skull, not the hair).
11. **Body capsules are baked into the asset, just inside the rest mesh.**
    Godot reads them for the final pose, the gear lint fails gear more than
    2 cm inside them, and spring chains collide with them. Without them coat
    flaps came within 0 to 1 cm of the legs.
12. **Bulky clothing gets a keep-out envelope.** Ellipsoids, elliptic columns
    up the trunk and limb capsules fitted from the mesh push every hand target
    (and a tool with its hands) out of the coat; arms are held out, tool arcs
    go over the shoulder. A race without an envelope keeps its clips
    byte-identical, proved by a golden-hash test.
13. **Blender glTF vertex colours:** headless Blender writes an all-white
    `COLOR_0` unless the colour attribute is also the default render colour;
    the real colours land in `COLOR_1`, which Godot ignores. Test the exported
    values, not that the attribute exists.

## Clips

14. **Clips are deterministic functions of time; no Blender constraints in the
    bake.** A pure-Python FK then computes reach, tool paths and facing
    without Blender, which saved hours while every Blender turn waited 20 to 40
    minutes for the shared lock.
15. **The packager's clean passes:** leg splay, contact lock (the lowest of
    heel, ball or toe stays still in the world, keeping the authored roll),
    hand guard, grip fit, ground clamp, loop blend, cycle correction, death
    hold.
16. **Author locomotion at gameplay speed; clamp playback to 0.75 to 1.35x.**
    The earlier game authored walks at 0.19 to 1.19 units a second and played
    them at 5 to 7. Outside the band, author a new gait. Set every gait's rate
    so all cycles share one period, which keeps feet in step through a blend.
17. **A walk moves the whole body.** "It looks very stiff and he is just
    moving his legs": the pelvis drops on the swing side and shifts over the
    planted foot, the chest counter-turns, arms swing opposite the legs with
    bent elbows, head and shoulders bob once a step, hands hang loose. Uphill
    the trunk leans 6 to 16 degrees more and steps shorten to 85%; slope clips
    do not crouch, because foot IK already drops the pelvis.
18. **A run is not a fast walk: measure a real one before keying it.** Four
    motion-capture runs retargeted onto the body showed what a walk's model
    gets wrong: the foot lands close under the body (ankle 0.22 to 0.26 of the
    leg ahead of the hip, knee already bent 24 to 29 degrees; ours reached 0.38
    on a 15 degree knee, a brake); step rate makes speed (171 steps a minute);
    the heel recovers high behind the hip; the hips stay square and turn with
    the shoulders; the arms are carried, not thrown (36 to 54 degrees, wrist
    travel 0.15 to 0.18 of height; ours swung 84 to 103 degrees); the trunk
    leans forward from the ankles, never back.
19. **A strong runner drives the elbows back, with shut fists on firm
    wrists.** "It looks like he's running to flowers, not like a warrior": the
    hands were held up in front of the chest with fingers spread. The fist now
    comes down to the hip bone behind, the elbow drives back from the
    shoulder at about a right angle, the forearm hangs under its elbow, the
    wrist is in line (3 degrees of give) and the fingers are shut on a fitted
    fist on every frame. A cycle mean let a hand open for half the stride:
    gate every frame, and a missing reading fails.
20. **Digging is a spade driven from the legs, never an overhead swing.** Set
    the blade, step onto the tread, push with the body's weight (hips drop and
    come forward), step off and lever, lift with a hip hinge and a straight
    back, turn the feet and hips together to toss with hands below the chest,
    return. The spade is sized to its holder, and each key is fitted to the
    body. Gates: no wrist above the head, the boot within 3 cm of the tread on
    push frames and not through it, hips drop at least 3% of height, the blade
    goes in at least 15 cm.
21. **A tool is held in a shut fist the wrist can make,** across the forearm:
    a wrist bends at most about 75 degrees on a tool and a forearm turns about
    90 each way from thumb-up, so the elbow goes where the wrist needs it.
    Two-handed holds work in front of the breastbone. Each fist has one seat
    round the haft for every frame of every clip with that tool, so the tool
    cannot turn in the hands: a strike once rolled an axe 99 degrees in the
    fists and the owner saw "the axe rotated just by itself". Detail in
    [held-gear](../held-gear/RULES.md).
22. **No bone is keyed half a turn from its rest.** Godot blends each bone
    from its rest by the shortest arc; at exactly 180 degrees there is none,
    and the arc flips frame by frame. A dig keyed its grip socket at 180.0000
    degrees on all 79 frames: the one-shot fade-in whipped the spade 473
    degrees, 134 in one frame. Key it 0.3 degrees short on one side all clip
    long (the fingertips move half a millimetre) and gate it on every race:
    three races had the gate off until a review caught it.
    [scripts/glb_rest_audit.py](scripts/glb_rest_audit.py) reads a GLB and
    reports it.
23. **Check half frames, not just keys.** Integer keys passed while
    interpolation flipped a knee twist; a firm-fist check moved to half frames
    after they showed up to 0.8 degrees of turn.
24. **Do not key socket or secondary bones in locomotion, except the declared
    grip socket.** A missing declaration silently dropped a blade's
    orientation; it now raises. Tell the importer to keep position tracks on
    socket bones or Godot strips them.
25. **Do not straight-blend two holds that cross the body.** An axe in both
    hands at a walk and trailed in one hand at a run interpolated through the
    thighs: the haft passed 2.4 to 3 cm from the thigh bone for 4 frames. The
    film crew and the reviewer both read the stills as clean; only a 3D probe
    caught it. Author short transition one-shots that route the tool round the
    outside of the leg, with clip meta saying when the off hand leaves and
    rejoins.
26. **A jump is gameplay plus clips.** Play the takeoff on the ground and
    apply the jump speed at the clip's launch time, after the crouch; then the
    air loop with foot IK off, then a land or heavy land. The old game applied
    the speed first, so the crouch played in mid-air.
27. **Downed reads low and heavy:** a slump on one hip, one arm propped, both
    hands visible. An upright kneel held both hands inside the coat.
28. **Constants tuned on one race leak to the others: key race choices by race
    id.** A stout spade chosen by `tool_scale >= 1.2` went to the slender Elf at
    1.35 (a 95 mm shaft in a 38 mm fist); a shared finger curl bent one race's
    thumb backwards because its hand frame is rotated 90 degrees; clearances
    tuned on the Orc left 0.0 mm on the Dwarf.

## Gates that tell the truth

29. **Gate on the posed real mesh, with depth.** Burial gated on vertex share
    passed a forearm 21 cm inside a thigh (0.6% of vertices). Now the arm's
    core may sit at most 4.5 cm inside the body and no point of a tool more
    than 1 cm. The inside test is a vote of rays against back faces; a nearest
    normal sign read -30 cm and invented phantoms.
30. **A missing measurement fails.** `worst = 0.0` with no sample count passed
    a floating foot; a gap clamped with `max(0, -1)` hid "not holding"; a
    diagnostic exited 0 having measured nothing; an aim gate passed because the
    release time was past the clip end. Minimum sample counts, INF for
    unmeasured, exit 2 when nothing was measured.
31. **Every gate ships with seeded clips that must fail and a clean control
    that must pass:** a tool in the torso, an arm in the chest, an open grip, a
    socket at the pole, a hand open for half a stride. "A gate that reads zero
    on every clip is not proven."
32. **Signed metrics.** An unsigned curl axis passed fingers curled 70 degrees
    backwards; an unsigned palm gap read 1 mm while most of the hand was
    inside the carried friend.
33. **Every frame, including blends and transitions.** Every sixth frame read
    12 mm against a real 18.4 mm.

## Godot import and runtime

34. **Prove every export against Blender.** A stress clip of 34 extreme poses
    plus every fifth frame of every real clip; Blender vertices dumped; Godot
    imports and compares. Parity was 0.92 mm, then 0.03 mm after turning off
    the importer's animation optimiser. Gate 1 mm. One version proved the
    stress clip and not the walk. Re-export must be byte-identical; import
    settings pinned by script (an edited `.import` needs its cache deleted).
35. **Fixed modifier order, and nothing reads an IK target from a node that
    updates after the modifiers.** `BoneAttachment3D` moves after them, so a
    target hung under one is a frame stale (1.4 to 1.7 cm behind a running
    shoulder; a fist 82 mm off a pick at 60 fps, 155 mm at 30). Write targets
    inside your own modifier from this frame's pose, with physics
    interpolation off on the markers.
36. **Snapshot the final pose once the last modifier has run.** Modifier
    results exist only for that update; `skeleton_updated` fired twice a frame
    and one call saw the pose without the feet, so a planted foot read 4 cm of
    jitter while the drawn foot stood still. A seat gap read 11 mm (failing)
    that was 0.0000 mm at the drawn frame.
37. **Foot grounding is your own pelvis drop and smoothing around TwoBoneIK3D,
    which does neither.** Rays under each ankle, targets moved by the ground
    offset, pelvis dropped (rate-limited) so the lower foot reaches, planted
    feet tilted onto the ground normal. Sole gaps with IK 0.5 to 2.4 mm against
    48 to 250 mm without. Traps: rays on every collision layer; a walk ramp
    through visible stair treads (feet sank 15 cm) until treads got their own
    foot-only colliders; feet on a bench top made characters stand up inside it.
38. **The clip owns slope lean and stride; IK owns slope height; neither
    lowers the body for the other.** The Orc squatted 0.44 m at a ledge until
    the pelvis drop was clamped (0.07 m after).
39. **Never zero a fade or a weight in one frame.** A zero fade-out snapped the
    upper arm 30 to 99 degrees; a hard-zeroed wrist spring snapped the hand 9
    degrees (15 cm at the axe head). One switch point per change, debounced; a
    one-frame turn of 30 degrees or more is a real pop.
40. **Serial filtered blend layers multiply.** Ramping a parent weight and a
    selector together left a ghost: a 17 degree arm twitch on every log
    pickup. Snap the selector while the parent weight is zero; give each layer
    its own blend node.
41. **Head look must not snap at spawn and must fade when a prop goes to the
    mouth.** A cold look-at dropped the chin to the chest; a drink with
    look-at on put the mug through the nose.

## Capture and review

42. **The review capture takes the real game path.** Two "animation bugs" were
    capture bugs: foot IK left on in the air, a head-look target that never
    moved. Separate the clip from the runtime layers before blaming either:
    the "wobbling head" was 0.0 yaw on every baked frame.
43. **Review videos show enough to judge:** front and side, a close shot of
    each tool action, 0.25x slow motion for the run, the jump and one swing.
    The author looks at every frame first. One camera can hide a defect: a
    rear camera hid a haft in the thigh that showed from front-left.
44. **Know the recorder:** Godot's movie writer records the project's
    viewport size, not `--resolution`; it leaves trailing frames after the
    timeline; keep a caption-free pass of anything that may go public.
