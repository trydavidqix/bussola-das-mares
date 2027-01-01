shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D tinta : repeat_enable, filter_linear_mipmap;
void fragment(){
 vec2 uv=UV*vec2(4.,.54);
 vec3 a=texture(tinta,uv*.52).rgb;
 vec3 b=texture(tinta,uv*vec2(1.3,.26)+a.r*.11).rgb;
 float veio=sin(uv.x*33.+a.g*8.+b.g*3.);
 vec3 c=mix(vec3(.105,.051,.023),vec3(.37,.18,.062),smoothstep(.26,.71,b.r*.6+a.g*.4+veio*.09));
 ALBEDO=mix(c,vec3(.22,.31,.065),smoothstep(.59,.78,a.b*.72+b.r*.28)*.78);
 ALBEDO=mix(ALBEDO,vec3(.49,.245,.092)*(.85+.3*a.g),smoothstep(.68,.92,COLOR.b));
}
