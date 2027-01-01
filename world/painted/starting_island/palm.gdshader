// Portado de Shadeland, Copyright (c) 2026 Shikhar, licenca MIT
shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#include "res://world/painted/starting_island/island.gdshaderinc"
#include "res://world/painted/plants/field.gdshaderinc"
varying vec3 vPos;
varying vec3 vGeo;
varying vec3 vRound;
varying vec4 vUv;
varying float vRise;
varying vec4 vGround;
varying vec4 vPart;
varying vec4 vLook;
varying float vSize;
varying vec2 vPlain;

uniform vec3 uHead;
uniform float uSupple;
vec3 swayed(vec3 shape,vec3 aNormal,vec4 aFlex,vec4 aPart,vec4 iLook,vec4 iPlace,mat3 giro) {
  // Gusts travel over the island along the wind.
  float gust = uTime - dot(iPlace.xz, uWind.xy) * 0.11, phase = iLook.y * TAU, own = aPart.y * TAU;
  vec3 p = shape;
  if (aFlex.y > 0.0) {
    vec3 q = p - uHead;
    float a = uWind.z * uSupple * aFlex.y * (0.055 * sin(gust * 1.7 + own + phase) + 0.03 * sin(gust * 3.1 + own * 2.3));
    vec3 axis = vec3(-sin(aFlex.w), 0.0, cos(aFlex.w));
    p += cross(axis, q) * a - q * a * a * 0.5;
  }
  // Seen from afar trunks are drawn thicker than they are.
  if (aPart.x == 0.0) p += aNormal * aFlex.z * 0.3 * uPaint.w;
  else p += aNormal * aFlex.z * uWind.z * 0.0045 * sin(gust * 7.3 + aPart.z * 23.0 + aFlex.x * 6.0 + phase);
  p = giro*p;
  float h = aPart.x == 0.0 ? min(shape.y, uHead.y) : uHead.y;
  float push = 0.022 + 0.02 * sin(gust * 1.05 + phase) + 0.007 * sin(gust * 2.3 + phase * 1.7);
  p.xz += uWind.xy * uWind.z * (h * h * push + uSupple * aFlex.y * (0.022 + 0.02 * sin(gust * 1.4 + own * 0.5 + phase)));
  vec3 world = iPlace.xyz + p * iPlace.w;
  // The foot of a trunk and all around it follow the slope.
  float low = aPart.x != 0.0 ? 0.0 : aPart.z > 0.5 ? 1.0 : smoothstep(0.1, 0.02, p.y);
  if (low > 0.0) world.y += low * (heightAt(world.xz) - iPlace.y);
  return world;
}
void vertex(){
 float s=length(MODEL_MATRIX[0].xyz);
 mat3 giro=mat3(MODEL_MATRIX)/s;
 vLook=INSTANCE_CUSTOM;
 vPart=CUSTOM0;
 vSize=s;
 vPos=swayed(VERTEX,NORMAL,CUSTOM1,CUSTOM0,vLook,vec4(MODEL_MATRIX[3].xyz,s),giro);
 vGeo=giro*NORMAL;
 vRound=giro*normalize(VERTEX-uHead+vec3(0.0,0.05,0.0));
 vRise=CUSTOM0.x==0.0?vPos.y-heightAt(vPos.xz):1.0;
 vGround=vec4(0.965,0.85,0.67,0.0);
 float size=s/(2.0*uCamFwd.w*distance(uCamPos.xyz,vPos));
 vPlain=step(1.2,uSupple)*vec2(smoothstep(0.5,0.14,size),smoothstep(0.1,0.045,size));
 vUv=vec4(UV,CUSTOM1.x,1.0);
 VERTEX=transpose(giro)*(vPos-MODEL_MATRIX[3].xyz)/s;
}
const vec3 PALE = vec3(0.830, 0.820, 0.520);
const vec3 CLARO = vec3(0.715, 0.740, 0.365);
const vec3 MID = vec3(0.490, 0.605, 0.285);
const vec3 SHADE = vec3(0.290, 0.435, 0.255);
const vec3 COOL = vec3(0.300, 0.455, 0.350);
const vec3 DEEP = vec3(0.165, 0.295, 0.205);
const vec3 GLOW = vec3(0.600, 0.710, 0.310);
const vec3 OCHRE = vec3(0.790, 0.640, 0.330);
const vec3 UMBER = vec3(0.620, 0.455, 0.230);
const vec3 INK = vec3(0.200, 0.165, 0.130);

