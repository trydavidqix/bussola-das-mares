shader_type spatial;
render_mode cull_back;

// Shader pintado da lanterna de oleo: latao gasto com arestas claras, juntas escuras,
// ponta de patina, pavio queimado e ferro forjado do suporte.
// COLOR.rgb = cor sRGB base por vertice; COLOR.a = ID do sub-material (id / 255.0).
// UV2.x = oclusao geometrica / juntas (0..1); UV2.y = exposicao de aresta / desgaste (0..1).

uniform float intensidade : hint_range(0.0, 1.0) = 1.0;
uniform float tremor = 0.0;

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

vec3 srgb_para_linear(vec3 c) {
	vec3 baixo = c / 12.92;
	vec3 alto = pow(max((c + vec3(0.055)) / 1.055, vec3(0.0)), vec3(2.4));
	return mix(baixo, alto, step(vec3(0.04045), c));
}

void vertex() {
	pos_local = VERTEX;
	norm_local = normalize(NORMAL);
}

void fragment() {
	float mid = floor(COLOR.a * 255.0 + 0.5);
	float ao = clamp(UV2.x, 0.0, 1.0);
	float aresta = clamp(UV2.y, 0.0, 1.0);
	vec3 base = srgb_para_linear(clamp(COLOR.rgb, vec3(0.0), vec3(1.0)));

	vec3 albedo = base;
	float rough = 0.48;
	float metal = 0.48;
	vec3 emiss = vec3(0.0);

	if (mid < 0.5) {
		// 0: Latao / bronze / cobre gasto pintado (claro nas arestas, escuro nas juntas, ponta de patina).
		float pincel = fbm3(pos_local * 24.0 + vec3(2.3, 5.7, 1.9));
		float mancha = fbm3(pos_local * 11.5 + vec3(7.1, 1.4, 9.3));
		float micro = noise3(pos_local * 86.0 + vec3(3.1, 8.2, 4.7));
		float risco_torno = 0.5 + 0.5 * sin(pos_local.y * 280.0 + pincel * 3.8);

		// Base de latao quente preservando a paleta dourada sob luz noturna azulada
		vec3 latao = base * vec3(1.08, 1.00, 0.88) * (0.86 + 0.34 * pincel) * (0.92 + 0.18 * mancha);
		latao *= (0.94 + 0.11 * risco_torno) * (0.96 + 0.09 * micro);

		// Arestas gastas e polidas pelo toque: bem mais claras e douradas quentes
		float desgaste = clamp(aresta * (0.74 + 0.42 * pincel), 0.0, 1.0);
		vec3 cor_gasta = mix(base * vec3(1.56, 1.42, 1.12), vec3(0.96, 0.70, 0.26), 0.38);
		latao = mix(latao, cor_gasta * (0.92 + 0.16 * micro), desgaste * 0.68);

		// Juntas e reentrancias escuras em bronze oxidado quente (nunca esverdeado chapado)
		vec3 cor_junta = mix(base * vec3(0.24, 0.14, 0.07), vec3(0.048, 0.024, 0.010), 0.42);
		float peso_junta = 1.0 - smoothstep(0.26, 0.80, ao);
		latao = mix(latao, cor_junta * (0.84 + 0.30 * pincel), peso_junta * 0.72);

		// Ponta discreta de patina verde-marinha concentrada APENAS nas juntas e fendas
		float r_pat = fbm3(pos_local * 19.0 + vec3(4.8, 9.2, 2.7));
		float fenda = 1.0 - smoothstep(0.22, 0.68, ao);
		float patina = smoothstep(0.44, 0.78, r_pat * 0.65 + fenda * 0.60) * fenda;
		float dist_chama = length(pos_local - vec3(0.0, -0.235, 0.0));
		patina *= (1.0 - desgaste * 0.88) * smoothstep(0.07, 0.14, dist_chama);
		patina = clamp(patina * 0.56, 0.0, 0.42);

		vec3 cor_patina = vec3(0.11, 0.24, 0.18) * (0.82 + 0.36 * pincel);
		albedo = mix(latao, cor_patina, patina);
		albedo *= mix(0.46, 1.06, ao);

		metal = mix(mix(0.46, 0.68, desgaste), 0.06, clamp(patina * 1.8 + peso_junta * 0.65, 0.0, 1.0));
		rough = clamp(
			mix(0.42, 0.24, desgaste)
			+ peso_junta * 0.32
			+ patina * 0.44
			+ (0.5 - pincel) * 0.12
			+ (0.5 - micro) * 0.06,
			0.20,
			0.92
		);

		// Leve calor de latao iluminado quando acesa (evita virar oliva sob o ceu azul da noite,
		// sem estourar nem achatar o contraste das juntas e arestas)
		vec3 para_chama = vec3(0.0, -0.235, 0.0) - pos_local;
		float d_c = length(para_chama);
		float virado = max(dot(norm_local, para_chama / max(d_c, 0.001)), 0.0);
		float perto = 1.0 - smoothstep(0.06, 0.22, d_c);
		float pulso = 1.0 + 0.08 * tremor;
		float base_calor = (0.14 + 0.14 * desgaste) * mix(0.28, 1.0, ao);
		float bounce_chama = virado * perto * 0.30;
		emiss = albedo * vec3(0.72, 0.44, 0.13) * ((base_calor + bounce_chama) * intensidade * pulso);
	} else if (mid < 1.5) {
		// 1: Pavio queimado fosco (base embebida -> carvao preto -> ponta cinza com micro-brasa)
		float gr = noise3(pos_local * 140.0);
		float h_pav = clamp((pos_local.y - (-0.2735)) / 0.0160, 0.0, 1.0);
		vec3 c_oleo = vec3(0.055, 0.032, 0.014);
		vec3 c_carvao = vec3(0.010, 0.009, 0.008);
		vec3 c_cinza = vec3(0.095, 0.085, 0.072);
		albedo = mix(c_oleo, c_carvao, smoothstep(0.08, 0.45, h_pav));
		albedo = mix(albedo, c_cinza, smoothstep(0.74, 1.0, h_pav) * 0.55);
		albedo *= (0.85 + 0.28 * gr);
		metal = 0.0;
		rough = 0.96;
		float brasa = smoothstep(0.68, 1.0, h_pav) * intensidade;
		emiss = vec3(0.82, 0.24, 0.03) * (brasa * (0.72 + 0.16 * tremor));
	} else {
		// 2: Ferro forjado escuro do suporte do mastro com marcas de martelo e ponta de ferrugem
		float pincel_f = fbm3(pos_local * 9.5 + vec3(1.7, 4.2, 6.1));
		float martelo = noise3(pos_local * 34.0);
		float ferrugem = smoothstep(0.48, 0.84, fbm3(pos_local * 12.0 + vec3(6.3, 2.1, 8.4)) * 0.65 + (1.0 - ao) * 0.65);
		ferrugem = clamp(ferrugem * 0.58, 0.0, 0.55);
		vec3 ferro = base * (0.76 + 0.42 * pincel_f) * (0.88 + 0.22 * martelo);
		vec3 cor_ferr = vec3(0.26, 0.095, 0.032) * (0.80 + 0.36 * pincel_f);
		albedo = mix(ferro, cor_ferr, ferrugem) * mix(0.46, 1.04, ao);
		metal = mix(0.24, 0.04, ferrugem);
		rough = clamp(mix(0.62, 0.90, ferrugem) + (0.5 - martelo) * 0.14, 0.46, 0.95);
	}

	ALBEDO = albedo;
	METALLIC = metal;
	ROUGHNESS = rough;
	SPECULAR = 0.45;
	EMISSION = emiss;
}

