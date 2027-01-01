// Um lote de pinceladas no ar. Movimento balístico nos grãos, com arrasto
// e sustentação nos novelos. A luz real do mundo modela os gomos de poeira.
shader_type spatial;
render_mode skip_vertex_transform, cull_disabled, depth_draw_never, specular_disabled;

uniform float instante;
uniform vec3 menino;
uniform sampler2D turbulencia : repeat_enable, filter_linear_mipmap;
uniform sampler2D profundidade : hint_depth_texture, filter_nearest, repeat_disable;
varying flat vec4 ficha;
varying flat vec3 tinta;
varying flat float cota;
varying vec2 plano;

void vertex() {
	float idade = instante-INSTANCE_CUSTOM.x;
	float t = clamp(idade/INSTANCE_CUSTOM.y,0.,1.);
	float tipo = INSTANCE_CUSTOM.z;
	float semente = INSTANCE_CUSTOM.w;
	vec3 centro = MODEL_MATRIX[3].xyz;
	vec3 v = MODEL_MATRIX[0].xyz;
	vec3 dimensao = MODEL_MATRIX[1].xyz;
	// Fora desses limites a máscara é sempre transparente.
	vec2 lado = VERTEX.xy * (tipo<1.5 ? vec2(.99) : (tipo>2.5 ? vec2(.81,.92) : vec2(.92,.99)));
	float giro = semente*19.+t*dimensao.z;
	if (tipo<1.5) {
		float cheio = .57+.45*smoothstep(0.,.26,t)+.47*t;
		dimensao.xy *= cheio;
		centro += v*idade*(1.-t*.59);
		centro.y += dimensao.y*(.176+.21*t+.105*sin(t*4.8+semente*6.));
		giro = (semente-.5)*.49+(semente-.5)*t*.63;
	} else {
		centro += v*idade;
		centro.y -= 5.85*idade*idade;
		dimensao.xy *= 1.-smoothstep(.68,.99,t)*.68;
		if (tipo>2.5) {
			vec3 vel = (VIEW_MATRIX*vec4(v-vec3(0.,11.7*idade,0.),0.)).xyz;
			giro = -atan(vel.x,vel.y);
			dimensao.y *= 1.+.22*length(vel.xy);
		}
	}
	vec3 olho = (VIEW_MATRIX*vec4(centro,1.)).xyz;
	if (tipo>.5 && tipo<1.5) {
		// Um novelo já desfeito deixa fios menores. Mesmo que a câmera
		// entre na onda, um único novelo não pode cobrir a tela toda.
		float perto = min(1.,-.36*olho.z/max(.01,dimensao.x));
		dimensao.xy *= perto*smoothstep(.15,.83,-olho.z)*(1.-.54*smoothstep(.55,1.,t));
	}
	if (idade<0. || t>=1.) dimensao.xy = vec2(0.);
	vec2 a = vec2(cos(giro),sin(giro));
	vec2 b = vec2(-a.y,a.x);
	olho.xy += a*lado.x*dimensao.x + b*lado.y*dimensao.y;
	VERTEX = olho;
	NORMAL = vec3(0.,0.,1.);
	plano = lado*2.;
	tinta = COLOR.rgb;
	ficha = vec4(t,tipo,semente,idade);
	cota = max(.026,dimensao.y*.23);
}

float relevo(vec2 p,float s,float t) {
	// Recorte composto, com barriga central, dois rolos menores e franja.
	p.y += .067*sin(p.x*7.+s*22.+t*2.);
	p.x += .048*cos(p.y*9.+s*7.-t*1.6);
	float meio = length((p-vec2(.02,.095))/vec2(.60,.697));
	float a = length((p-vec2(-.450,-.043))/vec2(.426,.54+s*.08));
	float b = length((p-vec2(.451,-.095))/vec2(.422,.458+.18*s));
	float c = length((p-vec2(.222,.266))/vec2(.40,.46));
	return min(min(a,b),min(meio,c));
}

void fragment() {
	float t = ficha.x;
	float tipo = ficha.y;
	float s = ficha.z;
	vec2 p = plano;
	vec3 cor = tinta;
	float opacidade;
	if (tipo<1.5) {
		vec2 deriva = vec2(s*5.73+t*.053,s*11.41-t*.105);
		float dobra = texture(turbulencia,p*.133+deriva).r-.5;
		float fino = texture(turbulencia,p*.428-deriva.yx).r-.5;
		float d = relevo(p+vec2(.31*dobra,.14*dobra-.15*fino),s,t);
		float recorte = 2.43*dobra + 1.31*fino;
		float borda = d + .139*recorte + .20*t*t;
		if (borda>1.17) discard;
		float volume = clamp(1.-borda*borda,.08,1.);
		float pincel = smoothstep(.10,.29,p.y+.38*recorte);
		float luz = .72+.21*p.y+.15*volume+.28*pincel+.109*recorte;
		cor *= mix(vec3(.94,.74,.72),vec3(1.08,1.05,1.05),smoothstep(-.75,.65,p.y))*luz;
		vec2 gomo = vec2(p.x-.32*sin(p.x*4.+s*.74),p.y+.09*recorte);
		NORMAL = normalize(vec3(gomo.x,gomo.y+.21,sqrt(volume)));
		float miolo = 1.-smoothstep(.63,1.125,borda);
		float fiapo = .26*(1.-smoothstep(.44,1.17,d));
		opacidade = min(1.,miolo*.91+fiapo)*(1.-smoothstep(.33,1.,t));
		opacidade *= 1.-smoothstep(.84,.99,max(abs(p.x),abs(p.y)));
		float bruto = textureLod(profundidade,SCREEN_UV,0.).x;
		vec4 solo = INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,bruto,1.);
		float altura = VERTEX.z-solo.z/max(solo.w,.000001);
		opacidade *= smoothstep(.0,cota,altura);
		// Reduzir a densidade apenas na linha de visão do aventureiro.
		// O ponto vem da primeira superfície opaca, nunca de um recorte 2D.
		if (tipo>.5) {
			vec3 alvo = (INV_VIEW_MATRIX*vec4(solo.xyz/max(solo.w,.000001),1.)).xyz-menino;
			alvo.y -= clamp(alvo.y,.35,1.23);
			opacidade *= mix(.035,1.,smoothstep(.31,.67,length(alvo)));
		}
	} else {
		float d = max(abs(p.x+.21*p.y),abs(p.y-.13*p.x))+.33*abs(p.x-p.y*.6);
		if (tipo>2.5) d = length(vec2(p.x*(1.17+.28*p.y),p.y));
		if (d>.91) discard;
		float claridade = step(.02,p.y+.51*p.x);
		cor *= .76+.44*claridade;
		NORMAL = normalize(vec3(p.xy,.76));
		if (tipo>2.5) EMISSION = vec3(.19,.34,.36)*claridade;
		opacidade = (1.-smoothstep(.59,.91,d))*(1.-smoothstep(.73,1.,t));
	}
	if (opacidade<=0.) discard;
	ALBEDO = cor;
	EMISSION += cor*.19;
	ALPHA = opacidade;
}

void light() {
	float sol = clamp(dot(NORMAL,LIGHT)*.48+.65,.12,1.);
	// O preenchimento do sol não pode prolongar luzes locais até o limite do bloco.
	float luz = LIGHT_IS_DIRECTIONAL ? .65+.35*ATTENUATION : ATTENUATION;
	DIFFUSE_LIGHT += LIGHT_COLOR*(.32*sol*luz);
}
