// Stage cues for the ident, taken from the reference's structure (not its clock):
//   1 explore   liquid chrome extreme close-up, slow travel across holes and ridges
//   2 breakup   the mass erodes into heavy blobs and droplets, bridges stretch and snap,
//               one blob briefly flattens into a rounded square (foreshadow), camera eases back
//   3 gather    the liquid pours into the tile slab (fills from the bottom), puddles on the face
//   4 resolve   puddles drain, chrome relief of the official icon, eyes ignite, colours arrive
//   5 lockup    the 3D tile shrinks, hands off to the flat official PNG, "Videorc" arrives, hold
import { MAX_BLOBS } from "./shader";

export const FPS = 30;
export const W = 1920;
export const H = 1080;

export const S = {
  explore: 0,
  breakup: 165,
  gather: 330,
  resolve: 420,
  lock: 525,
  handoff: 578, // 2D icon takes over (crossfade HANDOFF_LEN frames)
  word: 584,
  end: 720,
};
export const HANDOFF_LEN = 6;
export const TOTAL = S.end;

// final camera for the resolve and lockup (tile faces the camera)
export const CAM_D = 7.2;
export const FOV = (30 * Math.PI) / 180;
export const DEPTH = 0.1;
export const TILE_HALF_FINAL_PX = 68; // half height of the tile on screen when the 3D hands off

export const clamp01 = (x: number) => Math.min(1, Math.max(0, x));
export const easeInOut = (x: number) => {
  const t = clamp01(x);
  return t < 0.5 ? 4 * t * t * t : 1 - Math.pow(-2 * t + 2, 3) / 2;
};
export const easeOut = (x: number) => 1 - Math.pow(1 - clamp01(x), 3);
export const easeIn = (x: number) => Math.pow(clamp01(x), 2.2);
export const smooth = (x: number) => {
  const t = clamp01(x);
  return t * t * (3 - 2 * t);
};
/** 0..1 between frames a and b with an easing */
export const ramp = (f: number, a: number, b: number, e: (x: number) => number = smooth) => e((f - a) / (b - a));
const lerp = (a: number, b: number, t: number) => a + (b - a) * t;
type V3 = [number, number, number];
const lerp3 = (a: V3, b: V3, t: number): V3 => [lerp(a[0], b[0], t), lerp(a[1], b[1], t), lerp(a[2], b[2], t)];

// Catmull-Rom through camera keys, with a global ease so the move never stops dead between keys
type Key = { f: number; pos: V3; tgt: V3; fov: number; roll: number };
const CAM: Key[] = [
  { f: 0, pos: [3.0, 1.85, 3.55], tgt: [0.6, 0.3, 0.4], fov: 38, roll: 0.06 },
  { f: 85, pos: [0.9, 1.6, 4.55], tgt: [0.0, 0.2, 0.3], fov: 38, roll: 0.02 },
  { f: 165, pos: [-1.9, 0.85, 4.4], tgt: [-0.4, 0.0, 0.2], fov: 38, roll: -0.04 },
  { f: 250, pos: [-1.0, 0.9, 6.4], tgt: [-0.1, 0.0, 0.0], fov: 36, roll: -0.03 },
  { f: 330, pos: [0.7, 0.55, 7.8], tgt: [0.0, 0.0, 0.0], fov: 33, roll: 0.0 },
  { f: 420, pos: [0.25, 0.18, 7.35], tgt: [0.0, 0.0, 0.0], fov: 31, roll: 0.0 },
  { f: 485, pos: [0, 0, CAM_D], tgt: [0, 0, 0], fov: 30, roll: 0 },
  { f: 720, pos: [0, 0, CAM_D], tgt: [0, 0, 0], fov: 30, roll: 0 },
];
const cr = (p0: number, p1: number, p2: number, p3: number, t: number) =>
  0.5 * (2 * p1 + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (-p0 + 3 * p1 - 3 * p2 + p3) * t * t * t);
