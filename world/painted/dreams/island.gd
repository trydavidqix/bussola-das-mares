# Portado de Shadeland, Copyright (c) 2026 Shikhar, licenca MIT
extends "res://world/painted/island_base.gd"

var niveis: PackedFloat32Array

const COSTA = DIR+"dreams/"
const DADOS = COSTA+"data/"
var historia: Node
var montagem
var mico: Companheiro
var blocos: Array[MeshInstance3D] = []
var detalhe: PlaneMesh
var distante: PlaneMesh
var aerea := false
var _texturas: Dictionary = {}

func _ilha():
	chao = _material("chao")
	var imagem: Image = chao.get_shader_parameter("uHeightTex").get_image()
	imagem.convert(Image.FORMAT_RF)
	alturas = imagem.get_data().to_float32_array()
	var mapa := HeightMapShape3D.new()
	mapa.map_width = 1024
	mapa.map_depth = 1024
	mapa.map_data = alturas
	var corpo := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	forma.shape = mapa
	corpo.scale = Vector3(PASSO,1,PASSO)
	corpo.add_child(forma)
	add_child(corpo)
	# Blocos independentes para descartar o terreno fora da camera.
	detalhe = _plano(32,64,chao)
	for z in range(-240,241,32):
		for x in range(-240,241,32):
			var bloco := MeshInstance3D.new()
			bloco.mesh = detalhe
			bloco.position = Vector3(x,0,z)
			bloco.custom_aabb = AABB(Vector3(-17,-11,-17),Vector3(34,85,34))
			blocos.append(bloco)
			add_child(bloco)
	mar = _material("mar")
	var agua := MeshInstance3D.new()
	agua.name = "Mar"
	agua.mesh = _plano(360,360,mar)
	agua.material_override = mar
	agua.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	agua.custom_aabb = AABB(Vector3(-5000,-4,-5000),Vector3(10000,8,10000))
	add_child(agua)


func _material(nome: String) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	var arquivo: String = preload("res://art/shader_names.gd").FILES.get(nome,nome)+".gdshader"
	var origem := LOCAL if ResourceLoader.exists(LOCAL+arquivo) else DIR
	if nome in ["chao","rio"]: origem = DADOS
	mat.shader = load(origem+arquivo)
	if nome == "mar":
		var espuma := Shader.new()
		espuma.code = mat.shader.code.replace("// Foam: what it shades", """
  vec4 costao = textureLod(uRockTex, worldUV(p), 0.);
  float crista = bumps(p,1.65,fine)+.21*sin(shore.r*3.-uTime*1.9);
  f.cover = max(f.cover,(1.-smoothstep(.15,3.8,costao.r))*smoothstep(.22,.72,crista)*smoothstep(.3,.8,costao.a));
  // Foam: what it shades""")
		mat.shader = espuma
	for campo in mat.shader.get_shader_uniform_list():
		var k: String = campo.name
		if k.begins_with("u") and k.ends_with("Tex"):
			if not _texturas.has(k):
				for pasta in [DADOS,LOCAL,DIR]:
					if ResourceLoader.exists(pasta+k+".res"):
						_texturas[k] = load(pasta+k+".res")
						if k=="uHeightTex": _acertar_margens()
						break
			if _texturas.has(k): mat.set_shader_parameter(k, _texturas[k])
	return mat

