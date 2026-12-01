// Synthesised soundtrack, cued to the same stage frames as src/timeline.ts (keep S in sync).
//   node scripts/sound.mjs  ->  work/score.wav (designed bed), work/sfx.wav (accents), work/sound.wav (mix)
// Structure follows the reference: a designed bed through the liquid, a resolve hit, then it
// decays away and the lockup holds in silence. SFX (droplet bloops, the eye tone) sit at SFX_GAIN.
import { mkdirSync, writeFileSync } from "node:fs";
import { join } from "node:path";

const ROOT = join(import.meta.dirname, "..");
const SR = 48000;
const FPS = 30;
const S = { explore: 0, breakup: 165, gather: 330, resolve: 420, lock: 525, handoff: 578, word: 584, end: 720 };
const SFX_GAIN = 0.25; // house rule: effects at 20-30% under the designed sound
const N = Math.round((S.end / FPS) * SR);
const fr = (f) => f / FPS; // frame -> seconds

let seed = 7;
const rand = () => ((seed = (seed * 1664525 + 1013904223) >>> 0) / 4294967296);
const clamp01 = (x) => Math.min(1, Math.max(0, x));
const smooth = (x) => { const t = clamp01(x); return t * t * (3 - 2 * t); };
const ramp = (t, a, b) => smooth((t - a) / (b - a));

const score = [new Float32Array(N), new Float32Array(N)];
const sfx = [new Float32Array(N), new Float32Array(N)];

// ---- bed: low fifth drone + dark air, brightening through the breakup, decaying before the lockup
{
  const lp = [0, 0], lp2 = [0, 0];
  let ph1 = 0, ph2 = 0, ph3 = 0;
  for (let i = 0; i < N; i++) {
    const t = i / SR;
    const env = ramp(t, 0, 0.6) * (1 - ramp(t, fr(S.lock), fr(S.word + 20)));
    const bright = 0.15 + 0.6 * ramp(t, fr(S.breakup - 20), fr(S.breakup + 90)) - 0.4 * ramp(t, fr(S.resolve), fr(S.lock));
    ph1 += (2 * Math.PI * (49 + 0.3 * Math.sin(t * 0.7))) / SR;
    ph2 += (2 * Math.PI * 73.6) / SR;
    ph3 += (2 * Math.PI * 98.2) / SR;
    const drone = 0.5 * Math.sin(ph1) + 0.28 * Math.sin(ph2) * (0.7 + 0.3 * Math.sin(t * 0.43)) + 0.1 * Math.sin(ph3) * bright;
    const fc = 180 + 900 * bright + 120 * Math.sin(t * 0.9);
    const a = 1 - Math.exp((-2 * Math.PI * fc) / SR);
    for (let c = 0; c < 2; c++) {
      const n = rand() * 2 - 1;
      lp[c] += a * (n - lp[c]);
      lp2[c] += a * (lp[c] - lp2[c]);
      score[c][i] += env * (0.22 * drone + 0.9 * lp2[c] * (0.5 + bright));
    }
  }
}

// ---- riser through the gather: band-passed noise sweeping up into the resolve
{
  const st = [{ lo: 0, bp: 0 }, { lo: 0, bp: 0 }];
  for (let i = 0; i < N; i++) {
    const t = i / SR;
    const a = ramp(t, fr(S.gather - 30), fr(S.resolve - 4)) * (1 - ramp(t, fr(S.resolve - 4), fr(S.resolve + 6)));
    if (a <= 0) continue;
    const fc = 300 + 2600 * Math.pow(ramp(t, fr(S.gather - 30), fr(S.resolve)), 2);
    const f = 2 * Math.sin((Math.PI * fc) / SR), q = 0.35;
    for (let c = 0; c < 2; c++) {
      const n = rand() * 2 - 1;
      const s = st[c];
      s.lo += f * s.bp;
      const hi = n - s.lo - q * s.bp;
      s.bp += f * hi;
      score[c][i] += a * a * 0.5 * s.bp;
    }
  }
}

