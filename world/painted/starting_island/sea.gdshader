// Portado de Shadeland, Copyright (c) 2026 Shikhar, licenca MIT
shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_never;
#include "res://world/painted/starting_island/island.gdshaderinc"
varying vec3 vWorld;
uniform float hora_pintada = 0.0;


// How strong the crest of wave k is at p, 0..1: broken along its length, no two waves alike. exposure = shoreAt(p).b.
float crestPower(float k, vec2 p, float exposure) {
  float gate = smoothstep(0.40, 0.56, textureLod(uNoiseTex, p / 61.0 + hash22(vec2(k, 3.7)), 0.0).r);
  return min(wavePower(k, exposure), 1.0) * gate;
}

uniform sampler2D uWebTex : filter_linear_mipmap, repeat_enable;  // tileable: rgb distance to the threads of small, medium and large cells (each set is part of the one before); a bubbles
uniform sampler2D uFrothTex : filter_linear_mipmap, repeat_enable; // tileable round bubbles of very different sizes, in cells: rg from the middle of the nearest one, b its radius, a depth inside it
uniform sampler2D uRockTex : filter_linear, repeat_disable; // r distance to rocks and cliffs standing in the water (m), gb unit vector away from them, a their size 0..1, or down to -1 over stones just below the surface
struct Foam {
  float cover;  // 0..1 opacity of the foam on the surface here: crests near 1, thin films about 0.2
  float thick;  // 0..1 painted tone: 0 blue-grey underside, 0.35 pale grey, 0.7 white, 1 sunlit cream
  float shadow; // 0..1 darkening this foam casts on the ground below this point
};

struct Print {
  vec2 dx; vec2 dy; // steps of p from pixel to pixel (m)
  float px;    // their mean size (m)
  float seen;  // the same on a picture 882 pixels high: decides which details show, so a denser screen adds none
  float eye;   // distance from the eye (m)
  float far;   // 1 while drawing for the whole-island view, 0 for the beach
};

// Distances in metres. Smoothing the texture lifted the middle of the threads by about a texel; this brings the finest back to zero.
vec4 netOf(vec4 web) {
  web=web*1.1-0.1;
  vec3 d = web.rgb * 0.5 - 0.1;
  return vec4(mix(d, sqrt(max(d * d - 1.3e-4, 0.0)), step(0.0, d)), web.a);
}
// Broad shapes need no sharpness along the view, so a plain mip level by the pixel size px does (much cheaper than gradients).
vec4 noiseLod(vec2 q, float metres, float px) { return textureLod(uNoiseTex, q / metres, log2(max(px * 512.0 / metres, 1.0))); }
vec4 webLod(vec2 q, vec2 shift, float px) { return netOf(textureLod(uWebTex, q / 10.0 + shift, log2(max(px * 102.4, 1.0)))); }
vec4 webAt(vec2 q, vec2 shift, vec2 dx, vec2 dy) { return netOf(textureGrad(uWebTex, q / 10.0 + shift, dx / 10.0, dy / 10.0)); }
// How deep a point lies inside a thread (m, < 0 outside): half widths hw against the distances d of the three nets.
float inThread(vec3 hw, vec3 d) { vec3 c = hw - d; return max(c.x, max(c.y, c.z)); }
// Union of two shapes given as depth inside them, with a web of radius k where they meet.
float weld(float a, float b, float k) { float h = max(k - abs(a - b), 0.0) / k; return max(a, b) + h * h * k * 0.25; }
// Rounded top of a cushion, from the depth inside its outline.
float cushion(float inside_) { return 1.0 - exp(-max(inside_, 0.0) / 0.045); }
// Round lobes side by side: 1 on their tops, 0 in the sharp valleys between them.
float bumps(vec2 q, float spacing, float px) {
  float d = textureLod(uNoiseTex, q / (spacing * 16.0), max(log2(px * 32.0 / spacing), 0.0)).b;
  return 1.0 - min(d * d * 1.7, 1.0);
}

// A cell of froth; each holds at most one bubble.
struct Bead {
  vec2 to;    // from the middle of the bubble to this point (m)
  float r;    // its radius (m)
  float in_;  // how deep this point lies inside it (m), < 0 outside
  float dice; // random per bubble
};
Bead beadAt(vec2 q, float cell, float px) {
  vec4 t = textureLod(uFrothTex, q / (cell * 32.0), log2(max(px * 32.0 / cell, 1.0)))*2.24-1.12;
  return Bead(t.xy * cell, max(t.z, 0.01) * cell, t.w * cell, fract(t.z * 97.0));
}
// Lays a bubble over f: a white fleck from afar; close up a clear film with a hair-thin rim, a glint toward the sun and a
// soft shade beside it. milky: 1 keeps it a white bead.
void paintBead(inout Foam f, Bead b, float show, float milky, float px, float seen) {
  vec2 sun = normalize(uSun.xz), u = b.to / b.r;
  float size = b.r / seen, lit = dot(u, sun);
  float body = clamp(b.in_ / px + 0.5, 0.0, 1.0) * show, clear = smoothstep(3.5, 8.0, size) * max(step(0.25, b.dice), smoothstep(9.0, 14.0, size)) * (1.0 - milky);
  float rim = 1.0 - smoothstep(px * 0.6 + b.r * 0.05, px * 1.3 + b.r * 0.16, b.in_);
  float glint = max(smoothstep(0.27, 0.17, length(u - sun * 0.50)), 0.6 * smoothstep(0.16, 0.06, length(u + sun * 0.55)));
  float beside = smoothstep(-0.1, 0.35, 1.0 - length(u + sun * 0.45)) * smoothstep(1.5, 4.0, size) * smoothstep(-0.6, -0.3, b.in_ / b.r);
  f.shadow = max(f.shadow, beside * show * 0.55);
  float tone = mix(mix(0.82, 0.70 + 0.35 * lit, smoothstep(1.5, 4.0, size)), mix(0.12 + 0.15 * lit, 0.95, max(rim * smoothstep(-1.2, 0.4, lit), glint)), clear);
  float cover = mix(0.95, max(max(rim * mix(0.55, 0.95, smoothstep(-0.8, 0.6, lit)), glint), 0.16 + 0.18 * smoothstep(0.2, -0.9, lit)), clear);
  f.thick = mix(f.thick, tone, body);
  f.cover = mix(f.cover, max(cover, f.cover * 0.55), body);
}

struct Wave {
  float age;   // periods since its front crossed the still waterline
  float back;  // distance behind its front (m)
  float trail; // the same behind the mean front of this stretch of shore: the lace keeps its shape where single tongues run ahead
  float climb; // mean run-up of this stretch (m)
  float index;
  float size;  // how much foam it carries: about 1 for a strong wave at the default settings, up to 1.7
  float crest; // 0..1 how far it has risen toward breaking while it still travels
  float white; // 0..1 how much foam that crest carries at this point of its line
  float lull;  // 1 on stretches of shore this wave leaves quiet
  float rock;  // 1 beside rocks and cliffs, 0 a few metres off
  float coord; // distance of this point from the still waterline (m)
  float bend;  // 1 on the tight outward curves of islets and spits
};

// The net a wave drags behind its front, at one point.
struct Lace {
  vec3 hw;    // half widths of the small, medium and large threads (m)
  vec3 flat_; // how much of the swelling at their junctions is kept
  vec4 patch_; vec4 area; // noise that moves with the net
  float edge; // 0 at the front, about 1 where the net ends
  float thin; // 0 fresh .. 1 drained: it wears thin from the sea side
};
Lace laceAt(Wave w, vec2 q, float xi, vec2 shift, vec4 broad, float more, float px, float far) {
  Lace l;
  l.patch_ = noiseLod(q + shift * 5.3, 5.3, px);
  l.area = noiseLod(q - shift * 9.1, 9.1, px);
  l.edge = xi + (l.area.r - 0.5) * 0.7 + (broad.g - 0.5) * 1.1;
  l.thin = smoothstep(0.26, 0.90, w.age + 0.22 * (l.edge - 0.6));
  // Junctions of the finer nets are flatter, so where these nets end no blobs stay behind. Far out all of them are.
  l.flat_ = vec3(0.35, 0.45, mix(0.8, 0.25, smoothstep(0.25, 0.55, l.edge))) * (1.0 - 0.8 * l.thin);
  float old = smoothstep(0.76, 1.14, w.age + (l.patch_.g - 0.5) * 0.3 - 0.1 * more);
  float inside_ = (1.0 - smoothstep(0.78, 0.98, l.edge)) * max(smoothstep(-0.24, -0.04, w.age), smoothstep(0.05, 0.75, w.white));
  // From afar the net is drawn plainly: even threads at least a pixel wide.
  float heavy = mix((0.55 + 1.7 * smoothstep(0.40, 0.75, l.patch_.g)) * mix(1.0, 0.62, smoothstep(0.25, 0.65, l.edge)), 1.0, far * 0.8);
  vec3 hw = 0.006 + vec3(0.005, 0.009, 0.018) * heavy * (1.0 + 0.7 * more) + vec3(-0.2, 0.15, 0.40) * px * far;
  hw.xy -= 0.14 * vec2(1.0 - (1.0 - smoothstep(0.24, 0.46, l.edge)) * smoothstep(0.34, 0.45, l.area.g), smoothstep(0.42, 0.66, l.edge + (l.area.b - 0.5) * 0.5));
  // Here and there the foam stays deep behind the front, its holes small and round; the roll opens from its back.
  float deep = smoothstep(0.60, 0.70, l.area.g) * (1.0 - smoothstep(0.10, 0.34, xi)) * smoothstep(-0.06, 0.08, w.age) * (1.0 - smoothstep(0.12, 0.45, w.age));
  float shut = mix(0.8, -0.35, smoothstep(-0.12, 0.06, w.age));
  // Beside rocks it is torn open from the start.
  float solid = smoothstep(-0.2, -0.08, w.age) * (1.0 - smoothstep(shut - 0.3, shut + 0.2, xi)) * w.size * (1.0 - 0.8 * w.rock);
  // The strip a crest drags along at sea is denser near its line.
  float strip = w.white * (1.0 - smoothstep(-0.24, -0.08, w.age)) * smoothstep(0.55, 0.0, xi);
  hw += 0.02 * min(more, 0.0) + vec3(0.0, 0.5, 1.0) * (0.06 * deep * (1.0 - far) + 0.3 * solid) + vec3(0.01, 0.03, 0.05) * strip;
  // Late in its life the net tears, small cells first; quiet stretches never get a whole one.
  float gone = smoothstep(0.56, 0.36, l.area.b * 0.3 + l.patch_.r * 0.7);
  hw -= vec3(0.05, 0.04, 0.012 + 0.05 * old) * gone * mix(0.25, 1.0, old) + vec3(0.05, 0.04, 0.03) * w.lull * smoothstep(0.35, 0.6, l.patch_.b);
  l.hw = mix(vec3(-0.12), hw * mix(1.0, 0.32, l.thin) - 0.02 * old * old, inside_);
  return l;
}
float inLace(Lace l, vec4 web) {
  // Junctions swell with the threads that meet there; those too broad for them open into a small cell instead of staying
  // behind as solid flakes.
  vec3 d = web.rgb, c = min(l.hw - max(d, max(d * l.flat_, max(l.hw, 0.0) * -0.8)), d + l.hw * 3.4 + 0.005);
  return max(c.x, max(c.y, c.z));
}

// A piece of foam around one point: a net and a band welded together.
struct Shape {
  Lace lace;
  vec2 q; vec2 shift; // where the point lies in the net
  vec2 out_;     // across the band, toward its far side
  float stretch; // how much the net is pulled along out
  float back;    // distance behind the edge of the net (m)
  float outer; float wide; // distance behind the near side of the band, and its width (m)
  float fillet;  // radius of the weld (m)
  float torn;    // shaved off all around (m)
};
// How deep the point lies in the foam (m, < 0 outside), given the net there.
float inShape(Shape h, vec4 web) {
  return weld(min(inLace(h.lace, web), h.back - 0.01), min(h.outer, h.wide - h.outer), h.fillet) - h.torn;
}
// The same a small step away.
float inShapeAt(Shape h, vec2 to, float px) {
  float slide = dot(to, h.out_);
  h.back += slide;
  h.outer += slide;
  return inShape(h, webLod(h.q + to + h.out_ * slide * (h.stretch - 1.0), h.shift, px));
}
// Light on the cushion: > 0 on slopes that face the sun.
float relief(Shape h, float body, float px) {
  float rise = cushion(body) - cushion(inShapeAt(h, normalize(uSun.xz) * 0.05, px));
  return rise * (rise > 0.0 ? 2.4 : 1.3);
}

