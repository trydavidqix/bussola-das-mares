extends "res://menu/menu.gd"
const Perfil = preload("res://menu/campaign.gd")
var capitulos := Opcao.new("Capítulos")
var lista := VBoxContainer.new()
var _confirmar := -1
var revisao := "--revisao" in OS.get_cmdline_user_args()

func _ready() -> void:
	get_tree().set_meta("campanha",Perfil.salvar)
	if Perfil.completa: get_tree().set_meta("apos_sonho",Perfil.seguir)
	if not get_tree().root.tree_exiting.is_connected(Perfil.concluir_gravacao):
		get_tree().root.tree_exiting.connect(Perfil.concluir_gravacao)
	get_tree().set_meta("carregamento",Perfil.carregamento)
	if not Perfil.automatico:
		var arquivo := viagem.arquivo
		Perfil.ler(viagem)
		viagem.arquivo = arquivo
	comecar.text = "Jogar"
	configurar.text = "Opções"
	var sinais: Font = preload("res://menu/font/sinais.ttf")
	var fonte := ThemeDB.fallback_font
	var reservas := fonte.fallbacks
	if sinais not in reservas:
		reservas.push_front(sinais)
		fonte.fallbacks = reservas
	pronto.connect(_prepara_pausa)
	super()

func _exit_tree() -> void:
	# A Vila do menu cria este auxiliar sem pai. Liberar junto com o menu.
	var porto = historia.porto if is_instance_valid(historia) else fundo
	if Perfil.completa and is_instance_valid(porto) and is_instance_valid(porto.vila):
		var auxiliar = porto.vila.orbita
		if is_instance_valid(auxiliar) and not auxiliar.get_parent(): auxiliar.queue_free()
	super()

func _entra() -> void:
	if not Perfil.automatico:
		super()
		return
	Perfil.automatico = false
	await carta.mostra(true,true)
	abrir_ponto(Perfil.atual)

func _opcoes() -> Array:
	return [comecar,continuar,capitulos,configurar,sair]

func _interface() -> void:
	super()
	continuar.disabled = Perfil.atual.is_empty()
	continuar.show()
	capitulos.pressed.connect(_listar)
	tela.add_child(lista)
	if Perfil.completa:
		lista.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	else:
		lista.set_anchors_preset(Control.PRESET_CENTER)
	lista.alignment = BoxContainer.ALIGNMENT_CENTER
	lista.grow_horizontal = Control.GROW_DIRECTION_BOTH
	lista.grow_vertical = Control.GROW_DIRECTION_BOTH
	lista.hide()
	caixa.add_theme_constant_override("separation",36)

func _listar() -> void:
	_mostra_titulo(false)
	for b in lista.get_children():
		lista.remove_child(b)
		b.queue_free()
	if Perfil.completa: lista.add_theme_constant_override("separation",0)
	var nomes := Perfil.nomes()
	for i in nomes.size():
		if not revisao and i > Perfil.alcance: break
		var b := Opcao.new(nomes[i],22 if Perfil.completa else 38)
		b.pressed.connect(_escolher.bind(i))
		b.focus_exited.connect(_cancelar_capitulo)
		lista.add_child(b)
	var livre := Opcao.new("Revisão ligada" if revisao else "Revisão desligada",34)
	livre.pressed.connect(func(): revisao = not revisao; _listar())
	lista.add_child(livre)
	var voltar := Opcao.new("Voltar",34)
	voltar.pressed.connect(_voltar)
	lista.add_child(voltar)
	lista.show()
	lista.reset_size()
	lista.get_child(0).grab_focus()

func _voltar() -> void:
	lista.hide()
	_mostra_titulo(true)
	capitulos.grab_focus()

func _unhandled_input(e: InputEvent) -> void:
	if lista.visible:
		if e.is_action_pressed("ui_cancel"): _voltar()
		return
	super(e)

func _cancelar_capitulo() -> void:
	_confirmar = -1
	certeza.hide()

func _escolher(i: int) -> void:
	if not Perfil.atual.is_empty() and _confirmar != i:
		_confirmar = i
		certeza.text = "Trocar onde você parou? Escolha %s de novo." % Perfil.nomes()[i]
		certeza.offset_top = -94
		certeza.offset_bottom = -44
		certeza.show()
		return
	lista.hide()
	_iniciar_capitulo(i)

func _iniciar_capitulo(i: int) -> void:
	Perfil.escolher(i)
	abrir_ponto(Perfil.atual)

