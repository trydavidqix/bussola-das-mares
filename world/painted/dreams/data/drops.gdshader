shader_type spatial;
render_mode cull_disabled, specular_disabled;
void vertex(){
 float id = float(INSTANCE_ID)+1.;
 vec3 seed = fract(vec3(.754877,.56984,.21373)*id);
 float t = fract(TIME+seed.x);
 float s = (1.-t*t)*(.45+seed.y);
 vec3 salto=vec3(5.1*(seed.z-.5)+(seed.x-.5)*t*3.,t*(5.+5.*seed.y-10.*t),-3.1*seed.y*t);
 vec4 centro=MODEL_MATRIX*vec4(salto,1.);
 POSITION=PROJECTION_MATRIX*(VIEW_MATRIX*centro+vec4(VERTEX.xy*s,0.,0.));
}
void fragment(){
 if(distance(UV,vec2(.5))>.48)discard;
 ALBEDO=vec3(.83,.97,1.);
 NORMAL=mat3(VIEW_MATRIX)*vec3(0.,1.,0.);
}
