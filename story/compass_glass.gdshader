shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;

uniform float fria = 1.0;
uniform vec3 origem_sala = vec3(0.0);

varying vec3 p_local;
varying vec3 n_local;
varying vec2 v_uv;
varying vec2 v_mat;

float sd_seg(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-6), 0.0, 1.0);
	return length(pa - ba * h);
}

float h2(vec2 q) {
	vec3 r = fract(vec3(q.xyx) * 0.1031);
	r += dot(r, r.yzx + 33.33);
	return fract((r.x + r.y) * r.z);
}

float n2(vec2 q) {
	vec2 i = floor(q);
	vec2 f = fract(q);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(h2(i), h2(i + vec2(1.0, 0.0)), f.x),
		mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

void vertex() {
	p_local = VERTEX;
	n_local = NORMAL;
	v_uv = UV;
	v_mat = UV2;
}

void fragment() {
	int tipo = int(floor(v_mat.x + 0.5));
	float ndv = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float fres = pow(1.0 - ndv, 2.4);

	// Tonalidade cristalina levemente azul-esverdeada de vidro antigo sob a luz fria da oficina.
	vec3 cor_cristal = mix(vec3(0.76, 0.90, 0.95), vec3(0.66, 0.84, 0.96), fria);
	vec3 cor_borda = mix(vec3(0.68, 0.92, 0.90), vec3(0.74, 0.94, 0.98), fria);
	vec3 cor_brilho = vec3(0.95, 0.98, 1.0);

	vec3 c = cor_cristal;
	vec3 em = vec3(0.0);
	float alpha = 0.12;
	float rough = 0.08;

	if (tipo == 0) {
		// === LENTE CONVEXA RACHADA DA BUSSOLA ===
		// v_uv.x = x / R (+1 = Norte/cima), v_uv.y = z / R (+1 = Leste/direita).
		vec2 mv = vec2(v_uv.y, v_uv.x);
		float r = length(mv);

		// Pequeno desvio organico sutil para as fraturas nao parecerem a regua.
		vec2 j_r = vec2(n2(mv * 16.0 + vec2(1.7, 3.1)) - 0.5, n2(mv * 16.0 + vec2(6.3, 2.4)) - 0.5) * 0.016;
		vec2 mj = mv + j_r;

		// 6 rachas finas ramificadas partindo da borda quebrada, desviando das letras N, S, L, O.
		float d1 = min(
			sd_seg(mj, vec2(0.28, 0.38), vec2(0.02, 0.16)),
			min(sd_seg(mj, vec2(0.02, 0.16), vec2(-0.42, 0.32)), sd_seg(mj, vec2(-0.42, 0.32), vec2(-0.92, 0.38)))
		);
		float d2 = min(
			sd_seg(mj, vec2(0.24, 0.24), vec2(-0.10, -0.08)),
			min(sd_seg(mj, vec2(-0.10, -0.08), vec2(-0.26, -0.46)), sd_seg(mj, vec2(-0.26, -0.46), vec2(-0.36, -0.94)))
		);
		float d3 = min(
			sd_seg(mj, vec2(0.02, 0.16), vec2(-0.20, 0.52)),
			sd_seg(mj, vec2(-0.20, 0.52), vec2(-0.34, 0.94))
		);
		float d4 = min(
			sd_seg(mj, vec2(-0.10, -0.08), vec2(-0.48, -0.18)),
			sd_seg(mj, vec2(-0.48, -0.18), vec2(-0.92, -0.34))
		);
		float d5 = min(
			sd_seg(mj, vec2(0.46, 0.18), vec2(0.36, -0.30)),
			sd_seg(mj, vec2(0.36, -0.30), vec2(0.50, -0.84))
		);
		float d6 = sd_seg(mj, vec2(0.28, 0.38), vec2(0.24, 0.94));

		float d_racha = min(min(d1, d2), min(min(d3, d4), min(d5, d6)));

		// Trinca fina e afiada de vidro real: fio cristalino brilhante + micro-linha refratada escura.
		float racha_luz = 1.0 - smoothstep(0.0022, 0.0082, d_racha);
		float racha_halo = (1.0 - smoothstep(0.006, 0.020, d_racha)) * 0.28;
		vec2 mj_off = mj - vec2(0.011, 0.008);
		float d_esc = min(
			min(sd_seg(mj_off, vec2(0.28, 0.38), vec2(0.02, 0.16)), sd_seg(mj_off, vec2(0.02, 0.16), vec2(-0.42, 0.32))),
			min(sd_seg(mj_off, vec2(0.24, 0.24), vec2(-0.10, -0.08)), sd_seg(mj_off, vec2(-0.10, -0.08), vec2(-0.26, -0.46)))
		);
		float racha_somb = (1.0 - smoothstep(0.0025, 0.010, d_esc)) * (1.0 - racha_luz);

		// Desvio sutil do reflexo entre cacos adjacentes (quebra o brilho da janela sobre a trinca!).
		float caco_shift = (mv.y > 0.16 - mv.x * 0.45 ? 0.060 : -0.045) + (mv.x < -0.10 ? 0.035 : 0.0);

		// Reflexo curvo nitido da janela da oficina em meia-lua no quadrante superior-esquerdo.
		vec2 mr = mv + vec2(caco_shift, -caco_shift * 0.6);
		float arco_r = abs(length(mr - vec2(0.18, -0.16)) - 0.70);
		float ang_ref = atan(mr.y + 0.16, mr.x - 0.18);
		float faixa_ang = smoothstep(1.78, 2.08, ang_ref) * (1.0 - smoothstep(2.76, 3.06, ang_ref));
		float ref_janela = (1.0 - smoothstep(0.045, 0.145, arco_r)) * faixa_ang * (1.0 - smoothstep(0.84, 0.96, r));
		float ref_nucl = (1.0 - smoothstep(0.015, 0.065, arco_r)) * faixa_ang * (1.0 - smoothstep(0.84, 0.96, r));

		// Segundo brilho suave menor no lado oposto (reflexo curvo secundario da lente).
		float ref_sec = (1.0 - smoothstep(0.06, 0.22, length(mr - vec2(0.40, -0.44)))) * 0.48;

		// Leve opacidade cristalina junto a borda do aro e na margem quebrada.
		float borda_aro = smoothstep(0.75, 1.00, r);
		float imp_prox = 1.0 - smoothstep(0.50, 0.68, length(mv - vec2(0.66, 0.66)));

		c = mix(cor_cristal, cor_brilho, clamp(fres * 0.65 + ref_janela * 0.90 + racha_luz * 0.85, 0.0, 1.0));
		c = mix(c, vec3(0.07, 0.13, 0.20), racha_somb * 0.80);

		em = cor_brilho * (ref_janela * 0.62 + ref_nucl * 0.32 + ref_sec * 0.26 + racha_luz * 0.48 + racha_halo * 0.14 + fres * 0.20 + imp_prox * 0.18);

		alpha = 0.055
			+ fres * 0.25
			+ borda_aro * 0.14
			+ ref_janela * 0.42
			+ ref_nucl * 0.16
			+ ref_sec * 0.15
			+ racha_halo * 0.16
			+ racha_somb * 0.36
			+ racha_luz * 0.68
			+ imp_prox * 0.14;
		alpha = clamp(alpha, 0.05, 0.90);
		rough = mix(0.05, 0.24, racha_luz);
	} else if (tipo == 1) {
		// === BORDA PARTIDA ESPESSA DA LENTE (brilho interno verde-agua cristalino!) ===
		c = mix(cor_borda, cor_brilho, 0.45 + 0.45 * fres);
		em = cor_borda * (0.48 + 0.36 * fres);
		alpha = clamp(0.78 + 0.16 * fres, 0.74, 0.94);
		rough = 0.10;
	} else if (tipo == 2) {
		// === FACES SUPERIORES DOS CACOS DE VIDRO NA LAJE ===
		float brilho_c = smoothstep(0.35, 0.85, n2(p_local.xz * 24.0 + vec2(v_mat.y * 3.1, 1.7)));
		c = mix(cor_cristal, cor_brilho, 0.38 + 0.45 * fres + 0.25 * brilho_c);
		em = cor_brilho * (0.18 + 0.34 * fres + 0.16 * brilho_c);
		alpha = clamp(0.24 + 0.38 * fres + 0.14 * brilho_c, 0.20, 0.72);
		rough = 0.06;
	} else {
		// === ARESTAS LAPIDADAS LATERAIS DOS CACOS NA LAJE ===
		c = mix(cor_borda, cor_brilho, 0.55 + 0.35 * fres);
		em = cor_borda * (0.56 + 0.32 * fres);
		alpha = clamp(0.80 + 0.14 * fres, 0.76, 0.95);
		rough = 0.08;
	}

	ALBEDO = c;
	EMISSION = em;
	ALPHA = alpha;
	ROUGHNESS = rough;
	METALLIC = 0.0;
	SPECULAR = 0.5;
}

void light() {
	vec3 H = normalize(LIGHT + VIEW);
	float ndh = max(dot(NORMAL, H), 0.0);
	float s_sharp = pow(ndh, mix(110.0, 28.0, ROUGHNESS));
	float s_broad = pow(ndh, 16.0) * 0.22;
	SPECULAR_LIGHT += vec3(0.95, 0.98, 1.0) * LIGHT_COLOR * ATTENUATION * (s_sharp * 1.35 + s_broad);
	float ndl = max(dot(NORMAL, LIGHT), 0.0);
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * ndl * 0.22;
}
