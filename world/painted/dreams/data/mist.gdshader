shader_type spatial;
render_mode cull_disabled, depth_draw_never, specular_disabled;
uniform sampler2D tinta : repeat_enable, filter_linear_mipmap;
void vertex(){
 MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment(){
 vec2 uv=UV*vec2(1.7,.78);
 float a=texture(tinta,uv+vec2(.07,.24)*TIME).r;
 float b=texture(tinta,uv*.63+vec2(-.06,.14)*TIME).g;
 float faixa=1.-smoothstep(.12,.49,length(UV-.5)+.19*(a-.5));
 ALBEDO=vec3(.76,.94,1.);
 ALPHA=faixa*smoothstep(.16,.71,a*.48+b*.52)*.91;
}
