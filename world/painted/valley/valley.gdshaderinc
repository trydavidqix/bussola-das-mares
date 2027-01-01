// Portado de Shadeland, Copyright (c) 2026 Shikhar, licenca MIT
// Multiplicadores em RGB da luz diurna da ilha.
uniform vec3 luz_sol = vec3(1.);
uniform vec3 luz_ambiente = vec3(1.);
uniform vec3 luz_ceu = vec3(1.);
uniform float uTime = 6.0;
uniform vec4 uCamPos;
uniform vec4 uCamFwd;
uniform vec4 uFocus;
uniform vec4 uScreen;
uniform vec4 uLens;
uniform mat4 uView;
uniform mat4 uViewProj;
#define uBeat vec4(uTime/5.4)
vec3 linearizar(vec3 c) { return mix(c/12.92,pow(max((c+0.055)/1.055,vec3(0.0)),vec3(2.4)),step(vec3(0.04045),c)); }
const vec4 uSun = vec4(-0.43680957,0.809017003,-0.393305093,0.012695312);
const vec4 uSunCol = vec4(1.019999981,1.0,0.964999974,1.0);
const vec4 uShadeCol = vec4(0.699999988,0.720000029,0.879999995,1.0);
const vec4 uWind = vec4(0.829999983,0.560000002,0.825021565,265.900146484);
const vec4 uWave = vec4(0.0,5.400000095,0.300000012,0.419999987);
const vec4 uSea = vec4(1.0,1.0,1.0,1.0);
const vec4 uPaint = vec4(1.0,1.0,1.0,0.0);
const vec4 uWorld = vec4(102.4,0.009765625,512.0,-9.5);

uniform sampler2D uNoiseTex : filter_linear_mipmap, repeat_enable; // tileable: r,g smooth fbm in [0,1], b worley F1, a white noise
uniform sampler2D uDabTex : filter_linear_mipmap, repeat_enable;   // tileable brush dabs: r,g two independent patch values, b pigment rims, a bristle streaks
float hash11(float p) { p = fract(p * 0.1031); p *= p + 33.33; p *= p + p; return fract(p); }
float hash12(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
vec2 hash22(vec2 p) { vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973)); q += dot(q, q.yzx + 33.33); return fract((q.xx + q.yz) * q.zy); }
vec3 hash32(vec2 p) { vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973)); q += dot(q, q.yxz + 33.33); return fract((q.xxy + q.yzz) * q.zyx); }
// One texture tile spans 'metres'.
vec4 noiseAt(vec2 p, float metres) { return texture(uNoiseTex, p / metres); }
vec4 dabsAt(vec2 p, float metres) { return texture(uDabTex, p / metres); }
float vnoise(vec2 p) {
  vec2 i = floor(p), f = p - i;
  f = f * f * (3.0 - 2.0 * f);
  return mix(mix(hash12(i), hash12(i + vec2(1, 0)), f.x), mix(hash12(i + vec2(0, 1)), hash12(i + vec2(1, 1)), f.x), f.y);
}
mat2 rot2(float a) { float c = cos(a), s = sin(a); return mat2(vec2(c, -s),vec2( s, c)); }
float sat(float x) { return clamp(x, 0.0, 1.0); }

uniform sampler2D uCellTex : filter_linear_mipmap, repeat_enable; // tileable irregular cells, 24 to a tile: r distance to the border, g random per cell, ba place in the cell
// A piece of surface: plane coordinates in metres, how they change across the screen, and metres per pixel.
struct Patch { vec2 p; vec2 dx; vec2 dy; float px; };
Patch patchOf(vec2 p) {
  vec2 dx = dFdx(p), dy = dFdy(p);
  return Patch(p, dx, dy, max(sqrt(abs(dx.x * dy.y - dx.y * dy.x)), 1e-5));
}
// The plane that suits a face of a solid best. 'n' must be constant over a face or change slowly.
Patch patchOn(vec3 w, vec3 n) {
  vec3 a = abs(n), dx = dFdx(w), dy = dFdy(w);
  float px = max(sqrt(length(cross(dx, dy))), 1e-5);
  if (a.y > max(a.x, a.z)) return Patch(w.xz, dx.xz, dy.xz, px);
  if (a.x > a.z) return Patch(w.zy, dx.zy, dy.zy, px);
  return Patch(w.xy, dx.xy, dy.xy, px);
}
Patch stretched(Patch s, vec2 k) { return Patch(s.p * k, s.dx * k, s.dy * k, s.px); }
const mat2 TURN = mat2(vec2(0.80, 0.60),vec2( -0.60, 0.80));

