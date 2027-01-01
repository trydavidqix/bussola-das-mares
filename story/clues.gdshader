shader_type spatial;
render_mode cull_back;
#include "res://art/shaders/toon.gdshaderinc"

uniform float fria = 1.0;
uniform vec3 origem_sala = vec3(0.0);
uniform vec2 pos_faca_uv = vec2(0.337, 0.478);

varying vec3 p_local;
varying vec3 n_local;
varying vec2 v_uv;
varying vec2 v_mat;

vec3 srgb(vec3 s) {
	return pow(max(s, vec3(0.0)), vec3(2.2));
}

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

float sd_seg(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-6), 0.0, 1.0);
	return length(pa - ba * h);
}

float sd_box(vec2 p, vec2 c, vec2 b) {
	vec2 d = abs(p - c) - b;
	return length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0);
}

float sd_tri(vec2 p, vec2 p0, vec2 p1, vec2 p2) {
	vec2 e0 = p1 - p0;
	vec2 e1 = p2 - p1;
	vec2 e2 = p0 - p2;
	vec2 v0 = p - p0;
	vec2 v1 = p - p1;
	vec2 v2 = p - p2;
	vec2 pq0 = v0 - e0 * clamp(dot(v0, e0) / max(dot(e0, e0), 1e-6), 0.0, 1.0);
	vec2 pq1 = v1 - e1 * clamp(dot(v1, e1) / max(dot(e1, e1), 1e-6), 0.0, 1.0);
	vec2 pq2 = v2 - e2 * clamp(dot(v2, e2) / max(dot(e2, e2), 1e-6), 0.0, 1.0);
	float s = sign(e0.x * e2.y - e0.y * e2.x);
	vec2 d = min(
		min(
			vec2(dot(pq0, pq0), s * (v0.x * e0.y - v0.y * e0.x)),
			vec2(dot(pq1, pq1), s * (v1.x * e1.y - v1.y * e1.x))
		),
		vec2(dot(pq2, pq2), s * (v2.x * e2.y - v2.y * e2.x))
	);
	return -sqrt(d.x) * sign(d.y);
}

// Distancia com sinal ao escudo de `book/crest.gd` (normalizado pelo raio 0.108).
float sd_escudo(vec2 p) {
	float px = abs(p.x);
	float d1 = -1.0 - p.y;
	float d2 = px - 0.80;
	float d3 = dot(vec2(px - 0.80, p.y - 0.10), vec2(0.90618, 0.42288));
	float d4 = dot(vec2(px - 0.52, p.y - 0.70), vec2(0.65445, 0.75610));
	return max(max(d1, d2), max(d3, d4));
}

// Distancia ate o contorno recortado do canto superior direito queimado (igual ao GDScript).
float d_canto_queimado(vec2 uv) {
	vec2 qc = vec2((uv.x - 1.03) * 1.12, (uv.y + 0.06) * 0.92);
	float ang_q = atan(qc.y, qc.x);
	float r_q = length(qc);
	float r_cut = 0.225 + 0.024 * sin(ang_q * 5.0 + 0.8) + 0.014 * cos(ang_q * 9.0 - 1.2) + 0.008 * sin(ang_q * 15.0 + 2.1);
	return r_q - r_cut;
}

// Contorno organico de ilha em coordenadas da folha (metros).
float sd_ilha(vec2 q, vec2 centro, float raio, float seed) {
	vec2 d = q - centro;
	vec2 de = vec2(d.x, d.y / 0.85);
	float ang = atan(de.y, de.x);
	float micro = fbm2(q * 17.5 + vec2(seed * 3.7, seed * 1.9)) - 0.5;
	float r_mod = raio * (1.0 + 0.19 * sin(ang * 3.0 + seed) + 0.10 * sin(ang * 7.0 - seed * 1.3) + 0.06 * cos(ang * 5.0 + seed * 2.1) + 0.18 * micro);
	return length(de) - r_mod;
}

vec2 mancha_hum(vec2 uv, vec2 centro, float raio, float m_macro, float m_meso) {
	vec2 dh = (uv - centro) * vec2(1.45, 1.0);
	float r_h = length(dh) + (m_meso - 0.5) * 0.065 + (m_macro - 0.5) * 0.04;
	float dentro_h = 1.0 - smoothstep(raio - 0.025, raio + 0.015, r_h);
	float anel_h = exp(-pow((r_h - raio) / 0.014, 2.0));
	return vec2(dentro_h, anel_h);
}

float colina_traco(vec2 q, vec2 pos) {
	vec2 pm = q - pos;
	float arco_m = abs(pm.y + 0.015 * cos(clamp(pm.x / 0.024, -1.0, 1.0) * 1.5708));
	float em_x = 1.0 - smoothstep(0.021, 0.025, abs(pm.x));
	return (1.0 - smoothstep(0.0008, 0.0020, arco_m)) * em_x;
}

vec2 seg_rota(vec2 q, vec2 a, vec2 b, float s_acc, vec2 melhor) {
	vec2 ba = b - a;
	float seg_l = length(ba);
	float t_p = clamp(dot(q - a, ba) / max(dot(ba, ba), 1e-6), 0.0, 1.0);
	float dp = length(q - (a + ba * t_p));
	if (dp < melhor.x) {
		return vec2(dp, s_acc + t_p * seg_l);
	}
	return melhor;
}

float sd_letra_N(vec2 p, float w, float h) {
	float d = sd_seg(p, vec2(-w, -h), vec2(-w, h));
	d = min(d, sd_seg(p, vec2(w, -h), vec2(w, h)));
	d = min(d, sd_seg(p, vec2(-w, h), vec2(w, -h)));
	// Pequenas serifas nauticas discretas.
	d = min(d, sd_seg(p, vec2(-w * 1.25, -h), vec2(-w * 0.65, -h)));
	d = min(d, sd_seg(p, vec2(-w * 1.25, h), vec2(-w * 0.72, h)));
	d = min(d, sd_seg(p, vec2(w * 0.65, h), vec2(w * 1.25, h)));
	return d;
}

float sd_letra_S(vec2 p, float w, float h) {
	vec2 p0 = vec2(w * 0.85, h * 0.70);
	vec2 p1 = vec2(w * 0.12, h);
	vec2 p2 = vec2(-w * 0.82, h * 0.54);
	vec2 p3 = vec2(0.0, 0.02);
	vec2 p4 = vec2(w * 0.85, -h * 0.48);
	vec2 p5 = vec2(-w * 0.10, -h);
	vec2 p6 = vec2(-w * 0.85, -h * 0.68);
	float d = sd_seg(p, p0, p1);
	d = min(d, sd_seg(p, p1, p2));
	d = min(d, sd_seg(p, p2, p3));
	d = min(d, sd_seg(p, p3, p4));
	d = min(d, sd_seg(p, p4, p5));
	d = min(d, sd_seg(p, p5, p6));
	return d;
}

