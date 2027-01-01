shader_type spatial;
render_mode cull_back, specular_disabled;
#include "res://party/interior.gdshaderinc"
uniform bool lua=false;
uniform float tarde = 0.;

float luz_janela(){
	float x=max(p.x+5.25,0.);
	vec2 q = vec2(p.z-.47*x,p.y+mix(.475,.315,tarde)*x);
	q.x=mod(q.x+2.10,4.2)-2.10;
	float d=length(vec2(q.x,max(q.y-2.51,0.)*1.25));
	float b=.023+.016*x;
	return (1.-smoothstep(.97-b,.97+b,d))*smoothstep(.93-b,.93+b,q.y)*smoothstep(.02,.29,x)*smoothstep(-.12,.28,dot(n,vec3(-1.,.62,-.47)));
}
void fragment(){
	float h, tipo=round(COLOR.a*255.);
	float d_cam=length(VERTEX);
	vec3 tinta=pigmento(COLOR.rgb,tipo,p,normalize(n),UV,d_cam,h);
	if(tipo==2. || tipo>=13.) tinta=mix(COLOR.rgb*vec3(.76,.71,.65),tinta,.73);
	if(tipo==1.) tinta=mix(COLOR.rgb*vec3(.78,.74,.68),tinta,.62);
	if(tipo==0.) tinta=mix(COLOR.rgb*vec3(.58,.54,.48),tinta,.75);
	NORMAL=relevo(VERTEX,NORMAL,h,.0038*(1.-smoothstep(7.,19.,d_cam)));
	if(tipo==0. && abs(n.y)<.2 && (abs(p.x)>5.2 || abs(p.z)>6.7)) tinta=barra(tinta,p,n,.99,d_cam);

	float sol=lua?0.:luz_janela();
	float borda_sala = 1.-smoothstep(.0,.59,min(5.35-abs(p.x),6.8-abs(p.z)));
	float piso=1.-smoothstep(.0,.075,p.y);
	float ao = piso*borda_sala;
	float mesa=length((abs(p.xz-vec2(0.,.52))-vec2(3.41,2.1))/vec2(1.71,1.31));
	ao=max(ao,piso*mix((1.-smoothstep(.44,1.09,mesa))*.99,1.-smoothstep(.64,1.23,length((p.xz-vec2(0.,.22))/vec2(2.49,.96))),tarde));
	float banco=length(abs(p.xz-vec2(.0,.52))-vec2(1.88,2.1));
	ao=max(ao,(1.-smoothstep(.07,.38,banco))*piso*(1.-tarde));
	ao=max(ao,smoothstep(.15,.80,max(abs(p.x)-4.5,abs(p.z)-6.))*smoothstep(2.87,4.14,p.y));
	float bar = (1.-smoothstep(-4.75,-3.15,p.z))*piso;
	ao=max(ao,bar);
	float fogo=1.-smoothstep(.2,2.22,length(p-vec3(3.22,.91,-5.27)));
	float viga=1.-smoothstep(.0,.5,abs(p.y-3.98));
	float encontro=1.-smoothstep(.0,.56,min(5.42-abs(p.x),6.89-abs(p.z)));
	float teto=smoothstep(3.21,4.2,p.y)*encontro;
	float canto=1.-smoothstep(.0,1.52,length(vec2(5.4,6.9)-abs(p.xz)));
	vec3 c=tinta*(1.-.63*ao)*(1.-.28*viga)*(1.-.27*teto-.32*canto);
	c*=1.-.17*(1.-smoothstep(.87,1.23,p.y))*(1.-piso)*encontro;
	ALBEDO=c*vec3(.93,.90,.97);
	EMISSION=c*(mix(vec3(.149,.106,.08),vec3(.23,.105,.067),tarde)+fogo*vec3(.81,.32,.052));
	EMISSION+=sol*(c*mix(vec3(1.08,.82,.46),vec3(1.14,.52,.16),tarde)+vec3(.11,.061,.021));
	if(lua) {
		float janela=1.-smoothstep(.37,2.18,abs(mod(p.z+.23*p.x+3.26,4.2)-2.10));
		float distancia=max(0.,p.x+5.25);
		float ceu=janela*(1.-smoothstep(0.,7.7,distancia))*(1.-smoothstep(2.6,4.3,p.y));
		float luz=1.-smoothstep(.65,3.98,length((p-vec3(3.2,.62,-5.27))*vec3(1.,1.4,1.)));
		float fresta=(1.-smoothstep(.5,.91,abs(p.x)))*(1.-smoothstep(.0,.63,length(vec2(p.y,p.z-6.67))));
		float reflexo=ceu*piso*exp(-abs(p.x+3.)*.38);
		float cinzas=1.-smoothstep(.15,.83,length((p-vec3(3.16,.22,-4.88))*vec3(.69,1.52,1.)));
		ALBEDO=c*vec3(.37,.63,.97);
		EMISSION=c*(vec3(.019,.065,.20)+ceu*vec3(.065,.265,.75)+luz*vec3(.94,.218,.019)+fresta*vec3(.68,.24,.012))+reflexo*vec3(.009,.032,.072)+cinzas*vec3(.124,.016,.001);
	}
	ROUGHNESS=1.;
}
void light(){DIFFUSE_LIGHT += luz_porto(NORMAL,LIGHT,VIEW,ATTENUATION,LIGHT_COLOR,LIGHT_IS_DIRECTIONAL,0.)*.64;}
