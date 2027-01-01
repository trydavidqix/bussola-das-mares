shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "res://world/village/pigment.gdshaderinc"
uniform sampler2D estampa : source_color, filter_linear_mipmap_anisotropic, repeat_disable;

void vertex() {
	p = VERTEX;
	n = NORMAL;
}

void fragment() {
	vec3 tinta = texture(estampa, UV).rgb;
	float h;
	vec3 base = tinta * 1.18 + vec3(.022, .017, .013);
	ALBEDO = pigmento(base, round(COLOR.a*255.), p, normalize(n), vec2(0.), length(VERTEX), h);
	NORMAL = relevo(VERTEX, NORMAL, h, .004 * (1.-smoothstep(7.,24.,length(VERTEX))));
	ROUGHNESS = .95;
	AO = clamp(.65+h*.62,.58,1.);
	AO_LIGHT_AFFECT = .52;
}

void light() {
	DIFFUSE_LIGHT += luz_porto(NORMAL,LIGHT,VIEW,ATTENUATION,LIGHT_COLOR,LIGHT_IS_DIRECTIONAL,0.);
}
