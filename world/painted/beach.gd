# Portado de Shadeland, Copyright (c) 2026 Shikhar, licenca MIT
extends Node3D
const JOGO := preload("res://world/game.gd")
const DIR := "res://world/painted/"
## Falso quando outra cena traz o menino e a câmera.
var sozinha := true
var menino: Jogador
var camera: CameraOrbital
var alturas: PackedFloat32Array
var nuvens: ShaderMaterial
var pedra: ShaderMaterial
var mar: ShaderMaterial
var chao: ShaderMaterial
var msaa_anterior: int
var mouse_anterior: int
var tempo := 6.0
var distancia_foto := 0.0  # Zero acompanha o braco da camera orbital.

func _material(nome: String) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load(DIR+preload("res://art/shader_names.gd").FILES.get(nome,nome)+".gdshader")
	for item in mat.shader.get_shader_uniform_list():
		if item.name.begins_with("u") and item.name.ends_with("Tex"):
			mat.set_shader_parameter(item.name,load(DIR+item.name+".res"))
	return mat

func _plano(lado: float, divisoes: int, mat: Material) -> PlaneMesh:
	var plano := PlaneMesh.new()
	plano.size = Vector2.ONE*lado
	plano.subdivide_width = divisoes-1
	plano.subdivide_depth = divisoes-1
	plano.material = mat
	return plano

# Malha gerada com heightAt e rockOffset do shader desta costa.
# A borda coincide com o mapa original. Rebaixar apenas o miolo coberto
# para que o mapa antigo nao bloqueie as reentrancias do rochedo.
func _recortar_escarpas() -> PackedFloat32Array:
	var textura: Texture2D = chao.get_shader_parameter("uHeightTex")
	var arquivo := textura.resource_path.get_base_dir().path_join("escarpas.res")
	if not ResourceLoader.exists(arquivo): return alturas
	var relevo: ConcavePolygonShape3D = load(arquivo)
	var rocha := StaticBody3D.new()
	rocha.name = "Escarpas"
	rocha.shape_owner_add_shape(rocha.create_shape_owner(rocha), relevo)
	add_child(rocha)
	var piso := alturas.duplicate()
	var recorte: PackedInt32Array = relevo.get_meta("recorte")
	for i in recorte: piso[i] = -12.0
	return piso

func _ilha():
	chao = _material("chao")
	var imagem: Image = chao.get_shader_parameter("uHeightTex").get_image()
	imagem.convert(Image.FORMAT_RF)
	alturas = imagem.get_data().to_float32_array()
	var mapa := HeightMapShape3D.new()
	mapa.map_width = 1024
	mapa.map_depth = 1024
	mapa.map_data = _recortar_escarpas()
	var corpo := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	forma.shape = mapa
	corpo.scale = Vector3(.25,1,.25)
	corpo.add_child(forma)
	add_child(corpo)
	# Blocos independentes para descartar o terreno fora da camera.
	var plano := _plano(16,32,chao)
	for z in range(-120,121,16):
		for x in range(-120,121,16):
			var bloco := MeshInstance3D.new()
			bloco.mesh = plano
			bloco.position = Vector3(x,0,z)
			bloco.custom_aabb = AABB(Vector3(-9,-11,-9),Vector3(18,34,18))
			add_child(bloco)
	mar = _material("mar")
	var agua := MeshInstance3D.new()
	agua.mesh = _plano(360,360,mar)
	agua.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	agua.custom_aabb = AABB(Vector3(-5000,-4,-5000),Vector3(10000,8,10000))
	add_child(agua)

func altura(x: float,z: float) -> float:
	var u := clampf(x*4+511.5,0,1022.999)
	var v := clampf(z*4+511.5,0,1022.999)
	var i := int(v)*1024+int(u)
	var f := u-floorf(u)
	return lerpf(lerpf(alturas[i],alturas[i+1],f),lerpf(alturas[i+1024],alturas[i+1025],f),v-floorf(v))

func _luz():
	var ceu := WorldEnvironment.new()
	var ambiente := Environment.new()
	ambiente.background_mode = Environment.BG_COLOR
	ambiente.background_color = Color("beddeb")
	ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiente.ambient_light_color = Color("d1dcff")
	ambiente.ambient_light_energy = .52
	ceu.environment = ambiente
	add_child(ceu)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-54,-132,0)
	sol.light_color = Color("fff3dc")
	sol.light_energy = .92
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 57
	sol.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	add_child(sol)

