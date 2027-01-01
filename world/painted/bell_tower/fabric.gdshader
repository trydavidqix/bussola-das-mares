shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D fibra : filter_linear_mipmap,repeat_enable;
uniform float fase;
void vertex(){
	float t = TIME*2.7 + fase;
	float solto = UV.y * UV.y;
	VERTEX.z += solto * (.15*sin(t + UV.x*4. + UV.y*1.6)+.14) + .038*sin(UV.x*16.);
	VERTEX.x += .13*solto*sin(t+UV.y*2.);
	VERTEX.y -= .23 * (1.-abs(UV.x-.5)*2.) * solto;
}
void fragment(){
	vec2 limite = min(UV,vec2(1.)-UV);
	float margem = min(limite.x,limite.y*1.88);
	vec3 azul = mix(vec3(.006,.035,.15),vec3(.02,.155,.39),UV.x+.22*sin(UV.x*18.));
	vec3 ouro = vec3(.96,.53,.105);
	float filete = 1.-smoothstep(.007,.012,abs(margem-.037));
	vec3 cor = mix(azul,ouro,max(filete,1.-smoothstep(.01,.014,margem)));
	ALBEDO = cor*(.83+.24*texture(fibra,UV*vec2(1.3,1.96)).g+.11*sin(UV.x*18.));
	ROUGHNESS = .92;
}
