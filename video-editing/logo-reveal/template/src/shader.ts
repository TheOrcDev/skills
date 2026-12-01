// One full-screen fragment shader: a raymarched SDF scene of liquid chrome that ends as the
// official Videorc icon tile. Everything is driven by uniforms computed per frame in timeline.ts,
// so every frame is a pure function of the frame number (deterministic for Remotion).

export const VERT = `#version 300 es
in vec2 aPos;
void main() { gl_Position = vec4(aPos, 0.0, 1.0); }
`;

export const MAX_BLOBS = 16;

export const FRAG = `#version 300 es
precision highp float;
out vec4 fragColor;

uniform vec2 uRes;
uniform float uTime;
uniform float uFrame;
uniform vec3 uCamPos;
uniform vec3 uCamTgt;
uniform float uFov;
uniform float uRoll;

uniform float uShell;      // presence of the gyroid mass
uniform float uThick;      // shell half thickness
uniform float uMassR;      // radius of the mass envelope
uniform float uHoles;      // hole threshold of the sheet (higher = more hole)
uniform vec3 uMassC;
uniform vec4 uBlob[${MAX_BLOBS}];
uniform vec4 uTail[${MAX_BLOBS}];   // xyz of the trailing end, w = tail radius (drips / stretch)
uniform float uGyF;        // gyroid frequency (feature size of the mass)
uniform float uRipple;     // fine surface ripples
uniform float uWobble;     // lumpy low-frequency deformation of the blobs
uniform float uK;          // metaball blend radius
uniform float uHint;       // blob 0 briefly becomes a rounded square (foreshadow)

uniform float uTile;       // tile presence 0..1
uniform float uFill;       // tile fill level (tile-local y)
uniform float uRemnant;    // liquid puddles on the face 0..1
uniform float uRelief;     // chrome relief from the official icon 0..1
uniform float uAlbedo;     // official icon colours 0..1
uniform float uEyes;       // eyes lead the colour fade 0..1
uniform float uGloss;      // reflections over the icon colours 0..1
uniform float uSheen;      // sheen sweep position (-1..2), off outside
uniform mat3 uTileRot;     // world -> tile local
uniform vec3 uTilePos;
uniform float uTileScale;

uniform float uEnvRot;
uniform float uKey;        // strength of the relief key light
uniform float uExposure;
uniform float uGrain;
uniform sampler2D uIcon;

const float R2 = 0.435;    // corner radius / half size, measured from the PNG alpha
const float DEPTH = 0.10;  // slab half thickness
const float BEV = 0.035;

float smin(float a, float b, float k) {
  if (k < 1e-4) return min(a, b);
  float h = max(k - abs(a - b), 0.0) / k;
  return min(a, b) - h * h * k * 0.25;
}
float smax(float a, float b, float k) { return -smin(-a, -b, k); }

float hash13(vec3 p) {
  p = fract(p * 0.1031);
  p += dot(p, p.zyx + 31.32);
  return fract((p.x + p.y) * p.z);
}
float vnoise(vec3 p) {
  vec3 i = floor(p), f = fract(p);
  f = f * f * (3.0 - 2.0 * f);
  return mix(
    mix(mix(hash13(i), hash13(i + vec3(1, 0, 0)), f.x), mix(hash13(i + vec3(0, 1, 0)), hash13(i + vec3(1, 1, 0)), f.x), f.y),
    mix(mix(hash13(i + vec3(0, 0, 1)), hash13(i + vec3(1, 0, 1)), f.x), mix(hash13(i + vec3(0, 1, 1)), hash13(i + vec3(1, 1, 1)), f.x), f.y),
    f.z);
}

float sdTile2D(vec2 p) {
  vec2 q = abs(p) - vec2(1.0 - R2);
  return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - R2;
}
float sdTile(vec3 p) {
  float d2 = sdTile2D(p.xy);
  vec2 w = vec2(d2 + BEV, abs(p.z) - DEPTH + BEV);
  return min(max(w.x, w.y), 0.0) + length(max(w, 0.0)) - BEV;
}

vec3 toLocal(vec3 p) { return uTileRot * (p - uTilePos) / uTileScale; }

// The opening mass: a wavy liquid sheet seen up close. Holes are cut where a slow noise drops
// under uHoles, and the sheet thickens along each hole's edge (surface tension rims).
// Raising uHoles in the breakup erodes the sheet into thick islands that become blobs.
float massSDF(vec3 p) {
  if (uShell <= 0.001) return 1e3;
  float t = uTime;
  vec3 pc = p - uMassC;
  vec3 N = normalize(vec3(-0.25, 0.55, 0.8));
  vec3 T = normalize(cross(vec3(0.0, 1.0, 0.0), N));
  vec3 B = cross(N, T);
  vec2 q = vec2(dot(pc, T), dot(pc, B));
  float z = dot(pc, N);
  q += 0.3 * sin(q.yx * 0.9 + vec2(0.0, 1.7) + t * 0.2);
  float h = 0.45 * sin(q.x * 0.6 + t * 0.22) * cos(q.y * 0.5 - t * 0.1) + 0.18 * sin(q.y * 1.3 - t * 0.27 + q.x * 0.4);
  float n = 0.65 * vnoise(vec3(q * 0.55, t * 0.05)) + 0.35 * vnoise(vec3(q * 1.25, 3.0 + t * 0.09));
  float edge = n - uHoles;
  float rim = 0.13 * exp(-pow(edge / 0.06, 2.0));
  float sheet = abs(z - h) - (uThick + rim);
  float d = smax(sheet, -edge * 1.8, 0.16);
  d = smax(d, length(pc) - uMassR, 0.5);
  return d * 0.8 + (1.0 - uShell) * 0.8;
}

float sdRoundBox(vec3 p, vec3 b, float r) {
  vec3 q = abs(p) - b + r;
  return length(max(q, 0.0)) + min(max(q.x, max(q.y, q.z)), 0.0) - r;
}

// iq's round cone between a (radius r1) and b (radius r2)
float sdRoundCone(vec3 p, vec3 a, vec3 b, float r1, float r2) {
  vec3 ba = b - a;
  float l2 = dot(ba, ba);
  if (l2 < 1e-5) return length(p - a) - r1;
  float rr = r1 - r2;
  float a2 = l2 - rr * rr;
  float il2 = 1.0 / l2;
  vec3 pa = p - a;
  float y = dot(pa, ba);
  float z = y - l2;
  vec3 xv = pa * l2 - ba * y;
  float x2 = dot(xv, xv);
  float y2 = y * y * l2;
  float z2 = z * z * l2;
  float k = sign(rr) * rr * rr * x2;
  if (sign(z) * a2 * z2 > k) return sqrt(x2 + z2) * il2 - r2;
  if (sign(y) * a2 * y2 < k) return sqrt(x2 + y2) * il2 - r1;
  return (sqrt(x2 * a2 * il2) + y * rr) * il2 - r1;
}

float blobsSDF(vec3 p) {
  float d = 1e3;
  for (int i = 0; i < ${MAX_BLOBS}; i++) {
    vec4 b = uBlob[i];
    if (b.w <= 0.001) continue;
    vec3 q = p - b.xyz;
    vec4 tl = uTail[i];
    float s = sdRoundCone(p, b.xyz, tl.xyz, b.w, max(tl.w, 0.005));
    if (i == 0 && uHint > 0.001) {
      // foreshadow: the lead blob flattens into a soft rounded-square slab, then melts back
      float box = sdRoundBox(q, vec3(b.w * 1.05, b.w * 1.05, b.w * 0.28), b.w * 0.45);
      s = mix(s, box, uHint);
    }
    d = smin(d, s, uK);
  }
  if (d < 0.5 && uWobble > 0.0) d += uWobble * (vnoise(p * 1.7 + vec3(0.0, uTime * 0.4, 0.0)) - 0.5);
  return d;
}

float tileSDF(vec3 lp) {
  if (uTile <= 0.001) return 1e3;
  float d = sdTile(lp);
  float lvl = uFill + 0.05 * sin(lp.x * 5.0 + uTime * 2.3) + 0.035 * sin(lp.x * 11.0 - uTime * 3.1);
  d = smax(d, lp.y - lvl, 0.06);
  d += (1.0 - uTile) * 0.5;
  return d;
}

float remnantSDF(vec3 lp) {
  if (uRemnant <= 0.001) return 1e3;
  float n = vnoise(vec3(lp.xy * 2.1, uTime * 0.18)) * 0.62 + vnoise(vec3(lp.xy * 5.3, 4.0 + uTime * 0.23)) * 0.38;
  float h = (n - (1.0 - uRemnant)) * 0.45;
  float d = (lp.z - DEPTH) - h;
  d = max(d, sdTile2D(lp.xy) + 0.02);
  d = max(d, -lp.z);
  return d * 0.6;
}

// returns distance; mat = 1 where the tile surface wins, 0 where liquid wins
float mapM(vec3 p, out float mat) {
  vec3 lp = toLocal(p);
  float dt = tileSDF(lp) * uTileScale;
  float dr = remnantSDF(lp) * uTileScale;
  float dl = smin(massSDF(p), blobsSDF(p), uK);
  if (dl < 0.3) dl += uRipple * (vnoise(p * 3.1 + vec3(0.0, uTime * 0.35, 0.0)) - 0.5);
  dl = smin(dl, dr, 0.04 * uTileScale);
  mat = smoothstep(-0.012, 0.012, dl - dt);
  return smin(dl, dt, 0.10 * uTileScale);
}
float map(vec3 p) { float m; return mapM(p, m); }

vec3 calcNormal(vec3 p, float e) {
  vec2 k = vec2(1.0, -1.0);
  return normalize(k.xyy * map(p + k.xyy * e) + k.yyx * map(p + k.yyx * e) + k.yxy * map(p + k.yxy * e) + k.xxx * map(p + k.xxx * e));
}

// Studio environment: black room, an overhead softbox, two strip lights and a dim front card.
vec3 env(vec3 r) {
  float c = cos(uEnvRot), s = sin(uEnvRot);
  r = vec3(c * r.x + s * r.z, r.y, -s * r.x + c * r.z);
  float a = atan(r.x, r.z);
  float col = 0.0;
  // overhead softbox (soft-edged rectangle)
  col += 2.0 * smoothstep(0.70, 0.80, r.y) * smoothstep(0.55, 0.40, abs(r.x)) * smoothstep(0.75, 0.55, abs(r.z + 0.15));
  // tall strip lights around the set
  col += 2.6 * smoothstep(0.07, 0.0, abs(a - 1.05)) * smoothstep(-0.55, -0.2, r.y) * smoothstep(0.75, 0.5, r.y);
  col += 1.8 * smoothstep(0.05, 0.0, abs(a + 2.2)) * smoothstep(-0.6, -0.2, r.y) * smoothstep(0.8, 0.5, r.y);
  col += 1.4 * smoothstep(0.045, 0.0, abs(a + 0.62)) * smoothstep(-0.2, 0.15, r.y) * smoothstep(0.6, 0.4, r.y);
  col += 1.2 * smoothstep(0.05, 0.0, abs(a - 2.5)) * smoothstep(-0.3, 0.1, r.y) * smoothstep(0.7, 0.45, r.y);
  // dim front card behind the camera, with a soft vertical gradient (gives flat faces their grey)
  col += 0.42 * smoothstep(0.55, 0.95, r.z) * smoothstep(-0.5, 0.25, r.y) * smoothstep(0.75, 0.35, r.y);
  // two narrow verticals near the camera axis: they draw the relief of the icon when face-on
  col += 1.1 * smoothstep(0.03, 0.0, abs(a - 0.32)) * smoothstep(-0.5, -0.1, r.y) * smoothstep(0.6, 0.3, r.y);
  col += 0.8 * smoothstep(0.025, 0.0, abs(a + 0.27)) * smoothstep(-0.4, -0.1, r.y) * smoothstep(0.5, 0.3, r.y);
  // soft key near the camera axis, upper left: the light that reads the icon relief when face-on
  vec3 L = normalize(vec3(-0.42, 0.38, 0.82));
  col += uKey * 1.3 * exp(-dot(r - L, r - L) / 0.12);
  col += 0.025 * smoothstep(-0.2, -0.8, r.y);
  col += 0.10 * smoothstep(-0.3, 0.9, r.y) * (0.6 + 0.4 * sin(a * 3.0 + 1.0));
  return vec3(col);
}

vec3 tonemap(vec3 x) { return 1.0 - exp(-x * 1.15); }

float lum(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }

vec2 iconUV(vec3 lp) { return vec2(0.4995 + lp.x * (409.0 / 1024.0), 0.4985 - lp.y * (411.0 / 1024.0)); }

// Reflection bounce: liquid reflects itself, so holes and folds read dark like real chrome.
vec3 reflectTrace(vec3 ro, vec3 rd) {
  float t = 0.02;
  for (int i = 0; i < 44; i++) {
    float d = map(ro + rd * t);
    if (d < 0.002 * t) {
      vec3 p = ro + rd * t;
      vec3 n = calcNormal(p, 0.004);
      float ndv = clamp(dot(n, -rd), 0.0, 1.0);
      return env(reflect(rd, n)) * (0.35 + 0.4 * pow(1.0 - ndv, 4.0));
    }
    t += d * 0.85;
    if (t > 7.0) break;
  }
  return env(rd);
}

void main() {
  vec2 frag = gl_FragCoord.xy;
  vec2 uv = (frag - 0.5 * uRes) / uRes.y;
  float cr = cos(uRoll), sr = sin(uRoll);
  uv = mat2(cr, -sr, sr, cr) * uv;

  vec3 ro = uCamPos;
  vec3 fw = normalize(uCamTgt - ro);
  vec3 rt = normalize(cross(fw, vec3(0.0, 1.0, 0.0)));
  vec3 up = cross(rt, fw);
  float f = 0.5 / tan(uFov * 0.5);
  vec3 rd = normalize(uv.x * rt + uv.y * up + f * fw);

  float t = 0.0;
  bool hit = false;
  for (int i = 0; i < 150; i++) {
    float d = map(ro + rd * t);
    if (d < 0.0007 * t + 0.0004) { hit = true; break; }
    t += d * 0.72;
    if (t > 40.0) break;
  }

  vec3 col = vec3(0.0);
  if (hit) {
    vec3 p = ro + rd * t;
    float mat;
    mapM(p, mat);
    vec3 n = calcNormal(p, 0.0015 + 0.0004 * t);
    vec3 lp = toLocal(p);
    vec3 nl = uTileRot * n; // normal in tile space

    // front face of the tile: relief from the official icon's luminance (bump only, no new shape)
    float front = mat * smoothstep(0.85, 0.97, nl.z) * step(0.0, lp.z);
    vec2 tuv = iconUV(lp);
    vec4 tex = texture(uIcon, tuv);
    if (front > 0.0 && uRelief > 0.0) {
      float e = 5.0 / 1024.0;
      float lod = 2.4;
      float hx = lum(textureLod(uIcon, tuv + vec2(e, 0.0), lod).rgb) - lum(textureLod(uIcon, tuv - vec2(e, 0.0), lod).rgb);
      float hy = lum(textureLod(uIcon, tuv - vec2(0.0, e), lod).rgb) - lum(textureLod(uIcon, tuv + vec2(0.0, e), lod).rgb);
      vec3 bl = normalize(vec3(-hx * 2.3 * uRelief, -hy * 2.3 * uRelief, 1.0));
      vec3 bw = transpose(uTileRot) * bl;
      n = normalize(mix(n, bw, front));
    }

    float ndv = clamp(dot(n, -rd), 0.0, 1.0);
    vec3 r = reflect(rd, n);
    vec3 refl = reflectTrace(p + n * 0.01, r);
    float F = 0.58 + 0.42 * pow(1.0 - ndv, 5.0);
    float ao = clamp(map(p + n * 0.14) / 0.14, 0.0, 1.0) * 0.55 + 0.45;
    vec3 chrome = refl * F * ao;
    // the tile body reads darker and more precise than the liquid (like a solid, polished slab)
    chrome *= mix(1.0, mix(0.55, 1.0, front), mat);
    vec3 c = tonemap(chrome * uExposure);

    // official icon colours on the front face
    float redMask = smoothstep(0.12, 0.35, tex.r - max(tex.g, tex.b));
    float a = clamp(uAlbedo + uEyes * redMask, 0.0, 1.0) * front;
    vec3 iconCol = tex.rgb;
    vec3 gloss = tonemap(refl * F * 0.5 * uExposure) * uGloss;
    // sheen: a soft diagonal band sweeping across the face once
    float band = exp(-pow((lp.x * 0.7 + lp.y * 0.7 - uSheen) / 0.22, 2.0)) * 0.22 * step(-1.5, uSheen);
    vec3 faceCol = iconCol + gloss * (1.0 - lum(iconCol)) + band * (1.0 - iconCol);
    c = mix(c, faceCol, a);

    float l = lum(c);
    float g = hash13(vec3(frag, uFrame)) - 0.5;
    c += g * uGrain * smoothstep(0.0, 0.25, l) * (1.0 - a);
    col = c;
  }
  // red glow around the eyes once they ignite (only where the icon's own red is)
  if (uEyes > 0.0 || uAlbedo > 0.0) {
    // project nothing new: sample the icon's blurred red at this pixel's tile-plane position
    vec3 pn = uTilePos;
    vec3 nn = transpose(uTileRot) * vec3(0.0, 0.0, 1.0);
    float den = dot(rd, nn);
    if (abs(den) > 1e-4) {
      float tt = dot(pn + nn * DEPTH * uTileScale - ro, nn) / den;
      vec3 lp2 = toLocal(ro + rd * tt);
      vec2 guv = iconUV(lp2);
      if (guv.x > 0.0 && guv.x < 1.0 && guv.y > 0.0 && guv.y < 1.0) {
        vec3 bl = textureLod(uIcon, guv, 5.5).rgb;
        float red = max(bl.r - max(bl.g, bl.b), 0.0);
        col += vec3(1.0, 0.12, 0.08) * red * 0.55 * max(uEyes, 0.0) * (1.0 - uAlbedo * 0.85);
      }
    }
  }
  fragColor = vec4(clamp(col, 0.0, 1.0), 1.0);
}
`;
