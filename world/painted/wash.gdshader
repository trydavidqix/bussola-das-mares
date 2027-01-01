// Portado de Shadeland, Copyright (c) 2026 Shikhar, licenca MIT
shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform sampler2D tela : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D uNoiseTex : filter_linear, repeat_enable;

// A fibra quebra o contorno e deixa o pigmento se acumular no lado escuro.
void fragment() {
	vec2 pixel = SCREEN_PIXEL_SIZE;
	vec2 papel = FRAGCOORD.xy * (882.0 * pixel.y);
	vec4 fibra = texture(uNoiseTex, papel / 512.0);
	vec3 mancha = texture(uNoiseTex, papel / 97.0).rgb - 0.5;
	vec2 uv = SCREEN_UV + pixel * (mancha.xy * 1.45 + (fibra.rg - 0.5) * 0.8);
	vec2 d = pixel * vec2(1.35, 0.65);
	vec2 e = pixel * vec2(-0.65, 1.35);
	vec3 tinta = texture(tela, uv).rgb;
	vec3 media = (texture(tela,uv+d).rgb + texture(tela,uv-d).rgb +
		texture(tela,uv+e).rgb + texture(tela,uv-e).rgb) * 0.25;
	vec3 dif = media - tinta;
	float borda = smoothstep(0.035,0.22,length(dif));
	vec3 c = mix(tinta,media,mix(0.37,0.08,borda));
	c -= max(dif,vec3(0.0))*borda*0.19;
	float pigmento = smoothstep(0.0,0.45,c.b-c.r);
	c *= 1.0 + (fibra.a-0.5)*0.024 - (fibra.r-0.5)*0.025*pigmento;
	COLOR = vec4(c,1.0);
}
