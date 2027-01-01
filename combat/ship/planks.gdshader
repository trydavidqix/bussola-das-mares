shader_type spatial;
render_mode cull_back, specular_disabled;
#include "res://world/village/pigment.gdshaderinc"
void vertex(){
	p=VERTEX;
	float tipo=round(COLOR.a*255.);
	vec3 c=COLOR.rgb;
	if(tipo==2. || tipo==13. || tipo==10.){
		float y=dot(c,vec3(.25,.68,.07));
		COLOR.rgb=mix(c,vec3(y)*vec3(1.12,1.02,.72),.36)*vec3(.83,.99,.87);
	}
}
void fragment(){
	float tipo=round(COLOR.a*255.);
	vec3 c=COLOR.rgb;
	if(tipo==2. || tipo==13.){
		vec2 uv=tipo==2.?vec2(UV.y*.72,UV.x):p.xz*vec2(.48,1.05)+vec2(0.,floor(p.z*4.)*.317);
		vec4 madeira=texture(tintas,vec3(uv,2.));
		c=velar(c*mix(vec3(1.),clamp(madeira.rgb/.352,vec3(.31),vec3(1.95)),.92));
	}else if(tipo==10.){
		vec2 q=UV+vec2(.014,.007);
		float a=length(q)*590.+.75*sin(q.x*75.)+.6*sin(q.y*110.);
		float anel=smoothstep(.35,.99,cos(a));
		float fenda=(1.-smoothstep(.0002,.0018,abs(q.x+.34*q.y+.001*sin(q.y*157.))))*smoothstep(.043,.085,q.y);
		c*=1.08-.28*anel-.62*fenda;
	}else if(tipo==11.){
		float a=TAU*(3.*UV.x-UV.y);
		float sulco=pow(.5+.5*cos(a),3.);
		float fibra=sin(a*6.+sin(UV.y*9.));
		c*=1.12-.43*sulco+.06*fibra;
	}else{
		c*=.84;
	}
	float fim=min(UV.x,1.-UV.x)*4.;
	float borda=min(fim,min(UV.y,1.-UV.y)*.25);
	float desgaste=texture(tintas,vec3(p.xz*1.7,2.)).r;
	c*=.21+.79*smoothstep(.002,.014,borda);
	c+=vec3(.092,.069,.046)*(1.-smoothstep(.007,.021,borda))*smoothstep(.17,.48,desgaste);
	ALBEDO=c*vec3(.87,.95,.94);
	ROUGHNESS=.93;
}
void light(){
	float luz=max(0.,dot(NORMAL,LIGHT)*.86+.14);
	DIFFUSE_LIGHT+=luz*LIGHT_COLOR*ATTENUATION/PI;
}
