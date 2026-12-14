# wildlife-tripo rules

## Money and provenance (every paid generator)

1. **One machine holds each paid key and submits every paid job; agents never
   buy credits.** Spend must be attributable and capped; a second submitter
   breaks the ledger. A queue manifest carries a cap, a cumulative account
   spend stop, a balance floor and `automatic_retries: 0`. Before each take
   the runner refreshes committed spend (pending charges included), the
   balance and the ledger, and stops when the cost is unknown, the quote
   changed, the anatomy check failed or a proof file is missing. Spare
   headroom is never used to retry.
2. **Calibrate before a big spend, with a written stop rule.** A $10 batch of
   14 items: stop if a kept item costs more than $0.80 or more than half need
   a retake. Measured: $9.40 spent, $0.53 per kept item, 2 of 14 retaken, 2.1
   minutes per generation. It also showed the dearer model tier looked the
   same in game and was dropped, and cut planned retake reserves from 30% to
   15%.
3. **A run record beside every raw file, raw kept immutable, hash re-checked
   before any rebuild.** Task id, options, credits, cost, timestamps, faces,
   size, input note. The reduced mesh is audited against the raw scan by BVH
   distance (medians of 0.03 to 0.35 mm on small fauna).
4. **Check every model's licence and territory before piloting.** Several
   open 3D, motion and audio models were excluded for non-commercial weights,
   excluded territories or motion-capture provenance. Motion reference
   footage is public domain only, downloaded into its own directory as
   untrusted data.
5. **Archive raw output within a day.** The generator deletes its copy after 7
   days; raw files were 25 to 150 MB a run. Keep only reduced archives in
   LFS and raw files outside git for a month; an audit fails on a run with no
   committed reduced copy.

## Concept views

6. **Never mirror a view to fill a slot; check each view for anatomical truth
   before paying.** Side: nose at image left, exactly one near eye, full
   depth. Back: back of the head, no face. All views: same scale, baseline
   and markings. Reject a mirrored front, a repeated profile, inconsistent
   feet, perspective, occlusion, texture drift. Requeue the failed angle
   alone.
7. **Separate limbs in the concept or the generator fuses them.** Prompt
   "separate every appendage in projection", "air between each adjacent
   ankle", and count the limbs. Folded bird wings came back fused to the body
   (cutting them duplicated the feather pattern on the flank): one
   spread-wing mesh per bird.

## Mesh

8. **The generated mesh and texture are the model.** Decimate, rig and clean,
   never rebuild or reshape. Cut only what the plan names (12 generated crab
   legs to 8, with the four loops capped from adjacent UVs). A boss cleanup
   left a 23 cm stump and garbled UVs; a voxel remesh silently dropped a 59 cm
   branch.
9. **Decimate the textured source with UV seams intact; choose smoothing
   passes from measured self-intersections and cross-section loss.** About 18k
   triangles to start; 2 to 6 smoothing passes per species; some needed 30k
   to clear a persistent fold. Gate: 0 non-manifold edges, 0 non-adjacent
   intersections at rest.
10. **No emission.** Zero emissive factor, no emission map. Small matte
    pigment marks stand in for "glowing" eyes; warnings are carried by motion
    and sound.

## Rig and skin

11. **Rig the approved mesh itself, from mesh-local landmarks.** Every bone
    endpoint inside the surface (an odd-parity ray test voted over three
    oblique rays), no collapsed bones, parents a DAG, contacts naming distal
    bones. Refit after any mesh change. Never proxy geometry or proxy weights.
12. **Weights from where the bones are, not from height cutoffs.** A height
    cutoff left an elk's femur at 0.036 weight: frozen shoulders and
    haunches. Two quadrupeds had 0 vertices on several leg bones; one put 92%
    of its limb weight on the paw; the fix bound 662 tail vertices to the hind
    paws. Gates: at least 24 majority-weighted vertices per upper bone, tail
    weight on paws at most 0.01, every limb segment carrying real weight in the
    exported GLB.
13. **Rigid IK, never a lerp "override".** Lerp IK stretched bones by 10 to
    12 cm and detached sockets; pasted onto another rig it crushed bones by a
    third. Gates: segment length error under 1 mm, socket attachment, the
    sign of the bend, hyperextension clamps. Runtime ground IK flipped knees
    on 5 of 7 rigs until the bend plane came from upper bone x shin: 0 flips
    over 49 clips.