float sd_letra_L(vec2 p, float w, float h) {
	float d = sd_seg(p, vec2(-w * 0.70, h), vec2(-w * 0.70, -h));
	d = min(d, sd_seg(p, vec2(-w * 0.70, -h), vec2(w * 0.88, -h)));
	d = min(d, sd_seg(p, vec2(w * 0.88, -h), vec2(w * 0.88, -h * 0.68)));
	return d;
}

float sd_letra_O(vec2 p, float w, float h) {
	vec2 q = vec2(p.x / max(w, 1e-4), p.y / max(h, 1e-4));
	return abs(length(q) - 1.0) * 0.5 * (w + h);
}

void vertex() {
	p_local = VERTEX;
	n_local = NORMAL;
	v_uv = UV;
	v_mat = UV2;
}

void fragment() {
	vec3 p_sala = p_local + origem_sala;
	vec3 n_obj = normalize(n_local);
	vec3 an = abs(n_obj);
	vec2 mp = (an.y > an.x && an.y > an.z) ? p_local.xz : ((an.x > an.z) ? p_local.zy : p_local.xy);

	int id = int(floor(v_mat.x + 0.5));
	float sd = v_mat.y;
	float v_ao = COLOR.a;

	vec3 c = COLOR.rgb;
	float bump = 0.5;
	float bump_forca = 0.0;
	float rough = 0.96;

	if (id == 0) {
		// === MAPA DE PERGAMINHO VELHO (frente cartografica, verso e bordas gastas) ===
		bool e_frente = sd < 0.5;
		bool e_borda = sd > 1.5;

		// Coordenada em metros no plano da folha (alinhada ao corpo aberto u in [0.07, 0.93]).
		vec2 q = vec2((v_uv.x - 0.5) * 0.9349, (v_uv.y - 0.5) * 0.54);

		// Base de pergaminho velho quente (calibrado em linear para a luz fria da oficina).
		float m_macro = fbm2(v_uv * 4.2 + vec2(1.3, 2.7));
		float m_meso = fbm2(v_uv * 13.5 + vec2(4.1, 1.9));
		float fib_x = n2(vec2(v_uv.x * 58.0 + m_macro * 2.5, v_uv.y * 16.0));
		float fib_y = n2(vec2(v_uv.x * 18.0, v_uv.y * 54.0 + m_macro * 2.2));
		float fibra = fib_x * 0.55 + fib_y * 0.45;

		vec3 perg_claro = srgb(vec3(0.96, 0.87, 0.65));
		vec3 perg_medio = srgb(vec3(0.87, 0.73, 0.48));
		vec3 perg_escuro = srgb(vec3(0.67, 0.51, 0.30));

		c = mix(perg_medio, perg_claro, smoothstep(0.24, 0.78, m_macro * 0.68 + m_meso * 0.32));
		c *= 0.94 + 0.11 * fibra;

		// Escurecimento de bordas (envelhecimento / manuseio nas margens).
		float d_margem = min(min(v_uv.x, 1.0 - v_uv.x), min(v_uv.y, 1.0 - v_uv.y));
		float borda_velha = 1.0 - smoothstep(0.015, 0.14, d_margem + (m_meso - 0.5) * 0.045);
		c = mix(c, perg_escuro, borda_velha * 0.52);

		// Manchas de humidade organicas com anel de agua seca na borda.
		vec2 mh0 = mancha_hum(v_uv, vec2(0.18, 0.22), 0.125, m_macro, m_meso);
		vec2 mh1 = mancha_hum(v_uv, vec2(0.62, 0.80), 0.115, m_macro, m_meso);
		vec2 mh2 = mancha_hum(v_uv, vec2(0.42, 0.14), 0.095, m_macro, m_meso);
		float hum_tint = max(mh0.x, max(mh1.x, mh2.x));
		float hum_anel = max(mh0.y, max(mh1.y, mh2.y));
		c = mix(c, srgb(vec3(0.71, 0.54, 0.32)), hum_tint * 0.30);
		c = mix(c, srgb(vec3(0.48, 0.33, 0.18)), hum_anel * 0.42);

		// Vincos de dobra (u = 0.35, u = 0.67, v = 0.50) com desgaste e sulco.
		float warp_v = (m_meso - 0.5) * 0.008;
		float d_v1 = abs(v_uv.x - 0.35 + warp_v);
		float d_v2 = abs(v_uv.x - 0.67 - warp_v);
		float d_vh = abs(v_uv.y - 0.50 + warp_v * 0.8);
		float vinco_esc = max(max(exp(-d_v1 / 0.008), exp(-d_v2 / 0.008)), exp(-d_vh / 0.010));
		float vinco_linha = max(max(exp(-d_v1 / 0.0022), exp(-d_v2 / 0.0022)), exp(-d_vh / 0.0028));
		c = mix(c, srgb(vec3(0.50, 0.36, 0.21)), vinco_esc * 0.28);
		c = mix(c, srgb(vec3(0.95, 0.86, 0.68)), vinco_linha * 0.18 * (0.4 + 0.6 * m_meso));

		bump = m_meso * 0.48 + fibra * 0.38 - vinco_esc * 0.32;
		bump_forca = 0.045;
		rough = 0.97;

		vec3 cor_tinta = srgb(vec3(0.20, 0.12, 0.07));
		vec3 cor_tinta_suave = srgb(vec3(0.38, 0.25, 0.15));

		if (e_frente) {
			// --- 1. Moldura cartografica dupla feita a mao ---
			float j_m = (m_meso - 0.5) * 0.004;
			float bx = abs(q.x) + j_m;
			float bz = abs(q.y) + j_m;
			float mold_ext = max(bx - 0.376, bz - 0.236);
			float mold_int = max(bx - 0.363, bz - 0.223);
			float traco_ext = 1.0 - smoothstep(0.0012, 0.0028, abs(mold_ext));
			float traco_int = 1.0 - smoothstep(0.0010, 0.0022, abs(mold_int));
			// Pequenos tiques alternados entre as duas linhas da moldura (sem numeros!).
			float na_faixa = step(mold_ext, 0.0) * step(0.0, mold_int);
			float tique = step(0.5, fract((q.x + q.y) * 14.0));
			float m_mold = max(traco_ext * 0.78, traco_int * 0.62);
			c = mix(c, cor_tinta, m_mold * (0.75 + 0.25 * fibra));
			c = mix(c, cor_tinta_suave, na_faixa * tique * 0.22);

			// --- 2. Linhas de rumo (cartas portulanas) saindo da rosa dos ventos ---
			vec2 c_rosa = vec2(-0.305, 0.158);
			vec2 dr = q - c_rosa;
			float rr = length(dr);
			float dentro_quadro = 1.0 - smoothstep(-0.003, 0.002, mold_int);
			if (dentro_quadro > 0.01 && rr > 0.048) {
				float ang_r = atan(dr.y, dr.x);
				float setor = abs(fract((ang_r / 6.2831853) * 16.0 + 0.5) - 0.5);
				float dist_rumo = setor * (6.2831853 / 16.0) * rr;
				float rumo = (1.0 - smoothstep(0.0005, 0.0015, dist_rumo)) * dentro_quadro * (1.0 - smoothstep(0.10, 0.72, rr));
				c = mix(c, cor_tinta_suave, rumo * 0.22);
			}

			// --- 3. Tres ilhas com aguada de aquarela, costa a bico de pena e linhas de mar ---
			float d_i0 = sd_ilha(q, vec2(-0.17, 0.01), 0.142, 0.2);
			float d_i1 = sd_ilha(q, vec2(0.12, -0.13), 0.068, 1.4);
			float d_i2 = sd_ilha(q, vec2(0.05, 0.15), 0.054, 2.5);
			float d_mar = min(d_i0, min(d_i1, d_i2));

			// Linhas de mar (ripples finos acompanhando o contorno das ilhas).
			if (d_mar > 0.002 && d_mar < 0.036 && dentro_quadro > 0.01) {
				float l1 = 1.0 - smoothstep(0.0005, 0.0015, abs(d_mar - 0.008));
				float l2 = 1.0 - smoothstep(0.0005, 0.0015, abs(d_mar - 0.016));
				float l3 = 1.0 - smoothstep(0.0005, 0.0015, abs(d_mar - 0.025));
				float queb = smoothstep(0.24, 0.62, fbm2(q * 26.0 + vec2(3.1, 7.2)));
				float ripples = (l1 * 0.42 + l2 * 0.28 + l3 * 0.16) * queb * dentro_quadro;
				c = mix(c, srgb(vec3(0.32, 0.36, 0.35)), ripples);
			}

			// Pequenos grupos de ondinhas delicadas a bico de pena em zonas abertas de mar.
			if (d_mar > 0.032 && dentro_quadro > 0.01) {
				vec2 cel_w = floor(q * vec2(10.0, 16.0));
				vec2 f_w = fract(q * vec2(10.0, 16.0)) - 0.5;
				float tem_w = step(0.72, h2(cel_w + vec2(5.3, 1.7)));
				float onda_y = f_w.y - 0.06 * sin(f_w.x * 16.0);
				float onda_mask = (1.0 - smoothstep(0.016, 0.044, abs(onda_y))) * (1.0 - smoothstep(0.22, 0.32, abs(f_w.x)));
				float onda2_y = (f_w.y + 0.16) - 0.05 * sin(f_w.x * 16.0 + 1.2);
				float onda2_mask = (1.0 - smoothstep(0.016, 0.044, abs(onda2_y))) * (1.0 - smoothstep(0.14, 0.24, abs(f_w.x)));
				c = mix(c, srgb(vec3(0.32, 0.37, 0.37)), tem_w * max(onda_mask, onda2_mask) * 0.24 * dentro_quadro);
			}

			// Aguada da Ilha Grande (Reino do Brasao: ocre-terracota quente).
			if (d_i0 < 0.004) {
				float aguada = fbm2(q * 19.0 + vec2(2.3, 8.1));
				float borda_aq = 1.0 - smoothstep(-0.026, -0.002, d_i0);
				float dentro_i0 = 1.0 - smoothstep(-0.002, 0.0015, d_i0);
				vec3 c_i0_miolo = srgb(vec3(0.82, 0.56, 0.32));
				vec3 c_i0_borda = srgb(vec3(0.65, 0.36, 0.17));
				vec3 c_i0 = mix(c_i0_borda, c_i0_miolo, borda_aq * (0.62 + 0.38 * aguada));
				c = mix(c, c_i0, dentro_i0 * (0.76 + 0.14 * aguada));

				// Pequenas colinas cartograficas desenhadas a bico de pena na ilha.
				float tr_m = max(
					colina_traco(q, vec2(-0.245, -0.025)),
					max(colina_traco(q, vec2(-0.205, -0.055)), colina_traco(q, vec2(-0.145, -0.065)))
				);
				c = mix(c, cor_tinta, tr_m * 0.72 * dentro_i0);

				// Pequeno icone cartografico de torre/castelo a tinta na ilha do reino.
				vec2 pc = q - vec2(-0.215, 0.052);
				float d_cast = min(sd_box(pc, vec2(0.0, 0.006), vec2(0.011, 0.014)), sd_box(pc, vec2(0.0, -0.010), vec2(0.015, 0.004)));
				float d_am1 = sd_box(pc, vec2(-0.011, -0.016), vec2(0.003, 0.0035));
				float d_am2 = sd_box(pc, vec2(0.0, -0.016), vec2(0.003, 0.0035));
				float d_am3 = sd_box(pc, vec2(0.011, -0.016), vec2(0.003, 0.0035));
				d_cast = min(d_cast, min(d_am1, min(d_am2, d_am3)));
				float m_cast = 1.0 - smoothstep(-0.0008, 0.0012, d_cast);
				c = mix(c, srgb(vec3(0.26, 0.16, 0.10)), m_cast * 0.78 * dentro_i0);
			}

			// Aguada das duas ilhas menores (verde-azulado antigo).
			float d_verdes = min(d_i1, d_i2);
			if (d_verdes < 0.004) {
				float aguada_v = fbm2(q * 21.0 + vec2(6.4, 3.2));
				float borda_v = 1.0 - smoothstep(-0.020, -0.002, d_verdes);
				float dentro_v = 1.0 - smoothstep(-0.002, 0.0015, d_verdes);
				vec3 c_v_miolo = srgb(vec3(0.49, 0.64, 0.52));
				vec3 c_v_borda = srgb(vec3(0.28, 0.45, 0.36));
				vec3 c_v = mix(c_v_borda, c_v_miolo, borda_v * (0.60 + 0.40 * aguada_v));
				c = mix(c, c_v, dentro_v * (0.76 + 0.14 * aguada_v));
			}

			// Contorno de costa a bico de pena em todas as ilhas.
			float esp_costa = 0.0020 + 0.0007 * (m_meso - 0.5);
			float costa = 1.0 - smoothstep(esp_costa * 0.45, esp_costa * 1.15, abs(d_mar));
			c = mix(c, cor_tinta, costa * 0.86);

			// --- 4. Rota tracejada vermelha ate a ilha do reino ---
			if (q.x > -0.18 && q.x < 0.25 && q.y > -0.12 && q.y < 0.14) {
				vec2 rp0 = vec2(0.215, -0.065);
				vec2 rp1 = vec2(0.140, 0.015);
				vec2 rp2 = vec2(0.068, 0.042);
				vec2 rp3 = vec2(-0.005, -0.024);
				vec2 rp4 = vec2(-0.075, -0.036);
				vec2 rp5 = vec2(-0.148, -0.012);
				vec2 mr = vec2(10.0, 0.0);
				float sa = 0.0;
				mr = seg_rota(q, rp0, rp1, sa, mr); sa += length(rp1 - rp0);
				mr = seg_rota(q, rp1, rp2, sa, mr); sa += length(rp2 - rp1);
				mr = seg_rota(q, rp2, rp3, sa, mr); sa += length(rp3 - rp2);
				mr = seg_rota(q, rp3, rp4, sa, mr); sa += length(rp4 - rp3);
				mr = seg_rota(q, rp4, rp5, sa, mr);
				float d_rota = mr.x;
				float s_rota = mr.y;
				float traco = smoothstep(0.05, 0.12, fract(s_rota / 0.028)) * (1.0 - smoothstep(0.56, 0.64, fract(s_rota / 0.028)));
				float m_rota = (1.0 - smoothstep(0.0022, 0.0040, d_rota)) * traco;
				vec3 cor_rota = srgb(vec3(0.64, 0.14, 0.10));
				c = mix(c, cor_rota, m_rota * (0.85 + 0.12 * fibra));
			}

			// --- 5. Pequena rosa dos ventos no canto inferior esquerdo ---
			if (rr < 0.062) {
				float anel_e = 1.0 - smoothstep(0.0007, 0.0018, abs(rr - 0.046));
				float anel_i = 1.0 - smoothstep(0.0006, 0.0015, abs(rr - 0.039));
				float ang_p = atan(dr.x, -dr.y); // 0 = Norte (-Z)
				float setor4 = mod(ang_p + 0.785398, 1.570796) - 0.785398;
				float ponta4 = (0.049 - rr) - abs(setor4) * 0.145;
				float m_p4 = smoothstep(-0.0015, 0.0015, ponta4);
				float setor8 = mod(ang_p + 0.392699, 0.785398) - 0.392699;
				float ponta8 = (0.033 - rr) - abs(setor8) * 0.125;
				float m_p8 = smoothstep(-0.0015, 0.0015, ponta8) * (1.0 - m_p4);

				bool metade_esc = setor4 > 0.0;
				bool e_norte = abs(ang_p) < 0.35;
				vec3 cor_p4 = e_norte
					? (metade_esc ? srgb(vec3(0.66, 0.14, 0.10)) : srgb(vec3(0.92, 0.68, 0.28)))
					: (metade_esc ? srgb(vec3(0.14, 0.22, 0.34)) : srgb(vec3(0.88, 0.78, 0.58)));
				vec3 cor_p8 = (setor8 > 0.0) ? cor_tinta : srgb(vec3(0.76, 0.64, 0.44));

				c = mix(c, cor_tinta, max(anel_e * 0.80, anel_i * 0.62));
				c = mix(c, cor_p8, m_p8 * 0.82);
				c = mix(c, cor_p4, m_p4 * 0.90);
				// Contorno fino da estrela e ponto central.
				float b_p4 = 1.0 - smoothstep(0.0005, 0.0018, abs(ponta4));
				float centro_r = 1.0 - smoothstep(0.004, 0.0055, rr);
				c = mix(c, cor_tinta, max(b_p4 * 0.75, centro_r * 0.85));
			}

			// --- 6. Brasao pintado com relevo de tinta (fiel a `book/crest.gd`) ---
			vec2 bp = (q - vec2(0.275, 0.06)) / 0.108;
			if (abs(bp.x) < 1.08 && abs(bp.y) < 1.32) {
				float jb = (fbm2(bp * 4.5 + vec2(3.1, 1.7)) - 0.5) * 0.014;
				float pincel = fbm2(bp * 12.0 + vec2(1.7, 5.3));
				float d_sh = sd_escudo(bp - vec2(0.045, 0.055)) + jb;
				float m_sh = 1.0 - smoothstep(-0.04, 0.06, d_sh);
				c *= mix(1.0, 0.72, m_sh * 0.65);

				float d_ext = sd_escudo(bp) + jb;
				float d_campo = sd_escudo(bp / 0.87037) * 0.87037 + jb * 0.85;
				float m_ext = 1.0 - smoothstep(-0.014, 0.014, d_ext);

				if (m_ext > 0.001) {
					// Moldura dourada em relevo com folha de ouro gasta.
					vec3 ouro_s = srgb(vec3(0.52, 0.34, 0.11));
					vec3 ouro_b = srgb(vec3(0.90, 0.68, 0.24));
					vec3 ouro_l = srgb(vec3(1.00, 0.89, 0.50));
					float luz_b = clamp(0.5 - bp.x * 0.35 - bp.y * 0.35, 0.0, 1.0);
					vec3 cor_mold = mix(ouro_s, ouro_b, 0.35 + 0.65 * luz_b);
					cor_mold = mix(cor_mold, ouro_l, smoothstep(0.58, 0.94, luz_b) * (0.55 + 0.45 * pincel));

					// Rebites discretos na moldura dourada (mesmos pontos de crest.gd).
					float reb_h = 0.0;
					reb_h = max(reb_h, 1.0 - smoothstep(0.020, 0.042, length(bp - vec2(-0.71, -0.90))));
					reb_h = max(reb_h, 1.0 - smoothstep(0.020, 0.042, length(bp - vec2(0.0, -0.92))));
					reb_h = max(reb_h, 1.0 - smoothstep(0.020, 0.042, length(bp - vec2(0.71, -0.90))));
					reb_h = max(reb_h, 1.0 - smoothstep(0.020, 0.042, length(bp - vec2(0.71, 0.08))));
					reb_h = max(reb_h, 1.0 - smoothstep(0.020, 0.042, length(bp - vec2(-0.71, 0.08))));
					reb_h = max(reb_h, 1.0 - smoothstep(0.020, 0.042, length(bp - vec2(0.0, 1.03))));
					cor_mold = mix(cor_mold, ouro_l, reb_h * 0.45);

					// Perfil de relevo da moldura + campo + tinta.
					float h_tinta = smoothstep(0.014, -0.055, d_ext) * 0.78 + reb_h * 0.28;
					vec3 cor_br = cor_mold;
					float rough_br = 0.30;

					// Campo vermelho heráldico (#a3201f) com desgaste pintado.
					float m_campo = 1.0 - smoothstep(-0.012, 0.012, d_campo);
					if (m_campo > 0.001) {
						vec3 verm_e = srgb(vec3(0.42, 0.07, 0.06));
						vec3 verm_b = srgb(vec3(0.68, 0.14, 0.12));
						vec3 verm_l = srgb(vec3(0.82, 0.24, 0.18));
						float lv = clamp(0.55 - bp.x * 0.28 - bp.y * 0.32 + (pincel - 0.5) * 0.25, 0.0, 1.0);
						vec3 c_campo = mix(verm_e, verm_b, smoothstep(0.15, 0.65, lv));
						c_campo = mix(c_campo, verm_l, smoothstep(0.68, 0.98, lv) * 0.55);
						float h_c = 0.45 + pincel * 0.12;
						float rough_c = 0.84;

						// Sol nascente de 7 raios por tras da torre (proporcoes exatas de crest.gd).
						vec2 c_sol = vec2(0.0, -0.2037);
						float d_sol = length(bp - c_sol) - 0.282;
						if (bp.y > c_sol.y + 0.04) {
							d_sol = max(d_sol, bp.y - (c_sol.y + 0.04));
						}
						for (int s_i = 0; s_i < 7; s_i++) {
							float ang_s = 3.14159265 * float(s_i) / 6.0;
							vec2 pe = c_sol + vec2(cos(ang_s - 0.13) * 0.278, -sin(ang_s - 0.13) * 0.278);
							vec2 pp = c_sol + vec2(cos(ang_s) * 0.574, -sin(ang_s) * 0.509);
							vec2 pd = c_sol + vec2(cos(ang_s + 0.13) * 0.278, -sin(ang_s + 0.13) * 0.278);
							d_sol = min(d_sol, sd_tri(bp, pe, pp, pd));
						}
						float m_sol = 1.0 - smoothstep(-0.012, 0.014, d_sol);
						if (m_sol > 0.001) {
							vec3 sol_b = srgb(vec3(1.00, 0.76, 0.24));
							vec3 sol_l = srgb(vec3(1.00, 0.92, 0.56));
							vec3 sol_s = srgb(vec3(0.84, 0.46, 0.10));
							float fac = smoothstep(-0.15, 0.35, -bp.x + (pincel - 0.5) * 0.3);
							vec3 c_sol_f = mix(sol_s, mix(sol_b, sol_l, fac * 0.6), 0.75);
							c_campo = mix(c_campo, c_sol_f, m_sol);
							h_c = mix(h_c, 0.76 + pincel * 0.10, m_sol);
							rough_c = mix(rough_c, 0.42, m_sol);
						}
						float b_sol = 1.0 - smoothstep(0.005, 0.018, abs(d_sol));
						c_campo = mix(c_campo, srgb(vec3(0.36, 0.16, 0.04)), b_sol * 0.55);

						// Torre negra na frente do sol (proporcoes exatas de crest.gd).
						float d_t_sh = min(
							sd_box(bp - vec2(0.038, 0.038), vec2(0.0, 0.2037), vec2(0.1852, 0.3935)),
							sd_box(bp - vec2(0.038, 0.038), vec2(0.0, -0.2593), vec2(0.2870, 0.0926))
						);
						c_campo *= mix(1.0, 0.58, (1.0 - smoothstep(-0.02, 0.04, d_t_sh)) * 0.75);

						float d_corpo = sd_box(bp, vec2(0.0, 0.2037), vec2(0.1852, 0.3935));
						float d_topo = sd_box(bp, vec2(0.0, -0.2593), vec2(0.2870, 0.0926));
						float d_am = min(
							sd_box(bp, vec2(-0.2222, -0.3981), vec2(0.0648, 0.0648)),
							min(
								sd_box(bp, vec2(0.0, -0.3981), vec2(0.0648, 0.0648)),
								sd_box(bp, vec2(0.2222, -0.3981), vec2(0.0648, 0.0648))
							)
						);
						float d_torre = min(min(d_corpo, d_topo), d_am) + jb * 0.45;
						float m_torre = 1.0 - smoothstep(-0.010, 0.012, d_torre);
						if (m_torre > 0.001) {
							vec3 t_base = srgb(vec3(0.115, 0.102, 0.145));
							vec3 t_luz = srgb(vec3(0.25, 0.23, 0.30));
							vec3 t_somb = srgb(vec3(0.055, 0.048, 0.075));
							vec3 c_torre = mix(t_somb, t_base, smoothstep(0.18, -0.05, bp.x));
							c_torre = mix(c_torre, t_luz, smoothstep(-0.02, -0.18, bp.x) * 0.65);

							// Linhas sutis de pedras na torre.
							float fiada = abs(fract((bp.y + 0.19) * 6.4) - 0.5);
							float linha_p = (1.0 - smoothstep(0.42, 0.49, fiada)) * step(d_corpo, -0.02);
							c_torre = mix(c_torre, srgb(vec3(0.30, 0.27, 0.34)), linha_p * 0.30);

							// Porta em arco na base e janela fresta no alto.
							vec2 pp_p = bp - vec2(0.0, 0.48);
							float d_porta = max(abs(pp_p.x) - 0.056, pp_p.y - 0.115);
							float d_arco = length(bp - vec2(0.0, 0.455)) - 0.056;
							if (bp.y < 0.455) {
								d_porta = d_arco;
							}
							float d_jan = sd_box(bp, vec2(0.0, 0.03), vec2(0.030, 0.072));
							float d_abert = min(d_porta, d_jan);
							float m_abert = 1.0 - smoothstep(-0.006, 0.008, d_abert);
							float b_abert = 1.0 - smoothstep(0.004, 0.014, abs(d_abert));
							c_torre = mix(c_torre, srgb(vec3(0.03, 0.025, 0.04)), m_abert * 0.90);
							c_torre = mix(c_torre, srgb(vec3(0.48, 0.40, 0.30)), b_abert * 0.36);

							c_campo = mix(c_campo, c_torre, m_torre);
							h_c = mix(h_c, 0.96 + pincel * 0.08 - m_abert * 0.22, m_torre);
							rough_c = mix(rough_c, 0.80, m_torre);
						}

						// Contorno escuro da torre e sulco interno da moldura.
						float b_torre = 1.0 - smoothstep(0.004, 0.016, abs(d_torre));
						c_campo = mix(c_campo, srgb(vec3(0.04, 0.03, 0.05)), b_torre * 0.85);

						cor_br = mix(cor_br, c_campo, m_campo);
						h_tinta = mix(h_tinta, h_c, m_campo);
						rough_br = mix(rough_br, rough_c, m_campo);
					}

					// Contornos a bico de pena da moldura e do campo.
					float b_ext = 1.0 - smoothstep(0.008, 0.024, abs(d_ext));
					float b_cmp = 1.0 - smoothstep(0.006, 0.020, abs(d_campo));
					cor_br = mix(cor_br, srgb(vec3(0.16, 0.08, 0.03)), max(b_ext * 0.85, b_cmp * 0.72));
					h_tinta -= b_cmp * 0.22;

					// Vinco/desgaste subtil atravessando a tinta como pintura real no pergaminho.
					cor_br = mix(cor_br, perg_claro, vinco_linha * 0.14);

					c = mix(c, cor_br, m_ext);
					bump = mix(bump, h_tinta, m_ext);
					bump_forca = mix(bump_forca, 0.17, m_ext);
					rough = mix(rough, rough_br, m_ext);
				}
			}

			// --- 7. Fenda do rasgo, sombra de contacto e sombra projetada da faca ---
			vec2 q_faca = vec2((pos_faca_uv.x - 0.5) * 0.9349, (pos_faca_uv.y - 0.5) * 0.54);
			vec2 df = q - q_faca;
			// Corte escuro fino sob a lamina + oclusao de contacto forte colada ao rasgo.
			float d_corte = sd_seg(df, vec2(-0.018, 0.002), vec2(0.016, -0.002));
			float fenda = 1.0 - smoothstep(0.0025, 0.0075, d_corte);
			float ao_fenda = exp(-dot(df / vec2(0.032, 0.022), df / vec2(0.032, 0.022)));
			// Sombra projetada macia da lamina, guarda e cabo na direcao da luz da oficina (+X, -Z).
			vec2 dir_sh = normalize(vec2(0.90, -0.43));
			vec2 ort_sh = vec2(-dir_sh.y, dir_sh.x);
			float s_proj = dot(df, dir_sh);
			float l_proj = abs(dot(df, ort_sh));
			float larg_sh = mix(0.017, 0.032, clamp(s_proj / 0.18, 0.0, 1.0));
			larg_sh += 0.028 * exp(-pow((s_proj - 0.110) / 0.022, 2.0));
			float sh_lamina = smoothstep(-0.008, 0.010, s_proj) * (1.0 - smoothstep(0.12, 0.21, s_proj)) * (1.0 - smoothstep(larg_sh * 0.40, larg_sh * 1.35, l_proj));
			float sombra_faca = clamp(fenda * 0.80 + ao_fenda * 0.58 + sh_lamina * 0.46, 0.0, 0.84);
			c *= (1.0 - sombra_faca);
		} else if (e_borda) {
			// Espessura da borda de papel cortado/gasto e abas rasgadas.
			c = mix(perg_medio, perg_claro, 0.55) * (0.92 + 0.16 * fibra);
			bump_forca = 0.035;
		} else {
			// Verso do pergaminho (visivel por baixo das pontas enroladas).
			c = mix(perg_escuro, perg_medio, 0.55) * (0.92 + 0.14 * fibra);
			bump_forca = 0.035;
		}

		// --- 8. Canto superior direito queimado (carvao na borda + halo chamuscado) ---
		float db = d_canto_queimado(v_uv) + (m_meso - 0.5) * 0.022;
		float m_carvao = 1.0 - smoothstep(0.004, 0.026, db);
		float m_cinza = (1.0 - smoothstep(0.0, 0.008, db)) * smoothstep(0.35, 0.75, fibra);
		float m_tostado = (1.0 - smoothstep(0.018, 0.105, db)) * (0.68 + 0.32 * m_macro);
		float m_calor = (1.0 - smoothstep(0.07, 0.175, db)) * 0.42;

		c = mix(c, srgb(vec3(0.62, 0.39, 0.17)), m_calor);
		c = mix(c, srgb(vec3(0.30, 0.13, 0.05)), m_tostado * 0.85);
		c = mix(c, srgb(vec3(0.055, 0.042, 0.036)), m_carvao * 0.96);
		c = mix(c, srgb(vec3(0.24, 0.22, 0.21)), m_cinza * 0.55);
		rough = mix(rough, 0.99, max(m_carvao, m_tostado));
		bump -= m_carvao * 0.22;
	} else if (id == 1) {
		// Aco forjado da lamina: sd >= 1.5 = bisel/fio polido; sd < 1.5 = flanco forjado.
		bool e_fio = sd >= 1.5;
		float esc = fbm2(vec2(mp.x * 38.0 + sd * 2.1, mp.y * 14.0));
		float mart = fbm3(p_local * 22.0 + vec3(sd * 1.7));
		// Banda estilizada de reflexo de forja seguindo o angulo de visao e altura da lamina.
		float reflexo_faixa = smoothstep(0.28, 0.85, sin(p_local.y * 34.0 + p_local.x * 26.0 + n_obj.z * 2.2) * 0.5 + 0.5);
		if (e_fio) {
			// Bisel afiado com riscos finos transversais de pedra de amolar e brilho forte.
			float amol = n2(vec2(p_local.x * 22.0, p_local.y * 140.0));
			c *= mix(vec3(0.95, 0.99, 1.05), vec3(1.28, 1.32, 1.38), 0.45 + 0.35 * reflexo_faixa + 0.20 * amol);
			bump = amol * 0.5 + esc * 0.5;
			bump_forca = 0.014;
			rough = 0.14;
		} else {
			// Flanco forjado com textura suave de martelo e brilho metalico azulado.
			float m = esc * 0.55 + mart * 0.45;
			c *= mix(vec3(0.76, 0.80, 0.87), vec3(1.16, 1.21, 1.28), m * 0.72 + reflexo_faixa * 0.28);
			bump = m;
			bump_forca = 0.026;
			rough = mix(0.32, 0.21, m);
		}
	} else if (id == 2) {
		// Latao / bronze gasto: patina quente, riscos finos de uso e gravacao na tampa (sd >= 9.5).
		float pat = fbm3(p_local * 14.0 + vec3(sd * 2.3));
		float brilho_l = fbm2(mp * 22.0 + vec2(sd * 1.7, 3.1));
		// Riscos finos direcionais de uso/polimento em duas orientacoes suaves.
		float r1 = n2(vec2(mp.x * 72.0 + mp.y * 16.0 + sd * 3.1, mp.y * 7.5 - mp.x * 3.0));
		float r2 = n2(vec2(mp.x * 9.0 + mp.y * 62.0, mp.y * 14.0 - mp.x * 48.0 + sd * 1.7));
		float risco_fino = smoothstep(0.68, 0.88, r1) * 0.55 + smoothstep(0.72, 0.90, r2) * 0.45;
		float m = pat * 0.58 + brilho_l * 0.42;
		c *= mix(vec3(0.76, 0.67, 0.55), vec3(1.17, 1.12, 1.02), m);
		c *= mix(1.0, 1.14, risco_fino * 0.55);
		// Escurecimento sutil de patina acumulada nas zonas de menor AO (juntas e frisos).
		float junta = 1.0 - smoothstep(0.45, 0.92, v_ao);
		c = mix(c, c * vec3(0.56, 0.48, 0.38), junta * 0.60);
		bump = m * 0.72 - risco_fino * 0.28;
		bump_forca = 0.026;
		rough = mix(0.36, 0.20, clamp(pat * 0.7 + risco_fino * 0.35, 0.0, 1.0));
		rough = mix(rough, 0.58, junta * 0.75);

		if (sd >= 9.5) {
			// Gravacao simples a buril na tampa solta da bussola (v_uv polar em [-1, 1]).
			vec2 tp = v_uv;
			float rt = length(tp);
			float anel_t1 = 1.0 - smoothstep(0.010, 0.026, abs(rt - 0.78));
			float anel_t2 = 1.0 - smoothstep(0.008, 0.022, abs(rt - 0.69));
			float anel_tc = 1.0 - smoothstep(0.010, 0.024, abs(rt - 0.14));
			// Pequena estrela nautica gravada de 4 pontas + 4 pontas menores com arestas retas.
			float ang_t = atan(tp.y, tp.x);
			float set4 = mod(ang_t + 0.785398, 1.570796) - 0.785398;
			vec2 pt4 = vec2(rt * sin(set4), rt * cos(set4));
			float d_e4 = dot(vec2(abs(pt4.x), pt4.y - 0.50), vec2(0.957, 0.289));
			float b_est4 = (1.0 - smoothstep(0.008, 0.022, abs(d_e4))) * step(0.13, rt);
			float set8 = mod(ang_t, 1.570796) - 0.785398;
			vec2 pt8 = vec2(rt * sin(set8), rt * cos(set8));
			float d_e8 = dot(vec2(abs(pt8.x), pt8.y - 0.34), vec2(0.955, 0.297));
			float b_est8 = (1.0 - smoothstep(0.007, 0.019, abs(d_e8))) * step(0.13, rt) * step(0.01, d_e4);
			// 4 marcas cardeais entre os dois aneis.
			float marca_c = (1.0 - smoothstep(0.022, 0.048, abs(set4) * rt)) * step(0.69, rt) * step(rt, 0.78);
			float grav = clamp(max(max(anel_t1, anel_t2 * 0.85), max(anel_tc * 0.8, max(b_est4, max(b_est8 * 0.75, marca_c * 0.85)))), 0.0, 1.0);
			c = mix(c, c * vec3(0.38, 0.30, 0.20), grav * 0.82);
			bump -= grav * 0.65;
			bump_forca = mix(bump_forca, 0.095, grav);
			rough = mix(rough, 0.62, grav * 0.7);
		}
	} else if (id == 3) {
		// Couro enrolado: grao fino fosco.
		float poro = voronoi2(mp * 62.0 + vec2(sd * 1.9, sd * 3.3));
		float man = fbm3(p_local * 18.0 + vec3(sd * 1.7));
		c *= mix(vec3(0.78, 0.72, 0.68), vec3(1.15, 1.08, 1.02), man * 0.68 + poro * 0.32);
		bump = poro * 0.38 + man * 0.62;
		bump_forca = 0.048;
		rough = 0.88;
	} else if (id == 4) {
		// === MOSTRADOR DA BUSSOLA (papel/esmalte velho + graduacao fina + rosa + N,S,L,O) ===
		// v_uv.x = x_local / r (+1 = Norte, cima na foto), v_uv.y = z_local / r (+1 = Leste, direita na foto).
		vec2 mv = vec2(v_uv.y, v_uv.x); // tx = direita (+L), ty = cima (+N)
		float r = length(mv);
		float m1 = fbm2(mv * 3.8 + vec2(1.7, 3.1));
		float m2 = fbm2(mv * 11.5 + vec2(4.2, 2.3));
		float fib = n2(mv * 28.0 + vec2(2.1, 6.4));

		// Base de papel/esmalte envelhecido quente com vinheta sob o aro.
		vec3 base_c = srgb(vec3(0.97, 0.91, 0.76));
		vec3 base_v = srgb(vec3(0.84, 0.74, 0.54));
		c = mix(base_v, base_c, smoothstep(0.20, 0.78, m1 * 0.72 + m2 * 0.28));
		c *= 0.96 + 0.06 * fib;
		// Leve mancha de humidade/idade perto do canto amassado (+tx, +ty).
		float d_mancha = length(mv - vec2(0.46, 0.52)) + (m2 - 0.5) * 0.14;
		float m_um = 1.0 - smoothstep(0.20, 0.42, d_mancha);
		c = mix(c, srgb(vec3(0.75, 0.60, 0.39)), m_um * 0.36);
		// Sombra interna profunda ao redor da borda sob o aro da caixa.
		c *= mix(1.0, 0.66, smoothstep(0.82, 1.00, r));

		vec3 tinta_esc = srgb(vec3(0.16, 0.12, 0.09));
		vec3 anil_esc = srgb(vec3(0.09, 0.19, 0.34));
		vec3 anil_clr = srgb(vec3(0.18, 0.33, 0.52));
		vec3 verm_n = srgb(vec3(0.79, 0.12, 0.09));
		vec3 ouro_n = srgb(vec3(0.88, 0.62, 0.20));

		// --- 1. Aneis concentricos e graduacao fina de 72 tracos (a cada 5 graus) ---
		float an_ext = 1.0 - smoothstep(0.004, 0.014, abs(r - 0.945));
		float an_mid = 1.0 - smoothstep(0.004, 0.012, abs(r - 0.855));
		float an_int = 1.0 - smoothstep(0.003, 0.010, abs(r - 0.825));
		c = mix(c, tinta_esc, max(an_ext * 0.78, max(an_mid * 0.65, an_int * 0.45)));

		float ang = atan(mv.x, mv.y); // 0 = +N (cima), +PI/2 = +L (direita)
		float ang_n = fract(ang / 6.2831853 + 1.0);
		if (r > 0.79 && r < 0.95) {
			// 72 tracos finos (5 graus).
			float s72 = abs(fract(ang_n * 72.0 + 0.5) - 0.5) / 72.0 * 6.2831853 * r;
			float t72 = (1.0 - smoothstep(0.003, 0.0085, s72)) * step(0.875, r) * step(r, 0.942);
			// 16 tracos medios (22.5 graus).
			float s16 = abs(fract(ang_n * 16.0 + 0.5) - 0.5) / 16.0 * 6.2831853 * r;
			float t16 = (1.0 - smoothstep(0.005, 0.012, s16)) * step(0.840, r) * step(r, 0.945);
			// 8 marcas principais (45 graus).
			float s8 = abs(fract(ang_n * 8.0 + 0.5) - 0.5) / 8.0 * 6.2831853 * r;
			float t8 = (1.0 - smoothstep(0.009, 0.018, s8)) * step(0.812, r) * step(r, 0.945);
			float tracos = clamp(max(t72 * 0.58, max(t16 * 0.78, t8 * 0.92)), 0.0, 1.0);
			bool no_norte = abs(ang) < 0.14;
			c = mix(c, no_norte ? verm_n : tinta_esc, tracos);
		}

		// --- 2. Rosa dos ventos de 8 pontas bicolores com arestas retas (fiel a `hand_compass.gd`) ---
		if (r < 0.59) {
			float an_rosa = 1.0 - smoothstep(0.004, 0.012, abs(r - 0.22));
			c = mix(c, tinta_esc, an_rosa * 0.35);

			float set4 = mod(ang + 0.785398, 1.570796) - 0.785398;
			vec2 pr4 = vec2(r * sin(set4), r * cos(set4));
			float d_p4 = dot(vec2(abs(pr4.x), pr4.y - 0.56), vec2(0.957, 0.289));
			float m_p4 = 1.0 - smoothstep(-0.006, 0.008, d_p4);

			float set8 = mod(ang, 1.570796) - 0.785398;
			vec2 pr8 = vec2(r * sin(set8), r * cos(set8));
			float d_p8 = dot(vec2(abs(pr8.x), pr8.y - 0.40), vec2(0.955, 0.297));
			float m_p8 = (1.0 - smoothstep(-0.006, 0.008, d_p8)) * (1.0 - m_p4);

			bool e_norte = abs(ang) < 0.38;
			bool lado_esq = set4 < 0.0;
			vec3 c_p4 = e_norte ? (lado_esq ? verm_n : ouro_n) : (lado_esq ? anil_esc : anil_clr);
			vec3 c_p8 = (set8 < 0.0) ? anil_esc : srgb(vec3(0.84, 0.74, 0.52));

			c = mix(c, c_p8, m_p8 * 0.94);
			c = mix(c, c_p4, m_p4 * 0.97);
			float b_p8 = (1.0 - smoothstep(0.003, 0.011, abs(d_p8))) * (1.0 - m_p4);
			float b_p4 = 1.0 - smoothstep(0.003, 0.011, abs(d_p4));
			c = mix(c, tinta_esc, max(b_p4 * 0.78, b_p8 * 0.55));
		}

		// --- 3. Letras cardeais N, S, L, O (N grande vermelho, S/L/O anil) ---
		float dn = sd_letra_N(mv - vec2(0.0, 0.695), 0.068, 0.090);
		float ds = sd_letra_S(mv - vec2(0.0, -0.695), 0.052, 0.072);
		float dl = sd_letra_L(mv - vec2(0.695, 0.0), 0.048, 0.072);
		float do_l = sd_letra_O(mv - vec2(-0.695, 0.0), 0.056, 0.074);

		float mn = 1.0 - smoothstep(0.014, 0.024, dn);
		float ms = 1.0 - smoothstep(0.012, 0.021, ds);
		float ml = 1.0 - smoothstep(0.012, 0.021, dl);
		float mo = 1.0 - smoothstep(0.012, 0.021, do_l);

		// Halo claro sutil em volta das letras para leitura nitida (como outline em hand_compass.gd).
		float halo_l = 1.0 - smoothstep(0.022, 0.040, min(min(dn, ds), min(dl, do_l)));
		c = mix(c, base_c, halo_l * 0.35);
		c = mix(c, anil_esc, clamp(max(ms, max(ml, mo)), 0.0, 1.0) * 0.96);
		c = mix(c, verm_n, mn * 0.98);

		// --- 4. Sombra suave projetada pela agulha e pelo pino sobre o mostrador ---
		vec2 sh_off = vec2(0.045, 0.035);
		float d_sh_ag = min(
			sd_seg(mv - sh_off, vec2(0.0, 0.0), vec2(0.72, 0.36)),
			sd_seg(mv - sh_off, vec2(0.0, 0.0), vec2(-0.62, -0.32))
		);
		float d_sh_piv = length(mv - sh_off * 0.7);
		float d_sh_pino = sd_seg(mv, vec2(0.32, 0.21), vec2(0.48, 0.32));
		float sh_ag = (1.0 - smoothstep(0.055, 0.145, d_sh_ag)) * 0.28;
		float sh_piv = (1.0 - smoothstep(0.09, 0.19, d_sh_piv)) * 0.30;
		float sh_pin = (1.0 - smoothstep(0.035, 0.105, d_sh_pino)) * 0.38;
		c *= (1.0 - clamp(max(sh_ag, max(sh_piv, sh_pin)), 0.0, 0.48));

		bump = m1 * 0.55 + m2 * 0.30 + fib * 0.15;
		bump_forca = 0.012;
		rough = 0.80;
	} else if (id == 5) {
		// Tinta / pigmento fosco com leve relevo de pincelada.
		float pin = fbm2(v_uv * 16.0 + vec2(sd * 2.1, 1.3));
		c *= mix(vec3(0.88, 0.86, 0.85), vec3(1.10, 1.08, 1.06), pin);
		bump = pin;
		bump_forca = 0.032;
		rough = 0.94;
	} else {
		// Ferro escurecido forjado.
		float ox = fbm3(p_local * 20.0 + vec3(sd * 1.7));
		float mart = fbm2(mp * 32.0 + vec2(sd * 2.3, 1.1));
		c *= mix(vec3(0.80, 0.80, 0.84), vec3(1.15, 1.15, 1.19), mart * 0.45 + ox * 0.55);
		bump = ox;
		bump_forca = 0.025;
		rough = mix(0.44, 0.32, ox);
	}

	c *= mix(0.32, 1.0, clamp(v_ao, 0.0, 1.0));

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

	// Iluminacao coerente com `dad_workshop/whitewash.gdshader`.
	float d = max(4.6 + p_sala.x, 0.0);
	vec2 uv_j = vec2(p_sala.z + 0.23 * d, p_sala.y + 0.506 * d);
	float b = 0.023 + 0.016 * d;
	float janela = (1.0 - smoothstep(1.0 - b, 1.0 + b, abs(uv_j.x - 0.57))) * (1.0 - smoothstep(0.85 - b, 0.85 + b, abs(uv_j.y - 1.855)));
	janela *= smoothstep(0.044 - b, 0.044 + b, abs(uv_j.x - 0.57)) * smoothstep(0.026 - b, 0.026 + b, abs(uv_j.y - 2.27));
	janela *= smoothstep(0.02, 0.4, d) * smoothstep(-0.05, 0.37, dot(n_obj, vec3(-1.0, 0.51, 0.23)));

	vec3 tom_fria = mix(vec3(0.98, 0.95, 1.0), vec3(0.82, 0.89, 1.0), fria);
	ALBEDO = c * tom_fria;
	EMISSION = c * mix(vec3(0.146, 0.095, 0.07), vec3(0.105, 0.132, 0.195), fria);
	EMISSION += janela * mix(c * vec3(1.11, 0.82, 0.434) + vec3(0.13, 0.068, 0.024), c * vec3(0.51, 0.68, 0.94) + vec3(0.048, 0.067, 0.095), fria);
	ROUGHNESS = rough;
	METALLIC = 0.0;
	SPECULAR = 0.0;
}

