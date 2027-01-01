# Portado de Shadeland, Copyright (c) 2026 Shikhar, licenca MIT
extends "res://world/painted/island_base.gd"

var _rever_luz := true
var vila
var niveis: PackedFloat32Array
var em_agua_doce := false

func _material(nome: String) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	var arquivo: String = preload("res://art/shader_names.gd").FILES.get(nome,nome)+".gdshader"
	mat.shader = load((LOCAL if ResourceLoader.exists(LOCAL+arquivo) else DIR)+arquivo)
	for campo in mat.shader.get_shader_uniform_list():
		var k: String = campo.name
		if k.begins_with("u") and k.ends_with("Tex"):
			var pasta := LOCAL if ResourceLoader.exists(LOCAL+k+".res") else DIR
			mat.set_shader_parameter(k,load(pasta+k+".res"))
	return mat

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
	corpo.scale = Vector3(PASSO,1,PASSO)
	corpo.add_child(forma)
	add_child(corpo)
	# Blocos independentes para descartar o terreno fora da camera.
	var plano := _plano(32,64,chao)
	for z in range(-240,241,32):
		for x in range(-240,241,32):
			var bloco := MeshInstance3D.new()
			bloco.mesh = plano
			bloco.position = Vector3(x,0,z)
			bloco.custom_aabb = AABB(Vector3(-17,-11,-17),Vector3(34,60,34))
			add_child(bloco)
	mar = _material("mar")
	var agua := MeshInstance3D.new()
	agua.name = "Mar"
	agua.mesh = _plano(360,360,mar)
	agua.material_override = mar
	agua.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	agua.custom_aabb = AABB(Vector3(-5000,-4,-5000),Vector3(10000,8,10000))
	add_child(agua)


func _ready():
	process_priority = 100
	msaa_anterior = get_viewport().msaa_3d
	mouse_anterior = Input.mouse_mode
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	_ilha()
	if sozinha: _luz()
	_detalhes()
	_vegetacao()
	_agua_doce()
	_lugares()
	if not sozinha: return
	vila=preload("res://world/painted/starting_island/village/village.gd").new()
	add_child(vila)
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
	menino.position = Vector3(69.35,altura(69.35,24)+.03,24)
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
	vila.ligar()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _detalhes():
	pedra = _material("pedra")
	var rochas = load(LOCAL+"rochas.res").instantiate()
	for lote in rochas.get_children():
		lote.material_override = pedra
	add_child(rochas)
	_solidas(rochas)
	nuvens = _material("ceu" if sozinha else "firmamento")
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
	if not sozinha:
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

func _vegetacao():
	var itens: Array = JSON.parse_string(FileAccess.get_file_as_string(LOCAL+"items.json"))
	var mata = preload("res://world/painted/plants/plants.gd").criar(self,itens.filter(preload("res://world/painted/starting_island/village/street.gd").livre),altura)
	# O montador da praia acrescenta por último a erva gravada daquela costa.
	mata.get_child(-1).free()
	_ajustar_palmeiras(mata)
	for chave in mata._materiais:
		if chave == "copa": continue
		var m: ShaderMaterial = mata._materiais[chave]
		m.shader = load(LOCAL+("grass" if chave.begins_with("erva") else "palm")+".gdshader")
		m.set_shader_parameter("uHeightTex",chao.get_shader_parameter("uHeightTex"))
	var campo = load(LOCAL+"erva.res").instantiate()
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

func iluminar(sol: Color, ambiente: Color, ceu: Color, hora := 0.0) -> void:
	if not sozinha: _hora_do_ceu(hora)
	for m: ShaderMaterial in [chao,pedra,rio,mar] + folhagem:
		m.set_shader_parameter("luz_sol",Vector3(sol.r,sol.g,sol.b))
		m.set_shader_parameter("luz_ambiente",Vector3(ambiente.r,ambiente.g,ambiente.b))
		m.set_shader_parameter("luz_ceu",Vector3(ceu.r,ceu.g,ceu.b))

