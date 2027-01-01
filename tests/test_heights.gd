extends SceneTree
## Força o pior caso: mesmo chegando aos marcadores da história, o menino
## não pode ativar com "agir" o que pertence ao Caju.
class Cena extends Node3D:
	var vila: Node3D
	var tela: Legenda

var cena := Cena.new()
var falhas := 0
var contas := 0
var m: Jogador
var saltos := 0

func _initialize() -> void:
	executar.call_deferred()

func ver(ok: bool, texto: String) -> void:
	contas += 1
	if not ok:
		falhas += 1
		print("FALHA ",texto)

func quadros(n: int) -> void:
	for i in n: await physics_frame

func tentar(n: Node3D, ponto: Vector3, nome: String, alto: bool) -> void:
	var etapa: String = n.modo
	m.velocity = Vector3.ZERO
	m.global_position = ponto + Vector3.UP*.03
	m.reset_physics_interpolation()
	await quadros(20)
	ver(m.is_on_floor() and absf(m.global_position.y-ponto.y)<.12, nome+" apoiado na partida")
	var inicio := m.global_position
	var pico := 0.0
	saltos = 0
	var liberou := false
	for k in 85:
		if k == 0 or k == 23: Input.action_press(&"saltar")
		if k == 21 or k == 25: Input.action_release(&"saltar")
		if k in [3,24,55,78]: Input.action_press(&"agir")
		if k in [5,26,57,80]: Input.action_release(&"agir")
		await physics_frame
		pico = maxf(pico,m.global_position.y-inicio.y)
		liberou = liberou or n.pista() != "" or n.modo != etapa or n._falando
	print("ALTOS ",nome, " de ",inicio," saltos=",saltos," ganho=",pico, " fim=",m.global_position," liberou=",liberou)
	ver(not liberou and n.dupla.atual() == &"menino", nome+" exige o mico")
	if not alto:
		ver(saltos == 2 and pico < 2.0 and pico > 1.7,nome+" impulso real, limitado")
	else:
		ver(m.global_position.distance_to(ponto) < .25, nome+" termina no marcador alto")

func executar() -> void:
	root.add_child(cena)
	var porto = load("res://world/harbour.tscn").instantiate()
	cena.add_child(porto)
	cena.vila = porto.vila
	cena.vila.mudar(false)
	cena.tela = Legenda.new()
	cena.add_child(cena.tela)
	m = cena.vila.menino
	m.saltou.connect(func(): saltos += 1)
	cena.vila.mico.set_physics_process(false)
	var farol: Node3D = load("res://story/lighthouse.gd").new()
	farol.historia = cena
	cena.add_child(farol)
	farol.add_child(farol.dupla)
	farol.dupla.preparar(m,cena.vila.mico,cena.vila.camera)
	farol.dupla.ativa = true
	farol.torre = InteriorFarol.new()
	farol.torre.position = farol.LONGE
	farol.add_child(farol.torre)
	farol.modo = "sobe"
	await quadros(5)
	await tentar(farol,farol.torre.global_position+Vector3(0,0,1.9),"torre/solo",false)
	await tentar(farol,farol._marca(farol.torre,"pouso"),"torre/nicho",true)
	farol.modo = "fim"
	var ferraria: Node3D = load("res://story/smithy.gd").new()
	ferraria.historia = cena
	ferraria.dupla = farol.dupla
	cena.add_child(ferraria)
	ferraria.forja = ForjaMestre.new()
	ferraria.forja.position = ferraria.SALA
	ferraria.add_child(ferraria.forja)
	ferraria.modo = "sobe"
	await quadros(5)
	await tentar(ferraria,ferraria._marca(ferraria.forja,"entrada"),"ferraria/solo",false)
	await tentar(ferraria,ferraria._marca(ferraria.forja,"espreita"),"ferraria/janela",true)
	ferraria.modo = "fim"
	farol.dupla.ativa = false
	var noite: Node3D = load("res://story/night.gd").new()
	noite.historia = cena
	cena.add_child(noite)
	noite.modo = "subir"
	noite.dupla.ativa = true
	await tentar(noite,cena.vila.converter("tavern",Vector3(-3.4,1.62,2.4)),"taverna/rede",false)
	await tentar(noite,cena.vila.converter("tavern",Vector3(-3.4,4.679,.8)),"taverna/varanda",true)
	cena.queue_free()
	await process_frame
	ver(contas == 18, "seis tentativas completas")
	print("TESTES ALTOS ",contas,", falhas ",falhas)
	quit(1 if falhas > 0 else 0)
