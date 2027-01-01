shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform sampler2D tela : hint_screen_texture,filter_linear,repeat_disable;
uniform sampler2D caustica : filter_linear_mipmap,repeat_enable;
uniform sampler2D ruido : filter_linear_mipmap,repeat_enable;
uniform float centro;
void fragment(){
	vec2 p = SCREEN_UV;
	vec2 uv = vec2(p.x*1.8+centro*.16,p.y);
	vec2 mancha = texture(ruido,uv*.45+vec2(-.024*TIME,.016*TIME)).rg;
	float raio = texture(ruido,vec2(uv.x*1.2-.48*p.y+.055*mancha.r,.06*TIME)).r;
	float luz = texture(caustica,uv*.58+.08*mancha+vec2(.013*TIME,0.)).r;
	vec3 c = texture(tela,p+.0026*(mancha-.5)).rgb;
	c *= vec3(.89,1.,1.);
	c += vec3(.057,.20,.20)*luz*(.45+.55*mancha.r);
	c += vec3(.19,.57,.53)*smoothstep(.28,.91,raio)*pow(1.-p.y,1.8);
	c *= 1.-.49*dot(p-.5,p-.5);
	COLOR=vec4(c,1.);
}