shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float noite = 0.0;
uniform sampler2D ruido : repeat_enable,filter_linear_mipmap;
varying vec2 q;
void vertex() {
	q=vec2(VERTEX.x,-VERTEX.z)/1.22;
}
void fragment() {
	float h=q.y;
	vec2 sol=vec2(0.,.26-noite*.41);
	float raio=length(q-sol);
	float agua=texture(ruido,q*vec2(.9,5.)+vec2(TIME*.02,.0)).g;
	float nuvens=texture(ruido,q*vec2(.34,.86)+vec2(TIME*.008,.0)).r;
	vec3 ceu=mix(vec3(1.,.32,.08),vec3(.11,.15,.41),smoothstep(.0,.48,h));
	ceu+=smoothstep(.46,.69,nuvens)*vec3(.61,.24,.14);
	ceu+=vec3(1.,.43,.13)*exp(-raio*6.);
	ceu+=vec3(2.,1.8,.7)*(1.-smoothstep(.078,.082,raio));
	float rastro=exp(-abs(q.x+.08*(agua-.5))*9.);
	float luz=smoothstep(.35,.68,agua+sin(h*280.+agua*12.+TIME)*.13)*rastro;
	vec3 mar=mix(vec3(.019,.059,.16),vec3(.075,.21,.31),agua)+vec3(1.34,.53,.17)*luz;
	vec3 noite_mar=vec3(.009,.027,.093)*(.64+agua);
	vec3 noite_ceu=vec3(.046,.089,.22)*(1.-h)+.08*nuvens;
	ALBEDO=mix(h<.0?mar:ceu,h<.0?noite_mar:noite_ceu,smoothstep(.54,1.,noite));
}