// What shows from close by. windows: where finer nets cross the holes; busy: where bubbles crowd in the foam.
void closeUp(inout Foam f, Shape h, float body, float windows, float busy, float px, float seen_) {
  if (seen_ > 0.010) return;
  vec2 sun = normalize(uSun.xz);
  if (windows > 0.0 && f.cover < 0.95) for (int i = 0; i < 2; i++) {
    float k = i == 0 ? 4.0 : 16.0, seen = smoothstep(0.0384, 0.024, seen_ * k);
    if (seen <= 0.0) break;
    vec4 n = noiseLod(h.q * k + h.shift * 7.0, 7.0, px * k);
    float thread = inThread(vec3(-0.1, 0.004, 0.012) + 0.020 * smoothstep(0.40, 0.75, n.g) - 0.09 * smoothstep(0.54, 0.40, n.r), max(webLod(h.q * k, h.shift.yx, px * k).rgb, -0.012)) / k;
    float drawn = clamp(thread / px + 0.5, 0.0, 1.0) * seen * windows * mix(0.75, 0.45, n.b);
    f.thick = mix(f.thick, 0.8, drawn * (1.0 - f.cover));
    f.cover = max(f.cover, drawn);
  }
  // Every strand is a string of bubbles: big ones along its borders, small ones between them, holes where some have burst.
  for (int i = 0; i < 3; i++) {
    float cell = i == 0 ? 0.05 : i == 1 ? 0.018 : 0.0065, seen = smoothstep(5.0, 10.0, cell / seen_);
    // Bubbles stray two cells from the foam at most.
    if (seen <= 0.0 || body < -3.0 * cell || (i > 1 && busy <= 0.0 && body > cell)) break;
    Bead b = beadAt(h.q + float(i) * 3.1, cell, px);
    b.to += h.out_ * dot(h.out_, b.to) * (1.0 / h.stretch - 1.0);
    b.r *= seen;
    // On the border of two cells the filter mixes the ways to both middles, which would pass for a middle; the depth tells.
    b.in_ = min(b.r - length(b.to), b.in_);
    // How deep in the foam the middle of the bubble lies decides for all of it; the smallest make do with this point.
    float loose = cell * (0.2 + 1.8 * pow(b.dice, 9.0));
    float at = i > 1 || body > 2.0 * cell ? body : inShapeAt(h, -b.to, px);
    float within = smoothstep(0.5, 1.2, at / cell) * seen, disc = clamp(b.in_ / px - 0.3, 0.0, 1.0);
    f.thick += within * busy * (dot(b.to / cell, sun) * 0.5 - 0.22 * (1.0 - smoothstep(px * 0.5, px * 1.5, abs(b.in_))));
    float burst = within * step(0.86, b.dice) * step(float(i), 1.0) * step(cell * 0.2, b.r) * smoothstep(1.5, 3.0, b.r / seen_);
    f.shadow = max(f.shadow, burst * disc * 0.5 * smoothstep(-0.2, 0.5, dot(b.to / b.r, sun)));
    f.cover *= 1.0 - 0.92 * burst * disc;
    paintBead(f, b, step(-loose, at) * (1.0 - smoothstep(0.2, 0.5, at / cell)) * seen, 0.0, px, seen_);
  }
  f.thick = sat(f.thick);
}

// One wave: the roll at its front and the lace it drags behind.
// base is p less its coord along out, the direction to sea; rim the nearest point of the front, in coordinates that
// travel with it; depth: water over the ground (m).
Foam waveFoam(Wave w, vec2 base, vec2 rim, vec2 out_, vec2 sunShift, float depth, float more, Print pr) {
  Foam f = Foam(0.0, 0.0, 0.0);
  float S = mix(1.0, 2.6, pr.far), aa = pr.px / S, seen = pr.seen / S; // from here on lengths are painted metres
  vec2 shift = hash22(vec2(w.index, 6.0));
  float back = w.back / S, trail = w.trail / S, climb = w.climb / S;
  float top = max(excursion(clamp(w.age, 0.0, SW_UP)), 0.0), ebb = climb * (1.0 - excursion(max(w.age, SW_UP)));
  float broken = smoothstep(-0.28, 0.10, w.age);
  float rest = mix(1.9, 2.7, w.size) * (1.0 + 0.35 * more) * mix(1.0, 0.6, w.lull), full = rest + 0.45 * climb;
  float reach = rest * mix(0.6, 1.0, broken) + 0.45 * climb * top;
  if (back > full * 1.7 || back < -0.5) return f;

  // Position in the net. It opens while the wave climbs; draining water then carries it back to sea, fastest at the edge.
  float drag = 0.7 * exp(-max(trail, 0.0) / 2.5), open = full / reach;
  float m = (trail + ebb * (0.7 - drag)) * open, stretch = (1.0 + ebb * drag / 2.5) * open, xi = max(m, 0.0) / full;
  // Around an islet all lines out to sea start from a few points, which would stretch the net into shards: there it stays put.
  float held = 0.8 * w.bend;
  vec2 q = base / S + out_ * mix(m, w.coord / S, held);
  stretch = mix(stretch, 1.0, held);
  vec2 dx = (pr.dx + out_ * dot(out_, pr.dx) * (stretch - 1.0)) / S, dy = (pr.dy + out_ * dot(out_, pr.dy) * (stretch - 1.0)) / S;
  rim /= S; // noise read here varies along the front only
  vec4 along = noiseLod(rim + shift * 40.0, 7.0, aa), broad = noiseLod(rim - shift * 43.0, 21.0, aa);
  // While it travels it starts as a thin line of dashes, pointed at both ends, that thicken and close up as it rises.
  // From afar such a line would be a wire along the whole coast: there only short stretches show, with long gaps between them.
  float away = smoothstep(18.0, 30.0, pr.eye);
  float standing = smoothstep(0.0, 0.12, w.crest) * (1.0 - smoothstep(-0.12, 0.0, w.age)), dash = 0.0, stout = 0.0;
  if (standing > 0.0) {
    // Without the fine octaves, which would cut the dashes off bluntly.
    vec2 slow = noiseLod(rim + shift * 40.0, 7.0, 0.4).rg;
    dash = smoothstep(0.0, mix(0.38, 0.16, away), noiseLod(rim - shift * 43.0, 21.0, 0.4).r + (slow.r - 0.5) * mix(0.8, 0.45, away) - mix(mix(0.45, 0.24, w.crest) - 0.16 * smoothstep(-0.42, -0.20, w.age), 0.54, away));
    stout = smoothstep(0.38, 0.62, slow.g);
    w.white = dash * standing * w.crest * mix(0.4, 1.0, stout);
  }
  Lace lace = laceAt(w, q, xi, shift, broad, more, aa, pr.far);
  vec4 patch_ = lace.patch_, area = lace.area;
  // Threads keep wandering a little while they age.
  vec2 qw = q + (patch_.rg - 0.5) * (0.12 + 0.22 * w.age);

  // Outline of the front: round lobes side by side, and lobes on lobes as the eye comes closer.
  float roll = smoothstep(-0.24, -0.06, w.age) * (1.0 - smoothstep(-0.02, 0.12, w.age));
  float swash = smoothstep(-0.06, 0.08, w.age), late = smoothstep(0.34, 0.56, w.age);
  float knob = bumps(rim - shift * 7.0, 0.5, aa);
  // Out at sea they are shallow, or their valleys would cut the thin line into blunt pieces.
  float lobe = mix(0.30, 0.10, standing * (1.0 - roll)) * (bumps(rim + shift * 9.0, 1.3, aa) - 0.6) + mix(mix(0.05, 0.13, smoothstep(0.36, 0.60, broad.r)), 0.20, roll) * (knob - 0.6);
  lobe = lobe * mix(1.0, 0.5, late);
  if (seen < 0.012) lobe += 0.012 * smoothstep(0.012, 0.006, seen) * (bumps(rim, 0.16, aa) - 0.6);
  float outer = back + lobe + 0.03;
  // Its width: calm stretches, a few broad masses that open into the lace, a slim rope while the water drains.
  float mass = smoothstep(0.48, 0.64, broad.g) * smoothstep(0.36, 0.60, along.g);
  float lip = mix(mix(0.07, 0.16, smoothstep(0.35, 0.65, along.r)) + 0.24 * mass * (1.0 - smoothstep(0.15, 0.4, w.age)), 0.06 + 0.07 * smoothstep(0.3, 0.7, along.r), late);
  float wide = max(max(roll * mix(0.14, 0.85, w.size) * (0.45 + 0.7 * along.g + 0.35 * knob), swash * lip * mix(0.85, 1.1, w.size) * (1.0 - smoothstep(0.96, 1.1, w.age))),
                   dash * dash * mix(0.10, 0.32, w.crest * w.crest) * mix(0.6, 1.15, knob) * mix(0.5, 1.6, stout) * standing);

  vec4 web = webAt(qw, shift, dx, dy);
  float torn = 0.3 * w.rock * smoothstep(0.50, 0.40, broad.r) + 0.05 * (1.0 - smoothstep(0.0, 0.03, wide)) * (1.0 - swash) * (1.0 - roll);
  Shape h = Shape(lace, qw, shift, out_, stretch, min(back, outer), outer, wide, mix(0.02 + 0.04 * swash, 0.02, smoothstep(0.2, 0.5, xi)), torn);
  float body = inShape(h, web);
  // Round holes where the foam is thick, and rows of beads that carry on the line of a thread past its end.
  if (body > 0.02) body = mix(body, min(body, (0.76 - web.a) * 0.16), smoothstep(0.05, 0.09, back) * smoothstep(0.42, 0.50, area.r) * (1.0 - pr.far) * (1.0 - roll));
  float tail = smoothstep(0.86, 0.96, lace.edge) * (1.0 - smoothstep(1.1, 1.3, lace.edge)) * swash * (1.0 - 0.7 * lace.thin);
  body = max(body, (web.a - 0.46 - max(web.b, 0.0) * 7.0) * 0.11 - 0.15 * (1.0 - tail));
  // Dry-brush: here and there a border breaks into stipple.
  float dry = smoothstep(0.40, 0.50, area.g) * smoothstep(0.40, 0.50, patch_.r) * (1.0 - pr.far);
  // The dashes of a travelling crest fray out at their ends.
  dry = max(dry, 0.7 * standing * smoothstep(0.15, 0.5, dash) * smoothstep(0.95, 0.5, dash) * (1.0 - roll) * (1.0 - pr.far));
  float dots = 0.0;
  if (dry > 0.0 && body > -0.07 && body < 0.06) dots = smoothstep(0.36, 0.46 + aa * 5.0, webLod(q * 2.1, shift.yx, aa * 2.1).a) * smoothstep(-0.07, -0.01, body);
  // Close up the bubbles below take over the border.
  float worn = 0.08 * (0.05 * smoothstep(5.0, 10.0, 0.05 / seen) + 0.018 * smoothstep(5.0, 10.0, 0.018 / seen)) * (1.0 - pr.far);
  float cover = max(clamp((body - dry * 0.025 - worn) / aa + 0.5, 0.0, 1.0), dry * dots);
  // A thin film trails beside some of the threads.
  float brush = textureLod(uDabTex, q.yx / 3.7, log2(max(aa * 277.0, 1.0))).g;
  float film = 0.18 * smoothstep(-0.05, -0.03, body + (brush - 0.5) * 0.08) * smoothstep(0.48, 0.56, patch_.b * 0.3 + area.g * 0.7) * swash * (1.0 - late) * (1.0 - pr.far) * smoothstep(0.0, 0.06, back);

  float busy = smoothstep(0.48, 0.58, patch_.g);
  float windows = smoothstep(0.50, 0.60, area.b * 0.5 + patch_.r * 0.5 + 0.16 * smoothstep(-0.14, 0.0, body)) * swash * (1.0 - smoothstep(0.45, 0.75, lace.edge)) * (1.0 - 0.6 * lace.thin) * smoothstep(0.02, 0.1, back);

  if (max(cover, film) > 0.0) {
    // The lip itself is one soft shape: brush marks across it would look like piping.
    float curl = swash * smoothstep(lip + 0.06, lip * 0.6, outer);
    float tone = 0.64 + 0.2 * roll + 0.1 * curl + relief(h, body, aa) * smoothstep(0.1, 0.3, max(wide, swash))
               + ((brush - 0.5) * mix(0.9, 0.22, curl) + (patch_.r - 0.5) * mix(0.9, 0.5, curl)) * (1.0 - 0.7 * roll);
    // The front hangs over the sand: a cool wash along its foot, lost along half of it.
    float band = 0.10 * smoothstep(0.47, 0.66, along.g) * mix(1.0, 2.2, roll) * smoothstep(0.05, 0.16, wide);
    tone = min(tone, mix(0.10, 1.0, smoothstep(band * 0.4, band * 1.3 + 1e-4, outer + (patch_.g - 0.5) * 0.03)));
    if (roll > 0.0) {
      vec2 at = q + shift * 9.0, up = at + normalize(uSun.xz) * 0.12;
      float puff = noiseLod(up, 8.0, aa).b - noiseLod(at, 8.0, aa).b + 0.5 * (noiseLod(up, 3.6, aa).b - noiseLod(at, 3.6, aa).b);
      tone = mix(tone, min(tone, 0.84 + puff * 2.0), roll * smoothstep(0.0, 0.1, body));
    }
    // Thin foam lets the sand through, and every other bridge far out is hardly more than a tint.
    float opaque = mix(0.72, 0.97, smoothstep(0.0, 0.035, body + 0.02 * (patch_.g - 0.5))) * mix(1.0, 0.8, smoothstep(0.3, 1.0, xi) * (1.0 - smoothstep(0.05, 0.1, body)));
    opaque *= mix(1.0, mix(0.86, 0.98, smoothstep(0.36, 0.58, patch_.r)), smoothstep(0.0, 0.2, back));
    opaque *= 1.0 - 0.55 * smoothstep(0.35, 0.65, lace.edge) * smoothstep(0.50, 0.60, area.b) * swash;
    f.thick = sat(tone);
    f.cover = max(cover * opaque * mix(1.0, 0.85, lace.thin), film);
  }

  // The same shape, moved toward the sun, seen on the ground below. It fades as the threads wear thin.
  float slide = dot(sunShift, out_) / S, blur = 0.008 + depth * 0.02 + aa;
  vec2 to = sunShift / S + out_ * slide * (stretch - 1.0);
  float shade = 0.0;
  if (depth > 0.0 && (w.age > -0.24 || w.white > 0.0)) {
    float thin = lace.thin, edge = lace.edge;
    lace.hw = min(lace.hw, 0.08);
    shade = smoothstep(0.0, blur * 2.0, min(inLace(lace, webLod(qw + to, shift, aa)), back + slide) + 0.008) * smoothstep(0.0, 0.05, depth);
    shade *= mix(0.42, 0.80, smoothstep(0.0, 0.15, depth)) * (1.0 - 0.4 * smoothstep(0.6, 1.6, depth)) * mix(1.0, 0.35, thin) * mix(1.0, 0.5, smoothstep(0.35, 0.7, edge));
  }
  // Contact line on the sand under the lobes, broken into accents.
  float drop = 0.012 + 0.05 * smoothstep(-0.02, 0.06, lobe);
  float under = smoothstep(-drop - aa, -drop * 0.5 + aa, outer) * (1.0 - smoothstep(0.0, 0.02, outer)) * smoothstep(0.02, 0.14, wide) * smoothstep(0.34, 0.50, along.g);
  f.shadow = max(shade, under);
  if (pr.far <= 0.0) closeUp(f, h, body, windows, busy, aa, seen);
  return f;
}

