extends Node3D
const Trilha = preload("res://music/music.gd")
## Entrada do jogo: a carta de carregamento, a vila viva com o titulo, as configuracoes, e a viagem que comeca ou continua.
signal pronto
const PORTO := "res://world/harbour.tscn"
const HISTORIA := "res://story/opening.tscn"
const TINTAS := "res://world/village/painting/tintas.res"
## Abrir primeiro as dependências pesadas. Cada grupo ficava inteiro
## no mesmo quadro quando a vila ou o roteiro o carregava por preload.
const GUIOES: Array[String] = [
	"res://player/player.gd", "res://world/game.gd", "res://world/village/soil.gd",
	"res://world/kit/kit.gd", "res://world/kit/props.gd", "res://world/loose_items/loose_items.gd",
	"res://world/village/woods.gd", "res://world/vegetation/grove.gd", "res://world/vegetation/meadow.gd",
	"res://world/city/townhouse_kit.gd", "res://world/kit/village_kit.gd", "res://world/village/hillside.gd",
	"res://story/mess_pieces.gd", "res://world/village/attic.gd", "res://world/village/bedroom.gd",
	"res://effects/ground.gd", "res://world/village/village.gd", "res://world/city/city.gd",
	"res://world/lighthouse/build_lighthouse.gd", "res://world/lighthouse/lighthouse_island.gd", "res://world/reef/reef.gd",
	"res://wildlife/wildlife.gd", "res://world/painted/starting_island/village/village.gd", "res://world/harbour.gd",
	"res://fishing/fishing.gd", "res://sailing/chart.gd", "res://player/book/book.gd",
	"res://world/dad_workshop/room.gd", "res://world/dad_workshop/workshop.gd", "res://party/party.gd",
	"res://story/arrival.gd", "res://story/smithy.gd", "res://story/preparations.gd",
	"res://story/whale.gd", "res://story/clues.gd", "res://story/return_home.gd",
	"res://story/sea.gd", "res://story/morning.gd", "res://story/transform.gd",
	"res://story/opening.gd",
]
## Os corpos sao lidos do disco noutro fio, antes de serem precisos: guardados aqui, a montagem nao para para os ler
const GENTE: Array[String] = ["menino", "mico", "mae", "pai", "avo-cozinheira", "avo-pescador"]
const NOS := {PORTO: 1341, HISTORIA: 1506}  ## quantos nos nascem ao montar cada cena, para o barquinho andar certo
const HORA := .4  ## sol a comecar a descer: cores vivas e luz morna
const LOGO := Vector2(2400, 940)
const DISCO := Vector2(1440.35, 374.0)  ## centro da bussola no titulo
## Na beira do pier: o menino com as pernas para a agua, o Caju de cocoras ao lado, como no barco
const SENTADO := {&"coluna": Vector3(0, 1, .02), &"coxaE": Vector3(.20, -.08, 1), &"canelaE": Vector3(.04, -1, .16), &"coxaD": Vector3(-.20, -.08, 1), &"canelaD": Vector3(-.04, -1, .06), &"bracoE": Vector3(.50, -1, -.12), &"antebracoE": Vector3(.16, -1, .22), &"bracoD": Vector3(-.50, -1, -.12), &"antebracoD": Vector3(-.16, -1, .22)}
const VIGIA := {&"coluna": Vector3(0, 1, .30), &"coxaE": Vector3(.35, -.2, 1), &"canelaE": Vector3(.05, -1, -.7), &"coxaD": Vector3(-.35, -.2, 1), &"canelaD": Vector3(-.05, -1, -.7), &"bracoE": Vector3(.24, -1, .42), &"antebracoE": Vector3(.04, -1, .30), &"bracoD": Vector3(-.24, -1, .42), &"antebracoD": Vector3(-.04, -1, .30)}
var viagem := Viagem.new()
var ajustes := Ajustes.new()
var carta := Carregando.new()
var config := Configuracoes.new()
var historia: Node3D
var fundo: Node3D
var _previa: Node3D
var _hora_menu: Node
var _camera_menu := {}
var _leituras: Array[String] = []
var passeio: Passeio
var beira: Array[Ator] = []
var tela := CanvasLayer.new()
var titulo := Control.new()
var agulha := Sprite2D.new()
var caixa := HBoxContainer.new()
var comecar := Opcao.new("Começar")
var continuar := Opcao.new("Continuar")
var configurar := Opcao.new("Configurações")
var sair := Opcao.new("Sair")
var certeza := Label.new()
var falhou := false
var _certeza := false
var _abrindo := false
var _montando := false
var _lendo := false
var _pedido := ""
var _ligados := {}
var _guioes: Array[Resource] = []
var _guardados := {}
var _giro := -2.4
var _vel := 0.0


