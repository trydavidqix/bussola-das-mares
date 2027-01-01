shader_type spatial;
render_mode specular_disabled;
uniform bool pesado;
uniform float aviso;
varying vec3 local;
void vertex(){
 local=VERTEX;
 if (!pesado && VERTEX.y>.15) VERTEX.x*=1.33;
}
void fragment(){
 float metal=pesado?step(.32,local.y):step(.145,local.y);
 float fio=pesado?smoothstep(.115,.148,-local.x):smoothstep(.006,.013,abs(local.x));
 float guarda=pesado?step(.022,abs(local.x)):step(.071,local.y);
 float borda=pow(1.-max(dot(NORMAL,VIEW),0.),2.);
 vec3 cabo=mix(vec3(.018,.046,.065)*(.85+.28*sin(local.y*330.)),vec3(.17,.39,.33),guarda);
 vec3 aco=mix(vec3(.052,.19,.23),vec3(.25,.55,.52),fio);
 ALBEDO=mix(cabo,aco,metal)*(1.-.86*metal*fio*aviso);
 EMISSION=ALBEDO*(.38+borda*.68)+metal*fio*aviso*vec3(3.4,.74,.032);
}
