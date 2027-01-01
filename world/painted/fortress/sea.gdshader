shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform sampler2D ruido : filter_linear_mipmap,repeat_enable;
uniform sampler2D pincel : filter_linear_mipmap,repeat_enable;
uniform sampler2D fundo : hint_depth_texture,filter_nearest,repeat_disable;
varying vec3 p;
void vertex(){
	p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	VERTEX.xz *= 1.+pow(abs(VERTEX.xz)/150.,vec2(4.))*4.;
	p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	VERTEX.y = .054*sin(p.x*1.3+p.z*.8+TIME)+.047*cos(p.z*1.55-TIME*1.4);
}
void fragment(){
	vec2 q = p.xz;
	vec2 d = texture(ruido,q/11.+vec2(0.,TIME*.018)).rg;
	vec4 mancha = texture(pincel,q*vec2(.15,.43)+d*.14-vec2(.034,.012)*TIME);
	float r = texture(ruido,q/vec2(11.,2.8)+d*.19+vec2(.008,-.064)*TIME).r;
	float f = smoothstep(.23,.71,r*.77+mancha.g*.23);
	float longe = length(VERTEX);
	vec3 tinta = mix(vec3(.017,.168,.248),vec3(.066,.47,.54),.68*f+.32*d.x);
	tinta += smoothstep(.62,.77,mancha.r*.41+r*.59)*vec3(.42,.41,.31);
	float z = textureLod(fundo,SCREEN_UV,0.).r;
	vec4 vista = INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,z,1.);
	float costa = -vista.z/vista.w+VERTEX.z;
	float borda = (1.-smoothstep(.0,.56,costa-.24*f))*smoothstep(.21,.56,f+.23*mancha.r);
	tinta = mix(tinta,vec3(.78,.97,.94),borda);
	ALBEDO = mix(tinta,vec3(.36,.592,.72),smoothstep(14.,106.,longe));
	ALPHA = 1.;
}
