shader_type spatial;
render_mode specular_disabled;
#include "res://world/village/pigment.gdshaderinc"

void vertex() {
	p = VERTEX;
	n = NORMAL;
}

void fragment() {
	vec3 cima = normalize(n);
	vec3 suco = aquarela(p);
	float dist = length(VERTEX);
	float perto = 1.0 - smoothstep(4.5, 22.0, dist);
	float medio = 1.0 - smoothstep(10.0, 42.0, dist);

	// Rotacoes fixas em XZ quebram repeticao e evitam zona morta diagonal de 45 graus.
	vec3 p_rot1 = vec3(p.x * 0.8 - p.z * 0.6, p.y, p.x * 0.6 + p.z * 0.8);
	vec3 p_rot2 = vec3(p.x * 0.8829 + p.z * 0.4695, p.y, -p.x * 0.4695 + p.z * 0.8829);

	// Normais ajustadas: erva transita para lateral antes de esticar na ladeira; rocha lateralizada.
	vec3 n_erva = normalize(vec3(cima.x * 1.12, cima.y, cima.z * 1.12));
	vec3 n_erva_r1 = vec3(n_erva.x * 0.8 - n_erva.z * 0.6, n_erva.y, n_erva.x * 0.6 + n_erva.z * 0.8);
	vec3 cima_r2 = normalize(vec3(cima.x * 0.8829 + cima.z * 0.4695, cima.y, -cima.x * 0.4695 + cima.z * 0.8829));

	vec3 n_rocha = normalize(vec3(cima.x, cima.y * 0.44, cima.z));
	vec3 n_rocha_r1 = vec3(n_rocha.x * 0.8 - n_rocha.z * 0.6, n_rocha.y, n_rocha.x * 0.6 + n_rocha.z * 0.8);

	// 6 leituras pintar (limite maximo) + 1 aquarela, sem ruido em ciclos.
	vec4 areia = pintar(p, cima, 7.0, 3.05);
	vec4 grama_m = pintar(p, n_erva, 9.0, 2.75);
	vec4 grama_p = pintar(p_rot1 + vec3(3.7, 0.0, -2.3), n_erva_r1, 9.0, 0.78);
	vec4 solo_p = pintar(p_rot2 + vec3(-1.9, 0.4, 4.1), cima_r2, 1.0, 1.05);
	vec4 rocha_m = pintar(p, n_rocha, 8.0, 2.75);
	vec4 rocha_f = pintar(p_rot1 + vec3(-4.3, 1.7, 2.9), n_rocha_r1, 11.0, 2.25);

	// Praia e areia (preserva o aspecto original da prainha em 6-longe.jpg).
	float praia = smoothstep(0.87, 2.1, p.y + 0.41 * suco.g + 0.92 * (grama_m.a - 0.5));
	float seco = smoothstep(0.01, 0.56, p.y + 0.07 * suco.b + 0.37 * (areia.a - 0.5));
	vec3 tom_areia = mix(vec3(0.216, 0.171, 0.118), vec3(0.632, 0.503, 0.293), seco);
	vec3 micro_pedra = clamp(solo_p.rgb / 0.352, vec3(0.42), vec3(1.62));
	vec3 tex_areia = clamp(areia.rgb / 0.353, vec3(0.42), vec3(1.52)) * mix(vec3(1.0), micro_pedra, 0.22 * perto);
	tom_areia *= tex_areia * (0.96 + 0.075 * suco.r);

	// Erva rasteira pintada em duas escalas (mantem a paleta de longe, nitida a 2 m).
	vec3 verde_base = mix(vec3(0.132, 0.226, 0.042), vec3(0.432, 0.506, 0.092), smoothstep(-1.3, 1.5, suco.g));
	vec3 tex_gm = clamp(grama_m.rgb / 0.351, vec3(0.44), vec3(1.64));
	vec3 tex_gp = clamp(grama_p.rgb / 0.351, vec3(0.32), vec3(1.86));
	vec3 tex_erva = mix(tex_gm, tex_gm * mix(vec3(1.0), tex_gp, 0.88), 0.50 + 0.50 * perto);
	vec3 erva = verde_base * mix(vec3(1.0), tex_erva, 0.72 + 0.22 * perto);
	erva *= 1.0 + (grama_p.a - 0.5) * 0.34 * perto;

	// Manchas de erva seca de tamanhos diferentes (grandes ao sol + pequenos tufos secos).
	float seca_g = smoothstep(0.45, 0.72, suco.r * 0.42 + suco.g * 0.22 + grama_m.a * 0.46 + (grama_p.a - 0.5) * 0.36);
	float seca_p = smoothstep(0.58, 0.76, grama_p.a * 0.62 + solo_p.a * 0.34 + suco.r * 0.14) * smoothstep(-0.9, 0.5, suco.g + 0.35);
	float w_seca = clamp(max(seca_g * 0.85, seca_p * 0.80), 0.0, 0.90) * (0.24 + 0.76 * medio);
	vec3 cor_seca = mix(vec3(0.34, 0.255, 0.072), vec3(0.49, 0.38, 0.108), smoothstep(0.20, 0.84, 0.62 * grama_p.a + 0.38 * solo_p.a));
	cor_seca *= mix(vec3(1.0), tex_gp, 0.82 * perto + 0.20);

	// Manchas de terra de tamanhos diferentes (clareiras medias + falhas pequenas entre tufos, sem ondinhas).
	float terra_g = smoothstep(0.56, 0.74, suco.b * 0.38 - suco.g * 0.22 + (1.0 - grama_m.a) * 0.46 + (solo_p.a - 0.5) * 0.38 - (grama_p.a - 0.5) * 0.36);
	float terra_p = smoothstep(0.60, 0.75, (1.0 - grama_p.a) * 0.68 + solo_p.a * 0.34 + suco.b * 0.10 - suco.g * 0.08) * perto;
	float terra_borda = smoothstep(0.70, 0.61, cima.y) * smoothstep(0.52, 0.76, solo_p.a * 0.55 + (1.0 - grama_p.a) * 0.65) * 0.65;
	float w_terra = clamp(max(max(terra_g * 0.88, terra_p * 0.78), terra_borda), 0.0, 0.92) * (0.14 + 0.86 * medio);
	vec3 tex_terra = clamp(rocha_m.rgb / 0.352, vec3(0.54), vec3(1.46)) * mix(vec3(1.0), micro_pedra, 0.80 * perto);
	vec3 cor_terra = mix(vec3(0.148, 0.106, 0.052), vec3(0.268, 0.198, 0.098), smoothstep(0.20, 0.82, solo_p.a + 0.18 * suco.r)) * tex_terra;

	vec3 campo = mix(erva, cor_seca, w_seca);
	campo = mix(campo, cor_terra, w_terra);

	// Rocha costeira harmonizada com as pedras 3D da ilha (blocos e fendas definidas).
	vec4 rocha_mix = mix(rocha_m, rocha_f, 0.48);
	vec3 mancha_rocha = clamp(rocha_mix.rgb / 0.352, vec3(0.36), vec3(1.64));
	mancha_rocha *= mix(vec3(1.0), micro_pedra, 0.42 * perto);

	float h_pedra_base = rocha_f.a * 0.64 + rocha_m.a * 0.36;
	float fenda_bloco = 1.0 - smoothstep(0.16, 0.35, h_pedra_base + (solo_p.a - 0.5) * 0.18);
	float veio = fract(p.y * 0.58 + 0.15 * p.x - 0.12 * p.z + 0.24 * suco.b + 0.34 * rocha_m.a);
	float quebra_est = smoothstep(-0.25, 0.52, rocha_f.a - 0.28 + suco.r * 0.24);
	float fenda_est = (1.0 - smoothstep(0.0, 0.11, abs(veio - 0.14))) * quebra_est;
	float degrau_est = smoothstep(0.75, 0.96, veio) * quebra_est;
	float fenda = clamp(max(fenda_bloco, fenda_est * 0.88), 0.0, 1.0);

	vec3 cor_pedra = mix(vec3(0.195, 0.198, 0.164), vec3(0.292, 0.268, 0.205), smoothstep(-1.1, 1.1, suco.r + 0.35 * suco.b));
	vec3 parede = cor_pedra * mancha_rocha * (1.0 + 0.11 * suco.b + 0.17 * degrau_est);
	parede *= mix(1.0, 0.32, fenda * (0.52 + 0.48 * perto));
	parede *= mix(vec3(0.45, 0.52, 0.54), vec3(1.0), smoothstep(0.0, 0.85, p.y + 0.22 * rocha_m.a));

	// Recorte cirurgico entre rocha e erva (sem nevoa); erva entra pelas fendas organicas.
	float fenda_erva = clamp(fenda_bloco * 0.92 + fenda_est * 0.32, 0.0, 1.0);
	float saliencia = (rocha_m.a * 0.50 + rocha_f.a * 0.50) - 0.5;
	float recorte_fino = (grama_p.a - 0.5) * 0.095 * perto + (solo_p.a - 0.5) * 0.055 * perto;
	float limiar = cima.y + fenda_erva * 0.24 - saliencia * 0.14 + recorte_fino + suco.g * 0.025;
	float plano = smoothstep(0.595, 0.635, limiar);

	// Fio de raiz/solo escuro no corte entre erva e pedra, e tom musgoso na erva dentro das fendas.
	float borda_corte = 4.0 * plano * (1.0 - plano);
	float em_fenda = smoothstep(0.68, 0.48, cima.y) * plano;
	vec3 campo_ajustado = mix(campo, campo * vec3(0.74, 0.85, 0.66), em_fenda * 0.58);
	campo_ajustado = mix(campo_ajustado, cor_terra * 0.68, borda_corte * 0.58 * perto);

	vec3 solo = mix(tom_areia, campo_ajustado, praia);
	ALBEDO = velar(mix(parede, solo, plano));

	// Relevo fino da erva rasteira, da terra e das fendas da rocha, atenuado de longe.
	float h_terra = solo_p.a * 0.65 + rocha_m.a * 0.35;
	float h_erva = mix(grama_m.a * 0.38 + grama_p.a * 0.62, h_terra - 0.14, w_terra);
	float h_solo = mix(areia.a * 0.75 + solo_p.a * 0.25, h_erva, praia);
	float h_rocha = h_pedra_base * 0.72 + solo_p.a * 0.28 - fenda * 0.58 + degrau_est * 0.20;
	float h = mix(h_rocha, h_solo + 0.14, plano);
	float ganho = mix(0.032, 0.018, plano) * (1.0 - smoothstep(5.0, 25.0, dist));
	NORMAL = relevo(VERTEX, NORMAL, h, ganho);

	// AO nas fendas e no recorte de erva/rocha, mantendo o gramado aberto limpo de longe.
	float ao_fenda = mix(1.0, 0.60, fenda * (1.0 - plano * 0.65));
	float ao_corte = 1.0 - 0.22 * borda_corte;
	AO = mix(1.0, clamp(ao_fenda * ao_corte, 0.54, 1.0), 0.28 + 0.72 * perto);
	AO_LIGHT_AFFECT = 0.48;
	ROUGHNESS = 0.88;
}

void light() {
	DIFFUSE_LIGHT += luz_porto(NORMAL, LIGHT, VIEW, ATTENUATION, LIGHT_COLOR, LIGHT_IS_DIRECTIONAL, 0.0);
}