void light() {
	// Irradiancia fisica da fonte de luz; soft-knee preserva luzes da cena mas impede
	// que a propria OmniLight3D (a 8-12 cm) estoure o latao em mancha amarela lisa.
	vec3 irr = LIGHT_COLOR * ATTENUATION / PI;
	float lum = max(irr.r, max(irr.g, irr.b));
	float lum_c = lum / (1.0 + lum * 0.50);
	vec3 irr_c = (lum > 0.0001) ? irr * (lum_c / lum) : vec3(0.0);

	float raw_ndl = dot(NORMAL, LIGHT);
	float ndl = clamp((raw_ndl + 0.14) / 1.14, 0.0, 1.0);
	ndl = mix(ndl, ndl * ndl * (3.0 - 2.0 * ndl), 0.28);

	// Mantem difuso legivel no estilo pintado mesmo em superficies metalicas
	float peso_dif = mix(1.0, 0.60, METALLIC);
	DIFFUSE_LIGHT += irr_c * ndl * peso_dif;

	// Especular pintado quente com Fresnel de Schlick e teto suave
	float ndl_pos = max(raw_ndl, 0.0);
	if (ndl_pos > 0.001) {
		vec3 h_vec = normalize(LIGHT + VIEW);
		float ndh = max(dot(NORMAL, h_vec), 0.0);
		float ndv = max(dot(NORMAL, VIEW), 0.0);
		float r2 = max(ROUGHNESS * ROUGHNESS, 0.04);
		float exp_s = clamp(2.0 / r2 - 2.0, 4.0, 92.0);
		float brilho = pow(ndh, exp_s) * mix(0.22, 1.05, 1.0 - ROUGHNESS);
		vec3 f0 = mix(vec3(0.04), ALBEDO, METALLIC);
		vec3 fres = f0 + (vec3(1.0) - f0) * pow(1.0 - ndv, 4.0);
		float lim_s = min(lum_c, 1.12) / max(lum_c, 0.0001);
		SPECULAR_LIGHT += irr_c * lim_s * fres * brilho * ndl_pos * 1.28;
	}
}
