# Portado de Shadeland, Copyright (c) 2026 Shikhar, licenca MIT
extends "res://world/painted/starting_island/island.gd"

const COSTA = DIR+"city/"
const DADOS = COSTA+"data/"
var campanha := false
var mico: Companheiro
var porto := preload("res://world/painted/city/harbour.gd").new()
var blocos: Array[MeshInstance3D] = []
var detalhe: PlaneMesh
var distante: PlaneMesh
var aerea := false
var _hora_inicial := 0.0
var _texturas: Dictionary = {}

func _material(nome: String) -> ShaderMaterial:
	# A praia chama _material ao criar cada malha. Na campanha os dois
	# programas exclusivos da baía já foram preparados em quadros separados.
	if nome == "chao" and chao: return chao
	if nome == "mar" and mar: return mar
	var mat := ShaderMaterial.new()
	var arquivo: String = preload("res://art/shader_names.gd").FILES.get(nome,nome)+".gdshader"
	mat.shader = load((LOCAL if ResourceLoader.exists(LOCAL+arquivo) else DIR)+arquivo)
	if nome == "chao":
		var piso := Shader.new()
		piso.code = mat.shader.code.replace("// O barro claro", """
  float vila = smoothstep(.13,.83,terreno.a+.14*(lump.g-.5))*smoothstep(.05,.46,g.y);
  if (vila>.001) {
    vec3 laje = texture(lajes,p/8.).rgb;
    vec3 terra = mix(ocre,vec3(.76,.58,.41),.58);
    terra = mix(terra,vec3(.52,.63,.31),smoothstep(.50,.75,lump.g*.6+tuft.r*.4)*.68);
    c = mix(c,mix(terra,laje*1.12,batido)*cloudShade(p),vila);
  }
  // As lajes das duas rampas continuam sob a linha da água.
  float borda = min(abs(p.y-40.),abs(p.y-48.));
  if (p.x > -69. && p.x < -59. && borda < 2.45) {
    vec2 uv = mix(vec2(p.x,vWorld.y),p,smoothstep(.35,.8,n.y));
    c = texture(lajes,uv/8.).rgb*1.12*cloudShade(p);
  }
  // O barro claro""")
		piso.code = piso.code.replace("varying vec3 vWorld;", "uniform sampler2D lajes : filter_linear_mipmap_anisotropic, repeat_enable;\nvarying vec3 vWorld;")
		piso.code = piso.code.replace("vec3(1.0),ATTENUATION);", "vec3(1.0),ATTENUATION); else DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * max(dot(NORMAL,LIGHT),0.) / PI;")
		mat.shader = piso
		mat.set_shader_parameter("lajes",load(DADOS+"lajes.res"))
	if nome == "mar":
		# O canal livre da textura de espraiamento guarda a máscara de recifes.
		var agua := Shader.new()
		agua.code = mat.shader.code.replace("// Foam: what it shades", """
  float recife = textureLod(uRunTex, worldUV(p), 0.0).a;
  float coral = bumps(p, 1.65, fine);
  c = mix(c, c*vec3(0.52,0.78,0.70)+vec3(0.025,0.11,0.064), recife*(0.32+0.65*coral));
  float baia = 1.-smoothstep(41.,62.,length(p-vec2(-101.,40.)));
  c = mix(c,c*vec3(.78,1.02,1.)+vec3(.035,.099,.058),baia*.73);
  f.cover *= 1.-.94*baia;
  f.shadow *= 1.-.94*baia;
  float ponta = 1.-smoothstep(-193.,-156.,p.x);
  float rendas = smoothstep(0.29,0.75,coral+0.25*sin(shore.r*3.2-uTime*1.9));
  f.cover = max(f.cover,ponta*rendas*(1.0-smoothstep(0.4,4.0,abs(shore.r))));
  // Foam: what it shades""")
		# Na malha distante, o espraiamento da praia formava pontas entre as rampas.
		agua.code = agua.code.replace("vWorld = vec3(xz.x, y, xz.y);", """
  float rampa = 1.-smoothstep(10.,15.,distance(xz,vec2(-63.,44.)));
  vWorld = vec3(xz.x, mix(y,uWave.x,rampa), xz.y);""")
		agua.code = agua.code.replace("Swash s = swashAt(p, ground);", """
  Swash s = swashAt(p, ground);
  s.depth = mix(s.depth,uWave.x-ground,1.-smoothstep(10.,15.,distance(p,vec2(-63.,44.))));""")
		mat.shader = agua
	for campo in mat.shader.get_shader_uniform_list():
		var k: String = campo.name
		if k.begins_with("u") and k.ends_with("Tex"):
			if not _texturas.has(k):
				for pasta in [DADOS,LOCAL,DIR]:
					if ResourceLoader.exists(pasta+k+".res"):
						_texturas[k] = load(pasta+k+".res")
						break
			if _texturas.has(k): mat.set_shader_parameter(k, _texturas[k])
	return mat

