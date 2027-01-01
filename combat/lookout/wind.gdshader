shader_type spatial;
render_mode cull_disabled;
void vertex(){
 float a=UV.x*7.5-TIME*4.+MODEL_MATRIX[3].x;
 VERTEX.z+=UV.x*(.21*sin(a)+.045*sin(a*2.7+UV.y*5.));
 VERTEX.y+=UV.x*(.088*sin(a+.45)-.14);
 VERTEX.x-=smoothstep(.77,1.,UV.x)*.42*(1.-abs(UV.y*2.-1.));
}
void fragment(){
 vec2 d=(UV-vec2(.36,.5))*vec2(1.86,1.);
 float r=length(d);
 float l=step(r,.165+.077*cos(atan(d.y,d.x)*10.));
 l=max(l,step(abs(r-.268),.012));
 l=max(l,step(.444,abs(UV.y-.5)));
 ALBEDO=mix(vec3(.016,.117,.55),vec3(1.,.66,.19),l)*(.89+.105*sin(UV.x*18.-TIME*4.));
 EMISSION=ALBEDO*.21;
}