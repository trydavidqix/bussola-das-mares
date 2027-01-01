shader_type spatial;
render_mode cull_disabled, unshaded, shadows_disabled, depth_draw_never;
void vertex(){
 float a=TIME*.98;
 VERTEX.xy=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*VERTEX.xy;
 VERTEX.z+=.48*sin(TIME*2.+VERTEX.x*.66);
}
void fragment(){
 ALBEDO=COLOR.rgb;
 ALPHA=COLOR.a;
}
