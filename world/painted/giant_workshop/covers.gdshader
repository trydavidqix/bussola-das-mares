shader_type spatial;

uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic;
instance uniform vec4 capa : source_color = vec4(1.0);

void fragment() {
	vec3 tinta = texture(atlas, UV).rgb;
	// Variar apenas o couro vermelho. Preservar os fechos e as páginas.
	float vermelho = (tinta.r - 1.65 * tinta.g) / max(tinta.r, 0.001);
	float couro = smoothstep(0.05, 0.6, vermelho) * smoothstep(0.4, 0.95, tinta.b / max(tinta.g, 0.001));
	ALBEDO = mix(tinta * vec3(0.73, 0.65, 0.57), capa.rgb * (0.18 + 1.6 * tinta.r), couro);
	ROUGHNESS = 0.94;
}
