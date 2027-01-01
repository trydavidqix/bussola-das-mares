// Portado de Shadeland, Copyright (c) 2026 Shikhar, licenca MIT
shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#include "res://world/painted/valley/valley.gdshaderinc"
varying vec3 vWorld;
uniform float noite = 0.0;
uniform sampler2D uRoadTex : filter_linear, repeat_disable;


vec3 meadowForm(vec2 p, out float bend) {
  const float R = 7.0;
  float h = textureLod(uHeightTex, worldUV(p), 0.0).r, sum = 0.0;
  vec2 grad = vec2(0.0);
  for (int i = 0; i < 10; i++) {
    float a = float(i) * TAU / 10.0;
    vec2 d = vec2(cos(a), sin(a));
    float rise = textureLod(uHeightTex, worldUV(p + d * R), 0.0).r - h;
    sum += clamp(rise, -0.5 * R, 0.5 * R);
    grad += d * rise * smoothstep(1.25 * R, 0.85 * R, abs(rise));
  }
  grad *= 0.2 / R;
  bend = -0.4 * sum / (R * R);
  return normalize(vec3(-grad.x, 1.0, -grad.y));
}

vec4 meadowNoise(vec2 p, float metres, float px) { return textureLod(uNoiseTex, p / metres, max(log2(px * 512.0 / metres), 0.0)); }
// Dabs laid along a direction (radians), rounded to sixteenths of a turn; neighbouring turns meet in a dry-brush border.
vec4 dabsAlong(vec2 p, float angle, vec2 metres, float px) {
  float a = angle / (PI / 8.0) + 16.0, k = floor(a), lod = max(log2(px * 1024.0 / min(metres.x, metres.y)), 0.0);
  float k0 = mod(k, 8.0), k1 = mod(k + 1.0, 8.0);
  vec4 u = textureLod(uDabTex, rot2(k0 * PI / 8.0) * p / metres + k0 * 0.37, lod), v = textureLod(uDabTex, rot2(k1 * PI / 8.0) * p / metres + k1 * 0.37, lod);
  return mix(u, v, smoothstep(0.36, 0.64, a - k + (u.b - v.b) * 0.2));
}
// Border of a wash: crisp in some places, bled out in others.
float washAt(float v, float edge, float bleed) { float w = mix(0.018, 0.11, bleed); return smoothstep(edge - w, edge + w, v); }

// n and bend come from meadowForm; px: metres per pixel, patterns smaller than that are left out. a = bare earth 0..1.0
vec4 meadowPaint(vec2 p, vec3 n, float bend, float px) {
  vec4 big = meadowNoise(p, 90.0, px), mid = meadowNoise(p, 37.0, px);
  // Washes sweep slantwise down the slope; on level ground they wander.
  vec2 fall = n.xz + (big.rg - 0.5) * 0.25;
  // The wobble keeps the seams between two brush directions ragged.
  float lay = atan(fall.y, fall.x) + 1.0 + (meadowNoise(p, 29.0, px).r - 0.5) * 0.6;
  vec4 coat = dabsAlong(p, lay, vec2(74.0, 56.0), px), dab = dabsAlong(p, lay, vec2(21.0, 16.0), px);
  float bleed = smoothstep(0.42, 0.60, mid.g), rough = (dab.r - 0.5) * 0.05 + (dab.a - 0.5) * 0.03;

  // The painter's key light stands a little further to the left than the sun, so that hills show both their sides.
  float face = dot(n, normalize(vec3(-0.62, 0.80, -0.16))) - 0.78;
  float t = face + (big.g - 0.5) * 0.16 + (coat.g - 0.5) * 0.07 + rough;

  // Sunlit: pale straw where the slope meets the light, fresh green on the flat, sage where it turns away.
  vec3 c = mix(vec3(0.585, 0.675, 0.425), vec3(0.700, 0.745, 0.425), washAt(t, -0.045, bleed));
  c = mix(c, vec3(0.800, 0.785, 0.455), washAt(t, 0.035, 1.0 - bleed));
  c = mix(c, vec3(0.860, 0.815, 0.510), washAt(t, 0.115, bleed));
  // Overlapping transparent washes: small shifts of hue, never of plane.
  c = mix(c, c * vec3(0.90, 0.955, 0.86), washAt(coat.r, 0.57, bleed));
  c = mix(c, c * vec3(1.055, 1.03, 1.02) + 0.012, washAt(1.0 - coat.r, 0.60, 1.0 - bleed));
  c = mix(c, c * vec3(0.93, 0.97, 0.95), washAt(dab.g, 0.64, 0.2));
  c = mix(c, vec3(0.545, 0.650, 0.400), 0.55 * washAt(-bend + (dab.g - 0.5) * 0.05, 0.030, bleed));

  // One connected shade with a crisp painted border and a rim of light along it.
  float turn = t + 0.125, shade = 1.0 - washAt(turn, 0.0, bleed * 0.3);
  c = mix(c, vec3(0.865, 0.855, 0.570), 0.55 * smoothstep(0.055, 0.012, turn) * smoothstep(0.0, 0.05, bend));
  vec3 cool = mix(vec3(0.385, 0.540, 0.475), vec3(0.500, 0.635, 0.490), washAt(turn + (coat.r - 0.5) * 0.16, -0.055, bleed));
  cool = mix(cool, vec3(0.455, 0.600, 0.490), 0.75 * washAt(coat.g + rough, 0.60, 1.0 - bleed));
  cool = mix(cool, vec3(0.352, 0.505, 0.455), 0.6 * washAt(1.0 - coat.g + rough, 0.66, bleed));
  cool = mix(cool, vec3(0.530, 0.655, 0.505), 0.5 * washAt(dab.g + (coat.r - 0.5) * 0.4, 0.70, 0.15));
  c = mix(c, cool, shade);

  // Bare earth: a few long scars on crests and brinks, and a worn path.
  vec4 zone = textureLod(uRoadTex,worldUV(p),0.0);
  float path = washAt(zone.r+(dab.g-.5)*.28,.34,bleed);
  c *= mix(vec3(1.),vec3(.69,.86,.84),zone.g);
  c *= mix(vec3(1.),vec3(1.12,1.,.86),zone.b);
  c = mix(c,vec3(.81,.75,.49),zone.a*(.32+.36*coat.g));
  float scar = smoothstep(0.014, 0.034, bend) * washAt(dabsAlong(p + 20.0, lay + 0.2, vec2(66.0, 44.0), px).r + rough, 0.80, 0.15 + 0.5 * bleed);
  float earth = max(path, scar);
  vec3 soil = mix(vec3(0.765, 0.557, 0.366), vec3(0.935, 0.797, 0.560), washAt(dab.r * 0.4 + coat.r * 0.6, 0.5, 0.4));
  c = mix(c, mix(soil, soil * vec3(0.78, 0.82, 0.92), shade), earth * 0.98);

  // Underfoot the washes break up into short strokes of two values.
  float close = smoothstep(0.022, 0.008, px);
  if (close > 0.0) {
    vec4 tuft = dabsAlong(p, lay + 0.8, vec2(5.5, 4.0), px), fine = dabsAlong(p, lay + (tuft.g - 0.5) * 1.6, vec2(3.1, 1.3), px), tip = dabsAlong(p + 7.7, lay + (tuft.r - 0.5) * 2.0, vec2(1.5, 0.5), px);
    float lush = close * (1.0 - 0.7 * earth), thick = washAt(tuft.r, 0.54, 0.6);
    c = mix(c, c * vec3(0.87, 0.93, 0.84), lush * 0.8 * washAt(tuft.r, 0.60, 0.0));
    c = mix(c, c * vec3(1.05, 1.04, 1.02), lush * washAt(tuft.g, 0.60, 0.0));
    c = mix(c, c * vec3(0.87, 0.93, 0.85), lush * thick * washAt(fine.r, 0.60, 0.0));
    c = mix(c, c * vec3(1.10, 1.08, 1.03), lush * washAt(fine.g, 0.67, 0.0));
    c = mix(c, c * vec3(0.84, 0.91, 0.82), lush * thick * washAt(tip.r, 0.63, 0.0));
    c = mix(c, c * vec3(1.12, 1.10, 1.03), lush * mix(0.25, 0.9, thick) * washAt(tip.g, 0.66, 0.0));
  }
  return vec4(c, earth);
}