// Brush dabs inside brush dabs. One tile of the coarsest copy spans 'top' metres, its marks are a third to a
// twenty-fifth of that. x, y: two independent tones around 0, about -0.5 to 0.5; z: pigment rims 0..1; w: bristles around 0.0
vec4 fineDabs(Patch s, float top) {
  float fit = log2(top / (s.px * 260.0)) * 0.4307; // copies shrink by five
  if (fit <= 0.0) return vec4(0);
  vec4 sum = vec4(0);
  mat2 m = mat2(vec2(1.,0.),vec2(0.,1.));
  float k = 1.0 / top, fade = min(fit, 1.0);
  for (int i = 0; i < 4; i++) {
    float left = fit - float(i);
    if (left <= 0.0) break;
    vec4 t = textureGrad(uDabTex, m * s.p * k + float(i) * 0.37, m * s.dx * k, m * s.dy * k) - vec4(0.5, 0.5, 0.0, 0.5);
    sum += t * smoothstep(0.0, 1.0, left) * (i == 0 ? 1.0 : 0.8);
    m = TURN * m;
    k *= 5.0;
  }
  return sum;
}

// Cells inside cells: cracks, crazed glaze, grains, bubbles, scales. The coarsest cells are 'size' metres wide, each
// copy is four times finer. x: lines 0..1, thin and lighter copy by copy; y: random tone per cell around 0;
// zw: slope of the cushioned cells, for light: dot(zw, direction to the light in the plane) is positive on the lit side.
vec4 fineCells(Patch s, float size, float line) {
  float fit = log2(size / (s.px * 5.0)) * 0.5;
  if (fit <= 0.0) return vec4(0);
  vec4 sum = vec4(0);
  mat2 m = mat2(vec2(1.,0.),vec2(0.,1.));
  float k = 1.0 / (size * 24.0);
  for (int i = 0; i < 4; i++) {
    float left = fit - float(i);
    if (left <= 0.0) break;
    float seen = smoothstep(0.0, 1.0, left), wide = size * exp2(-2.0 * float(i)) / s.px; // pixels per cell
    vec4 t = textureGrad(uCellTex, m * s.p * k + float(i) * 0.29, m * s.dx * k, m * s.dy * k);
    // Lines stay about as wide on screen as a fine pen, whatever the copy.
    float gap = t.r * wide / 1.8, pen = min(line, wide * 0.12);
    sum.x = max(sum.x, (1.0 - smoothstep(pen * 0.5, pen * 0.5 + 1.0, gap)) * seen * exp2(-0.6 * float(i)));
    sum.y += (t.g - 0.5) * seen * (i == 0 ? 1.0 : 0.7);
    sum.zw += (t.ba - 0.5) * m * smoothstep(0.55, 0.0, t.r) * seen;
    m = TURN * m;
    k *= 4.0;
  }
  return sum;
}

