class_name ModeloPersonagem
extends Node3D
## Corpo visual: põe o material do jogo no GLB e pisca os olhos. Fica como filho "Corpo" de um personagem.
const SOMBREADO := preload("res://art/shaders/character.gdshader")
@export var modelo: PackedScene
@export var cor_palpebra := Color(0.9, 0.6, 0.45)
@export var altura := 0.0
const Rosto = preload("res://characters/face.gd")
var cara: Rosto
var material: ShaderMaterial
var esqueleto: Skeleton3D
var _falta := 2.0
var nivel := 0  # malha pronta; os adultos em fila começam em -1


## Os adultos em fila adiantam a carga; aqui a malha já veio com a cena.
func preparar_entrada() -> void:
	pass


func _ready() -> void:
	# O estúdio e as fotos da sala carregam o GLB diretamente.
	var adulto_id := modelo.resource_path.get_file().get_basename()
	if adulto_id in preload("res://characters/cast/measures.gd").RIG:
		var adulto: Node3D = load("res://characters/cast/adult.gd").new()
		adulto.id = adulto_id
		adulto.modelo = modelo
		add_child(adulto)
		esqueleto = adulto.esqueleto
		material = adulto.material
		cara = adulto.cara
		altura = adulto.altura
		return
	var m: Node3D = modelo.instantiate()
	m.rotation.y = PI  # os modelos olham para +Z; o jogo anda para -Z
	add_child(m)
	esqueleto = m.find_children("*", "Skeleton3D", true, false)[0]
	for n: Node in m.find_children("*", "MeshInstance3D", true, false):
		var malha := n as MeshInstance3D
		var base := malha.get_active_material(0) as BaseMaterial3D
		var novo := ShaderMaterial.new()
		var pintado:=OssosBussola.ual(esqueleto) or malha.find_blend_shape_by_name(&"piscar")>=0 or malha.find_blend_shape_by_name(&"dobra_canelaE")>=0
		novo.shader = preload("res://characters/painting.gdshader") if pintado else SOMBREADO
		novo.set_shader_parameter(&"mapa", base.albedo_texture)
		novo.set_shader_parameter(&"palpebra", cor_palpebra)
		if base.albedo_color != Color.WHITE: novo.set_shader_parameter(&"pele", base.albedo_color)  # o modelo traz a cor da sua pele
		malha.material_override = novo
		if material == null or not String(malha.name).begins_with("acessorio"):
			material = novo  # so o corpo pisca
		if malha.find_blend_shape_by_name(&"Flexao_E")>=0:
			preload("res://characters/ual_bending.gd").ligar(esqueleto,malha)
			if adulto_id == "menino":
				_forro_da_cintura(malha)
		if malha.find_blend_shape_by_name(&"dobra_canelaE")>=0:
			var dobras:=preload("res://characters/folds.gd").new()
			esqueleto.add_child(dobras)
			dobras.ligar(malha,m.find_children("*","AnimationPlayer",true,false).front())
		if malha.find_blend_shape_by_name(&"piscar")>=0:
			cara=preload("res://characters/face.gd").new(malha)
			add_child(cara)
			if cara._pintado: esqueleto.add_child(preload("res://characters/twist.gd").new())
	if cara:
		for malha: MeshInstance3D in m.find_children("*","MeshInstance3D",true,false):
			malha.lod_bias=.66
			malha.material_override.set_shader_parameter(&"macio",.29)
			malha.material_override.set_shader_parameter(&"borda",.14)
	for n: Node in m.find_children("*", "AnimationPlayer", true, false):
		var ap := n as AnimationPlayer
		for nome: StringName in ap.get_animation_list():
			ap.get_animation(nome).loop_mode = Animation.LOOP_NONE if (OssosBussola.ual(esqueleto) and nome in [&"rolar",&"salto_duplo",&"transpor",&"sentar"]) or nome in [&"saltar", &"pousar", &"acordar", &"pegar", &"comer"] else Animation.LOOP_LINEAR


