shader_type spatial;
render_mode cull_disabled, unshaded;
void vertex(){
 float a=TIME*.36+MODEL_MATRIX[3].x;
 VERTEX.y+=pow(abs(VERTEX.x),1.6)*sin(a*20.)*.27+sin(a*3.);
 VERTEX.xz=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*(VERTEX.xz+vec2(-21.,0.));
}
void fragment(){ALBEDO=FRONT_FACING?vec3(.09,.15,.23):vec3(.63,.67,.68);}
