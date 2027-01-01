extends Node
const Fauna := preload("res://world/painted/valley/animals.gd")
const Cena := preload("res://world/painted/valley/keepsake.gd")
const Seguimento := preload("res://world/painted/valley/tracking.gd")
const Eco := preload("res://world/painted/valley/echo.gd")
var mundo: Node3D
var j: Jogador
var bichos: Fauna
var tela := Legenda.new()
var eco := Eco.new()
var som := preload("res://world/painted/valley/call.gd").new()
var corte := Camera3D.new()
var patas: Node3D
var final: Cena
var etapa := ""
var tempo := 0.
var texto := 0.
var temporal := 0.
var partida := Vector3.ZERO
var em_cena := false
var chamando := 0.
var rumo := Vector3.FORWARD
var ultimo_giro := .0
const CLARAO := Color("ffedc8")
var origem_lente := Transform3D.IDENTITY
var origem_fov := 65.
var lado_encontro := 1.
var devolvendo := false
var lente: Seguimento

signal terminou(bagagem: Dictionary)
const TRECHOS := {"poca":"olhos","filhote":"subida","travessia":"trilha","chuva":"chuva","reencontro":"encontro","despertar":"abrigo"}
const SAVE := "user://primeiro_sonho.cfg"
var bagagem: Dictionary
var trecho := ""
var pad := false

# Montar também o abrigo durante a carga da ilha. Nenhuma entrada, relógio
# ou gravação do vale começa até a entrega da bagagem.
static func preparar(pai: Node) -> SubViewport:
	var previa := SubViewport.new()
	previa.size = Vector2i(64,64)
	previa.own_world_3d = true
	previa.process_mode = Node.PROCESS_MODE_DISABLED
	previa.render_target_update_mode = SubViewport.UPDATE_ONCE
	pai.add_child(previa)
	var vale = preload("res://world/painted/valley/valley.tscn").instantiate()
	vale.sonho = true
	vale.sozinha = false
	previa.add_child(vale)
	var cenas := Cena.new()
	previa.add_child(cenas)
	cenas.preparar(vale)
	vale.camera.camera.make_current()
	return previa

static func abrir(mochila: Dictionary, arvore: SceneTree, destino := "poca", previa: SubViewport = null) -> Node:
	var h = new()
	var vale
	if previa:
		var origem := previa.get_parent()
		if origem and "pad" in origem: h.pad = origem.pad
		vale = previa.get_child(0)
		h.final = previa.get_child(1)
		previa.remove_child(h.final)
		previa.remove_child(vale)
	else:
		vale = preload("res://world/painted/valley/valley.tscn").instantiate()
		vale.sonho = true
		vale.sozinha = false
	var anterior := arvore.current_scene
	if anterior:
		arvore.root.remove_child(anterior)
		anterior.queue_free()
	h.bagagem = mochila.duplicate(true)
	arvore.root.add_child(h)
	arvore.current_scene = h
	Entradas.garantir_acoes()
	Dupla._criar_acao(&"vale_pular",.2,[Dupla._botao_controle(JOY_BUTTON_B)])
	if not arvore.get_first_node_in_group(&"entradas"): h.add_child(Entradas.new())
	if previa:
		vale.msaa_anterior = arvore.root.msaa_3d
		vale.mouse_anterior = Input.mouse_mode
		arvore.root.msaa_3d = Viewport.MSAA_DISABLED
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	h.add_child(vale)
	h.iniciar(vale,destino)
	return h

static func continuar(arvore: SceneTree) -> Node:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE)!=OK: return null
	var onde: String = cfg.get_value("vale","trecho","")
	if onde not in TRECHOS: return null
	return abrir(cfg.get_value("vale","bagagem",{}),arvore,onde)

func _guardar(onde: String) -> void:
	trecho = onde
	var cfg := ConfigFile.new()
	cfg.set_value("vale","trecho",onde)
	cfg.set_value("vale","bagagem",bagagem)
	if get_tree().has_meta("campanha"):
		get_tree().get_meta("campanha").call({"vale":onde,"bagagem":bagagem})
		return
	if cfg.save(SAVE+".novo")!=OK or DirAccess.rename_absolute(ProjectSettings.globalize_path(SAVE+".novo"),ProjectSettings.globalize_path(SAVE))!=OK:
		push_warning("Falha ao salvar o sonho.")

