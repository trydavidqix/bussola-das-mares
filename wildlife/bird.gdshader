shader_type spatial;
render_mode cull_disabled, specular_disabled, depth_draw_opaque;

// Shader pintado para gaivotas e passarinhos (MultiMesh, 1 chamada por especie).
// UV.x: peso ao longo da asa (0 raiz .. 1 ponta).
// UV.y: codigo da parte (0.0 corpo, 0.25 cabeca/bico, 0.50 cauda, 0.75 patas, 1.0 asa).
// INSTANCE_CUSTOM: r=fase(0..1), g=esforco(0..1), b=dobrar(0..1), a=semente(0..1).

uniform vec3 tinta_hora : source_color = vec3(1.0, 1.0, 1.0);
uniform float raiz_asa = 0.055;
uniform float altura_ombro = 0.14;
uniform float z_ombro = -0.02;
uniform float amp_bater = 0.82;
uniform float arco_planeio = 0.16;
uniform float dobrar_escala = 0.46;
uniform float forca_debicar = 0.0;
uniform float pivo_cabeca_y = 0.16;
uniform float pivo_cabeca_z = -0.08;
uniform float pivo_pata_y = 0.10;
uniform float pivo_pata_z = 0.01;
uniform float pivo_cauda_y = 0.13;
uniform float pivo_cauda_z = 0.09;
uniform float nivel_noite = 0.0;

vec3 aplicar_debicar_tronco(vec3 pt, float bicar, float dobrar, float resp) {
	pt.y += resp;
	if (bicar > 0.001) {
		float ang = -bicar * 0.24 * dobrar;
		float cb = cos(ang);
		float sb = sin(ang);
		vec3 pivo = vec3(0.0, pivo_pata_y, pivo_pata_z);
		vec3 rel = pt - pivo;
		pt = pivo + vec3(
			rel.x,
			rel.y * cb - rel.z * sb,
			rel.y * sb + rel.z * cb
		);
	}
	return pt;
}