// Shadow falling on the meadow. It is the same wash as the shade of the hills, so the two run together instead of adding up.
vec3 meadowShade(vec3 c, float lit) { return mix(mix(c, mix(vec3(0.345, 0.490, 0.390), c, 0.42), uShadeCol.w), c * uSunCol.rgb, lit); }

varying vec3 vGround;
void vertex(){
 vGround=VERTEX+MODEL_MATRIX[3].xyz;
 
 vWorld=vGround;
 VERTEX=vWorld-MODEL_MATRIX[3].xyz;
}
struct Grao { Patch spot; float gPx; float gMean; vec3 strewn; float motley; };
// Phase of the broad tones, chosen so that the cove gets its warm corner, its beach ridge and its two sheens where the reference painting has them.
const vec2 SAND_PHASE = vec2(52.5, 0.0);
const vec2 RIDGE_PHASE = vec2(6.0, 11.0);
const vec2 SHEEN_PHASE = vec2(16.7, 16.25);
// The wind keeps one direction all over the island and lays the sand along its x axis; it only wavers.
const mat2 WIND = mat2(vec2(0.940, 0.342),vec2( -0.342, 0.940));
vec4 noiseG(inout Grao grao, vec2 p, float m) { return textureGrad(uNoiseTex, p / m, grao.spot.dx / m, grao.spot.dy / m); }
// Only the broad octaves: large calm shapes without a ragged coast.
vec4 calm(vec2 p, float m) { return textureLod(uNoiseTex, p / m, 3.4); }
vec4 dabsG(inout Grao grao, vec2 p, float m) { return textureGrad(uDabTex, p / m, grao.spot.dx / m, grao.spot.dy / m); }
// Detail of a given size (m) fades out before it gets close to a pixel.
float seen(inout Grao grao, float size) { return 1.0 - smoothstep(0.22, 0.6, grao.gPx / size); }
// Border of a wash: crisp in some places, bled out in others.
float wash(float v, float t, float bleed) { float w = mix(0.022, 0.20, bleed); return smoothstep(t - w, t + w, v); }
// Direction to the sun in the ground plane.
vec2 sunward() { return uSun.xz / max(length(uSun.xz), 1e-3); }

// Sparse single brush strokes: one long edge crisp, the other bled out.
float strokes(inout Grao grao, vec2 p, float cell, float angle, float amount, float seed) {
  vec2 wob = (noiseG(grao, p, cell * 2.3).rg - 0.5) * 0.34, q = p / cell + wob, i0 = floor(q - 0.5);
  float a = 0.0;
  for (int k = 0; k < 4; k++) {
    vec2 i = i0 + vec2(k & 1, k >> 1);
    vec3 h = hash32(i + seed);
    if (h.x > amount) continue;
    vec2 c = i + 0.5 + (h.yz - 0.5) * 0.4;
    float an = angle + (h.z - 0.5) * 0.5;
    vec2 e = rot2(an) * (q - c) / vec2(mix(0.28, 0.5, h.y), mix(0.07, 0.17, h.z));
    float body = 1.0 - length(max(abs(e) - vec2(0.62, 0.3), 0.0) / vec2(0.38, 0.7));
    float side = smoothstep(-0.7, 0.7, h.y > 0.5 ? e.y : -e.y);
    a = max(a, smoothstep(0.0, mix(0.1, 0.9, side), body) * mix(0.55, 1.0, h.y));
  }
  return a;
}

// Loose grains and shell crumbs: rgb colour, a coverage.
vec4 crumbs(inout Grao grao, vec2 p, float cell, float amount) {
  vec2 q = p / cell, i = floor(q);
  vec3 h = hash32(i + 5.1);
  float k = fract(h.x * 91.7), r = mix(0.05, 0.20, k * k * k), aa = grao.gPx / cell * 0.5;
  // A mark is too plain to be looked at closely: before it is a dozen pixels wide it gives way to the grains and modelled crumbs.
  float vis = seen(grao, cell * 0.4) * smoothstep(13.0, 8.0, 2.0 * r * cell / grao.spot.px);
  if (h.x > amount || vis <= 0.0) return vec4(0.0);
  vec2 e = (q - i - 0.5 - (h.yz - 0.5) * 0.5) * vec2(1.0, 1.35);
  // Chipped outlines: somewhere between a disc and a leaning diamond.
  float a = 1.0 - smoothstep(r - aa, r + aa, mix(length(e), abs(e.x + e.y * (h.y - 0.5) * 2.0) + abs(e.y), h.z));
  k = fract(h.y * 37.0);
  vec3 c = k < 0.6 ? vec3(0.66, 0.47, 0.30) : k < 0.75 ? vec3(0.86, 0.56, 0.43) : k < 0.88 ? vec3(0.70, 0.63, 0.68) : vec3(0.99, 0.95, 0.88);
  return vec4(c, a * vis * 0.7);
}

// One size of loose grains grao.strewn over paint c: tiny chipped cells, each with a lit and a shaded side. Some are the colour of the
// paint they lie on, the others cream, honey, rose, and now and then white or umber. cell: metres between two places for a grain;
// share: how many are taken; plain: how many of those keep the colour of the paint.
vec3 grains(inout Grao grao, vec3 c, float cell, float share, float shift, float plain) {
  float wide = cell / grao.spot.px, there = smoothstep(2.6, 5.5, wide);
  if (there <= 0.0 || share <= 0.004) return c;
  float k = 1.0 / (cell * 24.0);
  vec4 t = textureGrad(uCellTex, grao.spot.p * k + shift, grao.spot.dx * k, grao.spot.dy * k);
  // The texture repeats every 24 cells; a slow drift of the draw, taken at the middle of each grain, hides that.
  vec2 at = t.ba - 0.5, middle = grao.spot.p - at * cell / 0.6;
  float draw = fract(t.g + 2.0 * textureLod(uNoiseTex, middle / 4.3, 4.0).r), kind = (draw - 1.0 + share) / share, soft = 1.3 / wide;
  if (kind <= 0.0) return c;
  there *= smoothstep(0.0, 0.08, kind);
  float rim = 0.12 + 0.30 * fract(kind * 7.0), side = dot(at, sunward()), within = min(t.r, 0.72 - 2.6 * length(at)), odd = step(plain, kind), hue = (kind - plain) / (1.0 - plain);
  vec3 g = kind < plain * 0.5 ? c * vec3(1.035, 1.04, 1.05) : hue < 0.0 ? c * vec3(0.965, 0.945, 0.915) : hue < 0.40 ? vec3(0.990, 0.940, 0.835) : hue < 0.67 ? vec3(0.880, 0.715, 0.510) : hue < 0.87 ? vec3(0.840, 0.760, 0.755) : hue < 0.935 ? vec3(0.990, 0.975, 0.940) : vec3(0.640, 0.490, 0.375);
  g = mix(c, g, mix(1.0, 0.75, odd)) * mix(mix(vec3(0.945, 0.930, 0.925), vec3(0.84, 0.79, 0.79), odd), vec3(1.02), smoothstep(-0.03, 0.05, side));
  c *= 1.0 - vec3(0.10, 0.13, 0.125) * mix(0.35, 1.0, odd) * there * smoothstep(rim - 0.16, rim, within) * smoothstep(0.02, -0.08, side);
  return mix(c, g, there * smoothstep(rim - soft * 0.5, rim + soft * 0.5, within));
}

