shader_type spatial;
render_mode cull_back;

// Shader pintado do interior do farol para as pecas detalhadas da subida do mico e da sala de baixo.
// COLOR.rgb = cor linear base por vertice; COLOR.a = ID do material (id / 255.0).
// UV = coordenadas parametricas proprias de cada peca.
// UV2.x = oclusao geometrica (0..1); UV2.y = mascara de detalhe (ferrugem, desgaste, cera, desfiado, etc.).

varying vec3 pos_local;
varying vec3 norm_local;

float hash31(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float n000 = hash31(i + vec3(0.0, 0.0, 0.0));
	float n100 = hash31(i + vec3(1.0, 0.0, 0.0));
	float n010 = hash31(i + vec3(0.0, 1.0, 0.0));
	float n110 = hash31(i + vec3(1.0, 1.0, 0.0));
	float n001 = hash31(i + vec3(0.0, 0.0, 1.0));
	float n101 = hash31(i + vec3(1.0, 0.0, 1.0));
	float n011 = hash31(i + vec3(0.0, 1.0, 1.0));
	float n111 = hash31(i + vec3(1.0, 1.0, 1.0));
	float nx00 = mix(n000, n100, f.x);
	float nx10 = mix(n010, n110, f.x);
	float nx01 = mix(n001, n101, f.x);
	float nx11 = mix(n011, n111, f.x);
	float nxy0 = mix(nx00, nx10, f.y);
	float nxy1 = mix(nx01, nx11, f.y);
	return mix(nxy0, nxy1, f.z);
}

float fbm3(vec3 p) {
	float v = 0.0;
	float amp = 0.54;
	for (int i = 0; i < 3; i++) {
		v += amp * noise3(p);
		p = p * 2.07 + vec3(13.7, 7.3, 19.1);
		amp *= 0.48;
	}
	return v;
}

void vertex() {
	pos_local = VERTEX;
	norm_local = normalize(NORMAL);
}