# A mesma imagem alimenta o shader e o HeightMapShape3D.
func _acertar_margens():
	var mapa: Image = _texturas.uHeightTex.get_image()
	for v in range(584,629):
		for u in range(555,606):
			var z := (v-511.5)*PASSO
			var x := (u-511.5)*PASSO
			var d := absf(x-35.5)
			var peso := (1.-smoothstep(.85,3.8,absf(z-52.)))*smoothstep(2.,3.35,d)*(1.-smoothstep(6.7,10.,d))
			# Na volta do tronco a encosta noroeste precisa de uma transicao mais longa.
			if x < 31.:
				var recuo := maxf(0.,29.-x)*.8
				var rampa := (1.-smoothstep(1.,7.5,absf(52.-z)-recuo))*(1.-smoothstep(5.,13.,d))
				peso = lerpf(peso,rampa,smoothstep(-2.8,-.4,52.-z)*smoothstep(0.,2.,31.-x))
			var margem := 2.12+.48*(d-3.68)
			mapa.set_pixel(u,v,Color(lerpf(mapa.get_pixel(u,v).r,margem,peso),0,0))
	for v in range(752,788):
		for u in range(711,756):
			var z := (v-511.5)*PASSO
			var x := (u-511.5)*PASSO
			var peso := (1.-smoothstep(3.9,7.5,absf(x-111.)))*(1.-smoothstep(2.4,5.8,absf(z-129.)))
			mapa.set_pixel(u,v,Color(lerpf(mapa.get_pixel(u,v).r,13.55,peso),0,0))
	# Conservar o disco de combate e dar base aos apoios laterais.
	for v in range(314,404):
		for u in range(664,754):
			var raio := Vector2((u-511.5)*PASSO-98.8465,(v-511.5)*PASSO+75.824).length()
			var y := mapa.get_pixel(u,v).r
			if raio<21. and y>10.:
				mapa.set_pixel(u,v,Color(lerpf(10.,y,smoothstep(18.9,21.,raio)),0,0))
	_texturas.uHeightTex = ImageTexture.create_from_image(mapa)

func _detalhes():
	pedra = _material("pedra")
	var rochas = load(DADOS+"rochas.res").instantiate()
	for lote in rochas.get_children():
		lote.material_override = pedra
		# Afloramento na entrada do estreito. Deslocar visual e colisao juntos.
		var mm = lote.multimesh
		for i in mm.instance_count:
			var t = mm.get_instance_transform(i)
			if Vector2(t.origin.x-120.90,t.origin.z+4.04).length()<.09:
				t.origin.x += 2.1
				t.origin.y += altura(t.origin.x,t.origin.z)-altura(t.origin.x-2.1,t.origin.z)
				mm.set_instance_transform(i,t)
	add_child(rochas)
	_solidas(rochas)
	nuvens = _material("firmamento")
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
	# A primeira camada 2D recebe apenas o quadro 3D, antes de qualquer controle.
	camada.layer = -1
	acabamento = camada
	firmamento = fundo
	ar_livre = Environment.new()
	ar_livre.background_mode = Environment.BG_COLOR
	ar_livre.background_color = Color("beddeb")
	ar_livre.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_hora_do_ceu(0.)
	camada.add_child(folha)
	add_child(camada)

func afastar(fracao: float):
	montagem.get_node("Serra/Pedra").afastar(fracao)
	montagem.afastada = fracao >= .99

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
	var nevoa := MeshInstance3D.new()
	var tela := QuadMesh.new()
	tela.size = Vector2(11.,6.)
	var vapor := ShaderMaterial.new()
	vapor.shader = load(DADOS+"mist.gdshader")
	vapor.set_shader_parameter("tinta",rio.get_shader_parameter("uNoiseTex"))
	tela.material = vapor
	nevoa.mesh = tela
	nevoa.position = Vector3(-1.75,4.6,-67.35)
	nevoa.extra_cull_margin = 6.
	nevoa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(nevoa)
	var spray := MultiMeshInstance3D.new()
	var gotas := MultiMesh.new()
	gotas.transform_format = MultiMesh.TRANSFORM_3D
	var gota := QuadMesh.new()
	gota.size = Vector2(.055,.085)
	var reflexo := ShaderMaterial.new()
	reflexo.shader = load(DADOS+"drops.gdshader")
	gota.material = reflexo
	gotas.mesh = gota
	gotas.instance_count = 176
	for i in gotas.instance_count: gotas.set_instance_transform(i,Transform3D.IDENTITY)
	gotas.custom_aabb = AABB(Vector3(-6,-1,-5),Vector3(12,6,9))
	spray.multimesh = gotas
	spray.position = Vector3(-1.75,3.55,-66.8)
	spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(spray)

func _ready():
	# A base da praia evita o preload da vila, do cais e dos interiores da Inicial.
	montagem = load(COSTA+"assembly.gd").new()
	montagem.preparar()
	process_priority = 100
	msaa_anterior = get_viewport().msaa_3d
	mouse_anterior = Input.mouse_mode
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	_ilha()
	_detalhes()
	_vegetacao()
	_agua_doce()
	_lugares()
	_configurar_costa()
	montagem.name = "Lugares"
	add_child(montagem)
	_passeio()
	montagem.montar(self)
	hora(0.)


