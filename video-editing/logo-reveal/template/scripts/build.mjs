// One command: bundle, render on Remotion's headless shell (ANGLE GPU, 2x supersampled canvas),
// synthesise the sound, ffmpeg finish, checks, frames, side-by-side contact sheet vs the reference.
//   node scripts/build.mjs            (full render)
//   SKIP_RENDER=1 node scripts/build.mjs   (reuse work/raw.mov, redo sound + finish + checks)
// Environment (all optional):
//   NAME=acme-logo-reveal      output file name without .mp4 (default: logo-reveal)
//   OUT_DIR=/path/to/out       where the final mp4 goes (default: <project>/out)
//   REF_DIR=/path/to/reference folder with keyframes/tNN.NN.jpg for the side-by-side sheet
//   PREVIEW_DIR=/path          also copy the side-by-side sheet and end lockup here
import { execFileSync, spawnSync } from "node:child_process";
import { copyFileSync, existsSync, mkdirSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { bundle } from "@remotion/bundler";
import { openBrowser, renderMedia, selectComposition } from "@remotion/renderer";

const ROOT = join(import.meta.dirname, "..");
const FF = "/opt/homebrew/bin/ffmpeg";
const FP = "/opt/homebrew/bin/ffprobe";
const NAME = process.env.NAME || "logo-reveal";
const REF = process.env.REF_DIR || join(ROOT, "reference");
const DEST = process.env.OUT_DIR || join(ROOT, "out");
const FINAL = join(DEST, `${NAME}.mp4`);
const GX = process.env.PREVIEW_DIR || "";
const RAW = join(ROOT, "work", "raw.mov");
const TARGET_LUFS = -20; // quiet ident: the reference runs at -14; this sits 6 LU under it
const sh = (cmd, args) => execFileSync(cmd, args, { encoding: "utf8", maxBuffer: 1 << 28, stdio: ["ignore", "pipe", "pipe"] });
// ffmpeg analysis filters (ebur128, signalstats) print to stderr: return stdout + stderr
const shErr = (cmd, args) => { const r = spawnSync(cmd, args, { encoding: "utf8", maxBuffer: 1 << 28 }); return `${r.stdout}${r.stderr}`; };
for (const d of [DEST, GX, join(ROOT, "out"), join(ROOT, "work")].filter(Boolean)) mkdirSync(d, { recursive: true });

if (process.env.SKIP_RENDER !== "1" || !existsSync(RAW)) {
  const t0 = Date.now();
  const serveUrl = await bundle({ entryPoint: join(ROOT, "src", "index.tsx"), outDir: join(ROOT, "work", "bundle") });
  const chromiumOptions = { gl: "angle" };
  const browser = await openBrowser("chrome", { chromiumOptions });
  const inputProps = { ss: 2 };
  try {
    const comp = await selectComposition({ id: "Reveal", puppeteerInstance: browser, serveUrl, inputProps, chromiumOptions });
    let last = 0;
    await renderMedia({
      codec: "prores", proResProfile: "hq", composition: comp, imageFormat: "png", muted: true, outputLocation: RAW,
      puppeteerInstance: browser, serveUrl, inputProps, chromiumOptions, concurrency: 3, timeoutInMilliseconds: 120000,
      onProgress: ({ renderedFrames }) => { if (renderedFrames - last >= 60) { last = renderedFrames; console.log(`rendered ${renderedFrames} frames, ${((Date.now() - t0) / 1000).toFixed(0)} s`); } },
    });
  } finally {
    await browser.close({ silent: true });
  }
  console.log(`render took ${((Date.now() - t0) / 60000).toFixed(1)} min`);
}

// sound: score + SFX stems, mix normalised to TARGET_LUFS
sh("node", [join(ROOT, "scripts", "sound.mjs")]);
const lufs = (f) => Number(/I:\s+(-?[\d.]+) LUFS/.exec(shErr(FF, ["-nostats", "-i", f, "-af", "ebur128=peak=true", "-f", "null", "-"]).split("Summary:")[1])?.[1]);
// NOTE: Remotion's ProRes intermediate is yuv422p10le tagged tv range already. The house
// `in_range=full` conversion is for its H.264/PNG output; applied here it lifts black to Y 29.
const mixI = lufs(join(ROOT, "work", "sound.wav"));
const gain = TARGET_LUFS - mixI;

const D = sh(FP, ["-v", "error", "-select_streams", "v:0", "-show_entries", "stream=duration", "-of", "default=nw=1:nk=1", RAW]).trim();
sh(FF, [
  "-y", "-v", "error", "-i", RAW, "-i", join(ROOT, "work", "sound.wav"),
  "-filter_complex", `[0:v]scale=in_range=tv:out_range=tv,format=yuv420p[v];[1:a]volume=${gain.toFixed(2)}dB,alimiter=limit=0.89:level=false,aresample=48000,apad=whole_dur=${D},atrim=end=${D}[a]`,
  "-map", "[v]", "-map", "[a]",
  "-c:v", "libx264", "-profile:v", "high", "-crf", "14", "-preset", "slow", "-tune", "grain", "-r", "30",
  "-color_range", "tv", "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709",
  "-c:a", "aac", "-b:a", "192k", "-ar", "48000", "-movflags", "+faststart", FINAL,
]);

// ---- checks
const checks = {};
checks.ffprobe = JSON.parse(sh(FP, ["-v", "error", "-show_entries", "format=duration,size,bit_rate:stream=codec_type,codec_name,profile,width,height,pix_fmt,r_frame_rate,nb_frames,duration,sample_rate,channels,color_range", "-of", "json", FINAL]));
const head = readFileSync(FINAL).subarray(0, 65536).toString("latin1");
checks.faststart = head.indexOf("moov") >= 0 && (head.indexOf("mdat") < 0 || head.indexOf("moov") < head.indexOf("mdat"));
checks.loudness = { mixBeforeGainLUFS: mixI, gainDb: +gain.toFixed(2), final: shErr(FF, ["-nostats", "-i", FINAL, "-af", "ebur128=peak=true", "-f", "null", "-"]).split("Summary:")[1]?.split("[out#")[0].replace(/\s+/g, " ").trim() };
checks.stems = { scoreLUFS: lufs(join(ROOT, "work", "score.wav")), sfxLUFS: lufs(join(ROOT, "work", "sfx.wav")) };
// black level of the end hold (pure black should sit at Y=16 after the tv-range conversion)
checks.endHoldCornerY = shErr(FF, ["-ss", "23", "-i", FINAL, "-frames:v", "1", "-vf", "crop=200:200:0:0,signalstats,metadata=print", "-f", "null", "-"]).match(/YMIN=\d+|YAVG=[\d.]+|YMAX=\d+/g);
checks.lockupWhiteY = shErr(FF, ["-ss", "23", "-i", FINAL, "-frames:v", "1", "-vf", "crop=360:120:870:480,signalstats,metadata=print", "-f", "null", "-"]).match(/YMAX=\d+/g);

// ---- frames per stage next to the matching reference keyframes
const PAIRS = [
  ["1-explore", "t01.00", 30],
  ["1-explore-travel", "t04.00", 120],
  ["2-breakup", "t08.00", 200],
  ["2-blobs", "t12.00", 280],
  ["3-gather", "t15.00", 365],
  ["3-filled", "t16.00", 400],
  ["4-resolve-relief", "t18.00", 450],
  ["4-resolve-colour", "t19.00", 505],
  ["5-lockup-shrink", "t20.00", 560],
  ["5-word-arrives", "t21.50", 610],
  ["5-hold", "t27.00", 700],
];
const fdir = join(ROOT, "out", "frames");
rmSync(fdir, { force: true, recursive: true });
mkdirSync(fdir, { recursive: true });
for (const [name, , f] of PAIRS) sh(FF, ["-y", "-v", "error", "-ss", String(f / 30 + 0.001), "-i", FINAL, "-frames:v", "1", join(fdir, `${name}.png`)]);
sh(FF, ["-y", "-v", "error", "-sseof", "-0.05", "-i", FINAL, "-frames:v", "1", join(fdir, "last.png")]);
// Side-by-side sheet only when the reference keyframes exist (retime PAIRS to your reference).
const SHEET = join(ROOT, "out", "side-by-side.jpg");
const haveRef = PAIRS.every(([, ref]) => existsSync(join(REF, "keyframes", `${ref}.jpg`)));
if (haveRef) {
  const inputs = PAIRS.flatMap(([name, ref]) => ["-i", join(REF, "keyframes", `${ref}.jpg`), "-i", join(fdir, `${name}.png`)]);
  const n = PAIRS.length * 2;
  const per = Array.from({ length: n }, (_, i) => `[${i}:v]scale=640:360,pad=644:364:2:2:color=0x404040[v${i}]`).join(";");
  const layout = Array.from({ length: n }, (_, i) => `${(i % 2) * 644}_${Math.floor(i / 2) * 364}`).join("|");
  sh(FF, ["-y", "-v", "error", ...inputs, "-filter_complex", `${per};${Array.from({ length: n }, (_, i) => `[v${i}]`).join("")}xstack=inputs=${n}:layout=${layout}`, "-q:v", "3", SHEET]);
} else {
  console.log(`no reference keyframes in ${REF}/keyframes: skipped the side-by-side sheet`);
}
if (GX) {
  if (haveRef) copyFileSync(SHEET, join(GX, `${NAME}-side-by-side.jpg`));
  copyFileSync(join(fdir, "5-hold.png"), join(GX, `${NAME}-end-lockup.png`));
}
checks.frames = PAIRS.map(([name, ref, f]) => ({ name, ours: f, reference: ref }));

writeFileSync(join(ROOT, "out", "checks.json"), JSON.stringify(checks, null, 2));
console.log(JSON.stringify(checks, null, 2));
console.log(`wrote ${FINAL}${haveRef ? `\n      ${SHEET}` : ""}`);
process.exit(0);
