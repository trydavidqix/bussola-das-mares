# Portado de Shadeland, Copyright (c) 2026 Shikhar, licenca MIT
extends "res://world/painted/starting_island/island.gd"

const COSTA = DIR+"lighthouse/"
var panorama := false
var campanha := false
var mico: Companheiro

func _material(nome: String) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	var arquivo: String = preload("res://art/shader_names.gd").FILES.get(nome,nome)+".gdshader"
	mat.shader = load((LOCAL if ResourceLoader.exists(LOCAL+arquivo) else DIR)+arquivo)
	if nome == "mar":
		# O canal livre da textura de espraiamento guarda a máscara de recifes.
		var agua := Shader.new()
		agua.code = mat.shader.code.replace("// Foam: what it shades", """
  float recife = textureLod(uRunTex, worldUV(p), 0.0).a;
  float coral = bumps(p, 1.65, fine);
  c = mix(c, c*vec3(0.52,0.78,0.70)+vec3(0.025,0.11,0.064), recife*(0.32+0.65*coral));
  float azul = 1.0-smoothstep(8.0,23.0,length(p-vec2(53.8,-77.3)));
  c = mix(c,c*vec3(0.33,0.51,0.87),azul*0.84);
  float ponta = 1.0-smoothstep(14.0,31.0,length(p-vec2(112.0,69.0)));
  float rendas = smoothstep(0.29,0.75,coral+0.25*sin(shore.r*3.2-uTime*1.9));
  f.cover = max(f.cover,ponta*rendas*(1.0-smoothstep(0.4,4.0,abs(shore.r))));
  // Foam: what it shades""")
		mat.shader = agua
	for campo in mat.shader.get_shader_uniform_list():
		var k: String = campo.name
		if k.begins_with("u") and k.ends_with("Tex"):
			for pasta in [COSTA,LOCAL,DIR]:
				if ResourceLoader.exists(pasta+k+".res"):
					mat.set_shader_parameter(k,load(pasta+k+".res"))
					break
	return mat

func _solidas(originais: Node3D):
	originais.free()
	var rochas = load(COSTA+"rochas.res").instantiate()
	for lote in rochas.get_children():
		lote.material_override = pedra
	add_child(rochas)
	super(rochas)

func _agua_doce():
	# A lagoa comunica com o oceano. O ciclo herdado atualiza um material de rio.
	rio = ShaderMaterial.new()

func _physics_process(_dt):
	pass

func _ready():
	if panorama:
		_silhueta()
		_lugares()
		_edificios()
		luz_do_dia(2.,false)
		return
	# Monta somente o exterior pintado, sem a vila e os interiores da Inicial.
	sozinha = false
	vila = self
	super()
	sozinha = true
	if not campanha: _luz()
	if not campanha: sol_exterior = find_children("*","DirectionalLight3D",false,false)[0]
	for bloco in get_children():
		if bloco is MeshInstance3D and bloco.mesh is PlaneMesh and bloco.name != &"Mar":
			bloco.custom_aabb.size.y = 68
	_edificios()
	if campanha:
		var porta := Marker3D.new()
		porta.name = "porta"
		porta.position = marcas.tower.position + Vector3(-3.85,1,0)
		add_child(porta)
		acabamento.visible = visible
		if visible: hora(2.)
		return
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
	menino.position = Vector3(9,.86,72)
	add_child(menino)
	camera = CameraOrbital.new()
	camera.alvo = menino
	camera.deslocamento_alvo = Vector3(0,.95,0)
	camera.distancia_base = 2.5
	camera.distancia_min = 1.8
	add_child(camera)
	camera._guinada = 0.0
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
	hora(0.)

func _vegetacao():
	var mata = load(COSTA+"mata.res").instantiate()
	add_child(mata)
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
	var campo = load(COSTA+"erva.res").instantiate()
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
	copa = mata._materiais["copa"]
	# As copas usam o mesmo programa da praia com as cores desta ilha.
	var programa := Shader.new()
	programa.code = copa.shader.code.replace(DIR+"island.gdshaderinc",LOCAL+"island.gdshaderinc")
	copa.shader = programa
	folhagem.assign(mata._materiais.values())

func _lugares():
	_marcar_lugares(COSTA)


class Conjunto extends IlhaFarol:
	func _ready():
		var grupo = load(COSTA+name.to_lower()+".res").instantiate()
		add_child(grupo)
		# A folha da porta se move e tem corpo proprio.
		for parte in grupo.get_children():
			if parte is MeshInstance3D and parte.name != &"Vidro":
				parte.create_trimesh_collision()
		match name:
			&"Torre":
				_criar_corpo_porta()
				_colisao_torre_oca()
				_vidro_malha = grupo.get_node("Vidro")
				_vidro_malha.material_override = _vidro_malha.material_override.duplicate()
				_criar_luz_e_feixe()
				_feixe_interno.material_override.set_shader_parameter("intensidade",.84)
				_feixe_externo.material_override.set_shader_parameter("intensidade",.37)
				var escada := _novo_corpo("Escada")
				var pontos := PackedVector3Array()
				for x in [-1.05,1.05]:
					for p in [Vector3(x,0,5.85),Vector3(x,1,4.05)]:
						pontos.append(OBRA.TORRE_POS+p)
						pontos.append(OBRA.TORRE_POS+p-Vector3.UP*1.1)
				_add_convexo(escada,pontos)
				_add_caixa(escada,OBRA.TORRE_POS+Vector3(0,.5,3.7),Vector3(2.24,1,.74))
			&"Casa":
				_colisao_casinha()
				_add_caixa(_novo_corpo("Alicerce"),Vector3(.85,5.06,-5.27),Vector3(4.65,2.77,.76))
			&"Cais":
				_colisao_atracadouro()
				_add_caixa(_novo_corpo("Encontro"),Vector3(5.5,.9,8.65),Vector3(2.9,.5,1.5))

