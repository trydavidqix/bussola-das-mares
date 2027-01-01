class_name Cidade
extends "res://world/solid_scenery.gd"
## Cidade portuaria (parte 1): cais com 3 molhes e vaga para o barco, rua do
## mercado em curva suave com 10 casas distintas e 8 bancas, praca com fonte,
## arvore e ferraria, 3 rotas de trepar ate aos telhados e encosta/fundo do mar.

const ObraCidadeScript = preload("res://world/city/build_city.gd")
const Objetos := preload("res://world/kit/props.gd")
const PreloadSoltos := preload("res://world/loose_items/loose_items.gd")

var _construido: bool = false
var _velas_moinho: Node3D = null
var _fumaca_mm: MultiMesh = null
var _chamine_topo: Vector3 = Vector3.ZERO
var _tempo: float = 0.0

const Oficina := preload("res://world/village/workshop.gd")
static var macio := true  ## formas roladas


func _garantir_construido() -> void:
	if _construido:
		return
	_construido = true

	# A obra arredondada usa sempre a semente 2026. A cena contém a mesma
	# geometria e as mesmas colisões. A feira e os efeitos têm estado por instância.
	if not macio or not _abrir_porto():
		_montar_porto()

	_construir_marcadores()
	_construir_luzes()
	_atualizar_fumaca(0.0)

const ARQUIVO := "res://world/city/porto_pronto.scn"


const Leitura := preload("res://world/city/harbour_reading.gd")
var pacote: PackedScene

static func adiantar(pai: Node, preparar := false) -> Leitura:
	if not macio or not ResourceLoader.exists(ARQUIVO): return null
	var leitura := Leitura.new(ARQUIVO, preparar)
	pai.add_child(leitura)
	return leitura


func _abrir_porto() -> bool:
	if not ResourceLoader.exists(ARQUIVO):
		return false
	var cena := pacote if pacote else load(ARQUIVO) as PackedScene
	pacote = null
	if not cena:
		return false
	var porto := cena.instantiate() as Node3D
	if not porto.has_meta("mercado") or not porto.has_meta("kit"):
		porto.free()
		return false
	_abastecer(porto)
	_velas_moinho = porto.get_node(porto.get_meta("velas")) as Node3D
	var fumaca := porto.get_node(porto.get_meta("fumaca")) as MultiMeshInstance3D
	_fumaca_mm = fumaca.multimesh
	_chamine_topo = porto.get_meta("topo")
	# A raiz do pacote é temporária. Os filhos passam a pertencer ao porto instanciado.
	for item: Node in porto.find_children("*", "", true, false):
		item.owner = null
	for parte: Node in porto.get_children():
		porto.remove_child(parte)
		add_child(parte)
	porto.free()
	return true


## O pacote guarda a disposição inicial. Posições, apoios e golpes continuam
## nas peças criadas pelo mesmo sistema de objetos soltos da montagem ao vivo.
func _abastecer(porto: Node3D) -> void:
	# A ferraria identifica a malha do kit por referência e reaproveita o corpo
	# sólido do objeto. O PackedScene salva essas malhas como cópias internas.
	var kit: Dictionary = porto.get_meta("kit")
	for caminho: NodePath in kit:
		var objeto := porto.get_node(caminho) as MeshInstance3D
		objeto.mesh = Objetos.malha(kit[caminho])
	var feira := porto.get_node("Soltos") as PreloadSoltos
	feira.piso = ObraCidadeScript.altura_calcada
	for item: Dictionary in porto.get_meta("mercado"):
		var id := feira.incluir(item.tipo, item.modelo, item.malha, item.pose, item.tom, item.banca, item.suporte)
		var p := feira.itens[id]
		p.cor = item.cor
		p.bases = item.bases
		p.desnivel = item.desnivel
		if p.tipo == "banca":
			p.estrutura = porto.get_node(item.balcao) as StaticBody3D
			p.painel = p.estrutura.get_node("Balcao") as MeshInstance3D
			feira.bancas.append(p)
	feira.finalizar_cidade.call_deferred(ObraCidadeScript.FERRARIA_POS)