func _ready():
	process_priority = 100
	msaa_anterior = get_viewport().msaa_3d
	mouse_anterior = Input.mouse_mode
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	_ilha()
	_luz()
	_detalhes()
	var itens: Array = JSON.parse_string(FileAccess.get_file_as_string(DIR+"plants/items.json"))
	preload("res://world/painted/plants/plants.gd").criar(self, itens, altura)
	if not sozinha: return
	menino = Jogador.new()
	menino.name = "Menino"
	menino.add_child(JOGO._capsula(.24,1.2))
	menino.add_to_group(&"jogador")
	menino.nivel_agua = 0.
	menino.profundidade_nado = .72
	menino.altura_peito = .8
	menino.velocidade_andar = 2.6
	menino.velocidade_correr = 5.6
	menino.velocidade_planar_horizontal = 6.
	menino.velocidade_salto = 8.2
	menino.gravidade = 22.
	menino.floor_snap_length = .22
	menino.collision_mask |= 2
	JOGO.veste(menino,"res://characters/menino.glb",Color(.87,.55,.40),.65,1.39)
	menino.position = Vector3(54,altura(54,-20)+.03,-20)
	add_child(menino)
	camera = CameraOrbital.new()
	camera.alvo = menino
	camera.deslocamento_alvo = Vector3(0,.95,0)
	camera.distancia_base = 2.5
	camera.distancia_min = 1.8
	add_child(camera)
	camera._guinada = deg_to_rad(-38)
	camera.teletransportar()
	menino.referencia_camera = camera.camera
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _process(dt):
	tempo += dt
	var cam := get_viewport().get_camera_3d()
	if not cam or not menino: return
	var t := cam.get_global_transform_interpolated()
	var frente := -t.basis.z
	var dist := distancia_foto if distancia_foto > 0 else maxf(2.,t.origin.distance_to(menino.global_position+camera.deslocamento_alvo))
	var foco := t.origin+frente*dist
	var tamanho := get_viewport().get_visible_rect().size
	var proj := cam.get_camera_projection()
	# O eixo vertical da textura de tela e invertido em relacao ao WebGL.
	proj.y = -proj.y
	var vista := t.affine_inverse()
	nuvens.set_shader_parameter("uTime",tempo)
	for mat: ShaderMaterial in [chao,mar,pedra]:
		mat.set_shader_parameter("uTime",tempo)
		mat.set_shader_parameter("uCamPos",Vector4(t.origin.x,t.origin.y,t.origin.z,tempo))
		mat.set_shader_parameter("uCamFwd",Vector4(frente.x,frente.y,frente.z,tan(deg_to_rad(cam.fov*.5))))
		mat.set_shader_parameter("uFocus",Vector4(foco.x,foco.y,foco.z,dist))
		mat.set_shader_parameter("uScreen",Vector4(tamanho.x,tamanho.y,1./tamanho.x,1./tamanho.y))
	mar.set_shader_parameter("uLens",Vector4(cam.near,cam.far,tamanho.aspect(),0))
	mar.set_shader_parameter("uView",Projection(vista))
	mar.set_shader_parameter("uViewProj",proj*Projection(vista))
	# Grade em aneis, presa a celulas inteiras para evitar que a onda deslize.
	var passo := pow(2.,roundf(log(dist*.0085)/log(2.)))
	var centro := (foco+frente*dist*.35).snapped(Vector3.ONE*passo)
	mar.set_shader_parameter("uGrid",Vector3(centro.x,centro.z,passo))

func _detalhes():
	pedra = _material("pedra")
	var rochas = load(DIR+"rochas.res").instantiate()
	for lote in rochas.get_children():
		lote.material_override = pedra
	add_child(rochas)
	_solidas(rochas)
	nuvens = _material("ceu")
	var fundo := MeshInstance3D.new()
	var tela := QuadMesh.new()
	tela.size = Vector2(2,2)
	tela.material = nuvens
	fundo.mesh = tela
	fundo.custom_aabb = AABB(Vector3.ONE*-500,Vector3.ONE*1000)
	fundo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(fundo)

	var camada := CanvasLayer.new()
	var folha := ColorRect.new()
	folha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	folha.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	folha.material = _material("aguada")
	camada.add_child(folha)
	add_child(camada)

