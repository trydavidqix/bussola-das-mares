shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#include "res://world/painted/valley/valley.gdshaderinc"
varying vec3 mundo;
uniform sampler2D imagem : filter_linear,repeat_disable;
uniform vec2 centro;
uniform vec2 escala;
uniform bool descoberta;
uniform float revelar = 0.;

void vertex() {
 mundo = VERTEX;
 float queda = (1.-smoothstep(-64.,-58.,mundo.z))*smoothstep(3.55,5.,mundo.y)*(1.-smoothstep(17.,21.,mundo.y));
 
 VERTEX = mundo;
}

void fragment() {
 vec2 p = mundo.xz;
 float d = mundo.y-heightAt(p);
 if(p.y>20.) d*=3.2;
 vec2 deriva = vec2(-.006,p.y< -45.? .06 : -.029)*uTime;
 vec4 cor = texture(uDabTex,p/19.+deriva*.23);
 vec4 onda = texture(uNoiseTex,p*vec2(.055,.094)+deriva);
 vec4 traco = texture(uDabTex,p*vec2(.18,.41)+deriva+onda.rg*.035);
 float fundo = smoothstep(.01,1.42,d+.32*(cor.g-.5));
 vec3 c = mix(vec3(.58,.8,.68),vec3(.125,.49,.54),fundo);
 c = mix(c,vec3(.29,.69,.65),.44*smoothstep(.43,.58,cor.r));
 float ceu = 1.-abs(normalize(CAMERA_POSITION_WORLD-mundo).y);
 c = mix(c,vec3(.48,.73,.81),.56*smoothstep(.47,.67,onda.g*.6+traco.r*.4)*ceu);
 c += (traco.g-.5)*.064+(cor.r-.5)*.082;
 float brilho = smoothstep(.67,.745,traco.g*.6+onda.r*.4);
 float borda = (1.-smoothstep(.015,.095,d)) * smoothstep(.38,.62,cor.r);
 c = mix(c,vec3(.95,.976,.86),max(borda,brilho)*.89);

 float alto = smoothstep(1.83,2.03,mundo.y)*(1.-smoothstep(-27.,-26.,p.y));
 // O veio fica mais estreito no alto e se abre em fios perto do impacto.
 float altura = clamp((mundo.y-1.83)/13.,0.,1.);
 float eixo = (p.x-15.);
 vec2 fita=vec2((eixo+.07*sin(eixo*5.+mundo.y*.43))*.33,mundo.y*.027+uTime*.39);
 vec4 fibra=texture(uDabTex,fita+vec2(.014*sin(mundo.y*.62),0.));
 vec4 fio=texture(uNoiseTex,fita*vec2(.52,.38)+vec2(.0,.13*uTime));
 float franja = 1.53 + .24*(1.-altura) + .38*(fio.r-.5) + .3*(fibra.g-.5);
 if(alto>.1 && abs(eixo)>franja+.85*(1.-alto)) discard;
 float fluxo = texture(uNoiseTex,vec2(eixo*.43,mundo.y*.014+uTime*.21)).g;
 float espuma=smoothstep(.36,.7,.40*fibra.g+.38*fio.r+.22*fluxo);
 vec3 seda=mix(vec3(.26,.60,.69),vec3(.94,.99,.97),espuma);
 seda+=.10*smoothstep(.54,.65,fibra.b);
 seda = mix(seda,vec3(.86,.95,.94),.65*smoothstep(2.4,3.55,abs(eixo))+.26*(1.-altura));
 c=mix(c,seda,alto);
 float raio=length((p-vec2(15.,-28.6))*vec2(.69,1.));
 float ondas=.5+.5*cos(raio*5.-uTime*4.+onda.g*4.);
 float vapor=1.-smoothstep(.55,2.75,raio+1.6*(traco.g-.5));
 c=mix(c,vec3(.90,.99,.96),vapor*smoothstep(.23,.66,traco.r*.7+ondas*.3));
 ALBEDO = linearizar(distante(c*cloudShade(p),mundo));
 if(p.y>20.){
  ALBEDO=mix(ALBEDO,vec3(.075,.054,.03),.78*(1.-smoothstep(.0,.13,d)));
  if(revelar>0.){
   vec2 uv=descoberta ? (SCREEN_UV-centro)*escala+.5 : vec2(SCREEN_UV.x,1.-SCREEN_UV.y);
   vec4 reflexo=texture(imagem,uv+.014*(onda.rg-.5));
   float peso=descoberta ? 1.-smoothstep(.34,.50,length(uv-.5)) : 1.;
   ALBEDO=mix(ALBEDO,reflexo.rgb*vec3(.91,1.06,1.07),peso*reflexo.a*revelar*.95);
  }
 }
 NORMAL = mat3(VIEW_MATRIX)*vec3(0.,1.,0.);
}
void light(){
 if(LIGHT_IS_DIRECTIONAL) DIFFUSE_LIGHT += mix(vec3(.47,.59,1.04),vec3(1.),ATTENUATION);
}
