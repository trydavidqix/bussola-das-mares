shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform sampler2D uNoiseTex : filter_linear_mipmap,repeat_enable;
uniform sampler2D uDabTex : filter_linear_mipmap,repeat_enable;
uniform float segundo;
varying vec3 mundo;
void vertex(){
 VERTEX.y=.21*sin(VERTEX.x*.25+segundo)+.12*sin(VERTEX.z*.4-segundo*1.35);
 VERTEX.xz*=1.+5.*smoothstep(135.,325.,length(VERTEX.xz));
 mundo=VERTEX;
}
void fragment(){
 vec2 p=mundo.xz;
 vec3 olho=normalize((inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xyz-mundo);
 float dist=length(VERTEX);
 vec2 deriva=vec2(.21,-.37)*segundo;
 vec2 tinta=texture(uDabTex,(p+deriva)/23.).rg-.5;
 float onda=texture(uNoiseTex,(p-deriva)/29.+tinta*.024).g;
 float crista=texture(uNoiseTex,(p+deriva)*vec2(.047,.16)+tinta*.03).r;
 float luz=smoothstep(.22,.85,onda*.55+crista*.45+tinta.x*.27);
 float perto=1.-smoothstep(12.,44.,length(p)+8.*tinta.x);
 vec3 cor=mix(vec3(.012,.075,.137),vec3(.038,.197,.229),luz);
 cor+=perto*vec3(.007,.19,.111)*(.27+luz);
 float reflexo=pow(max(0.,dot(normalize(-olho.xz),normalize(vec2(.88,-.45)))),18.);
 cor+=vec3(1.,.51,.19)*reflexo*(.036+.58*luz*luz)*(1.-smoothstep(.05,.56,olho.y));
 float ouro=smoothstep(.54,.77,luz+crista*.18+tinta.x*.38);
 cor+=vec3(1.,.52,.14)*ouro*reflexo*(.41+1.6*reflexo);
 vec3 bruma=vec3(.84,.515,.342)+vec3(.16,.069,.021)*reflexo;
 float ar=smoothstep(40.,430.,dist)*.81;
 cor=mix(cor,bruma,mix(ar,1.,smoothstep(165.,610.,dist)));
 ALBEDO=cor;
}