// What the highest reach leaves on the sand: a string of drying beads, here and there two of them joined, a faint line
// where the water paused on its way back, and a few loose drops. washed: 0 where a newer wave has taken them away.
void residue(inout Foam f, float line, float run, float age, float index, vec2 p, vec2 base, vec2 out_, float washed, Print pr) {
  float S = mix(1.0, 2.6, pr.far), pause_ = line - 0.26 * run;
  float fade = washed * smoothstep(0.46, 0.56, age) * (1.0 - smoothstep(1.45, 1.95, age)) * (1.0 - 0.8 * pr.far) * (1.0 - f.cover);
  if (line < -0.3 * S || line > S + 0.3 * run || fade <= 0.0) return;
  vec2 shift = hash22(vec2(index, 9.1));
  vec4 n = noiseLod(base + shift * 30.0, 4.7, pr.px), slow = noiseLod(base - shift * 30.0, 11.0, pr.px);
  float bent = 0.05 - (n.g - 0.5) * 0.16, off = (line - bent) / S, dry = smoothstep(0.9, 1.6, age), aa = pr.px / S, seen_ = pr.seen / S;
  float stroke = clamp((0.03 * (bumps(base / S + shift, 0.3, aa) - 0.78) - abs(off)) / aa + 0.3, 0.0, 1.0) * 0.8;
  float second = clamp((0.012 * smoothstep(0.42, 0.54, n.r) - abs(pause_ - (slow.g - 0.5) * 0.5) / S) / aa + 0.3, 0.0, 1.0) * smoothstep(0.62, 0.7, age) * 0.4;
  float drawn = max(stroke, second) * fade;
  f.thick = mix(f.thick, 0.85, drawn);
  f.cover = max(f.cover, drawn);
  for (int i = 0; i < 3; i++) {
    float cell = i == 0 ? 0.085 : i == 1 ? 0.03 : 0.011, seen = smoothstep(2.0, 4.0, cell / seen_);
    if (seen <= 0.0 || (i > 1 && abs(off) > cell + 0.06)) break;
    Bead b = beadAt(p / S + float(i) * 5.3 + shift, cell, aa);
    // The middle of a bead decides whether it hangs on the string.
    float at = off - dot(b.to, out_), string = i == 0 ? step(abs(at), 0.055) * mix(0.95, 0.5, dry) : smoothstep(cell + 0.06, cell * 0.5, abs(at)) * smoothstep(0.60, 0.46, n.r) * mix(0.7, 0.5, dry);
    float loose = i < 2 ? 0.05 * smoothstep(0.7, 0.2, at) * step(0.0, at) : 0.0;
    // The string holds none smaller than a pea and none larger than a thumb; from close by they turn out to be bubbles too.
    float over = b.r - clamp(b.r, i == 0 ? 0.018 : 0.0, 0.034);
    b.r -= over;
    b.in_ -= over;
    paintBead(f, b, step(b.dice, max(string, loose)) * fade * seen * mix(1.0, 0.8, dry), smoothstep(0.002, 0.006, seen_), aa, seen_);
  }
}

// Impact foam, open lace and a pair of spreading crescents around everything that stands in the water. sea: unit vector out to sea.
void rockFoam(inout Foam f, vec2 p, vec4 rock, vec2 sea, Swash s, float more, Print pr) {
  float S = mix(1.0, 1.7, pr.far), aa = max(pr.px, 0.003) / S, r = rock.r / (S * mix(0.7, 1.25, rock.a));
  if (r > 4.6 || rock.a < 0.01 || s.depth <= 0.0) return;
  // Time since the last crest passed here, and which wave that was; the surge starts and ends at zero, so its wrap is invisible.
  float beat = s.phase + max(s.shore.g, 0.0) / (uWave.y * CREST_PACE), since = fract(beat);
  float power = max(0.6 * s.shore.b, crestPower(s.index + floor(beat), p, s.shore.b)) * mix(0.4, 1.1, rock.a) * (1.0 - 0.7 * s.calm);
  float surge = smoothstep(0.0, 0.06, since) * (1.0 - smoothstep(0.12, 0.95, since)) * power;
  vec4 n = noiseLod(p, 7.3, pr.px), wide = noiseLod(p, 23.0, pr.px);
  // Noses that face the sea take the blow; the lee and the recesses between rocks stay dark.
  float ahead = textureLod(uRockTex, worldUV(p + rock.gb * 1.5), 0.0).r - rock.r, facing = dot(rock.gb, sea);
  float nose = mix(0.18, 1.0, smoothstep(-0.4, 0.6, facing + (wide.r - 0.5) * 1.6)) * mix(0.4, 1.0, smoothstep(0.5, 1.25, ahead));

  float reach = (0.25 + 3.0 * surge * smoothstep(0.0, 0.2, since)) * nose * (0.4 + 1.2 * n.g) * (1.0 + 0.3 * more);
  float fall = r / max(reach, 0.05);
  vec2 q = p / S + (n.rg - 0.5) * 0.5, shift = vec2(0.31, 0.77);
  float burst = 0.35 * surge * (1.0 - smoothstep(0.06, 0.30, since)) * (1.0 - smoothstep(0.2, 1.0, fall));
  float foot = 0.10 * nose * (1.0 - smoothstep(0.0, 0.6, fall)) * smoothstep(0.40, 0.56, wide.g + 0.15 * surge);
  vec3 hw = vec3(-0.02, 0.018, 0.034) * (0.4 + 1.3 * n.r) * (1.0 + 0.7 * more) + (burst + foot) * vec3(0.3, 0.7, 1.0);
  // Away from the foot the cells never close.
  hw = min(hw, mix(vec3(0.3), vec3(0.012, 0.045, 0.085) * (0.6 + 0.8 * n.g), smoothstep(0.15, 0.5, r)));
  hw = mix(vec3(-0.12), hw, (1.0 - smoothstep(0.7, 1.15, fall)) * smoothstep(0.02, 0.25, surge + foot * 4.0));

  // Two unequal crescents leave the foot one after the other, curl around the seaward side and dissolve in the lee.
  Shape h = Shape(Lace(hw, vec3(0.35, 0.4, 0.4), n, wide, fall, 0.0), q, shift, rock.gb, 1.0, 1.0, -1.0, 0.0, 0.03, 0.0);
  float even = r + (wide.r - 0.5) * 0.7 + (n.g - 0.5) * 0.12 - 0.35 * (rock.g * sea.y - rock.b * sea.x);
  for (int i = 0; i < 2; i++) {
    float at = 0.35 + 2.6 * since - 0.7 * float(i), life = sat(at / 2.6);
    float stroke = noiseLod(p + float(i) * vec2(3.1, 5.7) + s.index, 11.0, pr.px).r;
    float half_ = (i == 0 ? 0.13 : 0.08) * smoothstep(-0.5, 0.6, facing + (stroke - 0.5) * 3.0) * smoothstep(0.40, 0.56, i == 0 ? n.g : n.r) * (1.0 - life) * smoothstep(0.2, 0.5, at) * smoothstep(0.0, 0.2, power);
    if (half_ > 0.006 && half_ - abs(even - at) > min(h.outer, h.wide - h.outer)) {
      h.outer = half_ + even - at;
      h.wide = half_ * 2.0;
    }
  }
  float body = inShape(h, webAt(q, shift, pr.dx / S, pr.dy / S)), sunk = smoothstep(0.0, 0.05, s.depth);
  if (body < -0.15) return;
  float brush = textureLod(uDabTex, q.yx / 2.3, log2(max(aa * 445.0, 1.0))).g;
  Foam g = Foam(0.0, 0.0, 0.0);
  g.thick = sat(0.62 + relief(h, body, aa) + (brush - 0.5) * 1.1 + (n.r - 0.5) * 0.6);
  g.cover = clamp(body / aa + 0.5, 0.0, 1.0) * mix(0.97, 0.75, smoothstep(0.3, 2.6, r)) * mix(0.8, 1.0, smoothstep(0.0, 0.03, body));
  if (pr.far <= 0.0) closeUp(g, h, body, smoothstep(0.46, 0.56, n.g) * smoothstep(1.1, 0.7, fall) * smoothstep(0.02, 0.25, surge), smoothstep(0.44, 0.56, n.r), aa, pr.seen / S);
  g.cover *= sunk;
  f.thick = mix(f.thick, g.thick, g.cover);
  f.cover = max(f.cover, g.cover);
  f.shadow = max(f.shadow, g.shadow * sunk);
}

// All foam at p, drawn at the scale pr.far asks for.
Foam foamDrawn(vec2 p, Swash s, Print pr) {
  Foam f = Foam(0.0, 0.0, 0.0);
  vec4 rock = textureLod(uRockTex, worldUV(p), 0.0);
  bool near_ = s.coord < uWave.y * CREST_PACE + 6.0;
  if (!near_ && rock.r > 8.0) return f;

  // The slider makes threads thinner or thicker and the lace narrower or wider; near zero it fades everything.
  float slope = max(s.shore.a, 0.05), more = clamp(uSea.x - 1.0, -1.0, 1.0);
  const float e = 1.5;
  vec4 around = vec4(shoreAt(p + vec2(e, 0)).g, shoreAt(p - vec2(e, 0)).g, shoreAt(p + vec2(0, e)).g, shoreAt(p - vec2(0, e)).g);
  vec2 out_ = around.xz - around.yw;
  float run = length(out_) / (2.0 * e), bend = smoothstep(0.08, 0.22, (dot(around, vec4(1.0)) - 4.0 * s.shore.g) / (e * e));
  out_ /= max(run * 2.0 * e, 1e-4);
  if (near_) {
    // Where two shores face each other the direction flips and fronts race: no wave can be drawn there.
    float one = smoothstep(0.6, 0.9, run);
    vec2 base = p - out_ * s.coord;
    vec2 lean = out_ - seaward(p); // fronts follow the true waterline, waves the smoothed one
    float depth = max(s.depth, 0.0);
    vec2 sunShift = normalize(uSun.xz) * min(0.09 + depth * 0.5, 0.34);
    Swash top = s;
    top.crest = 0.0;
    // White shows only on a crest that already stands well above the water, and never against a rock out at sea.
    float next = max(wavePower(s.index + 1.0, s.shore.b), 0.05);
    float risen = smoothstep(0.28, 0.90, crestLift(top, s.shore.b) / (SIZE_SEEN * next)) * smoothstep(0.15, 0.35, next) * smoothstep(1.5, 3.5, rock.r);
    // From far away a wave stays without white until it breaks.
    risen *= smoothstep(85.0, 60.0, pr.eye) * (1.0 - pr.far);

    // The newest wave first; what it hides is never computed. Tone is gathered as share-weighted sum.
    float open = 1.0, drawn = 0.0;
    if (one > 0.0) for (int j = 2; j >= 0; j--) {
      float behind = s.coord - s.front[j];
      if (open <= 0.0 || behind < -2.5 || behind > (7.5 + 0.8 * s.run[j]) * mix(1.0, 2.6, pr.far)) continue;
      Wave w;
      w.index = s.index + float(j - 1);
      w.age = s.phase + 1.0 - float(j);
      w.coord = s.coord;
      w.bend = bend;
      w.crest = j == 2 ? risen : 0.0;
      w.white = 0.0;
      w.rock = smoothstep(2.8, 0.6, rock.r) * max(rock.a, 0.0);
      if (w.age > 1.2 || (w.age < -0.24 && w.crest <= 0.0)) continue;
      // The climb where this wave's front stands, so everything on the way to sea from there moves as one.
      float sway = j == 2 ? s.front.z - frontAt(w.age, s.run.z) : 0.0;
      float front = frontAt(w.age, runup(w.index, base + out_ * s.front[j], s.shore.b) / slope) + sway;
      vec2 aside = vec2(-out_.y, out_.x) * 2.7;
      w.climb = (runup(w.index, base - aside, s.shore.b) + runup(w.index, base + aside, s.shore.b)) / slope * 0.5;
      w.trail = s.coord - frontAt(w.age, w.climb) - sway;
      // A crest bends around the stacks it meets.
      w.back = s.coord - front - 1.6 * max(rock.a, 0.0) * exp(-rock.r * 0.7) * smoothstep(-0.03, -0.15, w.age);
      float power = wavePower(w.index, s.shore.b);
      w.lull = (1.0 - s.calm) * smoothstep(0.50, 0.40, textureLod(uNoiseTex, base / 53.0 + hash22(vec2(w.index, 5.3)), 0.0).g + 0.16 * (s.shore.b - 0.6));
      w.size = min(pow(power, 0.7) * mix(1.0, 0.6, smoothstep(0.4, 1.0, slope)), 1.7) * mix(1.0, 0.6, w.lull);
      Foam g = waveFoam(w, base, base + lean * clamp(w.back, -0.6, 0.8), out_, sunShift, depth, more, pr);
      float here = one * smoothstep(0.02, 0.15, power) * mix(1.0, 0.6, w.lull), over = smoothstep(0.0, 0.25, w.back) * smoothstep(-0.26, -0.12, w.age);
      f.cover = max(f.cover, g.cover * here * open);
      f.shadow = max(f.shadow, g.shadow * here * open);
      float share = (1.0 - drawn) * g.cover * open;
      f.thick += share * g.thick;
      drawn += share;
      open *= 1.0 - over;
    }
    f.thick /= max(drawn, 1e-3);
    // Traces on the bare sand, unless a newer wave has washed them away.
    if (s.coord < 0.0 && slope < 0.5) {
      float swept = s.phase < SW_UP ? -s.run.y * max(excursion(s.phase), 0.0) : -s.run.y;
      for (int j = 0; j < 2; j++) residue(f, s.coord + s.run[j], s.run[j], s.phase + float(1 - j), s.index + float(j - 1), p, base, out_, j == 0 ? smoothstep(0.0, -0.06, s.coord - swept) : 1.0, pr);
    }
  }
  // Stones that almost reach the surface part the lace.
  f.cover *= smoothstep(-0.6, -0.1, rock.a);
  rockFoam(f, p, rock, out_, s, more, pr);
  // Dark water stays between the foam and a wall that rises from the deep, or its steps would cut the white into teeth.
  float wall = smoothstep(0.15, 0.5, s.depth) * smoothstep(0.1, 0.4, rock.a);
  if (wall > 0.0) f.cover *= clamp((rock.r - wall * (0.34 - 0.30 * bumps(p, 1.7, pr.px))) / pr.px + 0.5, 0.0, 1.0);
  float fade = smoothstep(0.0, 0.4, uSea.x);
  f.cover *= fade;
  f.shadow *= fade;
  return f;
}