func _montar_porto() -> void:
	Oficina.redondo = macio
	var obra: Object = ObraCidadeScript.new()
	var refs: Dictionary = obra.montar(self)
	Oficina.redondo = false

	var colisoes: Array = refs["colisoes"] as Array
	for m_node: Variant in colisoes:
		if m_node is MeshInstance3D:
			_adicionar_colisao(m_node as MeshInstance3D)

	_velas_moinho = refs.get("velas_moinho", null) as Node3D
	_fumaca_mm = refs.get("fumaca_mm", null) as MultiMesh
	_chamine_topo = refs.get("chamine_topo", Vector3.ZERO) as Vector3


func _construir_marcadores() -> void:
	var marcas: Dictionary = ObraCidadeScript.marcadores_cidade()
	for nome_m: String in marcas.keys():
		var dados: Dictionary = marcas[nome_m] as Dictionary
		var pos: Vector3 = dados["pos"] as Vector3
		var olhar: Vector3 = dados["olhar"] as Vector3
		var mk := Marker3D.new()
		mk.name = nome_m
		mk.position = pos
		var dir := Vector3(olhar.x - pos.x, 0.0, olhar.z - pos.z)
		if dir.length_squared() > 1e-4:
			mk.basis = Basis.looking_at(dir.normalized(), Vector3.UP)
		add_child(mk)

func _construir_luzes() -> void:
	# Nenhuma luz com sombra (o sol e do jogo); ate 6 luzes pontuais sem sombra.
	var pontos_luz: Array = [
		["LuzForja", ObraCidadeScript.FERRARIA_POS + Vector3(0.0, 1.65, -3.2), Color("ff8630"), 2.4, 10.5],
		["LuzPraca", Vector3(20.2, 7.2, -57.5), Color("ffd590"), 1.1, 12.0],
		["LuzRua1", ObraCidadeScript.rua_ponto(0.24, 0.0, 3.8), Color("ffcf80"), 1.0, 10.0],
		["LuzRua2", ObraCidadeScript.rua_ponto(0.70, 0.0, 3.8), Color("ffcf80"), 1.0, 10.0],
		["LuzFarol", Vector3(-34.0, 13.6, 10.0), Color("ffe69c"), 2.6, 18.0],
	]
	for pl: Array in pontos_luz:
		var l := OmniLight3D.new()
		l.name = str(pl[0])
		l.position = pl[1] as Vector3
		l.light_color = pl[2] as Color
		l.light_energy = float(pl[3])
		l.omni_range = float(pl[4])
		l.shadow_enabled = false
		add_child(l)

func _atualizar_fumaca(_delta: float) -> void:
	if _fumaca_mm == null:
		return
	var total := _fumaca_mm.instance_count
	for i in total:
		var u := fposmod(float(i) / float(total) + _tempo * 0.14, 1.0)
		var esc := lerpf(0.32, 1.42, u) * sin(clampf(u * 1.05, 0.05, 0.98) * PI)
		esc = maxf(esc, 0.14)
		var deriva := Vector3(u * 2.1 + sin(_tempo * 1.4 + i) * 0.25, u * 5.6, -u * 0.9 + cos(_tempo * 1.1 + i) * 0.22)
		var bas := Basis(Vector3.UP, _tempo * 0.35 + i * 0.7).scaled(Vector3.ONE * esc)
		_fumaca_mm.set_instance_transform(i, Transform3D(bas, _chamine_topo + deriva))

func _process(delta: float) -> void:
	_tempo += delta
	if _velas_moinho != null:
		_velas_moinho.rotate_object_local(Vector3.BACK, delta * 0.42)
	_atualizar_fumaca(delta)