func _ready() -> void:
	for opcao in [comecar,continuar,configurar,sair]:
		opcao.pressed.connect(func(): SomDaCena.tocar("confirmar"))
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; get_viewport().disable_3d = true
	_botoes(true); add_child(ajustes); add_child(viagem); tela.layer = 100; add_child(tela); _interface(); add_child(carta); _entra()


func _exit_tree() -> void:
	Trilha.limpar()
	SomDaCena.limpar()
	get_viewport().disable_3d = false; _botoes(false)
	for caminho in _leituras:
		ResourceLoader.load_threaded_get(caminho)
	_leituras.clear()
	# Quem sai na carta ou no título também precisa encerrar o pedido em curso.
	if not _pedido.is_empty():
		ResourceLoader.load_threaded_get(_pedido)
		_pedido = ""


## O Godot nao liga o A e o B do controle aos menus. So valem aqui: na viagem estes botoes sao saltar e correr.
func _botoes(sim: bool) -> void:
	for a: StringName in _ligados: InputMap.action_erase_event(a, _ligados[a])
	_ligados.clear()
	if not sim: return
	for q: Array in [[&"ui_accept", JOY_BUTTON_A], [&"ui_cancel", JOY_BUTTON_B]]:
		var e := InputEventJoypadButton.new(); e.button_index = q[1]; e.device = -1
		if not InputMap.action_has_event(q[0], e): InputMap.action_add_event(q[0], e); _ligados[q[0]] = e


## Separar o primeiro desenho 3D, o brilho e o céu da vila.
## A câmera do passeio ainda não se move e usa o ambiente normal ao sair.
func _preparar_ceu() -> void:
	if DisplayServer.get_name() == "headless": return
	var cam := passeio.cameras[0]
	var ambiente := Environment.new()
	ambiente.background_mode = Environment.BG_COLOR
	ambiente.glow_enabled = true
	cam.environment = ambiente
	carta.preparar(cam)
	await get_tree().process_frame
	var mat := ShaderMaterial.new()
	mat.shader = load("res://wildlife/sky/horizon.gdshader")
	ambiente.sky = Sky.new()
	ambiente.sky.radiance_size = Sky.RADIANCE_SIZE_128
	ambiente.sky.sky_material = mat
	ambiente.background_mode = Environment.BG_SKY
	carta.preparar(cam)
	cam.environment = null


