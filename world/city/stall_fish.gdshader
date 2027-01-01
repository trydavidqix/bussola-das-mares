shader_type spatial;
render_mode cull_back, depth_draw_opaque;

// Shader dedicado para os peixes da banca do mercado (volta 2):
// UV  = coordenadas metricas da superficie (corpo: x comprimento 0..1, y altura metrica; barbatana: x raio, y leque; olho: disco -1..1)
// UV2 = x: ilha fixa (0.0 corpo inteiro, 0.5 barbatanas, 0.75 olhos)
//       y: no corpo: -1 cavidade boca .. 0 cabeca lisa .. +1 tronco escamado; nas barbatanas: densidade de raios

uniform float especie : hint_range(0.0, 2.0) = 0.0;
uniform float aspecto_y : hint_range(0.2, 0.6) = 0.40;
uniform float boca_y : hint_range(-0.5, 0.5) = 0.0;
uniform float guelra_u : hint_range(0.60, 0.85) = 0.742;
uniform vec3 cor_iridescente : source_color = vec3(0.45, 0.82, 0.90);
uniform vec3 cor_iris : source_color = vec3(0.84, 0.82, 0.72);
uniform vec3 cor_marca : source_color = vec3(0.09, 0.24, 0.34);
uniform float escala_escama : hint_range(12.0, 48.0) = 26.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

