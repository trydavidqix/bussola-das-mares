shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform sampler2D fundo : hint_depth_texture, filter_nearest;
uniform float tempo;
void vertex(){
 MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment(){
 vec2 q=UV*2.-1.;
 vec2 p=q*vec2(.51,.32)+NODE_POSITION_WORLD.xz*.23;
 vec2 vento=vec2(tempo*.041,0.);
 vec2 redemoinho=texture(ruido,p-vento).rg-.5;
 float fio=texture(ruido,p*1.9+redemoinho*.47-vento*1.6).g;
 float faixa=q.y+.32*sin(q.x*4.+tempo+NODE_POSITION_WORLD.z)+redemoinho.x*.66;
 float corpo=1.-smoothstep(.05,1.,dot(q,q));
 vec4 d=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,texture(fundo,SCREEN_UV).r,1.);
 float contato=smoothstep(0.,.26,VERTEX.z-d.z/d.w);
 float beira=smoothstep(1.,4.,abs(NODE_POSITION_WORLD.x));
 ALBEDO=mix(vec3(.09,.27,.39),vec3(.24,.54,.64),fio);
 ALPHA=contato*corpo*exp(-faixa*faixa*4.)*smoothstep(.23,.71,fio+redemoinho.y*.45)*(.115+.239*beira);
}
