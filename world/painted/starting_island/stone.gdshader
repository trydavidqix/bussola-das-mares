// Portado de Shadeland, Copyright (c) 2026 Shikhar, licenca MIT
shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#include "res://world/painted/starting_island/island.gdshaderinc"
varying vec3 vWorld;

varying vec4 tinta;
varying vec3 normalPedra;
void vertex(){
 tinta=INSTANCE_CUSTOM;
 vWorld=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
 normalPedra=normalize(transpose(inverse(mat3(MODEL_MATRIX)))*NORMAL);
}
void fragment(){
 vec3 n=normalize(normalPedra);
 vec2 p=vec2(vWorld.x+vWorld.y*0.3,vWorld.z+vWorld.y);
 vec4 d=dabsAt(p,2.7);
 vec4 r=noiseAt(p,4.2);
 float lum=dot(uSun.xyz,n)+0.28*(d.r-0.5)+0.22*(r.g-0.5);
 float altura=smoothstep(-0.40,0.12,vWorld.y);
 vec3 sombra=mix(vec3(0.24,0.30,0.39),vec3(0.36,0.31,0.36),altura);
 vec3 c=mix(sombra,tinta.rgb,smoothstep(-0.66,-0.32,lum)*0.55+0.45*smoothstep(-0.1,0.03,lum));
 c=mix(c,min(tinta.rgb*1.22+vec3(0.12,0.08,0.04),vec3(1.0)),smoothstep(0.48,0.62,lum)*0.78);
 c+=vec3(0.12,0.08,0.05)*(d.g+r.g-1.0)+vec3(0.07,0.06,0.05)*(tinta.a-0.5);
 c*=0.81+0.19*smoothstep(-0.09,0.22,vWorld.y);
 c*=1.0-0.15*smoothstep(0.57,0.72,r.r)*smoothstep(0.32,0.44,d.r);
 ALBEDO=linearizar(distante(c,vWorld));
 NORMAL=normalize(mat3(VIEW_MATRIX)*n);
}
void light(){
 if(LIGHT_IS_DIRECTIONAL) DIFFUSE_LIGHT += mix(vec3(0.62,0.67,0.85),vec3(1.0),ATTENUATION);
}