func iniciar(v: Node3D, destino: String) -> void:
	SomDaCena.lugar("")
	mundo = v
	j = v.menino
	bichos = v.fauna
	lente = Seguimento.new(v.camera)
	bichos.mae.add_child(som)
	add_child(tela)
	tela.add_child(eco)
	add_child(corte)
	corte.environment = mundo.ar_livre
	corte.near = .024
	corte.fov = 65.
	corte.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	corte.set_cull_mask_value(2,false)
	patas = preload("res://world/painted/valley/patas.res").instantiate()
	corte.add_child(patas)
	patas.rotation = Vector3(-1.28,PI,0.)
	patas.position = Vector3(.0,-.202,-.278)
	for m: MeshInstance3D in patas.find_children("*","MeshInstance3D",true,false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tela.preto.color.a = 1.
	if final:
		add_child(final)
	else:
		final = Cena.new()
		add_child(final)
		final.preparar(mundo)
	# A sala já está montada e parada. Preparar sua luz e seus materiais
	# sem apresentar a imagem, antes de começar o relógio do sonho.
	if destino != "despertar" and DisplayServer.get_name() != "headless":
		final.sala.show()
		final.focar(0.)
		final.sala.camera.make_current()
		RenderingServer.force_draw(false, 0.)
		final.sala.hide()
	corte.make_current()
	tela.escurece(0.,.75)
	var locais := {"poca":Vector2(0,25.85),"filhote":Vector2(0,24.49),"travessia":Vector2(-.5,13),"chuva":Vector2(2,-7),"reencontro":Vector2(6,-21.71),"despertar":Fauna.PORTO}
	j.position = mundo.solo.ponto(locais[destino],.025)
	j.reset_physics_interpolation()
	mundo.camera.teletransportar()
	if destino!="poca":
		patas.hide()
		_seguir()
	if destino in ["reencontro","despertar"]:
		temporal = 1.
		mundo.chao.set_shader_parameter("apagou",1.)
	if destino=="despertar": _fechar_vale()
	_ir(TRECHOS[destino])
	if destino=="poca": _olhos()

func _fechar_vale() -> void:
	mundo.hide()
	mundo.process_mode = Node.PROCESS_MODE_DISABLED
	mundo.acabamento.hide()
	mundo.clima.chuva_som.stop()
	mundo.clima.trovao.stop()

func _ir(proxima: String) -> void:
	etapa = proxima
	if etapa in TRECHOS.values(): _guardar(TRECHOS.find_key(etapa))
	tempo = 0.
	texto = .0
	tela.diz("","")
	tela.objetivo("")
	em_cena = etapa in ["reflexo","vista","encontro","forja","abrigo"]
	j.set_physics_process(not em_cena and etapa!="fim")
	tela.pular.text = "Esc   Pular cena" if em_cena else ""
	if em_cena:
		j.velocity = Vector3.ZERO
		j.velocidade_plana = 0.
		partida = j.position
		if etapa in ["reflexo","vista","encontro"]:
			_guardar_lente()
			corte.global_transform = origem_lente
			corte.fov = origem_fov
			corte.make_current()
	match etapa:
		"olhos": tela.alvo.text = "Analógico   Aproxime-se da poça" if pad else "W A S D   Aproxime-se da poça"
		"reflexo":
			ultimo_giro = j.corpo.rotation.y
			bichos.tocar(bichos.bebe,"farejar",.6)
			_diz("Você","Eu virei um... filhotinho de dinossauro?!",4.4)
		"subida":
			patas.hide()
			_seguir()
			tela.preto.color = Color("201737")
			tela.escurece(.0,.42)
			tela.alvo.text = "Suba até o alto da trilha   •   Shift para correr"
		"vista":
			som.chamar()
			bichos.tocar(bichos.bebe,"olhar_em_volta",.67)
			_diz("Você","Esse som... É a mãe dele! Ele está perdido!",4.45)
		"trilha":
			_seguir()
			tela.alvo.text = "Siga as pegadas e atravesse o riacho"
		"chuva":
			j.velocidade_correr = 1.94
			tela.alvo.text = "Continue pela trilha"
		"voz":
			_diz("Você","A chuva apagou as pegadas! Só sobrou a voz dela...",4.1)
			tela.alvo.text = "Siga as ondas do chamado   •   E para responder"
			j.velocidade_correr = 2.45
			eco.ativo = true
			som.chamar()
		"encontro":
			eco.ativo = false
			som.stop()
			eco.queue_redraw()
			lado_encontro = -1. if origem_lente.origin.x<Fauna.PORTO.x-1. else 1.
			ultimo_giro = j.corpo.rotation.y
			bichos.tocar(bichos.mae,"acolher",1.14)
		"forja":
			_fechar_vale()
			final.forja()
			final.sala.camera.make_current()
			_clarear()
			_diz("Papai","Mesmo no escuro, filho, escuta o que você conhece.",4.55)
		"abrigo":
			final.acordar(mundo,corte)
			_clarear()
			_diz("Mico","Ei... Você estava falando dormindo. Tudo bem?",3.18)
		"fim":
			tela.preto.color.a = 0.
			if get_tree().has_meta("apos_sonho"):
				set_physics_process(false)
				bagagem.peixe = true
				terminou.connect(get_tree().get_meta("apos_sonho").bind(get_tree()),CONNECT_DEFERRED | CONNECT_ONE_SHOT)
			else:
				final.cartao(tela)
			terminou.emit(bagagem)

func _diz(quem: String, fala: String, segundos: float) -> void:
	texto = segundos
	tela.diz(quem,fala)

func _seguir() -> void:
	mundo.camera.teletransportar()
	devolvendo = etapa=="trilha"
	if devolvendo: _guardar_lente()
	else:
		corte.global_transform = lente.seguir(0.)
		corte.fov = mundo.camera.camera.fov
	mundo.clima.fechar_espelho()
	corte.set_cull_mask_value(2,true)

func _guardar_lente() -> void:
	var ativa := get_viewport().get_camera_3d()
	origem_lente = ativa.global_transform
	origem_fov = ativa.fov

# Usa a câmera que o jogador realmente deixou, inclusive quando veio de lado.
func _viajar(destino: Transform3D, abertura: float, segundos: float) -> void:
	var u := smoothstep(.0,segundos,tempo)
	corte.global_transform = origem_lente.interpolate_with(destino,u)
	corte.fov = lerpf(origem_fov,abertura,u)

func _clarear() -> void:
	tela.preto.color = CLARAO
	tela.escurece(.0,.85)

func _olhos() -> void:
	var espelho := etapa=="reflexo"
	var ponto := j.position + Vector3(0,.94,-.19).rotated(Vector3.UP,mundo.camera.rotation.y)
	var alvo: Vector3 = mundo.solo.ponto(Vector2(0,23.),.12)
	if espelho:
		var delta_p := alvo-j.position
		j.angulo_frente = lerp_angle(ultimo_giro,atan2(-delta_p.x,-delta_p.z),smoothstep(.0,.48,tempo))
		j.corpo.rotation.y = j.angulo_frente
		var foco := Transform3D(Basis.IDENTITY,alvo+Vector3(.0,1.23,1.08))
		_viajar(foco.looking_at(alvo+Vector3.BACK*.32),65.,1.16)
	else:
		corte.global_position = ponto
		var perto := 1.-smoothstep(1.38,2.85,Vector2(j.position.x,j.position.z-23.).length())
		corte.rotation = Vector3(lerpf(-.22,-.57,perto),mundo.camera.rotation.y,0.)
	var recolhe := smoothstep(.0,.82,tempo) if espelho else .0
	patas.position.y = -.202-.004*recolhe+.005*sin(4.5*tempo)+.004*minf(1.,j.velocidade_plana)*sin(13.*tempo)
	patas.position.z = -.278+.019*recolhe
	patas.basis = Basis(Vector3.BACK,-.13+.021*sin(tempo*3.1))*Basis(Vector3.UP,PI)*Basis(Vector3.RIGHT,-1.28)
	mundo.clima.refletir(j,corte)

func _input(e: InputEvent) -> void:
	if e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value)>.2):
		pad = true
	elif e is InputEventKey or e is InputEventMouseButton:
		pad = false

