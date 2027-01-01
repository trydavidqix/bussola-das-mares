extends Node3D
## Praia jogavel: junta o mapa, o menino, o mico e a camera.
const JOGADOR := preload("res://player/player.gd")
const COMPANHEIRO := preload("res://characters/companion/companion.gd")
const CAMERA := preload("res://player/camera.gd")
const ANIMADOR := preload("res://characters/animator.gd")
const MODELO := preload("res://characters/model.gd")
var praia: Node3D
var menino: CharacterBody3D
var mico: CharacterBody3D
var camera: Node3D
var moradores: Array[Morador] = []


static func _capsula(raio: float, alto: float) -> CollisionShape3D:
	var c := CapsuleShape3D.new(); c.radius = raio; c.height = alto
	var f := CollisionShape3D.new(); f.shape = c; f.position.y = alto * 0.5
	return f


# A abertura e o passeio usam os mesmos dois arquivos. Somente os pacotes
# ficam vivos na troca. Cada ator recebe sua instância e seu material.
static var _dupla: Dictionary = {}

static func _pacote(glb: String) -> PackedScene:
	if glb != "res://characters/menino.glb" and glb != "res://characters/mico.glb":
		return load(glb) as PackedScene
	if not _dupla.has(glb):
		var cena := load(glb) as PackedScene
		if cena: _dupla[glb] = cena
		return cena
	return _dupla[glb]

static func veste(corpo: CharacterBody3D, glb: String, palpebra: Color, andar: float, correr: float) -> void:
	# A vila e a cidade montam os mesmos corpos, inclusive na história.
	if corpo is Morador:
		corpo.collision_layer = Morador.CAMADA
	if corpo is Morador or corpo is Jogador or corpo is Companheiro:
		corpo.collision_mask |= Morador.CAMADA
	if corpo is Companheiro:
		# Ao descer das costas do menino, ele restaura esta máscara.
		corpo.mascara_mundo |= Morador.CAMADA
	if corpo is Morador and glb.get_file().get_basename() in preload("res://characters/cast/measures.gd").RIG:
		var adulto := preload("res://characters/cast/adult.gd").new()
		adulto.name = "Corpo"
		adulto.id = glb.get_file().get_basename()
		adulto.cor_palpebra = palpebra
		corpo.add_child(adulto)
		var guia := preload("res://characters/cast/animate.gd").new()
		guia.name = "Animador"
		corpo.add_child(guia)
		return
	var m := MODELO.new(); m.name = "Corpo"; m.modelo = _pacote(glb); m.cor_palpebra = palpebra; corpo.add_child(m)
	var a := ANIMADOR.new(); a.name = "Animador"; a.passada_andar = andar; a.passada_correr = correr; corpo.add_child(a)


## Ponto preso a um osso: o mico inclina-se com as costas do menino
static func _encaixe(corpo: Node3D, osso: StringName, onde: Vector3) -> Node3D:
	var e: Skeleton3D = corpo.esqueleto
	var b := BoneAttachment3D.new(); b.bone_name = OssosBussola.nome(e,osso); e.add_child(b)
	var n := Node3D.new(); n.name = "EncaixeCostas"; b.add_child(n)
	n.transform = (corpo.global_transform.affine_inverse() * e.global_transform * e.get_bone_global_rest(OssosBussola.id(e,osso))).affine_inverse() * Transform3D(Basis.IDENTITY, onde)
	return n


## Familia na praia. Pontos (x, z) do passeio; passadas medidas ao gerar cada modelo
func _morador(nome: String, glb: String, raio: float, alto: float, palpebra: Color, passada: Vector2, andar: float, pontos: Array[Vector2]) -> Morador:
	var m := Morador.new(); m.name = nome; m.add_child(_capsula(raio, alto)); m.velocidade_andar = andar
	for q: Vector2 in pontos: m.pontos_passeio.append(Vector3(q.x, praia.altura(q.x, q.y), q.y))
	veste(m, glb, palpebra, passada.x, passada.y)
	m.position = m.pontos_passeio[0] + Vector3(0, 0.1, 0); add_child(m); moradores.append(m)
	return m


func _ready() -> void:
	praia = load("res://world/beach.tscn").instantiate(); add_child(praia)
	menino = JOGADOR.new(); menino.name = "Menino"; menino.add_child(_capsula(0.24, 1.2)); menino.add_to_group(&"jogador")
	menino.nivel_agua = -0.05; menino.profundidade_nado = 0.72; menino.altura_peito = 0.8
	menino.velocidade_andar = 2.6; menino.velocidade_correr = 5.6; menino.velocidade_planar_horizontal = 6.0; menino.velocidade_salto = 8.2; menino.gravidade = 22.0
	veste(menino, "res://characters/menino.glb", Color(0.87, 0.55, 0.40), 0.65, 1.39)
	menino.position = Vector3(-4, praia.altura(-4.0, 12.0) + 0.1, 12); add_child(menino)
	var enc := _encaixe(menino.get_node("Corpo"), &"peito", Vector3(0, 0.63, 0.19))
	mico = COMPANHEIRO.new(); mico.name = "Mico"; mico.add_child(_capsula(0.16, 0.6)); mico.jogador = menino; mico.encaixe_costas = enc; mico.altura_quadril = 0.22
	mico.velocidade_andar = 2.6; mico.velocidade_correr = 6.4; mico.velocidade_passear = 1.1; mico.distancia_lado = 0.9; mico.distancia_atras = 0.5; mico.velocidade_salto = 7.6; mico.gravidade = 22.0
	veste(mico, "res://characters/mico.glb", Color(0.42, 0.28, 0.27), 0.21, 0.45)
	mico.position = menino.position + Vector3(1.1, 0.1, 0.4); add_child(mico)
	camera = CAMERA.new(); camera.alvo = menino; camera.deslocamento_alvo = Vector3(0, 1.05, 0); camera.distancia_base = 3.9; camera.distancia_min = 1.8; add_child(camera)
	mico.camera = camera.camera
	_morador("Pai", "res://characters/pai.glb", 0.30, 1.72, Color(0.80, 0.50, 0.34), Vector2(0.751, 1.889), 1.25, [Vector2(-7.0, 7.0), Vector2(-10.5, 9.0), Vector2(-8.5, 5.0)])
	_morador("Mae", "res://characters/mae.glb", 0.28, 1.6, Color(0.90, 0.62, 0.48), Vector2(0.58, 2.066), 1.0, [Vector2(-1.2, 7.4), Vector2(2.6, 8.8), Vector2(0.6, 5.2)])
	_morador("AvoCozinheira", "res://characters/avo-cozinheira.glb", 0.32, 1.47, Color(0.82, 0.48, 0.30), Vector2(0.511, 1.82), 0.8, [Vector2(3.8, 5.6), Vector2(6.4, 7.0), Vector2(4.6, 3.6)])
	_morador("AvoPescador", "res://characters/avo-pescador.glb", 0.28, 1.66, Color(0.86, 0.54, 0.36), Vector2(0.734, 1.844), 0.95, [Vector2(-4.4, 14.0), Vector2(-0.8, 12.6), Vector2(-6.6, 12.0)])
