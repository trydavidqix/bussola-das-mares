shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;

uniform float fase = 0.4;
uniform float suave = 0.9;
uniform sampler2D fundo : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 tom : source_color = vec3(1.,.88,.52);

void vertex() {
	// Plano voltado para a lente, com o tamanho da nuvem em metros.
	VERTEX *= length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = mat4(vec4(1.,0.,0.,0.),vec4(0.,1.,0.,0.),vec4(0.,0.,1.,0.),MODELVIEW_MATRIX[3]);
}

void fragment() {
	vec2 p = UV*2.-1.;
	float t = fase*4.;
	vec2 q = p + .095*sin(p.yx*7.+t) + .038*sin(p.yx*16.-t);
	float vapor = 1.-smoothstep(.15,.88,length(q));
	float luz = exp(-5.*dot(p,p));
	ALBEDO = mix(tom,vec3(1.,.97,.83),luz);
	ALPHA = (vapor*.72+luz*.28)*smoothstep(0.,.32,fase)*(1.-smoothstep(.43,1.,fase));
	// Perto do chão e das paredes a nuvem afina, para não ficar cortada a direito.
	float d = texture(fundo,SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	d = d*2.-1.;
#endif
	vec4 v = INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,d,1.);
	ALPHA *= smoothstep(0.,suave,VERTEX.z-v.z/v.w);
}