void light() {
	DIFFUSE_LIGHT += luz_toon(NORMAL, LIGHT, VIEW, ATTENUATION, LIGHT_COLOR, 0.11) * 0.635;
	if (ROUGHNESS < 0.86) {
		vec3 H = normalize(LIGHT + VIEW);
		float ndh = max(dot(NORMAL, H), 0.0);
		float k_s = smoothstep(0.86, 0.14, ROUGHNESS);
		float exp_s = mix(12.0, 68.0, k_s);
		float s = pow(ndh, exp_s);
		float toon_s = mix(s, smoothstep(0.18, 0.52, s), 0.44);
		vec3 cor_s = mix(vec3(0.95, 0.97, 1.0), ALBEDO * 1.48 + vec3(0.28), smoothstep(0.55, 0.18, ROUGHNESS));
		SPECULAR_LIGHT += cor_s * LIGHT_COLOR * ATTENUATION * toon_s * k_s * 0.55;
		// Rim metalico estilizado apenas nos metais bem polidos (aco e latao).
		if (ROUGHNESS < 0.38) {
			float rim = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 3.0);
			float k_r = smoothstep(0.38, 0.14, ROUGHNESS);
			float ndl_r = smoothstep(-0.2, 0.5, dot(NORMAL, LIGHT));
			SPECULAR_LIGHT += (ALBEDO * 0.85 + vec3(0.35)) * LIGHT_COLOR * ATTENUATION * rim * k_r * ndl_r * 0.32;
		}
	}
}