func _entra() -> void:
	_lendo = true
	await carta.preparar_papel()
	await carta.mostra(true, get_meta(&"voltando", false))
	# Com a carta opaca, desenhar os materiais do cenário à medida que surgem.
	# O passeio em si só começa a avançar quando o fundo estiver pronto.
	passeio = Passeio.new(); tela.add_child(passeio); tela.move_child(passeio, 0)
	passeio.set_process(false); ajustes.aplica(&"imagem")
	# So desenhar a vila completa, quando a camera ja estiver na posicao.
	passeio.telas[0].render_target_update_mode = SubViewport.UPDATE_ONCE
	await get_tree().process_frame
	await _preparar_ceu()
	await get_tree().process_frame
	# Os guioes compilam-se aqui, antes: quando outro fio os compila o Godot fica preso para sempre 9 vezes em 112 aberturas; assim, 0 em 96 (medido em 28/12)
	# A vila usa esta textura em vários edifícios. Ler só os dados fora do fio principal.
	if ResourceLoader.load_threaded_request(TINTAS) == OK:
		_pedido = TINTAS
		while ResourceLoader.load_threaded_get_status(TINTAS) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await get_tree().process_frame
		_guioes.append(ResourceLoader.load_threaded_get(TINTAS))
		_pedido = ""
	# Apenas dados importados, sem scripts. Sobrepor a leitura a compilacao.
	var dados := GENTE.map(_corpo)
	for nome in ["erva", "uShoreTex", "uSurfTex", "uRunTex", "uHeightTex", "uRockTex"]:
		dados.append("res://world/painted/starting_island/%s.res" % nome)
	# Espalhar também a entrega das malhas. Se todas chegarem juntas,
	# o envio à placa se soma à compilação do próximo script.
	var intervalo := maxi(1, GUIOES.size() / dados.size())
	var proximo := 0
	for i in maxi(GUIOES.size(), dados.size()):
		carta.pulsa()
		if i % intervalo == 0 and proximo < dados.size():
			var caminho: String = dados[proximo]
			proximo += 1
			if ResourceLoader.load_threaded_request(caminho) == OK:
				_leituras.append(caminho)
		if i < GUIOES.size(): _guioes.append(load(GUIOES[i]))
		carta.pulsa()
		await get_tree().process_frame
	while not _leituras.is_empty():
		var caminho := _leituras[0]
		while ResourceLoader.load_threaded_get_status(caminho) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await get_tree().process_frame
		_guardados[caminho] = ResourceLoader.load_threaded_get(caminho)
		_leituras.pop_front()
		carta.anda(.45 * _guardados.size() / dados.size())
	await _traz(PORTO, .5)
	await _traz(HISTORIA, .5)
	_lendo = false
	if _abrindo: return
	_montando = true
	_previa = _nova_historia(_guardados[HISTORIA])
	fundo = (_guardados[PORTO] as PackedScene).instantiate()
	_previa.porto = fundo
	_previa.add_child(fundo)
	carta.monta(self, _previa, NOS[PORTO], .5, .92, passeio.cameras[0])
	fundo.vila.process_mode = Node.PROCESS_MODE_DISABLED; fundo.vila.menino.hide(); fundo.vila.mico.hide(); _pier()
	_hora_menu = preload("res://wildlife/sky/time_of_day.gd").new()
	fundo.add_child(_hora_menu)
	_hora_menu.hora(fundo, HORA, 0.0)
	passeio.vila = fundo.vila
	fundo.vila.ilha.process_mode = Node.PROCESS_MODE_ALWAYS
	var guia: Camera3D = fundo.vila.camera.camera
	for campo in ["transform", "fov", "far", "physics_interpolation_mode", "environment"]:
		_camera_menu[campo] = guia.get(campo)
	guia.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	carta.preparar(passeio.cameras[0], true)
	passeio.telas[0].render_target_update_mode = SubViewport.UPDATE_ALWAYS
	passeio.set_process(true); ajustes.aplica(&"imagem"); await _assenta(); _montando = false
	if _abrindo: return
	# A abertura ja contem o porto mostrado no titulo.
	SomDaCena.lugar("mar_praia")
	Trilha.tocar("01-Agulha-e-Mare")
	titulo.modulate.a = 0.0; caixa.modulate.a = 0.0; titulo.show(); caixa.show(); _ativa(true); _foco()
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT); t.tween_property(titulo, "modulate:a", 1.0, 1.0).set_delay(.35); t.tween_property(titulo, "position:y", titulo.position.y, 1.2).from(titulo.position.y - 46.0).set_delay(.35); t.tween_property(caixa, "modulate:a", 1.0, .8).set_delay(1.0)
	carta.some()


static func _corpo(nome: String) -> String: return "res://characters/%s.glb" % nome


## Espera que o outro fio acabe de ler, mostrando quanto falta
func _traz(p: String, fim: float) -> PackedScene:
	if _guardados.has(p): return _guardados[p]
	if ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE: ResourceLoader.load_threaded_request(p)
	_pedido = p
	var q := []
	while ResourceLoader.load_threaded_get_status(p, q) == ResourceLoader.THREAD_LOAD_IN_PROGRESS: carta.anda(fim * (q[0] if not q.is_empty() else 0.0)); await get_tree().process_frame
	_guardados[p] = ResourceLoader.load_threaded_get(p)
	_pedido = ""
	carta.anda(fim); return _guardados[p]


## Primeiros quadros da vila, ainda tapados: e neles que a placa prepara as cores e as sombras
func _assenta() -> void:
	var bons := 0; var antes := Time.get_ticks_msec()
	for k in 90:
		await get_tree().process_frame; var agora := Time.get_ticks_msec(); bons = bons + 1 if agora - antes < 45 else 0; antes = agora; carta.anda(.92 + .07 * minf(k / 12.0, 1.0))
		if k > 10 and bons >= 5: return


## O menino e o Caju sentados no fim do pier, a olhar o mar
func _pier() -> void:
	for q: Array in [["menino", Color(.87, .55, .40), .65, Vector2(-9.75, 19.42), SENTADO, Vector3(.6, 0, 10)], ["mico", Color(.42, .28, .27), .21, Vector2(-10.3, 19.28), VIGIA, Vector3(2.2, 0, 10)]]:
		var a := Ator.criar(q[0], q[1], q[2]); fundo.add_child(a); var p: Vector3 = fundo.vila.ponto("dock",q[3].x,q[3].y); a.de_pe(p, p + fundo.vila.converter("dock",q[5],true)); a.posar(q[4])
		if q[0] == "mico": a.assenta()
		else: a.corpo.position.y = -a.corpo.esqueleto.get_bone_global_rest(OssosBussola.id(a.corpo.esqueleto, &"coxaE")).origin.y + .09
		beira.append(a)