// Long brush strokes side by side, one or more to a lane: fibres, veins, threads. 'q': lanes across, strokes along;
// 'w': how much of each a pixel covers; lanes repeat after 'wrap'. x: tone of the stroke around 0; y: thin splits 0..1;
// z: relief, positive on the left flank of a stroke. All fade out before they get narrower than two pixels.
vec3 strands(vec2 q, vec2 w, float wrap, float seed) {
  float seen = smoothstep(0.45, 0.16, w.x) * smoothstep(0.6, 0.2, w.y);
  if (seen <= 0.0) return vec3(0);
  float lane = mod(floor(q.x), wrap), a = hash12(vec2(lane, seed));
  float y = q.y * (0.6 + 0.8 * a) + a * 31.0, e = fract(y);
  vec3 k = hash32(vec2(lane + 7.0 * seed, floor(y)));
  float lens = sqrt(4.0 * e * (1.0 - e)), wide = (0.16 + 0.34 * k.x) * lens, d = fract(q.x) - 0.5 - (k.y - 0.5) * 0.4;
  float body = smoothstep(wide + w.x * 0.6, wide - w.x * 0.6, abs(d));
  float slit = smoothstep(w.x * 0.9, w.x * 0.2, abs(d + 0.3 * wide) - min(0.07 * lens * k.z, 0.5 * w.x)) * step(0.62, k.y) * smoothstep(0.0, 0.3, lens - 0.4);
  return vec3(body * (k.z - 0.5) * 2.0, slit, -body * clamp(d / max(wide, 0.02), -1.0, 1.0)) * seen;
}

// Strands, finer strands on them and finer ones again.
vec3 fibres(vec2 q, vec2 w, float wrap, float seed) {
  vec3 sum = vec3(0);
  float k = 1.0;
  for (int i = 0; i < 3; i++) {
    vec3 s = strands(vec2(q.x, q.y * sqrt(k)) * vec2(k, 1.0), vec2(w.x * k, w.y * sqrt(k)), wrap * k, seed + float(i) * 13.0);
    sum = vec3(sum.x + s.x * (1.0 - 0.22 * float(i)), max(sum.y, s.y * (1.0 - 0.25 * float(i))), sum.z + s.z * (1.0 - 0.22 * float(i)));
    k *= 4.0;
  }
  return sum;
}

// Threads over and under each other in two slanting directions. x: tone around 0, y: dark gaps 0..1.0
vec2 weave(vec2 q, float w, float seed) {
  vec2 d = vec2(q.x + q.y, q.x - q.y), n = floor(d), f = fract(d) - 0.5;
  bool over = mod(n.x + n.y, 2.0) < 1.0;
  // The upper thread runs along the other axis of the slanted grid.
  vec2 g = over ? f : f.yx, along = over ? d : d.yx;
  float seen = smoothstep(0.5, 0.2, w), h = hash12(vec2(over ? n.x : n.y, seed + (over ? 0.0 : 57.0)));
  float gap = smoothstep(0.33 - w, 0.33 + w, abs(g.x)) * smoothstep(0.33 - w, 0.33 + w, abs(g.y));
  vec3 fine = strands(vec2(along.x * 5.0, along.y * 0.6), vec2(w * 5.0, w), 997.0, seed);
  float tone = 0.5 * (h - 0.5) - 0.5 * smoothstep(0.18, 0.5, abs(g.x)) + 0.22 * step(g.x, 0.0) + 0.35 * fine.x + 0.15 * fine.z;
  return vec2(tone, gap) * seen;
}

// Uneven torn edge: 1 beyond 'end', with teeth as wide as the lanes of q and smaller ones on them.
bool torn(float t, float end, float q) { return t > end - 0.16 * hash11(floor(q)) - 0.07 * hash11(floor(q * 4.0) + 9.0); }

vec3 matting(vec2 q, float w, float seed, float v, float wob, out float gap) {
  vec2 cloth = weave(q, w, seed);
  gap = cloth.y;
  vec3 c = washes(vec3(0.370, 0.255, 0.200), vec3(0.620, 0.440, 0.275), vec3(0.820, 0.650, 0.425), v + 0.42 * cloth.x, wob * 0.5);
  return mix(c, vec3(0.215, 0.150, 0.140), gap * 0.85);
}

