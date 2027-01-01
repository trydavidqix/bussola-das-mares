shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

uniform float fase = 0.0;
uniform float dobra = 0.35;
uniform float cauda : hint_range(-1.0, 1.0) = 0.0;
uniform float nivel_agua = 0.0;
uniform float e_alga = 0.0;

uniform vec3 cor_espuma : source_color = vec3(0.90, 0.95, 0.97);
uniform vec3 cor_abismo : source_color = vec3(0.012, 0.052, 0.098);

varying vec3 pos_mundo;
varying vec3 normal_mundo;
varying vec4 cor_vert;
varying vec2 uv_local;

void dobrar_baleia(inout vec3 p, inout vec3 n) {
	float u = clamp((p.z + 23.0) / 46.0, 0.0, 1.0);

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

	float lat = sin(u * 2.6 - fase * 0.5) * 0.22 * dobra * pow(u, 1.4);
	p.x += lat;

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
	cor_vert = COLOR;
	uv_local = UV;
	vec3 p = VERTEX;
	vec3 n = NORMAL;

	// Balanco suave apenas nas pontas das algas (UV.y = 0 na raiz, 1 na ponta)
	if (e_alga > 0.5) {
		float peso = UV.y * UV.y;
		float f_ond = TIME * 1.6 + fase * 0.8 + p.z * 0.9 + p.x * 1.3;
		p.x += sin(f_ond) * 0.24 * peso;
		p.y += cos(f_ond * 0.85) * 0.14 * peso;
	}

	dobrar_baleia(p, n);
	VERTEX = p;
	NORMAL = n;
	pos_mundo = (MODEL_MATRIX * vec4(p, 1.0)).xyz;
	normal_mundo = normalize((MODEL_MATRIX * vec4(n, 0.0)).xyz);
}

void fragment() {
	vec3 cor = cor_vert.rgb;

	// Detalhe de textura pintada leve nas algas e cracas
	if (e_alga > 0.5) {
		// Nervura central e ponta mais clara nas folhas de alga
		float nervura = 1.0 - smoothstep(0.0, 0.22, abs(uv_local.x - 0.5));
		cor = mix(cor, cor * 0.78, nervura * 0.35);
		cor = mix(cor, cor * 1.18, uv_local.y * 0.45);
	} else {
		// Cracas: base mais escura, topo calcario mais claro
		cor = mix(cor * 0.74, cor * 1.10, clamp(uv_local.y, 0.0, 1.0));
	}

	float h_agua = pos_mundo.y - nivel_agua;

	// Espuma na linha d'agua
	float faixa_esp = exp(-pow((h_agua - 0.05) / 0.42, 2.0));
	float esp = smoothstep(0.35, 0.75, faixa_esp);
	cor = mix(cor, cor_espuma, esp * 0.75);

	// Submerso: escurece e azula com a profundidade
	if (h_agua < 0.0) {
		float prof = -h_agua;
		vec3 abs_luz = exp(-prof * vec3(0.30, 0.145, 0.088));
		cor *= abs_luz;
		float neblina_mar = 1.0 - exp(-prof * 0.105);
		vec3 tom_fundo = mix(vec3(0.020, 0.095, 0.155), cor_abismo, clamp(prof / 11.0, 0.0, 1.0));
		cor = mix(cor, tom_fundo, neblina_mar * 0.86);
	}

	ALBEDO = cor;
	METALLIC = 0.0;
	ROUGHNESS = 0.90;
	SPECULAR = 0.10;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	if (e_alga > 0.5) {
		ndl = mix(ndl, abs(ndl), 0.55);
	}
	float att = smoothstep(0.15, 0.85, ATTENUATION);
	float sombra_meio = smoothstep(-0.28, 0.12, ndl);
	float meio_luz = smoothstep(0.25, 0.65, ndl);
	float banda = mix(0.30, 0.66, sombra_meio);
	banda = mix(banda, 1.0, meio_luz);
	vec3 tinta = mix(vec3(0.70, 0.84, 0.98), vec3(1.02, 1.00, 0.96), sombra_meio);

	float h_agua = pos_mundo.y - nivel_agua;
	float fator_prof = h_agua < 0.0 ? exp(h_agua * 0.14) : 1.0;

	DIFFUSE_LIGHT += (LIGHT_COLOR / PI) * tinta * banda * att * fator_prof;
}
