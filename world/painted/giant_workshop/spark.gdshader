shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add;
uniform vec3 cor : source_color;
uniform float perto = 0.;
void vertex(){
	vec3 escala = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),1.);
	MODELVIEW_MATRIX = mat4(vec4(escala.x,0.,0.,0.),vec4(0.,escala.y,0.,0.),vec4(0.,0.,1.,0.),
		VIEW_MATRIX*MODEL_MATRIX[3]);
}
void fragment(){
	vec2 r = abs(UV-.5)*2.;
	float d = length(r);
	float cruz = max(0.,1.-sqrt(r.x)-sqrt(r.y));
	float brilho = pow(1.-min(1.,d),3.)*.52 + 2.8*cruz;
	ALBEDO = cor*2.7;
	ALPHA = clamp(brilho,0.,1.)*smoothstep(perto,perto+.28,-VERTEX.z);
}