// Foam at p (m). Seen from far away it is painted with a larger brush; the two sizes blend while the view zooms.
// dx, dy: steps of p from pixel to pixel (m), taken before any discard.
Foam foamAt(vec2 p, Swash s, vec2 dx, vec2 dy) {
  Foam f = Foam(0.0, 0.0, 0.0);
  if (uSea.x <= 0.0) return f;
  Print pr = Print(dx, dy, max(sqrt(length(dx) * length(dy)), 1e-4), 0.0, 0.0, 0.0);
  pr.seen = pr.px * uScreen.y / 882.0;
  pr.eye = distance(uCamPos.xyz, vec3(p.x, uWave.x, p.y));
  float far = smoothstep(0.35, 0.65, uPaint.w);
  for (int i = 0; i < 2; i++) {
    float share = i == 0 ? 1.0 - far : far;
    if (share <= 0.0) continue;
    pr.far = float(i);
    Foam g = foamDrawn(p, s, pr);
    f.cover += g.cover * share;
    f.thick += g.thick * share;
    f.shadow += g.shadow * share;
  }
  return f;
}

uniform sampler2D uCausticTex : filter_linear_mipmap, repeat_enable; // r: strands, above 1 at bright nodes, g: washes, ba: way to the nearest edge, in cells
vec4 causticTile(vec2 p, float metres, float lod) {
  return textureLod(uCausticTex, p / metres, max(lod - log2(metres), 0.0))*vec4(1.55,1.0,1.6,1.6)-vec4(0.0,0.0,0.8,0.8);
}
// A line of light 'wide' metres to each side; thinner than a pixel it dims instead of breaking up.
float thread(float off, float wide, float px) {
  float hair = px * 0.6, reach = max(wide, hair);
  return (1.0 - smoothstep(reach - hair, reach + hair, off)) * sat(wide / hair);
}
// Light the water surface focuses on something at groundXZ lying 'depth' metres under water; px: metres per pixel on the surface.
// Screen it over the painted colour: c += light * (1.0 - c). Already scaled by the user's caustic strength.
vec3 causticsAt(vec2 groundXZ, float depth, float px) {
  // At grazing angles refraction smears the net into bars along the line of sight, so it fades out there.
  vec3 eye = normalize(uCamPos.xyz - vec3(groundXZ.x, uWave.x, groundXZ.y));
  float fade = smoothstep(0.06, 0.42, depth) * (1.0 - smoothstep(2.3, 4.4, depth)) * uSea.y;
  fade *= smoothstep(0.10, 0.34, eye.y);
  if (fade < 0.004) return vec3(0.0);
  // Every passing wave carries the net shoreward and back, and wakes the links it runs over.
  float e = 2.0;
  vec4 shore = shoreAt(groundXZ);
  vec2 sea = vec2(shoreAt(groundXZ + vec2(e, 0)).g, shoreAt(groundXZ + vec2(0, e)).g) - shore.g;
  sea /= max(length(sea), e * 0.5);
  float ph = uBeat.x + (textureLod(uNoiseTex, groundXZ / 150.0, 0.0).g - 0.5) * 0.9 + shore.g / (uWave.y * 2.5);
  float swing = sin(ph * TAU) + 0.28 * sin(ph * TAU * 2.0 + 0.7);
  float pulse = pow(0.5 + 0.5 * cos(ph * TAU - 0.5), 3.0);
  vec2 p = groundXZ - sea * swing * 0.15;
  // A broad bend keeps the repeats of the tile from lining up; the shift lays its links where the painting has them.
  p += (textureLod(uNoiseTex, groundXZ / 47.0, 5.0).rg - 0.5) * 4.0 + vec2(0.5, 9.5);
  // Seen from further away the net is painted with larger cells; two sizes blend so zooming never makes it slide.
  float level = clamp(log2(uFocus.w / 19.0), 0.0, 2.0), size = exp2(floor(level)) * 11.0, k = smoothstep(0.3, 0.7, fract(level));
  // The floor is further away than the surface.
  px = max(px, 1e-4) * (1.0 + depth * uSea.z / max(uCamPos.y - uWave.x, 0.3));
  float lod = log2(px * 1024.0) - 0.2;
  vec4 t = causticTile(p, size, lod);
  float quiet = textureLod(uNoiseTex, groundXZ / (size * 2.27) + vec2(0.523, 0.080), 2.0).r;
  if (k > 0.01) {
    t.rg = mix(t.rg, causticTile(p, size * 2.0, lod).rg, k);
    quiet = mix(quiet, textureLod(uNoiseTex, groundXZ / (size * 4.54) + vec2(0.523, 0.080), 2.0).r, k);
  }
  // Areas a few metres wide where the web rests; more of them in distant views, where the net is thin and hardly sparks.
  float far = sat(level * 0.7);
  float shoal = smoothstep(1.3, 0.7, depth), rest = smoothstep(0.53, 0.40, quiet - 0.10 * far) * (1.0 - 0.9 * shoal);
  float deep = smoothstep(0.8, 2.4, depth);
  // The painter loses a third of the web: broad stretches dissolve, and what is left swells and pales along every link.
  vec2 broad = textureLod(uNoiseTex, p / 14.3 + vec2(0.45, 0.70), 3.0).rg;
  float lost = smoothstep(0.47, 0.57, broad.g) * (1.0 - rest) * (1.0 - 0.7 * far);
  float swell = mix(smoothstep(0.36, 0.62, textureLod(uNoiseTex, p / 4.95 + vec2(0.12, 0.58), 3.0).r), 0.6, far) * (1.0 - 0.8 * lost);
  float low = -0.06 + 0.15 * deep + 0.14 * rest + 0.06 * far - 0.10 * pulse + 0.18 * lost;
  float strand = smoothstep(low, low + 0.46, t.r) * mix(0.5, 1.0, swell), node = smoothstep(0.9, 1.5, t.r) * swell;
  // A flat glaze with a clear edge, laid over a softer one.
  float veil = 0.65 * smoothstep(low + 0.13, low + 0.22, t.g) + 0.35 * smoothstep(low + 0.04, low + 0.60, t.g);
  veil *= (1.4 + 0.4 * shoal) * mix(0.36, 1.2, swell);
  // Cream turns to aqua over a hand's breadth and more, sooner in deeper water.
  float aqua = smoothstep(0.20, 0.55, broad.r * 1.5 - 0.25 + smoothstep(0.3, 1.4, depth) * 0.62 - 0.30);
  vec3 wash = mix(vec3(0.64, 0.48, 0.14), vec3(0.08, 0.46, 0.42), aqua), bright = mix(vec3(0.98, 0.89, 0.52), vec3(0.34, 0.84, 0.77), aqua);
  float near = smoothstep(0.0190, 0.0100, px) * (1.0 - k);
  // At rest and from afar the web sinks back as a whole, so no arm is left hanging in open water.
  float calm = (1.0 - 0.84 * rest) * (1.0 - 0.5 * far);
  vec3 light = wash * veil * 0.50 * calm;
  light = mix(light, bright, strand * (0.86 + 0.14 * pulse) * (1.0 - 0.14 * deep) * calm * (1.0 - near));
  light = mix(light, mix(vec3(0.97, 0.92, 0.72), vec3(0.62, 0.93, 0.84), aqua), node * smoothstep(0.50, 0.25, low) * calm * (1.0 - 0.7 * far) * (1.0 - near));
  if (near > 0.0) {
    // From close by a ribbon comes apart into loose strokes that wind around each other, the windows show a finer net,
    // and hairlines flicker inside that one. Everything bends with the same slow sway.
    float cell = size / 8.0;
    vec2 bend = vec2(sin(dot(p, vec2(3.7, 9.3)) + uTime * 0.50) + 0.5 * sin(dot(p, vec2(-15.1, 6.3)) - uTime * 0.37),
                     sin(dot(p, vec2(-8.1, 4.9)) - uTime * 0.43) + 0.5 * sin(dot(p, vec2(6.7, 13.9)) + uTime * 0.31));
    vec2 vary_ = smoothstep(0.34, 0.64, textureLod(uNoiseTex, p / 2.3, 2.0).rg);
    float dry = textureLod(uNoiseTex, p / 0.55, 3.0).r - 0.5;
    float hub = smoothstep(0.22, 0.55, textureLod(uCausticTex, p / size, 3.2).r);
    float body = smoothstep(low - 0.06, low + 0.20, t.g) * calm * mix(0.22 + 0.10 * shoal, 1.0, swell);
    // Three strokes with a crisp edge each: a wide one in the colour of the ribbon, one in the other colour, the brilliant core.
    vec3 off = vec3(length(causticTile(p + bend * 0.022, size, lod).ba), length(causticTile(p - bend.yx * 0.026, size, lod).ba), length(t.ba)) * cell;
    float a = thread(off.x, mix(0.010 + 0.012 * shoal, 0.066, vary_.x * mix(0.5, 1.0, swell)) + 0.022 * hub + dry * 0.012, px);
    float b = thread(off.y, mix(0.003, 0.019, vary_.y) + 0.010 * hub + dry * 0.007, px);
    float c = thread(off.z, mix(0.0030, 0.0150, vary_.x * swell) + 0.014 * hub * hub + dry * 0.004, px);
    // Bristles leave hairs along the strokes.
    vec2 hairs = smoothstep(0.40, 0.56, vec2(textureLod(uNoiseTex, vec2(off.x * 11.0, (p.x + p.y) * 0.21), log2(px * 5600.0)).r,
                                           textureLod(uNoiseTex, vec2(off.y * 13.0 + 0.4, (p.x - p.y) * 0.23), log2(px * 6600.0)).g));
    hairs = mix(vec2(1.0), 0.45 + 0.55 * hairs, smoothstep(0.0045, 0.0018, px));
    a *= hairs.x;
    b *= hairs.y;
    vec3 other = mix(bright, mix(vec3(0.30, 0.80, 0.74), vec3(0.80, 0.72, 0.46), aqua), 0.7);
    vec3 close = mix(light, bright * 0.86, a * (0.74 + 0.16 * shoal) * body);
    close = mix(close, other * 0.92, b * 0.66 * body);
    close = mix(close, mix(vec3(0.97, 0.92, 0.74), vec3(0.70, 0.93, 0.84), aqua), c * mix(0.85, 1.0, hub) * body);
    light = mix(light, close, near);

    float near2 = smoothstep(0.0095, 0.0035, px), near3 = smoothstep(0.0046, 0.0018, px);
    float open = smoothstep(0.32, 0.54, textureLod(uNoiseTex, p / 3.1 + 0.4, 2.0).r) * (1.0 - 0.85 * veil);
    if (near2 > 0.0) {
      vec2 q = vec2(-p.y, p.x) * 4.3 + bend.yx * 0.10;
      q += 0.11 * sin(q.yx * vec2(4.9, 5.7) + vec2(0.6, 2.1));
      float knot = smoothstep(0.16, 0.5, textureLod(uCausticTex, q / size, 3.2).r);
      vec4 u = causticTile(q, size, lod + 2.1);
      float wide = mix(0.0014, 0.0058, vary_.y) + 0.006 * knot + dry * 0.003;
      light += (wash * mix(0.42, 0.80, knot) * thread(length(u.ba) * cell / 4.3, wide, px) + wash * 0.20 * smoothstep(0.1, 0.8, u.g)) * open * near2;
    }
    if (near3 > 0.0) {
      vec2 q = p.yx * 17.7 + bend * 0.5;
      q += 0.11 * sin(q.yx * vec2(5.3, 4.7) + vec2(1.6, 0.4));
      float flick = smoothstep(-0.6, 0.9, sin(uTime * 1.1 + vary_.x * 9.0 + p.x * 5.0));
      light += wash * thread(length(causticTile(q, size, lod + 4.15).ba) * cell / 17.7, 0.0008 + 0.0010 * vary_.x, px) * 0.62 * flick * near3 * (0.20 + 0.80 * vary_.y);
    }
  }
  // The resting floor is laid in flat aqua patches with one crisp edge.
  float plate = textureLod(uDabTex, groundXZ / (size * 1.1), 2.5).g;
  light += vec3(0.02, 0.15, 0.15) * rest * smoothstep(0.3, 0.9, depth) * smoothstep(0.56, 0.60, plate) * smoothstep(0.80, 0.60, plate) * (1.0 - veil);
  return min(light * fade, vec3(0.94));
}

// Open-sea swell: x height (m), yz slope. Calm inside the shallows and where it would be finer than the mesh.
uniform bool navegavel = false;
uniform vec4 fase_mar;
uniform vec4 amplitudes;
uniform vec4 kx;
uniform vec4 kz;
uniform float nivel_medio;
uniform vec4 abrigos[5];
uniform float teto_onda = 1.;
uniform int vagas = 0;
uniform vec4 vaga[4];
uniform vec2 vaga_centro;
uniform vec4 vulto = vec4(0.);
uniform vec2 amarra;
uniform float giro_amarra;
varying vec3 crista_mar;
float silhueta(vec2 q) {
	float corpo = length(vec2(q.x/(4.6*(1.-.55*smoothstep(-6.,20.,q.y))),(q.y+3.)/17.5));
	vec2 b = vec2(abs(q.x)-6.8,q.y+4.5-.55*abs(q.x));
	float asa = length(b/vec2(5.2,1.7));
	vec2 c = vec2(abs(q.x)-3.6,q.y-19.5-.35*abs(q.x));
	float rabo = length(c/vec2(4.4,1.8));
	return 1.-smoothstep(.62,1.28,min(corpo,min(asa,rabo)));
}