// Ripple marks whose crests carry finer ripples. s: ground with its y axis across the crests; size: metres from crest to crest.
// Crests run side by side and only sway; now and then one forks. x: slope, + toward +y; y: height, -1 in the troughs .. 1 on the crests.
vec2 ripples(Patch s, float size) {
  vec2 sum = vec2(0.0);
  float on = 1.0;
  for (int i = 0; i < 3; i++) {
    float there = smoothstep(6.0, 18.0, size / s.px);
    if (there <= 0.0) break;
    vec4 bend = textureLod(uNoiseTex, s.p / (size * vec2(170.0, 120.0)) + float(i) * 0.31, 1.5);
    // Two forks facing each other hold one extra crest between them; the turn of phase around them is whole, so nothing tears.
    vec2 q = s.p / (size * vec2(19.0, 11.0)), c = floor(q);
    vec3 h = hash32(c + 151.0 + float(i));
    vec2 e = (q - c - 0.5 - (h.xy - 0.5) * vec2(0.2, 0.4)) * vec2(19.0, 11.0);
    float split = atan(e.y + 1e-5, e.x + 3.5) - atan(e.y + 1e-5, e.x - 3.5);
    split = (split - TAU * floor(split / TAU + 0.5)) * step(h.z, 0.6) * smoothstep(8.0, 5.0, abs(e.x)) * smoothstep(4.0, 2.0, abs(e.y));
    float w = TAU * (s.p.y / size + (bend.r - 0.5) * 4.0) + split, a = on * there * smoothstep(0.36, 0.52, bend.g);
    w += 0.5 * sin(w); // steep on one side, long on the other
    sum += a * vec2(cos(w), sin(w));
    on *= 0.8 * smoothstep(-0.1, 0.5, a * sin(w));
    size *= 0.27;
  }
  return sum;
}

// What small animals leave behind: pits with a thrown-up lip, and the tracks of crabs. x: light, y: shade.
vec2 traces(inout Grao grao, vec2 p) {
  float there = smoothstep(0.0052, 0.0026, grao.gPx);
  if (there <= 0.0) return vec2(0.0);
  vec2 sum = vec2(0.0), sun = sunward(), q = p / 1.7, i = floor(q);
  vec3 h = hash32(i + 211.0);
  if (h.x < 0.4) {
    vec2 e = (q - i - 0.5 - (h.yz - 0.5) * 0.6) * 1.7;
    float r = mix(0.014, 0.038, h.y * h.y), d = length(e), side = dot(e, sun) / max(d, 1e-4);
    d = d / r + (noiseG(grao, p, 0.5).r - 0.5) * 0.9;
    float bowl = smoothstep(1.02, 0.92, d), lip = smoothstep(0.96, 1.06, d) * smoothstep(1.75, 1.15, d);
    sum += vec2(lip * smoothstep(-0.1, 0.5, side) + bowl * smoothstep(-0.35, -0.75, side) * 0.8, bowl * smoothstep(-0.45, 0.05, side) + lip * smoothstep(-0.3, -0.8, side) * 0.6);
  }
  q = p / 4.4;
  i = floor(q);
  h = hash32(i + 97.0);
  if (h.x < 0.42) {
    vec2 e = rot2(h.y * TAU) * (q - i - 0.5) * 4.4;
    float v = e.y - 0.22 * sin(e.x * 1.9 + h.z * 6.0) - 0.05 * sin(e.x * 6.1), a = abs(v), leg = clamp(floor((a - 0.016) / 0.013), 0.0, 2.0);
    float u = fract(e.x / 0.052 + leg * 0.37 + step(0.0, v) * 0.5) - 0.5;
    vec2 f = vec2(u * 0.052 + (a - 0.016 - leg * 0.013) * 0.5, a - 0.0225 - leg * 0.013), g = rot2(h.y * TAU) * sun;
    float dent = smoothstep(1.15, 0.75, length(f / vec2(0.0062, 0.0052))), side = dot(vec2(f.x, f.y * sign(v)), g) / 0.004;
    float walk = smoothstep(1.7, 1.2, abs(e.x)) * smoothstep(0.30, 0.42, noiseG(grao, p, 1.9).r);
    sum += dent * walk * vec2(smoothstep(-0.1, -0.7, side), smoothstep(-0.4, 0.2, side));
  }
  return min(sum, 1.0) * there;
}

// Dry sand from close by: wind-laid strokes inside strokes, soft patches of ripple marks, drifts of grains, a few traces of life.
vec3 windblown(inout Grao grao, vec3 c, vec2 p, float inland) {
  float near = smoothstep(0.0090, 0.0025, grao.spot.px);
  if (near <= 0.0) return c;
  vec4 lull = noiseG(grao, p, 5.3), gust = noiseG(grao, p + 17.0, 2.1);
  Patch w = Patch(WIND * p + vec2(0.0, (calm(p, 31.0).r - 0.5) * 2.4), WIND * grao.spot.dx, WIND * grao.spot.dy, grao.spot.px);
  vec4 d = fineDabs(stretched(w, vec2(0.5, 1.0)), 2.1);
  // Ripples lie square to the wind, in long patches over about a quarter of the beach.
  float field = smoothstep(0.52, 0.62, calm(w.p * vec2(1.0, 0.5) + 5.0, 27.0).g) * smoothstep(0.0044, 0.0022, grao.spot.px) * smoothstep(0.1, 0.5, inland);
  float busy = smoothstep(0.42, 0.60, lull.g + d.y * 0.2), edge = 0.05, laid = near * mix(0.12, 0.7, busy) * (1.0 - 0.6 * field);
  c = mix(c, c * vec3(0.978, 0.938, 0.880), laid * smoothstep(0.15 - edge, 0.15 + edge, d.x));
  c = mix(c, mix(c, vec3(1.0, 0.965, 0.880), 0.50), laid * smoothstep(0.16 - edge, 0.16 + edge, d.y));
  c = mix(c, c * vec3(0.985, 0.940, 0.920), laid * smoothstep(0.21, 0.28, d.x - d.y));
  c *= 1.0 + d.w * 0.04 * near;

  vec2 r = vec2(0.0), along = WIND * p;
  if (field > 0.0) r = ripples(Patch(along.yx, w.dx.yx, w.dy.yx, w.px), 0.105) * field;
  float lit = -r.x * clamp((WIND * sunward()).x * 1.6, -1.0, 1.0);
  c = mix(c, vec3(1.0, 0.965, 0.875), 0.23 * smoothstep(0.15, 0.60, lit));
  c = mix(c, c * vec3(0.965, 0.925, 0.885), smoothstep(0.15, 0.60, -lit));

  vec2 mark = traces(grao, p);
  c = mix(c, vec3(1.0, 0.965, 0.880), 0.75 * mark.x);
  c = mix(c, c * vec3(0.74, 0.65, 0.64), 0.85 * mark.y);

  // Grains gather in the lee of the ripples, along the tide line and in a few drifts; between them the sand lies smooth.
  float tide = smoothstep(0.45, 0.12, abs(inland - 0.12)) * smoothstep(0.40, 0.55, gust.r);
  float heap = gust.g + d.x * 0.22 + r.x * 0.06 - r.y * 0.05, drift = max(smoothstep(0.57, 0.70, heap), tide * 0.8);
  grao.strewn = vec3(0.16 * drift, mix(0.012, 0.34, drift), mix(0.05, 0.50, max(drift, 0.35 * busy)));
  // With the nose in the sand more drifts come out: heaped against a crisp border on the windward side, thinning out behind it.
  float nose = smoothstep(0.0022, 0.0012, grao.spot.px);
  if (nose > 0.0) {
    float lee = noiseG(grao, w.p * vec2(0.45, 1.0) + 3.0, 1.9).r + d.x * 0.16 + d.y * 0.08 - r.y * 0.07;
    float bank = smoothstep(0.515, 0.53, lee) * smoothstep(0.68, 0.54, lee);
    c = mix(c, c * vec3(0.965, 0.930, 0.890), nose * bank * 0.6);
    grao.strewn = max(grao.strewn, nose * vec3(0.20, 0.62, 0.70) * bank);
    grao.motley = mix(0.70, 0.35, nose);
  }
  return c;
}

