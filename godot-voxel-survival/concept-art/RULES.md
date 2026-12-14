# concept-art rules

1. **One image model, proven per file, no fallback.** A file passes only when
   the generating tool's own step record names the model for that file; "no
   generation step found" rejects it and halts the runner. If the model is
   down, stop and ask the owner; do not pick another.
2. **Jobs are immutable folders, and `job.json` is written last.** The runner
   claims a job only once `job.json` exists, so a half-written job is never
   run. A change is a new folder with a suffix that says why (`-r2`,
   `-matte`, `-turns`), which keeps the whole retake history. A malformed job
   is marked BADJOB, not guessed at.
3. **Allowed aspect ratios only** (Long Thaw's model: 1:1, 2:3, 3:2, 3:4,
   4:3, 9:16, 16:9). A 21:9 request was rejected; crop in the edit instead.
   Output sizes: 1:1 gave 1024 square, 16:9 gave 1344 x 756, about 35 to 40
   seconds an image.
4. **Retry by status:** a 503 at 5, 10 and 15 minutes then to the back of the
   queue; a 429 holds the runner until its reset; anything else rejects and
   pauses for a human. One job at a time (two at most), oldest first in
   priority groups.
5. **Sheets for 3D carry no baked glow, light or background.** Retakes named
   `-matte` existed only to take glow out of the albedo, because the
   generator copies it into the texture and the engine then glows twice.
   Flat `#C8CCCF`, with the value repeated in the prompt ("edge to edge, no
   vignette or gradient"). For image-to-3D: 1:1, at least 1024 px, one
   connected silhouette, an 80 to 100 px clear border, real size in metres,
   no cords, loops, steam, gaps or transparency (steam and detached cords
   broke reconstruction).
6. **Turnarounds rotate the camera; they never mirror.** "Rotate the camera
   exactly 90 degrees around the same stationary subject; never copy or
   mirror the front." Side: nose at image left, exactly one near eye. Back:
   back of the head, no face, no chest. Poles: "camera directly below,
   looking up". Asymmetric costumes: "the character's left is the viewer's
   right in the front view". A mirrored front fed to a 3D generator makes a
   creature with two faces.
7. **Separate and count limbs.** "Separate every appendage in projection",
   "air between each adjacent ankle", "count the feet: FOUR", "exactly SIX,
   count left to right". Fused limbs in the concept become fused limbs in the
   mesh; folded wings came back welded to the body.
8. **Name what is there instead of negating it.** Say what a thing is made
   of, then list the forbidden modern parts. Negative phrasing tends to
   produce what it names (the same held for audio prompts: "no birds" gave
   birds).
9. **A fixed style block, appended word for word to every shot,** ending "No
   text, no logos, no UI, no letterbox bars. Fill the whole frame. Paint one
   single image, not a collage or a model sheet." Without the last sentence
   the model offered sheets when one picture was asked for.
10. **Numbered references with roles.** "Reference 1 = previous shot
    (composition); 2 = turnaround (costume); 3 = close-up (face). Keep
    characters identical." Unroled references get blended.
11. **Edit mode for small changes:** "edit the attached image; copy every
    other pixel; lock the camera; except these mandatory changes: ...". A
    fresh generation for a one-detail fix changes everything else.
12. **Concept beside the engine, same viewpoint.** One concept "came out
    smoother than the real look; the in-engine shot is the honest one". The
    art-direction page showed each concept next to a release-build still of
    the same shot with its GPU cost.
13. **Keep every request and result.** Prompt, aspect, references with their
    hashes, output hash and bytes, a content-credentials flag if the model
    writes one, time and model name, in a JSON beside each image.
14. **Original designs only.** Reference real history, materials and
    anatomy; never another game's characters, logos, art or named look.
