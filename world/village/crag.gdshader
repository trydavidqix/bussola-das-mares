shader_type spatial;
render_mode cull_back, specular_disabled;
#include "pigment.gdshaderinc"

varying vec3 v_cor;
varying float v_fenda;
varying float v_crista;
varying float v_estrato;
varying float v_h_loc;

void vertex() {
	p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	v_cor = COLOR.rgb;
	v_fenda = COLOR.a;
	v_crista = UV.x;
	v_estrato = UV.y;
	v_h_loc = clamp(UV2.x, 0.0, 1.0);
}

void fragment() {
	vec3 wn = normalize(n);
	float d = length(VERTEX);
	float perto = 1.0 - smoothstep(4.0, 22.0, d);
	float medio_d = 1.0 - smoothstep(16.0, 92.0, d);

	// aquarela() varia em [-1.7, 1.7]; normalizada para [-1, 1].
	vec3 largo = aquarela(p * 0.70) / 1.7;
	vec3 medio = aquarela(p * 2.05 + vec3(7.3, -4.1, 3.7)) / 1.7;

	// Texturas triplanares em metros reais do mundo (sem esticar nas ilhas do menu).
	vec4 t_rocha = pintar(p, wn, 8.0, 4.0);
	vec4 t_fissura = pintar(p, wn, 11.0, 5.2);
	vec4 t_macro = pintar(p, wn, 8.0, 11.8);
	vec4 t_grao = pintar(p, wn, 1.0, 1.40);

	vec4 t_base = mix(t_macro, t_rocha, 0.42 + 0.48 * medio_d);
	vec3 mancha = clamp(t_base.rgb / 0.352, vec3(0.42), vec3(1.80));
	vec3 grao = clamp(t_grao.rgb / 0.352, vec3(0.65), vec3(1.38));
	mancha = mix(mancha, mancha * grao, 0.32 * perto);
	// Neutraliza qualquer tendencia esverdeada da textura de pedra para preservar o castanho arroxeado.
	float mancha_l = dot(mancha, vec3(0.299, 0.587, 0.114));
	mancha = mix(vec3(mancha_l), mancha, 0.42);

	float trinca = 1.0 - smoothstep(0.14, 0.42, t_fissura.a);

	// Camadas inclinadas dobradas/partidas organicamente (visiveis nas ilhas do menu e no paredao).
	float dobra_falha = 0.52 * sin(p.x * 0.24 - p.z * 0.19 + 1.35 * largo.r)
		+ 0.28 * cos(p.x * 0.53 + p.z * 0.41 - 0.9 * largo.g);
	float u_macro = p.y * 0.34 + 0.13 * p.x - 0.10 * p.z + dobra_falha + 0.16 * largo.b + 0.16 * t_fissura.a;
	float v_macro = fract(u_macro);
	float junta_m = 1.0 - smoothstep(0.0, 0.13, abs(v_macro - 0.14));
	float borda_m = smoothstep(0.76, 0.96, v_macro);

	float u_fino = p.y * 0.84 + 0.22 * p.x - 0.17 * p.z + dobra_falha * 1.20 + 0.14 * medio.b + 0.18 * t_rocha.a;
	float v_fino = fract(u_fino);
	float junta_f = (1.0 - smoothstep(0.0, 0.12, abs(v_fino - 0.15))) * (0.35 + 0.65 * medio_d);

	float fenda = clamp(v_fenda, 0.0, 1.0);
	float crista = clamp(v_crista, 0.0, 1.0);
	float estrato = clamp(v_estrato, 0.0, 1.0);
	float gasto = smoothstep(0.56, 0.90, crista);

	// Variacao mineral suave dentro da familia castanho-arroxeada das rochas originais (sem cinza-oliva).
	vec3 tint_mundo = vec3(
		1.0 + 0.055 * largo.r - 0.020 * largo.b,
		1.0 + 0.020 * largo.g - 0.015 * largo.b,
		1.0 + 0.045 * largo.b - 0.020 * largo.r
	);
	vec3 c = v_cor * tint_mundo;

	// Sombra castanho-arroxeada nas fendas e juntas, desgaste castanho-areia quente nas cristas.
	float ao_fenda = 1.0 - 0.38 * fenda;
	float ao_est = mix(0.84, 1.10, estrato);
	float ao_sub = mix(0.84, 1.0, smoothstep(-0.28, 0.20, wn.y));
	float est_luz = 1.0 + 0.07 * largo.r + 0.04 * medio.r - 0.22 * junta_m - 0.12 * junta_f - 0.18 * trinca + 0.11 * borda_m;
	c *= clamp(est_luz, 0.72, 1.22);
	c *= ao_fenda * ao_est * ao_sub;
	c = mix(c, c * vec3(1.14, 1.09, 1.06), gasto * (1.0 - fenda) * 0.42);
	c = mix(c, c * vec3(0.82, 0.72, 0.79), max(fenda, junta_m * 0.50) * 0.46);

	// Aplica a pincelada mineral com contraste vivo sem esverdear a pedra.
	c *= mix(vec3(1.0), mancha, 0.58 + 0.22 * medio_d);

	// Faixa de mare: mais alta nas ilhas do mar aberto (~1.45m), contida perto da costa (~0.62m).
	float mar_aberto = smoothstep(32.0, 52.0, length(p.xz));
	float alt_mare = mix(0.62, 1.45, mar_aberto);

	// Musgo e erva so onde assentam em cima + franja curta e irregular na borda superior (UV2.x).
	float alt_musgo = smoothstep(alt_mare + 0.10, alt_mare + 0.60, p.y - 0.08 * largo.g);
	float plano_cima = smoothstep(0.74, 0.90, wn.y + 0.050 * largo.g + 0.045 * (t_fissura.a - 0.5) - 0.07 * gasto);
	float onda_borda = 0.918
		- 0.048 * sin(p.x * 1.25 + p.z * 1.05)
		- 0.036 * cos(p.x * 2.85 - p.z * 2.35)
		- 0.044 * largo.g
		- 0.044 * (t_fissura.a - 0.5)
		- 0.042 * fenda
		+ 0.035 * gasto;
	float queda_borda = smoothstep(onda_borda - 0.030, onda_borda + 0.045, v_h_loc) * smoothstep(0.32, 0.64, wn.y);
	float w_musgo_geom = max(plano_cima, queda_borda * 0.92);
	float clareira = smoothstep(-0.80, 0.36, largo.g + 0.38 * (t_rocha.a - 0.35) + 0.44 - 0.22 * gasto);
	float m_peso = clamp(w_musgo_geom * alt_musgo * clareira, 0.0, 0.92);

	// Sombra sutil sob a franja de musgo que cai pela borda.
	float sombra_franja = smoothstep(onda_borda - 0.07, onda_borda - 0.015, v_h_loc)
		* (1.0 - smoothstep(onda_borda - 0.01, onda_borda + 0.045, v_h_loc))
		* smoothstep(0.28, 0.58, wn.y) * alt_musgo;
	c *= (1.0 - 0.14 * sombra_franja);

	// Mesmo verde-musgo oliva morno das rochas originais do kit (referencia/menu.jpg e pier.jpg).
	vec3 cor_musgo_sol = vec3(0.248, 0.286, 0.062);
	vec3 cor_musgo_esc = vec3(0.138, 0.168, 0.044);
	float var_musgo = clamp(0.54 + 0.28 * largo.g + 0.20 * medio.r + 0.24 * (t_grao.a - 0.5) - 0.34 * fenda, 0.0, 1.0);
	vec3 cor_musgo = mix(cor_musgo_esc, cor_musgo_sol, var_musgo);
	cor_musgo *= mix(vec3(1.0), clamp(mancha, vec3(0.72), vec3(1.30)), 0.40);
	c = mix(c, cor_musgo, m_peso);

	// Faixa escura e molhada junto a agua (castanho-arroxeado umido, sem tingir de oliva).
	float onda_agua = alt_mare
		+ 0.15 * sin(p.x * 0.47 + p.z * 0.39)
		+ 0.10 * cos(p.x * 1.18 - p.z * 0.93)
		+ 0.14 * largo.b
		+ 0.15 * (t_fissura.a - 0.5)
		+ 0.34 * fenda
		- 0.12 * gasto;
	float molhado = 1.0 - smoothstep(onda_agua - 0.22, onda_agua + 0.18, p.y);
	if (molhado > 0.001) {
		vec3 c_molh = c * vec3(0.50, 0.45, 0.49);
		float lim_mare = mix(0.32, 0.78, mar_aberto);
		float mare = 1.0 - smoothstep(0.02, lim_mare, p.y - 0.10 * largo.g - 0.14 * fenda);
		vec3 cor_alga = vec3(0.072, 0.066, 0.068);
		c_molh = mix(c_molh, cor_alga, mare * 0.52);
		c = mix(c, c_molh, molhado * 0.88);
	}

	float h_tex = t_fissura.a * 0.62 + t_rocha.a * 0.38 - 0.14 * junta_m;
	NORMAL = relevo(VERTEX, NORMAL, h_tex, 0.0095 * (1.0 - smoothstep(10.0, 52.0, d)));
	ALBEDO = velar(c);
	ROUGHNESS = mix(0.93, 0.60, molhado);
	AO = clamp(0.72 + t_fissura.a * 0.34 - 0.20 * fenda - 0.10 * junta_m, 0.56, 1.0);
	AO_LIGHT_AFFECT = 0.52;
}

void light() {
	DIFFUSE_LIGHT += luz_porto(NORMAL, LIGHT, VIEW, ATTENUATION, LIGHT_COLOR, LIGHT_IS_DIRECTIONAL, 0.0);
}
