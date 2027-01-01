extends Node3D
## Cena autônoma ou filho de Porto. Os tamanhos públicos são em centímetros.
signal pescou(peixe: StringName, tamanho: float)
signal terminou(quantos: int)
signal efeito(nome: StringName)

const Lance := preload("cast.gd")
const Caderno := preload("notebook.gd")
const Palco := preload("stage.gd")
@export var arquivo := "user://pesca.cfg"
var lance := Lance.new()
var caderno := Caderno.new()
var palco: Palco
var menino: Jogador
var lugar: Marker3D
var entradas: Entradas
var aberto := false
var _retomando := false
var _teclas_suspensas: Dictionary[InputEventKey, StringName] = {}
var _modo_anterior: ProcessMode
var _movimento_anterior := false
var quantos := 0
var meta := 1
var gravou := true
var _segurava := false
var _manter_acao := false
var _movimentos: Array[StringName] = []
var _aguarda_soltar := false
var _rato := false
var _clique := false
var controle := false
var toque := false
var painel: Control

func _ready() -> void:
	efeito.connect(func(id):
		if id in [&"livre",&"chegada"]: return
		var pos := Vector3.INF
		if id != &"caderno" and is_instance_valid(lugar): pos = lugar.global_position
		SomDaCena.tocar("salto_peixe" if id == &"salto" else id,pos))
	Entradas.garantir_acoes()
	entradas = get_tree().get_first_node_in_group(&"entradas")
	if not entradas:
		entradas = Entradas.new()
		entradas.process_mode = PROCESS_MODE_PAUSABLE
		add_child(entradas)
	caderno.arquivo = arquivo
	caderno.ler()
	lance.mudou.connect(_evento)
	var porto := get_node_or_null("Porto")
	if not porto: porto = get_parent()
	if porto.has_node("AvoPescador"):
		_ligar(porto.vila.menino, porto.vila.get_node("pier"))
		if has_node("Porto"):
			# Na cena autônoma, o mundo é filho da pesca.
			porto.process_mode = PROCESS_MODE_PAUSABLE
			porto.vila.camera._guinada = 1.945 + porto.vila.lotes.dock.rotation.y
			porto.vila.camera.teletransportar()

func _ligar(jogador: Jogador, marca: Marker3D) -> void:
	menino = jogador
	lugar = marca
	if palco == null: palco = Palco.new()
	palco.ligar(self, menino, lugar)
	if not painel:
		painel = preload("panel.gd").new()
		var camada := CanvasLayer.new()
		camada.layer = 12
		add_child(camada)
		camada.add_child(painel)
		painel.montar(self)

func objetivo(quantos: int) -> void:
	meta = maxi(1, quantos)

func perto() -> bool:
	if not lugar or menino.get_parent().dentro: return false
	var p := palco.eixo.inverse() * (menino.global_position - lugar.global_position)
	return absf(p.x) < 1.42 and p.z > -9.48 and p.z < 3.34 and absf(p.y) < .24 and menino.is_on_floor()

func comecar(jogador, lugar: Marker3D) -> void:
	if lance.fase != &"livre" or aberto: return
	if jogador != menino or self.lugar != lugar: _ligar(jogador, lugar)
	quantos = 0
	lance.total = caderno.total
	lance.fugas = 0
	palco.iniciar()
	lance.mudar(&"chegada")

func sair() -> void:
	if aberto:
		alternar()
		return
	if lance.fase == &"livre": return
	palco.encerrar()
	lance.mudar(&"livre")
	_aguarda_soltar = true
	terminou.emit(quantos)

func _evento(fase: StringName) -> void:
	efeito.emit(fase)
	if fase == &"mostra":
		var id: StringName = Lance.TIPOS[lance.tipo]
		gravou = caderno.guardar(id,lance.tamanho)
		quantos += 1
		lance.total = caderno.total
		pescou.emit(id,lance.tamanho)
	elif fase == &"guardado":
		palco.guardar()
		if quantos >= meta: sair()
		else: lance.preparar()

func alternar() -> void:
	if not aberto and get_tree().paused: return
	aberto = not aberto
	if aberto:
		# A oficina e a festa consultam Input mesmo sem receber o evento.
		# A fisgada exige um toque novo. A carga e a puxada são contínuas.
		_manter_acao = lance.fase in [&"carrega", &"luta"]
		_movimentos.clear()
		if lance.fase == &"livre":
			for acao in InputMap.get_actions():
				if acao.begins_with("mover_") and Input.is_action_pressed(acao):
					_movimentos.append(acao)
		_modo_anterior = process_mode
		_movimento_anterior = menino != null and menino.is_physics_processing()
		if _movimento_anterior: menino.set_physics_process(false)
		process_mode = PROCESS_MODE_WHEN_PAUSED
		get_tree().paused = true
	else:
		# Soltar as ações mantidas não apaga o pulso de um toque já solto.
		# Deixe esse passo de física terminar com os leitores ainda pausados.
		_retomando = true
		_descartar_acoes()
		get_tree().physics_frame.connect(_retomar, CONNECT_ONE_SHOT | CONNECT_DEFERRED)
	if not _manter_acao:
		_segurava = false
		_rato = false
		toque = false
	_clique = false
	efeito.emit(&"caderno")

