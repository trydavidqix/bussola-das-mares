shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#include "res://world/painted/starting_island/island.gdshaderinc"
varying vec3 mundo;

void vertex() {
 mundo = VERTEX;
}

void fragment() {
 vec2 p = mundo.xz;
 float d = mundo.y-heightAt(p);
 vec2 deriva = vec2(-.024,.012)*uTime;
 vec4 cor = texture(uDabTex,p/19.+deriva*.23);
 vec4 onda = texture(uNoiseTex,p*vec2(.055,.094)+deriva);
 vec4 traco = texture(uDabTex,p*vec2(.18,.41)+deriva+onda.rg*.035);
 float fundo = smoothstep(.01,1.42,d+.32*(cor.g-.5));
 vec3 c = mix(vec3(.58,.8,.68),vec3(.095,.396,.50),fundo);
 c = mix(c,vec3(.22,.62,.62),.44*smoothstep(.43,.58,cor.r));
 float ceu = 1.-abs(normalize(CAMERA_POSITION_WORLD-mundo).y);
 c = mix(c,vec3(.48,.73,.81),.56*smoothstep(.47,.67,onda.g*.6+traco.r*.4)*ceu);
 c += (traco.g-.5)*.064+(cor.r-.5)*.082;
 float brilho = smoothstep(.67,.745,traco.g*.6+onda.r*.4);
 float borda = (1.-smoothstep(.015,.095,d)) * smoothstep(.38,.62,cor.r);
 c = mix(c,vec3(.95,.976,.86),max(borda,brilho)*.89);
 ALBEDO = linearizar(distante(c*cloudShade(p),mundo));
 NORMAL = mat3(VIEW_MATRIX)*vec3(0.,1.,0.);
}
void light(){
 if(LIGHT_IS_DIRECTIONAL) DIFFUSE_LIGHT += mix(vec3(.47,.59,1.04),vec3(1.),ATTENUATION);
}
