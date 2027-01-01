// Portado de Shadeland, Copyright (c) 2026 Shikhar, licenca MIT
shader_type spatial;
render_mode cull_disabled, unshaded;
#include "res://world/painted/island.gdshaderinc"
varying vec3 vWorld;
uniform sampler2D uCloudTex : filter_linear_mipmap,repeat_enable;
void vertex(){
 POSITION=vec4(VERTEX.xy,0.000001,1.0);
}
void fragment() {
  vec3 dir = normalize((INV_VIEW_MATRIX * vec4((INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.0-1.0,1.0,1.0)).xyz,0.0)).xyz);
  float az = atan(dir.x, -dir.z), el = degrees(asin(dir.y));
  vec2 deg = vec2(degrees(az), el);
  // Uneven bands: the wash was laid in broad, slightly tilted strokes that dried at different speeds.
  // Scales and tilt repeat exactly after 360 degrees.
  vec2 q = deg + vec2(0.0, deg.x * 42.0 / 360.0);
  float band = textureLod(uNoiseTex, q / vec2(120.0, 42.0), 0.0).g - 0.5, streak = textureLod(uNoiseTex, q / vec2(120.0, 14.0) + 0.37, 0.0).r - 0.5;
  float h = max(dir.y, 0.0);
  vec3 c = skyWash(max(h + (band * 0.34 + streak * 0.07) * smoothstep(0.0, 0.2, h), 0.0));
  c = mix(c, vec3(0.90, 0.945, 0.94), smoothstep(0.06, 0.24, band + streak * 0.4) * 0.45 * smoothstep(0.05, 0.2, h));

  vec2 uv = vec2(deg.x / 120.0 + uTime * 0.00022, el / 30.0);
  vec2 dx = dFdx(uv), dy = dFdy(uv);
  dx.x -= round(dx.x); // the azimuth jumps by whole tiles behind the viewer
  dy.x -= round(dy.x);
  vec4 cloud = textureGrad(uCloudTex, uv, dx, dy);
  // Fewer clouds: whole banks fade. More clouds: a second, shifted set joins behind the first.
  cloud *= smoothstep(0.0, 0.25, uSea.w - 0.75 * textureLod(uNoiseTex, vec2(uv.x, 0.5), 0.0).g - 0.05);
  // The sky wash shows through where the white was laid thin.
  cloud *= 1.0 - 0.28 * smoothstep(0.44, 0.66, textureLod(uNoiseTex, uv * vec2(9.0, 2.6), 0.0).r);
  vec4 extra = textureGrad(uCloudTex, uv * vec2(1.0, 0.8) + vec2(0.43, 0.0), dx, dy) * sat(uSea.w - 1.0);
  cloud += extra * (1.0 - cloud.a);
  cloud *= step(0.0, el) * smoothstep(30.0, 27.0, el);

  float sun = sat(dot(dir, uSun.xyz));
  c = mix(c, uSunCol.rgb * vec3(1.0, 0.97, 0.86), 0.55 * pow(sun, 14.0) + 0.35 * smoothstep(0.9985, 0.9992, sun + band * 0.0006));
  c = cloud.rgb * mix(vec3(1.0), uSunCol.rgb, 0.5) + c * (1.0 - cloud.a);
  c = mix(c, SEA_RIM, sat(0.5 - dir.y / fwidth(dir.y)));
  ALBEDO=linearizar(c);
}