func _solidas(originais: Node3D):
	originais.free()
	var rochas = load(DADOS+"rochas.res").instantiate()
	for lote in rochas.get_children():
		lote.material_override = pedra
	add_child(rochas)
	super(rochas)

func _agua_doce():
	rio = _material("rio")
	var agua := MeshInstance3D.new()
	agua.mesh = load(DADOS+"rio.res")
	agua.material_override = rio
	agua.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(agua)
	var imagem: Image = load(DADOS+"uWaterTex.res").get_image()
	imagem.convert(Image.FORMAT_RF)
	niveis = imagem.get_data().to_float32_array()

func _ready():
	# Monta somente o exterior pintado, sem a vila e os interiores da Inicial.
	sozinha = false
	vila = self
	if campanha:
		# A Chegada chama montar_costa durante a transição. Não processar
		# câmera ou nível de água até concluir a preparação dos materiais.
		set_process(false)
		set_physics_process(false)
		return
	if DisplayServer.get_name() == "headless":
		super()
		_configurar_costa()
		_passeio()
		return
	# O passeio usa as mesmas etapas da campanha. Só soltar o menino
	# depois de assentar o braço da câmera e recolher a carta.
	var modo := process_mode
	process_mode = PROCESS_MODE_DISABLED
	var carta := Carregando.new()
	add_child(carta)
	carta.mostra(true, true)
	await montar_costa(carta)
	menino.process_mode = PROCESS_MODE_DISABLED
	process_mode = modo
	await get_tree().physics_frame
	await get_tree().physics_frame
	await carta.some()
	carta.queue_free()
	menino.process_mode = PROCESS_MODE_INHERIT


func montar_costa(carta: Carregando = null) -> void:
	if chao: return
	# Mesmas etapas da praia, separadas por quadros de desenho. Pode
	# haver vários passos da física entre dois quadros em uma carga fria.
	process_priority = 100
	msaa_anterior = get_viewport().msaa_3d
	mouse_anterior = Input.mouse_mode
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	await get_tree().process_frame
	var recursos: Array[Resource] = []
	if carta:
		var arquivos := ResourceLoader.list_directory(DADOS)
		for nome in arquivos:
			if not nome.ends_with(".res"): continue
			recursos.append(load(DADOS + nome))
			carta.anda(.32 * recursos.size() / arquivos.size())
			carta.pulsa()
	chao = _material("chao")
	await get_tree().process_frame
	mar = _material("mar")
	await get_tree().process_frame
	_ilha()
	await get_tree().process_frame
	_detalhes()
	await get_tree().process_frame
	if carta: carta.acompanha(_vegetacao, 2000, .36, .50)
	else: _vegetacao()
	await get_tree().process_frame
	_agua_doce()
	_lugares()
	_configurar_costa()
	if carta:
		var tela := get_viewport()
		var anterior := tela.disable_3d
		tela.disable_3d = true
		carta.acompanha(_passeio.bind(carta), 3800, .52, .94)
		tela.disable_3d = anterior
		carta.preparar(camera.camera, true)
		await RenderingServer.frame_post_draw
		return
	set_process(true)
	set_physics_process(true)
	await get_tree().process_frame
	await _montar_porto()


func _configurar_costa() -> void:
	sozinha = true
	# A mais de 150 m, um metro por celula preserva a silhueta da costa.
	for bloco in get_children():
		if bloco is MeshInstance3D and bloco.mesh is PlaneMesh and bloco.mesh.material == chao:
			blocos.append(bloco)
	# A tela cobre o quadro em clip space, independentemente do relevo.
	RenderingServer.instance_set_ignore_culling(firmamento.get_instance(),true)
	firmamento.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	detalhe = blocos[0].mesh
	distante = _plano(32,32,chao)


func _passeio(carta: Carregando = null) -> void:
	_luz()
	sol_exterior = find_children("*","DirectionalLight3D",false,false)[0]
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
	menino.position = Vector3(-57.3,1.69,43)
	add_child(menino)
	camera = CameraOrbital.new()
	camera.alvo = menino
	camera.deslocamento_alvo = Vector3(0,.95,0)
	camera.distancia_base = 2.5
	camera.distancia_min = 1.8
	add_child(camera)
	camera._guinada = .47
	menino.angulo_frente = camera._guinada
	menino.corpo.rotation.y = camera._guinada
	camera.teletransportar()
	menino.referencia_camera = camera.camera
	camera.camera.environment = ar_livre
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	mico=Companheiro.new()
	mico.name="Mico"
	mico.add_child(JOGO._capsula(.16,.6))
	mico.jogador=menino
	mico.encaixe_costas=JOGO._encaixe(menino.get_node("Corpo"),&"peito",Vector3(0,.63,.19))
	mico.altura_quadril=.22
	mico.velocidade_andar=2.6
	mico.velocidade_correr=6.4
	mico.velocidade_passear=1.1
	mico.distancia_lado=.9
	mico.distancia_atras=.5
	mico.velocidade_salto=7.6
	mico.gravidade=22
	JOGO.veste(mico,"res://characters/mico.glb",Color(.42,.28,.27),.21,.45)
	mico.position=menino.position+Vector3(.58,.1,.32)
	add_child(mico)
	mico.camera=camera.camera
	camera.braco.add_excluded_object(mico.get_rid())
	if carta: carta.preparar(camera.camera)
	_montar_porto()

