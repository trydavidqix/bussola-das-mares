class_name SomDaCena
extends Node
## O catálogo usa o nome do arquivo sem o sufixo numérico da tomada.
signal pedido(evento: String, ponto: Vector3, resultado: String)
const Trilha = preload("res://music/music.gd")
const LIMITE := 18
static var instancia: SomDaCena
static var calmo := false
static var pausa_arena := false
var banco := {}
var ultima := {}
var recentes := {}
var vozes: Array[Node] = []
var fundos := {}
var alvo := {}
var fila := PackedStringArray()
var leitor := Thread.new()
# Cenas abertas diretamente podem emitir estes eventos no primeiro quadro.
var cache := {
	"desembarcar_1.wav": preload("res://sounds/desembarcar_1.wav"),
	"desembarcar_2.wav": preload("res://sounds/desembarcar_2.wav"),
	"embarcar_1.wav": preload("res://sounds/embarcar_1.wav"),
	"embarcar_2.wav": preload("res://sounds/embarcar_2.wav"),
	"emergir_1.wav": preload("res://sounds/emergir_1.wav"),
	"emergir_2.wav": preload("res://sounds/emergir_2.wav"),
	"mergulhar_1.wav": preload("res://sounds/mergulhar_1.wav"),
	"mergulhar_2.wav": preload("res://sounds/mergulhar_2.wav"),
	"mico_desceu_1.wav": preload("res://sounds/mico_desceu_1.wav"),
	"mico_desceu_2.wav": preload("res://sounds/mico_desceu_2.wav"),
	"mico_subiu_1.wav": preload("res://sounds/mico_subiu_1.wav"),
	"mico_subiu_2.wav": preload("res://sounds/mico_subiu_2.wav"),
	"papel_abrir.wav": preload("res://sounds/papel_abrir.wav"),
	"papel_fechar.wav": preload("res://sounds/papel_fechar.wav"),
	"planar.wav": preload("res://sounds/planar.wav"),
	"porta_1.wav": preload("res://sounds/porta_1.wav"),
	"porta_2.wav": preload("res://sounds/porta_2.wav"),
	"recolher.wav": preload("res://sounds/recolher.wav")
}
var reducao := 0.0
var relogio := 0.0
var pausa := false
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	instancia = self
	if OS.get_environment("BUSSOLA_LOG_SONS") == "1":
		pedido.connect(func(id,pos,r): print("SOM|",relogio,"|",id,"|",pos,"|",r))
	process_mode = PROCESS_MODE_ALWAYS
	var sufixo := RegEx.create_from_string("_\\d+$")
	for arquivo in ResourceLoader.list_directory("res://sounds"):
		if arquivo.get_extension() not in ["wav","ogg"]: continue
		var nome := sufixo.sub(arquivo.get_basename(),"")
		if not banco.has(nome): banco[nome] = []
		banco[nome].append(arquivo)
		if not cache.has(arquivo): fila.append(arquivo)
	leitor.start(_carregar,Thread.PRIORITY_LOW)
	get_viewport().gui_focus_changed.connect(func(_c): tocar("foco"))
	get_tree().scene_changed.connect(_cena)

func _cena() -> void:
	var cena := get_tree().current_scene
	if cena: cena.tree_exiting.connect(limpar, CONNECT_ONE_SHOT)

func _exit_tree() -> void:
	instancia = null
	if leitor.is_started(): leitor.wait_to_finish()

static func limpar() -> void:
	if not instancia: return
	instancia.alvo.clear()
	instancia.recentes.clear()
	for p in instancia.vozes:
		p.stop()
		p.queue_free()
	instancia.vozes.clear()
	for p in instancia.fundos.values(): p.queue_free()
	instancia.fundos.clear()
	if OS.get_environment("BUSSOLA_LOG_SONS") == "1": print("LIMPO|",instancia.fundos.size(),"|",instancia.alvo.size())

func exterior() -> bool:
	for id in ["sotao_loop","torre_loop","fundo_loop","taverna_loop","lareira_loop"]:
		if alvo.has(id): return false
	return true

static func lugar(nome: String, detalhe := "") -> void:
	if not instancia or Trilha.retomando: return
	instancia.alvo.clear()
	if nome != "": camada(nome,1.0)
	if detalhe != "": camada(detalhe,.48)