export function camera(f: number) {
  let i = 0;
  while (i < CAM.length - 2 && f >= CAM[i + 1].f) i++;
  const k0 = CAM[Math.max(0, i - 1)], k1 = CAM[i], k2 = CAM[i + 1], k3 = CAM[Math.min(CAM.length - 1, i + 2)];
  // the last two keys are a hold: ease into it
  let t = clamp01((f - k1.f) / (k2.f - k1.f));
  if (i >= CAM.length - 3) t = smooth(t);
  const c3 = (sel: (k: Key) => V3): V3 => [0, 1, 2].map((j) => cr(sel(k0)[j], sel(k1)[j], sel(k2)[j], sel(k3)[j], t)) as V3;
  const c1 = (sel: (k: Key) => number) => cr(sel(k0), sel(k1), sel(k2), sel(k3), t);
  return { pos: c3((k) => k.pos), tgt: c3((k) => k.tgt), fov: (c1((k) => k.fov) * Math.PI) / 180, roll: c1((k) => k.roll) };
}

// deterministic random
const rnd = (i: number, s: number) => {
  const x = Math.sin(i * 127.1 + s * 311.7) * 43758.5453;
  return x - Math.floor(x);
};

function rotMat(rx: number, ry: number, rz: number) {
  // world -> local = inverse of R = Rz*Ry*Rx  (R^T)
  const cx = Math.cos(rx), sx = Math.sin(rx), cy = Math.cos(ry), sy = Math.sin(ry), cz = Math.cos(rz), sz = Math.sin(rz);
  // R = Rz * Ry * Rx (column-major math, rows below)
  const R = [
    [cz * cy, cz * sy * sx - sz * cx, cz * sy * cx + sz * sx],
    [sz * cy, sz * sy * sx + cz * cx, sz * sy * cx - cz * sx],
    [-sy, cy * sx, cy * cx],
  ];
  // GLSL mat3 is column-major; uTileRot must be R^T, whose columns are R's rows.
  return [...R[0], ...R[1], ...R[2]];
}

/** tile scale for the lockup so that the tile's half height is `px` screen pixels */
export function scaleForHalfPx(px: number) {
  const tan = Math.tan(FOV / 2);
  const k = (px * tan) / (H / 2);
  return (k * CAM_D) / (1 + k * DEPTH);
}
export function halfPxForScale(s: number) {
  return (s / ((CAM_D - s * DEPTH) * Math.tan(FOV / 2))) * (H / 2);
}

function blobAt(i: number, f: number) {
  const time = f / FPS;
  const born = ramp(f, S.breakup + 25, S.breakup + 95);
  const out = ramp(f, S.breakup + 10, S.gather + 10, easeOut);
  const big = i < 7;
  const r0 = big ? 0.4 + rnd(i, 1) * 0.36 : 0.07 + rnd(i, 2) * 0.13;
  const th = rnd(i, 3) * Math.PI * 2;
  const ph = (rnd(i, 4) - 0.5) * 1.6;
  const dir: V3 = [Math.cos(th) * Math.cos(ph), Math.sin(ph) * 0.8, Math.sin(th) * Math.cos(ph) * 0.6];
  const spread = big ? 1.2 + rnd(i, 5) * 1.3 : 2.0 + rnd(i, 6) * 1.6;
  const start: V3 = [(rnd(i, 7) - 0.5) * 1.6, (rnd(i, 8) - 0.5) * 1.2, (rnd(i, 9) - 0.5) * 1.0];
  const sw = 0.35 + rnd(i, 10) * 0.3;
  const scatter: V3 = [
    start[0] + dir[0] * spread * out + Math.sin(time * (0.5 + rnd(i, 11) * 0.5) + i) * sw * out,
    start[1] + dir[1] * spread * out + Math.cos(time * (0.4 + rnd(i, 12) * 0.5) + i * 2) * sw * out - 0.3 * out * out,
    start[2] + dir[2] * spread * out + Math.sin(time * 0.3 + i * 3) * 0.2 * out,
  ];
  // gather target: onto the face of the tile (staggered, the droplets first)
  const tgt: V3 = [(rnd(i, 13) - 0.5) * 1.5, (rnd(i, 14) - 0.5) * 1.5 - 0.2, 0.12];
  const g0 = S.gather - 25 + (big ? 10 + rnd(i, 15) * 30 : rnd(i, 16) * 25);
  const g = ramp(f, g0, g0 + 50, easeInOut);
  const pos = lerp3(scatter, tgt, g);
  const rad = r0 * born * (1 - ramp(f, g0 + 25, g0 + 70, easeIn)) * (i === 0 ? 1.25 : 1);
  return { pos, rad };
}

