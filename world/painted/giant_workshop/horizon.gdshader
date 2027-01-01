shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform sampler2D ruido : filter_linear_mipmap,repeat_enable;
uniform sampler2D tinta : filter_linear_mipmap,repeat_enable;
uniform bool dia;
uniform bool sonho;

float ponto(vec2 uv) {
	return fract(sin(dot(uv,vec2(17.321,42.86)))*958.347);
}
void fragment(){
	vec2 p = vec2(UV.x,1.-UV.y);
	// Preserva o tamanho da lua ao estender a janela acima da estante.
	if (sonho) p.y = p.y*2.-.0625;
	vec2 pincel = texture(tinta, p*4.).rg-.5;
	p+=pincel*.003;
	float faixa = texture(ruido,p*vec2(1.7,5.3)).r;
	float nuvens = smoothstep(.49,.64,faixa+texture(tinta,p*vec2(2.,6.)).g*.08);
	float h = smoothstep(.18,.83,p.y);
	vec3 fundo = dia ? vec3(1.,.62,.31) : vec3(.132,.154,.37);
	vec3 alto = dia ? vec3(.079,.45,.83) : vec3(.009,.021,.086);
	if (sonho) {
		fundo = vec3(.29,.144,.49);
		alto = vec3(.01,.033,.15);
	}
	vec3 cor = mix(fundo,alto,h);
	cor += (dia?vec3(.39,.27,.25):vec3(.078,.047,.18))*nuvens;
	vec2 q = p*vec2(78.,54.);
	float estrela = 1.-smoothstep(.0,.14,length(fract(q)-.5));
	if(!dia) cor+=estrela*step(.91,ponto(floor(q)))*vec3(1.4,1.3,1.)*(.75+.25*cos(TIME*1.6+q.y*2.));
	vec2 centro = sonho?vec2(.464,.72):vec2(dia?.424:.487,.52);
	vec2 lua = (p-centro)*vec2(sonho?1.25:1.4,1.);
	float disco = 1.-smoothstep(.032,.033,length(lua));
	if (!dia) disco *= smoothstep(.03,.031,length(lua-vec2(.014,.013)));
	cor+=vec3(1.,.85,.56)*(disco*1.7+.35*exp(-length(lua)*22.));
	float falesia = .263+.042*sin(p.x*53.)+.014*sin(p.x*112.)+.021*faixa;
	if (!sonho && p.y<falesia) cor = (dia?vec3(.105,.25,.27):vec3(.018,.035,.086))*(1.+pincel.y*.41);
	if (!sonho && p.y<.234){
		float agua = texture(ruido,p*vec2(4.,38.)+vec2(TIME*.02,0.)).g;
		cor = mix(vec3(.006,.026,.076),dia?vec3(.085,.54,.69):vec3(.018,.119,.23),smoothstep(.08,.26,p.y));
		cor+=smoothstep(.54,.65,agua)*vec3(.74,.63,.36)*exp(-abs(p.x-centro.x)*36.);
	}
	ALBEDO = cor*(1.+pincel.x*.12);
}