void fragment() {
	float mid = floor(COLOR.a * 255.0 + 0.5);
	float ao = clamp(UV2.x, 0.0, 1.0);
	float det = clamp(UV2.y, 0.0, 1.0);
	vec3 base = COLOR.rgb;

	vec3 albedo = base;
	float rough = 0.78;
	float metal = 0.0;
	float spec = 0.35;

	if (mid < 0.5) {
		// 0: Ferro forjado cinzento-escuro quente (sem azul/roxo) com pincelada e ponta de ferrugem.
		float pincel = fbm3(pos_local * 4.8);
		float martelo = noise3(pos_local * 24.0 + vec3(2.1, 5.4, 1.3));
		float micro = noise3(pos_local * 52.0);
		float r_ruido = fbm3(pos_local * 6.5 + vec3(7.4, 2.3, 11.2));

		float ferrugem = smoothstep(0.42, 0.80, r_ruido * 0.56 + det * 0.80) * (0.24 + 0.76 * det);
		ferrugem = clamp(ferrugem, 0.0, 0.72);

		vec3 ferro = base * (0.74 + 0.46 * pincel) * (0.88 + 0.22 * martelo);
		float quina = max(norm_local.y, 0.0) * (1.0 - ferrugem);
		ferro *= (1.0 + 0.10 * quina);

		vec3 cor_ferrugem = vec3(0.28, 0.105, 0.038) * (0.80 + 0.36 * pincel);
		albedo = mix(ferro, cor_ferrugem, ferrugem);
		albedo *= mix(0.45, 1.03, ao);

		metal = mix(0.22, 0.03, ferrugem);
		rough = clamp(mix(0.64, 0.91, ferrugem) + (0.5 - martelo) * 0.16 + (0.5 - micro) * 0.06, 0.48, 0.96);
		spec = mix(0.42, 0.20, ferrugem);
	} else if (mid < 1.5) {
		// 1: Cera de vela quente pintada (lisa, sem trama de tecido).
		float pincel_c = fbm3(pos_local * 10.5 + vec3(3.1, 8.7, 1.9));
		float mancha = noise3(pos_local * 26.0);
		vec3 cera = base * (0.88 + 0.20 * pincel_c) * (0.95 + 0.09 * mancha);
		cera = mix(cera, cera * vec3(1.04, 0.95, 0.80), det * 0.50);
		vec3 ao_cera = mix(vec3(0.60, 0.46, 0.30), vec3(1.03, 1.01, 0.96), ao);
		albedo = cera * ao_cera;
		metal = 0.0;
		rough = mix(0.58, 0.34, det);
		spec = mix(0.38, 0.48, det);
	} else if (mid < 2.5) {
		// 2: Pavio queimado (base embebida -> carvao preto -> ponta de cinza).
		vec3 cor_base_p = vec3(0.065, 0.042, 0.022);
		vec3 cor_carvao = vec3(0.011, 0.010, 0.009);
		vec3 cor_cinza = vec3(0.13, 0.12, 0.105);
		albedo = mix(cor_base_p, cor_carvao, smoothstep(0.06, 0.42, det));
		albedo = mix(albedo, cor_cinza, smoothstep(0.75, 1.0, det) * 0.72);
		albedo *= mix(0.72, 1.0, ao);
		metal = 0.0;
		rough = 0.95;
		spec = 0.08;
	} else if (mid < 3.5) {
		// 3: Madeira velha talhada (veio longitudinal pintado de alto contraste, marcas de enxó e fendas).
		float pincel_m = fbm3(pos_local * 2.4 + vec3(1.3, 4.7, 2.9));
		float mancha_m = fbm3(pos_local * 0.85 + vec3(7.1, 2.2, 5.4));
		float onda = fbm3(vec3(UV.x * 0.55, UV.y * 3.8, pos_local.z * 0.7 + pos_local.y * 0.6));
		float anel_arg = UV.y * 30.0 + onda * 9.5 + sin(UV.x * 0.9 + pos_local.y * 1.4) * 1.6;
		float veio_a = 0.5 + 0.5 * sin(anel_arg);
		float veio_b = 0.5 + 0.5 * sin(anel_arg * 2.3 + fbm3(vec3(UV.x * 1.6, UV.y * 9.0, 2.1)) * 4.0);
		float risco_fino = smoothstep(0.22, 0.82, noise3(vec3(UV.x * 1.8, UV.y * 42.0 + onda * 6.0, pos_local.y * 1.3)));
		float veio = clamp(veio_a * 0.52 + veio_b * 0.28 + risco_fino * 0.20, 0.0, 1.0);

		// Marcas sutis de talhe a enxó (lascas largas ao longo da viga).
		float enxo = smoothstep(0.25, 0.78, noise3(vec3(UV.x * 4.2, UV.y * 8.5, pos_local.z * 1.5)));

		// Fendas longitudinais escuras bem legiveis acompanhando o veio.
		float s_fenda = abs(sin(UV.y * 11.5 + onda * 4.2 + 0.7));
		float masc_fenda = smoothstep(0.42, 0.68, fbm3(vec3(UV.x * 0.45 + 3.2, UV.y * 2.6, pos_local.z * 0.9)));
		float fenda = (1.0 - smoothstep(0.02, 0.13, s_fenda)) * masc_fenda;

		// Contraste pintado rico: fibras escuras e claras alternadas.
		vec3 mad_esc = base * vec3(0.48, 0.42, 0.36);
		vec3 mad_cla = base * vec3(1.32, 1.20, 1.06);
		vec3 mad = mix(mad_esc, mad_cla, smoothstep(0.14, 0.88, veio));
		mad *= (0.78 + 0.38 * pincel_m) * (0.86 + 0.26 * mancha_m) * (0.90 + 0.18 * enxo);

		// Arestas gastas mais claras e quentes.
		vec3 cor_gasta = base * vec3(1.48, 1.34, 1.14);
		mad = mix(mad, cor_gasta, det * 0.42 * (0.60 + 0.40 * pincel_m));
		mad = mix(mad, base * 0.14, fenda * 0.88);
		albedo = mad * mix(0.32, 1.04, ao);

		metal = 0.0;
		rough = clamp(mix(0.88, 0.66, det * 0.55 + veio * 0.35) + fenda * 0.10, 0.58, 0.96);
		spec = 0.24;
	} else if (mid < 4.5) {
		// 4: Tabua superior clara gasta pelo uso (veio longitudinal pintado sem barras de codigo).
		float pincel_t = fbm3(pos_local * 2.1 + vec3(5.3, 1.9, 7.1));
		float mancha_t = fbm3(pos_local * 0.72 + vec3(1.8, 6.4, 3.3));
		// Desvio nao-periodico usando pos_local + UV.x (nunca repete ao longo dos 10 m).
		float onda_t = fbm3(vec3(UV.x * 0.48 + pos_local.z * 0.37, UV.y * 3.4, pos_local.x * 0.23 + pos_local.y * 0.5));
		float arg_t = UV.y * 28.0 + onda_t * 8.5 + sin(UV.x * 0.65 + pos_local.z * 1.1) * 1.4;
		float veio_t1 = 0.5 + 0.5 * sin(arg_t);
		float veio_t2 = smoothstep(0.18, 0.84, noise3(vec3(UV.x * 1.4 + pos_local.x * 0.19, UV.y * 36.0 + onda_t * 5.2, pos_local.z * 0.9)));
		float veio_t = clamp(veio_t1 * 0.55 + veio_t2 * 0.45, 0.0, 1.0);

		// Fendas finas longitudinais de tabua velha seca.
		float st_f = abs(sin(UV.y * 13.0 + onda_t * 3.8 + 1.9));
		float mt_f = smoothstep(0.50, 0.75, fbm3(vec3(UV.x * 0.38 + 2.7, UV.y * 2.2, pos_local.z * 0.8)));
		float fenda_t = (1.0 - smoothstep(0.015, 0.095, st_f)) * mt_f;

		vec3 t_esc = base * vec3(0.62, 0.53, 0.42);
		vec3 t_cla = base * vec3(1.18, 1.13, 1.03);
		vec3 tabua = mix(t_esc, t_cla, smoothstep(0.14, 0.86, veio_t));
		tabua *= (0.82 + 0.30 * pincel_t) * (0.88 + 0.20 * mancha_t);

		// Faixa central mais gasta/clara pelas passadas, preservando o veio longitudinal pintado.
		vec3 cor_centro = mix(base * vec3(0.76, 0.68, 0.56), base * vec3(1.22, 1.17, 1.06), smoothstep(0.16, 0.84, veio_t));
		vec3 cor_borda = base * vec3(0.74, 0.62, 0.48);
		tabua = mix(cor_borda * (0.80 + 0.36 * veio_t), tabua, smoothstep(0.0, 0.48, det));
		tabua = mix(tabua, cor_centro, smoothstep(0.45, 1.0, det) * 0.52);
		tabua = mix(tabua, base * 0.24, fenda_t * 0.82);
		albedo = tabua * mix(0.46, 1.05, ao);

		metal = 0.0;
		rough = clamp(mix(0.85, 0.64, det) + fenda_t * 0.10, 0.58, 0.94);
		spec = mix(0.22, 0.30, det);
	} else if (mid < 5.5) {
		// 5: Topo cortado da madeira com aneis concentricos (veio de topo) e fendas radiais.
		vec2 p_med = UV - vec2(0.025, -0.020);
		float r_an = length(p_med) + fbm3(pos_local * 7.5) * 0.024;
		float ang_p = atan(p_med.y, p_med.x + 0.0001);
		float aneis = 0.5 + 0.5 * sin(r_an * 88.0 + sin(ang_p * 3.0) * 0.6);
		float aneis2 = 0.5 + 0.5 * sin(r_an * 44.0 + 1.4);
		float padrao = aneis * 0.65 + aneis2 * 0.35;

		float raio_m = smoothstep(0.012, 0.045, length(p_med)) * (1.0 - smoothstep(0.14, 0.23, length(p_med)));
		float f1 = 1.0 - smoothstep(0.025, 0.095, abs(sin((ang_p - 0.55) * 1.5 + r_an * 2.2)));
		float f2 = 1.0 - smoothstep(0.020, 0.075, abs(sin((ang_p + 1.15) * 2.0 - r_an * 1.8)));
		float fenda_r = clamp((f1 + f2 * 0.7) * raio_m, 0.0, 1.0);

		float pincel_e = fbm3(pos_local * 6.0);
		vec3 topo_m = base * (0.64 + 0.50 * padrao) * (0.84 + 0.30 * pincel_e);
		topo_m *= mix(0.76, 1.06, smoothstep(0.02, 0.14, r_an));
		topo_m = mix(topo_m, base * 0.16, fenda_r * 0.88);
		albedo = topo_m * mix(0.40, 1.04, ao);

		metal = 0.0;
		rough = 0.89;
		spec = 0.18;
	} else if (mid < 6.5) {
		// 6: Corda de fibra torcida (fios helicoidais seguindo o sentido das pernas + ponta desfiada).
		float pincel_f = fbm3(pos_local * 5.2 + vec3(2.1, 7.3, 4.5));
		// UV.x = avanco ao longo da perna; UV.y = giro transversal na perna torcida.
		float torcao = UV.y * 22.0 + UV.x * 7.5 + fbm3(pos_local * 14.0) * 1.6;
		float fio_a = 0.5 + 0.5 * sin(torcao);
		float fio_b = 0.5 + 0.5 * sin(torcao * 2.4 + noise3(pos_local * 34.0) * 2.8);
		float fibra_c = clamp(fio_a * 0.58 + fio_b * 0.42, 0.0, 1.0);

		vec3 cor_sulco = base * vec3(0.56, 0.47, 0.36);
		vec3 cor_crista = base * vec3(1.18, 1.13, 1.02);
		vec3 corda_c = mix(cor_sulco, cor_crista, smoothstep(0.15, 0.86, fibra_c));
		corda_c *= (0.84 + 0.30 * pincel_f);
		// Ponta desfiada (det alto): tom ligeiramente mais claro e seco de sisal esgarcado.
		corda_c = mix(corda_c, base * vec3(1.24, 1.18, 1.04) * (0.82 + 0.34 * fio_b), det * 0.55);
		albedo = corda_c * mix(0.38, 1.04, ao);

		metal = 0.0;
		rough = 0.94;
		spec = 0.14;
	} else if (mid < 7.5) {
		// 7: Pano ocre de lona pesada (trama pintada de tecido, vincos escuros e bainha rasgada).
		float pincel_p = fbm3(pos_local * 3.4 + vec3(4.2, 1.7, 8.3));
		float mancha_p = fbm3(pos_local * 7.2 + vec3(9.1, 3.3, 2.5));
		// Trama fina de lona nautica (sutil, nao xadrez duro).
		float urd = 0.5 + 0.5 * sin(UV.x * 165.0 + pincel_p * 2.5);
		float tra = 0.5 + 0.5 * sin(UV.y * 155.0 - pincel_p * 2.0);
		float trama = urd * 0.5 + tra * 0.5;

		vec3 pano = base * (0.80 + 0.36 * pincel_p) * (0.90 + 0.18 * trama);
		// Sujeira/umidade e desgaste na bainha rasgada (det alto).
		vec3 cor_bainha = base * vec3(0.62, 0.52, 0.38);
		pano = mix(pano, cor_bainha * (0.82 + 0.32 * mancha_p), det * 0.65);
		albedo = pano * mix(0.42, 1.05, ao);

		metal = 0.0;
		rough = 0.92;
		spec = 0.16;
	} else if (mid < 8.5) {
		// 8: Couro encadernado gasto de capa de livro (grao pintado, friso prensado e cantos gastos).
		float pincel_k = fbm3(pos_local * 6.8 + vec3(2.3, 5.1, 8.4));
		float grao = noise3(pos_local * 62.0 + vec3(1.7, 3.2, 4.9));
		float micro_k = noise3(pos_local * 115.0);
		vec3 couro = base * (0.80 + 0.36 * pincel_k) * (0.92 + 0.14 * grao);

		// Friso prensado discreto nas tampas (UV dentro de 0..1).
		if (UV.x > 0.02 && UV.x < 0.98 && UV.y > 0.02 && UV.y < 0.98) {
			float db = min(min(UV.x, 1.0 - UV.x), min(UV.y, 1.0 - UV.y));
			float friso = 1.0 - smoothstep(0.008, 0.022, abs(db - 0.105));
			couro *= mix(1.0, 0.62, friso * 0.65);
		}

		// Cantos, bordas e nervuras da lombada gastos (det alto): couro raspado mais claro e quente.
		vec3 cor_rasp = mix(base * vec3(1.42, 1.25, 1.02), vec3(0.24, 0.165, 0.105), 0.36);
		float m_gasto = clamp(det * (0.72 + 0.42 * pincel_k), 0.0, 0.88);
		couro = mix(couro, cor_rasp * (0.88 + 0.22 * micro_k), m_gasto);
		albedo = couro * mix(0.42, 1.03, ao);

		metal = 0.0;
		rough = clamp(mix(0.76, 0.93, det) + (0.5 - grao) * 0.10, 0.64, 0.96);
		spec = mix(0.28, 0.14, det);
	} else if (mid < 9.5) {
		// 9: Papel creme de pagina aberta (sem trama de pano, linhas de tinta abstratas e nodoa, sem estourar).
		float pag_id = floor(UV.x);
		vec2 puv = vec2(clamp(fract(UV.x), 0.0, 1.0), clamp(UV.y, 0.0, 1.0));
		float fibra_p = fbm3(pos_local * 16.0 + vec3(4.1, 2.7, 7.3));
		float gr_p = noise3(pos_local * 48.0 + vec3(1.2, 6.4, 3.8));

		// Envelhecimento suave nas bordas da folha, mantendo o creme calmo sob a luz quente da candeia.
		float borda_p = max(abs(puv.x - 0.5) * 2.0, abs(puv.y - 0.5) * 2.0);
		float amarelado = smoothstep(0.58, 1.0, borda_p);
		vec3 papel = base * vec3(0.92, 0.96, 1.02) * (0.90 + 0.16 * fibra_p) * (0.96 + 0.07 * gr_p);
		papel = mix(papel, papel * vec3(0.88, 0.80, 0.66), amarelado * 0.48);

		// Linhas de tinta manuscrita abstrata (nenhum texto legivel): quebras de palavra e paragrafo.
		float dentro_x = smoothstep(0.11, 0.15, puv.x) * (1.0 - smoothstep(0.85, 0.89, puv.x));
		float dentro_y = smoothstep(0.10, 0.13, puv.y) * (1.0 - smoothstep(0.87, 0.90, puv.y));
		float n_lin = 13.0;
		float ly_ond = puv.y * n_lin + 0.09 * sin(puv.x * 17.0 + pag_id * 2.3 + floor(puv.y * n_lin) * 1.7);
		float l_idx = floor(ly_ond);
		float l_frac = fract(ly_ond);

		float h_lin = hash31(vec3(l_idx + 1.3, pag_id * 7.1 + 2.5, 4.7));
		float fim_lin = mix(0.44, 0.88, smoothstep(0.0, 0.35, h_lin));
		float pula_par = step(0.16, h_lin);
		float em_x = smoothstep(0.12, 0.14, puv.x) * (1.0 - smoothstep(fim_lin - 0.02, fim_lin + 0.01, puv.x));

		float traco_y = exp(-pow((l_frac - 0.50) * 5.0, 2.0));
		float seg_pal = smoothstep(0.24, 0.50, noise3(vec3(puv.x * 16.5 + pag_id * 4.3, l_idx * 2.7, 3.1)));
		float rabisco = 0.65 + 0.35 * sin(puv.x * 78.0 + l_idx * 5.1 + fibra_p * 5.0);
		float tinta = traco_y * seg_pal * rabisco * dentro_x * dentro_y * em_x * pula_par;

		// Linha sutil de titulo/divisao perto do topo em algumas paginas.
		float tit_y = exp(-pow((puv.y - 0.15) * 72.0, 2.0)) * smoothstep(0.22, 0.25, puv.x) * (1.0 - smoothstep(0.75, 0.78, puv.x));
		tinta = clamp(tinta + tit_y * 0.48, 0.0, 1.0);

		vec3 cor_tinta = vec3(0.075, 0.046, 0.025);
		papel = mix(papel, cor_tinta, tinta * 0.78);

		// Nodoa organica irregular de tinta/umidade (quando det > 0.35), com dois lobulos e respingo.
		if (det > 0.35) {
			vec2 c_nod = vec2(0.56 - 0.16 * mod(pag_id, 2.0), 0.35 + 0.11 * mod(pag_id, 3.0));
			vec2 c_nod2 = c_nod + vec2(0.065, -0.055);
			vec2 c_gota = c_nod + vec2(-0.12, 0.10);
			float n_borda = (fbm3(vec3(puv * 11.5, pag_id * 2.1 + 5.7)) - 0.5) * 0.14
				+ (noise3(vec3(puv * 26.0, pag_id * 3.7 + 1.3)) - 0.5) * 0.05;
			float d1 = length((puv - c_nod) * vec2(0.95, 1.35)) + n_borda;
			float d2 = length((puv - c_nod2) * vec2(1.30, 0.90)) + n_borda * 0.85;
			float r_nod = min(d1, d2 + 0.018);
			float d_gota = length((puv - c_gota) * vec2(1.2, 1.0)) + n_borda * 0.35;

			float corpo_n = 1.0 - smoothstep(0.065, 0.155, r_nod);
			float anel_n = smoothstep(0.095, 0.135, r_nod) * (1.0 - smoothstep(0.135, 0.175, r_nod));
			float gota_n = 1.0 - smoothstep(0.018, 0.036, d_gota);
			vec3 cor_nod = vec3(0.20, 0.125, 0.065) * (0.85 + 0.30 * fibra_p);
			vec3 cor_anel = vec3(0.13, 0.075, 0.036);
			float forca_n = smoothstep(0.35, 0.85, det);
			papel = mix(papel, cor_nod, clamp(corpo_n * 0.44 + gota_n * 0.48, 0.0, 0.60) * forca_n);
			papel = mix(papel, cor_anel, anel_n * 0.34 * forca_n);
		}

		albedo = papel * mix(0.34, 1.0, ao);
		metal = 0.0;
		rough = 0.96;
		spec = 0.06;
	} else if (mid < 10.5) {
		// 10: Corte lateral do miolo de folhas empilhadas.
		float var_f = fbm3(pos_local * 24.0 + vec3(3.1, 1.8, 6.2));
		float s1 = 0.5 + 0.5 * sin(UV.y * 240.0 + var_f * 4.0);
		float s2 = 0.5 + 0.5 * sin(UV.y * 520.0 + noise3(pos_local * 60.0) * 2.5);
		float folhas = s1 * 0.64 + s2 * 0.36;
		vec3 miolo = base * mix(0.60, 1.02, folhas) * (0.88 + 0.22 * var_f);
		albedo = miolo * mix(0.38, 1.0, ao);
		metal = 0.0;
		rough = 0.93;
		spec = 0.10;
	} else if (mid < 11.5) {
		// 11: Tapete tecido grosso gasto com desenho simples e modo franja nas pontas (det > 0.75).
		float pincel_r = fbm3(pos_local * 2.5 + vec3(6.2, 1.4, 3.9));
		float mancha_r = fbm3(pos_local * 1.15 + vec3(2.8, 7.1, 5.3));

		if (det > 0.75) {
			// Franja de cordoes de algodao/linho gasto nas pontas do tapete.
			float fios = 0.5 + 0.5 * sin(UV.y * 140.0 + pincel_r * 3.5);
			vec3 cor_fr = base * mix(0.74, 1.05, fios) * (0.84 + 0.26 * pincel_r);
			// Pontas ligeiramente mais sujas/gastas.
			cor_fr = mix(cor_fr, cor_fr * vec3(0.68, 0.64, 0.58), smoothstep(0.40, 1.0, UV.x) * 0.62);
			albedo = cor_fr * mix(0.42, 1.02, ao);
			metal = 0.0;
			rough = 0.96;
			spec = 0.09;
		} else {
			// Corpo tecido: trama fina e sutil de tear rustico (sem xadrez grande).
			float t_u = 0.5 + 0.5 * sin(UV.x * 1150.0 + pincel_r * 3.5);
			float t_v = 0.5 + 0.5 * sin(UV.y * 780.0 - pincel_r * 2.8);
			float fio_h = 0.5 + 0.5 * sin(UV.y * 260.0 + noise3(pos_local * 18.0) * 2.6);
			float trama_r = t_u * 0.35 + t_v * 0.35 + fio_h * 0.30;

			// Coordenadas fisicas centradas (2.35 m x 1.65 m) para borda e desenho proporcionais.
			vec2 qm = (UV - vec2(0.5, 0.5)) * vec2(2.35, 1.65);
			vec2 am = abs(qm);
			float dist_borda = min(1.175 - am.x, 0.825 - am.y);

			vec3 c_borda = vec3(0.245, 0.090, 0.052);   // terracota-tijolo gasto
			vec3 c_campo = vec3(0.420, 0.258, 0.120);   // ocre-areia quente
			vec3 c_escuro = vec3(0.088, 0.072, 0.068);  // marrom-ardosia desbotado
			vec3 c_claro = vec3(0.550, 0.415, 0.245);   // creme-palha tecido

			vec3 cor_t = c_campo;
			// Faixa externa larga em terracota.
			float m_ext = 1.0 - smoothstep(0.185, 0.205, dist_borda);
			cor_t = mix(cor_t, c_borda, m_ext);

			// Filete duplo escuro e creme separando a borda do campo.
			float f_esc1 = 1.0 - smoothstep(0.008, 0.018, abs(dist_borda - 0.195));
			float f_cla = 1.0 - smoothstep(0.012, 0.024, abs(dist_borda - 0.228));
			float f_esc2 = 1.0 - smoothstep(0.007, 0.016, abs(dist_borda - 0.256));
			cor_t = mix(cor_t, c_claro, f_cla * 0.70);
			cor_t = mix(cor_t, c_escuro, clamp(f_esc1 + f_esc2 * 0.75, 0.0, 1.0) * 0.76);

			// Motivo geometrico simples (losangos pequenos) dentro da barra terracota.
			float em_faixa = smoothstep(0.055, 0.075, dist_borda) * (1.0 - smoothstep(0.145, 0.165, dist_borda));
			float s_perim = (1.175 - am.x < 0.825 - am.y) ? qm.y : qm.x;
			float dente = abs(fract(s_perim * 6.5) - 0.5) * 2.0;
			float los_b = 1.0 - smoothstep(0.42, 0.58, dente + abs(dist_borda - 0.110) * 14.0);
			cor_t = mix(cor_t, c_claro, em_faixa * los_b * 0.52);

			// Medalhao geometrico simples e gasto no centro (losango largo + pequeno miolo).
			float r_los = am.x * 0.68 + am.y * 0.96;
			float borda_los = 1.0 - smoothstep(0.014, 0.032, abs(r_los - 0.34));
			float miolo_los = 1.0 - smoothstep(0.11, 0.15, r_los);
			cor_t = mix(cor_t, c_borda, borda_los * 0.62);
			cor_t = mix(cor_t, c_escuro, (1.0 - smoothstep(0.008, 0.020, abs(r_los - 0.385))) * 0.52);
			cor_t = mix(cor_t, c_borda * 0.92, miolo_los * 0.48);

			// Desgaste de uso no centro e em manchas (desbota o padrao para fios palidos).
			float centro_u = 1.0 - smoothstep(0.15, 0.88, length(qm * vec2(0.85, 1.15)));
			float gasto = clamp(centro_u * 0.44 + smoothstep(0.40, 0.80, mancha_r) * 0.38 + det * 0.48, 0.0, 0.72);
			vec3 cor_gasta_r = vec3(0.39, 0.275, 0.17) * (0.84 + 0.26 * pincel_r);
			cor_t = mix(cor_t, cor_gasta_r, gasto * 0.64);

			// Pincelada pintada rica + trama fina discreta.
			cor_t *= base * (0.78 + 0.38 * pincel_r) * (0.93 + 0.12 * trama_r);
			albedo = cor_t * mix(0.34, 1.04, ao);
			metal = 0.0;
			rough = 0.95;
			spec = 0.11;
		}
	} else if (mid < 12.5) {
		// 12: Agua escura parada no fundo do balde (sem parecer buraco preto chapado).
		float ond_a = fbm3(pos_local * 18.0 + vec3(1.5, 4.2, 6.7));
		float poeira_a = smoothstep(0.62, 0.86, noise3(pos_local * 44.0));
		vec3 agua = base * (0.76 + 0.42 * ond_a);
		agua = mix(agua, agua * vec3(1.35, 1.30, 1.18), poeira_a * 0.22 * ao);
		albedo = agua * mix(0.40, 1.02, ao);
		metal = 0.0;
		rough = clamp(mix(0.28, 0.16, ao) + poeira_a * 0.12, 0.14, 0.42);
		spec = mix(0.48, 0.68, ao);
	} else if (mid < 13.5) {
		// 13: Lona nautica pesada (cama e travesseiro) com trama fina, manchas de uso e pesponto de costura.
		float pincel_l = fbm3(pos_local * 3.1 + vec3(3.4, 2.2, 7.8));
		float mancha_l = fbm3(pos_local * 1.45 + vec3(8.1, 4.6, 1.9));
		float tr_u = 0.5 + 0.5 * sin(UV.x * 520.0 + pincel_l * 2.5);
		float tr_v = 0.5 + 0.5 * sin(UV.y * 480.0 - pincel_l * 2.2);
		float trama_l = tr_u * 0.5 + tr_v * 0.5;

		vec3 lona = base * (0.82 + 0.30 * pincel_l) * (0.94 + 0.10 * trama_l);
		// Manchas sutis de umidade e uso no tecido velho.
		lona = mix(lona, lona * vec3(0.84, 0.78, 0.68), smoothstep(0.48, 0.82, mancha_l) * 0.42);

		// Costura dupla de bainha (det > 0.55) ao longo das laterais e pontas.
		if (det > 0.55) {
			float f_cost = smoothstep(0.55, 0.80, det);
			// Linha dupla de pesponto usando UV.x (faixa da costura) e UV.y (comprimento dos pontos).
			float ponto = smoothstep(0.28, 0.42, fract(UV.y * 34.0)) * (1.0 - smoothstep(0.76, 0.90, fract(UV.y * 34.0)));
			float linha_a = 1.0 - smoothstep(0.012, 0.030, abs(fract(UV.x * 10.0) - 0.35));
			float linha_b = 1.0 - smoothstep(0.012, 0.030, abs(fract(UV.x * 10.0) - 0.68));
			float costura = clamp((linha_a + linha_b) * ponto, 0.0, 1.0) * f_cost;
			lona *= mix(1.0, 0.86, f_cost * 0.45);
			lona = mix(lona, base * vec3(0.32, 0.25, 0.18), costura * 0.78);
		}

		albedo = lona * mix(0.36, 1.04, ao);
		metal = 0.0;
		rough = 0.94;
		spec = 0.13;
	} else if (mid < 14.5) {
		// 14: Latao antigo liso e batido (candeia tombada, detalhes metalicos quentes).
		float pincel_lt = fbm3(pos_local * 9.5 + vec3(2.4, 6.1, 3.8));
		float micro_lt = noise3(pos_local * 36.0);
		vec3 latao = base * (0.86 + 0.28 * pincel_lt) * (0.95 + 0.10 * micro_lt);
		vec3 patina = vec3(0.18, 0.115, 0.048) * (0.82 + 0.34 * pincel_lt);
		float m_pat = clamp(det * (0.68 + 0.44 * pincel_lt), 0.0, 0.80);
		albedo = mix(latao, patina, m_pat) * mix(0.46, 1.04, ao);
		metal = mix(0.58, 0.12, m_pat);
		rough = clamp(mix(0.30, 0.76, m_pat) + (0.5 - pincel_lt) * 0.10, 0.22, 0.86);
		spec = mix(0.62, 0.28, m_pat);
	} else if (mid < 15.5) {
		// 15: Ceramica esmaltada / vidro antigo fosco (frascos e jarras da prateleira).
		float pincel_cv = fbm3(pos_local * 7.5 + vec3(5.2, 2.8, 4.1));
		float torno_r = 0.5 + 0.5 * sin(UV.y * 46.0 + pincel_cv * 2.2);
		vec3 cer = base * (0.82 + 0.34 * pincel_cv) * (0.94 + 0.12 * torno_r);
		cer = mix(cer, cer * vec3(1.16, 1.12, 1.05), det * 0.35);
		albedo = cer * mix(0.40, 1.05, ao);
		metal = 0.0;
		rough = clamp(mix(0.62, 0.28, det) + (0.5 - pincel_cv) * 0.10, 0.22, 0.84);
		spec = mix(0.34, 0.62, det);
	} else if (mid < 16.5) {
		// 16: Chao de tabuas de madeira velha (veio longitudinal nitido ao longo da tabua, sem manchas esticadas).
		float pincel_ch = fbm3(pos_local * 2.1 + vec3(3.7, 1.4, 6.9));
		float micro_ch = noise3(pos_local * 14.0 + vec3(1.1, 4.3, 2.7));
		// UV.x = comprimento em metros ao longo da tabua; UV.y = largura fisica transversal em metros.
		float onda_ch = fbm3(vec3(UV.x * 0.55, UV.y * 4.8, 2.9));
		float arg_ch = UV.y * 58.0 + onda_ch * 7.8 + sin(UV.x * 0.85 + UV.y * 6.0) * 1.1;
		float v1 = 0.5 + 0.5 * sin(arg_ch);
		float v2 = smoothstep(0.18, 0.84, noise3(vec3(UV.x * 1.6, UV.y * 74.0 + onda_ch * 4.8, 5.1)));
		float veio_ch = clamp(v1 * 0.56 + v2 * 0.44, 0.0, 1.0);

		// Fendas finas longitudinais de tabua seca seguindo o veio.
		float sf_ch = abs(sin(UV.y * 22.0 + onda_ch * 3.2 + 1.1));
		float mf_ch = smoothstep(0.52, 0.78, fbm3(vec3(UV.x * 0.42 + 4.1, UV.y * 3.4, 1.7)));
		float fenda_ch = (1.0 - smoothstep(0.014, 0.085, sf_ch)) * mf_ch;

		vec3 c_esc = base * vec3(0.58, 0.50, 0.42);
		vec3 c_cla = base * vec3(1.22, 1.15, 1.04);
		vec3 tab = mix(c_esc, c_cla, smoothstep(0.14, 0.86, veio_ch));
		tab *= (0.84 + 0.28 * pincel_ch) * (0.93 + 0.13 * micro_ch);

		// Quinas gastas mais claras e quentes junto as juntas (det alto).
		vec3 c_gasta = base * vec3(1.36, 1.24, 1.08);
		tab = mix(tab, c_gasta, det * 0.36 * (0.65 + 0.35 * pincel_ch));
		tab = mix(tab, base * 0.22, fenda_ch * 0.80);
		albedo = tab * mix(0.36, 1.04, ao);

		metal = 0.0;
		rough = clamp(mix(0.84, 0.64, det * 0.50 + veio_ch * 0.35) + fenda_ch * 0.10, 0.56, 0.94);
		spec = mix(0.20, 0.28, det);
	} else {
		float p = fbm3(pos_local * 5.0);
		albedo = base * (0.86 + 0.28 * p) * mix(0.55, 1.0, ao);
		metal = 0.0;
		rough = 0.80;
		spec = 0.30;
	}

	ALBEDO = albedo;
	METALLIC = metal;
	ROUGHNESS = rough;
	SPECULAR = spec;
}