// As mesmas fases, pesos de abrigo e ondas de passagem usadas pelo casco.
vec3 nivelMar(vec2 p) {
  float peso = teto_onda;
  for (int i=0; i<5; i++) {
    vec4 a = abrigos[i];
    peso = min(peso,smoothstep(a.z,a.w,distance(p,a.xy)));
  }
  vec4 fase = p.x*kx + p.y*kz + fase_mar;
  vec4 derivada = amplitudes*cos(fase);
  vec3 r = vec3(dot(amplitudes,sin(fase)),dot(derivada,kx),dot(derivada,kz))*peso;
  r.x += nivel_medio;
  for(int i=0;i<vagas;i++) {
    vec2 d = vec2(sin(vaga[i].w),cos(vaga[i].w));
    float u = (dot(p-vaga_centro,d)-vaga[i].x)/vaga[i].z;
    float h = vaga[i].y*exp(-u*u);
    r += vec3(h,d*(-2.*u/vaga[i].z)*h);
  }
  return r;
}

vec3 swellAt(vec2 p, vec4 shore) {
  if(navegavel) return vec3(0.);
  float amp = uWave.w * smoothstep(5.0, 34.0, shore.r) * mix(0.45, 1.0, shore.b) * smoothstep(260.0, 60.0, distance(p, uCamPos.xz));
  if (amp <= 0.0) return vec3(0.0);
  vec3 s = vec3(0.0);
  const vec4 W[4] = vec4[4](vec4(0.80, 0.60, 17.0, 0.16), vec4(0.97, -0.24, 11.0, 0.10), vec4(0.35, 0.94, 7.3, 0.065), vec4(-0.55, 0.83, 4.6, 0.035));
  for (int i = 0; i < 4; i++) {
    float k = TAU / W[i].z, a = dot(p, W[i].xy) * k - uTime * sqrt(9.8 * k) * 0.55 + float(i) * 1.7;
    s += vec3(sin(a), W[i].xy * k * cos(a)) * W[i].w;
  }
  return s * amp;
}
// Direction to sea along the smoothed shoreline; z is near 1 where it is steady and falls to 0 where two shores face each other.
vec3 outward(vec2 p) {
  const float e = 1.5;
  vec2 g = vec2(shoreAt(p + vec2(e, 0)).g - shoreAt(p - vec2(e, 0)).g, shoreAt(p + vec2(0, e)).g - shoreAt(p - vec2(0, e)).g);
  float run = length(g) / (2.0 * e);
  return vec3(g / max(length(g), 1e-4), run);
}
// 1 when the water is looked across, 0 when it is looked into. up: height of the unit vector to the eye.
float lowness(float up) { return smoothstep(0.56, 0.34, up); }
// The low shoulder of swell that follows the breaker. foot: this point carried back to the waterline, so its outline is
// fixed to the shore and only travels; steady: outward().z; low: 1 when seen across the water, where the traced cove, calm
// from above, keeps its swell too. x: strength 0..1, y: distance on its beach side (m).
vec2 shoulderAt(Swash s, vec2 foot, float steady, float low) {
  float line = s.later, nearer = s.crestAt;
  // The next breaker is still a shoulder itself until it rises.
  float k = s.index + 2.0;
  if (s.coord < 0.5 * (line + nearer)) { line = nearer; k -= 1.0; }
  vec2 n = textureLod(uNoiseTex, foot / 43.0 + k * 0.371, 2.0).rg;
  float power = min(wavePower(k, s.shore.b), 1.0) * smoothstep(0.1, 0.6, s.shore.b) * (1.0 - 0.85 * s.calm * (1.0 - low));
  power *= smoothstep(5.0, 2.5, s.depth) * smoothstep(24.0, 17.0, line) * smoothstep(4.0, 8.0, line) * smoothstep(mix(0.40, 0.30, low), 0.52, n.g) * smoothstep(0.86, 0.96, steady);
  return vec2(power, line - s.coord + (n.r - 0.5) * 2.0);
}

uniform vec3 uGrid; // centre xz, cell size

void vertex() {
 vec2 aPos=VERTEX.xz;
  vec2 a = abs(aPos), over = max(a - 108.0, 0.0);
  vec2 xz = uGrid.xy + sign(aPos) * (min(a, vec2(108.0)) + (pow(vec2(1.112), over) - 1.0) * 9.0) * uGrid.z;
  float y = uWave.x;
  if (all(lessThan(abs(xz), vec2(uWorld.x * 0.5)))) {
    float h = heightAt(xz);
    vec4 shore = shoreAt(xz);
    Swash s = swashAt(xz, h);
    // Cells too coarse to carry a steep crest leave it to the shading.
    float cell = uGrid.z * pow(1.112, max(over.x, over.y));
    y = s.level + crestLift(s, shore.b) * smoothstep(0.0, 0.25, s.depth) * smoothstep(1.4, 0.4, cell) + swellAt(xz, shore).x;
    if (s.coord > 3.0 && s.coord < 30.0) {
      vec3 sea = outward(xz);
      vec2 roll = shoulderAt(s, xz - sea.xy * s.coord, sea.z, lowness(normalize(uCamPos.xyz - vec3(xz.x, uWave.x, xz.y)).y));
      y += 0.5 * uWave.w * roll.x * (roll.y > 0.0 ? exp(-roll.y * roll.y * 1.6) : exp(roll.y / 1.5)) * smoothstep(1.4, 0.4, cell);
    }
    // Hugs the sand a little past the edge of the film, but never climbs the land: coarse far cells would lift the sea with it.
    // It reaches as far as the last wave did, so foam left behind on the wet sand still has a surface to lie on.
    y = max(y, min(h + 0.01, max(s.level + 0.12, s.reach + 0.05)));
  } else y += swellAt(xz, vec4(200.0, 200.0, 1.0, 0.0)).x;
  crista_mar = vec3(0.);
  if(navegavel){
    crista_mar = nivelMar(xz);
    float costa = 1.;
    if (all(lessThan(abs(xz), vec2(uWorld.x*.5)))) costa = smoothstep(.1,1.3,-heightAt(xz));
    y = mix(y,crista_mar.x,costa);
  }
  vWorld = vec3(xz.x, y, xz.y);
  VERTEX=vWorld;
  POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(vWorld,1.0);
  float away=distance(uCamPos.xyz,vWorld);
  POSITION.z/=1.0-min(.4,.12/max(away,.1)+.01);
}

uniform sampler2D cena : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D uSceneDepth : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D normais : hint_normal_roughness_texture, filter_nearest, repeat_disable;
vec3 normalAt(vec2 uv){return normalize((textureLod(normais,uv,0.0).xyz*2.0-1.0)*mat3(uView));}
vec3 corCena(vec2 uv){return max(1.055*pow(max(textureLod(cena,uv,0.0).rgb,vec3(0.0)),vec3(1.0/2.4))-0.055,vec3(0.0));}
float linearDepth(float d){return uLens.x*uLens.y/(uLens.x+d*(uLens.y-uLens.x));}


// Bed colours the ramp was measured over: wet sand at the waterline and the paler floor further out.
const vec3 SAND = vec3(0.875, 0.745, 0.600), FLOOR = vec3(0.890, 0.810, 0.650);

// Colour of water over sand by depth (m), measured from the reference painting.
vec3 depthRamp(float d) {
  vec3 c = mix(SAND, vec3(0.808, 0.678, 0.549), sat(d / 0.07));
  c = mix(c, vec3(0.712, 0.738, 0.622), sat((d - 0.07) / 0.20));
  c = mix(c, vec3(0.665, 0.785, 0.690), sat((d - 0.27) / 0.34));
  c = mix(c, vec3(0.500, 0.745, 0.705), sat((d - 0.61) / 0.44));
  c = mix(c, vec3(0.245, 0.635, 0.695), sat((d - 1.05) / 0.60));
  c = mix(c, vec3(0.110, 0.535, 0.670), sat((d - 1.65) / 0.75));
  c = mix(c, vec3(0.050, 0.400, 0.620), sat((d - 2.40) / 1.10));
  c = mix(c, vec3(0.040, 0.340, 0.580), sat((d - 3.50) / 1.40));
  return mix(c, vec3(0.045, 0.315, 0.560), sat((d - 4.90) / 4.0));
}

// World position behind screen point uv at view depth z. Built from the camera axes: the inverse matrix loses metres far out.
vec3 behind(vec2 uv, float z) {
  vec2 s = (uv * 2.0 - 1.0) * uCamFwd.w * vec2(uLens.z, -1.0);
  vec3 right = vec3(uView[0].x, uView[1].x, uView[2].x), up = vec3(uView[0].y, uView[1].y, uView[2].y);
  return uCamPos.xyz + (uCamFwd.xyz + right * s.x + up * s.y) * z;
}

// The same point, exact between pixels: depth is only known at pixel centres, so the ray of uv is cut with the surface there.
vec3 between(vec2 uv, float z, vec2 from, vec3 n) {
  vec3 c = behind(from, z), ray = behind(uv, 1.0) - uCamPos.xyz;
  float face = dot(ray, n);
  return abs(face) > 0.08 * length(ray) ? uCamPos.xyz + ray * (dot(c - uCamPos.xyz, n) / face) : c;
}

// Translucent planes of paint scattered over the water, long in q.x; cell holds one, share is the part of cells that do.
// Each has one crisp edge (toward -y, the sunny side) and one that melts away; it thins out at one end and is cut to a corner at the other.
// px: metres of q per pixel.
float strokes(vec2 q, vec2 cell, float share, float seed, float px) {
  vec4 dab = textureLod(uDabTex, q / vec2(9.0, 4.0) + seed * 0.1, log2(px * 250.0));
  float paint = 0.0, load = mix(0.6, 1.0, smoothstep(0.38, 0.62, dab.g));
  vec2 base = floor(q / cell - 0.5);
  for (int i = 0; i < 4; i++) {
    vec2 id = base + vec2(i & 1, i >> 1);
    vec3 h = hash32(id + seed), k = hash32(id * 1.7 + seed + 31.0);
    if (h.x > share) continue;
    vec2 r = q - (id + 0.5 + (h.yz - 0.5) * 0.9) * cell;
    float len = cell.x * mix(0.25, 0.52, k.x), u = r.x / len;
    if (abs(u) >= 1.0) continue;
    r.y += cell.y * ((k.z - 0.5) * 0.3 + (k.x - 0.5) * 0.3 * u) * u;
    float end = (u > 0.0) == (k.y > 0.5) ? min(1.0, (1.0 - abs(u)) * 2.6) : sqrt(1.0 - u * u);
    float thick = cell.y * mix(0.10, 0.34, k.y) * end + px * 0.3, v = r.y / thick;
    float body = smoothstep(-1.0 - px / thick, -1.0 + px / thick, v) * (1.0 - smoothstep(mix(-0.2, 0.85, k.z), 1.05, v));
    body *= smoothstep(0.0, min(0.3, 0.4 * len), (1.0 - abs(u)) * len);
    // One in four was laid with a drying brush.
    if (h.z > 0.75) body *= smoothstep(-0.10, 0.16, dab.a - 0.7 * smoothstep(0.85, 1.05, abs(u)));
    paint += (1.0 - paint) * body * load * mix(0.55, 1.0, h.y);
  }
  return paint;
}

// Dabs of light threaded on wandering diagonal lines, one to a cell: a few broad ones among many crumbs.
float beads(vec2 q, vec2 cell, vec2 size, float share, float px) {
  vec2 id = floor(q / cell), at = (id + 0.5) * cell;
  // Only where the noise lets a short chain appear; the constants put one where the painting has it.
  float open = textureLod(uNoiseTex, at / 31.0 + vec2(0.922, 0.781), 3.0).g;
  if (open < 0.60) return 0.0;
  vec3 h = hash32(id + cell.x * 97.0), k = hash32(id * 1.3 + 17.0);
  float along = at.y - 1.1 * at.x - 3.0 * sin(at.x * 0.11) - 0.3 * sin(2.6 * at.x - 1.04) + 95.3;
  float off = abs(fract(along / 15.0 + 0.5) - 0.5) * 10.0;
  // They keep together in clusters with empty water between them.
  float group_ = hash11(floor(at.x / 0.62) + 7.0);
  if (off > 0.015 + 0.10 * h.y * h.z || group_ < 0.45 || h.x > share) return 0.0;
  vec2 r = q - at - (k.xy - 0.5) * cell * 0.4;
  r.y += r.x * (h.z - 0.35) * 0.8;
  float ragged = textureLod(uDabTex, q * 1.9, max(0.0, log2(px * 1900.0))).r - 0.5;
  vec2 half_ = size * mix(vec2(0.2, 0.35), vec2(1.0), h.y * h.y);
  float e = length(r / half_) + ragged * 0.7, aa = px / half_.y;
  return (1.0 - smoothstep(1.0 - aa, 1.0 + aa, e)) * (k.z > 0.66 ? 1.0 : mix(0.35, 0.65, h.x / share)) * (0.8 + 0.2 * sin(uTime * (0.8 + h.y) + h.x * 40.0));
}

