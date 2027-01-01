extends Node3D
## Porto jogavel: a vila com a familia, cada um no seu lugar.
const JOGO := preload("res://world/game.gd")
## nome: [modelo, raio, altura, palpebra, passada andar e correr, velocidade, pontos (x, z)]
const FAMILIA := {
	"Pai": ["pai", 0.30, 1.72, Color(0.80, 0.50, 0.34), Vector2(0.751, 1.889), 1.25, [Vector2(10.55, -1.0), Vector2(10.6, 1.6), Vector2(8.0, 2.2)]],
	"Mae": ["mae", 0.28, 1.6, Color(0.90, 0.62, 0.48), Vector2(0.58, 2.066), 1.0, [Vector2(-14,-12), Vector2(-12,-11), Vector2(-9,-10.7)]],
	"AvoCozinheira": ["avo-cozinheira", 0.32, 1.47, Color(0.82, 0.48, 0.30), Vector2(0.511, 1.82), 0.8, [Vector2(0.0, -0.55), Vector2(-0.4, 2.4), Vector2(2.6, 2.6)]],
	"AvoPescador": ["avo-pescador", 0.28, 1.66, Color(0.86, 0.54, 0.36), Vector2(0.734, 1.844), 0.95, [Vector2(-10.0, 9.0), Vector2(-10.3, 13.0), Vector2(-9.8, 16.3)]],
}
var vila: Node3D
var moradores: Array[Morador] = []
var bando := preload("res://wildlife/coastal_birds.gd").new()
var ambiente: AmbientePorto  ## bichos, folhas ao vento e vaga-lumes; sky/time_of_day.gd diz-lhe a hora


class Clima extends AmbientePorto:
	var aves: Bando
	func hora(h: float) -> void:
		super.hora(h)
		aves.definir_hora(h*.5)

func _pronto(no: Node) -> void:
	if no is Cidade:
		no.add_to_group(&"pousos_aves")
	elif no is IlhaFarol and not no.longe:
		no.add_to_group(&"pousos_aves")
		preload("res://world/nature/flowerbeds.gd").montar(no, no.OBRA.relevo_ilha, false)
	elif no is Recife and not no.has_meta(&"cru"):
		if no.em_lotes: await no.montado
		preload("res://world/nature/flowerbeds.gd").montar(no, no.ObraRecifeScript.relevo_recife, true)

func _zona(no: Node) -> void:
	if no.has_meta(&"pintada"): return
	if no is Cidade or no is IlhaFarol or no is Recife:
		no.ready.connect(_pronto.bind(no), CONNECT_ONE_SHOT)

func _ready() -> void:
	get_tree().node_added.connect(_zona)
	add_child(preload("res://world/vegetation/wind.gd").new())
	vila = preload("res://world/painted/starting_island/village/village.gd").new()
	vila.name = "Vila"
	vila.ilha = preload("res://world/painted/starting_island/island.tscn").instantiate()
	add_child(vila)
	var locais := {"Pai":"smith","Mae":"home","AvoCozinheira":"tavern","AvoPescador":"dock"}
	for nome: String in FAMILIA:
		var f: Array = FAMILIA[nome]; var m := Morador.new(); m.name = nome
		m.add_child(JOGO._capsula(f[1], f[2])); m.velocidade_andar = f[5]
		for q: Vector2 in f[6]: m.pontos_passeio.append(vila.ponto(locais[nome],q.x,q.y))
		JOGO.veste(m, "res://characters/%s.glb" % f[0], f[3], f[4].x, f[4].y)
		m.position = m.pontos_passeio[0] + Vector3(0, 0.1, 0); add_child(m); moradores.append(m)
		vila.camera.braco.add_excluded_object(m.get_rid())  # gente nao empurra a camera para dentro da cabeca do menino
	vila.camera.braco.add_excluded_object(vila.mico.get_rid())
	bando.name = "Bando"
	add_child(bando)
	ambiente = Clima.new(); ambiente.aves = bando; ambiente.name = "Ambiente"; add_child(ambiente)
	for i in 4: await get_tree().physics_frame  # precisa das colisoes prontas para nao por bichos dentro das casas
	if is_inside_tree():
		bando.iniciar(vila)
		ambiente.preparar(vila.menino, vila.altura, AABB(Vector3(62, -5, 12), Vector3(70, 40, 54)), 0.0)


## Dentro de casa a rua fica sem colisao: a familia espera la fora, parada e escondida
func _physics_process(_dt: float) -> void:
	var suspender: bool = vila.dentro or (not vila.exterior.is_visible_in_tree() and vila.menino.global_position.distance_squared_to(vila.global_position)>10000.)
	if ambiente and ambiente._dentro != suspender: ambiente.dentro(suspender)
	for m: Morador in moradores:
		m.visible = not suspender
		m.process_mode = Node.PROCESS_MODE_DISABLED if suspender else Node.PROCESS_MODE_INHERIT
