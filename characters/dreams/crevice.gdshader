shader_type spatial;
render_mode cull_back;
uniform sampler2D pintura : source_color, filter_linear_mipmap_anisotropic;
uniform float brilho : hint_range(0.0, 6.0) = 1.5;

void fragment() {
    vec3 cor = texture(pintura,UV).rgb;
    float ciano = smoothstep(0.018,0.135,min(cor.g,cor.b)-cor.r);
    float aceso = ciano*smoothstep(0.105,0.47,max(cor.g,cor.b));
    ALBEDO = mix(cor,cor*vec3(0.33,0.64,0.70),aceso*min(1.0,brilho));
    ROUGHNESS = 0.86;
    EMISSION = aceso*brilho*vec3(0.055,0.61,0.83);
}