# palm.gdshader identifica a madeira com CUSTOM0.x == 0.
# Reutilizar os mesmos triangulos para todas as palmeiras do lote.
func tronco_palma(malha: Mesh) -> Shape3D:
	var dados := malha.surface_get_arrays(0)
	var pontos: PackedVector3Array = dados[Mesh.ARRAY_VERTEX]
	var partes: PackedFloat32Array = dados[Mesh.ARRAY_CUSTOM0]
	var indices: PackedInt32Array = dados[Mesh.ARRAY_INDEX]
	var faces := PackedVector3Array()
	for i in range(0, indices.size(), 3):
		if partes[indices[i]*4] != 0.: continue
		for j in 3: faces.append(pontos[indices[i+j]])
	var forma := ConcavePolygonShape3D.new()
	forma.set_faces(faces)
	return forma

# O cilindro liga o pe ao topo em linha reta e corta a curva das palmeiras.
# Identificar a instancia pela raiz, sem depender da ordem dos lotes da mata.
func _ajustar_palmeiras(mata: Node3D) -> void:
	var raizes := {}
	for corpo in mata.get_children():
		if not corpo is StaticBody3D: continue
		for no in corpo.get_children():
			if no is CollisionShape3D and no.shape is CylinderShape3D:
				var pe: Vector3 = corpo.transform * (no.transform * (Vector3.DOWN * no.shape.height * .5))
				raizes[Vector3i((pe * 1000.).round())] = no
	var formas := {}
	for lote in mata.get_children():
		if not lote is MultiMeshInstance3D or lote.visibility_range_begin > 0.: continue
		var mm: MultiMesh = lote.multimesh
		if not mm or not mm.mesh.resource_path.get_file().begins_with("palm"): continue
		if not formas.has(mm.mesh): formas[mm.mesh] = tronco_palma(mm.mesh)
		for i in mm.instance_count:
			var t: Transform3D = lote.transform * mm.get_instance_transform(i)
			var no: CollisionShape3D = raizes.get(Vector3i((t.origin * 1000.).round()))
			if no:
				no.shape = formas[mm.mesh]
				no.transform = no.get_parent().transform.affine_inverse() * t

# Os modelos de rocha podem vir com as faces voltadas para dentro.
# Corrigir a ordem dos vertices apenas na malha fisica.
func _faces_rocha(malha: Mesh) -> PackedVector3Array:
	var faces := malha.get_faces()
	var volume := 0.0
	for i in range(0, faces.size(), 3):
		volume += faces[i].dot(faces[i+2].cross(faces[i+1]))
	if volume < 0.0:
		for i in range(0, faces.size(), 3):
			var ponto := faces[i]
			faces[i] = faces[i+1]
			faces[i+1] = ponto
	return faces

func _solidas(rochas: Node3D):
	var corpo := StaticBody3D.new()
	add_child(corpo)
	for lote in rochas.get_children():
		var mm: MultiMesh = lote.multimesh
		var caixa := mm.mesh.get_aabb()
		var faces := _faces_rocha(mm.mesh)
		var convexa: Shape3D
		for i in mm.instance_count:
			var t: Transform3D = rochas.transform*lote.transform*mm.get_instance_transform(i)
			var pequena := caixa.size.length()*t.basis.get_scale().x < .9
			var tamanho := (t*caixa).size
			if pequena and tamanho[tamanho.max_axis_index()] <= .35: continue
			var no := CollisionShape3D.new()
			if pequena:
				if not convexa: convexa = mm.mesh.create_convex_shape(true, false)
				no.shape = convexa
				no.transform = t
			else:
				# O eixo vertical pode estar inclinado em relacao aos outros dois.
				# A fisica recebe os vertices transformados, sem perder o cisalhamento.
				var forma := ConcavePolygonShape3D.new()
				forma.set_faces(Transform3D(t.basis, Vector3.ZERO) * faces)
				no.shape = forma
				no.position = t.origin
			corpo.add_child(no)

func _exit_tree():
	get_viewport().msaa_3d = msaa_anterior
	Input.mouse_mode = mouse_anterior

func _unhandled_input(e: InputEvent):
	if not sozinha: return
	if e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			get_tree().quit()
	elif e is InputEventMouseButton and e.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