// What the painter lays on the surface: x light strokes, y dark strokes, z glints. low: 1 when seen across the water.
vec3 surfacePaint(vec2 p, float scale, float px, float low) {
  vec2 drift = uTime * vec2(0.055, 0.02), q = p / scale;
  px /= scale;
  vec3 o = vec3(0.0);
  if (low < 0.5 && px < 0.05) o.z = max(beads(q + drift, vec2(0.30, 0.17), vec2(0.14, 0.045), 0.5, px), beads(q + drift, vec2(0.095, 0.07), vec2(0.042, 0.028), 0.7, px)) * smoothstep(0.05, 0.02, px);
  // They gather in a few patches and leave the rest of the water quiet; those seen across the water are thinner.
  float amount = smoothstep(0.0, 0.3, abs(low - 0.5) * 2.0) * smoothstep(0.535, 0.60, textureLod(uNoiseTex, q / 37.0 + 0.37, 3.0).g);
  if (amount <= 0.0) return o;
  // A painter's strokes lie level in the picture. They keep to eight fixed headings on the water, so they never turn with
  // the camera; one heading melts into the next.
  float turn = (atan(uView[2].x, uView[0].x) + PI) * 8.0 / PI, first = floor(turn), next = smoothstep(0.35, 0.65, turn - first);
  // Close to the beach the brush is fuller than further out.
  float slim = scale > 1.0 ? 2.0 : 1.0;
  for (int i = 0; i < 2; i++) {
    float w = amount * (i == 0 ? 1.0 - next : next), heading = mod(first + float(i), 8.0);
    if (w <= 0.0) continue;
    vec2 r = q * rot2(-heading * PI / 8.0) + drift;
    if (low < 0.5) {
      r.y += (textureLod(uNoiseTex, r / vec2(31.0, 23.0) + uTime * 0.0011, 4.0).r - 0.5) * 2.2;
      r.y *= slim;
      o.x += w * strokes(r, vec2(2.6, 0.60), 0.62, 3.0 + heading, px * slim);
      o.y += w * strokes(r * vec2(1.0, 0.7) + 7.3, vec2(3.2, 0.70), 0.6, 11.0 + heading, px * slim * 0.8);
    } else {
      r.y += (textureLod(uNoiseTex, r / vec2(13.0, 9.0), 4.0).r - 0.5) * 0.5;
      o.x += w * strokes(r, vec2(2.3, 0.36), 0.7, 3.0 + heading, px);
      o.y += w * strokes(r * vec2(0.8, 0.7) + 7.3, vec2(2.3, 0.42), 0.7, 11.0 + heading, px * 0.8);
    }
  }
  return o;
}

// The open sea from high above, as a painter lays it. q: metres along and across the wind over the metres one pixel of an
// 882 pixel high picture covers, so sizes below are pixels on the paper. px: pixels of that picture per real pixel.
// x: washes, -1..1, each firm on one side and bled out on the other, y: loose clusters of pale strokes, z: tiny white wavelets, w: grain.
vec4 farPaint(vec2 q, float px) {
  vec4 dab = textureLod(uDabTex, q / 640.0, max(0.0, log2(px * 1.6)));
  vec2 n = textureLod(uNoiseTex, q / vec2(2600.0, 1300.0), 1.0).rg + (dab.rg - 0.5) * 0.07;
  vec2 dark = vec2(n.x - 0.50, 0.50 - n.y), firm = smoothstep(-0.004, 0.004, dark) * (1.0 - smoothstep(0.0, 0.20, dark));
  vec4 o = vec4(firm.x - firm.y, 0.0, 0.0, dab.a - 0.5);
  vec2 gust = textureLod(uNoiseTex, q / vec2(1500.0, 1000.0) + 0.37, 3.0).rg;
  float cluster = smoothstep(0.55, 0.68, gust.r);
  if (cluster > 0.0) {
    // Every gust bends the strokes its own way. 0.045: they are tuned in units of about 22 pixels.
    q = (q + vec2(0.0, (gust.g - 0.5) * 150.0)) * 0.045;
    px *= 0.045;
    o.y = strokes(q, vec2(2.1, 0.40), 0.55, 5.0, px) * cluster;
    o.z = strokes(q + 1.4, vec2(1.1, 0.30), 0.035, 9.0, px) * cluster;
  }
  return o;
}

// Small wind waves, laid as tone on clear water. They keep to a few drifting flocks; each generation is a quarter as long as
// the one before and shows only while its crests lie some fifty pixels apart, so mostly one is drawn. Every stroke is long,
// lighter or darker than the water but never both, firm in front and melting away behind.
// px: metres per pixel, paper: the same for a picture 882 pixels high, crowd: raises the share of rippled water.
// x: change of tone, -1..1, y: hair-thin glints on a few crests.
vec2 windRipples(vec2 p, float px, float paper, float crowd) {
  vec2 wind = normalize(uWind.xy + 1e-4), sum = vec2(0.0);
  float size = 0.52;
  for (int i = 0; i < 3; i++, size *= 0.25) {
    float apart = size / paper, seen = smoothstep(22.0, 42.0, apart) * smoothstep(190.0, 100.0, apart);
    if (seen <= 0.0) continue;
    float a = float(i) * 0.45 - 0.3;
    vec2 dir = rot2(a) * wind;
    float flock = smoothstep(0.58, 0.74, textureLod(uNoiseTex, (p - dir * uTime * 0.05) / (size * 60.0) + a, 3.0).r + crowd);
    if (flock <= 0.0) continue;
    vec2 q = vec2(dot(p, vec2(-dir.y, dir.x)), dot(p, dir)) / size;
    q.y -= uTime * 0.42 / sqrt(size); // longer waves run faster
    q.y += 1.1 * sin(q.x * 0.19 + 1.5 * sin(q.y * 0.17 + a * 40.0)) + 0.10 * sin(q.x * 0.8 - q.y * 0.7);
    float aa = px / size;
    vec3 h = hash32(vec2(mod(floor(q.y), 4096.0), a * 311.0));
    // Strokes grow shorter and thinner toward the rim of the flock.
    float t = sat(0.42 * sin(q.x * mix(0.40, 0.70, h.x) + h.y * TAU) + 0.33 * sin(q.x * mix(0.9, 1.5, h.z) + h.x * 40.0) + mix(-0.55, 0.35, flock));
    // The middle runs ahead of the ends, which bends the stroke.
    float v = 0.50 + (h.y - 0.5) * 0.2 + 0.34 * t - fract(q.y), wide = 0.50 * sqrt(t) + 1e-3;
    float body = smoothstep(-0.06 - aa, 0.06 + aa, v) * (1.0 - smoothstep(0.0, wide, v)) * smoothstep(0.0, 0.25, t);
    sum.x += seen * body * (h.z > 0.35 ? mix(0.5, 1.0, h.x) : -0.8);
    if (h.x > 0.66) sum.y += seen * (1.0 - smoothstep(aa * 0.3, aa * 1.2, abs(v))) * smoothstep(0.35, 0.8, t);
  }
  return sum;
}

// Motes and pairs of bubbles hanging in the shallows, two layers deep. x: pale paint, y: dark paint.
vec2 motes(vec2 p, vec2 slant, float column, float px) {
  const float CELL = 0.17;
  vec2 o = vec2(0.0);
  for (int i = 0; i < 2; i++) {
    float deep = 0.10 + 0.24 * float(i);
    vec2 q = p + slant * deep + uTime * vec2(0.011, 0.006) * float(1 + i), id = floor(q / CELL);
    float life = uTime * 0.06 + hash12(id + 5.0), born = floor(life);
    vec3 h = hash32(id + born * 7.0 + float(i) * 53.0);
    if (h.z > 0.62) continue;
    vec2 r = q - (id + 0.5 + (h.xy - 0.5) * 0.6) * CELL;
    float here = sin((life - born) * PI) * smoothstep(deep, deep + 0.1, column), size = mix(0.0022, 0.0048, fract(h.z * 17.0));
    if (h.z < 0.16) {
      // Two bubbles: a thin rim, darker inside, a spark on the sunny side.
      for (int j = 0; j < 2; j++) {
        float big = size * (j == 0 ? 1.9 : 1.1), e = length(r - (j == 0 ? vec2(0.0) : vec2(0.010, -0.007))), aa = px * 0.8;
        o.x = max(o.x, here * (1.0 - smoothstep(aa * 0.6, aa * 1.6, abs(e - big))) * 0.75);
        o.x = max(o.x, here * (1.0 - smoothstep(big * 0.22, big * 0.22 + aa, length(r - (j == 0 ? vec2(0.0) : vec2(0.010, -0.007)) - normalize(uSun.xz) * big * 0.5))));
        o.y = max(o.y, here * (1.0 - smoothstep(big - aa, big + aa, e)) * 0.25);
      }
    } else {
      r = r * rot2(h.x * TAU);
      float dot_ = 1.0 - smoothstep(size - px, size + px, length(r * vec2(0.55, 1.4)));
      if (h.y > 0.5) o.x = max(o.x, dot_ * here * 0.7); else o.y = max(o.y, dot_ * here * 0.55);
    }
  }
  return o * smoothstep(0.0034, 0.0018, px);
}

// Crest lines of the ripples: ridges where the slope vanishes across a sharp bend of the surface.

// Colour mirrored at p along r: a few steps through the depth buffer, else the sky. a: 1 where something stands there.
vec4 mirror(vec3 p, vec3 r) {
  vec3 sky = skyColor(r);
  float t = 0.4;
  for (int i = 0; i < 14; i++) {
    t *= 1.5;
    vec4 c = uViewProj * vec4(p + r * t, 1.0);
    vec2 uv = c.xy / c.w * 0.5 + 0.5;
    if (c.w <= 0.0 || uv.y > 1.0 || abs(uv.x - 0.5) > 0.5) break;
    float z = linearDepth(textureLod(uSceneDepth, uv, 0.0).r);
    if (z < c.w && z > c.w - t * 0.6 - 0.5) return vec4(mix(sky, corCena(uv), 0.75), 1.0);
  }
  return vec4(sky, 0.0);
}

// Dabs whose tile spans about 'metres', in steps of two that melt into each other: tied to the water, yet as large on the
// paper at every distance when metres grows with the depth a pixel covers.
vec2 steadyDabs(vec2 p, float metres) {
  float level = log2(metres), size = exp2(floor(level));
  return mix(textureLod(uDabTex, p / size, 2.0).rg, textureLod(uDabTex, p / (size * 2.0), 2.0).rg, smoothstep(0.3, 0.7, fract(level)));
}

// The body of a wave as overlapping paint: ahead: distance on the beach side of its lip (m), wide: size of its face (m).
// The trough is an even dark band; firm: softness of its edge toward the beach, as a share of the size.
void rollWave(inout vec3 c, float ahead, float wide, float power, float shallow, float firm) {
  float x = ahead / wide;
  float trough = smoothstep(0.30, 0.62, x) * (1.0 - smoothstep(1.0 - firm, 1.0 + firm, x));
  float face = smoothstep(-0.03, 0.03, x) * (1.0 - smoothstep(0.55, 0.95, x)), lip = smoothstep(-0.03, 0.02, x) * (1.0 - smoothstep(0.10, 0.42, x));
  float back_ = (1.0 - smoothstep(0.0, 1.5, -x)) * (1.0 - smoothstep(-0.03, 0.03, x));
  vec3 jade = mix(mix(c * 1.12, vec3(0.10, 0.52, 0.58), 0.6), vec3(0.40, 0.72, 0.63), shallow);
  c = mix(c, mix(c * vec3(0.56, 0.78, 0.82), vec3(0.05, 0.36, 0.46), 0.30), trough * power * 0.78);
  c = mix(c, jade, face * power * 0.55);
  c = mix(c, mix(mix(c, vec3(0.36, 0.76, 0.74), 0.55), vec3(0.62, 0.88, 0.80), shallow), lip * power * 0.62);
  c = mix(c, mix(mix(c, vec3(0.17, 0.62, 0.68), 0.45), vec3(0.50, 0.80, 0.72), shallow), back_ * power * 0.38);
}

