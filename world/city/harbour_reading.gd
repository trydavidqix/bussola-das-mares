extends Node
## A leitura do pacote pode começar antes da viagem. A física monta a árvore
## de triângulos de uma forma só no primeiro uso, mesmo fora do mundo.
signal terminou
const LOTE_US := 8000
var _arquivo: String
var _pedida := false
var _porto: PackedScene
var _proximo := 0
var _pronta := false
var _adiantada: bool
var _reservas: Array[StaticBody3D] = []

func _init(caminho: String, preparar: bool) -> void:
	_arquivo = caminho
	_pedida = ResourceLoader.load_threaded_request(caminho) == OK
	process_mode = Node.PROCESS_MODE_ALWAYS
	_adiantada = preparar

func _ready() -> void:
	set_process(_adiantada)

func retirar() -> PackedScene:
	if not _pronta:
		set_process(true)
		await terminou
	return _porto

func _exit_tree() -> void:
	for corpo in _reservas: corpo.free()
	_reservas.clear()
	# Sair pelo mapa antes de visitar a cidade também encerra a leitura.
	if _pedida:
		ResourceLoader.load_threaded_get(_arquivo)
		_pedida = false

func _process(_delta: float) -> void:
	if _pedida:
		if ResourceLoader.load_threaded_get_status(_arquivo) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
		_porto = ResourceLoader.load_threaded_get(_arquivo) as PackedScene
		_pedida = false
	if _porto:
		var fim := Time.get_ticks_usec() + LOTE_US
		var estado := _porto.get_state()
		while _proximo < estado.get_node_count():
			var i := _proximo
			_proximo += 1
			if estado.get_node_type(i) != &"CollisionShape3D": continue
			for j in estado.get_node_property_count(i):
				if estado.get_node_property_name(i,j) != &"shape": continue
				var forma := estado.get_node_property_value(i,j) as Shape3D
				if forma:
					_preparar(forma)
				break
			if Time.get_ticks_usec() >= fim: return
	_pronta = true
	set_process(false)
	terminou.emit()

func _preparar(forma: Shape3D) -> void:
	# Vincular fora da árvore prepara os triângulos sem criar colisões ativas.
	# O corpo definitivo recebe a mesma forma antes de soltar esta reserva.
	var corpo := StaticBody3D.new()
	var volume := CollisionShape3D.new()
	volume.shape = forma
	corpo.add_child(volume)
	_reservas.append(corpo)