// inland: metres from the usual reach of the waves.
vec3 drySand(inout Grao grao, vec2 p, float inland, float form, float slope) {
  // Only the broad marks of the brush: whatever is finer belongs to the close view.
  float blunt = max(grao.gMean, 0.035);
  vec2 w = WIND * p + (calm(p, 61.0).rg - 0.5) * 9.0;
  vec4 wide = textureLod(uDabTex, w / vec2(24.0, 17.0), log2(blunt * 60.0)), brush = textureLod(uDabTex, w / vec2(9.0, 5.5) + 0.37, log2(blunt * 186.0));
  float dry = (brush.a - 0.5) * 0.04 * seen(grao, 0.1), bleed = smoothstep(0.40, 0.56, noiseG(grao, p, 13.0).g);
  vec4 cloud = calm(w * vec2(0.5, 1.0), 17.0);
  float warm = calm(p + SAND_PHASE, 60.0).r;
  // Large soft washes first; a few of them keep one crisp side. Loose strokes come last and stay rare.
  vec3 c = mix(vec3(0.978, 0.878, 0.712), vec3(0.961, 0.832, 0.645), smoothstep(0.44, 0.66, warm + (cloud.r - 0.5) * 0.7));
  c = mix(c, vec3(0.988, 0.936, 0.808), 0.50 * wash(cloud.g - (warm - 0.55) * 0.9 + (wide.g - 0.5) * 0.16 + dry, 0.56, 0.25 + 0.75 * bleed));
  c = mix(c, vec3(0.953, 0.808, 0.612), 0.60 * wash(wide.r + (warm - 0.55) * 0.35 + (cloud.r - 0.5) * 0.5 + dry, 0.60, bleed));
  c = mix(c, vec3(0.937, 0.775, 0.572), 0.34 * wash(brush.r + (cloud.r - 0.5) * 0.5 + dry, 0.68, 0.15 + 0.85 * bleed));
  c = mix(c, vec3(0.992, 0.945, 0.830), 0.26 * wash(brush.g - (cloud.r - 0.5) * 0.5 + dry, 0.70, 1.0 - 0.8 * bleed));

  // An even band runs along the wet edge and ends in a wandering ridge: light and crisp above, bled out below.
  float s = inland - 0.9 - (calm(p + RIDGE_PHASE, 24.0).g - 0.5) * 2.4 - (brush.g - 0.5) * 0.06 - dry;
  float band = smoothstep(0.02, -0.02 - 0.22 * bleed, s), open = 1.0 - band;
  c = mix(c, vec3(0.996, 0.930, 0.790), 0.85 * open * exp(-max(s, 0.0) * 2.6));
  c = mix(c, mix(vec3(0.953, 0.822, 0.632), vec3(0.961, 0.840, 0.660), smoothstep(-0.1, -1.0, s) + (wide.g - 0.5) * 0.6), band * 0.94);
  c = mix(c, vec3(0.918, 0.765, 0.572), 0.55 * band * exp(min(s, 0.0) * 5.0) * smoothstep(0.36, 0.56, noiseG(grao, p, 7.0).r));

  float loose = open * seen(grao, 0.3) * smoothstep(0.50, 0.60, noiseG(grao, p, 19.0).b * 0.3 + wide.g * 0.7);
  if (loose > 0.0) {
    c = mix(c, vec3(0.918, 0.750, 0.535), 0.30 * loose * strokes(grao, w, 1.15, 0.0, 0.22, 0.0));
    c = mix(c, vec3(0.996, 0.950, 0.845), 0.22 * loose * strokes(grao, w + 40.0, 1.3, 0.0, 0.16, 9.0));
  }
  c = mix(c, vec3(0.930, 0.760, 0.575), sat(-form * 2.2) * 0.45);
  // Banks and painted slopes only turn a warmer tone.
  c *= mix(vec3(1.0), vec3(0.975, 0.925, 0.870), smoothstep(0.3, 0.8, slope));

  float grain = noiseG(grao, p, 6.1).a - 0.5, mottle = noiseG(grao, p, 1.7).r - 0.5;
  c *= 1.0 + grain * 0.05 * seen(grao, 0.03) + mottle * 0.05 * seen(grao, 0.12);
  c = windblown(grao, c, p, inland);
  vec4 d = crumbs(grao, p, 0.11, 0.5 * smoothstep(0.56, 0.72, noiseG(grao, p, 23.0).r));
  return mix(c, d.rgb, d.a);
}

// Pinprick holes where air escapes from soaked sand: a dark dot with a lit lip on the far side from the sun.
vec3 airHoles(inout Grao grao, vec3 c, float cell, float share) {
  float wide = cell / grao.spot.px, there = smoothstep(9.0, 16.0, wide), k = 1.0 / (cell * 24.0);
  if (there <= 0.0) return c;
  vec4 t = textureGrad(uCellTex, grao.spot.p * k + 0.09, grao.spot.dx * k, grao.spot.dy * k);
  if (t.g < 1.0 - share) return c;
  vec2 e = (t.ba - 0.5) / 0.6;
  float d = length(e) * wide, r = max(mix(0.05, 0.11, fract(t.g * 40.0)) * wide, 0.9);
  c = mix(c, vec3(0.975, 0.900, 0.815), 0.7 * there * smoothstep(r + 2.0, r + 1.0, length(e * wide + sunward() * r * 0.7)));
  return mix(c, c * vec3(0.68, 0.59, 0.55), there * smoothstep(r + 0.6, r - 0.6, d));
}

// Rills cut by the backwash: a stem rises out of smooth sand and forks one to four times on the way to the sea; some branches
// stop early, others close around an islet of sand and run on as one. x: groove, y: its lit bank.
// A fork is a fold of the plane, so every generation costs one fold.
vec2 rills(inout Grao grao, vec2 p, vec2 sea) {
  const float CELL = 0.58;
  vec2 across = vec2(-sea.y, sea.x), q = p / CELL, i0 = floor(q - 0.5), sum = vec2(0.0);
  float there = smoothstep(0.0075, 0.0035, grao.gPx), light = clamp(dot(across, sunward()) * 1.6, -1.0, 1.0);
  if (there <= 0.0) return sum;
  float bend = calm(p, 4.1).r - 0.5;
  for (int k = 0; k < 4; k++) {
    vec2 i = i0 + vec2(k & 1, k >> 1);
    vec3 h = hash32(i + 61.0);
    if (h.x > 0.16) continue;
    vec2 e = p - (i + 0.5 + (h.yz - 0.5) * 0.7) * CELL;
    float grow = mix(0.6, 1.15, fract(h.x * 53.0)), x = dot(e, across) / grow, y = dot(e, sea) / grow + 0.33, flip = 1.0;
    x += bend * 0.12 + 0.022 * sin(y * 13.0 + h.y * TAU) + 0.008 * sin(y * 31.0 + h.z * TAU);
    if (y < 0.0 || y > 0.72) continue;
    float at = 0.0, len = mix(0.13, 0.24, h.z), open = mix(0.035, 0.075, h.y), wide = mix(0.0022, 0.0045, h.z), path = h.y * 7.0;
    float forks = 1.0 + floor(fract(h.z * 23.0) * 4.0), rise = smoothstep(0.0, 0.12, y);
    for (int g = 0; g < 5; g++) {
      if (float(g) > forks) break;
      // No groove is wider than three pixels, however close the eye.
      float pen = clamp(wide, grao.spot.px * 0.55, grao.spot.px * 1.2), a = min(wide / pen * 1.4, 1.0) * rise;
      vec2 luck = hash22(vec2(path, h.x * 91.0 + float(g)));
      // A branch that is cut short runs dry before it can fork again.
      bool dry = g > 0 && luck.x < 0.26;
      float reach = len * (dry ? 0.55 : 1.0), run = smoothstep(at - 0.012, at + 0.012, y) * smoothstep(at + reach * 1.08, at + reach * (dry || float(g) == forks ? 0.35 : 0.98), y);
      sum.x = max(sum.x, a * run * smoothstep(pen * 1.35, pen * 0.55, abs(x)));
      float bank = x * flip * light;
      sum.y = max(sum.y, a * run * smoothstep(pen * 2.6, pen * 1.8, abs(x)) * smoothstep(pen * 0.9, pen * 1.3, -bank));
      if (dry) break;
      // Beyond its fork a stem runs on as two, which part for good or meet again.
      float next = len * mix(0.5, 1.1, luck.y), u = max(y - at - len, 0.0) / next, s = x < 0.0 ? -1.0 : 1.0;
      bool islet = luck.x > 0.74;
      path = path * 2.0 + s;
      flip *= s;
      x = abs(x) - open * (islet ? 2.4 * max(u - u * u, 0.0) : mix(0.35, 1.65, hash11(path + h.z * 9.0)) * u / (u + 0.8) * 1.5);
      at += len;
      len = next;
      open *= 0.56;
      wide *= 0.74;
    }
  }
  return sum * there;
}

