#include "res://world/village/pigment.gdshaderinc"

// Faixa de azulejos de flor de quatro pétalas. A junta acompanha a cal nas quinas.
vec3 barra(vec3 base, vec3 pos, vec3 dir, float altura, float d){
	float u=abs(dir.x)>.7?pos.z:pos.x;
	vec2 q=vec2(u,pos.y-altura)/.225;
	float banda=abs(q.y-.5);
	if(banda>.64) return base;
	vec2 a=fract(q)-.5;
	vec2 b=abs(a);
	float folha=length(vec2(b.x-b.y,b.x+b.y-.39)*vec2(1.43,.88));
	float azul=1.-smoothstep(.164,.19,folha);
	azul=max(azul,smoothstep(.376,.402,b.x+b.y)*smoothstep(.29,.32,min(b.x,b.y)));
	azul=max(azul,1.-smoothstep(.083,.1,length(b)));
	vec3 tinta=mix(vec3(.79,.87,.92),vec3(.023,.16,.29),azul);
	tinta=mix(tinta,vec3(.55,.45,.32),smoothstep(.461,.493,max(b.x,b.y)));
	tinta=mix(tinta,vec3(.03,.24,.31),smoothstep(.49,.54,banda));
	tinta=mix(tinta,vec3(.82,.59,.22),smoothstep(.55,.572,banda));
	return mix(base,tinta*(.54+.53*base),(.88-.16*smoothstep(4.,15.,d))*(1.-smoothstep(.59,.64,banda)));
}

void vertex(){
	p=VERTEX;
	n=NORMAL;
}