var torre: Conjunto
var rebates: Array[OmniLight3D] = []

func _lote(tipo: String, destino: Vector3, origem: Vector3, giro := 0.) -> Conjunto:
	var lote := Conjunto.new()
	lote.set_meta(&"pintada",true)
	lote.name = tipo
	lote.rotation.y = giro
	lote.position = destino-lote.basis*origem
	add_child(lote)
	if panorama:
		for corpo in lote.find_children("*","StaticBody3D",true,false):
			corpo.process_mode = PROCESS_MODE_DISABLED
	var luz := OmniLight3D.new()
	luz.position = destino+Vector3(-1,4,4)
	luz.light_color = Color("ffdda6")
	luz.omni_attenuation = .42
	luz.omni_range = 9
	add_child(luz)
	rebates.append(luz)
	return lote

func _edificios():
	torre = _lote("Torre",marcas.tower.position,IlhaFarol.OBRA.TORRE_POS,-PI/2.)
	_lote("Casa",Vector3(71,7.65,46),IlhaFarol.OBRA.CASINHA_POS,-.87)
	_lote("Cais",Vector3(9,.74,66),Vector3(5.5,1.15,7.9))

func luz_do_dia(h: float, fora: bool):
	for luz in rebates:
		luz.light_energy = .78*(1.-smoothstep(0.,1.,h)) if fora else 0.

# Curvas de sky/time_of_day.gd para o passeio independente do Porto.
func hora(h: float):
	h = clampf(h,0.,2.)
	var tarde := smoothstep(0.,1.,h)
	var noite := smoothstep(1.,2.,h)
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
	luz_do_dia(h,true)
	torre.luz_acesa = h>=1.


func _process(dt):
	if panorama:
		_atualizar_vista()
		return
	if campanha:
		acabamento.visible = is_visible_in_tree()
		var cam := get_viewport().get_camera_3d()
		if cam and acabamento.visible: cam.environment = ar_livre
	super(dt)
	# Manter a tela do céu à frente da câmera, inclusive olhando para leste.
	var vista := get_viewport().get_camera_3d()
	if vista:
		firmamento.global_position = vista.global_position-vista.global_basis.z*8.

# Uma só malha no horizonte. A altura e a pintura usam coordenadas da ilha,
# a transformação da cena orienta a costa e os edifícios no canal.
func _silhueta() -> void:
	chao = _material("chao")
	var programa := Shader.new()
	programa.code = chao.shader.code.replace("+MODEL_MATRIX[3].xyz","").replace("-MODEL_MATRIX[3].xyz","")
	chao.shader = programa
	var imagem: Image = chao.get_shader_parameter("uHeightTex").get_image()
	imagem.convert(Image.FORMAT_RF)
	alturas = imagem.get_data().to_float32_array()
	var terra := MeshInstance3D.new()
	terra.mesh = _plano(320,320,chao)
	terra.custom_aabb = AABB(Vector3(-165,-12,-165),Vector3(330,68,330))
	add_child(terra)
	pedra = _material("pedra")
	var rochas = load(COSTA+"rochas.res").instantiate()
	for lote in rochas.get_children():
		lote.material_override = pedra
		lote.visibility_range_end = 0
	add_child(rochas)
	process_priority = 101

func _atualizar_vista() -> void:
	var cam := get_viewport().get_camera_3d()
	if not cam or not is_visible_in_tree(): return
	var t := cam.get_global_transform_interpolated()
	for mat: ShaderMaterial in [chao,pedra]:
		for chave in ["luz_sol","luz_ambiente","luz_ceu","uTime","uScreen","uFocus","noite"]:
			mat.set_shader_parameter(chave,vila.ilha.chao.get_shader_parameter(chave))
		var pos := to_local(t.origin) if mat == chao else t.origin
		var frente := global_basis.inverse()*-t.basis.z if mat == chao else -t.basis.z
		mat.set_shader_parameter("uCamPos",Vector4(pos.x,pos.y,pos.z,0))
		mat.set_shader_parameter("uCamFwd",Vector4(frente.x,frente.y,frente.z,tan(deg_to_rad(cam.fov*.5))))

func _unhandled_input(e: InputEvent):
	if not campanha and not panorama: super(e)

func _exit_tree():
	if not panorama: super()