uniform sampler2D uHeightTex : filter_linear, repeat_disable; // r: terrain height (m)
uniform sampler2D uSurfTex : filter_linear, repeat_disable;   // rg: dh/dx, dh/dz; b: grass cover 0..1; a: bare rock 0..1
vec2 worldUV(vec2 xz) { return xz * uWorld.y + 0.5; }
// B-spline filtered height: no bilinear creases, so waterlines stay smooth at any zoom.
float heightAt(vec2 xz) {
  vec2 st = worldUV(xz) * uWorld.z - 0.5, i = floor(st), f = st - i, g = 1.0 - f;
  vec2 w0 = g * g * g / 6.0, w1 = (4.0 - 6.0 * f * f + 3.0 * f * f * f) / 6.0, w3 = f * f * f / 6.0, w2 = 1.0 - w0 - w1 - w3;
  vec2 a = w0 + w1, b = w2 + w3;
  vec2 p0 = (i + w1 / a - 0.5) / uWorld.z, p1 = (i + w3 / b + 1.5) / uWorld.z;
  return a.y * (a.x * textureLod(uHeightTex, p0, 0.0).r + b.x * textureLod(uHeightTex, vec2(p1.x, p0.y), 0.0).r)
       + b.y * (a.x * textureLod(uHeightTex, vec2(p0.x, p1.y), 0.0).r + b.x * textureLod(uHeightTex, p1, 0.0).r);
}
vec4 surfAt(vec2 xz) { return textureLod(uSurfTex, worldUV(xz), 0.0); }
// Rock tops from above (m), -100 where there is none.
uniform sampler2D uObjTex : filter_linear, repeat_disable;
float objectTop(vec2 xz) { return textureLod(uObjTex, worldUV(xz), 0.0).r; }
vec3 groundNormal(vec4 surf) { return normalize(vec3(-surf.x, 1.0, -surf.y)); }

uniform sampler2D uShoreTex : filter_linear, repeat_disable; // r: signed distance to the still waterline (m, + at sea); g: the same smoothed over ~6 m; b: exposure to open sea 0..1; a: foreshore slope (rise/run)
vec4 shoreAt(vec2 xz) { return textureLod(uShoreTex, worldUV(xz), 0.0); }
// Unit vector pointing out to sea.
vec2 seaward(vec2 xz) {
  float e = 1.5;
  vec2 g = vec2(shoreAt(xz + vec2(e, 0)).r - shoreAt(xz - vec2(e, 0)).r, shoreAt(xz + vec2(0, e)).r - shoreAt(xz - vec2(0, e)).r);
  return g / max(length(g), 1e-4);
}

const float SW_UP = 0.44;
const float SW_HOLD = 0.50, SW_DOWN = 0.86;
const float CREST_PACE = 2.5; // speed of an incoming crest (m/s)
const float SIZE_SEEN = 0.42; // breaker height at the default settings (m)
uniform sampler2D uRunTex : filter_linear, repeat_disable; // run-up height (m) along the traced beach: r highest reach, g the painted wave; b 1 while that beach exists

struct Swash {
  float level;  // water surface height at this point (m)
  float depth;  // level minus ground (m); > 0 where water covers the ground
  float behind; // distance seaward of the water edge (m); < 0 on the dry side
  float phase;  // 0..1 through the wave that currently owns the beach
  float index;  // that wave's integer index: seed per-wave variation with it
  float power;  // strength of the wave this point belongs to, the incoming one from its trough outward; see wavePower
  float crest;  // distance seaward of the NEXT wave's crest line (m); < 0 when the crest is still further out
  float crestAt; // how far from the beach that crest line currently runs (m)
  float wet;    // 0 dry sand .. 1 soaked
  float sheen;  // 1 on a fresh mirror-like film, fading as it soaks in
  float reach;  // ground height of the highest reach of the current or previous wave (m)
  float coord;  // distance seaward of the still waterline measured along the wave's path (m), with the lobes of the front; < 0 up the beach
  vec3 run;     // how far up the beach the previous, current and next wave climb (m, along the ground)
  vec3 front;   // coord of the fronts of those three waves
  float later;  // coord of the crest line of the wave after the next one
  float calm;   // 1 in the traced cove, where run-up and timing follow the painting
  vec4 shore;   // shoreAt(p)
};