// Escamas imbricadas discretas apontando para a cauda (-UV.x).
// Retorna vec4(borda_escama, centro_convexo, relevo_x, relevo_y).
vec4 avaliar_escamas(vec2 p) {
	float col_base = floor(p.x);
	float rim = 0.0;
	float crown = 0.5;
	vec2 bump = vec2(0.0);

	for (int k = -1; k <= 1; k++) {
		float cx = col_base + float(k);
		float stagger = 0.5 * mod(abs(cx), 2.0);
		float cy = floor(p.y - stagger + 0.5) + stagger;
		vec2 dvec = p - vec2(cx, cy);
		vec2 scaled = vec2(dvec.x * 0.78, dvec.y * 1.02);
		float dist = length(scaled);
		float cov = 1.0 - smoothstep(0.57, 0.66, dist);
		float c_rim = smoothstep(0.45, 0.62, dist);
		float c_crown = 1.0 - smoothstep(0.0, 0.52, dist);
		vec2 c_bump = scaled * (1.0 - c_rim * 0.42);
		rim = mix(rim, c_rim, cov);
		crown = mix(crown, c_crown, cov);
		bump = mix(bump, c_bump, cov);
	}
	return vec4(rim, crown, bump.x, bump.y);
}

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 t_raw = TANGENT - n * dot(TANGENT, n);
	vec3 t = length(t_raw) > 0.0001
		? normalize(t_raw)
		: normalize(cross(n, abs(n.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0)));
	vec3 b = normalize(cross(n, t));

	float regiao = UV2.x;
	float aux = UV2.y;
	vec3 base_col = COLOR.rgb;
	float ndv = clamp(dot(n, VIEW), 0.0, 1.0);
	float fres = pow(1.0 - ndv, 2.8);

	if (regiao < 0.30) {
		// === CORPO, CABECA, OPERCULO, GUELRA E BOCA ===
		float mascara_esc = clamp(aux, 0.0, 1.0);
		float cavidade_v = clamp(-aux, 0.0, 1.0);
		float altura_norm = clamp(UV.y / max(aspecto_y, 0.1), -1.0, 1.0);

		float n_org = vnoise(UV * vec2(8.5, 10.5));
		float n_fino = vnoise(UV * vec2(21.0, 24.0));
		vec3 cor = base_col * (0.96 + 0.08 * n_org);

		// Padrao natural e distinto por especie (sempre organico, sem linhas retas)
		if (especie < 0.5) {
			// Cavala (peixe0): ondas tigradas azuis-escuras no dorso + brilho turquesa no flanco
			float faixa_dorsal = smoothstep(0.14, 0.62, altura_norm)
				* smoothstep(0.05, 0.22, UV.x)
				* (1.0 - smoothstep(0.66, 0.80, UV.x));
			float onda = sin(UV.x * 62.0 + sin(altura_norm * 5.6 + n_org * 2.4) * 1.55 + n_fino * 1.7);
			float listra = smoothstep(0.18, 0.72, onda) * faixa_dorsal;
			cor = mix(cor, cor_marca, listra * 0.58);
			float reflexo_turq = exp(-pow((altura_norm - 0.10) / 0.24, 2.0)) * mascara_esc;
			cor = mix(cor, cor * 1.06 + vec3(0.015, 0.045, 0.055), reflexo_turq * 0.42);
		} else if (especie < 1.5) {
			// Dourada (peixe1): dorso aco-azulado bem contrastado, flanco prateado metalico, mancha de ombro e brilho dourado limpo na testa
			float dorso_rico = smoothstep(0.24, 0.90, altura_norm);
			cor = mix(cor, cor * vec3(0.54, 0.70, 0.82), dorso_rico * 0.58);
			float faixa_prata = exp(-pow((altura_norm + 0.04) / 0.34, 2.0)) * (1.0 - cavidade_v);
			cor = mix(cor, cor * 1.10 + vec3(0.028, 0.034, 0.040), faixa_prata * 0.48);
			float mancha_ombro = exp(-pow((UV.x - 0.705) / 0.034, 2.0) - pow((altura_norm - 0.24) / 0.15, 2.0));
			cor = mix(cor, cor_marca, mancha_ombro * 0.62);
			float faixa_ouro = exp(-pow((UV.x - 0.885) / 0.032, 2.0) - pow((altura_norm - 0.42) / 0.13, 2.0));
			cor = mix(cor, vec3(0.82, 0.66, 0.26), faixa_ouro * 0.34);
		} else {
			// Pargo Coral (peixe2): dorso terracota-vermelho profundo, manchas suaves coral e rubor rosado na face
			float dorso_quente = smoothstep(0.28, 0.92, altura_norm);
			cor = mix(cor, cor * vec3(0.86, 0.62, 0.54), dorso_quente * 0.44);
			float faixa_coral = smoothstep(0.04, 0.66, altura_norm) * mascara_esc;
			float manchas = smoothstep(0.36, 0.74, vnoise(UV * vec2(15.0, 11.0) + vec2(1.7, 0.4)));
			cor = mix(cor, cor_marca, manchas * faixa_coral * 0.38);
			float rubor = exp(-pow((UV.x - 0.79) / 0.055, 2.0) - pow((altura_norm + 0.06) / 0.26, 2.0));
			cor = mix(cor, vec3(0.68, 0.18, 0.13), rubor * 0.28);
		}

		// Linha lateral discreta ao longo do flanco
		float linha_y = 0.08 + 0.06 * sin(UV.x * 3.14159);
		float linha_lat = exp(-pow((altura_norm - linha_y) / 0.026, 2.0)) * mascara_esc;
		cor = mix(cor, cor * 0.88 + cor_iridescente * 0.05, linha_lat * 0.40);

		// Escamas discretas imbricadas (so no tronco, sem veio de madeira)
		vec4 esc = avaliar_escamas(UV * escala_escama);
		float esc_mod = mix(1.0, 0.925 + 0.095 * esc.y - 0.075 * esc.x, mascara_esc);
		cor *= esc_mod;

		// Fenda da guelra nitida e curva em C (alinhada ao relevo 3D do operculo) + pre-operculo sutil
		float g_span = (1.0 - smoothstep(0.26, 0.52, altura_norm)) * smoothstep(-0.92, -0.68, altura_norm);
		float du_g = UV.x - guelra_u;
		float fenda_g = exp(-pow(du_g / 0.0050, 2.0)) * g_span;
		float sombra_g = exp(-pow((du_g + 0.004) / 0.011, 2.0)) * g_span;
		float borda_op = exp(-pow((du_g - 0.011) / 0.008, 2.0)) * g_span;
		float pre_op_u = guelra_u + 0.056 - 0.016 * altura_norm;
		float pre_op = exp(-pow((UV.x - pre_op_u) / 0.0048, 2.0))
			* (1.0 - smoothstep(-0.02, 0.22, altura_norm))
			* smoothstep(-0.80, -0.52, altura_norm);

		cor = mix(cor, cor * 0.82, sombra_g * 0.38);
		cor = mix(cor, vec3(0.055, 0.032, 0.038), fenda_g * 0.86);
		cor = mix(cor, cor * 1.10 + vec3(0.015), borda_op * 0.42);
		cor = mix(cor, cor * 0.87, pre_op * 0.34);

		// Fenda da boca nitida, curva natural ate o canto da mandibula e labios definidos
		float m_prog = clamp((UV.x - 0.868) / 0.132, 0.0, 1.0);
		float y_boca_curva = boca_y - 0.26 * pow(1.0 - m_prog, 1.35);
		float dy_boca = altura_norm - y_boca_curva;
		float m_span = smoothstep(0.864, 0.890, UV.x);
		float fenda_boca = exp(-pow(dy_boca / (0.024 + 0.028 * m_prog), 2.0)) * m_span;
		float labio_sup = exp(-pow((dy_boca - 0.068) / 0.042, 2.0)) * m_span * smoothstep(0.12, 0.72, m_prog);
		float labio_inf = exp(-pow((dy_boca + 0.065) / 0.040, 2.0)) * m_span * smoothstep(0.12, 0.72, m_prog);

		cor = mix(cor, vec3(0.048, 0.028, 0.034), clamp(fenda_boca * 0.88 + cavidade_v * 0.55, 0.0, 0.92));
		cor = mix(cor, cor * 1.11 + vec3(0.012), (labio_sup + labio_inf) * 0.36);

		// Narina discreta a frente do olho
		vec2 d_nar = vec2((UV.x - 0.926) * 1.0, (altura_norm - 0.24) * 0.26);
		float narina = exp(-dot(d_nar, d_nar) / 0.000042);
		cor = mix(cor, vec3(0.05, 0.04, 0.045), narina * 0.65);

		float cav_total = clamp(max(cavidade_v, max(fenda_g, fenda_boca)), 0.0, 1.0);

		// Iridescencia suave nos angulos rasantes (pele fresca de peixe)
		float flanco = 1.0 - smoothstep(0.42, 0.92, abs(altura_norm));
		cor = mix(cor, mix(cor, cor_iridescente, 0.48), fres * (0.18 + 0.24 * flanco) * (1.0 - cav_total));

		// Micro-relevo suave: escamas + degrau do operculo + labios da boca
		vec2 b_esc = esc.zw * (0.12 * mascara_esc);
		float b_op_x = (-du_g / 0.007) * fenda_g * 0.35 + (borda_op * 0.10);
		float b_boca_y = (-dy_boca / 0.04) * fenda_boca * 0.28;
		NORMAL = normalize(n + t * (b_esc.x + b_op_x) + b * (b_esc.y + b_boca_y));

		float prata_extra = (especie > 0.5 && especie < 1.5) ? 0.10 : 0.0;
		ALBEDO = cor;
		METALLIC = mix(0.08, 0.26 + prata_extra, flanco * (0.45 + 0.55 * mascara_esc)) * (1.0 - cav_total);
		ROUGHNESS = mix(mix(0.24, 0.16, 0.5 * mascara_esc + 0.5 * flanco) + esc.x * 0.045 * mascara_esc, 0.44, cav_total);
		SPECULAR = mix(0.78, 0.36, cav_total);
		CLEARCOAT = mix(0.96, 0.25, cav_total);
		CLEARCOAT_ROUGHNESS = mix(0.065, 0.24, cav_total);
	} else if (regiao < 0.65) {
		// === BARBATANAS FINAS COM RAIOS BEM DEFINIDOS ===
		float u_raio = clamp(UV.x, 0.0, 1.0);
		float v_leque = UV.y;
		float n_raios = mix(9.0, 24.0, clamp(aux, 0.0, 1.0));

		float fase1 = v_leque * n_raios * 6.2831853;
		float fase2 = v_leque * n_raios * 2.0 * 6.2831853;
		float rib1 = pow(0.5 + 0.5 * cos(fase1), 3.0);
		float rib2 = pow(0.5 + 0.5 * cos(fase2), 3.2) * smoothstep(0.42, 0.88, u_raio);
		float rib = clamp(rib1 * 0.90 + rib2 * 0.48, 0.0, 1.0);

		// Contraste claro entre raios osseos luminosos e membrana fina entre eles
		vec3 cor_membrana = base_col * (0.76 + 0.38 * rib);
		// Membrana delicada mais clara perto da ponta, com leve fio escuro na borda
		cor_membrana = mix(cor_membrana, cor_membrana * 1.15 + vec3(0.025), smoothstep(0.55, 0.94, u_raio) * (1.0 - 0.45 * rib) * 0.38);
		float margem = smoothstep(0.89, 1.0, u_raio);
		cor_membrana = mix(cor_membrana, base_col * 0.68, margem * 0.42);
		// Leve gradiente de raiz para fundir naturalmente no corpo
		cor_membrana = mix(base_col * 0.96, cor_membrana, smoothstep(0.0, 0.22, u_raio));

		// Relevo normal forte nos raios para pegar brilho especular do sol
		float d_rib = (-sin(fase1) * 0.36 - sin(fase2) * 0.14 * smoothstep(0.42, 0.88, u_raio))
			* smoothstep(0.04, 0.20, u_raio) * (1.0 - 0.18 * u_raio);
		NORMAL = normalize(n + b * d_rib);

		ALBEDO = cor_membrana;
		METALLIC = mix(0.04, 0.14, rib);
		ROUGHNESS = mix(0.32, 0.16, rib);
		SPECULAR = 0.72;
		CLEARCOAT = 0.76;
		CLEARCOAT_ROUGHNESS = 0.12;
		BACKLIGHT = cor_membrana * (0.28 + 0.32 * u_raio) * (1.0 - 0.45 * rib);
	} else {
		// === OLHO REDONDO NATURAL COM PUPILA AMPLA, IRIS METALICA E BRILHO HUMIDO ===
		vec2 e = UV;
		float r = length(e);
		float ang = atan(e.y, e.x);

		// Pupila ampla (54% do diametro), natural e profunda
		float pupila = 1.0 - smoothstep(0.51, 0.57, r);
		float iris_m = smoothstep(0.51, 0.57, r) * (1.0 - smoothstep(0.80, 0.88, r));
		float orbita = smoothstep(0.78, 0.98, r);

		// Iris metalica com fibras radiais finas e sombra natural da palpebra superior
		float fibras = 0.88 + 0.12 * sin(ang * 16.0 + r * 6.0) * sin(ang * 7.0 - 0.5);
		float sombra_topo = mix(0.68, 1.10, clamp(0.48 - e.y * 0.58, 0.0, 1.0));
		vec3 iris_col = cor_iris * fibras * sombra_topo;
		float anel_pupila = exp(-pow((r - 0.59) / 0.048, 2.0));
		iris_col = mix(iris_col, iris_col * 1.32 + vec3(0.07), anel_pupila * 0.60);

		// Fundo de pupila preto-azulado profundo (olho fresco)
		vec3 pupila_col = mix(vec3(0.008, 0.012, 0.022), vec3(0.022, 0.036, 0.055), smoothstep(0.0, 0.52, r) * 0.45);
		vec3 olho_col = mix(iris_col, pupila_col, pupila);
		// Borda da orbita funde suavemente na pele da cabeca (sem aro de botao)
		olho_col = mix(olho_col, base_col * 0.55, orbita * 0.88);

		// Brilho de cornea nitido e limpo sobre o quadrante superior da pupila
		float glint1 = 1.0 - smoothstep(0.06, 0.14, length(e - vec2(0.18, 0.24)));
		float glint2 = (1.0 - smoothstep(0.035, 0.085, length(e - vec2(-0.22, -0.18)))) * 0.28;

		ALBEDO = olho_col;
		METALLIC = mix(0.04, 0.52, iris_m) * (1.0 - orbita);
		ROUGHNESS = mix(0.04, 0.24, orbita);
		SPECULAR = 0.98;
		CLEARCOAT = mix(1.0, 0.65, orbita);
		CLEARCOAT_ROUGHNESS = mix(0.02, 0.12, orbita);
		EMISSION = vec3(0.96, 0.98, 1.0) * (glint1 * 0.62 + glint2 * 0.16 + fres * 0.05 * (1.0 - orbita));
	}
}
