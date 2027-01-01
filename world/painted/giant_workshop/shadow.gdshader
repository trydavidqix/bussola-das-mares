shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform bool rodas = false;
float dedo(vec2 p, vec2 a, vec2 b, float r) {
	vec2 v = b-a;
	return length(p-a-v*clamp(dot(p-a,v)/dot(v,v),0.,1.))-r;
}
void fragment() {
	vec2 p = (UV-.5)*vec2(8.,7.);
	float d = length(p*vec2(.82,1.)) - 1.28;
	if (!rodas) {
		d = min(d, dedo(p,vec2(-.84,.0),vec2(-3.9,.38),.88));
		d = min(d, dedo(p,vec2(-.31,-.64),vec2(.27,-2.),.38));
		d = min(d, dedo(p,vec2(.41,-.75),vec2(2.69,-1.47),.31));
		d = min(d, dedo(p,vec2(.81,-.23),vec2(3.02,-.61),.3));
		d = min(d, dedo(p,vec2(.81,.37),vec2(2.85,.56),.3));
		d = min(d, dedo(p,vec2(.32,.85),vec2(2.18,1.52),.26));
	} else {
		d = length(p*vec2(.4,.31)) - 1.;
	}
	float borda = 1.-smoothstep(.0,.27,abs(d));
	ALBEDO = vec3(.022,.012,.066) + (rodas ? vec3(0.) : vec3(.088,.032,.24)*borda);
	float opacidade = rodas ? .68 : .86;
	if (MODEL_MATRIX[3].y>3. && !rodas) {
		opacidade *= 1.-smoothstep(6.48,6.69,abs(MODEL_MATRIX[3].x+p.x));
	}
	ALPHA = (1.-smoothstep(-.15,.22,d))*(1.-smoothstep(3.3,4.,abs(p.x)))*opacidade;
}
