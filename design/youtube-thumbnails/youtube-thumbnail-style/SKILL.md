---
name: youtube-thumbnail-style
description: Use when making, redoing, or reviewing an OrcDev YouTube Long thumbnail (or any thumbnail in his style) through the Orcanva MCP. Covers his real style rules taken from his channel, the Orcanva workflow, X post visuals via his xpost tool, and a QA check against his best thumbnails before anything is shown to him.
---

# OrcDev YouTube thumbnail style

These rules come from looking at his real Long thumbnails (maxresdefault from i.ytimg.com). That was 24 recent Longs (Aug to Dec 2026) plus his 12 most-viewed Longs. Every rule below names videos where you can see it. If a new thumbnail breaks a rule, it needs a reason you can point to in one of his real thumbnails.

Reference set (re-download before each job, see QA):
- X post + side-eye: "Shadcn Just Released the Perfect AI Chatbot" (nFCbaYbx6-0), "Vercel Just Shipped A Headless Slack For AI Agents" (sVQcj-B774c, 13K)
- Logo + side-eye: "UI SDK Might Change How We Build UI Forever" (zQPZ2982i78, 70K), "TanStack AI 1.0 Is Out" (IeP8_4YlEdQ, 11K), "What Is Eve" (y1rZnXHXbZ0), "Neon Just Made Postgres Realtime" (R9EL6yq8nXs)
- Smile + object: "4 Open Source Tools That Feel Illegal To Be Free" (ZeXz1CHnCFg, 111K, his best), "This Open Source Project Is a Must in the Agentic Era" (piWo_aCmXq4, 10K), "I Self Hosted My Own Canva Alternative" (fXxVsVpTC-s)
- Text-led: "Shadcn Just Made Tailwind 30x Faster" (0m9DjtsfLyE, 14K), "React 19.3 Explained" (VSkwQReRbcY, 14K), "Wait… Shadcn Now Has a PDF Library?" (bFlBogE3DGg, 15K)

## Style rules

### Canvas and background
- 1280x720. The background is plain black (#000) in almost every 2026 Long: UI SDK, Eve, TanStack AI, Slack for Agents, Copybook, AI Chatbot.
- A dark glow or vignette behind the object is fine when it is very subtle: Neon (dark green), React 19.3 (dark blue). No bright gradients. The purple and green gradient backgrounds only show up on 2025 tutorials ("Build Dashboard", "Build Admin Area") and are not his current look.

### His face (always from a prepared cut-out Orcanva face design)
- There is exactly one face, cut out on black, with no outline, glow, or white border. It is always chest up and cut off by the bottom edge of the frame.
- The face sits on the left or right edge and takes about 35-45% of the width. The head is big: from the top of the hair to the chin is about 55-70% of the frame height, and the top of the hair is 30-80 px below the top edge. Example: UI SDK, AI Chatbot.
- Expression and side go together:
  - A **side-eye / skeptical** face goes on the **left**, looking right at the object. Examples: UI SDK, Eve, Neon, TanStack AI, AI Chatbot, Slack for Agents, 30x Faster, "$4 Hosting".
  - A **smile looking at the camera** goes on the **right**, with the object on the left. Examples: Too Good To Be Free, My Own Canva, Copybook, "Deployed Without a Server".
- Match the expression to the claim. A skeptical claim or question gets side-eye. Good news or "free/cool tool" gets a smile. Never put a smile on a "broken/bad" claim.

### One hero object
- The other half of the frame holds **one** big, clear object, roughly 380-600 px wide and centered in its zone. It can be one of these:
  1. **One official logo**, big: UI SDK, Eve, TanStack AI (the official color banner logo with the TANSTACK band), Neon, Copybook. A second logo is rare. "NOT BAD" (TanStack AI + Jev) is the only two-logo case.
  2. **One X post card** (white, rounded, real post) taking about 45-50% of the width. Examples: AI Chatbot, Slack for Agents (the tweet in the gasp design).
  3. **One tight, real UI element**: a single chart (PDF), a single player (Shadcn Library), a single timeline (Agent replay). Crop it to that one element.
- Too Good To Be Free (111K) is the only busy collage, and it still uses big app icons and cards, never tiny UI.

### Text
- Use 0-3 words most of the time, and 5 at the very most ("TOO GOOD TO BE FREE"). Many of his best have **no headline at all**, just the logo or post: UI SDK, Eve, Neon, AI Chatbot.
- The text never repeats the title. It is a hook ("IT'S OFFICIAL", "NOT BAD", "FREE CANVA?", "30× FASTER").
- Font: Anton (a heavy condensed sans), UPPERCASE, white, **no stroke and no shadow** on black.
- Size: cap height around 110-150 px, and the line spans most of the object zone's width (IT'S OFFICIAL, SLACK FOR AGENTS).
- Placement: one line at the top of the object zone, about 30-60 px from the top, centered over the object. A second line is rare.
- Accent: at most one word in a color, using lime green #a3e635 ("FREE"), red ("PDF?!"), or orange ("30×"). An occasional option is a yellow pill (#FFD60A) with black text ("1 FILE EVERY FORMAT", "$4 HOSTING?").

