shader_type spatial;
render_mode specular_disabled;
uniform bool madeira;
uniform bool lenco;
uniform sampler2DArray tintas : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying float comprimento;
void vertex(){
 comprimento=length(MODEL_MATRIX[1].xyz);
 if(!madeira){
  float curva=1.-4.*VERTEX.y*VERTEX.y;
  if(lenco) curva*=smoothstep(-.32,.19,VERTEX.y);
  float fibra=TAU*(3.*UV.x-UV.y*comprimento*6.);
  VERTEX.xz*=1.-.16*pow(.5+.5*cos(fibra),2.);
  NORMAL.xz+=.29*sin(fibra)*vec2(-NORMAL.z,NORMAL.x);
  VERTEX.x+=curva*(.205+.024*sin(TIME*1.6));
  VERTEX.z+=curva*.035*cos(TIME*1.4);
 }
}
void fragment(){
 if(madeira){
  ALBEDO=texture(tintas,vec3(UV.y*3.,UV.x,2.)).rgb*vec3(.69,.43,.29);
 }else{
  float a=TAU*(3.*UV.x-UV.y*comprimento*6.);
  float sulco=pow(.5+.5*cos(a),3.);
  float fibra=sin(a*6.+sin(UV.y*49.));
  ALBEDO=vec3(.66,.32,.096)*(1.12-.54*sulco+.08*fibra);
 }
 ROUGHNESS=.96;
}
