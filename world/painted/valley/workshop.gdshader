shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, shadows_disabled;
#include "res://world/village/pigment.gdshaderinc"

// Veladura sobre o reboco e o piso. Preserva as luzes de janela,
// a pintura de cada ladrilho e todos os móveis da oficina.
void vertex() {
	p = VERTEX;
	n = NORMAL;
}

void fragment() {
	vec3 cima = normalize(n);
	vec4 grain = pintar(p,cima,1.,1.02);
	vec4 cal = pintar(p,cima,0.,1.56);
	vec4 chao = pintar(p,cima,4.,1.82);
	float piso = smoothstep(.46,.93,cima.y)*(1.-smoothstep(.006,.038,p.y));
	vec4 pigmento_local = mix(cal,chao,piso);
	float largo = .082*aquarela(p*2.83).b;
	float risco = dot(grain.rgb,vec3(.31,.53,.16));
	vec3 detalhe = mix(pigmento_local.rgb/.35,vec3(risco/.35),.33);
	ALBEDO = clamp(.94+.26*(detalhe-1.)+largo+.14*(pigmento_local.a-.5),vec3(.56),vec3(1.));
	ALPHA = .87;
}
