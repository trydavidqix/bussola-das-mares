shader_type canvas_item;
// Desfoca e escurece o que esta por tras; forca 0 nao muda nada.
uniform sampler2D tela : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float forca : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec3 soma = vec3(0.0);
	vec2 raio = SCREEN_PIXEL_SIZE * 26.0 * forca;
	for (int i = 0; i < 20; i++) {
		float a = float(i) * 2.399963;
		float r = sqrt((float(i) + 0.5) / 20.0);
		soma += textureLod(tela, SCREEN_UV + vec2(cos(a), sin(a)) * r * raio, 2.6 * forca).rgb;
	}
	vec3 cor = soma / 20.0;
	float cinza = dot(cor, vec3(0.3, 0.55, 0.15));
	vec3 noite = mix(vec3(cinza), cor, 0.7) * vec3(0.30, 0.37, 0.50) + vec3(0.008, 0.016, 0.034);
	float coluna = smoothstep(0.62, 0.0, abs(UV.x - 0.5));
	COLOR = vec4(mix(cor, noite * mix(1.0, 0.72, coluna), forca), 1.0);
}
