// Portado de Shadeland, Copyright (c) 2026 Shikhar, licenca MIT
shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#include "res://world/painted/starting_island/island.gdshaderinc"
#include "res://world/painted/plants/field.gdshaderinc"

uniform float alcance;
varying vec3 vWorld;
varying vec3 vRootTone;
varying vec3 vTipTone;
varying vec3 vStroke;
varying vec4 vMark;
void vertex(){
 vec3 root=MODEL_MATRIX[3].xyz;
 float livre=1.;
 if(distance(root.xz,vec2(-11.,29.)+vec2(11.,-13.)*clamp(dot(root.xz-vec2(-11.,29.),vec2(11.,-13.))/290.,0.,1.))<1.62) livre=0.;
 if(root.x>22.8 && root.x<48.2 && root.z>8.8 && root.z<(root.x<35.2 ? 36.2 : 22.2)) livre=0.;
 float seed=INSTANCE_CUSTOM.y;
 vec2 lean=INSTANCE_CUSTOM.zw;
 bool tall=INSTANCE_CUSTOM.x<0.0;
 float dist=distance(root,uCamPos.xyz);
 float fade=1.0-smoothstep(0.72*alcance,alcance,dist);
 float size=livre*abs(INSTANCE_CUSTOM.x)*fade*(tall?1.0:mix(1.0,1.95,smoothstep(24.0,84.0,dist)));
 float i=VERTEX.z,t=VERTEX.x;
 vec3 h=hash32(vec2(i*3.7+1.0,seed*811.0));
 float rim=sqrt(fract(i*0.618+0.35+seed)),az=i*2.39996+seed*TAU+h.x*0.7;
 vec2 d=vec2(cos(az),sin(az));
 vec3 dir=normalize(vec3(d.x+lean.x,0.0,d.y+lean.y));
 float len=size*mix(1.08,0.7,rim)*(0.66+(tall?0.62:0.5)*h.y);
 vec2 off=d*rim*size*0.18;
 float tilt=mix(0.06,tall?0.62:0.75,rim)+h.z*0.12;
 float curl=mix(0.2,1.05,h.z*rim)+(tall&&h.x>0.8?1.1:0.0);
 float a=tilt+curl*t;
 vec2 arc=vec2(cos(tilt)-cos(a),sin(a)-sin(tilt))/curl;
 vec3 up=normalize(vec3(uCamFwd.x*0.5*smoothstep(0.35,1.0,-uCamFwd.y),1.0,uCamFwd.z*0.5*smoothstep(0.35,1.0,-uCamFwd.y)));
 vec3 p=vec3(off.x,tall?-0.02:-0.008-dot(off,lean)*2.94,off.y)+len*(dir*arc.x+up*arc.y);
 p.xz+=uWind.xy*len*t*t*(0.10+0.13*sin(uTime*2.6-dot(root.xz,uWind.xy)*1.3+seed));
 vec3 side=normalize(cross(dir*sin(a)+up*cos(a),uCamPos.xyz-root));
 float px=max(0.0001,dist*2.0*uCamFwd.w/882.0);
 float width=max(size*mix(0.048,0.019,smoothstep(25.0,110.0,size/px)),px*0.86*fade)*(1.0-pow(t,2.4));
 p+=side*VERTEX.y*width;
 vWorld=root+p;
 float bend;
 vec3 form=meadowForm(root.xz,bend);
 vec3 ground=meadowPaint(root.xz,form,bend,max(px,0.025)).rgb;
 float sunny=dot(dir.xz,normalize(uSun.xz))*0.5+0.5+(h.x-0.5)*0.7;
 vec3 pale=mix(ground,vec3(0.83,0.85,0.52),0.6);
 vec3 mid=mix(ground,vec3(0.50,0.62,0.31),0.65);
 vec3 dark=mix(ground,vec3(0.27,0.44,0.28),0.75);
 if(tall){
  float dry=smoothstep(0.55,0.95,seed)*0.5;
  pale=mix(vec3(0.70,0.74,0.40),vec3(0.86,0.77,0.48),dry);
  mid=mix(vec3(0.49,0.59,0.28),vec3(0.68,0.64,0.35),dry);
  dark=mix(vec3(0.33,0.45,0.24),vec3(0.45,0.47,0.25),dry);
 }
 vTipTone=sunny>0.72?pale:sunny>0.3?mid:dark;
 vRootTone=mix(vTipTone,tall?vec3(0.36,0.46,0.25):ground*vec3(0.66,0.78,0.74),0.75);
 if(!tall){float longe=smoothstep(12.0,44.0,dist); vTipTone=mix(vTipTone,ground,0.46*longe); vRootTone=mix(vRootTone,ground,0.55*longe);}
 vStroke=vec3(t,VERTEX.y,width/px);
 vMark=vec4(0.0,0.0,h.x,0.0);
 VERTEX=p;
}
float streaks(vec2 at, vec2 many, float edge, float halfWidth) {
  float w = clamp(many.x * 0.8 / halfWidth, 0.02, 0.3);
  return smoothstep(edge - w, edge + w, vnoise(at * many + vMark.z * vec2(97.0, 53.0)));
}
void fragment() {
  vec3 up = vec3(0, 1, 0);
  float t = vStroke.x, side = vStroke.y, halfWidth = vStroke.z;
  vec3 c = mix(vRootTone, vTipTone, smoothstep(0.02, 0.6, t));
  c *= 1.0 + 0.07 * smoothstep(0.6, 1.0, t);
  // Blades wide enough to show it are folded along the middle: a light side and a shade side.
  float aa = fwidth(side), shade = smoothstep(0.05 - aa, 0.05 + aa, side), wide = smoothstep(1.1, 2.4, halfWidth), close = smoothstep(1.8, 3.6, halfWidth);
  if (close > 0.0) {
    c = mix(c, c * vec3(1.16, 1.13, 1.04), close * streaks(vec2(side, t), vec2(2.1, 2.6), 0.54, halfWidth));
    c = mix(c, c * vec3(0.80, 0.88, 0.85), close * streaks(vec2(side, t + 4.0), vec2(2.6, 2.1), 0.60, halfWidth));
    c = mix(c, c * vec3(0.86, 0.92, 0.84), smoothstep(5.0, 9.0, halfWidth) * streaks(vec2(side, t + 9.0), vec2(6.0, 6.0), 0.62, halfWidth));
    // Ribs run the whole length, broken where the brush lifted.
    float lane = side * 2.4 + vMark.z, rib = smoothstep(1.3, 0.5, abs(fract(lane) - 0.5) * halfWidth / 2.4) * smoothstep(4.0, 7.0, halfWidth);
    rib *= smoothstep(0.38, 0.5, vnoise(vec2(floor(lane) * 7.3 + vMark.z * 71.0, t * 5.0)));
    c = mix(c, side < 0.05 ? c * 0.7 + vec3(0.27, 0.27, 0.17) : c * vec3(0.74, 0.84, 0.82), rib * 0.75);
    // The shadow of a neighbour lies slantwise across the lower part: crisp above, bled out below.
    float over = t - 0.12 - 0.42 * vMark.z + side * (vMark.z - 0.5) * 0.12;
    c = mix(c, c * vec3(0.70, 0.80, 0.80), close * step(0.3, fract(vMark.z * 7.0)) * smoothstep(-0.16, -0.02, over) * smoothstep(0.012, 0.0, over));
  
 }
 c*=1.0+wide*0.12*(shade-0.5);
 ALBEDO=linearizar(distante(c,vWorld));
}

void light(){
 if(LIGHT_IS_DIRECTIONAL) DIFFUSE_LIGHT += mix(vec3(0.61,0.70,0.82),vec3(1.0),ATTENUATION);
}