varying float dobra;
void vertex() {
	dobra = INSTANCE_CUSTOM.z;
	float fase = INSTANCE_CUSTOM.x;
	float esforco = clamp(INSTANCE_CUSTOM.y, 0.0, 1.0);
	float dobrar = smoothstep(0.0, 1.0, clamp(INSTANCE_CUSTOM.z, 0.0, 1.0));
	float semente = INSTANCE_CUSTOM.w;

	float fase_rad = fase * 6.2831853;
	float parte = UV.y;
	float acordada = 1.0 - smoothstep(0.55, 0.90, nivel_noite);
	float escala_ref = raiz_asa / 0.055;

	float resp = 0.0;
	float bicar_tronco = 0.0;
	float janela_bicar = 0.0;
	float bicar = 0.0;
	if (dobrar > 0.05) {
		resp = sin(TIME * 2.8 + semente * 6.2831853) * 0.0022 * escala_ref * dobrar;
		if (forca_debicar > 0.05) {
			float ciclo = sin(TIME * 1.15 + semente * 6.2831853);
			janela_bicar = smoothstep(0.52, 0.85, ciclo);
			bicar = (0.5 + 0.5 * sin(TIME * 14.5 + semente * 19.0)) * janela_bicar * forca_debicar * acordada;
			if (forca_debicar > 0.3) {
				bicar_tronco = bicar;
			}
		}
	}

	// 1) ASAS: batimento com atraso na ponta, planeio suave em M, e dobra abracando o flanco no pouso.
	if (parte > 0.85) {
		float w_asa = clamp(UV.x, 0.0, 1.0);
		float lado = VERTEX.x >= 0.0 ? 1.0 : -1.0;
		vec3 ombro = vec3(lado * raiz_asa, altura_ombro, z_ombro);
		vec3 rel = VERTEX - ombro;

		// Movimento em voo (batimento + planeio alternado)
		float onda = sin(fase_rad - w_asa * 0.48);
		float amp = mix(0.05, amp_bater, esforco);
		float curva_plan = (1.0 - esforco) * arco_planeio * (sin(w_asa * 3.1415926) - 0.32 * w_asa);
		float ang_voo = (onda * amp + curva_plan) * (1.0 - dobrar);
		float c_v = cos(ang_voo);
		float s_v = sin(ang_voo);

		float ax = abs(rel.x);
		vec3 rel_voo = vec3(
			lado * (ax * c_v - rel.y * s_v),
			rel.y * c_v + ax * s_v,
			rel.z - 0.032 * escala_ref * w_asa * w_asa * esforco * cos(fase_rad)
		);
		vec3 pos_voo = ombro + rel_voo;

		vec3 n_voo = vec3(
			NORMAL.x * c_v - lado * NORMAL.y * s_v,
			lado * NORMAL.x * s_v + NORMAL.y * c_v,
			NORMAL.z
		);

		// Pose dobrada quando pousada: acompanha o contorno oval do corpo com relevo visivel no flanco.
		float comp = w_asa*mix(.196,.081,step(.5,forca_debicar));
		float bojo = sin(w_asa * 3.1415926) * 0.012 * escala_ref;
		float perfil_x = mix(raiz_asa + 0.006 * escala_ref, raiz_asa * 0.24, w_asa * w_asa) + bojo;
		// A base volta por baixo do ombro e a ponta acompanha a cauda.
		float ombro_curvo = smoothstep(0.,.32,w_asa);
		perfil_x -= (1.-ombro_curvo)*.033*escala_ref;
		float largo_flanco = mix(.19,.46,ombro_curvo)*(1.-.53*w_asa);
		vec3 pos_dobrada = vec3(
			lado * (perfil_x + clamp(rel.y, -0.006 * escala_ref, 0.014 * escala_ref) * 0.42),
			altura_ombro - (0.006 + 0.005 * w_asa) * escala_ref - rel.z * largo_flanco,
			z_ombro - 0.026 * escala_ref + comp + rel.z * 0.15
		);
		if (dobrar > 0.05) {
			pos_dobrada = aplicar_debicar_tronco(pos_dobrada, bicar_tronco, dobrar, resp);
		}
		vec3 n_dobrada = normalize(vec3(lado * mix(0.88, 0.55, w_asa), 0.28 - rel.z*6.0, 0.18));

		VERTEX = mix(pos_voo, pos_dobrada, dobrar);
		NORMAL = normalize(mix(n_voo, n_dobrada, dobrar));
	}
	// 2) PATAS: estendidas no pouso, bem recolhidas rente ao ventre/cauda durante o voo.
	else if (parte > 0.60) {
		float recolher = 1.0 - dobrar;
		if (recolher > 0.001) {
			vec3 pivo = vec3(0.0, pivo_pata_y, pivo_pata_z);
			vec3 rel = VERTEX - pivo;
			float ang = recolher * 1.66;
			float c_p = cos(ang);
			float s_p = sin(ang);
			vec3 rot_p = vec3(
				rel.x * mix(1.0, 0.55, recolher),
				rel.y * c_p + rel.z * s_p,
				-rel.y * s_p + rel.z * c_p
			);
			VERTEX = pivo + rot_p * mix(1.0, 0.58, recolher) + vec3(0.0, 0.020 * escala_ref * recolher, 0.018 * escala_ref * recolher);
		}
	}
	// 3) CAUDA: leve equilibrio no batimento e arrebitada suave no pouso, acompanhando o tronco.
	else if (parte > 0.38) {
		vec3 pivo = vec3(0.0, pivo_cauda_y, pivo_cauda_z);
		vec3 rel = VERTEX - pivo;
		float ang_voo = -sin(fase_rad) * 0.07 * esforco * (1.0 - dobrar);
		float ang_pouso = (0.07 + 0.035 * sin(TIME * 2.4 + semente * 6.2831853)) * dobrar * acordada;
		float ang = ang_voo + ang_pouso;
		float c_c = cos(ang);
		float s_c = sin(ang);
		vec3 pt_c = pivo + vec3(
			rel.x,
			rel.y * c_c + rel.z * s_c,
			-rel.y * s_c + rel.z * c_c
		);
		if (dobrar > 0.05) {
			pt_c = aplicar_debicar_tronco(pt_c, bicar_tronco, dobrar, resp);
		}
		VERTEX = pt_c;
	}
	// 4) CABECA E BICO: debica no chao (passarinhos) e olha em volta (gaivotas) quando pousadas.
	else if (parte > 0.15) {
		if (dobrar > 0.05) {
			vec3 pivo = vec3(0.0, pivo_cabeca_y, pivo_cabeca_z);
			vec3 rel = VERTEX - pivo;

			float dormir = (1.0 - acordada) * 0.32;
			float pitch = -(bicar * 0.85 + dormir) * dobrar;

			// Olhadinha lateral curiosa entre bicadas
			float olhar = sin(TIME * 1.65 + semente * 11.3) * 0.30 * (1.0 - janela_bicar * forca_debicar) * acordada * dobrar;

			float cp = cos(pitch);
			float sp = sin(pitch);
			vec3 r1 = vec3(
				rel.x,
				rel.y * cp - rel.z * sp,
				rel.y * sp + rel.z * cp
			);

			float cy = cos(olhar);
			float sy = sin(olhar);
			vec3 r2 = vec3(
				r1.x * cy + r1.z * sy,
				r1.y,
				-r1.x * sy + r1.z * cy
			);

			vec3 pt_h = pivo + r2;
			pt_h.y += resp - bicar * 0.028 * escala_ref * dobrar;
			VERTEX = pt_h;
			vec3 rn = vec3(NORMAL.x,NORMAL.y*cp-NORMAL.z*sp,NORMAL.y*sp+NORMAL.z*cp);
			NORMAL = vec3(rn.x*cy+rn.z*sy,rn.y,-rn.x*sy+rn.z*cy);
		}
	}
	// 5) CORPO: respiracao sutil e inclinacao leve acompanhando a bicada.
	else {
		if (dobrar > 0.05) {
			VERTEX = aplicar_debicar_tronco(VERTEX, bicar_tronco, dobrar, resp);
		}
	}
}