func _montar_porto():
	var cidade := preload("res://world/painted/city/builder.gd").new()
	cidade.name = "Cidade"
	add_child(cidade)
	cidade.montar(self)
	if campanha: await get_tree().process_frame
	porto.name = "VidaDoPorto"
	add_child(porto)
	porto.janelas(cidade)
	if campanha: await get_tree().process_frame
	porto.povoar(self, campanha)
	porto.atracar(campanha)
	porto.preparar_luzes(cidade)
	hora(_hora_inicial)

# As raízes expostas também recebem o pé pelo verso na descida.
func tronco_palma(malha: Mesh) -> Shape3D:
	var forma := super(malha) as ConcavePolygonShape3D
	forma.backface_collision = true
	return forma

# Em tree*1, o tronco e as raízes são os componentes que nascem abaixo do solo.
# A copa é separada e continua atravessável.
func _madeira(malha: Mesh) -> PackedInt32Array:
	var dados := malha.surface_get_arrays(0)
	var v: PackedVector3Array = dados[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = dados[Mesh.ARRAY_TEX_UV]
	var ix: PackedInt32Array = dados[Mesh.ARRAY_INDEX]
	var madeira := PackedInt32Array()
	var inicio := 0
	var limite := 0
	var ultimo := -1
	var enterrado := false
	for i in range(0, ix.size(), 3):
		if uv[ix[i]].x > 0. or uv[ix[i]].y > .5: break
		limite = i+3
		if ix[i] > ultimo:
			if enterrado: madeira.append_array(ix.slice(inicio, i))
			inicio = i
			enterrado = false
		for k in 3:
			var indice := ix[i+k]
			ultimo = maxi(ultimo, indice)
			if v[indice].y < 0.: enterrado = true
	if enterrado: madeira.append_array(ix.slice(inicio, limite))
	return madeira

# Deformação fixa de plants/canopy.gdshader, sem a oscilação do vento.
func _tronco(vertices: PackedVector3Array, ix: PackedInt32Array, escala: float, semente: float) -> PackedVector3Array:
	var own := Vector4(91.7,53.3,137.9,71.1)*semente
	own -= own.floor()
	var arvore := smoothstep(2.4,3.4,escala)
	var curva := Vector2(sin(own.z*40.+1.57),sin(own.z*40.))*arvore*.34*own.w
	var variacao := arvore*1.1*(fposmod(semente*29.9,1.)-.5)
	var fim := 0
	for indice in ix: fim = maxi(fim,indice)
	var v := vertices.slice(0,fim+1)
	for i in v.size():
		var p := v[i]
		var h := clampf(p.y,0.,1.)
		var mult := 1.+variacao*(h-.6)*h
		p.x = p.x*(.8+.42*own.x)*mult+curva.x*h*sqrt(h)
		p.z = p.z*(.8+.42*own.y)*mult+curva.y*h*sqrt(h)
		p.y += arvore*(own.z-.5)*.7*h*(1.-h)
		v[i] = p
	var faces := PackedVector3Array()
	faces.resize(ix.size())
	for i in ix.size(): faces[i] = v[ix[i]]
	return faces

func _ajustar_arvores(mata: Node3D) -> void:
	var raizes := {}
	for corpo in mata.get_children():
		if not corpo is StaticBody3D: continue
		for no in corpo.get_children():
			if no is CollisionShape3D and no.shape is CylinderShape3D:
				var pe: Vector3 = corpo.transform * (no.transform * (Vector3.DOWN * no.shape.height * .5))
				raizes[Vector2(pe.x,pe.z)] = no
	var modelos := {}
	for lote in mata.get_children():
		if not lote is MultiMeshInstance3D or lote.visibility_range_begin > 0.: continue
		var mm: MultiMesh = lote.multimesh
		if not mm or not mm.mesh.resource_path.get_file().begins_with("tree"): continue
		if not modelos.has(mm.mesh):
			modelos[mm.mesh] = [mm.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX], _madeira(mm.mesh)]
		var modelo: Array = modelos[mm.mesh]
		if modelo[1].is_empty(): continue
		for i in mm.instance_count:
			var t: Transform3D = lote.transform * mm.get_instance_transform(i)
			var no: CollisionShape3D = raizes.get(Vector2(t.origin.x,t.origin.z))
			if not no: continue
			var forma := ConcavePolygonShape3D.new()
			forma.backface_collision = true
			forma.set_faces(_tronco(modelo[0],modelo[1],t.basis.x.length(),mm.get_instance_custom_data(i).b))
			no.shape = forma
			no.transform = no.get_parent().transform.affine_inverse() * t