void fragment() {
 vec4 o;
  vec2 p = vWorld.xz, uv = SCREEN_UV;
  bool inside = all(lessThan(abs(p), vec2(uWorld.x * 0.5)));
  vec3 toEye = uCamPos.xyz - vWorld;
  float dist = length(toEye);
  vec3 V = toEye / dist;
  Patch grain = patchOf(p);
  float px = length(fwidth(p)), fine = grain.px;

  // Exact occlusion: the mesh is drawn slightly in front, so compare along the view ray.
  float rawDepth = texture(uSceneDepth, uv).r, away = -(uView*vec4(vWorld,1.0)).z, back = linearDepth(rawDepth);
  vec3 hit = behind(uv, back);
  // Heights read back from the depth buffer lose precision with distance, on some machines more than on others.
  float slack = back * 0.0012, climb = clamp(fwidth(hit.y), 1e-4, fine * 4.0); // more is the outline of something, not its slope
  if (rawDepth > 0.0) {
    // How far the scene stands above the film here. The sand may rise through it a little (both are meshes); objects may not.
    float over = (away - back) * dist / away * max(V.y, 0.03);
    if (over > 0.035 + dist * 0.0003 || (over > 0.003 && hit.y - heightAt(hit.xz) > 0.04 + slack)) discard;
  }

  float ground = inside ? heightAt(p) : uWorld.w;
  Swash s = swashAt(p, ground);
  vec4 shore = inside ? shoreAt(p) : vec4(200.0, 200.0, 1.0, 0.0);
  Foam f = foamAt(p, s, grain.dx, grain.dy);
  float cover = inside ? smoothstep(0.0, 0.006, s.depth) : 1.0;
  // Without surf the waterline is drawn: a thin broken line that laps a few centimetres to and fro, with a dark wet rim outside it.
  float still_ = inside ? smoothstep(0.15, 0.05, s.power) * smoothstep(0.045, 0.02, fine) * smoothstep(0.4, 0.2, abs(s.depth)) : 0.0, steep = 0.1, rim_ = 0.0, line = 0.0;
  if (still_ > 0.0) {
    vec2 n = textureLod(uNoiseTex, p / 3.7 + uTime * vec2(0.004, 0.003), 3.0).rg;
    steep = max(length(surfAt(p).rg), 0.02);
    float sea = s.depth / steep + (n.r - 0.5) * 0.12 + 0.018 * sin(uTime * 0.9 + n.g * 25.0), aa = max(fine, 0.002);
    cover = mix(cover, smoothstep(-aa, aa, sea), still_);
    line = still_ * smoothstep(-aa, aa, sea) * (1.0 - smoothstep(0.0, aa * 1.5, sea - mix(0.012, 0.035, n.g))) * smoothstep(0.40, 0.50, textureLod(uDabTex, p / 2.3, 2.0).g);
    rim_ = still_ * smoothstep(-0.085, -0.035, sea) * (1.0 - smoothstep(-aa, aa, sea));
  }
  float drawn = max(max(cover, rim_), max(f.cover, f.shadow));
  if (drawn < 0.01) discard;

  
  vec3 swell = navegavel ? crista_mar : swellAt(p, shore);
  // Crest strength here, whatever part of the wave this point is on.
  Swash top = s;
  top.crest = 0.0;
  float crest = crestLift(top, shore.b) / max(uWave.w, 0.05) * smoothstep(0.0, 0.25, s.depth);
  // From close by: broad facets of slightly different teal, and wind ripples that crowd on the back of a wave.
  float near = smoothstep(15.0, 9.0, dist) * smoothstep(0.02, 0.25, s.depth) * smoothstep(0.14, 0.34, V.y), glint = 0.0, facet = 0.0;
  if (near > 0.0) {
    float paper = dist * uCamFwd.w / 441.0;
    facet = smoothstep(0.42, 0.62, steadyDabs(p + uTime * vec2(0.02, 0.012), 3200.0 * paper).r) * 0.7 - 0.35;
    float windy = smoothstep(0.0, 0.25, uWind.z);
    if (windy > 0.0) {
      vec2 ripple = windRipples(p, fine, paper, 0.10 * crest * smoothstep(-0.2, 0.3, s.crest) * smoothstep(3.0, 1.0, s.crest)) * windy;
      facet += ripple.x * 1.3;
      glint = ripple.y * near;
    }
    facet *= near;
  }

  // What lies under water is read straight behind this pixel, so every rock and fish stays one whole shape at any angle
  // and shares one position for colour, depth and light. Refraction only makes it waver by a few pixels.
  float column = max(vWorld.y - ground, 0.0), low = lowness(V.y);
  float seen = rawDepth > 0.0 ? 1.0 : 0.0;
  vec2 wob = textureLod(uNoiseTex, p / 6.3 + uTime * vec2(0.011, 0.007), 4.0).rg + textureLod(uNoiseTex, p / 2.9 - uTime * vec2(0.009, 0.014), 4.0).rg - 1.0;
  vec2 shift = wob * 0.10 * min(column, 1.2);
  vec4 qc = uViewProj * vec4(hit + vec3(shift.x, 0.0, shift.y) * smoothstep(0.0, 0.3, column), 1.0);
  if (column > 0.02 && seen > 0.0 && qc.w > 0.0) {
    // Toward the border of the picture the offset dies out: there is nothing to read beyond it.
    vec2 slip = (qc.xy / qc.w * 0.5 + 0.5 - uv) * uScreen.xy, rand = min(FRAGCOORD.xy, uScreen.xy - FRAGCOORD.xy);
    vec2 quv = uv + slip * min(1.0, 9.0 / max(length(slip), 1e-3)) * smoothstep(0.0, 24.0, min(rand.x, rand.y)) * uScreen.zw;
    float bentDepth = textureLod(uSceneDepth, quv, 0.0).r;
    vec3 bent = behind(quv, linearDepth(bentDepth));
    // Never look at something standing above the water, nor at the ink line around it.
    vec2 rimUv = quv + vec2(0.0, (quv.y < uv.y ? -3.0 : 3.0) * uScreen.w);
    vec3 rim = behind(rimUv, linearDepth(textureLod(uSceneDepth, rimUv, 0.0).r));
    if (bentDepth > 0.0 && max(bent.y, rim.y) < vWorld.y + 0.01) {
      vec2 centre = (floor(quv * uScreen.xy) + 0.5) * uScreen.zw;
      float z = linearDepth(bentDepth);
      vec3 n = normalAt(quv);
      uv = quv;
      hit = between(quv, z, centre, n);
    }
  }
  vec3 bed = corCena(uv);
  float sunk = max(vWorld.y - hit.y, 0.0), d = seen > 0.0 ? sunk : column;
  // The lip of a shelf hides the drop behind it. hidden: 1 where the line of sight grazes such a lip and the floor falls away
  // beyond. It depends on the surface point alone, so it is the same on both sides of the edge seen in the picture.
  float hidden = 0.0;
  if (inside && column > 0.02 && V.y < 0.9) {
    const float DOWN[8] = float[8](0.2, 0.45, 0.75, 1.1, 1.6, 2.2, 2.9, 3.6);
    vec2 ahead = -V.xz / max(V.y, 0.1);
    float nearest = column; // least clearance between the line of sight and the floor so far (m)
    for (int i = 0; i < 8; i++) {
      float clearance = vWorld.y - DOWN[i] - textureLod(uHeightTex, worldUV(p + ahead * DOWN[i]), 0.0).r;
      // The rock faces of the ground stand up to a metre away from the height map, so the window is wide.
      hidden = max(hidden, smoothstep(0.02, 0.28, clearance - nearest) * smoothstep(1.8, 0.8, abs(nearest)));
      nearest = min(nearest, clearance);
      if (nearest < -1.8) break; // too far inside the floor for anything behind it to show
    }
    hidden *= smoothstep(0.9, 0.8, V.y) * smoothstep(0.02, 0.12, column);
  }
  // There, and everywhere across the water, the wash follows the floor under the surface instead, averaged over a few metres:
  // what is seen through it may jump, the colour never does.
  float even = max(low, hidden);
  if (even > 0.0 && inside) {
    float mean = column * 2.0;
    for (int i = 0; i < 6; i++) {
      float a = float(i) * 1.0472 + 0.4;
      mean += max(vWorld.y - textureLod(uHeightTex, worldUV(p + vec2(cos(a), sin(a)) * (i % 2 == 0 ? 1.4 : 2.8)), 0.0).r, 0.0);
    }
    d = mix(d, mix(column, mean / 8.0, smoothstep(0.15, 1.2, column)), even);
  }
  d = min(d, 12.0) * cover;
  // Across the water the eye only looks into the nearest shallows; further out the surface closes.
  float sight = V.y < 0.12 ? 0.15 * smoothstep(0.05, 0.12, V.y) : mix(0.15, 1.0, smoothstep(0.12, 0.30, V.y));
  sight = mix(sight, 1.0, max(smoothstep(0.4, 0.25, column), smoothstep(14.0, 8.0, dist)));
  // Rocks and fish stand clear of the floor.
  float solid = 0.0, stone = 0.0, floorDepth = d, glow = 0.0, glowAt = 0.0, lost = hidden;
  if (seen > 0.0 && inside && sunk < 7.0 && sight > 0.0) {
    float bottom = heightAt(hit.xz), up = hit.y - bottom;
    floorDepth = vWorld.y - bottom;
    // Across the water their feet dissolve, so nothing seems to hang in the blue.
    solid = smoothstep(0.03 + slack, 0.14 + 2.0 * slack, up) * smoothstep(6.0, 4.0, sunk) * mix(1.0, smoothstep(0.0, 0.3, up / max(floorDepth, 0.1)) * smoothstep(3.4, 1.2, sunk), low) * sight;
    // Fish are lit evenly: they face straight away from the sun, which no visible rock does.
    stone = solid * smoothstep(-0.97, -0.85, dot(normalAt(uv), uSun.xyz));
    if (stone > 0.0) {
      // The faces of steep ground stand out as well, but are floor: only what the object map knows is a stone.
      ivec2 cell = ivec2(worldUV(hit.xz) * float(textureSize(uObjTex, 0).x) - 0.5);
      float top = -100.0;
      for (int i = 0; i < 4; i++) top = max(top, texelFetch(uObjTex, cell + ivec2(i & 1, i >> 1), 0).r);
      float known = smoothstep(-0.5, -0.3, top - hit.y);
      solid = mix(solid - stone, solid, known);
      stone *= known;
    }
    // Deep down a stone is a soft glow without an edge, and further down nothing at all.
    if (floorDepth > 2.3 && low < 1.0) {
      vec2 reach = clamp(0.35 / fine, 1.5, 40.0) * uScreen.zw;
      float sum = step(1e-3, stone), murk = sum * smoothstep(2.3, 3.2, sunk);
      glow = murk * smoothstep(6.0, 4.0, sunk);
      glowAt = sum * sunk;
      for (int i = 0; i < 6; i++) {
        float a = float(i) * 1.0472;
        vec2 at = uv + vec2(cos(a), sin(a)) * reach * (i % 2 == 0 ? 1.0 : 0.5);
        vec3 q = behind(at, linearDepth(textureLod(uSceneDepth, at, 0.0).r));
        float w = smoothstep(-0.5, -0.3, objectTop(q.xz) - q.y), under = vWorld.y - q.y;
        sum += w;
        murk += w * smoothstep(2.3, 3.2, under);
        glow += w * smoothstep(2.3, 3.2, under) * smoothstep(6.0, 4.0, under);
        glowAt += w * under;
      }
      murk /= max(sum, 0.01);
      glow *= (1.0 - low) / 7.0;
      glowAt /= max(sum, 0.01);
      lost = max(lost, murk * smoothstep(0.0, 2.0, sum) * (1.0 - low));
      solid *= 1.0 - murk;
      stone *= 1.0 - murk;
    }
  }

  // The first centimetres of still water are two flat washes, not a blend.
  if (still_ > 0.0) {
    float wob_ = (textureLod(uDabTex, p / 4.1, 3.0).r - 0.5) * 0.03, aa = max(fine * steep, 0.002);
    d = mix(d, mix(0.02, 0.085, smoothstep(0.045 - aa, 0.045 + aa, d + wob_)), still_ * (1.0 - smoothstep(0.105 - aa, 0.105 + aa, d + wob_)));
  }

  // Uneven washes: broad patches of slightly deeper or shallower colour.
  // Strokes grow with the size of a pixel on the water, as a painter's brush does; two sizes blend.
  float zoom = clamp(log2(fine / 0.0135), 0.0, 7.0), z0 = exp2(floor(zoom)), zk = smoothstep(0.3, 0.7, fract(zoom)), afar = smoothstep(1.0, 3.5, zoom);
  float wash = textureLod(uNoiseTex, p / (29.0 * z0), 1.5).r - 0.5;
  vec2 dab = textureLod(uDabTex, p / (17.0 * z0), 3.0).rg - 0.5;
  if (zk > 0.0) {
    wash = mix(wash, textureLod(uNoiseTex, p / (58.0 * z0), 1.5).r - 0.5, zk);
    dab = mix(dab, textureLod(uDabTex, p / (34.0 * z0), 3.0).rg - 0.5, zk);
  }
  float tone = 1.0 + uPaint.y * (wash * 0.75 + dab.x * 0.34 * (1.0 - 0.7 * afar)) * smoothstep(0.05, 0.7, d);
  float deep = d / uSea.z * tone;
  vec3 body = depthRamp(deep);
  // From afar the open sea is two or three very broad washes of blue.
  if (afar > 0.0) {
    float wide = textureLod(uNoiseTex, p / 390.0 + 0.21, 2.0).g;
    vec3 open = mix(vec3(0.075, 0.345, 0.585), vec3(0.135, 0.455, 0.665), smoothstep(0.36, 0.56, wide));
    body = mix(body, mix(open, vec3(0.215, 0.565, 0.725), smoothstep(0.50, 0.74, wide)), afar * mix(0.75, 0.40, uPaint.w) * smoothstep(2.4, 5.0, deep));
  }
  // Hue drifts between green and blue inside a depth zone.
  body += vec3(-0.02, 0.025, -0.03) * (dab.y * 1.6 * (1.0 - 0.7 * afar) + wash) * uPaint.y * smoothstep(0.2, 1.0, deep) * (1.0 - 0.5 * smoothstep(2.5, 5.0, deep));
  float clear = exp(-max(deep, sunk / uSea.z * tone * low) * mix(0.55, 0.75, low)) * seen * sight * (1.0 - lost);
  vec3 detail = clamp(bed / mix(SAND, FLOOR, smoothstep(0.05, 0.5, d)), 0.0, 1.4);
  vec3 c = body * mix(vec3(1.0), detail, clear);
  c *= mix(vec3(1.0), mix(vec3(0.90, 0.95, 0.96), vec3(0.80, 0.92, 0.92), smoothstep(0.03, 0.08, d)), still_ * smoothstep(0.4, 0.1, d));
  c = mix(c, mix(body * 1.12, vec3(0.07, 0.47, 0.48), smoothstep(5.0, 3.6, glowAt)), glow * 0.65);
  if (solid > 0.0) {
    // Stones and fish are painted through the water above them. Stones then sink into the colour of the floor around them:
    // their planes stay readable, their own hue and the ink around them fade with depth, here and there completely.
    float over = sunk / uSea.z * tone;
    vec3 around = mix(depthRamp(mix(over, floorDepth / uSea.z * tone, 0.35)), body, low);
    vec3 tint = depthRamp(over);
    vec3 own = mix(mix(bed, tint, 1.0 - exp(-over * 0.3)), tint * mix(vec3(0.9), clamp(bed / FLOOR * vec3(0.98, 0.90, 0.88), 0.0, 1.2), exp(-over * 0.17)), stone);
    float value = clamp(0.84 + (dot(bed, vec3(0.4, 0.45, 0.15)) - 0.5) * 1.5, mix(0.45, 0.68, smoothstep(0.40, 0.60, dab.y + 0.5)), 1.1);
    float veil = stone * (0.02 + 0.36 * (1.0 - exp(-over * mix(0.8, 1.6, low)))) * smoothstep(0.0, 0.25, over);
    c = mix(c, mix(own, around * value, veil), solid);
  }
  c *= mix(mix(cloudShade(p), 1.0, 0.4 * afar), 1.0, clear);

  // Light net on whatever lies under water, kept off its shaded sides.
  float lit = 1.0;
  if (seen > 0.0 && d < 4.0) {
    vec3 n = normalAt(uv);
    lit = mix(1.0, smoothstep(-0.1, 0.45, dot(n, uSun.xyz)) * smoothstep(0.30, 0.62, dot(bed, vec3(0.4, 0.45, 0.15))) * (1.0 - 0.45 * stone), sight * (1.0 - hidden * (1.0 - solid)));
  }
  // Across the water the net follows the smoothed floor along the bent ray, so it never tears at a shelf.
  vec2 netAt = hit.xz, slant = refract(-V, vec3(0.0, 1.0, 0.0), 0.75).xz;
  netAt = mix(netAt, p + slant / sqrt(1.0 - dot(slant, slant)) * d, even * (1.0 - solid));
  vec3 net = causticsAt(netAt + shift * 0.5, mix(d, sunk, solid) / uSea.z, mix(px * 0.5, fine, smoothstep(0.1, 0.5, V.y))) * lit * (1.0 - 0.7 * f.shadow) * cover;
  // Seen across the water the surface sheen washes the net out.
  c += net * 1.12 * smoothstep(0.05, 0.22, V.y) * mix(0.5, 1.0, smoothstep(0.15, 0.6, V.y)) * (1.0 - c);

  // Strokes painted on the surface itself.
  vec3 paint = vec3(0.0);
  if (deep > 0.6) {
    paint = surfacePaint(p, z0, fine, low);
    if (zk > 0.01) paint = mix(paint, surfacePaint(p, z0 * 2.0, fine, low), zk);
  }
  float offshore = smoothstep(1.7, 3.6, deep), mid = smoothstep(0.7, 2.0, deep), level = smoothstep(0.017, 0.075, V.y);
  // Enclosed water carries no swell.
  paint.xy = min(paint.xy * uPaint.y, 1.0) * level * (1.0 - uPaint.w) * (1.0 - max(glow, 0.6 * stone)) * smoothstep(0.15, 0.5, shore.b);
  c = mix(c, mix(c * vec3(0.60, 0.82, 0.90), vec3(0.035, 0.295, 0.53), 0.7 * offshore), paint.y * mix(0.22 * mid, mix(0.75, 0.42, low), offshore));
  c = mix(c, mix(vec3(0.36, 0.75, 0.78), mix(vec3(0.114, 0.498, 0.753), vec3(0.26, 0.58, 0.77), 0.6 * low), offshore), paint.x * mix(0.24 * mid, mix(0.70, 0.34, low), offshore));
  // From high above the strokes give way to washes and flecks that keep their size on the paper: two sizes blend.
  float high = uPaint.w * offshore * smoothstep(0.12, 0.25, V.y);
  if (high > 0.0) {
    float paper = log2(max(fine * uScreen.y / 882.0, 1e-4)), size = exp2(floor(paper)), next = smoothstep(0.3, 0.7, fract(paper));
    vec2 wind = normalize(uWind.xy + 1e-4), q = vec2(dot(p, wind) - uTime * 0.35, dot(p, vec2(-wind.y, wind.x))) / size;
    vec4 far = next < 1.0 ? farPaint(q, fine / size) : vec4(0.0);
    if (next > 0.0) far = mix(far, farPaint(q * 0.5, fine / size * 0.5), next);
    c *= 1.0 + high * (far.x * vec3(0.26, 0.13, 0.075) + far.w * vec3(0.10, 0.06, 0.04));
    c = mix(c, vec3(0.42, 0.72, 0.86), far.y * high * 0.27);
    c = mix(c, vec3(0.90, 0.96, 0.97), far.z * high * 0.6);
  }

  // Waves on their way in: rounded shoulders of green glass over a dark trough. Everything is anchored to the waterline,
  // so the shapes travel with the wave instead of being cut out of a pattern it runs through.
  crest *= smoothstep(0.10, 0.45, d);
  // Only the water within a few metres of one of the two crests is changed by it.
  float off = min(abs(s.crest), abs(s.coord - s.later));
  if (inside && s.coord > 0.0 && s.coord < 32.0 && off < 5.5) {
    vec3 sea = outward(p);
    vec2 foot = p - sea.xy * s.coord, roll = shoulderAt(s, foot, sea.z, low);
    float shallow = smoothstep(2.2, 0.5, deep);
    // Across the water its face is most of what is seen of it.
    rollWave(c, roll.y, mix(1.5, 2.4, low), roll.x * mix(0.8, 1.0, low) * smoothstep(0.3, 1.0, d), shallow, 0.35);
    float power = smoothstep(0.0, 0.35, crest) * smoothstep(5.0, 2.5, deep) * smoothstep(0.5, 0.85, sea.z);
    if (power > 0.01) {
      // The band swells and narrows along the shore; its edge is crisp in some places, and melts away in others.
      vec2 n = textureLod(uNoiseTex, foot / 31.0 + s.index * 0.37, 3.0).rg, m = textureLod(uNoiseTex, foot / 9.0 + s.index * 0.61, 3.0).rg;
      float size = mix(1.0, 1.7, shore.b * (1.0 - s.calm)), broad = smoothstep(0.34, 0.66, mix(n.r, m.r, 0.4)), wide = size * mix(0.32, 0.92, broad);
      float strong = smoothstep(0.36, 0.58, mix(n.g, m.g, 0.4));
      rollWave(c, -s.crest + (m.g - 0.5) * 0.35, wide, power * mix(0.15, 1.0, strong), shallow, max(mix(0.65, 0.08, strong * smoothstep(0.40, 0.58, m.r)), fine / wide));
      // Pale streaks lean back from the lip and taper out to sea while the wave stands.
      float back_ = s.crest / size;
      if (back_ > 0.0 && back_ < 1.0 && fine < 0.03) {
        vec2 lean = foot - vec2(-sea.y, sea.x) * back_ * (0.3 + back_) * 0.6 * size;
        float touch = textureLod(uNoiseTex, lean / 1.3, max(0.0, log2(fine * 400.0))).r - mix(0.47, 0.73, back_);
        touch = smoothstep(0.0, 0.07, touch) * smoothstep(0.37, 0.52, m.g);
        c = mix(c, vec3(0.725, 0.902, 0.863), touch * smoothstep(0.0, 0.08, back_) * smoothstep(1.0, 0.5, back_) * 0.42 * smoothstep(0.2, 0.5, crest) * power * smoothstep(0.03, 0.018, fine));
      }
    }
  }

  // Swell light: facets toward the sun lift, the far sides sink. Ripples are drawn as thin broken crest lines.
  float slope = dot(swell.yz, -uSun.xz) * (1.0 - 0.7 * afar);
  c += (slope > 0.0 ? vec3(0.30, 0.42, 0.40) : vec3(0.30, 0.34, 0.26)) * clamp(slope, -0.35, 0.35);

  // Close up: facets and ripples, and what drifts in the clear water below them.
  c *= 1.0 + facet * vec3(0.20, 0.10, 0.07);
  c = mix(c, vec3(0.88, 0.98, 0.97), glint * 0.28);
  if (fine < 0.0034 && column > 0.1) {
    vec2 mote = motes(p, -V.xz / max(V.y, 0.2) * 0.75, column, fine) * smoothstep(2.6, 1.2, deep) * (1.0 - f.cover);
    c = mix(mix(c, c * vec3(0.48, 0.58, 0.60), mote.y), vec3(0.93, 0.97, 0.93), mote.x);
  }
  // Water climbs a little where it touches stone and catches the light there, in a hair-thin broken line.
  if (stone > 0.0 && fine < 0.009 && sunk < climb * 1.3) {
    float broken = smoothstep(0.46, 0.54, textureLod(uDabTex, p / 1.3, 2.0).g);
    c = mix(c, vec3(0.90, 0.97, 0.94), stone * broken * smoothstep(0.009, 0.005, fine) * (1.0 - smoothstep(climb * 0.6, climb * 1.3, sunk)) * 0.4);
  }

  // Low angles: sky and land mirrored in loose horizontal patches, then a plain wash up to the horizon.
  float graze = 1.0 - max(V.y, 0.0), fresnel = pow(max(graze, 0.0), 5.0);
  if (fresnel > 0.06) {
    float sheen = wash + dab.x * 0.5;
    vec3 n = normalize(vec3(wob * 0.06 + dab * 0.05 - swell.yz * 0.8, 1.0).xzy);
    vec3 r = reflect(-V, n);
    r.y = abs(r.y) + 0.06;
    vec4 image = mirror(vWorld, normalize(r));
    // Whatever stands in the sea hangs below its waterline as a few broken level strokes.
    float tall = clamp(dist * 2.0 * uCamFwd.w * uScreen.w / max(V.y, 0.008), 0.001, 64.0); // metres of sea one pixel covers in depth
    float bars = smoothstep(0.45, 0.52, steadyDabs(p + uTime * 0.03, max(130.0 * tall, 3.0)).r) * 0.55;
    c = mix(c, image.rgb, cover * level * smoothstep(0.06, 0.11, fresnel) * mix(fresnel * 0.5 * smoothstep(-0.12, 0.14, sheen + (fresnel - 0.5) * 0.2), max(fresnel, 0.35) * bars, image.a));
    float far = smoothstep(50.0, 420.0, dist) * smoothstep(0.36, 0.12, V.y);
    vec3 plain = mix(vec3(0.298, 0.576, 0.733), vec3(0.184, 0.502, 0.702), smoothstep(0.0, 0.10, V.y));
    c = mix(c, plain * (1.0 + sheen * 0.22 * level), far * 0.88);
    // The open sea is laid in overlapping planes about as tall on the paper everywhere: slate, turquoise and petrol.
    float planes = smoothstep(18.0, 60.0, dist) * smoothstep(0.32, 0.14, V.y) * offshore * (1.0 - 0.8 * uPaint.w);
    if (planes > 0.0) {
      vec2 t = steadyDabs(p, 260.0 * tall);
      c = mix(c, vec3(0.06, 0.33, 0.53), smoothstep(0.45, 0.41, t.r) * planes * 0.42);
      c = mix(c, vec3(0.13, 0.54, 0.68), smoothstep(0.55, 0.60, t.g) * planes * 0.40);
      c = mix(c, vec3(0.36, 0.56, 0.74), smoothstep(0.56, 0.60, t.r) * planes * 0.42);
    }
    // Air lies over the last strip of sea and lifts it toward the sky, except for the line of the horizon.
    // The mesh ends at the far plane, where it meets the colour painted into the backdrop.
    c = mix(c, vec3(0.55, 0.76, 0.88), 0.2 * smoothstep(0.045, 0.008, V.y));
    c = mix(c, SEA_RIM, max(smoothstep(0.05, 0.0, V.y) * 0.5, smoothstep(900.0, 3700.0, dist)));
  }

  if (paint.z > 0.0) {
    // From close by every glint turns out to be a family of smaller ones.
    vec4 chips = fineCells(grain, 0.035, 1.2);
    c = mix(c, vec3(0.933, 0.965, 0.933), paint.z * (1.0 - chips.x) * smoothstep(-0.55, -0.30, chips.y) * smoothstep(0.6, 1.6, deep) * level * (1.0 - solid) * mix(0.95, 0.6, afar));
  }
  c = mix(c, vec3(0.953, 0.918, 0.824), line * 0.85);

  // Foam: what it shades below (lighter where the front rests on bare sand), then the cushion itself, blue-grey low down and cream on top.
  vec3 shadeTint = mix(vec3(0.84, 0.79, 0.77), mix(vec3(0.70, 0.72, 0.74), vec3(0.62, 0.77, 0.84), smoothstep(0.15, 0.7, d)), smoothstep(0.0, 0.03, s.depth));
  c *= mix(vec3(1.0), shadeTint, f.shadow);
  vec3 foam = mix(vec3(0.788, 0.827, 0.918), vec3(0.875, 0.902, 0.918), smoothstep(0.0, 0.35, f.thick));
  foam = mix(mix(foam, vec3(0.973, 0.965, 0.949), smoothstep(0.35, 0.70, f.thick)), vec3(0.984, 0.976, 0.961), smoothstep(0.70, 1.0, f.thick));
  // Thin veils are milk over sand: only a dense cushion is thick enough to show blue shade.
  c = mix(c, mix(vec3(0.935, 0.925, 0.895), foam, smoothstep(0.35, 0.8, f.cover)), f.cover);
  // Outside the still waterline the sand is only darkened.
  if(vulto.w>0.){
    vec2 k = p-vulto.xy;
    k = vec2(k.x*cos(vulto.z)-k.y*sin(vulto.z),k.x*sin(vulto.z)+k.y*cos(vulto.z));
    c = mix(c,c*vec3(.2,.3,.38),silhueta(k)*vulto.w);
  }
  if(vagas>0) c=mix(c,vec3(.86,.95,1.),smoothstep(2.6,5.6,crista_mar.x)*.9);
  vec3 scene = corCena(SCREEN_UV);
  vec3 agua = c * mix(luz_ambiente,luz_ceu,0.64);
  if (hora_pintada > 0.0) {
    float tarde = smoothstep(0.0,1.0,hora_pintada);
    float noite = smoothstep(1.0,2.0,hora_pintada);
    float reflexo = pow(sat(dot(normalize(-V.xz), normalize(vec2(0.88,-0.45)))),64.0);
    float ondas = smoothstep(0.29,0.74,c.g+0.17*slope);
    vec3 faixa = mix(vec3(1.0,0.49,0.20), vec3(0.39,0.63,0.97), noite);
    agua += tarde*faixa*reflexo*(0.05+0.46*ondas)*(1.0-smoothstep(0.05,0.48,V.y));
  }
  o = vec4(mix(scene * mix(vec3(1.0), vec3(0.84, 0.79, 0.76), rim_), agua, max(cover, max(f.cover, f.shadow))), 1.0);
  ALBEDO=linearizar(o.rgb);
  ALPHA=1.0;
}
