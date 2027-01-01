shader_type spatial;
render_mode cull_back;
#include "res://art/shaders/toon.gdshaderinc"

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

void vertex() {
	p = VERTEX;
	n = NORMAL;
	v_uv = UV;
	v_mat = UV2;
}

void fragment() {
	vec3 n_obj = normalize(n);
	vec3 an = abs(n_obj);
	vec2 mp = (an.y > an.x && an.y > an.z) ? p.xz : ((an.x > an.z) ? p.zy : p.xy);

	int id = int(floor(v_mat.x + 0.5));
	float sd = v_mat.y;
	float v_ao = COLOR.a;

	vec3 c = COLOR.rgb;
	float bump = 0.5;
	float bump_forca = 0.0;
	float rough = 0.92;

	if (id == 1) {
		// Madeira pintada gasta da porta e batente: veios longitudinais, nós e desgaste perto do chão.
		vec2 guv = v_uv;
		float tom_peca = h2(vec2(sd, 3.7));
		float warp = fbm2(vec2(guv.x * 1.55 + sd * 2.3, guv.y * 5.8 + sd * 1.1));
		float onda = sin(guv.y * 36.0 + warp * 9.5 + sd * 5.0);
		float veio = 0.5 + 0.5 * sin(guv.y * 30.0 + warp * 10.5 + onda * 0.8 + sd * 3.1);
		float fibra = fbm2(vec2(guv.x * 6.0 + sd * 1.7, guv.y * 50.0 + warp * 3.2));
		vec2 no_cel = vec2(guv.x * 1.4 + sd * 0.7, guv.y * 6.2 + sd * 1.3);
		vec2 no_f = fract(no_cel) - 0.5;
		float tem_no = step(0.84, h2(floor(no_cel)));
		float no = (1.0 - smoothstep(0.05, 0.26, length(no_f * vec2(1.0, 1.5)))) * tem_no;
		float gr = clamp(veio * 0.56 + fibra * 0.44 - no * 0.46, 0.0, 1.0);
		c *= mix(vec3(0.83, 0.79, 0.77), vec3(1.13, 1.10, 1.07), gr);
		c *= mix(vec3(0.94, 0.92, 0.92), vec3(1.06, 1.05, 1.03), tom_peca);
		// Leve desgaste/umidade junto à base da porta e ao redor da fechadura.
		float base_um = 1.0 - smoothstep(0.0, 0.42, p.y);
		c *= mix(1.0, 0.84, base_um * smoothstep(0.25, 0.78, warp));
		bump = gr;
		bump_forca = 0.085;
		rough = 0.82;
	} else if (id == 3) {
		// Ferro forjado martelado (faixas, fechadura, olhais, barra do ferrolho).
		float mart = voronoi2(mp * 42.0 + vec2(sd * 2.7, sd * 1.3));
		float ox = fbm3(p * 14.0 + vec3(sd * 1.7));
		float crista = smoothstep(0.16, 0.68, mart);
		c *= mix(vec3(0.82, 0.82, 0.86), vec3(1.17, 1.17, 1.21), crista * 0.55 + ox * 0.45);
		bump = ox * 0.72 + smoothstep(0.18, 0.74, mart) * 0.28;
		bump_forca = 0.055;
		rough = mix(0.44, 0.28, crista);
	} else if (id == 4) {
		// Latão / ouro gasto (chave, bocal da fechadura, argola puxadora, rebites).
		float fin = voronoi2(mp * 52.0 + vec2(sd * 3.1, sd * 2.1));
		float pat = fbm3(p * 18.0 + vec3(sd * 2.3));
		float m = fin * 0.38 + pat * 0.62;
		c *= mix(vec3(0.86, 0.79, 0.70), vec3(1.16, 1.12, 1.04), m);
		bump = pat * 0.75 + fin * 0.25;
		bump_forca = 0.04;
		rough = 0.27;
	} else {
		float gr = fbm3(p * 10.0 + vec3(sd));
		c *= 0.90 + 0.20 * gr;
		bump = gr;
		bump_forca = 0.04;
		rough = 0.95;
	}

	c *= mix(0.42, 1.0, clamp(v_ao, 0.0, 1.0));

	if (bump_forca > 0.001) {
		vec3 dpdx = dFdx(VERTEX);
		vec3 dpdy = dFdy(VERTEX);
		vec3 r1 = cross(dpdy, NORMAL);
		vec3 r2 = cross(NORMAL, dpdx);
		float det = dot(dpdx, r1);
		if (abs(det) > 1e-6) {
			vec2 db = clamp(vec2(dFdx(bump), dFdy(bump)), vec2(-0.20), vec2(0.20));
			vec3 surfgrad = sign(det) * (db.x * r1 + db.y * r2);
			NORMAL = normalize(abs(det) * NORMAL - surfgrad * bump_forca);
		}
	}

	ALBEDO = c;
	ROUGHNESS = rough;
	METALLIC = 0.0;
	SPECULAR = 0.0;
}

void light() {
	DIFFUSE_LIGHT += luz_toon(NORMAL, LIGHT, VIEW, ATTENUATION, LIGHT_COLOR, .13);
	if (ROUGHNESS < 0.88) {
		vec3 H = normalize(LIGHT + VIEW);
		float ndh = max(dot(NORMAL, H), 0.0);
		float k_s = smoothstep(0.88, 0.24, ROUGHNESS);
		float exp_s = mix(12.0, 48.0, k_s);
		float s = pow(ndh, exp_s);
		float toon_s = mix(s, smoothstep(0.22, 0.60, s), 0.40);
		vec3 cor_s = mix(vec3(0.95, 0.96, 1.0), ALBEDO * 1.40 + vec3(0.24), smoothstep(0.55, 0.24, ROUGHNESS));
		SPECULAR_LIGHT += cor_s * LIGHT_COLOR * ATTENUATION * toon_s * k_s * 0.40;
	}
}
