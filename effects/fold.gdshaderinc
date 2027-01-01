uniform sampler2D fx_mapa : filter_linear, repeat_disable;
uniform vec4 fx_janela;
uniform vec4 fx_choque;
uniform float fx_carga;
uniform vec4 fx_limites;

// A frente chega depois à vegetação mais distante. A raiz não desliza.
vec3 fx_dobra(vec3 fxd_ponto, float fxd_altura, float fxd_flexibilidade) {
	bool contato = fx_janela.w>.0 && all(greaterThanEqual(fxd_ponto.xz,fx_limites.xy))
		&& all(lessThanEqual(fxd_ponto.xz,fx_limites.zw));
	if (!contato && fx_carga<=0.) return vec3(0.);
	vec2 fxd_dif = fxd_ponto.xz - fx_choque.xy;
	float fxd_dist = length(fxd_dif);
	float fxd_h = clamp(fxd_altura,0.,1.);
	vec2 fxd_direcao = fxd_dif/max(fxd_dist,.001);
	float fxd_empurrao = 0.;
	if (fx_carga>.0 && fxd_dist<fx_choque.z*3.8) {
		float fxd_atraso = max(0.,fxd_dist/fx_choque.z-.8)*.173;
		float fxd_fase = max(0.,fx_choque.w-fxd_atraso);
		float fxd_envelope = (1.-smoothstep(.75,3.8,fxd_dist/fx_choque.z))*fx_carga;
		fxd_empurrao = sin(min(1.,fxd_fase*1.36)*3.141593)*exp(-fxd_fase*2.7)*3.75*fxd_envelope;
		fxd_empurrao -= .16*sin(min(1.,max(0.,fxd_fase-.42)*1.6)*3.141593)*fxd_envelope;
	}
	vec2 fxd_uv = (fxd_ponto.xz-fx_janela.xy)*fx_janela.z;
	float fxd_baixo = 0.;
	if (contato && max(abs(fxd_uv.x-.5),abs(fxd_uv.y-.5))<.46) {
		vec3 fxd_pressao = textureLod(fx_mapa,fxd_uv,0.).rgb;
		fxd_baixo = smoothstep(.024,.47,fxd_pressao.r+fxd_pressao.b+.67*fxd_pressao.g);
	}
	vec2 fxd_lado = fxd_direcao*fxd_empurrao*.56 + vec2(.163,.093)*fxd_baixo;
	return vec3(fxd_lado.x,-.43*abs(fxd_empurrao)-.21*fxd_baixo,fxd_lado.y) * fxd_h * fxd_flexibilidade;
}
