extends Node3D

## Cena jogável. O ensaio recebe a criatura fornecida junto com o extra da
## prova. Não a incorpora ao jogo. O sistema é o mesmo de PEDIDOS.txt.
const Sistema := preload("res://effects/ground.gd")
const Terreno := preload("res://effects/terrain.gd")
const F := preload("res://world/lighthouse/build_lighthouse.gd")
const Vila := preload("res://world/village/village.tscn")
const PATAS := [
	Vector3(-.631885,-.552653,-.600921), Vector3(.762284,-.583867,-.561818),
	Vector3(-.534709,-.579495,.707987), Vector3(.421725,-.575715,.732119)]
@export var modelo := "res://characters/dreams/s-rochas.glb"
@export var automatico := true
@export var com_efeitos := true
var vila
var ilha: Node3D
var menino: Jogador
var mico: CharacterBody3D
var efeitos: Sistema
var orientacao: Node3D
var criatura: Node3D
var descanso := Vector3.ZERO
var centro := Vector3.ZERO
var tempo_queda := -1.
var tempo := 0.
var raio := 1.28
var areia: Terreno

## Antes da integração os ensaios fazem a ligação. Depois dela reutilizam
## a própria instância do jogo. O controle A/B fica sem o nó por completo.
static func ligar_mundo(mundo: Node3D, ativar := true) -> Sistema:
	var fx := mundo.get_node_or_null("EfeitosDeChao") as Sistema
	if not ativar:
		if fx: fx.free()
		return null
	if not fx:
		fx = Sistema.new()
		fx.ligar(mundo,mundo.menino,mundo.mico)
	return fx

func _ready() -> void:
	vila = Vila.instantiate()
	add_child(vila)
	ilha = IlhaFarol.new()
	ilha.position = Vector3(-38,0,420)
	ilha.rotation.y = PI
	add_child(ilha)
	vila.get_node("Mar").material_override.set_shader_parameter("mar_alto",1.)
	menino = vila.menino
	mico = vila.mico
	orientacao = Node3D.new()
	add_child(orientacao)
	if not automatico: menino.referencia_camera = orientacao
	efeitos = ligar_mundo(vila,com_efeitos)
	colocar(-7.3,11.67)
	if automatico and ResourceLoader.exists(modelo): preparar_criatura(-4.88,11.41)

func ponto(x: float, z: float, y := INF) -> Vector3:
	return ilha.to_global(Vector3(x,F.relevo_ilha(x,z) if y==INF else y,z))

func colocar(x: float, z: float, y := INF, altura := .036, azimute := .21) -> void:
	menino.global_position = ponto(x,z,y)+Vector3.UP*altura
	menino.velocity = Vector3.ZERO
	menino.reset_physics_interpolation()
	mico.global_position = menino.global_position+Vector3(.68,.16,-.46)
	mico.velocity = Vector3.ZERO
	mico.reset_physics_interpolation()
	vila.camera._guinada = azimute
	vila.camera.teletransportar()
	if efeitos: efeitos.limpar()

func _altura(pos: Vector3) -> float:
	# Usar exatamente a superfície visível, inclusive no ensaio de controle.
	if not areia:
		if efeitos:
			for t in efeitos.piso.terrenos:
				if ilha.is_ancestor_of(t.no):
					areia = t
					break
		if not areia:
			areia = Terreno.new()
			for v in ilha.find_children("*","MeshInstance3D",true,false):
				if areia.ler_malha(v): break
	var h := areia.ler(pos)
	return h.p.y if not h.is_empty() else pos.y

func preparar_criatura(x: float, z: float, escala := 1.43, angulo := PI+.10) -> void:
	if not criatura:
		var cena := load(modelo) as PackedScene
		if not cena: return
		criatura = cena.instantiate()
		add_child(criatura)
	centro = ponto(x,z)
	centro.y = _altura(centro)
	raio = escala*1.18
	# Plano dos apoios: corrigir arfagem, rolagem e cota em conjunto.
	# O corpo fica inteiro. As patas são as extremidades medidas do GLB.
	var b := Basis(Vector3.UP,angulo).scaled(Vector3.ONE*escala)
	descanso = centro+Vector3.UP*.57*escala
	for i in 5:
		var erro := 0.
		var xx := .0001
		var zz := .0001
		var ex := 0.
		var ez := 0.
		for pata in PATAS:
			var local: Vector3 = b*pata
			var q := descanso+local
			var dy := _altura(q)-q.y
			erro += dy
			ex += dy*local.x
			ez += dy*local.z
			xx += local.x*local.x
			zz += local.z*local.z
		descanso.y += erro*.25
		b = Basis(Vector3.BACK,ex/xx)*Basis(Vector3.RIGHT,-ez/zz)*b
	criatura.global_transform = Transform3D(b,descanso+Vector3.UP*3.1)
	criatura.reset_physics_interpolation()

func soltar() -> void:
	tempo_queda = 0.

func _physics_process(dt: float) -> void:
	tempo += dt
	if automatico and criatura and tempo>=1.15 and tempo-dt<1.15: soltar()
	if tempo_queda<0. or not criatura: return
	tempo_queda += dt
	var altura := maxf(0.,3.1-9.4*tempo_queda*tempo_queda)
	criatura.global_position = descanso+Vector3.UP*altura
	if altura<=0.:
		tempo_queda = -1.
		if efeitos: efeitos.impacto_grande(centro,raio,1.,criatura)
