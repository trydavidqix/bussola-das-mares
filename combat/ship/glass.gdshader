shader_type spatial;
uniform sampler2D tinta : source_color;
varying vec3 pos;
void vertex(){pos=VERTEX;}
void fragment(){
 vec3 cor=texture(tinta,UV).rgb;
 float vidro=smoothstep(.095,.116,pos.y)*(1.-smoothstep(.305,.327,pos.y));
 float raio=length(pos.xz);
 float grade=smoothstep(.084,.092,raio);
 float chama=exp(-length(vec2((pos.y-.19)*10.,(pos.x+.014*sin(TIME*6.))*24.)));
 ALBEDO=cor*.54;
 EMISSION=vidro*(1.-grade)*vec3(1.,.32,.034)*(1.26+chama*5.+.14*sin(TIME*8.));
}
