extends RefCounted

## Reserva fixa. Não há nós criados ao tocar o chão. Os dados de voo são
## imutáveis entre o lançamento e o fim de cada grão.
var malha: MultiMesh
var material: ShaderMaterial
var fim := PackedFloat64Array()
var vivos := 0
var gerados := 0
var pico := 0
var _preparo := 0

var no: MultiMeshInstance3D

func preparar(pai: Node, nome: String, shader: Shader, limite: int, cor: bool) -> void:
	material = ShaderMaterial.new()
	material.shader = shader
	material.render_priority = 3 if cor else 2
	malha = MultiMesh.new()
	malha.transform_format = MultiMesh.TRANSFORM_3D
	malha.use_colors = cor
	malha.use_custom_data = true
	malha.mesh = QuadMesh.new()
	malha.instance_count = limite
	# Primeiro desenho com dimensões nulas para preparar também a
	# variante transparente de cada lote sem gerar uma partícula.
	malha.set_instance_transform(0,Transform3D(Basis(Vector3.ZERO,Vector3.ZERO,Vector3.ZERO),Vector3.ZERO))
	malha.set_instance_custom_data(0,Color(0.,1.,0.,0.))
	malha.visible_instance_count = 1
	_preparo = Engine.get_frames_drawn()+4
	malha.custom_aabb = AABB(Vector3(-1500,-120,-1500),Vector3(3000,1200,3000))
	fim.resize(limite)
	no = MultiMeshInstance3D.new()
	no.name = nome
	no.multimesh = malha
	no.material_override = material
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	pai.add_child(no)

func incluir(tr: Transform3D, dados: Color, cor := Color.WHITE) -> void:
	if vivos>=fim.size(): return
	malha.set_instance_transform(vivos,tr)
	malha.set_instance_custom_data(vivos,dados)
	if malha.use_colors: malha.set_instance_color(vivos,cor)
	fim[vivos] = dados.r+dados.g
	vivos += 1
	gerados += 1
	pico = maxi(pico,vivos)

func atualizar(tempo: float) -> void:
	if vivos==0 and Engine.get_frames_drawn()<_preparo: return
	if vivos==0 and malha.visible_instance_count==0: return
	for i in range(vivos-1,-1,-1):
		if fim[i]>tempo: continue
		vivos -= 1
		if vivos==i: continue
		fim[i] = fim[vivos]
		malha.set_instance_transform(i,malha.get_instance_transform(vivos))
		malha.set_instance_custom_data(i,malha.get_instance_custom_data(vivos))
		if malha.use_colors: malha.set_instance_color(i,malha.get_instance_color(vivos))
	material.set_shader_parameter("instante",tempo)
	malha.visible_instance_count = vivos
	no.visible = vivos>0
