shader_type spatial;
render_mode unshaded,cull_disabled;
uniform sampler2D tinta : repeat_enable, filter_linear_mipmap;
varying vec3 p;
void vertex(){p=VERTEX;}
void fragment(){
 vec3 a=texture(tinta,p.xy*.033+p.z*.013).rgb;
 vec3 n=normalize(cross(dFdx(p),dFdy(p)));
 float luz=dot(n,normalize(vec3(.65,.42,-.8)));
 vec3 c=mix(vec3(.077,.162,.209),vec3(.36,.44,.38),smoothstep(-.4,.72,luz+a.g-.5));
 c=mix(c,vec3(.61,.36,.19),smoothstep(27.,33.,p.y+3.*a.r)*.61);
 ALBEDO=mix(c,vec3(.4,.55,.57),.17+.19*smoothstep(0.,24.,25.-p.y));
}