// ---- resolve hit (relief appears): low thump + inharmonic chrome ring
function addHit(t0) {
  const i0 = Math.round(t0 * SR);
  let ph = 0;
  for (let i = i0; i < Math.min(N, i0 + SR * 4); i++) {
    const t = (i - i0) / SR;
    const f = 48 + 50 * Math.exp(-t * 18);
    ph += (2 * Math.PI * f) / SR;
    const thump = Math.sin(ph) * Math.exp(-t * 2.6) * Math.min(1, t * 400);
    const ring = [1, 2.76, 5.4, 8.93].reduce((acc, m, k) => acc + Math.sin(2 * Math.PI * 392 * m * t + k) * Math.exp(-t * (1.6 + k * 0.9)) / (k + 1.5), 0) * Math.min(1, t * 60);
    score[0][i] += 0.55 * thump + 0.12 * ring;
    score[1][i] += 0.55 * thump + 0.12 * ring * 0.9;
  }
}
addHit(fr(S.resolve - 4));

// ---- SFX: droplet bloops during the breakup and gather (pitch-gliding sine blips)
function bloop(t0, f0, f1, dur, pan, amp) {
  const i0 = Math.round(t0 * SR);
  let ph = 0;
  for (let i = i0; i < Math.min(N, i0 + Math.round(dur * SR)); i++) {
    const t = (i - i0) / SR;
    const x = t / dur;
    const f = f0 * Math.pow(f1 / f0, x);
    ph += (2 * Math.PI * f) / SR;
    const e = Math.sin(Math.PI * Math.min(1, x * 1.2)) ** 2;
    const v = Math.sin(ph) * e * amp;
    sfx[0][i] += v * (1 - pan);
    sfx[1][i] += v * pan;
  }
}
for (let t = fr(S.breakup + 15); t < fr(S.resolve - 10); ) {
  const up = rand() < 0.6;
  const f0 = 260 + rand() * 500;
  bloop(t, f0, up ? f0 * (1.6 + rand()) : f0 * 0.55, 0.05 + rand() * 0.09, 0.25 + rand() * 0.5, 0.5 + rand() * 0.5);
  t += 0.18 + rand() * 0.45;
}
// ---- SFX: the eyes ignite (soft two-tone swell)
{
  const t0 = fr(S.resolve + 35);
  const i0 = Math.round(t0 * SR);
  for (let i = i0; i < Math.min(N, i0 + SR * 2.5); i++) {
    const t = (i - i0) / SR;
    const e = Math.min(1, t / 0.25) * Math.exp(-t * 1.6);
    const v = (Math.sin(2 * Math.PI * 784 * t) + 0.6 * Math.sin(2 * Math.PI * 1176 * t + 0.5)) * e * 0.5;
    sfx[0][i] += v;
    sfx[1][i] += v;
  }
}

// ---- normalise the score to a fixed peak, place SFX at SFX_GAIN of that scale, write stems + mix
const peak = (b) => { let m = 0; for (const ch of b) for (const v of ch) m = Math.max(m, Math.abs(v)); return m; };
const ps = peak(score), px = peak(sfx);
const gs = 0.5 / ps, gx = (0.5 * SFX_GAIN) / px;
const mix = [new Float32Array(N), new Float32Array(N)];
for (let c = 0; c < 2; c++) for (let i = 0; i < N; i++) {
  score[c][i] *= gs;
  sfx[c][i] *= gx;
  mix[c][i] = score[c][i] + sfx[c][i];
}

function wav(path, chans) {
  const n = chans[0].length, bytes = n * 2 * 4;
  const b = Buffer.alloc(44 + bytes);
  b.write("RIFF", 0); b.writeUInt32LE(36 + bytes, 4); b.write("WAVE", 8);
  b.write("fmt ", 12); b.writeUInt32LE(16, 16); b.writeUInt16LE(3, 20); b.writeUInt16LE(2, 22);
  b.writeUInt32LE(SR, 24); b.writeUInt32LE(SR * 8, 28); b.writeUInt16LE(8, 32); b.writeUInt16LE(32, 34);
  b.write("data", 36); b.writeUInt32LE(bytes, 40);
  for (let i = 0; i < n; i++) { b.writeFloatLE(chans[0][i], 44 + i * 8); b.writeFloatLE(chans[1][i], 48 + i * 8); }
  writeFileSync(path, b);
}
mkdirSync(join(ROOT, "work"), { recursive: true });
wav(join(ROOT, "work", "score.wav"), score);
wav(join(ROOT, "work", "sfx.wav"), sfx);
wav(join(ROOT, "work", "sound.wav"), mix);
console.log("wrote work/score.wav work/sfx.wav work/sound.wav", { seconds: N / SR, SFX_GAIN });