14. **Test limb shafts for shear and bow, not just length.** A hound's mid-shin
    cross-section collapsed to 30% in flight. Nine stations per long segment
    within 4 mm of the chord after an affine fit; the second principal
    diameter at least 0.65 of rest.

## Motion

15. **Ground contact needs four lints:** planted slip, float, penetration
    (each at most 1 mm from the touchdown anchor) and footfall order against
    the gait table. Plus the rest-pole check (no rotation within 0.15 degrees
    of 180 from rest).
16. **Export at 60 Hz LINEAR and turn off the engine's animation optimiser;
    verify in the engine.** Godot cut a 37-key spline hop to 12 to 16 keys:
    2.8 mm float and 3.6 mm slip in game while Blender passed.
17. **Transitions are clips too.** Jumping root speed to flee speed on frame 1
    of a 0.12 s fade gave 5 to 6 cm slip and 18 to 20 cm a frame snaps (a
    phase-matched push-off and a ramp: 0.07 mm). `play()` of the clip already
    playing rewound it: make it a no-op. Test transitions at 20 phases, not
    phase 0. Ease foot unlocks (a hard unlock teleported feet 14 to 37 cm).
18. **Layers in a fixed order; animation never drives simulation.** Clip,
    then client-only springs at 240 Hz, then foot grounding. Springs never run
    on the authoritative host (a listen host ran one 25 times in 12 frames).
19. **Motion must read as the real animal: write a numeric reference spec
    before the redo.** A wolf gallop: stride at least 2.55 body heights, duty
    0.15 to 0.26, two flights of at least 2 frames at 60 Hz, elbow at least
    145 degrees extended and at most 85 gathered, trunk pitch at least 10
    degrees. Graded failures: an elk flee with no airborne frame and a stride
    shorter than its body; birds taking off from a 1.6% crouch (real birds
    use 15 to 30%); a gallop whose left and right legs shared one phase for 89%
    of the cycle, reading as three-legged. Check joint angles inside the right
    phase window, not cycle-wide min and max.

## Monsters, tells and bosses

20. **One spawn table with a per-species flag.** Only real animals spawn by
    day; every other species is night-only. At dusk monsters spawn straight
    into stalking; at dawn they despawn without loot, cancel attacks and
    leave the save. One monster missing from the table wandered by day: gate
    daylight rejection for every monster.
21. **Every attack is warning, wind-up, active; the host owns the timing; every
    phase reads on screen.** Wind-ups of about 0.4 to 0.7 s and active
    windows of 0.14 to 0.3 s; warnings 1 to 4 s; a dodge window of 0.4 s.
    Weight loads before the limb extends; the drive starts about half way
    through the wind-up and carries past impact. A review failed five of six
    species on readability: an easing curve un-coiled three rigs to neutral in
    the middle of the wind-up; a warning pose mimicked its strike; buried
    attackers stayed underground for half the wind-up; one rig was a floating
    statue. Some swung a metre short of their reach; one passed 0.8 m through
    the player. Never stretch a limb to hide a reach mismatch.
22. **Gate the tell itself.** An attack with every channel flattened to frame
    0 passed every verify script and test. Gate minimum joint excursion in the
    wind-up, no return to neutral mid-wind-up, a warning pose distinct from the
    strike, and a floor on visible time before impact; a zeroed wind-up must
    fail.
23. **Networked tells: order and time.** The host sends `{creature, action,
    seq, start_tick, target, windup_s, active_s}` reliably. Deduplicate seq per
    creature; seek late arrivals without replaying hits; never let a stale
    snapshot clear a live wind-up; keep estimated host time monotonic (delayed
    reliable traffic once rewound it a second); never create a rig at the
    origin from an event with no position; latch death; resolve a hit exactly
    once after re-checking reach and sight.
24. **Bosses get real joint chains.** The bosses first shipped each leg
    as one bone sliding under the root: edges stretched up to 354%. Their clip
    set is dormant, awaken, warn, action, stagger, defeat; arena spawns are
    tagged, not rolled; dawn returns them to dormancy. Keep foot grounding on
    for big rigs over uneven arenas: one death clip buried a claw 27 cm for 62
    of 73 frames.