func _physics_process(dt: float) -> void:
	if not mundo: return
	if etapa=="fim":
		tempo += dt
		if tempo>6. or (tempo>1.5 and (Input.is_action_just_pressed("agir") or Input.is_action_just_pressed("ui_accept"))):
			set_physics_process(false)
			get_tree().change_scene_to_file.call_deferred("res://menu/demo.tscn" if get_tree().has_meta("campanha") else "res://story/first_dream_menu.tscn")
		return
	tempo += dt
	var esc := Input.is_action_just_pressed(&"ui_cancel") or Input.is_action_just_pressed(&"vale_pular")
	tela.pular.text = ("B   Pular cena" if pad else "Esc   Pular cena") if em_cena else ""
	if etapa=="subida": tela.alvo.text = "Suba até o alto da trilha   •   " + ("B" if pad else "Shift") + " para correr"
	if etapa=="voz": tela.alvo.text = "Siga as ondas do chamado   •   " + ("X" if pad else "E") + " para responder"
	var agir := Input.is_action_just_pressed(&"agir")
	if texto>0.:
		texto -= dt
		if texto<=0.: tela.diz("","")
	if chamando>0.: chamando -= dt
	var p := Vector2(j.position.x,j.position.z)
	var dist := p.distance_to(Vector2(0,23.))
	if etapa in ["subida","trilha","chuva","voz"]:
		var destino := lente.seguir(dt)
		# Na descida do platô, manter a linha de visão acima da lombada.
		var subida := .92*smoothstep(4.,6.,p.y)*(1.-smoothstep(8.,11.,p.y))
		if subida>0.:
			destino.origin.y += subida
			destino.basis *= Basis(Vector3.RIGHT,-.21*subida)
		if devolvendo:
			_viajar(destino,mundo.camera.camera.fov,.94)
			if tempo>=.94: devolvendo = false
		else: corte.global_transform = destino
		mundo.clima.refletir(j,corte,false)
	if etapa in ["chuva","voz","encontro"]:
		temporal = minf(1.,temporal+dt/4.2)
		mundo.clima.chuva(temporal,mundo)
		mundo.chao.set_shader_parameter("apagou",smoothstep(.15,.92,temporal))
	match etapa:
		"olhos":
			_olhos()
			if dist<2.1: tela.alvo.text = "X   Olhe o reflexo" if pad else "E   Olhe o reflexo"
			else: tela.alvo.text = "Analógico   Aproxime-se da poça" if pad else "W A S D   Aproxime-se da poça"
			if (dist<=2.1 and agir) or dist<1.46:
				_ir("reflexo")
		"reflexo":
			_olhos()
			if tempo>4.68: tela.preto.color = Color(Color("201737"),smoothstep(4.68,5.1,tempo))
			if esc or tempo>5.1: _ir("subida")
		"subida":
			if p.y<13.7 and j.is_on_floor(): _ir("vista")
		"vista":
			var u := smoothstep(0.,5.9,tempo)
			var foco := Transform3D(Basis.IDENTITY,partida+Vector3(-.84+2.35*u,1.32+1.76*u,1.09-u*.47))
			_viajar(foco.looking_at(Vector3(-5.3+11.5*u,6.6-2.7*u,-16.)),66.,1.08)
			if esc or tempo>6.7: _ir("trilha")
		"trilha":
			if p.y< -6.8 and j.is_on_floor(): _ir("chuva")
		"chuva":
			if temporal>=1.: _ir("voz")
		"voz":
			var d := Fauna.PORTO-p
			som.guiar(dt,agir)
			rumo = Vector3(d.x,0,d.y).normalized()
			eco.orientar(mundo.camera,rumo,tempo,d.length())
			if agir and chamando<=.0:
				if j.velocidade_plana<.22:
					bichos.tocar(bichos.bebe,"chamar")
					chamando = 1.5
				eco.responder(tempo)
			if d.length()<1.48 and j.is_on_floor(): _ir("encontro")
		"encontro":
			var pe: Vector3 = mundo.solo.ponto(Fauna.PORTO) - Vector3.BACK*.057
			var u := smoothstep(0.,1.15,tempo)
			var dir := pe-partida
			var direcao := lerp_angle(ultimo_giro,atan2(-dir.x,-dir.z),smoothstep(.0,.16,tempo))
			j.corpo.rotation.y = lerp_angle(direcao,0.,smoothstep(.86,1.33,tempo))
			j.position = partida.lerp(pe,clampf(tempo/1.15,0.,1.))
			j.position.y = mundo.altura(j.position.x,j.position.z)
			if tempo>=1.15 and tempo-dt<1.15: bichos.tocar(bichos.bebe,"chamar",1.)
			var foco := Transform3D(Basis.IDENTITY,pe+Vector3(lado_encontro*(4.5-.85*u),1.61,.3-1.6*u))
			_viajar(foco.looking_at(pe+Vector3(0,1.4,-1.34)),47.,1.12)
			if tempo>=2.12 and tempo-dt<2.12:
				bichos.tocar(bichos.mae,"baixar_focinho",1.,.51)
				bichos.tocar(bichos.bebe,"parado")
			if tempo>4.35: tela.preto.color = Color(CLARAO,smoothstep(4.35,5.25,tempo))
			if esc or tempo>=5.25: _ir("forja")
		"forja":
			final.focar(tempo)
			if tempo>4.58: tela.preto.color.a = smoothstep(4.58,5.4,tempo)
			if esc or tempo>=5.4: _ir("abrigo")
		"abrigo":
			final.despertar(tempo,corte)
			if tempo>=3.37 and tempo-dt<3.37: _diz("Você","Tudo. Eu sei o que preciso fazer agora.",3.27)
			if tempo>=6.78 and tempo-dt<6.78: _diz("Você","Eu vou encontrar meu pai.",3.)
			if esc or tempo>=10.3: _ir("fim")
	if etapa not in ["forja","abrigo","fim"]:
		bichos.mover(j,dt,em_cena,chamando>0.,etapa=="encontro" and tempo<1.15)
