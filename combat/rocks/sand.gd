extends "res://effects/terrain.gd"
## Mantém a topografia do HeightMap para os torrões. A praia desenha seus
## próprios blocos, por isso só publicamos a janela de pressão no material.
const AVISO := """
uniform vec4 zona; // centro, raio, progresso
uniform vec4 trilho; // direção e comprimento, sombra
uniform vec4 onda;
uniform vec3 brisa;
"""
const PINTAR := """
vec3 pressao = fx_ler(fx_solo);
float aspereza = 1.;
fx_pintar(ALBEDO, NORMAL, aspereza, mat3(VIEW_MATRIX), pressao, fx_nivel);
vec2 rel = fx_solo-zona.xy;
float d = length(rel-trilho.xy*clamp(dot(rel,trilho.xy),0.,trilho.z));
if (zona.z>0.) {
 float borda = abs(d-zona.z);
 float frente = abs(d-zona.z*zona.w);
 float faixa = 1.-smoothstep(.055,.105,borda);
 float pulso = 1.-smoothstep(.025,.065,frente);
 float risco = 1.-smoothstep(zona.z-.06,zona.z,d);
 ALBEDO = mix(ALBEDO,vec3(1.,.092,.018),risco*(.18+.19*zona.w));
 ALBEDO *= 1.-.78*trilho.w*(1.-smoothstep(.3,1.+2.45*trilho.w,length(rel)));
 ALBEDO *= 1.-.72*(1.-smoothstep(.09,.17,borda));
 EMISSION += vec3(1.,.19,.018)*faixa+vec3(1.,.68,.22)*pulso;
}
float fx_dist = length(fx_solo-onda.xy);
float crista = (1.-smoothstep(.02,.24,abs(fx_dist-onda.z)))*onda.w;
if (brisa.z>0.) {
 float r = length(fx_solo-brisa.xy);
 float arco = abs(r-3.72-.37*sin(brisa.z*6.));
 float vento = (1.-smoothstep(.01,.14,arco))*smoothstep(0.,.4,brisa.z);
 EMISSION += vec3(.34,.78,.85)*vento;
}
ALBEDO *= 1.-.38*crista;
EMISSION += vec3(.55,.32,.11)*crista;
"""

func ligar(praia: Node3D, fx: Node, centro: Vector3) -> void:
	categoria = &"praia"
	tinta = fx.materiais.variante(praia.chao,Materiais.RELEVO.code+AVISO,"",
		"fx_solo=vGround.xz; fx_nivel=vGround.y; VERTEX.y+=fx_cota(fx_ler(fx_solo));",PINTAR)
	tinta.set_shader_parameter("fx_mapa",fx.mapa.vp.get_texture())
	var plano := praia._plano(16,160,tinta) as PlaneMesh
	for bloco in praia.get_children():
		if bloco is MeshInstance3D and bloco.mesh is PlaneMesh and bloco.mesh.material == praia.chao:
			if bloco.position.distance_to(centro)<26.:
				bloco.mesh = plano
				no = bloco
			else: bloco.material_override = tinta
	praia.chao = tinta
	# Referência local de 32 m com a mesma resolução do colisor.
	primeiro = Vector2(centro.x-no.position.x,centro.z-no.position.z)-Vector2.ONE*16.
	passo = Vector2.ONE*.25
	tamanho = Vector2i(128,128)
	for z in 129:
		for x in 129:
			var p := primeiro+Vector2(x,z)*passo
			vertices.append(Vector3(p.x,praia.altura(p.x+no.position.x,p.y+no.position.z),p.y))
			if x<128 and z<128:
				var k := z*129+x
				indices.append_array([k,k+1,k+129,k+129,k+1,k+130])
	fx.piso.terrenos.append(self)

func atualizar(mapa: Mapa) -> void:
	tinta.set_shader_parameter("fx_janela",mapa.retangulo())