### Never
- A screenshot that contains a thumbnail, a canvas editor, or another YouTube frame (no "thumbnail inside a thumbnail"), and a full busy app page.
- Small paragraph text you add yourself, fake app UI, fake posts, invented numbers or number badges. A simple bold graphic you build from shapes (like one "PASSED" pill with a check) is fine when it reads as a graphic, not a fake app screen.
- Arrows, circled numbers, emoji stickers, or a text stroke or outline in a 2026 Long. The arrow only shows up on the personal "I joined…" video.
- More than one face, any face covered by text or object, or text touching the edges (keep 30 px or more of margin).

### Small-size readability
- At 320x180 you must still read the headline at a glance and recognize the logo or the shape of the post card plus its avatar. In his own AI Chatbot thumbnail the post body is not readable at 320x180, and that is fine for an X post card. Headline text must never be that small.

## X post visuals: always use his xpost tool
- Find the real post with the x tools (`search_posts_all`, e.g. `from:tan_stack oracles`) and use the official account's original post, not a repost.
- Render it with **https://xpost-seven.vercel.app/** (his tool), not a hand-made card and not a screenshot of x.com. The page is public, and it can be driven headless from the box with Playwright plus `/usr/bin/google-chrome`:
  - open `https://xpost-seven.vercel.app/?url=<x.com post url>`
  - click the theme button `LIGHT` (white card, like his AI Chatbot thumbnail), then `SQUARE 1:1`, then `DOWNLOAD PNG`, matching button text case-insensitively
  - set the browser timezone to Europe/Madrid so the timestamp matches what he sees
- The download is a 1080x1080 white frame with the card in it. Crop to the card (bounding box of non-white pixels), round the corners about 36 px, and put it on black at about 600 px tall next to a side-eye face on the left.
- A working script is in "Reference scripts" below.

## Orcanva MCP workflow
- Endpoint: `https://www.orcanva.app/api/mcp`. Use www, because the bare domain 308-redirects and drops the POST.
- Protocol: Streamable HTTP with `Accept: application/json, text/event-stream`.
- Auth: `Authorization: Bearer <token from /home/box/secrets/orcanva/token>`. Read the file in code and never print, echo, or log it.
- Args are snake_case.

1. **Duplicate a face design, never edit the originals.**
   - `list_designs`, then `duplicate_design {design_id, name}`.
   - Face designs as of Dec 2026:
     - `gasp` (2396e82f…): side-eye, face left
     - `imagekit` (d426ce27…, element "1"): side-eye, face left, closer crop
     - `Orc` (6c0fe7ea…): smile, face right
     - `YouTube thumbnail` (21654dfb…): smile, face right, **not cut out**, so don't use it on black
   - Name the copies "<Video> thumb A/B/C".
2. **Delete everything except the face** with `delete_elements`, which removes old tweets, screenshots, and headings.
3. **Add the hero object.**
   - Logos: `add_image_from_url` with the official brand page asset, e.g. TanStack `https://tanstack.com/images/logos/logo-color-banner-600.png` (from tanstack.com/brand-guide). Never use a logo from a random icon site.
   - Shapes and icons: `add_elements` (`rect` with `cornerRadius`, `graphic` like `tabler:bug-filled`). Keep graphic `rotation: 0`, because rotated graphics vanished in export_png (Dec 2026).