func _interface() -> void:
	for q: Array in [[0.0, .46, .22, true], [.68, 1.0, .66, false]]:
		var g := GradientTexture2D.new(); g.fill_from = Vector2(0, 0); g.fill_to = Vector2(0, 1); g.width = 4; g.height = 256; g.gradient = Gradient.new(); var noite := Color(.03, .07, .14)
		g.gradient.set_color(0, Color(noite, q[2] if q[3] else 0.0)); g.gradient.set_color(1, Color(noite, 0.0 if q[3] else q[2])); var v := TextureRect.new(); v.texture = g; v.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; v.set_anchors_preset(Control.PRESET_FULL_RECT); v.anchor_top = q[0]; v.anchor_bottom = q[1]; v.mouse_filter = Control.MOUSE_FILTER_IGNORE; tela.add_child(v)
	titulo.set_anchors_preset(Control.PRESET_CENTER_TOP); titulo.mouse_filter = Control.MOUSE_FILTER_IGNORE; tela.add_child(titulo)
	var logo := Sprite2D.new(); logo.texture = preload("res://menu/art/logo.png"); logo.centered = false; logo.scale = Vector2.ONE * .485; logo.position = Vector2(LOGO.x * -.5 * .485, 46); logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; titulo.add_child(logo)
	agulha.texture = preload("res://menu/art/agulha.png"); agulha.position = DISCO; agulha.scale = Vector2.ONE * (468.5 / 640.0); agulha.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; logo.add_child(agulha)
	caixa.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE); caixa.offset_top = -148; caixa.offset_bottom = -58; caixa.alignment = BoxContainer.ALIGNMENT_CENTER; caixa.add_theme_constant_override(&"separation", 58); tela.add_child(caixa)
	for b: Opcao in _opcoes(): caixa.add_child(b)
	certeza.text = "Já tem uma viagem salva. Escolha de novo para apagar e recomeçar."; certeza.add_theme_font_override(&"font", preload("res://menu/font/garamond.ttf")); certeza.add_theme_font_size_override(&"font_size", 34); certeza.add_theme_color_override(&"font_color", Opcao.CREME); certeza.add_theme_color_override(&"font_outline_color", Color(Opcao.NOITE, .9)); certeza.add_theme_constant_override(&"outline_size", 8)
	certeza.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE); certeza.offset_top = -212; certeza.offset_bottom = -162; certeza.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; certeza.hide(); tela.add_child(certeza)
	config.ajustes = ajustes; tela.add_child(config); config.fechou.connect(_mostra_titulo.bind(true))
	continuar.disabled = viagem.le().is_empty(); continuar.visible = not continuar.disabled; sair.visible = not OS.has_feature("mobile")
	comecar.pressed.connect(_comeca); continuar.pressed.connect(_continuar); configurar.pressed.connect(_configura); sair.pressed.connect(func() -> void: get_tree().quit())
	comecar.focus_exited.connect(func() -> void: _certeza = false; certeza.hide())
	titulo.hide(); caixa.hide(); _ativa(false)


func _opcoes() -> Array:
	return [continuar, comecar, configurar, sair]


func _ativa(sim: bool) -> void:
	var vivos: Array[Opcao] = []
	for b: Opcao in _opcoes():
		b.focus_mode = Control.FOCUS_ALL if sim and b.visible else Control.FOCUS_NONE; b.mouse_filter = Control.MOUSE_FILTER_STOP if sim else Control.MOUSE_FILTER_IGNORE
		if b.visible and not b.disabled: vivos.append(b)
	for i in vivos.size(): vivos[i].focus_neighbor_left = vivos[i].get_path_to(vivos[i - 1]); vivos[i].focus_neighbor_right = vivos[i].get_path_to(vivos[(i + 1) % vivos.size()])


func _foco() -> void: (comecar if continuar.disabled else continuar).grab_focus()


func _configura() -> void: _mostra_titulo(false); config.abre()


func _mostra_titulo(sim: bool) -> void:
	_ativa(sim); certeza.hide(); var t := create_tween().set_parallel()
	for c: Control in [titulo, caixa]: t.tween_property(c, "modulate:a", 1.0 if sim else 0.0, .3)
	if sim: configurar.grab_focus()


## O menino balanca as pernas por cima da agua
func _pernas(t: float) -> void:
	var p := SENTADO.duplicate()
	for q: Array in [[&"canelaE", 0.0], [&"canelaD", 2.5]]: var v: Vector3 = SENTADO[q[0]]; v.z = .10 + sin(t * 2.2 + q[1]) * .24; p[q[0]] = v
	beira[0].pose.alvo = p