vec3 bark(float ring, float round, float v, float wob, vec2 w, float seed, vec4 dab) {
  float px = w.x, bare = ring;
  // Ring strokes of the brush tip: crowded in some places, missing in others, each on its own part of the trunk.
  ring += 0.8 * sin(ring * 0.55 + seed * 40.0) + 0.35 * sin(ring * 1.7 + seed * 90.0);
  // Scars of shed fronds: wavy steps of uneven height, a lit lip above, its shade below, finer steps in between.
  float near = smoothstep(0.09, 0.025, px), crease = 0.0, busy = mix(0.45, 1.1, smoothstep(-0.12, 0.16, dab.y));
  // Always rising along the trunk, or a scar would curl back on itself.
  float rise = bare + 0.5 * sin(bare * 0.55 + seed * 40.0) + 0.10 * sin(bare * 1.7 + seed * 90.0)
    + 0.12 * sin(round * TAU + bare * 0.9 + seed * 30.0) + 0.04 * sin(round * 3.0 * TAU + bare * 2.3) + 0.09 * dab.x;
  for (int i = 0; i < 2; i++) {
    float r = rise * (i == 0 ? 1.0 : 3.7) + float(i) * 0.4 * sin(round * 2.0 * TAU + bare), n = floor(r), f = r - n, wr = px * (i == 0 ? 1.0 : 3.7);
    vec3 k = hash32(vec2(n, floor(seed * 97.0) + float(i) * 31.0));
    float part = smoothstep(-0.15, 0.35, sin((round + k.x) * TAU) + (i == 0 ? 0.8 : -0.1) + 2.0 * dab.x) * smoothstep(0.4, 0.15, wr) * near;
    float lip = smoothstep(0.10, 0.10 - max(wr, 0.02), f) * smoothstep(0.0, max(wr, 0.015), f), under = smoothstep(0.86 + 0.08 * k.y, 1.0, f);
    v += part * (i == 0 ? 1.0 : 0.6) * (0.16 * lip - 0.14 * under + 0.10 * (k.z - 0.5));
    crease = max(crease, part * smoothstep(1.6, 0.5, min(f, 1.0 - f) / max(wr, 1e-4)) * (i == 0 ? 0.8 : 0.5));
  }
  // Fibres run from scar to scar.
  vec3 hair = fibres(vec2(round * 28.0 + 0.5 * sin(bare * 1.3 + round * 2.0 * TAU) + 0.5 * dab.y, bare * 1.6), vec2(w.y * 28.0, px * 1.6), 28.0, floor(rise) * 3.0 + floor(seed * 60.0));
  v += busy * near * (0.15 * hair.x + 0.07 * hair.z) + 0.16 * dab.y * near;
  vec3 c = washes(vec3(0.520, 0.420, 0.415), vec3(0.735, 0.630, 0.510), vec3(0.870, 0.785, 0.630), v, wob * 0.5);
  // Weathered grey and rosy patches.
  c = mix(c, c * vec3(0.93, 0.97, 1.05), smoothstep(0.02, 0.10, dab.x) * near * 0.8);
  c = mix(c, c * vec3(1.05, 0.97, 0.88), smoothstep(-0.02, -0.10, dab.x) * near * 0.8);
  c = mix(c, c * vec3(0.56, 0.47, 0.50), max(crease * 0.7, hair.y * 0.75 * busy * near));
  // Pale lichen, larger spots and their spawn.
  for (int i = 0; i < 2; i++) {
    float k = i == 0 ? 1.0 : 4.0;
    vec2 q = vec2(round * 13.0, bare * 2.1) * k + float(i) * vec2(0.0, 0.37), n = floor(q);
    vec4 h = vec4(hash32(vec2(mod(n.x, 13.0 * k), n.y + float(i) * 77.0)), hash12(n.yy + seed * 31.0));
    float wl = max(w.y * 13.0, px * 2.1) * k, wide = (0.07 + 0.17 * h.z * h.z) * step(1.12, fract(h.z * 7.7 + h.x) + 0.26 * sin(bare * 0.8 + seed * 50.0 + round * TAU));
    float r = length((fract(q) - 0.3 - 0.4 * h.xy) * vec2(1.0, 0.7 + 0.6 * h.w)) + (1.7 * dab.y + 1.3 * dab.x + 0.5 * dab.w) * wide + 0.10 * dab.y;
    float spot = smoothstep(wide + wl * 0.5, wide - wl * 0.5, r) * step(0.01, wide) * smoothstep(0.35, 0.12, wl);
    vec3 pale = mix(vec3(0.800, 0.815, 0.690), vec3(0.880, 0.850, 0.740), h.x) * mix(0.70, 1.0, smoothstep(0.36, 0.62, v));
    c = mix(c, mix(pale, pale * vec3(0.88, 0.92, 0.86), smoothstep(0.6, 0.5, r / max(wide, 0.01)) * step(0.5, h.y)), spot * 0.85);
  }
  float ink = 0.0, pen = max(px * 0.8, 0.05);
  for (int k = 0; k < 2; k++) {
    float bow = ring * (k == 1 ? 0.6 : 1.0) + float(k) * 0.37 + 0.16 * sin(round * TAU + float(k) * 2.1), n = floor(bow);
    vec4 h = vec4(hash32(vec2(n, float(k) * 17.0 + 5.0 + floor(seed * 50.0))), hash11(n * 7.7 + float(k)));
    float span = mix(0.08, 0.34, h.y * h.y), d = abs(fract(round - h.x) - 0.5) / span;
    float body = (1.0 - smoothstep(0.3, 1.0, d)) * (0.5 + h.z), y = abs(fract(bow) - 0.3 - 0.4 * h.w);
    ink = max(ink, smoothstep(pen * 1.7, pen * 0.5, y / max(body, 0.01)) * step(0.05, body) * smoothstep(0.25, 0.8, h.z));
  }
  // Close up the scars have a form of their own and the strokes sink back into it.
  return mix(c, vec3(0.330, 0.235, 0.200), ink * mix(0.62, 0.16, near) * (1.0 - smoothstep(0.3, 0.7, px)));
}

