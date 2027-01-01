// Portado de Shadeland, Copyright (c) 2026 Shikhar, licenca MIT


// Lie of the land averaged over a disc 14 m wide, so a hill turns from light to shade once instead of at every dent.
// Walls taller than that are left out: turf on a cliff top belongs to the plateau, not to the drop.
// bend: curvature (1/m), + on crests and brinks, - in hollows.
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

  // Sunlit: pale straw where the slope meets the light, fresh green on the flat_, sage where it turns away.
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

  // Bare earth: a few long_ scars on crests and brinks, and a worn path.
  vec2 e = vec2(1.5, 0.0);
  float way = textureLod(uNoiseTex, p / 210.0 + 0.13, 1.0).g - 0.5;
  vec2 slip = vec2(textureLod(uNoiseTex, (p + e.xy) / 210.0 + 0.13, 1.0).g, textureLod(uNoiseTex, (p + e.yx) / 210.0 + 0.13, 1.0).g) - 0.5 - way;
  float trail = abs(way) * e.x / max(length(slip), 0.01) + (dab.g - 0.5) * 1.4;
  float path = smoothstep(0.95, 0.55, trail) * smoothstep(0.86, 0.93, n.y) * smoothstep(0.52, 0.58, meadowNoise(p + 50.0, 160.0, px).r);
  float scar = smoothstep(0.014, 0.034, bend) * washAt(dabsAlong(p + 20.0, lay + 0.2, vec2(66.0, 44.0), px).r + rough, 0.80, 0.15 + 0.5 * bleed);
  float earth = max(path, scar);
  vec3 soil = mix(vec3(0.800, 0.690, 0.510), vec3(0.870, 0.775, 0.600), washAt(dab.r * 0.4 + coat.r * 0.6, 0.5, 0.4));
  c = mix(c, mix(soil, soil * vec3(0.78, 0.82, 0.92), shade), earth * 0.85);

  // Underfoot the washes break up into short_ strokes of two values.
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