4. **Add the headline** with `add_elements` text, `font: "anton"`, uppercase, white, so the Orcanva design is complete for him to open and edit.
5. **Export** with `export_png {design_id}`. It returns a base64 PNG plus a download URL that expires after 15 minutes, so save the PNG to disk right away.
6. Give him each design's `url`.

### Current export_png workaround (until Dev's font fix lands)
- `export_png` renders every font as small boxes (tofu). Images, shapes, and icons render fine.
- Until that is fixed:
  1. Set the text elements to `visible: false`.
  2. Export a clean plate.
  3. Composite the text locally with Pillow using the real Anton TTF (`https://github.com/google/fonts/raw/main/ofl/anton/Anton-Regular.ttf`) at the same positions.
  4. Set the text back to `visible: true` in Orcanva.
- An X post card can't be added to Orcanva yet, because `add_image_from_url` needs a public https URL and there is no upload tool. Composite it locally and say so.
- Delete this section once a test export shows real Anton letters.

## QA checklist (do all of it before showing him anything)
1. Download 3 of his real best thumbnails that match the concept from `https://i.ytimg.com/vi/<id>/maxresdefault.jpg`. Get ids from `yt-dlp --flat-playlist --print "%(id)s|%(view_count)s|%(title)s" https://www.youtube.com/channel/UCClMPKqtJ1LbRBCDP948g5Q/videos`.
2. View each new thumbnail at **1280x720** (Read the PNG), then build a **comparison sheet**: each new thumbnail at **320x180** in a row next to the 3 real ones at 320x180. Read it.
3. Check every line, and redo the thumbnail if any check fails:
   - Is there exactly one face, big, cut off by the bottom edge, with the right side for its expression?
   - Is there exactly one hero object, using an official logo, a real xpost render, or one tight UI crop?
   - Are there 3 words or fewer (5 at most), in Anton white with no stroke, and no repeat of the title?
   - Can you read the headline and recognize the object at 320x180?
   - Is anything covering the face, touching an edge, or showing a nested thumbnail or busy UI?
   - Is the black background clean and the contrast as strong as the real ones next to it?
   - Is there no invented number, no em dash, and no fake UI or post?
   - Would it sit naturally in his last 12 uploads? If it looks like a template and not like him, redo it.
4. Give him: the paths, the Orcanva links, a one-line concept for each, and which one you would pick and why.

## Reference scripts

xpost render (headless):
```python
import asyncio, re
from playwright.async_api import async_playwright
POST = "https://x.com/<user>/status/<id>"
async def main():
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path="/usr/bin/google-chrome", args=["--no-sandbox"])
        ctx = await b.new_context(viewport={"width":1440,"height":1200}, accept_downloads=True, timezone_id="Europe/Madrid")
        pg = await ctx.new_page()
        await pg.goto("https://xpost-seven.vercel.app/?url=" + POST, wait_until="networkidle")
        await pg.wait_for_timeout(3000)
        await pg.locator("button", has_text=re.compile("^light$", re.I)).click()
        await pg.locator("button", has_text=re.compile("square", re.I)).click()
        await pg.wait_for_timeout(1500)
        async with pg.expect_download() as d:
            await pg.locator("button", has_text=re.compile("download", re.I)).click()
        await (await d.value).save_as("post-light.png")
        await b.close()
asyncio.run(main())
```

Crop the card and place it:
```python
from PIL import Image, ImageDraw
import numpy as np
src = Image.open("post-light.png").convert("RGB"); a = np.asarray(src).astype(int)
ys, xs = np.where(a.sum(axis=2) < 750)
card = src.crop((xs.min(), ys.min(), xs.max()+1, ys.max()+1)).convert("RGBA")
m = Image.new("L", card.size, 0); ImageDraw.Draw(m).rounded_rectangle((0,0,card.width-1,card.height-1), 38, fill=255); card.putalpha(m)
plate = Image.open("plate.png").convert("RGBA")           # export_png of the face-only design
h = 610; w = int(card.width*h/card.height)
plate.alpha_composite(card.resize((w,h), Image.LANCZOS), (1280-40-w, (720-h)//2))
plate.convert("RGB").save("thumb.png", optimize=True)
```