// Fraction of the maximum run-up at phase x >= 0.0 Negative during the trough.
float excursion(float x) {
  if (x < SW_UP) return 1.0 - pow(max(1.0 - x / SW_UP, 0.0), 2.2);
  float down = 1.0 - pow(max(x - SW_HOLD, 0.0) / (SW_DOWN - SW_HOLD), 1.7);
  float h = sat(0.5 + (down + 0.35) / 0.3);
  return mix(-0.35, down, h) + 0.15 * h * (1.0 - h);
}
// Heavy (odd) and light waves take turns, 0.45 to 1.15; 0 and 1 are the ones in the painting.
float waveStrength(float k) {
  float r = hash11(k * 7.31), strong = mod(k, 2.0);
  return abs(k - 0.5) < 1.0 ? 1.0 : mix(0.45 + 0.40 * r * r, 0.85 + 0.30 * r, strong);
}
// Strength of wave k where the exposure is shoreAt(p).b, scaled by the wave settings: 0 on still water.
float wavePower(float k, float exposure) { return waveStrength(k) * exposure * uWave.w / SIZE_SEEN; }
float calmAt(vec2 p) {
  return textureLod(uRunTex,worldUV(p),0.0).b;
}
// Phase in periods. Waves come at uneven intervals, a longer one after each heavy wave; the clock slows down and speeds
// up but never stops. Around the island they arrive at different times, changing by less than 0.03 per metre: a crest
// covers 13.5 m in a period, so anything steeper would tear it or make it leap.
// y: the part of x by which this stretch of the traced beach is ahead of its neighbours.
vec2 waveClock(vec2 p) {
  vec2 r = p - vec2(15.7654,-89.3372);
  float calm = calmAt(p), drift = 0.20 * sin(dot(r, vec2(0.045, 0.054))) + 0.10 * sin(dot(r, vec2(-0.110, 0.075)));
  float beat = uBeat.x + -0.10144 + drift * (1.0 - calm);
  float phase = beat - 0.1 * cos(PI * (beat - 0.22)) - 0.045 * cos(2.32 * beat);
  if (calm <= 0.0) return vec2(phase, 0.0);
  // On the traced beach stretches of 2 to 4 m come early or late, others with every wave, and all in step at the painted
  // instant. The numbers were searched for a spread of 0.5 to 0.7 s within each of the first sixteen waves.
  float u = dot(r, normalize(vec2(1.0,0.18))), turn = beat - 1.00967;
  vec2 early = vec2(0.7 * sin(u * 0.88 + 1.43) + 0.3 * sin(u * 1.27 + 2.39), 0.7 * sin(u * 0.80 + 2.56) + 0.3 * sin(u * 1.19 + 3.05));
  float ahead = 0.06 * calm * (1.0 - exp(-4.0 * turn * turn)) * dot(early, vec2(cos(turn * 1.63), sin(turn * 1.63)));
  return vec2(phase + ahead, ahead);
}
float wavePhase(vec2 p) { return waveClock(p).x; }
// Maximum run-up height of wave k above sea level (m).
float runup(float k, vec2 p, float exposure) {
  float lobes = textureLod(uNoiseTex, p / 34.0 + k * 0.371, 6.0).g, strength = waveStrength(k);
  float open = uWave.z * exposure * (0.45 + 0.6 * strength) * (0.55 + 0.9 * lobes);
  float calm = calmAt(p);
  if (calm <= 0.0) return open;
  // Waves 0 and 1 are the ones in the painting; the others stay inside the same wet border.
  vec4 traced = textureLod(uRunTex,worldUV(p),0.0);
  float own = k == 1.0 ? traced.g : traced.r * (1.0 - 0.5 * max(1.0 - strength, 0.0) - 0.34 * abs(lobes - 0.5) * min(abs(k - 0.5) - 0.5, 1.0));
  return mix(open, own * exposure * uWave.z / 0.3, calm);
}
// Position (coord) of a wave front of the given age in periods; run = its climb in metres.
float frontAt(float age, float run) {
  if (age >= 0.0) return -run * excursion(age);
  // Over the last stretch the crest eases from its pace at sea to the pace of the climb, so it does not jerk at the waterline.
  float pace = uWave.y * CREST_PACE, ease = max(age + 0.15, 0.0) / 0.15;
  return -age * pace + (pace - run * 5.0) * age * ease * ease;
}

// How far the crest line of wave k lags behind an even one (m, < 0 where it leads) while it stands at coord 'at': a soft
// meander of its own, which it carries along and loses as it runs in, where the lobes of the beach take over.
float meander(float k, vec2 p, float calm, float at) {
  float grown = smoothstep(0.0, 3.5, at), bow = 0.0;
  if (grown <= 0.0) return 0.0;
  vec2 turn = hash22(vec2(k, 8.1)) * TAU;
  if (calm > 0.0) {
    float u = dot(p - vec2(15.7654,-89.3372), normalize(vec2(1.0,0.18)));
    u += 0.9 * sin(u * 0.37 + turn.y);
    bow = calm * (0.25 * sin(u * 0.50 + turn.x) + 0.17 * sin(u * 1.03 + turn.y) + 0.06 * sin(u * 2.3 + turn.x * 3.0));
  }
  // Elsewhere it is read in place: carried back to a curved shore it would fan out into rays.
  if (calm < 1.0) bow += (1.0 - calm) * 1.8 * (textureLod(uNoiseTex, p / 60.0 + turn, 3.0).r - 0.5);
  return bow * grown;
}