func _vegetacao():
	var mata = load(DADOS+"mata.res").instantiate()
	add_child(mata)
	_ajustar_palmeiras(mata)
	_ajustar_arvores(mata)
	for lote in mata.get_children():
		if not lote is MultiMeshInstance3D: continue
		if lote.visibility_range_begin>=25: lote.visibility_range_end=520
		var chave: String = lote.get_meta("chave")
		if chave == "copa":
			lote.material_override = mata._material("copa","copa")
			continue
		if not chave in mata._materiais:
			var palma := _material("palma")
			palma.set_shader_parameter("uHead",lote.get_meta("topo"))
			palma.set_shader_parameter("uSupple",lote.get_meta("flexao"))
			mata._materiais[chave] = palma
		lote.material_override = mata._materiais[chave]
	var campo = load(DADOS+"erva.res").instantiate()
	for lote in campo.get_children():
		var corte = mini(80,int(lote.visibility_range_end)-10)
		var chave = "erva"+str(corte)
		corte = {20:17,54:39,80:57}[corte]
		lote.visibility_range_end = corte+9
		if not mata._materiais.has(chave):
			mata._materiais[chave] = _material("erva")
		var m: ShaderMaterial = mata._materiais[chave]
		m.set_shader_parameter("alcance",corte)
		lote.material_override = m
	mata.add_child(campo)
	var flores := MeshInstance3D.new()
	flores.mesh = load(DADOS+"flores.res")
	flores.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flores)
	copa = mata._materiais["copa"]
	# As copas usam o mesmo programa da praia com as cores desta ilha.
	var programa := Shader.new()
	programa.code = copa.shader.code.replace(DIR+"island.gdshaderinc",LOCAL+"island.gdshaderinc")
	copa.shader = programa
	folhagem.assign(mata._materiais.values())

func _lugares():
	_marcar_lugares(COSTA)


func luz_do_dia(_h: float, _fora: bool):
	pass

# Curvas de sky/time_of_day.gd para o passeio independente do Porto.
func hora(h: float):
	if not menino:
		_hora_inicial = h
		return
	h = clampf(h,0.,2.)
	var tarde := smoothstep(0.,1.,h)
	var noite := smoothstep(1.,2.,h)
	porto.hora(noite)
	_hora_do_ceu(h)
	iluminar(Color.WHITE.lerp(Color("ffce99"),tarde).lerp(Color("586fbb"),noite),
		Color.WHITE.lerp(Color("deabb0"),tarde).lerp(Color("597ac3"),noite),
		Color.WHITE.lerp(Color("ffc18c"),tarde).lerp(Color("415e97"),noite),h)
	sol_exterior.basis = Basis.from_euler(Vector3(-54,-132,0)*PI/180.).slerp(Basis.from_euler(Vector3(-.24,3.02,0)),tarde).slerp(Basis.from_euler(Vector3(-.42,-3.097,0)),noite)
	sol_exterior.light_color = Color("fff3dc").lerp(Color("ffc58d"),tarde).lerp(Color("91baff"),noite)
	sol_exterior.light_energy = lerpf(lerpf(.92,1.02,tarde),.42,noite)
	sol_exterior.shadow_opacity = 1.-smoothstep(1.46,2.,h)
	sol_exterior.shadow_enabled = h<2.
	menino.get_node("Corpo").material.set_shader_parameter("rebote",noite)

func _process(dt):
	if campanha:
		acabamento.visible = is_visible_in_tree()
		var atual := get_viewport().get_camera_3d()
		if atual and acabamento.visible: atual.environment = ar_livre
	super(dt)
	# Manter a tela do céu à frente da câmera, inclusive olhando para leste.
	var vista := get_viewport().get_camera_3d()
	if vista:
		var alto := vista.global_position.y > (140. if aerea else 150.)
		if aerea != alto:
			aerea = alto
			for bloco in blocos:
				bloco.mesh = distante if alto else detalhe
		firmamento.global_transform = vista.global_transform.translated_local(Vector3(0,0,-8))


func _unhandled_input(event: InputEvent):
	if campanha: return
	super(event)
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_1,KEY_2,KEY_3]:
			hora(float(event.keycode-KEY_1))
