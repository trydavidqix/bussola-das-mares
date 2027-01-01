shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "res://art/shaders/lens.gdshaderinc"
#include "res://world/vegetation/wind.gdshaderinc"
#include "res://world/village/pigment.gdshaderinc"

// UV2.x distingue casca e lâminas na mesma superfície. UV2.y prende o pé ao chão.
uniform sampler2D mapa : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D casca : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 tom0;
uniform vec3 tom1;
uniform sampler2D mapa1 : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 tom2;
uniform sampler2D mapa2 : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 tom3;
uniform sampler2D mapa3 : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 tom4;
uniform sampler2D mapa4 : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 tom5;
uniform sampler2D mapa5 : source_color, filter_linear_mipmap, repeat_enable;
uniform bool lote = false;
uniform vec3 tinta = vec3(1.);
uniform bool pedra = false;
uniform bool mar = false;
uniform bool rigido = false;
uniform vec3 origem = vec3(0.);
uniform float altura = 1.;
varying flat float especie;
varying vec3 suave;
varying float folha_luz;
varying float alto;
varying float passagem;

void vertex() {
	p = VERTEX-origem;
	especie = floor(UV2.y*.5+.05);
	folha_luz = UV2.x;
	vec3 q = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	alto = lote ? COLOR.a : clamp(p.y/altura,0.,1.);
	passagem = 0.;
	if (!rigido || (lote && mar && UV2.y>=8.)) {
		float peso = UV2.y-especie*2.;
		float w = peso*peso;
		float h = alto*alto;
		if (mar) {
			q.xz += vec2(sin(TIME*.9+q.x*.6+q.y),cos(TIME*.7+q.z*.6+q.y))*h*.11;
		} else {
			vec3 ar = vento_em(q.xz);
			passagem = ar.z;
			q.xz += ar.xy*(h*.15*(lote ? (UV2.y<2. ? 1. : .35) : min(1.,altura*.3))+w*.075);
			q.y += sin(dot(q,vec3(5.,3.,1.))+brisa.w*6.7)*length(ar.xy)*w*.04;
		}
		VERTEX = (inverse(MODEL_MATRIX)*vec4(q,1.)).xyz;
	}
	vec3 fora = normalize(vec3(p.x,max(p.y-altura*.55,.0)+altura*.12,p.z));
	vec3 normal = NORMAL;
	if (UV2.x>.5 && !rigido)
		normal = mix(NORMAL*sign(dot(NORMAL,fora)+.0001),fora,.62);
	suave = normalize(MODELVIEW_NORMAL_MATRIX*normal);
}
void fragment() {
	if (tapa_lente((INV_VIEW_MATRIX * vec4(VERTEX, 1.)).xyz, FRAGCOORD.xy)) discard;
	bool folha = UV2.x>.5;
	vec4 t = vec4(1.);
	vec3 ganho = tinta;
	if (lote) {
		int camada = int(especie);
		if (camada == 0) { t=texture(mapa,UV); ganho=tom0; }
		else if (camada == 1) { t=texture(mapa1,UV); ganho=tom1; }
		else if (camada == 2) { t=texture(mapa2,UV); ganho=tom2; }
		else if (camada == 3) { t=texture(mapa3,UV); ganho=tom3; }
		else if (camada == 4) { t=texture(mapa4,UV); ganho=tom4; }
		else if (camada == 5) { t=texture(mapa5,UV); ganho=tom5; }
	} else { t = texture(mapa,UV); }
	ALPHA = folha ? t.a : 1.;
	ALPHA_SCISSOR_THRESHOLD = .38;
	vec3 lavagem = aquarela(p*(lote ? 2.4 : clamp(3./altura,1.3,5.)));
	vec3 c = folha ? t.rgb*ganho : texture(casca,UV*vec2(1.,.84)).rgb*vec3(1.21,1.11,1.06);
	c *= COLOR.rgb;
	if (pedra) {
		float tom = dot(c,vec3(.24,.62,.14));
		c = (.04+.8*tom)*tinta*(.72+.65*texture(tintas,vec3((p.xz+p.y*vec2(.31,.77))*1.1,8.)).rgb);
	}
	c *= mix(vec3(.67,.78,.79),vec3(1.17,1.14,1.),alto);
	c *= 1.+.145*lavagem.g+.07*lavagem.rbb+.115*passagem;
	ALBEDO = velar(max(c,vec3(.001)));
	NORMAL = normalize(suave);
	ROUGHNESS = 1.;
}
void light() {
	if (folha_luz>.5 && !rigido) {
		float nl = dot(NORMAL,LIGHT);
		float luz = .215+.45*smoothstep(-.32,.42,nl)+.35*max(nl,0.);
		vec3 fio = vec3(1.18,.92,.35)*pow(max(dot(-VIEW,LIGHT),0.),3.)*(.53+.42*max(-nl,0.));
		DIFFUSE_LIGHT += (luz+fio)*ATTENUATION*LIGHT_COLOR/PI;
	} else {
		DIFFUSE_LIGHT += luz_porto(NORMAL,LIGHT,VIEW,ATTENUATION,LIGHT_COLOR,LIGHT_IS_DIRECTIONAL,0.);
	}
}
