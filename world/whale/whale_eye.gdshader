shader_type spatial;
render_mode cull_back, depth_draw_opaque;

uniform float fase = 0.0;
uniform float dobra = 0.35;
uniform float cauda : hint_range(-1.0, 1.0) = 0.0;
uniform float nivel_agua = 0.0;

uniform vec2 olhar_e = vec2(0.0, 0.0);
uniform vec2 olhar_d = vec2(0.0, 0.0);
uniform float piscar : hint_range(0.0, 1.0) = 0.0;

uniform vec3 cor_esclera : source_color = vec3(0.68, 0.72, 0.70);
uniform vec3 cor_iris : source_color = vec3(0.24, 0.14, 0.07);
uniform vec3 cor_iris_clara : source_color = vec3(0.46, 0.30, 0.14);
uniform vec3 cor_pupila : source_color = vec3(0.03, 0.035, 0.045);
uniform vec3 cor_palpebra : source_color = vec3(0.08, 0.17, 0.23);
uniform vec3 cor_abismo : source_color = vec3(0.012, 0.052, 0.098);

varying vec3 pos_mundo;
varying vec3 dir_globo;
varying float lado_olho;
varying float parte_palpebra;

void dobrar_baleia(inout vec3 p, inout vec3 n) {
	float u = clamp((p.z + 23.0) / 46.0, 0.0, 1.0);

	float amp = dobra * (0.14 + 2.85 * pow(u, 1.85));
	float ang_onda = u * 4.35 - fase;
	float dy_nado = sin(ang_onda) * amp;

	float damp_dz = dobra * 2.85 * 1.85 * pow(max(u, 0.0001), 0.85) / 46.0;
	float dydz = cos(ang_onda) * (4.35 / 46.0) * amp + sin(ang_onda) * damp_dz;
	float incl_nado = atan(clamp(dydz, -0.55, 0.55));
	float cn = cos(incl_nado);
	float sn = sin(incl_nado);

	p.y += dy_nado;
	n = vec3(n.x, n.y * cn + n.z * sn, -n.y * sn + n.z * cn);

	float lat = sin(u * 2.6 - fase * 0.5) * 0.22 * dobra * pow(u, 1.4);
	p.x += lat;
	n = normalize(n);
}

void vertex() {
	// UV.x guarda coordenada horizontal no globo (-1..1), UV.y vertical (-1..1)
	// COLOR.r = 1.0 se olho direito, 0.0 se olho esquerdo; COLOR.g = 1.0 se anel de palpebra
	lado_olho = COLOR.r;
	parte_palpebra = COLOR.g;
	dir_globo = vec3(UV.x, UV.y, COLOR.b);

	vec3 p = VERTEX;
	vec3 n = NORMAL;
	dobrar_baleia(p, n);
	VERTEX = p;
	NORMAL = n;
	pos_mundo = (MODEL_MATRIX * vec4(p, 1.0)).xyz;
}

void fragment() {
	vec3 cor = cor_palpebra;

	if (parte_palpebra < 0.5) {
		vec2 desv = lado_olho > 0.5 ? olhar_d : olhar_e;
		// Coordenadas locais na face do olho (x = frente/tras, y = cima/baixo)
		vec2 q = dir_globo.xy - desv;
		float dist = length(q);

		// Esclera suave escurecida nas bordas
		float borda = smoothstep(0.55, 0.98, length(dir_globo.xy));
		vec3 base_olho = mix(cor_esclera, cor_palpebra * 0.75, borda * 0.72);

		// Iris ambar-castanha meiga com anel morno
		float m_iris = 1.0 - smoothstep(0.46, 0.54, dist);
		float anel_quente = smoothstep(0.24, 0.42, dist) * (1.0 - smoothstep(0.42, 0.50, dist));
		vec3 iris_cor = mix(cor_iris, cor_iris_clara, anel_quente * 0.85 + smoothstep(-0.2, 0.35, -q.y) * 0.35);

		// Pupila escura calma (ligeiramente oval horizontal como cetaceos)
		float d_pupila = length(vec2(q.x * 0.88, q.y * 1.08));
		float m_pupila = 1.0 - smoothstep(0.22, 0.28, d_pupila);

		cor = mix(base_olho, iris_cor, m_iris);
		cor = mix(cor, cor_pupila, m_pupila);

		// Pequeno brilho pintado de vida no olho (nao plastico)
		float ponto_luz = 1.0 - smoothstep(0.04, 0.10, length(q - vec2(-0.14, 0.16)));
		cor = mix(cor, vec3(0.92, 0.94, 0.90), ponto_luz * 0.78);

		// Palpebra fecha suavemente de cima e um pouco de baixo com piscar (0..1)
		float corte_sup = mix(0.68, -0.22, piscar);
		float corte_inf = mix(-0.74, -0.18, piscar);
		float coberto_sup = smoothstep(corte_sup - 0.08, corte_sup + 0.04, dir_globo.y);
		float coberto_inf = 1.0 - smoothstep(corte_inf - 0.04, corte_inf + 0.08, dir_globo.y);
		float dobra_palp = clamp(coberto_sup + coberto_inf, 0.0, 1.0);
		// Sombra suave da palpebra superior sobre o olho
		float sombra_palp = smoothstep(corte_sup - 0.24, corte_sup, dir_globo.y) * (1.0 - coberto_sup);
		cor *= mix(1.0, 0.62, sombra_palp);
		cor = mix(cor, cor_palpebra, dobra_palp);
	} else {
		// Anel carnudo ao redor do olho
		cor = mix(cor_palpebra * 0.72, cor_palpebra * 1.12, clamp(dir_globo.z, 0.0, 1.0));
	}

	float h_agua = pos_mundo.y - nivel_agua;
	if (h_agua < 0.0) {
		float prof = -h_agua;
		vec3 abs_luz = exp(-prof * vec3(0.30, 0.145, 0.088));
		cor *= abs_luz;
		float neblina_mar = 1.0 - exp(-prof * 0.105);
		vec3 tom_fundo = mix(vec3(0.020, 0.095, 0.155), cor_abismo, clamp(prof / 11.0, 0.0, 1.0));
		cor = mix(cor, tom_fundo, neblina_mar * 0.86);
	}

	ALBEDO = cor;
	METALLIC = 0.0;
	ROUGHNESS = parte_palpebra < 0.5 ? 0.55 : 0.90;
	SPECULAR = 0.14;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float att = smoothstep(0.15, 0.85, ATTENUATION);
	float sombra_meio = smoothstep(-0.30, 0.12, ndl);
	float meio_luz = smoothstep(0.25, 0.65, ndl);
	float banda = mix(0.32, 0.68, sombra_meio);
	banda = mix(banda, 1.0, meio_luz);
	vec3 tinta = mix(vec3(0.72, 0.85, 0.98), vec3(1.02, 1.00, 0.96), sombra_meio);

	float h_agua = pos_mundo.y - nivel_agua;
	float fator_prof = h_agua < 0.0 ? exp(h_agua * 0.14) : 1.0;

	DIFFUSE_LIGHT += (LIGHT_COLOR / PI) * tinta * banda * att * fator_prof;
}