// Lobes on lobes along the front (m, > 0 where it leads): x where they come to rest, y how far the finer ones are ahead of or
// behind that while the wave runs up. They sit on the nearest point of the waterline, so they ride up with the front.
// px: metres per pixel; a size is drawn once it covers some thirty pixels. The traced beach has its own large ones.
vec2 frontLobes(vec2 p, vec4 shore, float x, float calm, float px) {
  vec3 seen = smoothstep(vec3(0.048, 0.0105, 0.0034), vec3(0.020, 0.005, 0.0014), vec3(px));
  seen.x *= 1.0 - calm;
  if (max(seen.x, seen.y) <= 0.0 || shore.r > 4.0 || shore.r < -8.0) return vec2(0.0);
  vec2 rim = p - seaward(p) * shore.r;
  // Sixteen cells to a tile: round tips, narrower bays between them that never cut in deep.
  vec3 cell = vec3(textureLod(uNoiseTex, rim / 19.2, 0.0).b, textureLod(uNoiseTex, rim / 4.8 + 0.37, 0.0).b, textureLod(uNoiseTex, rim / 1.28 + 0.71, 0.0).b);
  vec3 lobe = (exp(-2.0 * cell * cell) - 0.6) * vec3(0.26, 0.100, 0.034) * seen;
  // Here lively, there quiet.
  vec2 lively = textureLod(uNoiseTex, rim / 9.7, 3.0).rg;
  lobe.yz *= smoothstep(0.40, 0.62, lively.r) + 0.4;
  float rush = 1.0 - smoothstep(0.1, 0.3, abs(fract(x + 0.35) - 0.5));
  return vec2(lobe.x + lobe.y + lobe.z, rush * dot(lobe.yz, smoothstep(0.3, 0.7, lively.gr) * 1.4 - 0.7));
}

