// Seção horizontal de Galeao._borda à cota real da onda.
// A proa encurta com o calado. O costado afunila junto à popa.
float distancia_ao_galeao(vec3 pos) {
	float t = clamp((3.65 - pos.y) / 5.6, 0., 1.);
	float z = pos.z;
	if (z < -10.) z = (z + 5.2 * t) / (1. - .52 * t);
	float q = clamp(-(z + 6.) / 9., 0., 1.);
	float popa = clamp((z - 10.) / 3., 0., 1.);
	float largura = .14 + 4.76 * sqrt(max(1. - q * q, 0.)) - .94 * popa * popa;
	float lateral = abs(pos.x) - largura * (1. - .84 * pow(t, 2.4));
	vec2 d = vec2(lateral, max(pos.z - 13., -15. + 2.6 * t - pos.z));
	return length(max(d, vec2(0.))) + min(max(d.x, d.y), 0.);
}

vec3 encontro_do_casco(vec3 cor_mar, vec3 pos, vec3 sal_mar, float fina, float onda, float crista_mar) {
	if (abs(pos.x) > 8. || abs(pos.z) > 18.) return cor_mar;
	float d = distancia_ao_galeao(pos);
	float largura = .15 + .16 * onda + .19 * crista_mar;
	float orla = d + .24 * (fina - .5) + .135 * (onda - .5);
	float contato = 1. - smoothstep(.027, largura, orla);
	float laivo = smoothstep(.42, .69, fina + .19 * crista_mar)
				* (1. - smoothstep(.0, .068, abs(orla - largura * 1.21)));
	float oclusao = 1. - smoothstep(-.05, 2.31 + .74 * onda, d);
	vec3 fundo_casco = cor_mar * (1. - .57 * oclusao);
	return mix(fundo_casco, sal_mar, max(contato * (.46 + .47 * fina), laivo * .58));
}
