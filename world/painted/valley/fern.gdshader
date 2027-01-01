shader_type spatial;
render_mode cull_disabled, specular_disabled, ambient_light_disabled;
uniform sampler2D tinta : repeat_enable,filter_linear_mipmap;
varying vec3 p;
void vertex(){
 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 VERTEX.x+=.011*VERTEX.y*sin(TIME*1.23+p.z*1.83+p.x*.47);
}
void fragment(){
 if(length((SCREEN_UV-vec2(.5,.55))*vec2(1.7,1.))<.25 && length(VERTEX)<3.35) discard;
 vec3 a=texture(tinta,(p.xy+p.zy*.53)*.39).rgb;
 float l=smoothstep(.22,.75,UV.x*.66+UV.y*.13+a.r*.32+.08*abs(NORMAL.y));
 ALBEDO=mix(vec3(.026,.111,.048),vec3(.39,.55,.073),l)*(.69+.54*a.g);
}
void light(){
 if(LIGHT_IS_DIRECTIONAL)DIFFUSE_LIGHT+=mix(vec3(.47,.59,.9),vec3(1.),ATTENUATION);
}