func _descartar_acoes() -> void:
	for acao in InputMap.get_actions():
		if acao.begins_with("ui_") or not Input.is_action_pressed(acao): continue
		if acao in _movimentos or (acao == &"agir" and _manter_acao): continue
		Input.action_release(acao)
		# O eco do teclado recria a ação antes de _input. Suspenda só a
		# tecla ainda baixa, mantendo os outros atalhos da ação disponíveis.
		for evento in InputMap.action_get_events(acao):
			var tecla := evento as InputEventKey
			if tecla and Input.is_physical_key_pressed(tecla.physical_keycode):
				_teclas_suspensas[tecla] = acao
				InputMap.action_erase_event(acao, tecla)
	# Dentro da taverna a pesca fica desativada, mas a janela ainda recebe a soltura.
	if not _teclas_suspensas.is_empty() and not get_window().window_input.is_connected(_soltou_tecla):
		get_window().window_input.connect(_soltou_tecla)

func _soltou_tecla(e: InputEvent) -> void:
	if e is InputEventKey and not e.pressed: _repor_teclas(e.physical_keycode)

func _repor_teclas(codigo: Key = KEY_NONE) -> void:
	if _teclas_suspensas.is_empty(): return
	for tecla: InputEventKey in _teclas_suspensas.keys():
		if codigo != KEY_NONE and tecla.physical_keycode != codigo: continue
		InputMap.action_add_event(_teclas_suspensas[tecla], tecla)
		_teclas_suspensas.erase(tecla)
	if _teclas_suspensas.is_empty(): get_window().window_input.disconnect(_soltou_tecla)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT: _repor_teclas()

func _retomar() -> void:
	if not aberto and not _retomando: return
	aberto = false
	_retomando = false
	process_mode = _modo_anterior
	get_tree().paused = false
	if _movimento_anterior and is_instance_valid(menino): menino.set_physics_process(true)

func _exit_tree() -> void:
	_repor_teclas()
	_retomar()

func _input(e: InputEvent) -> void:
	if aberto or _retomando:
		get_viewport().set_input_as_handled()
		# Entradas está pausado e não recebe o fim do toque.
		if e is InputEventScreenTouch and not e.pressed and entradas and e.index in [entradas._dedo_agir, entradas._dedo_mover]:
			entradas._processar_toque(e)
	if e is InputEventMouseButton and not e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		_rato = false
	if _retomando: return
	if e is InputEventJoypadButton: controle = true
	if e is InputEventKey or e is InputEventMouseButton: controle = false
	if not e.is_pressed() or e.is_echo(): return
	if (e is InputEventKey and e.keycode in [KEY_C,KEY_TAB]) or (e is InputEventJoypadButton and e.button_index == JOY_BUTTON_Y):
		alternar()
		get_viewport().set_input_as_handled()
	elif (e is InputEventKey and e.keycode == KEY_ESCAPE) or (e is InputEventJoypadButton and e.button_index == JOY_BUTTON_B):
		sair()

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.device != InputEvent.DEVICE_ID_EMULATION:
		_rato = e.pressed and not aberto
		_clique = _clique or _rato

func _physics_process(dt: float) -> void:
	if aberto or _retomando or not menino: return
	var segura := Input.is_action_pressed(&"agir") or _rato or toque
	var apertou := (segura or _clique or Input.is_action_just_pressed(&"agir")) and not _segurava
	_clique = false
	_segurava = segura
	if not segura: _aguarda_soltar = false
	if _aguarda_soltar:
		segura = false
		apertou = false
	if lance.fase == &"livre":
		if apertou and perto(): comecar(menino, lugar)
	elif lance.fase == &"chegada":
		if palco.chegar(dt): lance.preparar()
	else:
		var puxava := lance.puxando
		lance.passo(dt,segura or apertou,apertou)
		if lance.puxando and not puxava and is_instance_valid(lugar): SomDaCena.tocar("linha",lugar.global_position,-4.0)
		if lance.fase != &"livre": palco.atualizar(dt,lance)