# As duas peças terminam em alturas diferentes. Fechar apenas o interior,
# na região de sobreposição, usando a pele e a pintura originais da calça.
func _forro_da_cintura(corpo: MeshInstance3D) -> void:
	var pele := corpo.skin
	var b := {}
	for i in pele.get_bind_count():
		b[pele.get_bind_name(i)] = i
	const LADOS := 24
	var vertices := PackedVector3Array()
	var normais := PackedVector3Array()
	var uv := PackedVector2Array()
	var ossos := PackedInt32Array()
	var pesos := PackedFloat32Array()
	var indices := PackedInt32Array()
	for i in LADOS:
		var angulo := TAU * i / LADOS
		var normal := Vector3(sin(angulo), 0, cos(angulo))
		# Os dois anéis ficam embutidos. O de cima acompanha a inclinação
		# do cinto, o de baixo acompanha o quadril mesmo na corrida.
		vertices.append(Vector3(0, .619, .008) + normal * Vector3(.097, 0, .062))
		vertices.append(Vector3(0, .644, .010) + normal * Vector3(.077, 0, .076))
		for j in 2:
			normais.append(normal)
			uv.append(Vector2(.927 + .012 * normal.x, .339 + .004 * j))
			ossos.append_array(PackedInt32Array([b[&"pelvis"], b[&"spine_01"], b[&"spine_02"], 0]))
		pesos.append_array(PackedFloat32Array([.86, .135, .005, 0, .68, .30, .02, 0]))
		var a := i * 2
		var c := ((i + 1) % LADOS) * 2
		indices.append_array(PackedInt32Array([a, a + 1, c, c, a + 1, c + 1]))
	var dados := []
	dados.resize(Mesh.ARRAY_MAX)
	dados[Mesh.ARRAY_VERTEX] = vertices
	dados[Mesh.ARRAY_NORMAL] = normais
	dados[Mesh.ARRAY_TEX_UV] = uv
	dados[Mesh.ARRAY_BONES] = ossos
	dados[Mesh.ARRAY_WEIGHTS] = pesos
	dados[Mesh.ARRAY_INDEX] = indices
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dados)
	var forro := MeshInstance3D.new()
	forro.name = "Forro"
	forro.mesh = malha
	forro.skin = pele
	forro.skeleton = corpo.skeleton
	forro.material_override = corpo.material_override
	forro.transform = corpo.transform
	corpo.get_parent().add_child(forro)


func _process(delta: float) -> void:
	if cara: return
	_falta -= delta
	if _falta < -0.16:
		_falta = randf_range(1.6, 5.0) if randf() > 0.15 else 0.12
	material.set_shader_parameter(&"piscar", clampf(1.3 - absf(_falta + 0.08) / 0.055, 0.0, 1.0) if _falta < 0.0 else 0.0)

## Apoio da bandeja no espaço das palmas depois da pose e do ajuste dos pés.
func levar_bandeja(objeto: Node3D) -> void:
	var e := OssosBussola.id(esqueleto,"maoE")
	var d := OssosBussola.id(esqueleto,"maoD")
	var pe := OssosBussola.palma(esqueleto,"E",.172,.0225)
	var pd := OssosBussola.palma(esqueleto,"D",.172,.0225)
	var seguir := func():
		var a := esqueleto.get_bone_global_pose(e)*pe
		var b := esqueleto.get_bone_global_pose(d)*pd
		objeto.global_position = esqueleto.to_global((a+b)*.5)
	seguir.call()
	esqueleto.skeleton_updated.connect(seguir)
	var soltar := func():
		if is_instance_valid(esqueleto) and esqueleto.skeleton_updated.is_connected(seguir):
			esqueleto.skeleton_updated.disconnect(seguir)
	objeto.tree_exiting.connect(soltar,CONNECT_ONE_SHOT)
