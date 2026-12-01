// Bundle once, render a list of stills from the bundle on one headless-shell browser.
//   node scripts/stills.mjs [ss] [frame ...]
// Writes work/stills/f<frame>.png and work/stills/sheet.jpg
import { execFileSync } from "node:child_process";
import { existsSync, mkdirSync } from "node:fs";
import { join } from "node:path";
import { bundle } from "@remotion/bundler";
import { openBrowser, renderStill, selectComposition } from "@remotion/renderer";

const ROOT = join(import.meta.dirname, "..");
const OUT = join(ROOT, "work", "stills");
mkdirSync(OUT, { recursive: true });
const ss = Number(process.argv[2] ?? 1);
const frames = process.argv.slice(3).map(Number);
const list = frames.length ? frames : [0, 80, 160, 210, 240, 290, 340, 370, 400, 430, 470, 510, 545, 575, 600, 719];

const BUNDLE = join(ROOT, "work", "bundle");
const serveUrl = process.env.REBUNDLE === "0" && existsSync(BUNDLE) ? BUNDLE : await bundle({ entryPoint: join(ROOT, "src", "index.tsx"), outDir: BUNDLE });
const chromiumOptions = { gl: "angle" };
const browser = await openBrowser("chrome", { chromiumOptions });
const inputProps = { ss };
try {
  const comp = await selectComposition({ id: "Reveal", puppeteerInstance: browser, serveUrl, inputProps, chromiumOptions });
  for (const f of list) {
    const t0 = Date.now();
    await renderStill({
      composition: comp, frame: f, output: join(OUT, `f${String(f).padStart(3, "0")}.png`), puppeteerInstance: browser, serveUrl, inputProps, chromiumOptions,
      onBrowserLog: (l) => { if (l.type === "error" || l.type === "warning") console.log("browser:", l.text); },
    });
    console.log(`frame ${f} ${Date.now() - t0} ms`);
  }
} finally {
  await browser.close({ silent: true });
}
const files = list.map((f) => join(OUT, `f${String(f).padStart(3, "0")}.png`));
const cols = 4, w = 480, h = 270;
const per = files.map((_, i) => `[${i}:v]scale=${w}:${h}[v${i}]`).join(";");
const layout = files.map((_, i) => `${(i % cols) * w}_${Math.floor(i / cols) * h}`).join("|");
execFileSync("/opt/homebrew/bin/ffmpeg", ["-y", "-v", "error", ...files.flatMap((f) => ["-i", f]), "-filter_complex", `${per};${files.map((_, i) => `[v${i}]`).join("")}xstack=inputs=${files.length}:layout=${layout}:fill=gray`, "-frames:v", "1", join(OUT, "sheet.jpg")]);
console.log("sheet", join(OUT, "sheet.jpg"));
process.exit(0);
