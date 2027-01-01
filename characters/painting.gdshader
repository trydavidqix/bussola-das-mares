shader_type spatial;
render_mode cull_back, specular_disabled;
#include "res://art/shaders/toon.gdshaderinc"
uniform sampler2D mapa : source_color, filter_linear_mipmap_anisotropic;

// Rosto sem palpebras na malha: COLOR.rg situa os olhos e UV2 (menos 10) a boca.
uniform bool rosto_pintado = false;
uniform float fecha_olhos : hint_range(0.0, 1.0) = 0.0;
uniform float abre_boca : hint_range(0.0, 1.0) = 0.0;
uniform vec3 pele : source_color = vec3(0.95, 0.68, 0.48);
uniform float rebote=0.;

void fragment() {
    // Conserva as bordas no mip da câmera de jogo, sem recortar a silhueta.
    vec3 tinta = texture(mapa, UV, -0.46).rgb;
    if (rosto_pintado && COLOR.b > 0.5) {
        vec2 o = (COLOR.rg - 0.5) * 4.0;
        float linha = mix(1.25, -0.42, fecha_olhos) - 0.38 * fecha_olhos * (1.0 - o.x * o.x);
        float dentro = 1.0 - smoothstep(1.02, 1.14, length(o));
        float tampa = dentro * smoothstep(-0.05, 0.05, o.y - linha) * step(0.02, fecha_olhos);
        float pestana = dentro * (1.0 - smoothstep(0.07, 0.17, abs(o.y - linha))) * smoothstep(0.05, 0.3, fecha_olhos);
        tinta = mix(mix(tinta, pele, tampa), vec3(0.10, 0.045, 0.02), pestana);
        vec2 b = UV2 + 10.0;
        b.y += 0.22 * abre_boca;
        float raio = length(b / vec2(0.62, 0.12 + 0.62 * abre_boca));
        float boca = (1.0 - smoothstep(0.88, 1.04, raio)) * smoothstep(0.03, 0.16, abre_boca);
        vec3 dentro_boca = mix(vec3(0.17, 0.03, 0.025), vec3(0.52, 0.12, 0.10), smoothstep(-0.1, -0.35, b.y));
        tinta = mix(tinta, dentro_boca, boca);
    }
    float mico = step(2.5, UV2.y);
    float pelo = mico * smoothstep(0.21, 0.53, tinta.r - tinta.b);
    float metal = 1.0-step(0.45,abs(UV2.x-3.0));
    float iris = 1.0-step(0.45,abs(UV2.x-4.0));
    float ponto = step(4.5, UV2.x);
    ALBEDO = tinta * mix(vec3(0.945,0.967,0.985),vec3(0.87,0.88,0.94),pelo);
    // Rebote quente de oclusão baixa. O azul da luz ambiente continua nos escuros.
    EMISSION = tinta * (vec3(0.062,0.019,0.004) + pelo*vec3(0.147,0.012,0.0)
                      + vec3(0.25,0.15,0.07)*metal + vec3(0.21,0.095,0.04)*iris + 0.52*ponto
                      + rebote*vec3(.195,.133,.097)*(.55+.45*max(dot(NORMAL,VIEW),0.)));
    ROUGHNESS=1.0;
}

void light() {
    DIFFUSE_LIGHT += luz_toon(NORMAL, LIGHT, VIEW, ATTENUATION, LIGHT_COLOR, borda);
}