static func camada(nome: String, volume: float) -> void:
	if not instancia: return
	var id := nome + "_loop"
	if not instancia.banco.has(id):
		instancia.pedido.emit(id,Vector3.INF,"ausente")
		return
	if volume <= 0.001:
		instancia.alvo.erase(id)
		return
	if not instancia.alvo.has(id): instancia.pedido.emit(id,Vector3.INF,"ambiente")
	instancia.alvo[id] = volume

static func tocar(nome: String, ponto := Vector3.INF, db := 0.0, tom := 1.0) -> void:
	if instancia: instancia._tocar(nome,ponto,db,tom)

func _tocar(nome: String, ponto: Vector3, db: float, tom: float) -> void:
	if not banco.has(nome):
		pedido.emit(nome,ponto,"ausente")
		return
	if Trilha.retomando or (calmo and nome in ["trovao","pedra_aviso","rajada","lanterna_rajada"]):
		pedido.emit(nome,ponto,"suprimido")
		return
	var intervalo := .15 if nome == "foco" else .051
	if nome == "rolar" or nome.begins_with("travar_"): intervalo = .32
	if nome in ["gaivota","passaro","caranguejo","asas"]: intervalo = 1.8
	if nome in ["leme","linha","rumo"]: intervalo = .65
	if relogio - recentes.get(nome,-10.0) < intervalo:
		pedido.emit(nome,ponto,"filtrado")
		return
	var opcoes: Array = banco[nome]
	var i := rng.randi_range(0,opcoes.size()-1)
	if i == ultima.get(nome,-1): i = (i+1)%opcoes.size()
	var arquivo: String = opcoes[i]
	if not cache.has(arquivo):
		pedido.emit(nome,ponto,"carregando")
		return
	for p in vozes.duplicate():
		if not p.playing:
			vozes.erase(p)
			p.queue_free()
	if vozes.size() >= LIMITE:
		# Preserve o ataque novo. Primeiro sai a cauda mais antiga de menor ganho.
		var antiga := vozes[0]
		for p in vozes:
			if p.get_meta("ganho") < antiga.get_meta("ganho"): antiga = p
		vozes.erase(antiga)
		antiga.stop()
		antiga.queue_free()
	ultima[nome] = i
	recentes[nome] = relogio
	var voz
	if ponto.is_finite():
		voz = AudioStreamPlayer3D.new()
		voz.unit_size = 9.0
		voz.max_distance = 55.0
		voz.max_db = 0.0
		voz.position = ponto
	else: voz = AudioStreamPlayer.new()
	voz.bus = &"Efeitos"
	voz.stream = cache[arquivo]
	voz.pitch_scale = tom
	voz.set_meta("ganho",db - 4.0)
	voz.volume_db = db - 4.0 - reducao
	add_child(voz)
	vozes.append(voz)
	voz.play()
	pedido.emit(nome,ponto,arquivo)

func _carregar() -> void:
	# Uma leitura de cada vez deixa os trabalhadores de cena livres para o menu.
	for arquivo in fila:
		var som := ResourceLoader.load("res://sounds/" + arquivo)
		_receber.call_deferred(arquivo,som)

func _receber(arquivo: String, som: AudioStream) -> void:
	cache[arquivo] = som

func _process(dt: float) -> void:
	relogio += dt
	if pausa != (get_tree().paused or pausa_arena):
		pausa = not pausa
		tocar("pausa" if pausa else "retomar")
	var db := (7.0 if Trilha.fala or pausa else 0.0) + (7.0 if calmo else 0.0)
	reducao = move_toward(reducao,db,dt*(90.0 if db > reducao else 9.0))
	for p in vozes: p.volume_db = p.get_meta("ganho") - reducao
	for id in alvo:
		if fundos.size() >= 6 or fundos.has(id) or not cache.has(banco[id][0]): continue
		var p := AudioStreamPlayer.new()
		p.stream = cache[banco[id][0]]
		p.bus = &"Efeitos"
		p.volume_linear = 0.0
		add_child(p)
		p.play()
		fundos[id] = p
	for id in fundos.keys():
		var p: AudioStreamPlayer = fundos[id]
		var destino: float = alvo.get(id,0.0)
		if destino > 0.0: p.set_meta("pico",destino)
		var nivel := move_toward(float(p.get_meta("nivel",0.0)),destino,dt*.5*float(p.get_meta("pico",1.0)))
		p.set_meta("nivel",nivel)
		p.volume_linear = nivel * db_to_linear(-3.0-reducao)
		if nivel == 0.0 and not alvo.has(id):
			p.queue_free()
			fundos.erase(id)