Swash swashAt(vec2 p, float ground) {
  Swash s;
  vec4 shore = shoreAt(p);
  vec2 clock = waveClock(p);
  float k = floor(clock.x), x = clock.x - k, sea = uWave.x;
  float a0 = runup(k, p, shore.b), a1 = runup(k - 1.0, p, shore.b), a2 = runup(k - 2.0, p, shore.b), an = runup(k + 1.0, p, shore.b);
  float slope = max(shore.a, 0.05);
  s.shore = shore;
  s.calm = calmAt(p);
  s.phase = x;
  s.index = k;
  // Heights measure the beach face, the distance field takes over offshore, and its smoothed copy far out. On a terrace or
  // behind a ridge height says little about the way there: distance keeps a front from crossing such ground in one leap.
  // The traced beach is even up to where the painted waves reach, 0.28 m.
  float high = ground - sea, up = high / slope, land = 1.0 - smoothstep(0.0, 0.8, shore.r);
  float even = s.calm * smoothstep(0.36, 0.30, high);
  up = max(up, mix(up, -shore.r, 0.7 * (1.0 - even)));
  float px = distance(uCamPos.xyz, vec3(p.x, ground, p.y)) * 2.0 * uCamFwd.w * uScreen.w;
  vec2 lobes = frontLobes(p, shore, x, s.calm, px) * smoothstep(4.0, 1.0, shore.r);
  if (even * land > 0.0 && lobes != vec2(0.0)) {
    // Where the traced front lies flat or runs askew to the waterline the lobes would stretch and fold over.
    vec2 aside = normalize(vec2(1.0,0.18)) * 0.15;
    vec2 tilt = surfAt(p).rg - normalize(vec2(1.0,0.18)) * (runup(k, p + aside, shore.b) - runup(k, p - aside, shore.b)) / 0.3 * max(excursion(x), 0.0);
    float fall = length(tilt), square = sat(-dot(tilt, seaward(p)) / max(fall, 1e-4));
    lobes *= mix(1.0, min(fall / slope, 1.0) * square * square, even * land);
  }
  float still = mix(mix(shore.r, -up, land), shore.g, smoothstep(1.0, 3.5, shore.r)) + lobes.x, rise = max(-still, 0.0) * slope;
  // Out at sea a crest is one long line: there the coordinate takes back what the clock is ahead, and the beach gets its
  // uneven arrival only as the wave runs in.
  s.coord = still + lobes.y - clock.y * uWave.y * CREST_PACE * smoothstep(0.0, 3.0, shore.r);
  // Water there is a film that follows the ground.
  float lift = land * (high - up * slope) + lobes.x * slope;
  s.run = vec3(a1, a0, an) / slope;
  s.front = vec3(frontAt(x + 1.0, s.run.x), frontAt(x, s.run.y), frontAt(x - 1.0, s.run.z));
  s.later = frontAt(x - 2.0, s.run.z);
  // Only what a crest changes around it needs its exact line.
  if (abs(s.coord - s.front.z) < 10.0) s.front.z += meander(k + 1.0, p, s.calm, s.front.z);
  if (abs(s.coord - s.later) < 10.0) s.later += meander(k + 2.0, p, s.calm, s.later);
  // Whichever wave is highest owns the edge, so nothing jumps when k advances.
  float edge = min(min(s.front.x, s.front.y), s.front.z);
  // Only the swash follows the edge; the sea beyond keeps its level while waves come and go.
  s.level = sea + lift + lobes.y * slope - edge * slope * (1.0 - smoothstep(0.0, 3.0 + abs(edge), s.coord - max(edge, 0.0)));
  s.depth = s.level - ground;
  s.behind = s.coord - edge;
  s.crestAt = s.front.z;
  s.crest = s.coord - s.crestAt;
  s.power = wavePower(s.crest > -1.5 ? k + 1.0 : k, shore.b);
  float top0 = x < SW_UP ? max(a0 * excursion(x), 0.0) : a0;
  float soft = 0.012 + 0.02 * slope;
  float w0 = smoothstep(-soft, soft, top0 - rise), w1 = smoothstep(-soft * (1.0 + 2.0 * x), soft * (1.0 + 2.0 * x), a1 - rise), w2 = smoothstep(-soft * 3.0, soft * 3.0, a2 - rise);
  // Older borders dry out during the period, so they are gone by the time their wave drops out of the count.
  s.wet = max(w0, max(w1 * mix(1.0, 0.55, x), w2 * 0.55 * (1.0 - x)));
  // A light wave does not reach the border its heavy forerunner left, which only dries back a little.
  s.reach = sea + lift + max(top0, mix(max(a1, a2 * 0.85), max(a0, a1 * 0.85), smoothstep(0.55, 1.0, x)));
  float bare = SW_HOLD + (SW_DOWN - SW_HOLD) * pow(sat(1.0 - rise / max(a0, 1e-3)), 1.0 / 1.7);
  float since = x > bare ? x - bare : x + 1.0 - (SW_HOLD + (SW_DOWN - SW_HOLD) * pow(sat(1.0 - rise / max(a1, 1e-3)), 1.0 / 1.7));
  s.sheen = s.wet * (1.0 - smoothstep(0.0, 0.55, max(since, 0.0)));
  return s;
}
// Surface height the incoming crest adds (m): a hump that steepens on its shoreward side, peaks a few metres out and
// collapses into the swash at the waterline. Heavy waves rise far out, light ones close in,
// none in sheltered water. exposure = shoreAt(p).b.
float crestLift(Swash s, float exposure) {
  float power = wavePower(s.index + 1.0, exposure) * smoothstep(0.1, 0.6, exposure), far = clamp(11.5 * power, 3.0, 0.92 * uWave.y * CREST_PACE);
  float env = smoothstep(far, far * 0.4, s.crestAt) * smoothstep(0.0, 2.2, s.crestAt) * (1.0 - 0.15 * s.calm);
  return SIZE_SEEN * power * env * (s.crest < 0.0 ? 1.0 - smoothstep(0.0, 0.9, -s.crest) : exp(-s.crest / 2.2));
}