func _configurar_costa() -> void:
	# A tela cobre o quadro em clip space, independentemente do relevo.
	RenderingServer.instance_set_ignore_culling(firmamento.get_instance(),true)
	firmamento.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	# A mais de 150 m, um metro por celula preserva a silhueta da costa.
	distante = _plano(32,32,chao)


func _passeio() -> void:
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
	menino.position = marcas.beach.position+Vector3.UP*.1
	add_child(menino)
	camera = load("res://story/dream_camera.gd").new() if historia else CameraOrbital.new()
	camera.alvo = menino
	camera.deslocamento_alvo = Vector3(0,.95,0)
	camera.distancia_base = 2.5
	camera.distancia_min = 1.8
	add_child(camera)
	camera._guinada = -1.92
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

func _vegetacao():
	var mata = load(DADOS+"mata.res").instantiate()
	add_child(mata)
	_ajustar_palmeiras(mata)
	for lote in mata.get_children():
		if not lote is MultiMeshInstance3D: continue
		if lote.visibility_range_begin>=46: lote.visibility_range_end=530
		elif lote.visibility_range_begin==25: lote.visibility_range_end=97
		elif lote.visibility_range_begin==17: lote.visibility_range_end=54
		var chave: String = lote.get_meta("chave")
		if chave == "copa":
			# Libera o encontro da raiz com a margem em ambos os niveis de detalhe.
			var plantas = lote.multimesh
			for i in plantas.instance_count:
				var t = plantas.get_instance_transform(i)
				if Vector2(t.origin.x-60.81,t.origin.z-16.77).length()<.2:
					t.origin = Vector3(58.5,altura(58.5,19.5),19.5)
					plantas.set_instance_transform(i,t)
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


# Curvas de sky/time_of_day.gd para o passeio independente do Porto.
func hora(h: float):
	h = clampf(h,0.,2.)
	montagem.luzes.visible = h>1.6
	var tarde := smoothstep(0.,1.,h)
	var noite := smoothstep(1.,2.,h)
	iluminar(Color.WHITE.lerp(Color("ffce99"),tarde).lerp(Color("586fbb"),noite),
		Color.WHITE.lerp(Color("deabb0"),tarde).lerp(Color("597ac3"),noite),
		Color.WHITE.lerp(Color("ffc18c"),tarde).lerp(Color("415e97"),noite),h)
	sol_exterior.basis = Basis.from_euler(Vector3(-54,-132,0)*PI/180.).slerp(Basis.from_euler(Vector3(-.24,3.02,0)),tarde).slerp(Basis.from_euler(Vector3(-.42,-3.097,0)),noite)
	sol_exterior.light_color = Color("fff3dc").lerp(Color("ffc58d"),tarde).lerp(Color("91baff"),noite)
	sol_exterior.light_energy = lerpf(lerpf(.92,1.02,tarde),.42,noite)
	sol_exterior.shadow_opacity = 1.-smoothstep(1.46,2.,h)
	sol_exterior.shadow_enabled = h<2.
	menino.get_node("Corpo").material.set_shader_parameter("rebote",noite)

func _physics_process(_dt):
	if sozinha and menino:
		var u := clampi(roundi(menino.position.x/PASSO+511.5),0,1023)
		var v := clampi(roundi(menino.position.z/PASSO+511.5),0,1023)
		menino.nivel_agua = maxf(0,niveis[v*1024+u])

func _process(dt):
	super(dt)
	if not menino: return
	copa.set_shader_parameter("uFocus",chao.get_shader_parameter("uFocus"))
	for param in ["uTime","uCamPos","uCamFwd","uFocus","uScreen"]:
		rio.set_shader_parameter(param,chao.get_shader_parameter(param))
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
	if historia: return
	super(event)
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_P: afastar(0. if montagem.afastada else 1.)
		if event.keycode in [KEY_1,KEY_2,KEY_3]:
			hora(float(event.keycode-KEY_1))
