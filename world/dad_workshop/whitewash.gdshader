shader_type spatial;
render_mode cull_back;
#include "res://art/shaders/lens.gdshaderinc"
#include "res://art/shaders/toon.gdshaderinc"

uniform float fria = 0.;

varying vec3 p;
varying vec3 n;
varying vec2 v_uv;
varying vec2 v_mat;

float h2(vec2 q) {
	vec3 r = fract(vec3(q.xyx) * 0.1031);
	r += dot(r, r.yzx + 33.33);
	return fract((r.x + r.y) * r.z);
}

float h3(vec3 q) {
	q = fract(q * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float n2(vec2 q) {
	vec2 i = floor(q);
	vec2 f = fract(q);
	f = f * f * (3.0 - 2.0 * f);
	float a = h2(i);
	float b = h2(i + vec2(1.0, 0.0));
	float c = h2(i + vec2(0.0, 1.0));
	float d = h2(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float n3(vec3 q) {
	vec3 i = floor(q);
	vec3 f = fract(q);
	f = f * f * (3.0 - 2.0 * f);
	float n000 = h3(i);
	float n100 = h3(i + vec3(1.0, 0.0, 0.0));
	float n010 = h3(i + vec3(0.0, 1.0, 0.0));
	float n110 = h3(i + vec3(1.0, 1.0, 0.0));
	float n001 = h3(i + vec3(0.0, 0.0, 1.0));
	float n101 = h3(i + vec3(1.0, 0.0, 1.0));
	float n011 = h3(i + vec3(0.0, 1.0, 1.0));
	float n111 = h3(i + vec3(1.0, 1.0, 1.0));
	float nx00 = mix(n000, n100, f.x);
	float nx10 = mix(n010, n110, f.x);
	float nx01 = mix(n001, n101, f.x);
	float nx11 = mix(n011, n111, f.x);
	return mix(mix(nx00, nx10, f.y), mix(nx01, nx11, f.y), f.z);
}

float fbm2(vec2 q) {
	float v = 0.0;
	float a = 0.52;
	for (int i = 0; i < 3; i++) {
		v += a * n2(q);
		q = q * 2.07 + vec2(13.1, 7.7);
		a *= 0.48;
	}
	return v;
}

float fbm3(vec3 q) {
	float v = 0.0;
	float a = 0.52;
	for (int i = 0; i < 3; i++) {
		v += a * n3(q);
		q = q * 2.05 + vec3(11.3, 5.7, 17.9);
		a *= 0.48;
	}
	return v;
}

float voronoi2(vec2 q) {
	vec2 i = floor(q);
	vec2 f = fract(q);
	float md = 1.6;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 o = vec2(float(x), float(y));
			vec2 rnd = vec2(h2(i + o), h2(i + o + vec2(41.7, 19.3)));
			vec2 diff = o + rnd * 0.78 - f;
			md = min(md, dot(diff, diff));
		}
	}
	return sqrt(md);
}

vec2 voronoi2_martelo(vec2 q) {
	vec2 i = floor(q);
	vec2 f = fract(q);
	float d1 = 4.0;
	float d2 = 4.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 o = vec2(float(x), float(y));
			vec2 rnd = vec2(h2(i + o), h2(i + o + vec2(41.7, 19.3)));
			vec2 diff = o + rnd * 0.76 - f;
			float d = dot(diff, diff);
			if (d < d1) {
				d2 = d1;
				d1 = d;
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	return vec2(sqrt(d1), sqrt(d2) - sqrt(d1));
}

void vertex() {
	p = VERTEX;
	n = NORMAL;
	v_uv = UV;
	v_mat = UV2;
}

void fragment() {
	if (v_mat.x > .5 && v_mat.x < 1.5 && tapa_lente((INV_VIEW_MATRIX * vec4(VERTEX, 1.)).xyz, FRAGCOORD.xy)) discard;
	vec3 n_obj = normalize(n);
	vec3 an = abs(n_obj);
	vec2 mp = (an.y > an.x && an.y > an.z) ? p.xz : ((an.x > an.z) ? p.zy : p.xy);

	int id = int(floor(v_mat.x + 0.5));
	float sd = v_mat.y;
	float v_ao = COLOR.a;

	vec3 c = COLOR.rgb;
	float bump = 0.5;
	float bump_forca = 0.0;
	float rough = 1.0;

	if (id == 0) {
		// Cal / reboco envelhecido estilo quarto (manchas quentes, remendos perto do rodapé e fuligem da fornalha).
		float m1 = fbm3(p * 0.68 + vec3(sd * 0.13, 0.0, 1.7));
		float m2 = fbm3(p * 2.2 + vec3(3.1, 1.4, sd * 0.21));
		float gr = n3(p * 16.0);
		float mancha = smoothstep(0.22, 0.78, m1 * 0.62 + m2 * 0.38);
		float baixo = 1.0 - smoothstep(0.65, 1.55, p.y);
		float gasto = smoothstep(0.56, 0.74, m2) * baixo;
		float mancha_alta = smoothstep(0.58, 0.80, m1) * smoothstep(2.1, 3.2, p.y);
		c *= mix(vec3(0.79, 0.75, 0.69), vec3(1.11, 1.09, 1.05), mancha);
		c *= mix(1.0, 0.80, gasto);
		c *= mix(1.0, 0.88, mancha_alta);
		c *= 0.95 + 0.10 * gr;
		// Fuligem subindo ao redor da boca e da coifa da fornalha.
		float d_forn = length((p.xz - vec2(-2.82, -2.55)) / vec2(1.75, 1.35));
		float fulig = (1.0 - smoothstep(0.45, 1.65, d_forn)) * smoothstep(0.55, 2.35, p.y) * (1.0 - smoothstep(2.7, 4.6, p.y));
		fulig *= smoothstep(0.20, 0.75, m2);
		c = mix(c, c * vec3(0.52, 0.50, 0.54), fulig * 0.62);
		bump = m2 * 0.65 + gr * 0.35 - gasto * 0.30;
		bump_forca = 0.06;
		rough = 1.0;
	} else if (id == 1) {
		// Madeira artesanal com veios longitudinais seguindo v_uv.x, nós e variação por peça.
		vec2 guv = v_uv;
		float tom_peca = h2(vec2(sd, 3.7));
		float warp = fbm2(vec2(guv.x * 1.45 + sd * 2.3, guv.y * 5.2 + sd * 1.1));
		float onda = sin(guv.y * 34.0 + warp * 9.5 + sd * 5.0);
		float veio = 0.5 + 0.5 * sin(guv.y * 28.0 + warp * 10.5 + onda * 0.8 + sd * 3.1);
		float fibra = fbm2(vec2(guv.x * 5.5 + sd * 1.7, guv.y * 44.0 + warp * 3.2));
		vec2 no_cel = vec2(guv.x * 1.35 + sd * 0.7, guv.y * 5.5 + sd * 1.3);
		vec2 no_f = fract(no_cel) - 0.5;
		float tem_no = step(0.84, h2(floor(no_cel)));
		float no = (1.0 - smoothstep(0.06, 0.28, length(no_f * vec2(1.0, 1.5)))) * tem_no;
		float gr = clamp(veio * 0.58 + fibra * 0.42 - no * 0.48, 0.0, 1.0);
		c *= mix(vec3(0.75, 0.68, 0.63), vec3(1.17, 1.12, 1.06), gr);
		c *= mix(vec3(0.91, 0.89, 0.88), vec3(1.09, 1.06, 1.03), tom_peca);
		float desgaste = smoothstep(0.65, 0.98, n_obj.y) * smoothstep(0.42, 0.82, warp);
		c *= 1.0 + desgaste * 0.07;
		bump = gr;
		bump_forca = 0.09;
		rough = 0.80;
	} else if (id == 2) {
		// Pedra talhada e lajes de piso: manchas minerais orgânicas (sem isolinhas/zebra), micro-grão e cinza.
		float tom_p = h2(vec2(sd, 9.1));
		float mac = fbm3(p * 1.4 + vec3(sd * 0.17, 0.4, sd * 0.11));
		float mes = fbm3(p * 4.8 + vec3(sd * 3.1, 2.7, sd * 1.9));
		float mic = n3(p * 22.0 + vec3(sd * 1.3));
		float grao = n3(p * 48.0 + vec3(sd * 2.9));
		float mancha_min = smoothstep(0.26, 0.76, mes * 0.65 + mac * 0.35);
		float lasca = smoothstep(0.72, 0.88, mes) * (0.6 + 0.4 * mic);
		c *= mix(vec3(0.84, 0.83, 0.85), vec3(1.13, 1.11, 1.09), mancha_min * 0.72 + mic * 0.28);
		c *= 1.0 + lasca * 0.08 - (1.0 - grao) * 0.05;
		c *= mix(vec3(0.93, 0.94, 0.96), vec3(1.07, 1.04, 1.01), tom_p);
		// Cinza e poeira no piso perto da fornalha, da bigorna e do barril de carvão.
		float chao = smoothstep(0.45, 0.9, n_obj.y) * (1.0 - smoothstep(0.04, 0.12, p.y));
		float cinza_forn = 1.0 - smoothstep(0.9, 2.7, length(p.xz - vec2(-2.2, -1.7)));
		float cinza_bar = 1.0 - smoothstep(0.45, 2.0, length(p.xz - vec2(-2.7, 1.5)));
		float po = chao * max(cinza_forn * 0.65, cinza_bar * 0.60) * smoothstep(0.26, 0.78, mac);
		c = mix(c, vec3(0.20, 0.19, 0.22), po * 0.44);
		bump = mes * 0.55 + mic * 0.30 + grao * 0.15;
		bump_forca = 0.06;
		rough = 0.96;
	} else if (id == 3) {
		// Ferro martelado / aço de forja: covas finas de martelo + escovado sutil + brilho metálico.
		float mart = voronoi2(mp * 38.0 + vec2(sd * 2.7, sd * 1.3));
		float ox = fbm3(p * 11.0 + vec3(sd * 1.7));
		float crista = smoothstep(0.16, 0.68, mart);
		c *= mix(vec3(0.84, 0.84, 0.88), vec3(1.15, 1.15, 1.19), crista * 0.58 + ox * 0.42);
		bump = ox;
		bump_forca = 0.032;
		rough = mix(0.45, 0.34, ox);
	} else if (id == 4) {
		// Latão / ouro / cobre: pátina quente e micro-martelado com brilho metálico.
		float fin = voronoi2(mp * 42.0 + vec2(sd * 3.1, sd * 2.1));
		float pat = fbm3(p * 12.0 + vec3(sd * 2.3));
		float m = fin * 0.40 + pat * 0.60;
		c *= mix(vec3(0.85, 0.78, 0.70), vec3(1.16, 1.12, 1.04), m);
		bump = m;
		bump_forca = 0.09;
		rough = 0.29;
	} else if (id == 5) {
		// Couro do fole: grão fino poroso, manchas de uso e leve brilho nas cristas.
		float poro = voronoi2(mp * 52.0 + vec2(sd * 1.9, sd * 3.3));
		float man = fbm3(p * 6.5 + vec3(sd * 1.7));
		c *= mix(vec3(0.79, 0.73, 0.71), vec3(1.17, 1.10, 1.05), man * 0.62 + poro * 0.38);
		bump = poro * 0.42 + man * 0.58;
		bump_forca = 0.09;
		rough = 0.72;
	} else if (id == 6) {
		// Barro cozido / tijolos refratários / telhas: granulado terroso + fuligem na boca do fogo.
		float bar = fbm3(p * 9.0 + vec3(sd * 2.9));
		float gr = n3(p * 28.0);
		c *= mix(vec3(0.82, 0.77, 0.74), vec3(1.15, 1.10, 1.05), bar * 0.65 + gr * 0.35);
		float d_boca = length(p - vec3(-2.82, 1.25, -2.95));
		float queima = (1.0 - smoothstep(0.55, 1.35, d_boca)) * smoothstep(0.25, 0.8, bar);
		c = mix(c, c * vec3(0.42, 0.38, 0.40), queima * 0.62);
		bump = bar * 0.6 + gr * 0.4;
		bump_forca = 0.08;
		rough = 0.96;
	} else if (id == 8) {
		// Ferro forjado das ferramentas: martelado triplanar sem costuras, juntas escuras com ponta de ferrugem,
		// corpo fosco de escama de forja, arestas gastas quebradas organicamente e brilho só nas arestas.
		vec3 wt = pow(an, vec3(4.0));
		wt /= max(wt.x + wt.y + wt.z, 0.0001);
		vec2 s_off = vec2(sd * 2.7, sd * 1.3);
		float esc_m = 58.0;
		vec2 mv_x = voronoi2_martelo(p.zy * esc_m + s_off);
		vec2 mv_y = voronoi2_martelo(p.xz * esc_m + s_off + vec2(17.3, 9.1));
		vec2 mv_z = voronoi2_martelo(p.xy * esc_m + s_off + vec2(5.7, 23.4));
		vec2 mv = mv_x * wt.x + mv_y * wt.y + mv_z * wt.z;
		float cova = smoothstep(0.06, 0.56, mv.x);
		float crista = 1.0 - smoothstep(0.03, 0.24, mv.y);
		float ox = fbm3(p * 11.5 + vec3(sd * 1.7));
		float gr = n3(p * 92.0 + vec3(sd * 2.3));
		float lum_base = dot(c, vec3(0.299, 0.587, 0.114));
		float gasto = smoothstep(0.060, 0.21, lum_base);
		float polido = smoothstep(0.21, 0.35, lum_base);
		float junta_k = 1.0 - clamp(v_ao, 0.0, 1.0);
		// Quebra orgânica nas arestas gastas para não parecerem linha uniforme desenhada à régua.
		float desgaste_org = mix(1.0, 0.85 + 0.28 * clamp(ox * 0.65 + crista * 0.35, 0.0, 1.0), gasto * (1.0 - polido * 0.55));
		float tom_m = clamp(cova * 0.44 + crista * 0.28 + ox * 0.28, 0.0, 1.0);
		// Faces bem polidas (boca de martelo, mesa de bigorna, gume) têm contraste de martelo mais suave.
		float forca_mart = mix(1.0, 0.42, polido);
		c *= mix(vec3(1.0), mix(vec3(0.79, 0.79, 0.81), vec3(1.14, 1.15, 1.17), tom_m), forca_mart);
		c *= desgaste_org * (0.96 + 0.08 * gr);
		// Ponta de ferrugem quente nas juntas/reentrâncias (v_ao baixo) e raras manchas discretas de óxido.
		float f_fer = fbm3(p * 15.0 + vec3(sd * 3.1, 1.9, sd * 0.7));
		float m_fer = smoothstep(0.38, 0.70, f_fer) * (0.04 + 1.25 * smoothstep(0.10, 0.50, junta_k)) * (1.0 - gasto * 0.86);
		vec3 cor_ferr = vec3(0.30, 0.095, 0.028) * mix(0.70, 1.22, ox);
		c = mix(c, cor_ferr, clamp(m_fer * 0.86, 0.0, 0.82));
		// Relevo suave das marteladas (muito fino nas faces polidas).
		bump = cova * 0.62 + ox * 0.28 + gr * 0.10;
		bump_forca = mix(0.046, 0.012, clamp(gasto * 0.55 + polido * 0.45, 0.0, 1.0));
		float calor_ferr = smoothstep(0.02, 0.08, c.r - c.b);
		float polimento = clamp(gasto * (0.74 + 0.24 * ox) + polido * 0.30 + crista * 0.20 * (1.0 - junta_k), 0.0, 1.0) * (1.0 - m_fer * 0.85) * (1.0 - calor_ferr * 0.75);
		rough = mix(0.80, 0.22, polimento);
	} else {
		// Carvão / fuligem / cinzas: fratura fosca escura com grãos acinzentados.
		float cv = voronoi2(mp * 36.0 + vec2(sd * 4.1));
		float po = fbm3(p * 12.0 + vec3(sd));
		c *= mix(vec3(0.76, 0.75, 0.79), vec3(1.24, 1.22, 1.26), cv * 0.52 + po * 0.48);
		bump = cv * 0.65 + po * 0.35;
		bump_forca = 0.12;
		rough = 0.98;
	}

	// Oclusão/fuligem local gravada por vértice em COLOR.a (1.0 = limpo).
	c *= mix(0.44, 1.0, clamp(v_ao, 0.0, 1.0));

	// Micro-relevo sutil na normal em view-space (sem quebrar o degrau de luz_toon).
	if (bump_forca > 0.001) {
		vec3 dpdx = dFdx(VERTEX);
		vec3 dpdy = dFdy(VERTEX);
		vec3 r1 = cross(dpdy, NORMAL);
		vec3 r2 = cross(NORMAL, dpdx);
		float det = dot(dpdx, r1);
		if (abs(det) > 1e-6) {
			vec2 db = clamp(vec2(dFdx(bump), dFdy(bump)), vec2(-0.22), vec2(0.22));
			vec3 surfgrad = sign(det) * (db.x * r1 + db.y * r2);
			NORMAL = normalize(abs(det) * NORMAL - surfgrad * bump_forca);
		}
	}

	// Luz recortada pelas duas janelas de madeira no lado do cais (preservada do original).
	float d = max(4.6 + p.x, 0.);
	vec2 uv = vec2(p.z + .23 * d, p.y + .506 * d);
	float b = .023 + .016 * d;
	float janela = (1. - smoothstep(1. - b, 1. + b, abs(uv.x - .57))) * (1. - smoothstep(.85 - b, .85 + b, abs(uv.y - 1.855)));
	janela *= smoothstep(.044 - b, .044 + b, abs(uv.x - .57)) * smoothstep(.026 - b, .026 + b, abs(uv.y - 2.27));
	janela *= smoothstep(.02, .4, d) * smoothstep(-.05, .37, dot(n_obj, vec3(-1., .51, .23)));
	float piso = 1. - smoothstep(.0, .082, p.y);
	float rodape = 1. - smoothstep(.0, .68, min(4.66 - abs(p.x), 3.7 - abs(p.z)));
	float ao = max(piso * rodape, rodape * smoothstep(2.6, 4.2, p.y));
	ao = max(ao, piso * (1. - smoothstep(.62, 1.58, length((p.xz - vec2(-2.78, -2.61)) / vec2(1.63, 1.05)))));
	float fogo = 1. - smoothstep(.25, 2.4, length(p - vec3(-2.82, .81, -2.44)));
	c *= (1. - .61 * ao);
	float encontro = 1. - smoothstep(.0, .48, min(abs(p.z + 3.546), abs(p.x + 4.476)));
	c *= 1. - .235 * encontro - .169 * (1. - smoothstep(0., .61, p.y)) * (1. - piso);

	if (id == 8) {
		ALBEDO = c * mix(vec3(.98, .96, 1.), vec3(1.24, 1.02, .72), fria);
		EMISSION = c * (mix(vec3(.115, .092, .084), vec3(.088, .096, .108), fria) + fogo * vec3(.671, .176, .04) * (1. - fria));
		EMISSION += janela * mix(c * vec3(1.05, .82, .48) + vec3(.11, .062, .024), c * vec3(.66, .74, .82) + vec3(.036, .044, .054), fria);
	} else {
		ALBEDO = c * mix(vec3(.98, .95, 1.), vec3(.75, .875, 1.), fria);
		EMISSION = c * (mix(vec3(.146, .095, .07), vec3(.094, .128, .202), fria) + fogo * vec3(.671, .176, .04) * (1. - fria));
		EMISSION += janela * mix(c * vec3(1.11, .82, .434) + vec3(.13, .068, .024), c * vec3(.51, .68, .94) + vec3(.048, .067, .095), fria);
	}
	ROUGHNESS = rough;
	METALLIC = 0.0;
	SPECULAR = 0.0;
}

void light() {
	DIFFUSE_LIGHT += luz_toon(NORMAL, LIGHT, VIEW, ATTENUATION, LIGHT_COLOR, .11) * .635;
	int id = int(floor(v_mat.x + 0.5));
	if (id == 8) {
		float k_s = smoothstep(0.64, 0.24, ROUGHNESS);
		if (k_s > 0.001) {
			vec3 H = normalize(LIGHT + VIEW);
			float ndh = max(dot(NORMAL, H), 0.0);
			float ndv = max(dot(NORMAL, VIEW), 0.0);
			float ndl = max(dot(NORMAL, LIGHT), 0.0);
			float lum_l = dot(LIGHT_COLOR, vec3(0.299, 0.587, 0.114));
			vec3 lc_metal = mix(LIGHT_COLOR, vec3(lum_l) * vec3(0.95, 0.98, 1.04), fria * 0.72);
			float exp_s = mix(28.0, 76.0, k_s);
			float s = pow(ndh, exp_s);
			float toon_s = mix(s, smoothstep(0.26, 0.62, s), 0.52);
			float rim = pow(1.0 - ndv, 3.0) * smoothstep(0.08, 0.50, ndl);
			float rim_toon = smoothstep(0.20, 0.58, rim);
			vec3 cor_s = mix(vec3(0.62, 0.65, 0.70), vec3(0.88, 0.91, 0.96), k_s);
			SPECULAR_LIGHT += cor_s * lc_metal * ATTENUATION * (toon_s * 0.55 + rim_toon * 0.34) * k_s;
		}
	} else if (ROUGHNESS < 0.90) {
		vec3 H = normalize(LIGHT + VIEW);
		float ndh = max(dot(NORMAL, H), 0.0);
		float k_s = smoothstep(0.90, 0.26, ROUGHNESS);
		float exp_s = mix(10.0, 44.0, k_s);
		float s = pow(ndh, exp_s);
		float toon_s = mix(s, smoothstep(0.20, 0.58, s), 0.42);
		vec3 cor_s = mix(vec3(0.95, 0.96, 1.0), ALBEDO * 1.35 + vec3(0.22), smoothstep(0.55, 0.26, ROUGHNESS));
		SPECULAR_LIGHT += cor_s * LIGHT_COLOR * ATTENUATION * toon_s * k_s * 0.36;
	}
}