// Seconds since water last left a point that lies rise metres above the sea. A wave that did not get there does not count.
float sinceBare(Swash s, float rise) {
  float slope = max(s.shore.a, 0.05);
  vec2 top = s.run.yx * slope, bare = SW_HOLD + (SW_DOWN - SW_HOLD) * pow(clamp(1.0 - rise / max(top, 1e-3), 0.0, 1.0), vec2(1.0 / 1.7));
  return uWave.y * (top.x > rise && s.phase > bare.x ? s.phase - bare.x : top.y > rise ? s.phase + 1.0 - bare.y : s.phase + 1.5);
}

// Granulated pigment: pale flecks and a few small pits, just large enough to be told apart from the painter's distance.
vec3 flecks(inout Grao grao, vec3 c, float cell, float amount) {
  if (cell < 1.3 * grao.spot.px) return c;
  float k = 1.0 / (cell * 24.0);
  vec4 t = textureGrad(uCellTex, grao.spot.p * k + 0.37, grao.spot.dx * k, grao.spot.dy * k);
  float there = smoothstep(1.3, 2.6, cell / grao.spot.px) * mix(0.3, 1.0, smoothstep(0.002, 0.006, grao.spot.px)), body = smoothstep(0.10, 0.35, t.r) * there;
  float rich = amount * smoothstep(0.35, 0.60, noiseG(grao, grao.spot.p, 2.3).g);
  c = mix(c, mix(c, vec3(0.965, 0.840, 0.690), 0.40), body * smoothstep(0.68, 0.74, t.g) * mix(0.12, 1.0, rich));
  return mix(c, c * vec3(0.86, 0.80, 0.75), there * smoothstep(0.20, 0.12, length(t.ba - 0.5) + 0.5 * t.g) * mix(0.15, 1.0, rich));
}

// up: metres from the highest reach, + on the wet side. film: 1 where a mirror film is left. since: seconds since the water left.
// bared: 1 where the sand lies open, 0 where water covers it.
vec3 wetSand(inout Grao grao, vec2 p, vec2 sea, float up, float film, float since, float bared, vec3 view) {
  vec4 n = noiseG(grao, p, 9.0), dab = dabsG(grao, p, 6.0);
  float near = smoothstep(0.0095, 0.0045, grao.spot.px);
  // Soaked sand is dark and warm; it pales within seconds, the higher ground first.
  float pale = smoothstep(0.0, 1.0, since / 2.3 + (n.b - 0.4) * 0.25 - 0.1 * smoothstep(0.3, 1.4, up));
  vec3 c = mix(vec3(0.878, 0.738, 0.585), vec3(0.852, 0.668, 0.482), smoothstep(0.40, 0.62, n.g + (dab.r - 0.5) * 0.12));
  c *= mix(vec3(0.910, 0.835, 0.750), vec3(1.0), pale) * (1.0 + vec3(0.03, 0.055, 0.075) * smoothstep(1.8, 3.6, since));

  // Where the film still stands it mirrors the sky: soft sheens fixed to the sand, combed one way like the dry sand above.
  // They shrink toward the sea; under water there is nothing to mirror, and the bed looks a little paler.
  c = mix(vec3(0.920, 0.795, 0.615), c, mix(0.45, 1.0, bared));
  vec2 q = WIND * p + (calm(p, 23.0).rg - 0.5) * vec2(0.0, 1.6);
  float level = textureLod(uNoiseTex, q * vec2(0.12, 0.45), 1.0).r - 0.5;
  vec4 brush = textureLod(uDabTex, q * vec2(0.17, 0.42), max(log2(grao.gPx * 430.0), 2.5)); // soft at any distance: a film has no grain
  float lasting = 1.0 - smoothstep(0.9, 3.6, since), graze = pow(1.0 - sat(-view.y), 3.0);
  float pool = calm(p + SHEEN_PHASE, 40.0).r + level * 0.16 + (brush.r - 0.5) * 0.10 + (dab.g - 0.5) * 0.16 + 0.20 * (smoothstep(0.1, 1.2, up) - 0.55) + 0.16 * exp(-since * 3.0) - 0.04 * (1.0 - lasting);
  float sky = smoothstep(0.32, 0.56, pool) * mix(0.45, 1.0, film) * bared;
  c = mix(c, mix(vec3(0.840, 0.758, 0.695), vec3(0.815, 0.752, 0.715), smoothstep(-0.06, 0.06, level)), sky * 0.74);
  // Broken reflections inside the sheens, blue-grey and ivory; over the warm sand between them no more than a breath.
  float bands = smoothstep(0.54, 0.70, brush.r + (n.r - 0.5) * 0.35) * smoothstep(0.02, 0.3, up) * bared;
  c = mix(c, mix(vec3(0.800, 0.775, 0.770), vec3(0.945, 0.880, 0.800), smoothstep(0.48, 0.52, brush.g)), bands * mix(0.06, mix(0.16 + 0.22 * near, 0.62, sat(graze * 1.6)), smoothstep(0.2, 0.45, sky)) * mix(0.55, 1.0, lasting));
  c = mix(c, mix(skyColor(vec3(view.x, -view.y, view.z)), vec3(0.90, 0.84, 0.80), 0.35), max(sky, 0.35 * film * bared) * graze * 0.75);

  // Grains combed by the water: pale flecks and small pits, thick in places.
  float comb = smoothstep(0.44, 0.58, calm(p + vec2(3.0, 8.0), 21.0).g) * (1.0 - 0.7 * sky);
  c = flecks(grao, c, 0.026, comb);

  // Scratches left by older edges run parallel to the present one; between them lie finer ones.
  float gap = 0.8, faint = 1.0;
  for (int i = 0; i < 3; i++) {
    float there = smoothstep(14.0, 30.0, gap / grao.gPx);
    if (there <= 0.0) break;
    vec4 t = noiseG(grao, p + float(i) * 5.3, gap * 4.0);
    float lane = up / gap + (n.r - 0.5) * 1.9 / gap + (t.g - 0.5) * 0.7, line = abs(fract(lane) - 0.5) * gap / max(grao.gPx, 0.006);
    float mark = (1.0 - smoothstep(0.5, 1.5, line)) * smoothstep(0.54, 0.62, t.r) * step(0.05, up) * there * faint;
    c = mix(c, hash11(floor(lane) + float(i) * 17.0) < 0.55 ? vec3(0.955, 0.860, 0.760) : c * vec3(0.83, 0.77, 0.72), 0.34 * mark);
    gap *= 0.26;
    faint *= 0.8;
  }

  // From close by: branching rills, air holes, and grains that stand out of the film.
  if (near > 0.0) {
    vec4 d = fineDabs(stretched(Patch(rot2(0.5) * p, rot2(0.5) * grao.spot.dx, rot2(0.5) * grao.spot.dy, grao.spot.px), vec2(0.45, 1.0)), 1.9);
    c = mix(c, c * vec3(0.965, 0.930, 0.890), near * 0.45 * smoothstep(0.12, 0.20, d.x));
    c = mix(c, mix(c, vec3(0.965, 0.885, 0.800), 0.28), near * 0.5 * smoothstep(0.12, 0.20, d.y));
    vec2 rill = rills(grao, p, sea) * smoothstep(0.45, 0.75, up);
    c = mix(c, c * vec3(0.80, 0.735, 0.70), 0.4 * rill.x);
    c = mix(c, vec3(0.975, 0.905, 0.830), 0.25 * rill.y);
    c = airHoles(grao, c, 0.034, 0.20 * smoothstep(0.42, 0.6, n.g + d.x * 0.2));
    // The film lies smooth; grains stand out only where it ends.
    float edge = smoothstep(0.12, 0.4, sky) * smoothstep(0.95, 0.6, sky) + smoothstep(0.22, 0.05, abs(up - 0.08));
    float rough = min(edge, 1.0) * smoothstep(0.42, 0.58, noiseG(grao, p, 2.9).r + d.x * 0.15);
    grao.strewn = vec3(0.07 * rough, 0.24 * rough, mix(0.02, 0.34, rough));
  }
  vec4 s = crumbs(grao, p, 0.19, 0.10);
  return mix(c, s.rgb, s.a * 0.8);
}

