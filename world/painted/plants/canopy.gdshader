// Portado de Shadeland, Copyright (c) 2026 Shikhar, licenca MIT
shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#include "res://world/painted/island.gdshaderinc"


// A direction, also of a vector that has none.
vec3 unit(vec3 v) { return v / max(length(v), 1e-5); }
// Like a painter, bends the light a little toward the viewer: no tree is ever a plain backlit silhouette.
vec3 painterSun() { return unit(uSun.xyz - vec3(uCamFwd.x, 0.0, uCamFwd.z) * 0.75); }
// How far a leaf is turned to the light, -1..1.0 Its place in the crown counts most: a tree has one light and one shade side.
// own: share of its own direction in that.
float sunSide(vec3 n, vec3 crown, float own) { return dot(mix(crown, n, own), painterSun()); }
// Light on a leaf: sun wrapped round the crown, sky from above, closed in by the neighbouring masses.
float leafLight(float side, vec3 n, float open, float sun) {
  float wrap = side * 0.5 + 0.5;
  return (wrap * wrap * mix(0.7, 0.95, sun) + 0.13 * (n.y * 0.5 + 0.5) + 0.03) * mix(0.6, 1.05, smoothstep(0.12, 0.7, open));
}
vec3 green(float hue, vec3 olive, vec3 deep, vec3 sage) { return hue < 0.5 ? mix(olive, deep, hue * 2.0) : mix(deep, sage, hue * 2.0 - 1.0); }
float leafTile() { return 2.6 + 9.0 * uPaint.w; } // metres to a tile of those dabs
// Planes of green from deep shade to light; wob breaks the borders between them.
// d: brush dabs at the place.
vec3 leafPaint(float v, float wob, float hue, float side, float open, vec4 d) {
  v += wob - 0.1 * uPaint.w;
  // The sunward edges of every tree turn a little toward yellow.
  hue = sat(hue + (d.g - 0.5) * 0.5 - 0.18 * smoothstep(0.5, 0.85, v));
  vec3 light = green(hue, vec3(196.0,191.0,111.0)/255.0, vec3(169.0,184.0,107.0)/255.0, vec3(177.0,189.0,138.0)/255.0);
  vec3 mid = mix(green(hue, vec3(124.0,149.0,70.0)/255.0, vec3(85.0,135.0,74.0)/255.0, vec3(102.0,143.0,112.0)/255.0), green(hue, vec3(162.0,174.0,85.0)/255.0, vec3(123.0,163.0,84.0)/255.0, vec3(138.0,170.0,120.0)/255.0), smoothstep(0.46, 0.54, v + (d.g - 0.5) * 0.4));
  vec3 shade = green(hue, vec3(90.0,125.0,70.0)/255.0, vec3(65.0,115.0,80.0)/255.0, vec3(80.0,128.0,110.0)/255.0) * (1.0 + (d.g - 0.5) * 0.24);
  vec3 deep = green(hue, vec3(55.0,91.0,59.0)/255.0, vec3(42.0,86.0,70.0)/255.0, vec3(48.0,94.0,91.0)/255.0);
  vec3 c = washes(shade, mid, light, v, (d.r - 0.5) * 2.0);
  // Open parts that face away from the sun catch the blue of sky and sea instead of going dark.
  float cool = smoothstep(0.12, -0.42, side + (d.r - 0.5) * 0.6) * smoothstep(0.25, 0.55, open);
  c = mix(c, vec3(101.0,154.0,144.0)/255.0, cool * 0.65);
  c = mix(deep, c, smoothstep(0.1, 0.17, v + (d.g - 0.5) * 0.24 + cool * 0.14));
  return c * (1.0 + (d.r - 0.5) * 0.13);
}

