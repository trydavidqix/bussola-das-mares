extends RefCounted
## Mesma pintura das aves das Falésias. O nó olha para -Z como os atores do jogo.
static func criar(nome: String) -> Node3D:
	assert(nome in ["gaviao","hipocampo"])
	var caminho := "res://characters/final/" + nome + ".glb"
	var modelo: Node3D
	if ResourceLoader.exists(caminho,"PackedScene"):
		modelo = load(caminho).instantiate()
	else:
		var doc := GLTFDocument.new()
		var estado := GLTFState.new()
		var erro := doc.append_from_file(caminho,estado)
		if erro != OK:
			push_error("Falha ao ler " + caminho)
			return null
		modelo = doc.generate_scene(estado)
	var ator := Node3D.new()
	ator.name = nome
	ator.add_child(modelo)
	modelo.rotation.y = PI
	var pele := modelo.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://characters/painting.gdshader")
	mat.set_shader_parameter("mapa",pele.mesh.surface_get_material(0).albedo_texture)
	mat.set_shader_parameter("macio",.29)
	mat.set_shader_parameter("borda",.14)
	pele.material_override = mat
	pele.extra_cull_margin = .8
	var player := modelo.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
	for clipe in player.get_animation_list():
		if clipe != &"RESET": player.get_animation(clipe).loop_mode = Animation.LOOP_LINEAR
	player.playback_default_blend_time = .16
	player.play("pousado" if nome=="gaviao" else "parado")
	player.advance(0.)
	return ator