vec3 seaFloor(inout Grao grao, vec2 p, float depth, float off) {
  vec4 n = noiseG(grao, p, 27.0), k = noiseG(grao, p, 13.0);
  vec3 c = mix(vec3(0.885, 0.755, 0.580), vec3(0.945, 0.855, 0.690), smoothstep(0.1, 1.1, depth));
  c = mix(c, vec3(0.975, 0.915, 0.770), 0.6 * wash(n.r, 0.57, k.g));
  float ripple = sin(off * 7.0 + (k.r - 0.5) * 17.0 + (n.g - 0.5) * 22.0);
  c *= 1.0 + 0.045 * smoothstep(0.1, 0.9, ripple) * seen(grao, 0.35) * smoothstep(0.2, 0.8, depth) * smoothstep(0.45, 0.6, n.g);
  // Long olive strokes and blotches, laid in two transparent coats.
  vec2 q = rot2(0.62) * p;
  float a = wash(noiseG(grao, q * vec2(0.34, 1.0), 15.0).r + (dabsG(grao, p, 9.0).r - 0.5) * 0.08, 0.60, k.g);
  float b = wash(noiseG(grao, p + 31.0, 11.0).r + (dabsG(grao, p, 6.0).g - 0.5) * 0.16, 0.63, 0.1);
  float deep = smoothstep(0.12, 0.7, depth);
  c = mix(c, vec3(0.60, 0.54, 0.39), (0.52 * a + 0.34 * b) * deep);
  if (deep * seen(grao, 0.3) > 0.0) c = mix(c, vec3(0.52, 0.50, 0.37), 0.5 * strokes(grao, p + 13.0, 2.3, 0.0, 0.5, 21.0) * deep * seen(grao, 0.3));

  // From close by: ripples on ripples, dark litter in their troughs, shell specks.
  float near = smoothstep(0.011, 0.005, grao.spot.px);
  if (near > 0.0) {
    mat2 m = rot2(0.4);
    vec2 r = ripples(Patch(m * p, m * grao.spot.dx, m * grao.spot.dy, grao.spot.px), 0.24) * near * smoothstep(0.05, 0.4, depth) * smoothstep(0.42, 0.56, k.r);
    float lit = -r.x * clamp(dot(m * sunward(), vec2(0.0, 1.0)) * 1.6, -1.0, 1.0);
    c = mix(c, c * vec3(1.05, 1.055, 1.06), smoothstep(0.2, 0.6, lit));
    c = mix(c, c * vec3(0.90, 0.90, 0.905), smoothstep(0.2, 0.6, -lit));
    float litter = smoothstep(0.1, 0.8, -r.y) * near;
    c = mix(c, c * vec3(0.80, 0.78, 0.72), litter * 0.6 * smoothstep(0.52, 0.62, dabsG(grao, p, 0.8).r));
    grao.strewn = vec3(0.05 + 0.16 * litter, 0.08 + 0.28 * litter, 0.1);
  }

  // Reef and weed further out: clumps with lit crowns and dark feet.
  float reef = wash(noiseG(grao, p, 74.0).r + (n.r - 0.5) * 0.55 + (dabsG(grao, p, 17.0).r - 0.5) * 0.16, 0.60, 0.12) * smoothstep(1.1, 2.4, depth) * smoothstep(9.0, 15.0, off);
  if (reef > 0.0) {
    float clump = noiseG(grao, p + (k.rg - 0.5) * 3.0, 38.0).b, hue = dabsG(grao, p, 21.0).g;
    vec3 g = mix(vec3(0.46, 0.50, 0.33), vec3(0.62, 0.47, 0.32), smoothstep(0.52, 0.60, hue));
    g = mix(g, vec3(0.70, 0.68, 0.44), smoothstep(0.30, 0.22, clump) * 0.8);
    c = mix(c, mix(g, vec3(0.25, 0.33, 0.29), smoothstep(0.42, 0.56, clump)), reef * 0.85);
  }

  vec2 w = p / 1.3, i = floor(w);
  vec3 h = hash32(i + 77.0);
  if (h.x < 0.3 && seen(grao, 0.12) > 0.0) {
    vec2 e = rot2(h.y * 6.3) * (w - i - 0.5 - (h.yz - 0.5) * 0.5) * 1.3 / mix(0.05, 0.17, h.z * h.z);
    e.y *= 1.4;
    vec2 drop = rot2(h.y * 6.3) * uSun.xz * 0.5;
    float aa = grao.gPx / 0.1, body = smoothstep(1.0 + aa, 1.0 - aa, length(e)), foot = smoothstep(1.35, 0.8, length(e + drop));
    vec3 stone = mix(vec3(0.55, 0.56, 0.46), vec3(0.80, 0.62, 0.40), step(0.6, h.y));
    c = mix(c, c * vec3(0.62, 0.64, 0.68), foot * seen(grao, 0.12) * 0.8);
    c = mix(c, stone * mix(0.72, 1.12, smoothstep(-0.2, 0.2, dot(e, drop) + 0.1)), body * seen(grao, 0.12) * deep);
  }
  return c;
}

// The nearest of the three heart-shaped leaflets of a clover leaf of radius one. x: distance to its rim, - inside;
// y: place along its midrib, z: across it; axis: direction of the midrib.
vec3 leaflet(vec2 e, float spin, out vec2 axis) {
  float third = TAU / 3.0, a = spin + third * floor((atan(e.y, e.x + 1e-5) - spin) / third + 0.5);
  axis = vec2(cos(a), sin(a));
  vec2 l = vec2(dot(e, axis), dot(e, vec2(-axis.y, axis.x))), v = vec2(l.x, abs(l.y));
  // Two lobes with a notch between them, drawn together into the stalk.
  return vec3(min(length(v - vec2(0.64, 0.21)) - 0.25, max(dot(v, vec2(-0.642, 0.767)), dot(v - vec2(0.64, 0.21), vec2(0.767, 0.642)))), l);
}

