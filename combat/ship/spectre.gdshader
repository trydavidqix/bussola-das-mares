shader_type spatial;
render_mode unshaded, cull_back, depth_draw_always, shadows_disabled;

uniform sampler2D fundo : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D pintura : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float altura = 1.7;
varying float nivel;

void vertex() {
    nivel = VERTEX.y / altura;
}

uniform float presenca;
uniform vec4 sinal;
void fragment() {
    vec3 fonte = texture(pintura, UV).rgb;
    float valor = dot(fonte, vec3(0.24, 0.67, 0.09));
    float face = smoothstep(0.69, 0.79, nivel);
    float borda = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.4);
    vec3 lago = mix(vec3(0.011,0.072,0.112), vec3(0.19,0.67,0.59), pow(valor,1.14));
    vec3 cor = mix(lago, fonte * vec3(0.79,1.08,1.02), face*0.62);
    cor += vec3(0.06,0.32,0.29) * borda * (1.0 - 0.56*face);
    float peso = mix(0.89,0.97,face) * mix(0.28,1.0,smoothstep(0.0,0.18,nivel));
    // A cópia opaca do cenário é amostrada uma vez. A superfície mais próxima substitui as interiores.
    ALBEDO = mix(texture(fundo,SCREEN_UV).rgb,cor+sinal.rgb*sinal.w*(0.035+0.52*borda),peso*presenca);
    ALPHA = 1.0;
}
