// Adaptado do mar da Fortaleza para o ponto de vista alto do capitulo 14.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform sampler2D ruido : filter_linear_mipmap,repeat_enable;
uniform sampler2D pincel : filter_linear_mipmap,repeat_enable;
uniform sampler2D fundo : hint_depth_texture,filter_nearest,repeat_disable;
varying vec3 p;
void vertex(){
	p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	VERTEX.xz *= 1.+pow(abs(VERTEX.xz)/150.,vec2(6.))*18.;
	p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	VERTEX.y = .054*sin(p.x*1.3+p.z*.8+TIME)+.047*cos(p.z*1.55-TIME*1.4) + 32.*smoothstep(800.,2400.,length(VERTEX.xz));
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
		// De cima da torre as pinceladas largas ainda aparecem alem dos recifes.
	vec2 corrente = vec2(.003,-.019)*TIME;
	float onda = texture(ruido,q/vec2(62.,12.)+corrente+d*.049).r;
	// Pinceladas maiores conservam a ondulação até a linha do céu.
	float distante = texture(ruido,q/vec2(260.,63.)+corrente*.3).r;
	onda = mix(onda,distante,smoothstep(230.,850.,longe));
	float crista = smoothstep(.57,.74,onda*.8+f*.2);
	vec3 aberto = mix(vec3(.026,.135,.237),vec3(.13,.41,.47),onda);
	aberto += crista*vec3(.31,.28,.21);
	vec3 olhar = normalize(p-CAMERA_POSITION_WORLD);
	float brilho = pow(max(0.,dot(normalize(olhar.xz),normalize(vec2(.88,-.45)))),14.);
	aberto += brilho*(.07+.77*crista)*vec3(1.,.51,.19);
	tinta = mix(tinta,aberto,smoothstep(42.,130.,longe));
	vec3 horizonte = mix(vec3(.29,.32,.43),vec3(.84,.45,.26),.23+.6*brilho);
	ALBEDO = mix(tinta,horizonte,0.48*smoothstep(90.,1150.,longe));
	ALPHA = 1.;
}