uniform sampler2D uLeafTex : filter_linear_mipmap,repeat_disable;
varying vec3 vWorld;
varying vec2 vPaint;
varying vec3 vN;
varying vec3 vCrown;
varying vec4 vTone;
varying vec3 vMark;
varying vec2 vCard;
void vertex(){
 float s=length(MODEL_MATRIX[0].xyz);
 mat3 giro=mat3(MODEL_MATRIX)/s;
 vec3 raiz=MODEL_MATRIX[3].xyz;
 float seed=INSTANCE_CUSTOM.b;
 vec4 own=fract(seed*vec4(91.7,53.3,137.9,71.1));
 float tree=smoothstep(2.4,3.4,s);
 vec3 p=VERTEX;
 float h=sat(p.y);
 p.xz*=mix(vec2(0.8),vec2(1.22),own.xy)*(1.0+tree*1.1*(fract(seed*29.9)-0.5)*(h-0.6)*h);
 p.y+=tree*(own.z-0.5)*0.7*h*(1.0-h);
 p.xz+=tree*0.34*own.w*h*sqrt(h)*sin(own.z*40.0+vec2(1.57,0.0));
 p=giro*p;
 bool folha=UV.x>0.0;
 float phase=folha?CUSTOM0.w:CUSTOM0.z;
 float lag=dot(raiz.xz,uWind.xy)*0.22;
 float bend=uWind.z*(0.016+0.013*sin(uTime*1.15-lag+seed*2.0)+0.005*sin(uTime*2.7-lag*2.0+seed*40.0))*h*h;
 vec3 bob=vec3(sin(uTime*1.9+phase-lag),0.7*sin(uTime*2.3+phase*1.7),cos(uTime*1.6+phase*1.3))*(folha?1.0:CUSTOM0.w)*uWind.z*0.006;
 vec3 centro=raiz+(p+vec3(uWind.x,0.0,uWind.y)*bend+bob)*s;
 vec3 n=giro*NORMAL;
 vN=n;
 vCrown=giro*CUSTOM1.xyz;
 vCard=UV2;
 vMark=vec3(UV.x,UV.y,1.0);
 vTone=vec4(INSTANCE_CUSTOM.g, CUSTOM0.z,1.0,fract(CUSTOM1.w+seed*7.0));
 vec3 delta=vec3(0.0);
 if(folha){
  vec3 face=unit(uCamPos.xyz-centro);
  bool bloom=UV.y>6.5;
  float grow=clamp(7.5*distance(raiz,uCamPos.xyz)*uCamFwd.w/(441.0*s*INSTANCE_CUSTOM.a),1.0,3.6);
  float share=min(INSTANCE_CUSTOM.r,1.17/(grow*grow));
  float size=UV.x*s*min(inversesqrt(share),bloom?1.25:3.6)*sat((share-CUSTOM0.y)/(0.14*share));
  if(dot(n,face)<-0.12)size=0.0;
  if(bloom)centro+=face*UV.x*s*0.4;
  vec3 q=unit(n+face*(bloom?0.7:2.2));
  vec3 side=q.y>-0.99?vec3(1.0-q.x*q.x/(1.0+q.y),-q.x,-q.x*q.z/(1.0+q.y)):vec3(1.0,0.0,0.0);
  vec3 up=unit(n-q*dot(n,q)+vec3(0.0,0.25,0.0)-q*q.y*0.25+cross(side,q)*0.08);
  float roll=CUSTOM0.x+uWind.z*0.07*sin(uTime*3.1+CUSTOM1.w*40.0+phase);
  vec2 r=rot2(-roll)*UV2;
  delta=(cross(up,q)*r.x+up*r.y)*size;
  vN+=delta/(s*0.24);
 }else{
  vTone.y=CUSTOM0.x;
  vCard=CUSTOM0.xy;
 }
 vWorld=centro+delta;
 vec3 w=p*s+delta;
 vPaint=vec2(w.x+w.z*0.45,w.y+w.z*0.6-w.x*0.2)+seed*19.0;
 VERTEX=transpose(giro)*(vWorld-raiz)/s;
}
vec2 atlasAt(float cell){return (vec2(mod(cell,4.0),floor(cell*0.25))+clamp(vCard+0.5,0.004,0.996))*vec2(0.25,0.5);}
void fragment(){
 vec3 cor;
 if(vMark.x>0.0){
  vec4 t = texture(uLeafTex, atlasAt(vMark.y)), dabs = dabsAt(vPaint, leafTile());
  // Leaves shrink one after the other while their card is being exchanged.
  float left = vMark.y > 6.5 ? 1.0 : sat(vMark.z * 1.7 - 0.7 * fract(t.b * 7.3 + vTone.w));
  float px = max(fwidth(t.a), 0.002), inPx = (t.a - 0.5 - 0.5 * (1.0 - left)) / px;
  if (inPx < 0.0) discard;
  vec2 mid = t.rg - 0.5;
  vec3 n = unit(vN);
  float h = fract(t.b * 5.7 + vTone.w), h2 = fract(t.b * 17.3 + vTone.w * 9.1);
  float side = sunSide(n, vCrown, 0.4), v = leafLight(side, n, vTone.y, vTone.z);
  // Line drawing on single leaves fades out before the leaves get too small to carry it.
  float fine = smoothstep(0.09, 0.04, px);
  vec3 c;
  if (vMark.y > 6.5) {
    float r = length(vCard);
    c = washes(vec3(201.0,106.0,96.0)/255.0, vec3(228.0,138.0,116.0)/255.0, vec3(242.0,171.0,147.0)/255.0, v + (t.b - 0.5) * 0.3, h - 0.5);
    c = mix(c, vec3(189.0,84.0,77.0)/255.0, smoothstep(0.14, 0.07, r + (h2 - 0.5) * 0.04));
    // Coral sinks into dusty rose with the distance.
    c = mix(c, vec3(201.0,154.0,136.0)/255.0, 0.75 * smoothstep(0.1, 0.5, uPaint.w));
    c = mix(c, vec3(90.0,42.0,38.0)/255.0, 0.4 * fine * smoothstep(1.4, 0.6, inPx));
  } else {
    bool sprig = vMark.y > 4.5;
    float wob = (h - 0.5) * 0.07 + (h2 < 0.1 ? -0.2 : h2 > 0.95 ? 0.16 : 0.0) + (sprig ? 0.08 : 0.0);
    c = leafPaint(v, wob, vTone.x, side, vTone.y, dabs);
    // Pigment pools at the edge of the odd leaf.
    c *= 1.0 - 0.13 * step(0.62, h) * smoothstep(0.62, 0.5, t.a);
    c = mix(c, vec3(58.0,59.0,38.0)/255.0, 0.35 * (sprig ? 1.0 : step(0.93, h) * 0.8) * fine * smoothstep(1.4, 0.6, inPx));
  }

 cor=sunTint(c,1.0);
 }else if(vMark.y>0.5){
 float lado=sunSide(vN,vCrown,0.4);
 cor=leafPaint(leafLight(lado,vN,vTone.y,0.8),-0.06,vTone.x,lado,vTone.y,dabsAt(vPaint,leafTile()));
 }else{
 float luz=dot(normalize(vN),painterSun());
 float gr=texture(uDabTex,vCard*vec2(1.0,0.4)).r-0.5;
 cor=washes(vec3(0.26,0.205,0.19),vec3(0.445,0.34,0.28),vec3(0.685,0.52,0.36),0.41+0.38*luz+0.2*gr-vMark.y*0.44,gr);
 }
 ALBEDO=linearizar(distante(cor,vWorld));
}

void light(){
 if(LIGHT_IS_DIRECTIONAL) DIFFUSE_LIGHT += mix(vec3(0.61,0.70,0.82),vec3(1.0),ATTENUATION);
}
