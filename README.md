# 🪓 Orc Skills

> **WAAAGH!** Battle-ready agent skills, forged by [TheOrcDev](https://github.com/TheOrcDev).

Blunt tools for warchiefs who want work done. Install through the Skills CLI for any supported agent, or use the shadcn command to drop a skill into Claude Code. Zug zug.

## 🎮 Game development

Six skills from the Final Stand production pipeline live in [`game-dev/`](game-dev/README.md), covering reference art, Meshy generation, Blender cleanup, animation and Unity integration. These workflows depend on Final Stand's project tooling and contracts; the collection documents those prerequisites.

| Skill | Purpose |
|---|---|
| [game-art-reference-packs](game-dev/game-art-reference-packs/SKILL.md) | Consistent four-view references, crop checks and source lineage |
| [meshy-asset-production](game-dev/meshy-asset-production/SKILL.md) | Geometry and texture tasks, credit accounting and original exports |
| [game-model-cleanup](game-dev/game-model-cleanup/SKILL.md) | Geometry repair, polygon budgets, materials and verified exports |
| [creature-animation](game-dev/creature-animation/SKILL.md) | Creature gaits, actions, deformation checks and preview reels |
| [humanoid-animation](game-dev/humanoid-animation/SKILL.md) | Meshy humanoid rigs, motion presets and equipment attachment |
| [unity-asset-integration](game-dev/unity-asset-integration/SKILL.md) | Native import, presentation assets and gameplay verification |
| [rig-it](game-dev/rig-it/SKILL.md) | Portable rigging and animation loop: contract, scaffold or Mixamo route, gates on a fresh reimport, reels, Blender scripts bundled |

Install a skill using its name, for example:

```bash
npx skills add TheOrcDev/skills --full-depth --skill game-art-reference-packs
```

The shadcn registry also includes each skill's workflow and rules files:

```bash
npx shadcn@latest add TheOrcDev/skills/game-art-reference-packs
```

### `rig-it` - game character rigging that survives the engine

Rigging is where past models hit the wall: one bpy script, an armature that binds, and no way to see the elbow is wrong. `rig-it` never lets the agent judge a rig from the code that built it. A per-subject contract picks the body plan; creatures get a deterministic scaffold rig and contact-driven Idle/Locomotion/Attack/Hit/Death clips, bipeds get a Mixamo-skeleton package (Meshy or mixamo.com) with rest-pose weight transfer, grip-seated weapons and polish passes that fix sliding feet, sinking deaths and hitching idles. Every clip is exported, **reimported into an empty scene**, measured against numeric gates, rendered over a checker floor and cut into a labeled reel. Unity Humanoid and Generic import documented. Blender 4.5 headless scripts included.

```bash
npx skills add TheOrcDev/skills --full-depth --skill rig-it
```

```bash
npx shadcn@latest add TheOrcDev/skills/rig-it
```

Call it with `/rig-it`, "rig this character", "my feet are sliding", or "get this Mixamo rig into Unity."

## 🗝️ Point-and-click adventure

Ten skills and a template project for making a mouse-driven, fully voiced point-and-click adventure in Godot 4.7.2, pulled out of the production of *Past* (52 painted rooms, 13 NPCs and a hand-painted hero, on desktop and in the browser). They live in [`point-and-click-adventure/`](point-and-click-adventure/README.md), with the production map.

| Skill | Purpose |
|---|---|
| [new-adventure](point-and-click-adventure/new-adventure/SKILL.md) | A working Godot project: adventure core, verb coin, inventory, saves, scaffolds, tools, tests, QA, desktop and web builds, a greybox sample that plays end to end |
| [art-requests](point-and-click-adventure/art-requests/SKILL.md) | Every image from a request file: Sol through Codex or GPT Image through the gateway, immutable raws, receipts, budgets |
| [look-gate](point-and-click-adventure/look-gate/SKILL.md) | Style bible, prompt preambles, style keys and one room proven in the engine before volume art |
| [story-track](point-and-click-adventure/story-track/SKILL.md) | Signed bible, cast and atlas, a puzzle chart per part before any art, scripts with line IDs, hints and playthroughs |
| [paint-room](point-and-click-adventure/paint-room/SKILL.md) | A playable room from one data file: present, aligned past, walk area, hotspots, close-ups, items |
| [painted-hero](point-and-click-adventure/painted-hero/SKILL.md) | The hero painted frame by frame by Sol over a Blender rig's pose guides |
| [skinned-npc](point-and-click-adventure/skinned-npc/SKILL.md) | Side characters as one painting skinned to a few bones |
| [memory-reveals](point-and-click-adventure/memory-reveals/SKILL.md) | Flashbacks, two-state rooms, cutscenes and zoom-out reveals |
| [voice-cast](point-and-click-adventure/voice-cast/SKILL.md) | Every line voiced with ElevenLabs, posted and wired to subtitles |
| [ship-check](point-and-click-adventure/ship-check/SKILL.md) | Proof in the exported desktop app and in Chrome, budgets, reels, deploys |

Start a game:

```bash
npx skills add TheOrcDev/skills --full-depth --skill new-adventure
```

Install the others the same way, and keep them side by side: they link to each other and `new-adventure` copies files from `painted-hero` and `look-gate`.

## ⛏️ Godot voxel survival

Fourteen skills for building a co-op voxel survival game with AI agents in Godot 4.7 with a Rust voxel world: diggable terrain, host-authoritative co-op, playable races with real animation, building with visible construction, creatures, weather, a dedicated server and a web build. Pulled out of Long Thaw, built by parallel agent lanes that pushed straight to `main` with every push reviewed by a different model. Every rule carries the failure that set it. They live in [`godot-voxel-survival/`](godot-voxel-survival/README.md), with the production map and the tested scripts.

| Skill | Purpose |
|---|---|
| [voxel-survival-setup](godot-voxel-survival/voxel-survival-setup/SKILL.md) | Lanes, the board, one `test.sh`, a fair GPU lock and proof only from the exported release client |
| [cross-model-review](godot-voxel-survival/cross-model-review/SKILL.md) | The other model reviews every push: re-measured, fault-seeded, frame-checked, numbered findings |
| [rust-voxel-world](godot-voxel-survival/rust-voxel-world/SKILL.md) | Deterministic Rust voxel crates and the gdext bridge: ops, LOD, streaming, colliders, saves, parity |
| [coop-netcode](godot-voxel-survival/coop-netcode/SKILL.md) | Host-authoritative ENet and WebSocket, HostGuard refusals, crash-safe op logs, paced late join |
| [deploy-builds](godot-voxel-survival/deploy-builds/SKILL.md) | Docker dedicated server behind a Coolify-style PaaS, web export and continuous deploy |
| [matte-look](godot-voxel-survival/matte-look/SKILL.md) | Texel-snapped matte lighting, zero emission, lamps on the web Compatibility renderer |
| [foliage-weather](godot-voxel-survival/foliage-weather/SKILL.md) | Grass, trees, synced wind, host weather, lying snow and shelter, under a frame budget |
| [race-rigs](godot-voxel-survival/race-rigs/SKILL.md) | One skeleton for every race, proportion and clip gates, the animation lessons, Blender-to-Godot parity |
| [held-gear](godot-voxel-survival/held-gear/SKILL.md) | Sockets, grips, hand IK, carry, and Rule 41: carried gear swings with the gait |
| [visible-construction](godot-voxel-survival/visible-construction/SKILL.md) | A size standard every body fits, staged prefabs, flatten and protection, pieces lowering into place |
| [wildlife-tripo](godot-voxel-survival/wildlife-tripo/SKILL.md) | Animals and night monsters from Tripo meshes, gait-table motion, readable attack tells |
| [trellis-props](godot-voxel-survival/trellis-props/SKILL.md) | TRELLIS.2 on Colab or Tripo through one ingest: masks first, raw-master review, budgets, LODs |
| [concept-art](godot-voxel-survival/concept-art/SKILL.md) | Concepts, turnarounds, model sheets and keyframes from one image model, proven per file |
| [trailer-pipeline](godot-voxel-survival/trailer-pipeline/SKILL.md) | Trailer clips, music, voice and SFX on a credit ledger, loudness on the shipped files, game sound |

Start a game:

```bash
npx skills add TheOrcDev/skills --full-depth --skill voxel-survival-setup
```

```bash
npx shadcn@latest add TheOrcDev/skills/voxel-survival-setup
```

Install the others the same way and keep them side by side: they link to each other by relative path.

## 🖍️ Video editing

Skills for scripting, cutting, posting and editing video content live in [`video-editing/`](video-editing/README.md). Short format, Longs, board overlays and talking-head intro overlays live here; other video skills will land in the same directory as they are written.

| Skill | Purpose |
|---|---|
| [short-format-video](video-editing/short-format-video/SKILL.md) | Shorts, Reels and TikTok end to end: voice, script package, shot list, Remotion edit, posting and 60-day repost |
| [excalidraw-drawing](video-editing/excalidraw-drawing/SKILL.md) | Excalidraw-style diagram drawn onto the on-screen board as you explain it |
| [talking-head-intro](video-editing/talking-head-intro/SKILL.md) | Explainer overlays on a recorded talking-head hook or intro, timed to each spoken line |
| [long-format-video](video-editing/long-format-video/SKILL.md) | Full YouTube Longs: Videorc ingest, tight talking-head pacing, intro and board overlays, 4K render on Warchief, frame QA, delivery to the Mac |

### `short-format-video` - Shorts from script through post

Runs a TikTok, Reel or YouTube Short from idea to post. Writes the **spoken script** and a beat-by-beat **shot list** (camera angle, captions, on-screen graphics, B-roll, cut notes) on the **Hook, post-hook bridge, Value, CTA** arc, then the Remotion cut (hook placement, word-synced captions, SFX levels, 1080x1920 export), then YouTube / TikTok / Instagram trial / X with Drive and Notion logging and a 60-day remix cycle. Coordinator starts one editor per video. Nobody posts without an explicit yes. Packaging is four titles with one Recommended, thumbnail text, description with the Videorc footer, X post and YouTube tags. Verified product claims only.

```bash
npx skills add TheOrcDev/skills --full-depth --skill short-format-video
```

```bash
npx shadcn@latest add TheOrcDev/skills/short-format-video
```

Call it with `/short-format-video`, "write a Short", "script this Reel", "cut this Short", or "post this video."

### `excalidraw-drawing` - draw it up on the board

You open a blank drawing board mid-video and talk through how something works. This skill draws that explanation onto the board while you speak, in one fixed Excalidraw style: rough.js hand-drawn boxes and arrows, Virgil handwriting, Cascadia for code, hachure fills and a dark-board palette. Every box, arrow and label draws itself on at the word that introduces it. It's rendered as a transparent Remotion layer and laid over the **untouched** footage with ffmpeg, so there are no zooms, no cuts and the audio is copied as-is. It ships with a template project and a vocabulary of terminal boxes, files, packages, UI windows, stick figures, braces and report lines. Scripts find the board's cut-in frame, take word timings from windowed whisper.cpp, check the layout over real frames, and composite with frame-count and PSNR checks. A full worked example is included.

![Excalidraw drawing example](video-editing/excalidraw-drawing/examples/copybook-setup.jpg)

```bash
npx skills add TheOrcDev/skills --full-depth --skill excalidraw-drawing
```

```bash
npx shadcn@latest add TheOrcDev/skills/excalidraw-drawing
```

Call it with `/excalidraw-drawing`, "draw it up on my board", or "excalidraw this explanation."

### `talking-head-intro` - explainer overlays on a hook

You have a recorded talking-head hook, usually 10-20 seconds, and you want graphics that explain each line as it is said. This skill transcribes first, then lays one official, tasteful overlay group per spoken line into the empty space, never over his face and never a product name before he says it. The footage stays untouched, the output matches the source resolution (3840x2160 for his 4K Videorc recordings), and a cover is exported beside it. It is not `intro-video`, which builds Remotion brand films from scratch.

```bash
npx skills add TheOrcDev/skills --full-depth --skill talking-head-intro
```

```bash
npx shadcn@latest add TheOrcDev/skills/talking-head-intro
```

Call it with `/talking-head-intro`, "add intro overlays", or "edit this intro."

### `long-format-video` - full YouTube Longs

Cuts a Long from Videorc recordings through a verified 4K final. Work happens on Warchief: clip ingest and merge, a tight talking-head and intro pacing pass, intro overlays, Excalidraw boards, then frame QA and a copy back to the Mac. His identity in UI mockups is the official @orcdev avatar, not a text label. Visuals never drop out during a pause. Packaging is five title variations, with the thumbnail through orcanva. Nobody posts without an explicit yes.

```bash
npx skills add TheOrcDev/skills --full-depth --skill long-format-video
```

```bash
npx shadcn@latest add TheOrcDev/skills/long-format-video
```

Call it with `/long-format-video`, "edit this Long", "tighten the talking-head pauses", or "cut this YouTube video."

## 🪓 The Horde

### `orc-me` - orc voice mode

Makes Claude blunt, decisive, no hedging. Leads with the answer, picks a side, cuts the padding - but keeps every command and code path exactly right. The voice is the delivery; **directness is the weapon**.

```bash
npx shadcn@latest add TheOrcDev/skills/orc-me
```

Wake it with `/orc-me`, "orc mode", or "talk like an orc." Say "normal mode" to stand it down.

### `war-boss-review` - orc code review

Blunt, zero-hedging review of your changes. Ranks every finding **KILL IT** (blocker), **WEAK** (minor), or **WAAAGH-WORTHY** (strong), strips the politeness padding, and forces a verdict: ship or hold the line.

```bash
npx shadcn@latest add TheOrcDev/skills/war-boss-review
```

Call it with `/war-boss-review`, "orc review", or "roast my code."

### `cut-it` - plan slicer

Takes a plan you already have and cuts it into ordered, self-contained slices - execution phases sized for an AI agent to pick up and run one at a time. Dependency-ordered, each slice verifiable and safe to commit.

```bash
npx shadcn@latest add TheOrcDev/skills/cut-it
```

Call it with `/cut-it`, "slice this plan", or "break this into phases."

### `auto-grill` - self-driving plan grill

Grills a plan one question at a time, but drives the interview itself: each question gets three answers (**A/B/C**) with one marked **✅ Recommended**, and it auto-answers with the recommended pick - looping down the decision tree until the plan is fully resolved. Review every auto-made decision in one pass and flip any you disagree with.

```bash
npx shadcn@latest add TheOrcDev/skills/auto-grill
```

Call it with `/auto-grill`, "auto-grill this plan", or "grill it and decide."

### `shadscan-pre-commit` - AI agent commit check

Makes an AI agent establish a Shadscan baseline when work begins and audit again immediately before every agent-created commit. It does not install project dependencies, edit package scripts, or configure Git.

Install for Codex, Claude Code, Cursor, and other supported agents:

```bash
npx skills add TheOrcDev/skills --skill shadscan-pre-commit
```

Install into Claude Code through the shadcn registry:

```bash
npx shadcn@latest add TheOrcDev/skills/shadscan-pre-commit
```

Call it with `$shadscan-pre-commit`, "run Shadscan before every agent commit", or "prevent UI regressions in this agent task."

### `agent-qa-testing` - browser tests with evidence

Run the requested browser flow and bring back the evidence. [agent-qa](https://github.com/vostride/agent-qa) combines natural-language testing with advanced memidex memory and self-improvement. This skill validates and selects existing tests, runs them within the agreed scope, and inspects results and memory. A dry run is selection; a completed verdict is evidence.

Install for supported agents:

```bash
npx skills add TheOrcDev/skills --skill agent-qa-testing
```

Install into Claude Code through the shadcn registry:

```bash
npx shadcn@latest add TheOrcDev/skills/agent-qa-testing
```

Call it with `$agent-qa-testing` or "verify this flow with agent-qa." Requires an installed agent-qa CLI; live runs also need its browser and model provider.

### `github-to-origin` - move a repo to Cursor Origin

Moves a repo from GitHub to Cursor Origin hosting and, critically, repoints Vercel so production keeps deploying. Covers the two traps that make this look done when it isn't: a synced repo is a *mirror* with GitHub still the source of truth, and installing the Vercel app on the Origin repo does not move the project that owns your domain.

```bash
npx shadcn@latest add TheOrcDev/skills/github-to-origin
```

Call it with `/github-to-origin`, "move this repo to origin", or "why isn't my Origin push deploying?"

### `intro-video` - remotion intros with ASR captions

Builds Remotion intros, reels, and brand films with remocn. Caption times come from ASR (`sherpa-onnx` + zipformer) - never from character-count guesses. Script for spelling, ASR for timing. For explainer overlays on a recorded talking-head hook, use [`talking-head-intro`](video-editing/talking-head-intro/SKILL.md) instead.

```bash
npx shadcn@latest add TheOrcDev/skills/intro-video
```

Call it with `/intro-video`, "make an intro", or "caption this reel."

### `living-backdrop` - one still image, a hero that breathes

Takes a single image and makes it live: the subject slides against the background with the pointer, breathes around the point where it leaves the frame, and the scene gets wind, cloud drift, a light pulse and dust. **Two depth-mapped layers in one shader** - no video, no 3D model. The bundled pipeline cuts the mask, paints the subject out of the background, estimates depth, upscales and packs the textures; the three.js component fades in over a server-rendered poster that doubles as the reduced-motion fallback. Built for the [orcdev.com](https://orcdev.com) hero.

```bash
npx skills add TheOrcDev/skills --skill living-backdrop
```

```bash
npx shadcn@latest add TheOrcDev/skills/living-backdrop
```

Call it with `/living-backdrop`, "make this image feel alive", or "add depth to my hero."

### `grond` - one word, everything to main

Say **GROND** once. The agent stages every change, writes a real commit message,
merges onto the default branch, pushes, and reports back in orc voice. The word
itself is the authorization, so it never stops to ask. It still refuses to force-push,
halts on secrets like `.env` or `*.pem`, backs out cleanly on a merge conflict, and
reports a rejected push as a rejected push.

```bash
npx shadcn@latest add TheOrcDev/skills/grond
```

Call it with `/grond`, "GROND", or "smash it to main."

### `anti-slop-checklist` - UI that doesn't look AI-made

The rules an agent runs through before calling a page done. Start from a reference and prebuilt blocks, make every code snippet and install command real, say what the tool does above the fold, and leave out filler like "blazing fast" along with invented stats, testimonials and "trusted by" logos. Then screenshot the result, critique it like a senior product designer and fix the differences.

Install for Codex, Claude Code, Cursor, and other supported agents:

```bash
npx skills add TheOrcDev/skills --skill anti-slop-checklist
```

Install into Claude Code through the shadcn registry:

```bash
npx shadcn@latest add TheOrcDev/skills/anti-slop-checklist
```

Call it with `/anti-slop-checklist`, "check for slop", or "does this look AI-made?"

### `cozy-image` - images through your Cozy Studio

Every image request goes through your [Cozy Studio](https://github.com/gvastethecreator/cozy-studio) over MCP, hosted or local. The agent:

- writes the prompt, and picks the aspect ratio, size and any recipe (sprite sheet, character sheet or remaster);
- when you ask for a look ("watercolor", "film noir", "pixel art"), finds it among your installed style packs and saved styles and applies it as Studio's style browser does;
- generates with a request ID that is safe to retry, so a timeout never bills twice;
- waits for the job, downloads the image into the project and looks at it before reporting.

To edit or iterate, pass catalog image IDs as references. Needs the Studio MCP tools connected and **Agent access (MCP)** set to **Generate and cancel**; setup is in the skill's reference.

Install for Codex, Claude Code, Cursor, and other supported agents:

```bash
npx skills add TheOrcDev/skills --skill cozy-image
```

Install into Claude Code through the shadcn registry:

```bash
npx shadcn@latest add TheOrcDev/skills/cozy-image
```

Call it with `/cozy-image`, "make me an image of...", or just ask for an image, icon or sprite sheet.

### `learn-it` - learn anything through your own work

A learning loop for any topic, doc, library, codebase or concept, in three cycles. First, **why this matters to you**: it reads your learner profile, memory, `CLAUDE.md`/`AGENTS.md` and current repo, asks only what is missing, and ties the topic to your real projects. Then it turns the material into the **questions worth answering**, ordered from foundations to your work, and visualizes it (Mermaid anywhere, or an HTML page or artifact where the agent supports one). Last, it **answers them one by one**: you guess first, it answers from the source with examples from your code, checks you can explain it back, and loops when new questions show up. Ends with what you can now do in your work and one first move.

Install for Codex, Claude Code, Cursor, and other supported agents:

```bash
npx skills add TheOrcDev/skills --skill learn-it
```

Install into Claude Code through the shadcn registry:

```bash
npx shadcn@latest add TheOrcDev/skills/learn-it
```

Call it with `/learn-it`, "teach me X", or "walk me through this doc."

### `delusional-prompts` - ten big prompts, planned then run with proof

Ten deliberately over-ambitious prompts for any project: "make this 100x faster", "delete half the codebase without breaking anything", "find every memory leak", "find every hidden rule in this project" and six more, from [@poteto](https://x.com/poteto/status/2126754224843473374). The agent scans the project, writes one plan per prompt with a measured baseline, ranks them by impact versus effort, then **stops** so you pick. Picked plans run with rules: measure before and after, a different model reviews, every fix gets a test that fails on the old code, and the report states the real gain against the target, even when it is 2x and not 100x. It ends by turning the lessons into a project skill.

Install for Codex, Claude Code, Cursor, and other supported agents:

```bash
npx skills add TheOrcDev/skills --skill delusional-prompts
```

Install into Claude Code through the shadcn registry:

```bash
npx shadcn@latest add TheOrcDev/skills/delusional-prompts
```

Call it with `/delusional-prompts`, "run the delusional prompts on this project", or "make plans for all ten."

---

**Lok'tar Ogar!** 🪓