export function uniforms(f: number) {
  const time = f / FPS;
  const cam = camera(f);

  // 1-2: the gyroid mass, then its erosion into blobs
  const erode = ramp(f, S.breakup - 10, S.breakup + 120, easeInOut);
  const shell = 1 - ramp(f, S.breakup + 120, S.breakup + 160);
  const thick = lerp(0.1, 0.24, erode);
  const massR = lerp(4.0, 1.8, erode);
  const holes = lerp(0.31, 0.8, erode);
  const ripple = lerp(0.04, 0.0, ramp(f, S.gather, S.resolve));
  const wobble = lerp(0.22, 0.0, ramp(f, S.gather - 10, S.gather + 60));

  // blobs: born inside the mass, thrown out on slow curved paths, then pulled to the tile.
  // Each blob is a round cone from where it is now to where it was LAG frames ago: drips and stretch.
  const blobs: number[] = [];
  const tails: number[] = [];
  const LAG = 11;
  for (let i = 0; i < MAX_BLOBS; i++) {
    const now = blobAt(i, f);
    const was = blobAt(i, f - LAG);
    blobs.push(...now.pos, now.rad);
    tails.push(...was.pos, now.rad * 0.45);
  }
  const hint = ramp(f, 222, 248) * (1 - ramp(f, 262, 290));
  const K = lerp(0.85, 0.32, ramp(f, S.gather - 20, S.gather + 40));

  // 3: the tile fills from the bottom, tilted, then turns to face the camera
  const tile = ramp(f, S.gather - 35, S.gather + 15);
  const fill = lerp(-1.35, 1.3, ramp(f, S.gather - 30, S.gather + 75, easeInOut));
  const turn = ramp(f, S.gather + 20, S.resolve + 70, easeInOut);
  const rx = lerp(-0.42, 0, turn), ry = lerp(0.62, 0, turn), rz = lerp(-0.12, 0, turn);
  const remnant = ramp(f, S.gather + 5, S.gather + 45) * (1 - ramp(f, S.resolve - 25, S.resolve + 25, easeInOut));

  // 4: relief, eyes, colours, one sheen sweep
  const relief = ramp(f, S.resolve - 25, S.resolve + 10);
  const eyes = ramp(f, S.resolve + 35, S.resolve + 55) * (1 - ramp(f, S.lock + 20, S.handoff));
  const albedo = ramp(f, S.resolve + 50, S.resolve + 92, easeInOut);
  const gloss = 0.6 * (1 - ramp(f, S.lock - 5, S.lock + 35));
  const sheen = f >= S.resolve + 80 && f <= S.resolve + 115 ? lerp(-1.7, 1.9, ramp(f, S.resolve + 80, S.resolve + 115, easeInOut)) : -9;

  // 5: the tile shrinks to its lockup size, facing the camera
  const sEnd = scaleForHalfPx(TILE_HALF_FINAL_PX);
  const shrink = ramp(f, S.lock, S.handoff, easeInOut);
  const tileScale = lerp(1, sEnd, shrink);

  // the studio turns slowly (0.1 rad/s); from the resolve it settles to 0, the orientation where the
  // front card and the key light face the tile, so the key sweeps across the relief once and stops
  const tA = (S.resolve - 20) / FPS;
  const envRot = time < tA ? -0.65 - 0.1 * (tA - time) : lerp(-0.65, 0, ramp(f, S.resolve - 20, S.resolve + 60, easeInOut));
  return {
    uTime: time,
    uFrame: f,
    uCamPos: cam.pos,
    uCamTgt: cam.tgt,
    uFov: cam.fov,
    uRoll: cam.roll,
    uShell: shell,
    uThick: thick,
    uMassR: massR,
    uHoles: holes,
    uMassC: [0, 0, 0] as V3,
    uBlob: blobs,
    uTail: tails,
    uGyF: 2.6,
    uRipple: ripple,
    uWobble: wobble,
    uK: K,
    uHint: hint,
    uTile: tile,
    uFill: fill,
    uRemnant: remnant,
    uRelief: relief,
    uAlbedo: albedo,
    uEyes: eyes,
    uGloss: gloss,
    uSheen: sheen,
    uTileRot: rotMat(rx, ry, rz),
    uTilePos: [0, 0, 0] as V3,
    uTileScale: tileScale,
    uEnvRot: envRot,
    uExposure: 1.45,
    uKey: ramp(f, S.gather + 30, S.resolve) * (1 - 0.6 * ramp(f, S.resolve + 60, S.lock)),
    uGrain: 0.035,
  };
}
export type Uniforms = ReturnType<typeof uniforms>;
