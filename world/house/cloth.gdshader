shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

const float TAU_C = 6.2831853;

float hash21(vec2 p) {
	vec3 p3 = fract(p.xyx * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm2(vec2 p) {
	float v = 0.0;
	float amp = 0.52;
	for (int i = 0; i < 3; i++) {
		v += amp * vnoise(p);
		p = p * 2.07 + vec2(17.3, 9.1);
		amp *= 0.48;
	}
	return v;
}

vec3 aplicar_relevo(vec3 n_in, vec3 v_pos, float altura, float forca) {
	vec3 dpdx = dFdx(v_pos);
	vec3 dpdy = dFdy(v_pos);
	float dhdx = dFdx(altura);
	float dhdy = dFdy(altura);
	vec3 r1 = cross(dpdy, n_in);
	vec3 r2 = cross(n_in, dpdx);
	float det = dot(dpdx, r1);
	if (abs(det) > 1e-8) {
		vec3 grad = sign(det) * (dhdx * r1 + dhdy * r2);
		vec3 res = abs(det) * n_in - forca * grad;
		float len2 = dot(res, res);
		if (len2 > 1e-10) {
			return res * inversesqrt(len2);
		}
	}
	return n_in;
}

void fragment() {
	vec3 base = COLOR.rgb;
	float mat_id = COLOR.a;
	float cavidade = clamp(UV2.x, 0.14, 1.0);
	float detalhe = clamp(UV2.y, 0.0, 1.0);

	float px_uv = max(length(dFdx(UV)), length(dFdy(UV)));
	float nitidez = clamp(1.0 - px_uv * 95.0, 0.0, 1.0);

	vec3 cor = base;
	float altura = 0.0;
	float forca_relevo = 0.0;
	float rugosidade = 0.90;
	float metalico = 0.0;
	float especular = 0.18;
	float veludo = 0.0;
	float matiz_veludo = 0.5;

	if (mat_id < 0.15) {
		// Tecido grosso de la/sarja pintado a mao seguindo a UV da peca.
		float pincel_largo = fbm2(UV * vec2(4.2, 5.8));
		float pincel_traco = fbm2(UV * vec2(14.0, 32.0));
		float sarja = 0.5 + 0.5 * sin((UV.x * 165.0 + UV.y * 165.0) * TAU_C);
		float urdume = 0.5 + 0.5 * sin(UV.x * 185.0 * TAU_C);
		float trama = 0.5 + 0.5 * sin(UV.y * 185.0 * TAU_C);
		float tecido = mix(0.5, sarja * 0.65 + (urdume * trama) * 0.35, nitidez);

		float variacao = mix(0.89, 1.12, pincel_largo) * mix(0.95, 1.05, pincel_traco);
		cor = base * variacao;
		cor *= mix(0.92, 1.07, tecido);

		// Desgaste suave nas cristas das dobras, bordas e bainha.
		vec3 fio_claro = base * 1.20 + vec3(0.014, 0.013, 0.011);
		cor = mix(cor, fio_claro, detalhe * 0.28 * (0.6 + 0.4 * pincel_traco));

		altura = tecido * 0.55 + pincel_traco * 0.45;
		forca_relevo = 0.0028 * nitidez;
		rugosidade = mix(0.94, 0.86, detalhe * 0.5 + pincel_largo * 0.3);
		especular = 0.15;
		veludo = 0.25;
		matiz_veludo = 0.58;
	} else if (mat_id < 0.35) {
		// Palha entrancada em espiral continua (UV = r * (cos, sin), zero costura).
		float r = length(UV);
		float ang = (r > 1e-4) ? atan(UV.y, UV.x) : 0.0;
		float centro_fade = smoothstep(0.005, 0.022, r);
		float passo = 0.0125;

		float irregular = (fbm2(UV * 17.0) - 0.5) * 0.0018;
		float rw = r + irregular;
		float fase_espiral = (rw / passo) * TAU_C + ang;

		float arco_tranca = 0.5 + 0.5 * cos(fase_espiral);
		float sulco = smoothstep(0.04, 0.42, arco_tranca);

		float metade = smoothstep(-0.22, 0.22, sin(fase_espiral));
		float w_in = 1.0 - smoothstep(0.08, 0.14, r);
		float w_out = smoothstep(0.19, 0.26, r);
		float w_mid = clamp(1.0 - w_in - w_out, 0.0, 1.0);

		float p_in = mix(
			0.5 + 0.5 * sin(24.0 * ang + (rw / passo) * 8.0),
			0.5 + 0.5 * sin(24.0 * ang - (rw / passo) * 8.0),
			metade
		);
		float p_mid = mix(
			0.5 + 0.5 * sin(48.0 * ang + (rw / passo) * 8.0),
			0.5 + 0.5 * sin(48.0 * ang - (rw / passo) * 8.0),
			metade
		);
		float p_out = mix(
			0.5 + 0.5 * sin(78.0 * ang + (rw / passo) * 8.0),
			0.5 + 0.5 * sin(78.0 * ang - (rw / passo) * 8.0),
			metade
		);
		float tranca = p_in * w_in + p_mid * w_mid + p_out * w_out;
		tranca = mix(0.5, tranca, centro_fade * nitidez);

		float fibra_fina = 0.5 + 0.5 * sin(fase_espiral * 3.0 + fbm2(UV * 42.0) * 3.0);
		float pincel = fbm2(UV * 11.5);
		float anel_tom = 0.5 + 0.5 * sin(rw * 86.0 + pincel * 2.5);

		vec3 palha_clara = base * vec3(1.10, 1.07, 0.96);
		vec3 palha_quente = base * vec3(0.92, 0.86, 0.76);
		cor = mix(palha_quente, palha_clara, 0.45 * anel_tom + 0.55 * pincel);
		cor *= mix(0.58, 1.08, mix(0.82, sulco, centro_fade));
		cor *= mix(0.88, 1.12, tranca);
		cor *= mix(0.96, 1.04, fibra_fina * nitidez);

		// Ponta da aba gasta e levemente desfiada pelo sol e pelo uso.
		float fiapo = fbm2(UV * 36.0);
		float desgaste_ponta = detalhe * (0.60 + 0.40 * fiapo);
		vec3 palha_gasta = base * vec3(0.74, 0.68, 0.56);
		cor = mix(cor, palha_gasta, desgaste_ponta * 0.68);

		altura = mix(0.5, sulco * 0.65 + tranca * 0.35, centro_fade);
		forca_relevo = 0.0054 * nitidez;
		rugosidade = mix(0.82, 0.95, desgaste_ponta);
		especular = 0.24;
		veludo = 0.10;
		matiz_veludo = 0.65;
	} else if (mat_id < 0.65) {
		// Fita de tecido ou linha de costura pontilhada (detalhe > 0.5 = costura).
		float pincel = fbm2(UV * vec2(12.0, 22.0));
		if (detalhe > 0.5) {
			float ciclo = fract(UV.x * 120.0);
			float ponto = smoothstep(0.16, 0.30, ciclo) * (1.0 - smoothstep(0.68, 0.82, ciclo));
			float centro_v = 1.0 - smoothstep(0.24, 0.50, abs(UV.y - 0.5));
			float linha = ponto * centro_v;
			cor = mix(base * 0.52, base * 1.10, linha);
			altura = linha * 0.85;
			forca_relevo = 0.0038 * nitidez;
			rugosidade = 0.88;
			especular = 0.16;
			veludo = 0.10;
		} else {
			float canelado = 0.5 + 0.5 * sin(UV.x * 460.0);
			cor = base * mix(0.89, 1.10, pincel) * mix(0.94, 1.05, mix(0.5, canelado, nitidez));
			altura = canelado * 0.4 + pincel * 0.6;
			forca_relevo = 0.0020 * nitidez;
			rugosidade = 0.82;
			especular = 0.22;
			veludo = 0.16;
			matiz_veludo = 0.45;
		}
	} else {
		// Botoes de latao/bronze gasto.
		float patina = fbm2(UV * 16.0);
		float riscos = fbm2(UV * 42.0);
		cor = base * mix(0.76, 1.14, patina) * mix(0.94, 1.06, detalhe);
		altura = patina * 0.6 + riscos * 0.4;
		forca_relevo = 0.002 * nitidez;
		rugosidade = mix(0.58, 0.30, detalhe * 0.6 + patina * 0.4);
		metalico = 0.56;
		especular = 0.52;
		veludo = 0.0;
	}

	// Escurecimento pintado nas dobras profundas e interior das mangas/gola.
	cor *= mix(0.68, 1.0, cavidade);

	if (forca_relevo > 0.0) {
		NORMAL = aplicar_relevo(NORMAL, VERTEX, altura, forca_relevo);
	}

	ALBEDO = cor;
	ROUGHNESS = rugosidade;
	METALLIC = metalico;
	SPECULAR = especular;
	RIM = veludo;
	RIM_TINT = matiz_veludo;
	AO = mix(0.38, 1.0, cavidade);
	AO_LIGHT_AFFECT = 0.46;
}
