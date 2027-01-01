shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D pincel : filter_linear_mipmap,repeat_enable;
uniform sampler2D pigmento : filter_linear_mipmap,repeat_enable;
varying vec3 local;
varying vec3 normal_local;

void vertex(){
	local = VERTEX;
	normal_local = NORMAL;
}

void fragment(){
	vec3 n = abs(normal_local);
	vec2 uv = n.y > .72 ? local.xz : vec2(n.x > n.z ? local.z : local.x,local.y);
	vec4 d = texture(pincel,uv / 1.65);
	vec4 f = texture(pigmento,uv / vec2(3.1,1.8));
	float mancha = .18*(d.r-.5) + .17*(d.g-.5) + .31*(f.g-.5) - .07*d.b;
	vec3 cor = COLOR.rgb * (1.0+mancha) + vec3(.045,.033,.012)*(d.a-.5);
	ALBEDO = pow(clamp(cor,vec3(.01),vec3(1.)),vec3(2.2));
	ROUGHNESS = .95;
	METALLIC = 0.;
}
