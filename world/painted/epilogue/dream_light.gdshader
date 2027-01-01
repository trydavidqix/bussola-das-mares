shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

uniform sampler2D pintura : source_color, filter_linear_mipmap;
uniform float altura = 0.0;
uniform float pulso = 0.0;
varying float y;

void vertex() {
	y = VERTEX.y;
}

void fragment() {
	vec3 tinta = texture(pintura, UV).rgb;
	float feito = 1.0 - smoothstep(altura - 0.06, altura + 0.06, y);
	float borda = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.4);
	float risco = pow(0.5 + 0.5 * sin(y * 140.0 + pulso), 10.0);
	vec3 azul = vec3(0.06, 0.63, 1.0);
	vec3 rastro = azul * (borda * 1.15 + risco * 0.22 + 0.085);
	float chama = 1.0 - smoothstep(0.0, 0.095, abs(altura - y));
	ALBEDO = mix(tinta * vec3(0.075, 0.32, 0.62), tinta, feito);
	EMISSION = rastro * (1.0 - feito) + vec3(1.8, 1.1, 0.3) * chama;
	ROUGHNESS = 0.58;
	METALLIC = 0.17;
}
