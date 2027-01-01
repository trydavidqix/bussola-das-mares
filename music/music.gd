extends Node
## O volume salvo fica no bus. Os dois leitores só se sobrepõem na passagem.
const PASSAGEM := 1.5
# O título já aceita comandos quando pede a faixa. Deixe só o tema pronto desde a abertura.
const TEMA := preload("res://music/01-Agulha-e-Mare.ogg")
static var faixa := ""
static var retomando := false
static var fala := false
static var baixo := false
var reducao := 0.0
var _pausa := 0.0
var _atual := AudioStreamPlayer.new()
var _anterior := AudioStreamPlayer.new()
var _pedido := ""
var _tempo := PASSAGEM
var _inicio := 0.0
static var _intervalo := 0.0
static var _duracao := 0.0

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for p in [_atual, _anterior]:
		p.bus = &"Musica"
		add_child(p)

static func tocar(nome := "") -> void:
	if retomando or nome == faixa: return
	faixa = nome
	baixo = false
	_duracao = 0.0
	_intervalo = 0.0

static func limpar() -> void:
	retomando = false
	fala = false
	tocar()

func _process(dt: float) -> void:
	if retomando: dt /= Engine.time_scale
	var pausa := get_tree().paused or SomDaCena.pausa_arena
	reducao = 5.0 if fala or baixo else move_toward(reducao, 0.0, dt * 5.0 / .8)
	_pausa = move_toward(_pausa, 6.0 if pausa else 0.0, dt * 12.0)
	var ganho := db_to_linear(-reducao - _pausa)
	_tempo = minf(PASSAGEM, _tempo + dt)
	if PASSAGEM - _tempo < dt * .5: _tempo = PASSAGEM
	var k := _tempo / PASSAGEM
	_atual.volume_linear = k * ganho
	_anterior.volume_linear = _inicio * (1.0 - k) * ganho
	# Um silêncio pedido no meio da entrada já começa a baixar neste quadro.
	if faixa.is_empty() and _atual.playing and not _anterior.stream and k < 1.0:
		_troca(null)
		_inicio = k
		return
	if k < 1.0: return
	if _anterior.stream:
		_anterior.stop()
		_anterior.stream = null
	var caminho := "res://music/" + faixa + ".ogg" if faixa != "" else ""
	if _pedido != "":
		if ResourceLoader.load_threaded_get_status(_pedido) == ResourceLoader.THREAD_LOAD_IN_PROGRESS: return
		var musica := ResourceLoader.load_threaded_get(_pedido) as AudioStreamOggVorbis
		var valido := _pedido == caminho
		_pedido = ""
		if valido and musica: _troca(musica)
		return
	if _intervalo > 0.0:
		if not pausa: _intervalo = maxf(0.0, _intervalo - dt)
		return
	if not _atual.stream and caminho == "": return
	if _atual.stream and _atual.stream.resource_path == caminho:
		if pausa: return
		if _atual.stream == TEMA and not _atual.playing: _atual.play()
		_duracao += dt
		if faixa.begins_with("03-") and _duracao >= 12.0: tocar()
		if faixa.begins_with("13-") and _duracao >= 22.0: tocar()
		if (faixa.begins_with("04-") or faixa.begins_with("19-")) and _duracao >= _atual.stream.get_length() - 3.0:
			_intervalo = 6.0
			_troca(null)
	elif caminho == "":
		_troca(null)
	elif caminho == TEMA.resource_path:
		_troca(TEMA)
	elif ResourceLoader.load_threaded_request(caminho) == OK:
		_pedido = caminho

func _troca(musica: AudioStreamOggVorbis) -> void:
	var livre := _anterior
	_anterior = _atual
	_atual = livre
	_inicio = 1.0 if _anterior.playing else 0.0
	_tempo = 0.0
	_duracao = 0.0
	if musica:
		_atual.stream = musica
		_atual.volume_linear = 0.0
		_atual.play()

# O autoload só sai ao encerrar o jogo. Recolhe inclusive uma leitura cancelada.
func _exit_tree() -> void:
	if not _pedido.is_empty():
		ResourceLoader.load_threaded_get(_pedido)
	for p in [_atual, _anterior]:
		p.stop()
		p.stream = null