func _comeca() -> void:
	if not continuar.disabled and not _certeza:
		certeza.text = "Já tem uma viagem salva. Escolha Jogar de novo para apagar e recomeçar."
		certeza.offset_top = -212
		certeza.offset_bottom = -162
		_certeza = true
		certeza.show()
		return
	Perfil.alcance = 0
	_iniciar_capitulo(0)

func _continuar() -> void:
	abrir_ponto(Perfil.atual)

func _nova_historia(_cena: PackedScene) -> Node3D:
	return load("res://menu/story.gd").new()

func abrir_ponto(e: Dictionary) -> void:
	if _abrindo: return
	get_tree().set_meta("carga_v1",Perfil.carga)
	var i := Perfil.capitulo(e)
	if i != 2 and i < 5:
		super.abre({} if e.has("inicio") else e)
		return
	_abrindo = true
	_ativa(false)
	_botoes(false)
	Trilha.tocar()
	if Perfil.completa and i >= 7:
		while carta.aberta: await get_tree().process_frame
	if not carta.aberta: await carta.mostra()
	tela.hide()
	await get_tree().process_frame
	match i:
		2: mirante()
		5:
			var navio = await Perfil._ler_recurso(carta,"res://story/ship.gd")
			navio.abrir(get_tree(),e.navio,e.bagagem,viagem.arquivo)
		6:
			await Perfil.preparar_ilha(carta)
			load("res://story/dream_island.gd").abrir(e.ilha.bagagem,get_tree(),e.ilha.trecho,e.ilha)
		7: load("res://story/first_dream.gd").abrir(e.bagagem,get_tree(),e.vale)
		_: Perfil.abrir_novo(get_tree(),e)

func mirante() -> void:
	var arvore := get_tree()
	await carta.mostra(true,true)
	await arvore.process_frame
	var arena := (load("res://combat/lookout/lookout_fight.tscn") as PackedScene).instantiate()
	arvore.root.remove_child(self)
	queue_free()
	arvore.root.add_child(arena)
	arvore.current_scene = arena
	var camada := CanvasLayer.new()
	camada.name = "Transicao"
	camada.layer = 110
	arena.add_child(camada)
	var preto := ColorRect.new()
	preto.name = "Preto"
	preto.color = Color.BLACK
	preto.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	camada.add_child(preto)
	arena.create_tween().tween_property(preto,"modulate:a",0.,.65)
	arena.fuga_concluida.connect(func():
		await arena.create_tween().tween_property(preto,"modulate:a",1.,.8).finished
		Perfil.carga.emblema_sol = true
		Perfil.avancar(arvore,3)
	, CONNECT_ONE_SHOT)

func _prepara_pausa() -> void:
	var pausa := Pausa.new()
	pausa.layer = 105
	pausa.process_mode = Node.PROCESS_MODE_ALWAYS
	pausa.menu = self
	add_child(pausa)

class Pausa extends CanvasLayer:
	var menu: Node
	var opcoes := Configuracoes.new()
	var _mouse := Input.MOUSE_MODE_VISIBLE

	func _ready() -> void:
		opcoes.ajustes = menu.ajustes
		add_child(opcoes)
		opcoes.fechou.connect(_retoma)

	func _input(e: InputEvent) -> void:
		if not e.is_pressed() or e.is_echo(): return
		if not ((e is InputEventKey and e.keycode == KEY_ESCAPE) or (e is InputEventJoypadButton and e.button_index == JOY_BUTTON_START)): return
		if opcoes.visible:
			get_viewport().set_input_as_handled()
			opcoes._volta()
			return
		var h: Node = menu.historia
		if get_tree().paused or not menu.viagem.ligada or menu.carta.aberta or h.em_cena: return
		if h.tela.pular.text != "": return
		# Esc fecha a atividade antes de abrir as opções. Start continua pausando.
		if e is InputEventKey:
			if h.pesca != null and h.pesca.lance.fase != &"livre": return
			if h.peixe != null and h.peixe.roda.aberta: return
		if h.festa != null and h.festa.modo in ["velas","palmas","cozinha","prato"]: return
		if h.noite != null and h.noite.livro != null and h.noite.livro.aberto: return
		get_viewport().set_input_as_handled()
		menu.viagem.guarda()
		get_tree().paused = true
		_mouse = Input.mouse_mode
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		menu._botoes(true)
		opcoes.abre()

	func _retoma() -> void:
		menu._botoes(false)
		Input.mouse_mode = _mouse
		get_tree().paused = false
