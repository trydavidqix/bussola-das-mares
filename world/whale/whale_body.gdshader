shader_type spatial;
render_mode cull_back, depth_draw_opaque;

uniform float fase = 0.0;
uniform float dobra = 0.35;
uniform float cauda : hint_range(-1.0, 1.0) = 0.0;
uniform float nivel_agua = 0.0;

uniform vec3 cor_dorso : source_color = vec3(0.055, 0.145, 0.215);
uniform vec3 cor_dorso_prof : source_color = vec3(0.032, 0.095, 0.158);
uniform vec3 cor_mancha : source_color = vec3(0.46, 0.63, 0.69);
uniform vec3 cor_mancha_clara : source_color = vec3(0.75, 0.81, 0.78);
uniform vec3 cor_ventre : source_color = vec3(0.84, 0.81, 0.74);
uniform vec3 cor_sulco : source_color = vec3(0.39, 0.45, 0.48);
uniform vec3 cor_espuma : source_color = vec3(0.90, 0.95, 0.97);
uniform vec3 cor_abismo : source_color = vec3(0.012, 0.052, 0.098);

varying vec3 pos_local;
varying vec3 pos_mundo;
varying vec3 normal_mundo;
varying vec4 masc;

// Ruido 3D suave para pintura organica sem costuras UV
float hash31(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float ruido3(vec3 p) {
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
	float a = 0.52;
	v += a * ruido3(p);
	p = p * 2.07 + vec3(13.1, 7.4, 5.2);
	a *= 0.5;
	v += a * ruido3(p);
	p = p * 2.03 + vec3(3.7, 19.2, 11.8);
	a *= 0.5;
	v += a * ruido3(p);
	return v;
}

// Dobra em arco do ultimo terco sem esticar nem rasgar a malha
void dobrar_baleia(inout vec3 p, inout vec3 n) {
	float u = clamp((p.z + 23.0) / 46.0, 0.0, 1.0);

	// 1. Onda calma de natacao ao longo do corpo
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

	// Balanco lateral sutil e organico
	float lat = sin(u * 2.6 - fase * 0.5) * 0.22 * dobra * pow(u, 1.4);
	p.x += lat;

	// 2. Levantamento/abaixamento apenas do ultimo terco (z > 6.8), ate ~14 m
	float z0 = 6.8;
	float k = clamp(cauda, -1.0, 1.0);
	if (p.z > z0 && abs(k) > 0.0001) {
		float s = p.z - z0;
		float l1 = 5.2;
		float l2 = 11.0;
		float a1 = k * 1.32;
		float da2 = k * 0.30;

		float y_esp = 0.0;
		float z_esp = z0;
		float ang = 0.0;

		if (s <= l1) {
			float f1 = s / l1;
			ang = a1 * f1;
			float r1 = l1 / a1;
			y_esp = r1 * (1.0 - cos(ang));
			z_esp = z0 + r1 * sin(ang);
		} else {
			float r1 = l1 / a1;
			float y1 = r1 * (1.0 - cos(a1));
			float z1 = z0 + r1 * sin(a1);

			float s2 = s - l1;
			float f2 = s2 / l2;
			ang = a1 + da2 * f2;
			float r2 = l2 / da2;
			y_esp = y1 + r2 * (cos(a1) - cos(ang));
			z_esp = z1 + r2 * (sin(ang) - sin(a1));
		}

		float ca = cos(ang);
		float sa = sin(ang);
		float y_loc = p.y;
		p.y = y_esp + y_loc * ca;
		p.z = z_esp - y_loc * sa;

		n = vec3(n.x, n.y * ca + n.z * sa, -n.y * sa + n.z * ca);
	}
	n = normalize(n);
}

void vertex() {
	pos_local = VERTEX;
	masc = COLOR;
	vec3 p = VERTEX;
	vec3 n = NORMAL;
	dobrar_baleia(p, n);
	VERTEX = p;
	NORMAL = n;
	pos_mundo = (MODEL_MATRIX * vec4(p, 1.0)).xyz;
	normal_mundo = normalize((MODEL_MATRIX * vec4(n, 0.0)).xyz);
}

void fragment() {
	// Ruido 3D em coordenadas locais (sem costuras)
	float r_largo = fbm3(pos_local * 0.16 + vec3(1.7, 0.4, 2.9));
	float r_medio = fbm3(pos_local * 0.45 + vec3(8.3, 4.1, 1.2));
	float r_fino = ruido3(pos_local * 1.65 + vec3(2.4, 9.1, 6.7));

	// Pintura base: dorso azul-petroleo escuro com pinceladas largas
	vec3 pele_dorso = mix(cor_dorso_prof, cor_dorso, smoothstep(0.28, 0.72, r_largo));
	// Sutil tom musgo-sal no alto do dorso como uma ilhota antiga
	float topo_ilha = smoothstep(2.2, 4.1, pos_local.y) * smoothstep(-14.0, -6.0, pos_local.z) * (1.0 - smoothstep(4.0, 12.0, pos_local.z));
	pele_dorso = mix(pele_dorso, vec3(0.085, 0.195, 0.215), topo_ilha * smoothstep(0.38, 0.74, r_medio) * 0.55);

	// Manchas claras pintadas no dorso, flancos, borda das peitorais e cauda
	float campo_mancha = fbm3(pos_local * vec3(0.24, 0.30, 0.20) + vec3(4.2, 1.8, 9.5));
	float mancha1 = smoothstep(0.56, 0.68, campo_mancha) * masc.b;
	float mancha2 = smoothstep(0.67, 0.77, campo_mancha + r_medio * 0.16) * masc.b;
	pele_dorso = mix(pele_dorso, cor_mancha, mancha1 * 0.72);
	pele_dorso = mix(pele_dorso, cor_mancha_clara, mancha2 * 0.65);

	// Leves marcas claras compridas (cicatrizes de mar antigo)
	float risco = smoothstep(0.76, 0.85, ruido3(pos_local * vec3(1.4, 1.8, 0.28) + vec3(5.0, 2.0, 1.0)));
	pele_dorso = mix(pele_dorso, cor_mancha_clara, risco * masc.b * 0.22);

	// Transicao organica entre dorso e ventre creme
	float corte_ventre = clamp(masc.r + (r_largo - 0.5) * 0.28 + (r_medio - 0.5) * 0.10, 0.0, 1.0);
	float f_dorso = smoothstep(0.38, 0.64, corte_ventre);

	// Ventre creme com sulcos longos bem marcados
	float ang_ventre = atan(pos_local.x, max(0.25, -pos_local.y));
	float onda_sulco = sin(ang_ventre * 24.0 + r_largo * 1.1);
	float vale_sulco = smoothstep(-0.35, -0.88, onda_sulco) * masc.g;
	vec3 pele_ventre = mix(cor_ventre, cor_ventre * 0.92, r_medio * 0.35);
	pele_ventre = mix(pele_ventre, cor_sulco, vale_sulco * 0.72);

	vec3 cor = mix(pele_ventre, pele_dorso, f_dorso);
	cor *= mix(0.95, 1.04, r_fino);

	// Oclusao pintada (sulco da boca, axilas, espiraculo)
	cor *= mix(0.42, 1.0, masc.a);

	// Interacao com a superficie da agua (nivel_agua em Y do mundo)
	float h_agua = pos_mundo.y - nivel_agua;

	// Espuma viva onde o corpo cruza y = nivel_agua
	float r_espuma = fbm3(vec3(pos_mundo.x * 0.55, TIME * 0.45, pos_mundo.z * 0.55));
	float faixa_espuma = exp(-pow((h_agua - 0.06) / 0.48, 2.0));
	float espuma = smoothstep(0.32, 0.68, faixa_espuma * (0.62 + r_espuma * 0.75));
	espuma *= smoothstep(-0.65, -0.05, h_agua) * (1.0 - smoothstep(0.55, 1.45, h_agua));

	// Agua a escorrer acima de nivel_agua (fios verticais descendo)
	float acima = smoothstep(-0.05, 0.15, h_agua);
	float alcance_escorrer = exp(-max(h_agua, 0.0) * 0.28);
	float escorrer_ruido = fbm3(vec3(pos_local.z * 0.85 + pos_local.x * 0.65, pos_mundo.y * 0.38 + TIME * 1.65, pos_local.x * 0.9 - pos_local.z * 0.4));
	float escorrer_fino = ruido3(vec3(pos_local.z * 2.2, pos_mundo.y * 0.7 + TIME * 2.4, pos_local.x * 2.2));
	float fios_agua = smoothstep(0.56, 0.76, escorrer_ruido * 0.7 + escorrer_fino * 0.35) * alcance_escorrer * acima;
	// Escorre mais nas paredes laterais e inclinadas
	fios_agua *= smoothstep(-0.25, 0.35, 1.0 - abs(normal_mundo.y));

	// Pele molhada escurece ligeiramente perto da linha d'agua
	float zona_molhada = exp(-max(h_agua, 0.0) * 0.35) * acima;
	cor *= mix(1.0, 0.84, zona_molhada * 0.65);

	// Mistura agua escorrendo e espuma da linha d'agua
	cor = mix(cor, cor_espuma, clamp(espuma * 0.88 + fios_agua * 0.48, 0.0, 0.92));

	// Debaixo d'agua: escurece e azula com a profundidade para formar a sombra enorme
	if (h_agua < 0.0) {
		float prof = -h_agua;
		vec3 abs_luz = exp(-prof * vec3(0.30, 0.145, 0.088));
		cor *= abs_luz;
		float neblina_mar = 1.0 - exp(-prof * 0.105);
		vec3 tom_fundo = mix(vec3(0.020, 0.095, 0.155), cor_abismo, clamp(prof / 11.0, 0.0, 1.0));
		cor = mix(cor, tom_fundo, neblina_mar * 0.86);

		// Leves causticas pintadas apenas perto da superficie no dorso
		float caust_faixa = exp(-prof * 0.24) * max(normal_mundo.y, 0.0);
		float caust = smoothstep(0.58, 0.82, fbm3(vec3(pos_mundo.x * 0.35 + TIME * 0.2, prof * 0.2, pos_mundo.z * 0.35 - TIME * 0.16)));
		cor += vec3(0.06, 0.13, 0.16) * caust * caust_faixa;
	}

	ALBEDO = cor;
	METALLIC = 0.0;
	// Sem brilho plastico: rugosidade alta, ligeiramente menor onde ha agua escorrendo
	ROUGHNESS = mix(0.92, 0.58, clamp(zona_molhada * 0.6 + fios_agua * 0.5, 0.0, 1.0));
	SPECULAR = 0.15;
	// Emissao nula para nao brilhar artificialmente
	EMISSION = vec3(0.0);
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float att = smoothstep(0.15, 0.85, ATTENUATION);

	// Luz pintada em tons largos (tres faixas macias, sem degrau duro nem plastico)
	float sombra_meio = smoothstep(-0.30, 0.10, ndl);
	float meio_luz = smoothstep(0.24, 0.62, ndl);
	float banda = mix(0.26, 0.64, sombra_meio);
	banda = mix(banda, 1.0, meio_luz);

	// Sombra levemente fria (azul-oceano), luz limpa
	vec3 tinta = mix(vec3(0.68, 0.82, 0.98), vec3(1.02, 1.00, 0.96), sombra_meio);

	// Atenuacao da luz solar direta com a profundidade debaixo d'agua
	float h_agua = pos_mundo.y - nivel_agua;
	float fator_prof = h_agua < 0.0 ? exp(h_agua * 0.14) : 1.0;

	DIFFUSE_LIGHT += (LIGHT_COLOR / PI) * tinta * banda * att * fator_prof;

	// Realce largo muito suave apenas nas zonas molhadas acima da agua (nunca plastico)
	if (h_agua > -0.1) {
		float zona_m = exp(-max(h_agua, 0.0) * 0.32);
		vec3 h_vec = normalize(VIEW + LIGHT);
		float ndh = max(dot(NORMAL, h_vec), 0.0);
		float brilho_molhado = smoothstep(0.74, 0.93, ndh) * 0.10 * zona_m * att;
		SPECULAR_LIGHT += (LIGHT_COLOR / PI) * brilho_molhado;
	}
}