## A agulha do titulo procura a opcao escolhida
func _process(dt: float) -> void:
	if not titulo.visible or not tela.visible: return
	if not beira.is_empty(): _pernas(Time.get_ticks_msec() / 1000.0)
	var d := minf(dt, .05); var quer := 0.0
	for b: Opcao in _opcoes():
		if b.has_focus(): var p := b.get_global_rect().get_center() - agulha.global_position; quer = atan2(p.x, -p.y)
	_vel += (wrapf(quer + sin(Time.get_ticks_msec() * .0016) * .045 - _giro, -PI, PI) * 30.0 - _vel * 3.2) * d; _giro += _vel * d; agulha.rotation = _giro


## Setas, WASD e comando: se o foco se perdeu, a primeira tecla devolve-o
func _unhandled_input(e: InputEvent) -> void:
	if _abrindo or not caixa.visible or config.aberta or get_viewport().gui_get_focus_owner() != null: return
	for a: StringName in [&"ui_left", &"ui_right", &"ui_up", &"ui_down", &"ui_accept"]:
		if e.is_action_pressed(a): _foco(); get_viewport().set_input_as_handled(); return


## Comecar de novo por cima de uma viagem gravada pede um segundo toque
func _continuar() -> void:
	abre(viagem.le())


func _comeca() -> void:
	if not continuar.disabled and not _certeza: _certeza = true; certeza.show(); return
	abre({})


func _nova_historia(cena: PackedScene) -> Node3D:
	return cena.instantiate()


func abre(e: Dictionary) -> void:
	if _abrindo: return
	Trilha.limpar()
	SomDaCena.limpar()
	Trilha.retomando = not e.is_empty()
	_abrindo = true; _ativa(false); _botoes(false)
	while _montando or _lendo or (carta.aberta and not carta._mapa.aberta): await get_tree().process_frame
	if not carta.aberta: await carta.mostra()
	carta.real = 0.0; tela.hide()
	if passeio != null:
		passeio.queue_free()
		passeio = null
	if fundo != null:
		for ator in beira: ator.queue_free()
		beira.clear()
		_hora_menu.queue_free()
		fundo = null
	await get_tree().process_frame; var fim := 1.0 if e.is_empty() else .5; var cena := await _traz(HISTORIA, fim * .3)
	# A primeira vista da história também se prepara por baixo da carta.
	get_viewport().disable_3d = false
	if _previa != null:
		historia = _previa
		_previa = null
		var vila: Node3D = historia.porto.vila
		var guia: Camera3D = vila.camera.camera
		for campo in _camera_menu: guia.set(campo, _camera_menu[campo])
		guia.reset_physics_interpolation()
		vila.ilha.distancia_foto = 0.0
		vila.ilha.tempo = 6.0
		# Ao recriar a ilha, o _ready dela repunha este modo depois dos ajustes do passeio.
		get_viewport().msaa_3d = Viewport.MSAA_DISABLED
		viagem.historia = historia
		carta.acompanha(historia.iniciar_historia, NOS[HISTORIA] - NOS[PORTO], fim * .3, fim)
	else:
		# Abertura direta antes de o passeio existir.
		historia = _nova_historia(cena); viagem.historia = historia; carta.monta(self, historia, NOS[HISTORIA], fim * .3, fim)
	carta.preparar(historia.cam, true)
	await historia.preparar_desenhos()
	if not e.is_empty():
		viagem.andou.connect(func(i: int, n: int) -> void: carta.anda(lerpf(.5, .97, float(i) / n))); falhou = not await viagem.retoma(e)
		Trilha.retomando = false
		if not falhou: viagem.retomar_musica(e)
		if falhou:  # nunca deixar o jogador preso num ponto a meio: volta ao inicio, sem apagar a gravacao
			historia.queue_free(); await get_tree().process_frame; historia = _nova_historia(cena); viagem.historia = historia; carta.monta(self, historia, NOS[HISTORIA], .97, .99)
	var no_mar: bool = not falhou and e.get("passo") == &"mar"
	if no_mar: historia.mar.barco.set_physics_process(false)
	# O jogador pode começar outra pescaria antes da próxima gravação periódica.
	historia.tem_peixe.connect(viagem.guarda)
	viagem.ligada = true; pronto.emit()
	if not e.is_empty(): await _assenta()
	await carta.some()
	if no_mar: historia.mar.barco.set_physics_process(true)