func _hora_do_ceu(h: float) -> void:
	hora_exterior = h
	_rever_luz = true
	if h >= 1.: vila.luz_do_dia(h,false)
	chao.set_shader_parameter("noite",smoothstep(1.,2.,h))
	nuvens.set_shader_parameter("hora",h)
	mar.set_shader_parameter("hora_pintada",h)
	var tarde := smoothstep(0.,1.,h)
	var noite := smoothstep(1.,2.,h)
	ar_livre.ambient_light_color = Color("d1dcff").lerp(Color("edb9ae"),tarde).lerp(Color("91b5fa"),noite)
	ar_livre.ambient_light_energy = lerpf(lerpf(.52,.46,tarde),.34,noite)
	ar_livre.glow_enabled = h > .5
	ar_livre.glow_intensity = smoothstep(.5,1.3,h)*.48
	ar_livre.glow_hdr_threshold = 1.0

func _acabamento_externo() -> void:
	var cam := get_viewport().get_camera_3d()
	var fora: bool = is_visible_in_tree() and not vila.dentro and cam != null and (cam.environment == null or cam.environment == ar_livre)
	var mudou := acabamento.visible != fora
	acabamento.visible = fora
	firmamento.visible = fora
	if cam and fora and cam.environment != ar_livre: cam.environment = ar_livre
	if cam and not fora and cam.environment == ar_livre: cam.environment = null
	if not sol_exterior or (not mudou and not _rever_luz): return
	_rever_luz = false
	vila.luz_do_dia(hora_exterior,fora)
	# O relogio continua a guardar os valores da vila nos interiores.
	var tarde := smoothstep(0.,1.,hora_exterior)
	var noite := smoothstep(1.,2.,hora_exterior)
	var cor := Color("fff3dc") if fora else Color(1.,.94,.80)
	sol_exterior.light_color = cor.lerp(Color("ffc58d"),tarde).lerp(Color("91baff") if fora else Color("81b6e0"),noite)
	sol_exterior.light_energy = lerpf(lerpf(.92 if fora else 1.25,1.02,tarde),.42 if fora else .216,noite)
	sol_exterior.shadow_blur = 1. if fora else 1.4

func _lugares():
	for d in JSON.parse_string(FileAccess.get_file_as_string(LOCAL+"places.json")):
		var lugar := Marker3D.new()
		lugar.name = d.name
		lugar.set_meta("id",d.id)
		lugar.position = Vector3(d.x,altura(d.x,d.z),d.z)
		add_child(lugar)
		marcas[d.id]=lugar

func _agua_doce():
	rio = _material("rio")
	var agua := MeshInstance3D.new()
	agua.mesh = load(LOCAL+"rio.res")
	agua.material_override = rio
	agua.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(agua)
	var imagem: Image = load(LOCAL+"uWaterTex.res").get_image()
	imagem.convert(Image.FORMAT_RF)
	niveis = imagem.get_data().to_float32_array()

func _nivel_doce(p: Vector3) -> float:
	var u := clampi(roundi(p.x/PASSO+511.5),0,1023)
	var v := clampi(roundi(p.z/PASSO+511.5),0,1023)
	return niveis[v*1024+u]

func nivel_agua_em(p: Vector3) -> float:
	var nivel := _nivel_doce(to_local(p))
	if sozinha or nivel > 0.0: return maxf(0,nivel)
	var ondas = vila.get_node_or_null("Mar/Ondas")
	return ondas.nivel(p) if ondas else menino.nivel_agua

func _physics_process(_dt):
	if not menino or not menino.can_process() or not menino.is_physics_processing(): return
	if not sozinha and (vila.dentro or not vila.exterior.is_visible_in_tree()): return
	# Na campanha, fora do rio e do lago vale a altura calculada por Ondas.
	var nivel := _nivel_doce(menino.position)
	em_agua_doce = nivel > 0.0
	if sozinha or em_agua_doce: menino.nivel_agua = maxf(0,nivel)

func _process(dt):
	if not sozinha:
		visible = vila.exterior.visible or vila.dentro
		_acabamento_externo()
	super(dt)
	if not menino: return
	copa.set_shader_parameter("uFocus",chao.get_shader_parameter("uFocus"))
	for param in ["uTime","uCamPos","uCamFwd","uFocus","uScreen"]:
		rio.set_shader_parameter(param,chao.get_shader_parameter(param))
