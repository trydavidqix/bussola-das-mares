shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

void vertex() {
    MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
    vec2 p = UV*2.0 - 1.0;
    float ondula = sin(p.x*6.4+TIME*1.35)*0.10 + sin(p.x*10.0-TIME*0.9)*0.06;
    p.y += ondula;
    float forma = smoothstep(0.0,0.93,1.0-length(p));
    float fios = 0.77 + 0.18*sin(p.y*12.0 + p.x*3.0 - TIME*1.8);
    ALBEDO = vec3(0.42,0.91,0.83);
    ALPHA = forma * fios * 0.34;
}
