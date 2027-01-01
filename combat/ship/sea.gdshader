// Mar aberto adaptado da ilha pintada (Shadeland, Shikhar 2026, MIT).
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
#include "res://combat/ship/hull.gdshaderinc"
uniform sampler2D uNoiseTex : filter_linear_mipmap,repeat_enable;
uniform sampler2D uDabTex : filter_linear_mipmap,repeat_enable;
uniform float segundo;
varying vec3 mundo;
void vertex(){
 VERTEX.y=.16*sin(VERTEX.x*.48+segundo)+.12*sin(VERTEX.z*.61-segundo*1.35);
 mundo=VERTEX;
}
void fragment(){
 vec2 p=mundo.xz;
 vec3 olho=normalize((inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xyz-mundo);
 float dist=length(VERTEX);
 vec2 deriva=vec2(.21,-.37)*segundo;
 vec2 tinta=texture(uDabTex,(p+deriva)/17.).rg-.5;
 float onda=texture(uNoiseTex,(p-deriva)/29.+tinta*.024).g;
 float crista=texture(uNoiseTex,(p+deriva)*vec2(.094,.23)+tinta*.03).r;
 float fina=texture(uDabTex,p/2.3+deriva*.12).g;
 float luz=smoothstep(.35,.73,onda*.55+crista*.45+tinta.x*.27);
 vec3 cor=mix(vec3(.002,.021,.086),vec3(.006,.05,.134),luz);
 cor=mix(cor,vec3(.008,.029,.103),smoothstep(27.,166.,dist));
 float reflexo=pow(max(0.,dot(normalize(-olho.xz),normalize(vec2(-.395,.919)))),64.);
 cor+=vec3(.26,.51,.91)*reflexo*(.036+.58*luz*luz)*(1.-smoothstep(.05,.56,olho.y));
 cor=mix(cor,vec3(.008,.028,.098),smoothstep(185.,308.,dist));
 ALBEDO=encontro_do_casco(cor,mundo,vec3(.38,.66,.85),fina,onda,crista);
}