// Greens from the deepest shade to sun on a leaf; 'cool' turns the shade toward blue.
vec3 greens(float v, float cool) {
  vec3 c = mix(DEEP, mix(SHADE, COOL, cool), smoothstep(0.13, 0.21, v));
  c = mix(c, MID, smoothstep(0.34, 0.42, v));
  c = mix(c, CLARO, smoothstep(0.54, 0.63, v));
  return mix(c, PALE, smoothstep(0.80, 0.92, v) * 0.8);
}

void fragment() {
  int kind = int(vPart.x + 0.5);
  vec3 eye = normalize(uCamPos.xyz - vPos), geo = normalize(vGeo), mass = normalize(vRound);
  // Leaves have an upper face: geo points out of it, even when its underside is what we see.
  bool under = dot(geo, eye) < 0.0;
  float day = dot(geo, uSun.xyz);
  if (under) geo = -geo;
  float seed = vLook.y, id = fract(vPart.y * 0.83 + seed * 7.31), own = fract(vPart.y * 3.7 + seed);
  float wob = dabsAt(vec2(vPos.x + vPos.z * 0.6, vPos.y - vPos.z * 0.3) + seed * 5.0, 2.6 + 6.0 * uPaint.w).r * 2.0 - 1.0;
  float facing = dot(geo, uSun.xyz), ink = 0.5;
  // Round things turn away from the light across the picture too, as a painter models them.
  vec3 right = vec3(VIEW_MATRIX[0].x, VIEW_MATRIX[1].x, VIEW_MATRIX[2].x);
  float model = dot(geo, right) * clamp(dot(uSun.xyz, right) * 4.0, -1.0, 1.0);
  vec3 c, n = mass;
  // Derivatives and mipmapped reads come before the branches.
  vec2 uvx = dFdx(vUv.xy), uvy = dFdy(vUv.xy), w = abs(uvx) + abs(uvy);
  vec3 posx = dFdx(vPos), posy = dFdy(vPos);
  // Sunward slope of the direction in which vUv.x grows: which flank of a folded leaflet or a vein is lit.
  vec3 across = (posx * uvy.y - posy * uvx.y) * sign(uvx.x * uvy.y - uvy.x * uvx.y);
  float flank = clamp(1.6 * dot(across, uSun.xyz) / max(length(across), 1e-6), -1.0, 1.0);
  // The paint of each part lies on its own unrolled surface.
  vec2 sheet = kind == 0 || kind == 5 ? vec2(vUv.y * 1.5, vUv.x * 0.24) : kind == 1 ? vec2(vUv.x * 0.021, vUv.y * 0.1) * vSize : kind == 4 ? vec2(vUv.x * 0.027, vUv.y * 0.13) * vSize : vec2(vUv.y, vUv.x) * 0.3;
  mat2 grow = kind == 0 || kind == 5 ? mat2(vec2(0.0, 0.24),vec2( 1.5, 0.0)) : kind == 1 ? mat2(vec2(0.021, 0.0),vec2( 0.0, 0.1)) * vSize : kind == 4 ? mat2(vec2(0.027, 0.0),vec2( 0.0, 0.13)) * vSize : mat2(vec2(0.0, 0.3),vec2( 0.3, 0.0));
  Patch s = Patch(sheet, grow * uvx, grow * uvy, max(sqrt(length(cross(posx, posy))), 1e-5));
  vec4 dab = fineDabs(stretched(s, kind == 0 ? vec2(1.0, 0.5) : vec2(1.0)), kind == 0 ? 0.75 : 0.4);
  bool gone = false;

  if (kind == 0 && vPart.z > 1.5) {
    // Heaped ground: a crisp patch_ of shade against the trunk, then loose crumbs that lose themselves.
    float lit = 1.0, t = vUv.x + 0.9 * dab.x + 0.25 * wob;
    c = vGround.rgb * (1.0 + 0.10 * dab.y + 0.12 * (facing - uSun.y));
    c = mix(c, c * vec3(0.80, 0.76, 0.79), smoothstep(0.95, 0.85, t - 0.5 * model));
    // Shade as cool as on the sand or the turf around it.
    c = mix(c * mix(vec3(0.74, 0.84, 1.09), vec3(1.0), lit), meadowShade(c, lit), vGround.a);
    gone = t > 1.5;
    n = geo;
    ink = 0.0;
    id = fract(seed * 5.17 + 0.11);
  } else if (kind == 0 || kind == 5) {
    float lit = 1.0, v = (0.60 + 0.10 * uPaint.w + 0.14 * facing + 0.40 * model) * mix(0.86, 1.0, lit);
    float foot = smoothstep(0.16, 0.0, vRise + 0.10 * wob + 0.12 * dab.x);
    if (kind == 0) {
      if (vPart.z > 0.5) {
        // Roots: fibres along them, no rings.
        vec3 hair = fibres(vec2(vUv.y * 7.0, vUv.x * 2.0), vec2(w.y * 7.0, w.x * 2.0), 7.0, floor(seed * 60.0));
        v += 0.16 * hair.x + 0.08 * hair.z + 0.16 * dab.y;
        c = washes(vec3(0.500, 0.400, 0.385), vec3(0.690, 0.575, 0.465), vec3(0.845, 0.740, 0.580), v, wob * 0.5);
        c = mix(c, c * vec3(0.56, 0.47, 0.50), hair.y * 0.7);
      } else {
        c = bark(vUv.x, vUv.y, v, wob, w, seed, dab);
        // Fibre mats wrap the head.
        float gap;
        vec3 wrap = matting(vec2(vUv.y * 24.0, vUv.x * 3.0), max(w.y * 24.0, w.x * 3.0), 3.0, v - 0.12, wob, gap);
        c = mix(c, wrap, smoothstep(0.915, 0.925, vUv.z + 0.02 * dab.x + 0.008 * sin(vUv.y * TAU * 5.0)) * smoothstep(0.05, 0.02, w.x));
      }
      // Light bounced off the sand warms the sunny edge.
      c = mix(c, vec3(0.930, 0.740, 0.500), 0.55 * smoothstep(0.55, 0.25, abs(dot(geo, eye))) * smoothstep(0.45, 0.65, v));
    } else {
      // Overlapping leaf bases.
      vec2 g = vec2(vUv.y * 7.0 + 0.5 * mod(floor(vUv.x), 2.0), vUv.x);
      vec2 f = fract(g);
      float edge = f.y - (1.0 - abs(f.x * 2.0 - 1.0) * 0.75);
      c = washes(vec3(0.420, 0.300, 0.230), vec3(0.610, 0.445, 0.315), vec3(0.790, 0.620, 0.440), v + 0.12 * edge, wob);
      c = mix(c, INK, 0.75 * smoothstep(0.12, 0.0, abs(edge)));
    }
    c = mix(c, vec3(0.300, 0.230, 0.200), mix(0.8, 0.3, smoothstep(0.06, 0.02, w.x)) * smoothstep(0.80, 0.97, vUv.z));
    // Damp foot, dusted with sand: the edge gets lost in a warm wash.
    c = mix(c, c * vec3(0.84, 0.77, 0.70), smoothstep(0.6, 0.0, vRise + 0.2 * wob) * 0.8);
    c = mix(c, mix(vec3(0.740, 0.560, 0.400), vec3(0.900, 0.740, 0.520), smoothstep(0.40, 0.62, v)), foot * (vPart.z > 0.5 ? 0.3 : 0.75) * mix(0.4, 1.0, lit));
    c = sunTint(c, mix(0.75, 1.0, lit));
    n = geo;
    // No pen where leaf tips hang in front: it would only dot them.
    ink = 0.5 * (1.0 - foot) * (1.0 - 0.8 * smoothstep(0.55, 0.75, vUv.z) * (1.0 - uPaint.w));
    id = fract(seed * 5.17 + 0.11);
  } else if (kind == 3) {
    float v = 0.55 + 0.38 * facing + 0.24 * model;
    vec3 ripe = mix(vec3(0.700, 0.690, 0.330), vec3(0.740, 0.570, 0.310), step(0.5, seed)) * mix(1.0, 0.6, uPaint.w);
    // Husk fibres run from the stalk to the point, scuffed brown here and there; dry leaves of the flower cap the top.
    vec3 hair = fibres(vec2(vUv.x * 22.0, vUv.y * 2.5), vec2(w.x * 22.0, w.y * 2.5), 22.0, floor(vPart.y * 97.0));
    v += 0.09 * hair.x + 0.05 * hair.z + 0.22 * dab.y;
    c = washes(ripe * vec3(0.52, 0.47, 0.52), ripe * 0.8, ripe * 1.12, v * mix(0.6, 1.0, vUv.w), wob * 0.5);
    c = mix(c, c * vec3(0.92, 0.68, 0.50), smoothstep(0.05, 0.05 + 2.0 * w.y, dab.x + 0.2 * (vUv.y - 0.5)) * smoothstep(0.02, 0.008, s.px) * 0.7);
    c = mix(c, c * vec3(0.62, 0.50, 0.42), hair.y * 0.6);
    // Three broad bracts, each with a shaded side and a hairline of shade under its margin.
    float lobe = fract(vUv.x * 3.0 + 0.15), brim = vUv.y - 0.92 + 0.16 * pow(abs(lobe * 2.0 - 1.0), 1.6) + 0.05 * dab.y, cap = smoothstep(-w.y, w.y, brim);
    c = mix(c, c * vec3(0.70, 0.62, 0.62), smoothstep(-0.045, -0.0, brim) * (1.0 - cap));
    vec3 dry = fibres(vec2(vUv.x * 30.0, vUv.y * 6.0), vec2(w.x * 30.0, w.y * 6.0), 30.0, 5.0);
    c = mix(c, washes(vec3(0.370, 0.265, 0.210), vec3(0.575, 0.430, 0.280), vec3(0.780, 0.640, 0.420), v - 0.16 + 0.16 * step(lobe, 0.5) + 0.16 * dry.x, wob * 0.4) * (1.0 - 0.35 * dry.y), cap);
    c = mix(c, vec3(0.97, 0.93, 0.74), smoothstep(0.93, 0.97, facing) * (1.0 - cap) * 0.55 * (1.0 - uPaint.w));
    n = geo;
  } else if (kind >= 6) {
    float v = (0.52 + 0.16 * facing + 0.30 * model) * mix(0.62, 1.0, vUv.w), t = vUv.x;
    if (kind == 6) {
      // Foot of a shed frond: fibres along it, darker where it grows, a pale torn end.
      vec3 hair = fibres(vec2(vUv.y * 16.0, t * 2.0), vec2(w.y * 16.0, w.x * 2.0), 16.0, floor(vPart.y * 97.0));
      v += 0.13 * hair.x + 0.07 * hair.z + 0.2 * dab.y + 0.16 * (t - 0.5);
      c = washes(vec3(0.350, 0.250, 0.215), vec3(0.590, 0.430, 0.290), vec3(0.800, 0.635, 0.425), v, wob * 0.5);
      c = mix(c, vec3(0.250, 0.175, 0.160), hair.y * 0.6);
      c = mix(c, c * vec3(1.18, 1.14, 1.05), smoothstep(0.62, 0.66, t + 0.16 * hair.x + 0.3 * dab.x));
      gone = torn(t, 1.0, vUv.y * 14.0);
    } else if (kind == 7) {
      // Woven sheath, loose threads and holes toward its torn edge.
      float gap;
      c = matting(vec2(vUv.y * 24.0, t * 11.0), max(w.y * 24.0, w.x * 11.0), floor(vPart.y * 97.0), v + 0.22 * dab.y, wob, gap);
      gone = (gap > 0.5 && t + 0.8 * dab.x > 0.45) || torn(t, 1.02 - 0.3 * abs(sin(vUv.y * TAU * 1.5 + vPart.y * 40.0)), vUv.y * 30.0);
    } else {
      // Flower stalk set with small pale buds.
      vec2 q = vec2(vUv.y * 4.0 + 0.5 * mod(floor(t * 26.0), 2.0), t * 26.0), f = fract(q) - 0.5;
      vec2 h = hash22(floor(q) + floor(vPart.y * 97.0));
      float bud = smoothstep(0.0, -0.08, length(f - 0.2 * (h - 0.5)) - 0.24 - 0.2 * h.x) * smoothstep(0.5, 0.2, w.x * 26.0);
      v += 0.08 + bud * (0.20 - 0.5 * f.y - 0.16 * smoothstep(0.12, 0.06, length(f - vec2(0.05, 0.12)))) + 0.1 * dab.y;
      c = washes(vec3(0.560, 0.440, 0.260), vec3(0.800, 0.690, 0.390), vec3(0.950, 0.885, 0.620), v, wob * 0.3);
    }
    c = sunTint(c, mix(0.8, 1.0, vUv.w));
    n = geo;
    ink = 0.4;
  } else {
    float age = vPart.w, along = vUv.z, u = abs(vUv.y);
    // A small plant has two values, darker and lighter than the meadow: leaves in the sun over a deep heart and shaded side.
    float plain = 0.5 * dot(mass, uSun.xyz) + 0.5 * facing + 0.3 * (own - 0.5) - 0.3 * smoothstep(0.6, 0.3, kind == 1 ? u : along);
    plain = (0.25 + 0.10 * plain + 0.40 * smoothstep(0.36, 0.54, plain)) * mix(0.75, 1.0, vUv.w);
    if (kind == 1) {
      // Two values per frond, split at the rib: the half_ in the sun and the half_ turned away; undersides stay dark.
      float v = under ? 0.27 + 0.20 * max(day, 0.0) : 0.37 + 0.44 * max(day, 0.0);
      v = mix(v + 0.10 * dot(mass, uSun.xyz) + 0.20 * (own - 0.5) - 0.05 * age, plain, vPlain.x);
      float calm = v * mix(0.82, 1.0, vUv.w);
      v = calm + 0.05 * wob;
      // Strokes from the rib outward, one per blade: light or dark, each with a shaded edge that runs in from the cut.
      float blade = floor(vUv.x), f = fract(vUv.x), fine = 1.0 - smoothstep(0.2, 0.6, w.x);
      vec2 h = hash22(vec2(blade + 40.0 * step(0.0, vUv.y), floor(vPart.y * 977.0)));
      float gap = smoothstep(0.42, 0.05, f + 0.25 * h.y) * smoothstep(0.10 + 0.3 * h.x, 0.75, u);
      v += 0.20 * (smoothstep(0.05, 0.75, u) - 0.5) + fine * (0.30 * (h.x - 0.5) - 0.32 * gap);
      // The heart of the crown is always dark.
      v -= 0.16 * smoothstep(0.34, 0.10, along);
      // Leaflets: each folded along its own rib into a light and a dark half_, veins and finer veins beside it.
      float leaflet = vUv.x * 3.0, g = fract(leaflet) - 0.5, wl = w.x * 3.0, single = smoothstep(0.34, 0.07, wl);
      vec2 lh = hash22(vec2(floor(leaflet) + 150.0 * step(0.0, vUv.y), floor(vPart.y * 613.0)));
      vec3 vein = fibres(vec2((leaflet + 0.06 * dab.x) * 9.0, u * 3.0), vec2(wl * 9.0, w.y * 3.0), 4096.0, floor(vPart.y * 71.0));
      float fold = smoothstep(-wl * 0.7, wl * 0.7, g) * 2.0 - 1.0, tilt = under ? -flank : flank;
      v += single * (0.12 * (lh.x - 0.5) - 0.10 * fold * tilt + 0.13 * smoothstep(0.5, 0.15, abs(g)) - 0.09 + 0.16 * dab.y * smoothstep(0.0, 0.2, u)) + 0.07 * vein.x + 0.035 * vein.z * tilt;
      // In the shade many neighbours melt into one deep wash, less so close up; sunlit ones keep their divisions, fainter
      // toward the tips.
      float some = step(0.4, hash22(vec2(floor(blade * 0.5) + 90.0 * step(0.0, vUv.y), floor(vPart.y * 389.0))).x);
      float melt = some * smoothstep(0.50, 0.38, calm) * mix(0.4, 1.0, smoothstep(0.02, 0.08, wl)), crisp = 1.0 - 0.65 * melt;
      v = mix(v, calm - 0.05, max(0.75 * melt, 0.35 * smoothstep(0.5, 1.0, u)));
      c = greens(v, smoothstep(0.45, 0.8, own + 0.3 * age - 0.4 * mass.y));
      // The washes are flat_, so what lies on them is glazed over.
      c *= 1.0 + crisp * (0.20 * vein.x + 0.10 * vein.z * tilt - 0.08 * single * fold * tilt);
      c = mix(c, c * vec3(0.72, 0.80, 0.74), vein.y * 0.5 * crisp);
      c = mix(c, mix(c, PALE, 0.55), single * smoothstep(1.2, 0.3, abs(g) / max(wl, 1e-4)) * smoothstep(1.0, 0.7, u) * 0.7 * crisp);
      // Sun-browned tips with a dark margin, split along the rib, and now and then a hole.
      float burnt = u + 0.16 * vein.x + 0.5 * dab.x - mix(1.05, 0.80, lh.y * lh.y);
      c = mix(c, mix(UMBER, OCHRE, smoothstep(0.30, 0.50, v)), single * smoothstep(-w.y, w.y, burnt) * 0.85);
      c = mix(c, UMBER * 0.72, single * smoothstep(2.0 * w.y + 0.012, 0.004, abs(burnt)) * 0.6);
      vec2 bite = vec2(g - 0.25 * (lh.y - 0.5), (u - 0.35 - 0.4 * fract(lh.x * 17.0)) * 5.0);
      float hole = length(bite) + 0.6 * dab.x - (0.17 * step(0.90, fract(lh.y * 29.0)) - 0.02) * single;
      c = mix(c, UMBER, smoothstep(0.09, 0.03, hole) * step(0.90, fract(lh.y * 29.0)) * single);
      gone = hole < 0.0 || (fract(lh.x * 41.0) > 0.55 && single * (u - 0.74) * 0.30 > abs(g) + wl * 0.5);
      c = mix(c, GLOW, 0.45 * float(under) * smoothstep(0.3, 0.8, day) * vUv.w * smoothstep(0.35, 0.8, u));
      // Far away the light half_ carries the frond, or the ink around it would win.
      v += uPaint.w * (0.10 + 0.06 * smoothstep(0.2, 0.6, day));
      c = mix(c, greens(plain, 0.5), vPlain.y);
      // Old leaves dry out from the tip, on some palms only.
      float dry = smoothstep(0.86, 0.98, age) * step(0.4, fract(seed * 13.7)) * smoothstep(0.45, 0.75, along + 0.25 * (u - 0.5) + 0.3 * (h.y - 0.5) * fine);
      c = mix(c, mix(UMBER, OCHRE, smoothstep(0.18, 0.40, v)), dry * 0.8);
      // Midrib: a pale line close up, a dark one from afar.
      float px = w.y;
      vec3 rib = mix(c * 0.62, under ? MID : PALE, fine);
      c = mix(c, rib, 0.8 * smoothstep(1.4, 0.4, u / px) * smoothstep(0.98, 0.8, along));
      // The pen follows ribs and whole blades; among fine tips it would only leave specks.
      ink = mix(0.5, mix(0.10, 0.5, uPaint.w), smoothstep(0.15, 0.6, u));
    } else {
      float stroke = vPart.z, through = max(0.0, -facing) * vUv.w;
      vec3 thread = vec3(0); // side veins, net, rim
      float glaze = 1.0;
      float v = mix((0.50 + 0.17 * dot(mass, uSun.xyz) + 0.26 * max(facing, 0.0) + 0.14 * through - 0.05 * age) * mix(0.68, 1.0, vUv.w), plain, vPlain.x);
      if (kind == 4) {
        // One half_ paler than the other, a loaded midrib, bristle marks running out along the side veins.
        float px = w.x, veins = 1.0 - smoothstep(0.25, 0.7, px);
        float bristle = textureGrad(uNoiseTex, vec2(vUv.x * 0.16 + stroke * 7.0, vUv.y * 0.05 + stroke * 3.0), uvx * vec2(0.16, 0.05), uvy * vec2(0.16, 0.05)).r - 0.5;
        v += (stroke - 0.5) * 0.30 + 0.24 * (smoothstep(0.0, 0.5, u) - 0.75) + (under ? -0.04 : 0.04) + 0.28 * bristle + 0.12 * (along - 0.7);
        v -= 0.16 * smoothstep(0.22 + px, 0.05, abs(fract(vUv.x) - 0.5)) * step(0.45, hash12(vec2(floor(vUv.x), floor(stroke * 97.0)))) * veins;
        // The leaf swells between curved side veins; finer veins run beside them and a net of the finest joins those.
        float bow = vUv.x - 0.9 * u * u + 0.1 * dab.x, f = fract(bow) - 0.5, close = smoothstep(0.16, 0.05, px), tilt = under ? -flank : flank;
        vec3 vein = fibres(vec2(bow * 6.0, u * 2.0), vec2(px * 6.0, w.y * 2.0), 4096.0, floor(stroke * 71.0));
        vec4 net = fineCells(stretched(s, vec2(1.0, 0.6)), 0.011 * vSize, 0.8);
        float swell = close * (0.5 * f * tilt - 0.12 * smoothstep(0.30, 0.5, abs(f)));
        v += 0.4 * swell + 0.16 * dab.y;
        glaze = 1.0 + 0.8 * swell + 0.18 * vein.x + 0.10 * vein.z * tilt + 0.16 * net.y + 0.25 * dot(net.zw, vec2(tilt, 0.3));
        thread = vec3(close * smoothstep(1.2, 0.3, (0.5 - abs(f)) / max(px, 1e-4)), net.x, smoothstep(0.955 - w.y, 0.955 + w.y, u + 0.04 * dab.y) * smoothstep(0.05, 0.02, w.y));
      }
      v += wob * 0.07 + uPaint.w * ((own - 0.5) * 0.22 + 0.18 * mass.y - 0.16);
      v = mix(v, plain, vPlain.y);
      c = greens(v, smoothstep(0.35, 0.9, fract(vPart.y * 5.3 + seed) + 0.4 * (stroke - 0.5) - 0.35 * mass.y));
      c = mix(c, GLOW, 0.5 * smoothstep(0.2, 0.7, through) * smoothstep(0.3, 0.5, v));
      if (kind == 2) {
        c = mix(c, mix(vec3(0.400, 0.500, 0.250), vec3(0.860, 0.860, 0.560), smoothstep(0.36, 0.6, v)), 0.85);
        c = mix(vec3(0.390, 0.285, 0.200), c, smoothstep(0.02, 0.13, along));
        // Fibres along the stalk, a brown sheath at its foot.
        vec3 hair = fibres(vec2(vUv.y * 9.0, vUv.x * 9.0), vec2(w.y * 9.0, w.x * 9.0), 9.0, floor(vPart.y * 97.0));
        c *= 1.0 + 0.16 * hair.x + 0.10 * hair.z - 0.30 * hair.y;
        c = mix(c, c * vec3(1.04, 0.86, 0.66), smoothstep(0.08, 0.14, dab.x) * 0.8);
      } else {
        c = mix(c * glaze, c * vec3(0.80, 0.88, 0.80), thread.y * 0.6);
        c = mix(c, vec3(0.900, 0.890, 0.610), max(thread.x * 0.6, thread.z * 0.45));
        // A dry dark stroke along the edge of some leaves.
        float px = w.y;
        float edge = smoothstep(1.0 - 1.6 * px, 1.0 - 0.4 * px, u) * step(0.35, fract(stroke * 7.7)) * (1.0 - smoothstep(0.35, 0.8, px));
        c = mix(c, DEEP, edge * 0.55);
      }
    }
    c *= mix(vec3(1.0), vLook.z > 0.0 ? vec3(1.05, 1.0, 0.92) : vec3(0.90, 0.98, 1.02), abs(vLook.z)) * vLook.w;
    c *= mix(vec3(0.90, 0.97, 1.03), vec3(1.07, 1.03, 0.92), fract(vPart.y * 9.1 + seed * 3.0));
    c = sunTint(c, mix(0.8, 1.0, vUv.w));
  }
  if (gone) discard;
  ALBEDO=linearizar(distante(c,vPos));
}
void light(){
 if(LIGHT_IS_DIRECTIONAL) DIFFUSE_LIGHT += mix(vec3(0.61,0.70,0.82),vec3(1.0),ATTENUATION);
}
