shader_type spatial;
render_mode cull_disabled, shadows_disabled, depth_draw_never;

uniform float sopro_t : hint_range(0.0, 1.0) = 0.0;
uniform vec3 cor_vapor : source_color = vec3(0.92, 0.96, 0.98);
uniform vec3 cor_vapor_sombra : source_color = vec3(0.68, 0.80, 0.88);

varying float opacidade_v;
varying float e_gota_v;
varying vec3 norm_local;

void vertex() {
	// COLOR.r = atraso inicial (0..0.42), COLOR.g = velocidade normalizada (0..1 -> 0.7..1.35)
	// COLOR.b = lado em V (0..1 -> -1..1), COLOR.a = 1.0 se gota, 0.0 se vapor
	// UV.x = altura alvo (m), UV.y = abertura lateral (m), UV2 = deslocamento base (x, z)
	float atraso = COLOR.r;
	float vel = mix(0.70, 1.35, COLOR.g);
	float lado = (COLOR.b - 0.5) * 2.0;
	e_gota_v = COLOR.a;
	norm_local = NORMAL;

	float vida = clamp((sopro_t - atraso) / max(0.05, 1.0 - atraso), 0.0, 1.0);

	// Subida macia com desaceleracao e gravidade nas gotas
	float alt_max = UV.x;
	float abertura = UV.y;
	float sobe = 1.0 - pow(1.0 - vida, 2.2);
	float y_desl = alt_max * sobe * vel;
	if (e_gota_v > 0.5) {
		// Gotas fazem arco parabolico mais nitido e caem de volta
		y_desl = alt_max * (2.6 * vida - 2.35 * vida * vida) * vel;
		y_desl = max(y_desl, -0.4);
	}

	float x_desl = UV2.x + lado * abertura * pow(vida, 0.78);
	// Leve deriva para tras (+Z) acompanhando o deslocamento da baleia
	float z_desl = UV2.y + (0.6 + 2.4 * vida) * vida;

	// Expansao macia das nuvens de vapor; gotas ficam miudas
	float escala = e_gota_v > 0.5
		? mix(0.5, 1.0, smoothstep(0.0, 0.12, vida)) * (1.0 - smoothstep(0.75, 1.0, vida))
		: mix(0.28, 2.35, pow(vida, 0.65));

	vec3 p = VERTEX * escala + vec3(x_desl, y_desl, z_desl);
	VERTEX = p;

	float entra = smoothstep(0.0, 0.14, vida);
	float sai = 1.0 - smoothstep(0.42, 1.0, vida);
	if (e_gota_v > 0.5) {
		sai = 1.0 - smoothstep(0.68, 1.0, vida);
	}
	float global_fim = 1.0 - smoothstep(0.82, 1.0, sopro_t);
	opacidade_v = entra * sai * global_fim * (e_gota_v > 0.5 ? 0.78 : 0.42);
}

void fragment() {
	float borda = pow(clamp(abs(dot(normalize(NORMAL), VIEW)), 0.0, 1.0), 1.35);
	float luz_topo = smoothstep(-0.4, 0.7, norm_local.y);
	ALBEDO = mix(cor_vapor_sombra, cor_vapor, luz_topo);
	ALPHA = clamp(opacidade_v * mix(0.25, 1.0, borda), 0.0, 0.85);
	ROUGHNESS = 0.95;
	METALLIC = 0.0;
	SPECULAR = 0.05;
}