// The meadow floor between the blades, from close by: short strokes in three generations, cushions of moss, clover, crumbs of
// bare earth with tiny stones.
vec3 undergrowth(inout Grao grao, vec3 c, vec2 p, float earth) {
  float near = smoothstep(0.0095, 0.0045, grao.spot.px);
  if (near <= 0.0) return c;
  vec4 n = noiseG(grao, p, 3.7), m = noiseG(grao, p + 9.0, 1.3);
  mat2 lean = n.r + (m.r - 0.5) * 0.3 > 0.5 ? rot2(0.9) : rot2(1.75);
  vec4 d = fineDabs(stretched(Patch(lean * p, lean * grao.spot.dx, lean * grao.spot.dy, grao.spot.px), vec2(0.30, 1.0)), 1.25);
  float open = max(smoothstep(0.35, 0.75, earth), 0.9 * smoothstep(0.60, 0.64, m.g + d.y * 0.22) * smoothstep(0.46, 0.56, n.g)), lush = near * (1.0 - open);
  c = mix(c, c * vec3(0.80, 0.885, 0.80), lush * 0.85 * smoothstep(0.09, 0.14, d.x));
  c = mix(c, c * vec3(1.13, 1.10, 1.02), lush * 0.85 * smoothstep(0.11, 0.16, d.y));
  c = mix(c, c * vec3(0.70, 0.82, 0.76), lush * 0.7 * smoothstep(0.24, 0.29, d.x - d.y * 0.5));

  vec2 sun = sunward();
  float moss = smoothstep(0.31, 0.26, n.b + (m.r - 0.5) * 0.5) * smoothstep(0.50, 0.56, m.a * 0.06 + n.g) * lush * smoothstep(0.0050, 0.0028, grao.spot.px);
  if (moss > 0.0) {
    float swell = noiseG(grao, p + sun * 0.018, 3.7).b - n.b;
    vec4 tuft = fineCells(grao.spot, 0.016, 0.0);
    float lit = swell * 9.0 + dot(tuft.zw, sun) * 1.2 + tuft.y * 0.35;
    vec3 g = mix(vec3(0.415, 0.515, 0.285), vec3(0.600, 0.660, 0.330), smoothstep(-0.12, 0.02, lit));
    c = mix(c, mix(g, vec3(0.745, 0.765, 0.430), smoothstep(0.22, 0.34, lit)), moss * 0.85);
  }
  float clover = smoothstep(0.50, 0.56, noiseG(grao, p + 23.0, 6.1).r + (m.b - 0.4) * 0.12) * lush * smoothstep(0.0045, 0.0022, grao.spot.px), veins = smoothstep(0.0016, 0.0009, grao.spot.px);
  for (int l = 0; l < 2; l++) {
    vec2 q = p / 0.042 + float(l) * vec2(0.5, 0.37), i = floor(q);
    vec3 h = hash32(i + 131.0 + float(l) * 57.0);
    if (clover <= 0.0 || h.x > 0.56) continue;
    vec2 e = (q - i - 0.5 - (h.yz - 0.5) * 0.24) / 0.40, axis;
    float soft = grao.spot.px / 0.030, spin = h.y * TAU;
    vec3 leaf = leaflet(e, spin, axis);
    float across = abs(leaf.z);
    // Each half of a leaflet is a plane of its own, folded along the midrib.
    vec3 g = mix(vec3(0.330, 0.520, 0.335), vec3(0.500, 0.665, 0.370), h.z);
    g *= mix(0.86, 1.12, smoothstep(-0.35, 0.35, dot(axis, sun) * 0.4 + sign(leaf.z) * dot(vec2(-axis.y, axis.x), sun)));
    float chevron = leaf.y - 0.56 + across * 0.75;
    g = mix(g, vec3(0.735, 0.810, 0.600), 0.55 * smoothstep(0.075 + soft * 0.5, 0.075 - soft * 0.5, abs(chevron) + across * 0.10) * step(0.3, h.z));
    float rib = smoothstep(soft * 1.3, soft * 0.3, across), side = smoothstep(soft * 1.2, soft * 0.3, abs(fract((leaf.y - across * 0.8) * 7.0) - 0.5) / 7.0);
    g = mix(g, g * vec3(1.16, 1.12, 1.08), veins * max(rib, 0.5 * side));
    vec2 unused;
    c = mix(c, c * vec3(0.62, 0.73, 0.72), clover * 0.75 * smoothstep(soft, -soft, leaflet(e + sun * 0.20, spin, unused).x));
    c = mix(c, g, clover * smoothstep(soft * 0.5, -soft * 0.5, leaf.x));
  }

  // Bare earth shows its own strokes and stones.
  float soil = open * near;
  if (soil > 0.0) {
    vec3 e = mix(c, vec3(0.790, 0.675, 0.500) * dot(c, vec3(0.6, 0.8, 0.3)), 0.85 * smoothstep(0.75, 0.35, earth));
    e = mix(e, e * vec3(0.86, 0.80, 0.74), smoothstep(0.07, 0.11, d.x));
    e = mix(e, e * vec3(1.09, 1.08, 1.05), smoothstep(0.09, 0.13, d.y));
    c = mix(c, e, soil);
    c = grains(grao, c, 0.028, 0.22 * soil, 0.31, 0.70);
    c = grains(grao, c, 0.010, 0.36 * soil, 0.51, 0.70);
  }
  return c;
}

// Rock seen from above: straight-edged facets about a metre wide, each a plane of its own.
// xy: how far it leans, z: metres to its nearest edge, w: random; toSun: metres from its middle toward the sun.
vec4 around(vec2 p, float r, out float steepest) {
  vec4 a = surfAt(p + vec2(r, 0)), b = surfAt(p - vec2(r, 0)), c = surfAt(p + vec2(0, r)), d = surfAt(p - vec2(0, r));
  steepest = sqrt(max(max(dot(a.xy, a.xy), dot(b.xy, b.xy)), max(dot(c.xy, c.xy), dot(d.xy, d.xy))));
  return (a + b + c + d) * 0.25;
}

// Share of the ground within half a metre that lies in the sun.