void fragment() {
	// Cores pintadas nos vertices estao em sRGB (mesmo padrao do caranguejo/ambiente).
	vec3 cor_lin = pow(clamp(COLOR.rgb, vec3(0.0), vec3(1.0)), vec3(2.2));
	// Duas faixas de penas claras acompanham a dobra sem geometria extra.
	if (UV.y > .9) {
		float fita = 1.0-smoothstep(.018,.049,abs(UV.x-.53));
		fita += .70*(1.0-smoothstep(.014,.032,abs(UV.x-.69)));
		cor_lin = mix(cor_lin,vec3(.82,.74,.56),fita*.53*forca_debicar);
	}
	if (UV.y > .9) {
		// No pouso o lado externo recebe a cor das coberturas, mesmo na curvatura.
		float repouso = smoothstep(.28,.92,dobra);
		vec3 manto = mix(vec3(.17,.234,.317),vec3(.21,.079,.031),step(.5,forca_debicar));
		float faixa = 1.-smoothstep(.009,.058,abs(UV.x-.53));
		vec3 penas = mix(manto,vec3(.04,.028,.022),smoothstep(.5,.96,UV.x));
		penas = mix(penas,vec3(.93,.74,.46),faixa*.8);
		cor_lin = mix(cor_lin,penas,repouso*.67);
	}
	ALBEDO = (cor_lin/(1.0+.53*cor_lin))*tinta_hora;
	ROUGHNESS = 0.86;
}

void light() {
	float ndl = max(dot(NORMAL, LIGHT), 0.0);
	float faixa = smoothstep(0.12, 0.52, ndl);
	float borda = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0) * 0.14;
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * (mix(0.50, 1.06, faixa) + borda * faixa) / PI;
}
