shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, skip_vertex_transform;

uniform float instante;
varying float fase;
varying vec2 arco;

void vertex() {
	float t = clamp((instante-INSTANCE_CUSTOM.x)/INSTANCE_CUSTOM.y,0.,1.);
	vec3 centro = MODEL_MATRIX[3].xyz;
	float raio = (.12+1.-pow(1.-t,1.36))*INSTANCE_CUSTOM.z;
	vec3 p = centro + vec3(VERTEX.x,0.,VERTEX.y)*raio*2.;
	// A inclinação e a altura do pedaço do mar vêm da mesma amostra
	// interpolada que apagou a pegada.
	p.y += dot(p.xz-centro.xz,MODEL_MATRIX[0].xz)+.015;
	VERTEX = (VIEW_MATRIX*vec4(p,1.)).xyz;
	NORMAL = vec3(0.,1.,0.);
	arco = (UV-.5)*2.;
	fase = t;
}

void fragment() {
	float a = atan(arco.y,arco.x);
	float espuma = sin(a*12.+fase*4.7)+sin(a*23.-fase*6.4);
	float d = length(arco)+.008*espuma+.014*sin(3.*a+fase*2.);
	float raio = abs(d-.84);
	float de_dentro = abs(d-.56-.051*sin(a*4.-fase*5.));
	float anel = 1.-smoothstep(.014,.064,raio);
	float fino = 1.-smoothstep(.003,.035,de_dentro);
	float gotas = smoothstep(-.95,.36,espuma);
	float pinta = max(anel*(.47+gotas*.53),fino*gotas*.89);
	if (pinta<.014) discard;
	ALBEDO = mix(vec3(.137,.633,.723),vec3(.85,1.,.956),gotas*.82+anel*.18);
	ALPHA = pinta*(1.-smoothstep(.25,.97,fase));
}
