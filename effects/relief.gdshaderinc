// Uma linha guarda as três posições, a tinta do trilho e três normais do
// triângulo original. Cada instância reconstrói o seu próprio triângulo.
uniform sampler2D fx_faces : filter_nearest, repeat_disable;
uniform sampler2D fx_mapa : filter_linear, repeat_disable;
uniform vec4 fx_janela;
uniform int fx_finas = 0;
varying vec2 fx_solo;
varying float fx_nivel;

void fx_interpolar(int fxr_id, inout vec3 fxr_local, inout vec3 fxr_normal, inout vec4 fxr_cor) {
	// Três cantos e o quarto central, girado em 180 graus.
	if (fxr_id < 4*fx_finas) {
		int parte = fxr_id % 4;
		fxr_id = fxr_id / 4;
		vec2 sub = .5*fxr_local.xz;
		if (parte==1) sub.x += .5;
		if (parte==2) sub.y += .5;
		if (parte==3) sub = vec2(.5)-sub;
		fxr_local = vec3(sub.x,0.,sub.y);
	} else {
		fxr_id -= 3*fx_finas;
		float par = round(fxr_local.y*16384.);
		fxr_local = vec3(mod(par,128.),0.,floor(par/128.))/72.;
	}
	vec3 fxr_bar = vec3(1.-fxr_local.x-fxr_local.z,fxr_local.x,fxr_local.z);
	vec4 fxr_ponto = texelFetch(fx_faces,ivec2(0,fxr_id),0) * fxr_bar.x
		+ texelFetch(fx_faces,ivec2(1,fxr_id),0) * fxr_bar.y
		+ texelFetch(fx_faces,ivec2(2,fxr_id),0) * fxr_bar.z;
	fxr_normal = texelFetch(fx_faces,ivec2(3,fxr_id),0).xyz * fxr_bar.x
		+ texelFetch(fx_faces,ivec2(4,fxr_id),0).xyz * fxr_bar.y
		+ texelFetch(fx_faces,ivec2(5,fxr_id),0).xyz * fxr_bar.z;
	fxr_local = fxr_ponto.xyz;
	fxr_cor.r = fxr_ponto.w;
}

vec3 fx_ler(vec2 fxr_xz) {
	vec2 fxr_uv = (fxr_xz-fx_janela.xy)*fx_janela.z;
	vec2 fxr_limite = abs(fxr_uv-.5);
	float fxr_orla = 1.-smoothstep(.405,.491,max(fxr_limite.x,fxr_limite.y));
	return textureLod(fx_mapa,fxr_uv,0.).rgb * fxr_orla;
}

float fx_cota(vec3 fxr_m) {
	return -.040*fxr_m.r + .071*fxr_m.g - .116*fxr_m.b;
}

void fx_pintar(inout vec3 fxr_albedo, inout vec3 fxr_normal, inout float fxr_rugosidade,
		mat3 fxr_vista, vec3 fxr_m, float fxr_nivel) {
	float fxr_peso = min(1.,fxr_m.r+fxr_m.g+fxr_m.b);
	if (fxr_peso>.00005) {
		// Inclinação contínua do mesmo relevo que os vértices leem.
		vec2 fxr_dx = vec2(.021,0.);
		float fxr_x = fx_cota(fx_ler(fx_solo+fxr_dx))-fx_cota(fx_ler(fx_solo-fxr_dx));
		float fxr_z = fx_cota(fx_ler(fx_solo+fxr_dx.yx))-fx_cota(fx_ler(fx_solo-fxr_dx.yx));
		vec3 fxr_delta = fxr_vista * vec3(fxr_x,0.,fxr_z);
		fxr_normal = normalize(fxr_normal-fxr_delta*(.78/.042)*smoothstep(0.,.21,fxr_peso));
		float fxr_fundo = min(1.,fxr_m.r+.65*fxr_m.b);
		float fxr_molhado = 1.-smoothstep(-.10,.07,fxr_nivel-fx_janela.w);
		float fxr_sombra = mix(.54,.69,fxr_molhado);
		fxr_albedo *= vec3(1.) - fxr_fundo*vec3(fxr_sombra*.94,fxr_sombra,fxr_sombra*1.14);
		fxr_albedo += fxr_m.g * (fxr_albedo*.28+vec3(.041,.032,.016));
		// O reflexo é estreito nas paredes ainda úmidas, sem clarear todo o chão.
		float fxr_fio = fxr_molhado * clamp(3.1*fxr_m.g + .3*fxr_fundo,0.,1.);
		fxr_rugosidade = mix(fxr_rugosidade,.16,fxr_fio);
		fxr_albedo += vec3(.33,.31,.235)*fxr_fio*pow(max(0.,dot(fxr_normal,fxr_vista[1])),5.);
	}
}