uniform float apagou = 1.;
// Três dedos abertos e a almofada plantar. A marca afunda na própria pintura do chão.
float dedo(vec2 q,float ang,float largura) {
	vec2 v = mat2(vec2(cos(ang),sin(ang)),vec2(-sin(ang),cos(ang)))*q;
	return length((v+vec2(0.,.208))*vec2(1./largura,3.98));
}
float marca(vec2 q) {
	float k = floor((q.y+.81)/1.62);
	vec2 local = vec2(q.x-.34*cos(k*3.141593),q.y-1.62*k);
	float sola=length((local-vec2(0.,.108))*vec2(4.08,4.54));
	float garra=min(dedo(local,.0,.077),min(dedo(local,.69,.072),dedo(local,-.69,.072)));
	return min(sola,garra);
}
void fragment() {
  Grao grao;
  vec3 g = vGround;
  vec2 p = g.xz;
  grao.spot = patchOf(p);
  grao.gPx = max(length(grao.spot.dx), length(grao.spot.dy));
  grao.gMean = sqrt(length(grao.spot.dx) * length(grao.spot.dy));
  grao.strewn = vec3(0.0);
  grao.motley = 0.70;
  vec4 surf = surfAt(p);
  float sea = uWave.x, up = g.y - sea;
  vec3 n = groundNormal(surf);

  vec4 tuft = dabsG(grao, p, 6.0), lump = noiseG(grao, p, 15.0);
  float slope = length(surf.xy), level = smoothstep(0.6, 0.35, slope);
  // On a slope the brush marks would draw the edge of the turf out into teeth; there it hangs over in round clumps.
  float clump = noiseG(grao, p, 8.0).b;
  vec2 fray = mix(vec2((exp(-2.0 * clump * clump) - 0.6) * 0.5), tuft.rg - 0.5, level), swing = mix(calm(p, 15.0), lump, level).rg - 0.5;
  float border = surf.b - 0.5 + fray.x * 0.55 * seen(grao, 0.25) + swing.x * 1.1 + 0.4 * smoothstep(0.75, 1.0, surf.b);
  float turf = smoothstep(0.02, 0.3, surf.b) * smoothstep(-0.06, 0.06, border);
  // Slope and cover over a few metres carry the big value planes.
  float r = mix(1.4, 3.2, uPaint.w);
  float steepest; float farther;
  vec4 mean = around(p, r, steepest), wide = around(p, r + 2.0, farther);
  // Rock shows where the land really breaks off. A smooth slope stays green even if it is steep here and there:
  // moderate walls count only where they are broad, and small breaks bare the earth.
  steepest = max(slope, steepest);
  float scuffed = 0., crumble = tuft.r-.5;
  vec3 form = groundNormal(mean);

  // Encostas continuas, sem deslocamento de vertices na fronteira dos blocos.
  float pedra = smoothstep(.54,1.04,slope+.18*(lump.r-.5));
  float stone = max(pedra,smoothstep(30.,46.,g.y)*.76*smoothstep(.22,.58,slope));
  vec3 brushed = vec3(0.,0.,stone);
  float hillside = smoothstep(.28,.65,slope);
  turf = max(turf,smoothstep(1.3,2.1,up)*(1.-textureLod(uRoadTex,worldUV(p),0.).a));
  turf *= (1.-stone)*smoothstep(.24,.56,up);
  float bare = 1.-stone-turf;
  float shadow = (1.0 - 2.2 * (1.0 - cloudShade(p)));
  float sun = shadow * smoothstep(-0.02, 0.16, dot(form, uSun.xyz));
  vec3 c = vec3(0.0);
  float id = 0.0, ink = 0.0;
  if (bare > 0.001) {
    vec4 shore = shoreAt(p);
    // Only the zones a pixel lies in are painted: dry sand, wet sand, sea floor, with short overlaps.
    float high = -1e3, wet = 0.0, film = 0.0, since = 0.0, bared = 1.0;
    vec2 offing = seaward(p);
    if (up < uWave.z * 3.2 + 0.1) {
      Swash sw = swashAt(p, g.y);
      high = (sw.reach - g.y) / max(shore.a, 0.05) + (tuft.g - 0.5) * 0.05;
      wet = max(smoothstep(-0.02, 0.02, high), smoothstep(0.35, 0.6, sw.wet) * 0.55);
      since = sinceBare(sw, max(up, 0.0));
      film = sw.wet * mix(1.0, 0.6, smoothstep(0.2, 2.6, since));
      bared = smoothstep(0.15, 0.0, sw.behind);
    }
    if (wet < 1.0) {
      c = drySand(grao, p, (up - uWave.z * 0.95) / max(shore.a, 0.07), dot(n, uSun.xyz) - uSun.y, slope);
      c *= 1.0 - 0.10 * exp(min(high, 0.0) * 5.0) * step(high, 0.0);
    }
    if (wet > 0.0 && up > -0.25) {
      vec3 dryer = grao.strewn;
      vec3 damp = wetSand(grao, p, offing, high, film, since, bared, normalize(vWorld - uCamPos.xyz));
      grao.strewn = mix(dryer, grao.strewn, wet);
      c = mix(c, damp * (1.0 - vec3(0.10, 0.13, 0.14) * exp(-max(high, 0.0) * 9.0)), wet);
    }
    if (up < 0.0) c = mix(c, seaFloor(grao, p, -up, shore.g), smoothstep(0.0, -0.25, up));
    c = grains(grao, c, 0.021, grao.strewn.x, 0.0, grao.motley);
    c = grains(grao, c, 0.0085, grao.strewn.y, 0.41, grao.motley);
    c = grains(grao, c, 0.0034, grao.strewn.z, 0.73, grao.motley);
    c = mix(c, c * vec3(0.80, 0.80, 0.82), smoothstep(0.02, 0.2, surf.b) * smoothstep(-0.30, -0.04, border) * 0.5 * (1.0 - hillside));
    // Shade on sand is thin, cool and blue-grey with a breath of lilac, and thins out toward its edges.
    if (sun < 1.0) c *= mix(mix(vec3(0.695, 0.800, 1.035), vec3(0.755, 0.775, 1.02), 0.3 * wash(lump.r, 0.5, 0.5)) * 1.16, vec3(1.0), sat(sun));
  }
  if (turf > 0.0) {
    float bend;
    vec3 lie = meadowForm(p, bend);
    vec4 field = meadowPaint(p, lie, bend, grao.gMean);
    // Where the ground broke away without baring rock, earth shows in a few strokes.
    float scar = smoothstep(0.44, 0.56, scuffed * 0.75 + (tuft.g - 0.5) * 0.9 + (lump.g - 0.5) * 0.5) * smoothstep(0.0, 0.3, scuffed);
    vec3 soil = mix(vec3(0.790, 0.655, 0.490), vec3(0.865, 0.755, 0.580), smoothstep(0.44, 0.56, tuft.r)) * mix(vec3(0.74, 0.78, 0.90), vec3(1.0), smoothstep(0.50, 0.58, field.r));
    field = mix(field, vec4(soil, 1.0), scar * 0.9);
    vec3 m = undergrowth(grao, field.rgb, p, field.a) * mix(vec3(0.80, 0.86, 0.82), vec3(1.0), max(smoothstep(0.02, 0.30, border), max(hillside, stone + level * smoothstep(0.02, 0.1, surf.a))));
    // Gravel lies scattered where painted rock runs out into the turf.
    float gravel = smoothstep(0.10, 0.45, brushed.b) * smoothstep(0.35, 0.55, tuft.g + crumble * 0.4);
    m = grains(grao, grains(grao, m, 0.24, 0.45 * gravel, 0.13, 0.0), 0.11, 0.30 * gravel, 0.57, 0.0);
    c = mix(c, meadowShade(m, sat(shadow)), turf / max(.0001,turf + bare));
    n = form;
  }
  if (stone > 0.0) {

    // Duas projecoes fixas no mundo, unidas pelo peso da normal.
    vec3 face = normalize(mix(groundNormal(surf),form,.28));
    float eixo = smoothstep(-.4,.4,abs(face.x)-abs(face.z));
    vec2 a = vec2(g.x+.24*g.z,g.y+.18*g.x-.11*g.z);
    vec2 b = vec2(g.z-.22*g.x,a.y);
    vec3 tom = mix(texture(uNoiseTex,a/vec2(34.,50.)).rgb,texture(uNoiseTex,b/vec2(34.,50.)).rgb,eixo);
    vec3 pincel = mix(texture(uDabTex,a/vec2(9.,6.)).rgb,texture(uDabTex,b/vec2(9.,6.)).rgb,eixo);
    float estrato = a.y*.137+tom.g*2.7+pincel.r*.11+.27*sin(g.x*.23+g.z*.19);
    float veio = smoothstep(.05,.22,abs(fract(estrato)-.5));
    // Dobras obliquas da mesma massa rochosa atravessam o encontro das faces.
    vec3 campo = g + vec3(2.4,-1.7,1.8)*(tom.r-.5);
    float cunha = dot(campo,vec3(.076,.016,-.052));
    float lombo = dot(campo,vec3(.047,-.009,.083));
    float fenda = abs(fract(cunha+.14*abs(fract(lombo)-.5))-.5);
    float corte = abs(fract(lombo+.3*fenda)-.5);
    float dobra = mix(fenda,corte,smoothstep(.35,.68,tom.b));
    float lado = smoothstep(.13,.16,dobra+.04*tom.g);
    float luz = dot(face,uSun.xyz)*.52+.34+tom.r*.54-.27+.115*lado+.055*veio-.076;
    float plano = .42*smoothstep(.15,.26,luz)+.34*smoothstep(.44,.55,luz)+.24*smoothstep(.68,.75,luz);
    vec3 k = mix(vec3(.30,.34,.414),vec3(.795,.678,.536),plano);
    k += (tom.g-.5)*.16+(pincel.r-.5)*.085-.04*(1.-veio)*smoothstep(.31,.6,tom.r)-.068*(1.-smoothstep(.0,.034,dobra))+.033*lado;
    float musgo = smoothstep(.53,.69,face.y*.44+tom.g*.57+pincel.g*.13-.035+.06*(1.-lado));
    k = mix(k,mix(vec3(.19,.36,.25),vec3(.59,.68,.283),plano),musgo*.9);
    c = mix(c,k*cloudShade(p),stone);
    n = normalize(mix(n,face,stone));
  }
  vec4 terreno = textureLod(uRoadTex,worldUV(p),0.);
  float batido = smoothstep(.16,.67,terreno.r+.25*(tuft.g-.5));
  vec3 ocre = mix(vec3(.76,.55,.37),vec3(.95,.83,.62),wash(lump.r*.52+tuft.g*.48,.49,.5));
  c = mix(c,ocre*cloudShade(p),batido*.56);
  if (p.y>20.) {
    float r=length((p-vec2(0.,23.))*vec2(.71,.92))+.087*sin(4.*p.x+p.y)+.065*cos(7.*p.y-2.*p.x)+.044*sin(9.*p.x+6.*p.y);
    c=mix(c,vec3(.34,.21,.128)+.24*(tuft.g-.5),1.-smoothstep(.97,1.35,r+.22*(lump.r-.5)));
  }
  if(abs(p.y)<15.6 && abs(p.y)>4.4 && apagou<1.) {
    float x=-2.72*sin((p.y-3.)*.285)*smoothstep(3.,7.,p.y)*(1.-smoothstep(12.,17.,p.y))+6.*smoothstep(3.,20.,-p.y);
    float d=marca(vec2(p.x-x,p.y))+.18*(tuft.g-.5);
    c*=1.+(1.-apagou)*(.18*(1.-smoothstep(.03,.17,abs(d-1.11)))-.54*(1.-smoothstep(.8,1.08,d)));
  }
  // O barro claro devolve mais luar do que a relva ao redor da trilha.
  vec3 terreno_lit = distante(c,vWorld);
  terreno_lit += vec3(0.081,0.071,0.043)*noite*batido;
  ALBEDO = linearizar(terreno_lit); NORMAL = normalize(mat3(VIEW_MATRIX)*n);
}
void light(){
 if(LIGHT_IS_DIRECTIONAL) DIFFUSE_LIGHT += mix(vec3(0.47,0.59,1.04),vec3(1.0),ATTENUATION);
}
