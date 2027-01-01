shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
void vertex(){
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0]*length(MODEL_MATRIX[0].xyz),INV_VIEW_MATRIX[1]*length(MODEL_MATRIX[1].xyz),INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment(){
	vec2 p = (UV-.5)*2.;
	p.y = -p.y+.13-.42*sqrt(abs(p.x));
	float d = length(p);
	float halo = 1.-smoothstep(.42,.93,d);
	ALBEDO = mix(vec3(.015,.66,.82),vec3(.76,1.,1.),1.-smoothstep(.32,.54,d));
	ALPHA = max(.58*halo,1.-smoothstep(.54,.56,d));
}