const vec3 SEA_RIM = vec3(0.36, 0.57, 0.75); // the sea where it meets the sky, paled by the air
// Clear watercolour sky by height above the horizon: cream, pale turquoise, medium blue.
vec3 skyWash(float h) {
  vec3 c = mix(vec3(0.915, 0.93, 0.905), vec3(0.80, 0.895, 0.905), smoothstep(0.0, 0.13, h));
  c = mix(c, vec3(0.60, 0.795, 0.895), smoothstep(0.08, 0.28, h));
  c = mix(c, vec3(0.44, 0.69, 0.865), smoothstep(0.22, 0.50, h));
  return mix(c, vec3(0.32, 0.57, 0.80), smoothstep(0.45, 1.0, h));
}
// Painted sky colour for a world-space direction, softened for reflections: wash, blurred clouds, sun glow.
vec3 skyColor(vec3 dir) {
  float h = max(dir.y, 0.0);
  float n = textureLod(uNoiseTex, dir.xz / (h + 0.35) * 0.17 + uTime * 0.0006, 2.0).g;
  vec3 c = mix(skyWash(h), vec3(0.955, 0.945, 0.925), smoothstep(0.50, 0.68, n) * 0.6 * min(uSea.w, 1.4));
  return c + vec3(0.10, 0.07, 0.02) * pow(sat(dot(dir, uSun.xyz)), 12.0);
}
// Drifting cloud shadow on the ground or sea at xz: 1 in full sun, about 0.8 under a cloud.
float cloudShade(vec2 xz) {
  // The offset keeps the hero beach in the sun for the first minutes.
  vec2 p = xz + vec2(340.0, 120.0) + uTime * vec2(1.3, 0.8);
  return 1.0 - 0.2 * min(uSea.w, 1.5) * smoothstep(0.56, 0.72, textureLod(uNoiseTex, p / 420.0, 0.0).g);
}

// Three flat washes split at 0.34 and 0.68 of v; wob in [-1,1] breaks the borders like a dry brush.
vec3 washes(vec3 shade, vec3 mid, vec3 light, float v, float wob) {
  v += wob * 0.16;
  return mix(mix(shade, mid, smoothstep(0.29, 0.39, v)), light, smoothstep(0.62, 0.74, v));
}
// Applies the warm sun tint or the cool shade tint to a painted colour.
vec3 sunTint(vec3 c, float lit) { return c * mix(mix(vec3(1.0), uShadeCol.rgb, uShadeCol.w), uSunCol.rgb, lit); }

float airAt(vec3 w, float z) {
  float beyond = z - uFocus.w * 1.03 - 2.0;
  if (beyond <= 0.0) return 0.0;
  float t = (1.0 - exp(-beyond / 115.0)) * 4.4 + (textureLod(uNoiseTex, (w.xz + w.y * 0.6) / 85.0, log2(z * uCamFwd.w * uScreen.w * 12.0)).g - 0.5) * 1.6;
  float steps = floor(t) + smoothstep(0.2, 0.8, fract(t));
  // The open slope of the first metres keeps the air from starting with a line, and the seabed keeps the colours of the sea.
  return max(steps, 0.0) * 0.128 * smoothstep(0.0, 25.0, beyond) * smoothstep(-0.4, 0.1, w.y - uWave.x);
}
vec3 distante(vec3 c,vec3 p){
 float air=airAt(p,dot(p-uCamPos.xyz,uCamFwd.xyz));
 air=max(air,.48*smoothstep(14.,88.,length(p-uCamPos.xyz))*(1.-smoothstep(25.,50.,uCamPos.y)));
 float l=dot(c,vec3(0.3,0.59,0.11));
 air*=1.0-0.5*smoothstep(0.72,0.9,l);
 c=mix(c,l*vec3(0.82,1.04,1.06),min(air*mix(0.7,1.5,smoothstep(0.0,0.08,c.g-c.r)),0.8));
 float dia = smoothstep(0.25,0.78,l);
 return mix(c*mix(luz_ambiente,luz_sol,dia),vec3(0.663,0.769,0.761)*luz_ceu,air);
}
