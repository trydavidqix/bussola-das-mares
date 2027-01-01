shader_type spatial;
render_mode cull_back, specular_disabled;
#include "res://art/shaders/toon.gdshaderinc"
uniform sampler2D mapa : source_color, filter_linear_mipmap_anisotropic;
uniform vec4 olho_dir;
uniform vec4 olho_esq;
uniform vec4 labio;
uniform vec3 olhos;
uniform vec2 boca;
uniform vec3 palpebra : source_color = vec3(.8,.49,.33);
uniform bool listras;
uniform bool gola;
uniform bool avental;
varying float frontal;
varying float tecido_marcado;

void vertex() {
	// O atlas marca o verso da cabeça com UV2 nula. Decidir por vértice,
	// antes que a interpolação trace uma diagonal sobre boca e olhos.
	frontal = float(UV2.y > .38 && UV2.x > .2 && UV2.x < .8);
	tecido_marcado = float(UV2.y < -.8);
}

// UV2 dá a projeção frontal em repouso. A derivada converte milímetros
// na direção local do atlas sem deslocar o cabelo ou o contorno do rosto.
void fragment() {
	vec3 cor = texture(mapa,UV,-.46).rgb;
	vec2 p = (UV2 - vec2(.5))*1000.;
	vec2 dx = dFdx(p);
	vec2 dy = dFdy(p);
	vec2 u = dFdx(UV);
	vec2 v = dFdy(UV);
	if (frontal > .9999 && abs(p.x) < 144. && p.y < 204. && p.y > -20.) {
		float det = dx.x*dy.y-dy.x*dx.y;
		mat2 atlas = mat2(u,v) * mat2(vec2(dy.y,-dx.y),vec2(-dy.x,dx.x)) / (abs(det)<.00001 ? .00001 : det);
		vec4 o = p.x < 0. ? olho_dir : olho_esq;
		vec2 q = (p-o.xy)/o.zw;
		vec2 l = (p-labio.xy)/labio.zw;
		float regiao = 1.-smoothstep(.75,1.26,length(q));
		float pisca = olhos.z;
		float mascara = 1.-smoothstep(.92,1.24,length(l));
		float abre = min(boca.x,1.);
		// A linha de encontro é a da pintura original. O lábio de cima
		// fica quase parado e a maior parte da abertura desce com o queixo.
		float boca_y = l.y-.21*l.x*l.x+.112*abre;
		float w = mix(.94,.56,boca.y);
		float margem = sqrt(max(0.,1.-pow(min(abs(l.x)/w,1.),2.)));
		float altura = .59*abre*margem;
		vec2 desloca = -olhos.xy * vec2(3.6,2.1)*regiao;
		desloca.y += regiao*pisca*(q.y > -.24 ? 1. : -1.)*o.w*.87;
		float labio_inf = 1.-smoothstep(-.13,.03,boca_y);
		desloca.y += mascara*altura*labio.w*mix(.065,.61,labio_inf);
		desloca.x += mascara*l.x*boca.y*labio.z*.24;
		vec2 pos = UV + atlas*desloca;
		cor = textureGrad(mapa,pos,u*.727,v*.727).rgb;
		// Uma cor por rosto, colhida abaixo da pálpebra, evita buscar outro
		// trecho da textura quando a UV tem uma costura junto ao canto do olho.
		vec2 elipse = vec2(q.x*.91,(q.y-.08)*.85);
		float tampa = 1.-smoothstep(.97,1.22,length(elipse));
		float fecha = smoothstep(.16,.88,pisca);
		float arco = q.y+.13-.19*q.x*q.x;
		float linha = (1.-smoothstep(.038,.145,abs(arco)))*(1.-smoothstep(.68,1.09,abs(q.x)));
		vec3 pele = palpebra*(.98-.095*clamp(q.y,-1.,1.)-.054*q.x*q.x);
		cor = mix(cor,pele,tampa*fecha);
		cor *= 1.-.84*linha*pisca;
		float interior = (1.-smoothstep(altura*.78,altura+.044,abs(boca_y)))
			*(1.-smoothstep(w-.08,w+.025,abs(l.x)))*smoothstep(.02,.14,abre);
		vec3 fundo = mix(vec3(.048,.009,.009),vec3(.39,.067,.051),1.-smoothstep(.08,.38,abs(boca_y+.49)));
		cor = mix(cor,fundo,interior);
	}
	// Na blusa do marujo, UV2 guarda a altura na pose de referência e
	// o contorno do decote. Manter a gola e a faixa vermelha.
	if (listras && tecido_marcado > .9999 && UV2.y < -.93) {
		float y = -UV2.y;
		float tecido = smoothstep(.93,.975,y)*(1.-smoothstep(1.368,1.388,y));
		float pele_ou_cinto = smoothstep(.11,.18,cor.r-cor.g);
		float faixa = (y-1.153)/.053;
		float borda_faixa = min(.24,max(.016,abs(dFdx(faixa))+abs(dFdy(faixa))));
		float tinta = smoothstep(.25-borda_faixa,.25+borda_faixa,abs(fract(faixa)-.5));
		// A última faixa termina inteira abaixo da gola. Desenhar a
		// curva em uma listra incompleta deixava duas pontas no decote.
		tinta *= 1.-smoothstep(1.281,1.294,y);
		vec3 tom = mix(vec3(.031,.075,.136),vec3(.786,.734,.625),tinta);
		cor = mix(cor,tom,tecido*(1.-pele_ou_cinto));
	}
	if (avental && tecido_marcado > .9999) {
		// Continuar o linho da própria cava até a curva do avental.
		float y = -UV2.y;
		float z = UV2.x;
		float costura = y-.96-3.85*z*z;
		float m = smoothstep(-.003,.003,costura)*(1.-smoothstep(.079,.111,abs(z)));
		m *= 1.-smoothstep(1.043,1.12,y);
		vec3 camisa = texture(mapa,vec2(.318,.777)+.23*vec2(z,y-1.)).rgb;
		cor = mix(cor,camisa,m);
	}
	if (gola && tecido_marcado > .9999 && UV2.y < -1.32) {
		// Fechar a emenda do atlas sob a faixa dourada da nuca.
		float y = -UV2.y + .96*UV2.x*UV2.x;
		float m = smoothstep(1.327,1.348,y)*(1.-smoothstep(1.396,1.408,y));
		m *= (1.-smoothstep(.091,.118,UV2.x))*(1.-smoothstep(.015,.09,cor.r-cor.b));
		vec3 tom = mix(vec3(.044,.067,.09),vec3(.058,.088,.117),smoothstep(1.33,1.4,y));
		cor = mix(cor,tom,m);
	}
	// Nas costuras abertas os canais RGB marcam distância na manga,
	// no tronco e na alça. Fora dessas zonas a cor de vértice é branca.
	vec3 costuras = 1. - COLOR.rgb;
	if (avental) {
		// Devolver à dobra interna a luminosidade intermediária do linho.
		vec3 linho = vec3(.595,.460,.335);
		cor = mix(cor,mix(linho,cor,.25),costuras.r);
		if (costuras.b > .04 && UV2.y < -1.89) {
			float z = UV2.y+2.;
			float x = UV2.x;
			float alca = smoothstep(-.142,-.088,z)*(1.-smoothstep(-.041,-.015,z));
			alca *= smoothstep(.136,.153,x)*(1.-smoothstep(.171,.174,x));
			alca *= smoothstep(.10,.51,costuras.b);
			cor = mix(cor,vec3(.162,.062,.025),alca*smoothstep(.047,.14,cor.g));
			float manga = smoothstep(.174,.178,x)*(1.-smoothstep(.202,.224,x));
			manga *= smoothstep(-.134,-.101,z)*(1.-smoothstep(-.052,-.026,z));
			cor = mix(cor,linho,manga*(1.-smoothstep(.12,.28,cor.g)));
		}
	} else if (gola) {
		vec3 azul = vec3(.035,.058,.081);
		cor = mix(cor,azul,costuras.r*mix(.45,.97,smoothstep(.02,.075,cor.g-azul.g)));
		cor = mix(cor,vec3(.094,.123,.143),costuras.g*.66);
		if (UV2.x > .999 && UV2.y < -1.7) {
			// Continuação do couro pelo avesso do canhão da luva.
			float h = UV2.y+2.;
			float couro = 1.-smoothstep(.113,.116,h);
			vec3 atlas = texture(mapa,UV,-.46).rgb;
			vec3 castanho = mix(vec3(.13,.052,.025),vec3(.159,.066,.032),smoothstep(.103,.11,h));
			castanho = mix(castanho,atlas,smoothstep(.011,.064,atlas.r-atlas.b));
			cor = mix(cor,castanho,couro);
		}
	} else if (!listras && costuras.b > .05 && UV2.y < -.81) {
		float tom_claro = smoothstep(.045,.15,cor.g);
		float y = -UV2.y;
		float x = UV2.x;
		float cava = smoothstep(.112,.136,x)*(1.-smoothstep(1.079,1.111,y));
		float tronco = smoothstep(.877,.901,y)*smoothstep(.035,.18,costuras.g);
		tronco *= 1.-smoothstep(.24,.31,costuras.r);
		float manga = smoothstep(.16,.33,costuras.r);
		cor = mix(cor,vec3(.655,.525,.388),manga*(1.-tom_claro*.77));
		cor = mix(cor,vec3(.164,.038,.06),cava*tronco*tom_claro);
	}
	ALBEDO = cor*vec3(.945,.967,.985);
	EMISSION = cor*vec3(.062,.019,.004);
	ROUGHNESS = 1.;
}
void light() {
	DIFFUSE_LIGHT += luz_toon(NORMAL,LIGHT,VIEW,ATTENUATION,LIGHT_COLOR,borda);
}