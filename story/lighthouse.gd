extends "res://story/dialogue_scene.gd"
const Trilha = preload("res://music/music.gd")
## A ilha do farol: o barco abandonado, o rasto, a torre e o Medalhao das Criaturas.
## Sem pressa e sem derrota: quem cai volta ao ultimo apoio.
signal achou_marca
signal entrou_farol
signal achou_medalhao
signal dormiram
const Pecas := preload("res://story/lighthouse_pieces.gd")
const LONGE := Vector3(-38, 60, 760)
const DOCA := Vector3(9,.74,71)
const TRILHA := [Vector2(9,65),Vector2(9,43),Vector2(38,42),Vector2(56,44),Vector2(68,53),Vector2(75,53),Vector2(92,62),Vector2(99,64),Vector2(103.8,67.32)]
const SOB := {&"bracoD": Vector3(-.28, -.25, .95), &"antebracoD": Vector3(-.12, .12, 1)}
var historia: Node3D
var mar: Node3D
var tela: Legenda
var ilha: Node3D
var festa := self  ## o convite le daqui
var convite := preload("res://party/invitation.gd").new()
var pecas := Pecas.new()
var navio: Node3D
var torre: Node3D
var rasto: Node3D
var medalhao: Node3D
var lanterna: Node3D
var modo := "espera"  ## espera, navio, rasto, torre, sobe, sai, barco, fim
var vistas := {}
const Polvo = preload("res://combat/bosses/lighthouse_octopus.gd")
var polvo: Polvo
var pad: bool:
	get: return convite.meio == Entradas.rotulo("X")
var _rumo := Label.new()
var apoio := Vector3.ZERO  ## ultimo sitio firme do mico la em cima
var _plano := Camera3D.new()
var _segurava := true
var _meio_objetivo := ""
var _braco: PoseAlvo
var _luz: OmniLight3D
var _vela: MeshInstance3D
var _lustre: MeshInstance3D


var _modelos := {}

func _modelo_de(q: Node) -> ModeloPersonagem:
	if not is_instance_valid(_modelos.get(q)):
		_modelos[q] = q.find_children("*", "ModeloPersonagem", true, false)[0]
	return _modelos[q]

func _ready() -> void:
	achou_marca.connect(func(): SomDaCena.tocar("achado",vila.menino.global_position))
	entrou_farol.connect(func(): SomDaCena.lugar("torre"); SomDaCena.tocar("porta",vila.menino.global_position))
	achou_medalhao.connect(func(): SomDaCena.tocar("medalhao",vila.menino.global_position))
	dormiram.connect(func(): SomDaCena.lugar("noite"))
	vila = historia.vila; tela = historia.tela; process_physics_priority = 6
	var camada := CanvasLayer.new(); camada.layer = 14; add_child(camada); camada.add_child(convite); convite.festa = self
	for q: Array in [["brasao", "Olhar a vela"], ["manchas", "Olhar o chão"], ["arca", "Abrir o baú"], ["porta", "Abrir"], ["cima", "Olhar para cima"], ["nicho", "Mexer na pedra"], ["fora", "Sair"], ["dormir", "Descansar"]]: convite.palavras[q[0]] = q[1]
	_plano.fov = 48.0; add_child(_plano)
	var l := OmniLight3D.new(); l.light_color = Color("ffd9a0"); l.light_energy = .55; l.omni_range = 4.0; l.position = Vector3(-.5, .4, 0); _plano.add_child(l); _luz = l; l.hide()


## Ecra escuro ou nao: junta tudo e poe os dois no atracadouro
func comecar() -> void:
	_falando = true; await tela.escurece(1.0, .8).finished
	# As duas ilhas usam coordenadas locais nos mapas de altura e no oceano.
	mar.farol.hide()
	vila.exterior.hide()
	vila.exterior.process_mode = PROCESS_MODE_DISABLED
	vila.ilha.hide()
	vila.ilha.acabamento.hide()
	vila.ilha.process_mode = PROCESS_MODE_DISABLED
	vila.get_node("Mar").hide()
	vila.set_physics_process(false)
	historia.porto.set_physics_process(false)
	historia.porto.ambiente.dentro(true)
	historia.porto.bando.hide()
	for morador in historia.porto.moradores: morador.hide()
	ilha = mar.costa
	ilha.process_mode = PROCESS_MODE_INHERIT
	ilha.show()
	ilha.hora(2.)
	ilha.ar_livre.background_color = Color("172748")
	ilha.firmamento.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	RenderingServer.instance_set_ignore_culling(ilha.firmamento.get_instance(),true)
	vila.menino.nivel_agua = 0.
	vila.menino.collision_mask |= 2
	mar.modo = "espera"; mar.rumo.process_mode = Node.PROCESS_MODE_DISABLED
	for c: Node in mar.rumo.get_children(): if c is CanvasLayer or c is CanvasItem or c is Node3D: c.hide()
	mar.barco.desembarcar(); mar.barco.set_physics_process(false); mar.barco.global_transform = Transform3D(Basis(Vector3.UP, 0.0), _ilha(Vector3(11.65, -.05, 71)))
	mar._agua.set_shader_parameter("amarra", Vector2(mar.barco.position.x, mar.barco.position.z)); mar._agua.set_shader_parameter("giro_amarra", PI * .5)
	for pose: PoseAlvo in mar._poses: pose.queue_free()
	mar._poses.clear(); vila.mico.collision_layer = vila.mico.camada_companheiro; vila.mico.collision_mask = vila.mico.mascara_mundo; vila.mico.set_physics_process(true)
	mar.camera.set_physics_process(false); mar.camera.set_process_unhandled_input(false)
	navio = load("res://world/lighthouse/broken_boat.gd").new(); navio.position = ilha.marcas.abandoned.position; navio.position.y = .12; ilha.add_child(navio)
	tela.preparar_apontador(_rumo)
	_rumo.hide()
	_vela = navio.get_node("VelaRasgada")
	navio.get_node("Verga").reparent(_vela)
	_rampa()
	_grava_marcas()
	add_child(dupla); dupla.preparar(vila.menino, vila.mico, vila.camera); dupla.trocou.connect(func(_q: StringName) -> void: objetivo())
	_poe(vila.menino, _ilha(DOCA), 0.0); _poe(vila.mico, _ilha(DOCA+Vector3(.65,0,-.4)), 0.0); _acende()
	vila.camera._guinada = 0.0; vila.camera._inclinacao = -.2; vila.camera.teletransportar(); vila.camera.camera.current = true; vila.mico.camera = vila.camera.camera
	Trilha.tocar("15-A-Escada-Partida_loop")
	SomDaCena.lugar("vento_alto")
	dupla.ativa = true; modo = "navio"; await get_tree().create_timer(.4).timeout; tela.escurece(0.0, 1.0)
	_mostra(navio.global_position + Vector3(-6,4,9), navio.global_position + Vector3.UP * 1.6, 0.); _conversa(true)
	await _fala("Mico", "Um barco quebrado... Será que tem alguém?", 3.0); _solta_camera(); _conversa(false)


func _ilha(p: Vector3) -> Vector3: return ilha.global_transform * p


var _suporte_lanterna: Node3D

func _acende() -> void:
	lanterna = load("res://sailing/lantern.gd").new(); lanterna.alcance_luz = 7.5; add_child(lanterna)
	if lanterna._suporte_mesh: lanterna._suporte_mesh.hide()
	_suporte_lanterna = OssosBussola.suporte(_corpo(vila.menino).esqueleto,"D")
	_braco = PoseAlvo.new(); _braco.alvo = SOB; _braco.objeto = "lanterna"; _braco.peso = .85; _corpo(vila.menino).esqueleto.add_child(_braco)


func _corpo(q: Node) -> ModeloPersonagem: return _modelo_de(q)


func _process(_dt: float) -> void:
	if _luz: _luz.visible = _plano.current and modo in ["navio", "sobe"] and not (medalhao and medalhao.visible)
	if lanterna == null: return
	if modo == "navio" and not _falando and vistas.is_empty():
		tela.apontar(_rumo, navio.global_position, _quem())
	elif _rumo.visible:
		_rumo.hide()
	# Tanto a vela como o lustre são mais largos que sua colisão.
	# Só ocultar a peça que cruza a linha de visão durante o controle livre.
	if modo == "navio" or modo == "rasto":
		_desobstruir(_vela)
	elif modo == "sobe":
		_desobstruir(_lustre)
	if is_instance_valid(_suporte_lanterna) and _braco.peso>0.:
		lanterna.global_position = _suporte_lanterna.global_position - Vector3.UP*.004
		lanterna.global_basis = _corpo(vila.menino).esqueleto.global_basis.orthonormalized()
	lanterna.visible = (not polvo or not polvo.ativo) and vila.menino.visible and modo != "fim" and not (medalhao and medalhao.visible)


func _desobstruir(peca: MeshInstance3D) -> void:
	var cam: Camera3D = vila.camera.camera
	if not cam.current:
		peca.show()
		return
	var de := peca.to_local(cam.global_position)
	var alvo := _quem()
	var para := peca.to_local(alvo.global_position + Vector3.UP*(.33 if alvo == vila.mico else .85))
	peca.visible = peca.get_aabb().grow(.12).intersects_segment(de,para) == null


func _grava_marcas() -> void:
	var casco: Transform3D = (navio.get_node("CascoPivo") as Node3D).transform; var arca := Transform3D(Basis(Vector3.UP, .34), Vector3(-1.65, load("res://world/lighthouse/build_broken_boat.gd").CONVES_Y, -.22))
	var m := pecas.marca(); m.name = "MarcaDoPai"; navio.add_child(m)
	m.transform = casco * arca * Transform3D(Basis(Vector3.UP, .05), Vector3(-.04, .392, .17)) * Transform3D(Basis(Vector3.UP, 0).scaled(Vector3.ONE * .046), Vector3(-.08, .0195, 0))


func objetivo() -> void:
	if _falando: tela.objetivo(""); return
	_meio_objetivo = convite.meio
	var troca := Entradas.rotulo("LB") if _meio_objetivo == Entradas.rotulo("X") else "Q"
	match modo:
		"navio": tela.objetivo("Investigue o barco quebrado: %d de 3" % vistas.size())
		"rasto": tela.objetivo("Siga o rastro até o farol")
		"torre": tela.objetivo("Procure pistas no farol")
		"sobe": tela.objetivo("%s   Troque para o Caju" % troca if dupla.atual() == &"menino" else "Suba até o brilho, lá no alto")
		"sai": tela.objetivo("Volte para fora")
		"barco": tela.objetivo("Volte para o barco do vovô")
		_: tela.objetivo("")


func _marca(de: Node3D, nome: String) -> Vector3: return (de.get_node(nome) as Node3D).global_position


func _longe(a: Vector3, b: Vector3) -> float: return Vector2(a.x - b.x, a.z - b.z).length()


func pista() -> String:
	if polvo and polvo.ativo: return ""
	if _falando or dupla._voando: return ""
	var p: Vector3 = _quem().global_position; var eu := dupla.atual() == &"menino"
	match modo:
		"navio":
			var melhor := ""; var perto := 1.7
			for c: String in ["arca", "manchas", "brasao"]:
				if vistas.has(c): continue
				# Marcador no centro da arca. Descontar metade da profundidade de 0,66 m.
				var raio := .5 if c == "brasao" else (.33 if c == "arca" else 0.0)
				var d := _longe(p, _marca(navio, c)) - raio
				if d < perto and (c == "brasao" or p.y > navio.global_position.y + .5): perto = d; melhor = c
			return melhor
		"rasto": if _longe(p, _marca(ilha, "porta")) < 1.8 and absf(p.y - _marca(ilha, "porta").y) < 1.8: return "porta"
		"torre": if eu and _longe(p, _marca(torre, "olhar_cima")) < 2.2: return "cima"
		"sobe": if not eu and _longe(p, _marca(torre, "nicho")) < 1.7 and p.y > _marca(torre, "pouso").y - .4: return "nicho"
		"sai": if _longe(p, _marca(torre, "saida")) < 1.7: return "fora"
		"barco": if eu and _longe(p, _ilha(DOCA)) < 2.0: return "dormir"
	return ""


func _physics_process(_dt: float) -> void:
	var segura := Input.is_action_pressed(&"agir"); var fazer: bool = convite.pedido or (segura and not _segurava); _segurava = segura; convite.pedido = false; convite.salto = false
	convite.queue_redraw()
	if modo in ["espera", "fim"] or _falando: return
	if modo == "rasto" and polvo and polvo.atualizar(_dt): return
	if modo == "sobe":
		if convite.meio != _meio_objetivo: objetivo()
		_ampara()
	var id := pista()
	if not fazer or id == "": return
	match id:
		"brasao", "manchas", "arca": _investiga(id)
		"porta": _entra()
		"cima": _olha_cima()
		"nicho": _pega()
		"fora": _sai()
		"dormir": _dorme()


## Cada viga alcancada fica guardada; cair nao obriga a comecar de novo
func _ampara() -> void:
	var m: Companheiro = vila.mico; var chao := torre.global_position.y
	if dupla.atual() != &"mico": return
	if m.is_on_floor() and m.global_position.y > chao + 5.6 and m.global_position.y > apoio.y - .6: apoio = m.global_position
	elif apoio != Vector3.ZERO and m.global_position.y < apoio.y - 2.6: _devolve()


func _devolve() -> void:
	_conversa(true); await tela.escurece(1.0, .25).finished
	_poe(vila.mico, apoio + Vector3.UP * .08, vila.mico.angulo_frente); vila.camera.teletransportar(); tela.escurece(0.0, .35)
	await _fala("Mico", ["Ops! Quase. De novo!", "Agora vai!", "Tô firme!"].pick_random(), 1.3); _conversa(false)


## --- o barco abandonado ---
func _investiga(c: String) -> void:
	vistas[c] = true; _conversa(true); var m := _marca(navio, c)
	match c:
		"brasao":
			# Ao examinar a vela pela borda, a dupla pode ficar entre o brasão e a lente.
			vila.menino.hide(); vila.mico.hide()
			_mostra(m + Vector3(-1.1, .7, 3.0), m); await _fala("Você", "Este desenho... É o brasão do livro!", 3.0); await _fala("Mico", "Então eles passaram por aqui.", 2.6)
		"manchas":
			_mostra(m + Vector3(.7, 1.5, -.9), m); await _fala("Mico", "Isso é... óleo de lanterna?", 2.6); await _fala("Você", "Derrubaram uma lanterna. Teve briga aqui!", 2.8)
		"arca":
			_mostra(m + Vector3(-.3, .95, 1.05), m + Vector3(0, -.1, 0)); await _fala("Você", "Espadas... e um machado de ferreiro.", 2.8)
			var marca := navio.get_node("MarcaDoPai") as Node3D; _mostra(marca.global_position + Vector3(-.03, .28, .17), marca.global_position, 1.1, 34.0)
			await get_tree().create_timer(.9).timeout; await _fala("Você", "Eu conheço esta marca. O martelo e a onda.", 3.2); achou_marca.emit(); await _fala("Você", "Foi o papai que fez!", 2.6)
			_mostra(m + Vector3(-.3, .95, 1.05), m + Vector3(0, -.1, 0), .7); _guarda_armas(); await _fala("Mico", "Guarda na mochila. A gente devolve para ele.", 3.2)
	if vistas.size() == 3:
		modo = "rasto"
		polvo = Polvo.new()
		polvo.ligar(self)
		_faz_rasto(); _mostra(Vector3(125,5,100), Vector3(114,10,76), 1.2, 60.); await _fala("Mico", "Olha! Tem mais no chão. Vai para o farol!", 3.2); await _fala("Você", "Fica perto de mim.", 2.0)
	if c == "brasao":
		vila.menino.show(); vila.mico.show()
	_solta_camera(); _conversa(false)


func retomar_na_porta() -> void:
	vistas = {"brasao": true, "manchas": true, "arca": true}
	_guarda_armas()
	_faz_rasto()
	modo = "rasto"
	if Polvo.Perfil.carga.has(Polvo.CHAVE):
		polvo = Polvo.new()
		polvo.ligar(self,true)
		vila.camera.teletransportar()
		return
	var p := _marca(ilha, "porta") + Vector3(-.25, 0, 0)
	_poe(vila.menino, p)
	_poe(vila.mico, p + Vector3(0, 0, .7))
	vila.camera.teletransportar()


func _guarda_armas() -> void:
	var armas := navio.find_child("Armas", true, false) as Node3D; var marca := navio.get_node("MarcaDoPai") as Node3D
	marca.hide()
	if armas: armas.hide()


func _faz_rasto() -> void:
	var pontos := [Vector2(129,109), Vector2(118.5,91), Vector2(118.5,77),Vector2(111,73),Vector2(102,72),TRILHA[-1]]
	rasto = pecas.rasto(pontos, _chao); ilha.add_child(rasto)


func _chao(q: Vector2) -> float:
	if absf(q.x-118.5)<1. and q.y>=77.:
		return maxf(.045,7.3-(q.y-77.)*.5)
	return maxf(.045,ilha.altura(q.x,q.y))


## --- o farol ---
func _entra() -> void:
	_conversa(true); await _fala("Você", "Está aberta... Tem alguém aí?", 2.6); await tela.escurece(1.0, .6).finished
	if torre == null: torre = load("res://world/lighthouse/lighthouse_interior.gd").new(); torre.position = LONGE; add_child(torre); await get_tree().physics_frame
	_lustre = torre.get_node("Lustre")
	dupla.set_physics_process(true); dupla.ativa = false; ilha.hide(); vila.camera.camera.environment = null
	_poe(vila.menino, _marca(torre, "entrada") + Vector3(0, .05, -.4), PI); _poe(vila.mico, _marca(torre, "entrada") + Vector3(.9, .05, -.2), PI)
	vila.camera._guinada = 0.0; vila.camera._inclinacao = -.12; vila.camera.teletransportar(); apoio = Vector3.ZERO
	modo = "torre"; entrou_farol.emit(); tela.escurece(0.0, .9); await _fala("Mico", "Que silêncio...", 2.0); await _fala("Você", "Só tem poeira. Faz tempo que ninguém mora aqui.", 3.2); dupla.ativa = true; _conversa(false)


func _olha_cima() -> void:
	_conversa(true); var n := _marca(torre, "nicho"); _mostra(torre.global_position + Vector3(-.8, 1.7, 2.2), n, 1.6, 55.0)
	await _fala("Mico", "Lá em cima! Alguma coisa brilhou!", 2.8); _mostra(torre.global_position + Vector3(-1.4, 7.6, 1.6), n, 1.8, 40.0); await _fala("Você", "A escada está quebrada. Eu não passo.", 2.8); await _fala("Mico", "Mas eu passo!", 1.8)
	Trilha.baixo = true
	modo = "sobe"; _solta_camera(); _conversa(false)


func _pega() -> void:
	Trilha.tocar()
	_conversa(true); var n := _marca(torre, "nicho"); var dentro := (torre.global_position + Vector3(0, n.y - torre.global_position.y, 0) - n).normalized()
	_mostra(n + dentro * 1.7 + Vector3(.5, .45, 0), n, .8); await get_tree().create_timer(.7).timeout; torre.abrir_nicho(); SomDaCena.tocar("nicho",n); await get_tree().create_timer(1.0).timeout; await _fala("Mico", "Achei! É bem redondo.", 2.4)
	await tela.escurece(1.0, .5).finished
	dupla.set_physics_process(true); dupla.ativa = false
	_poe(vila.menino, torre.global_position + Vector3(.4, .05, 1.9), 0.0); _poe(vila.mico, torre.global_position + Vector3(1.15, .05, 2.05), -.4); vila.mico.set_physics_process(false); vila.menino.set_physics_process(false)
	var peito: Vector3 = vila.menino.global_position + Vector3(0, .98, 0)
	medalhao = pecas.medalhao(); add_child(medalhao); medalhao.scale = Vector3.ONE * .085; medalhao.global_position = peito + Vector3(.02, -.13, .34); medalhao.rotation = Vector3(-.5, .1, 0)
	var maos := PoseAlvo.new(); maos.alvo = {&"bracoE": Vector3(.25, -.6, .75), &"antebracoE": Vector3(-.35, .45, .8), &"bracoD": Vector3(-.25, -.6, .75), &"antebracoD": Vector3(.35, .45, .8)}; maos.peso = 1.0; maos.segurar(medalhao,.085); maos.cabeca = Vector3(.3, 0, 0); _corpo(vila.menino).esqueleto.add_child(maos); _braco.peso = 0.0; lanterna.top_level = true
	Trilha.tocar("16-Luz-de-Volta")
	var luz := OmniLight3D.new(); luz.light_color = Color("ffd58a"); luz.light_energy = .36; luz.omni_range = 2.4; medalhao.add_child(luz); luz.position = Vector3(0, 4, 9)
	_mostra(peito + Vector3(-.55, .28, -1.92), peito + Vector3(.27, -.16, -.1), 0.0, 45.0); tela.escurece(0.0, .7)
	await _fala("Você", "Um medalhão... Tem bichos desenhados.", 3.0); _mostra(peito + Vector3(-.12, .34, -1.0), peito + Vector3(-.02, -.115, -.3), 1.4, 28.0); await get_tree().create_timer(1.8).timeout
	await _fala("Mico", "Para que serve?", 2.0); await _fala("Você", "Não sei. Mas vou guardar.", 2.6); achou_medalhao.emit()
	await tela.escurece(1.0, .4).finished; medalhao.hide(); maos.queue_free(); _braco.peso = .85; vila.menino.set_physics_process(true); vila.mico.set_physics_process(true)
	vila.camera._guinada = PI; vila.camera.teletransportar(); _solta_camera(); dupla.ativa = true; modo = "sai"; tela.escurece(0.0, .6); await _fala("Mico", "Estou com sono...", 2.0); _conversa(false)


func _sai() -> void:
	SomDaCena.lugar("vento_alto"); SomDaCena.tocar("porta_fechar",vila.menino.global_position)
	_conversa(true); await tela.escurece(1.0, .5).finished
	dupla.set_physics_process(true); dupla.ativa = false; ilha.show(); torre.hide(); torre.process_mode = Node.PROCESS_MODE_DISABLED
	var porta := _marca(ilha, "porta"); var p := porta + Vector3(-.25,0,0)
	_poe(vila.menino, p, PI); _poe(vila.mico, p + Vector3(0, 0, .7), PI); vila.camera._guinada = PI*.5; vila.camera.teletransportar()
	modo = "barco"; dupla.ativa = true; tela.escurece(0.0, .7); _conversa(false)


## --- a noite no barco ---
func _dorme() -> void:
	Trilha.tocar("17-Boa-Noite-Caju")
	_conversa(true); await _fala("Você", "Amanhã a gente continua.", 2.2); await tela.escurece(1.0, .8).finished
	dupla.set_physics_process(true); dupla.ativa = false; modo = "fim"; var b: Node3D = mar.barco
	for q: CharacterBody3D in [vila.menino, vila.mico]: q.set_physics_process(false); q.collision_layer = 0; q.velocity = Vector3.ZERO
	_braco.peso = 0.0; var eu: bool = true
	for q: CharacterBody3D in [vila.menino, vila.mico]:
		var a := q.get_node_or_null("Animador"); if a: a.process_mode = Node.PROCESS_MODE_DISABLED
		_corpo(q).rotation = Vector3.ZERO
		q.global_transform = b.global_transform * Transform3D(Basis(Vector3.UP, 0) * Basis(Vector3.RIGHT, PI * .5), Vector3(.24, .8, .16) if eu else Vector3(-.33, .8, .78)); eu = false; q.reset_physics_interpolation()
	var cama := pecas.cama(); b.add_child(cama); cama.position = Vector3(0, .72, .9); lanterna.hide(); mar.rumo.lanterna.show()
	_mostra(b.global_transform * Vector3(-1.55, 1.95, 2.45), b.global_transform * Vector3(.0, .82, 1.0), 0.0, 46.0); tela.escurece(0.0, 1.6)
	await get_tree().create_timer(2.6).timeout; await _fala("Você", "Boa noite, Caju.", 2.4); await _fala("Mico", "Boa noite. A gente vai achar ele.", 3.0)
	for q: CharacterBody3D in [vila.menino, vila.mico]: if _corpo(q).cara: _corpo(q).cara.expressao(&"piscar", .5)
	await get_tree().create_timer(1.6).timeout
	_mostra(b.global_transform * Vector3(-5, 3.4, 9), Vector3(62,23,68), 5.0, 58.0); await get_tree().create_timer(5.4).timeout
	await tela.escurece(1.0, 1.6).finished; _volta_ao_mar(); dormiram.emit()


func _volta_ao_mar() -> void:
	ilha.hide()
	ilha.acabamento.hide()
	ilha.process_mode = PROCESS_MODE_DISABLED
	vila.camera.camera.environment = null
	vila.exterior.show()
	vila.exterior.process_mode = PROCESS_MODE_INHERIT
	vila.ilha.process_mode = PROCESS_MODE_ALWAYS
	vila.get_node("Mar").show()
	vila.set_physics_process(true)
	historia.porto.set_physics_process(true)
	historia.porto.bando.show()
	mar.farol.show()


## --- ajudas ---
func _mostra(de: Vector3, para: Vector3, t := 1.0, campo := 48.0) -> void:
	var fim := Transform3D(Basis.IDENTITY, de).looking_at(para); var agora := get_viewport().get_camera_3d()
	if t <= 0.0 or agora == null: _plano.global_transform = fim; _plano.fov = campo; _plano.reset_physics_interpolation(); _plano.current = true; return
	if agora != _plano: _plano.global_transform = agora.global_transform; _plano.fov = agora.fov
	_plano.current = true; var w := _plano.create_tween().set_parallel().set_trans(Tween.TRANS_SINE); w.tween_property(_plano, "global_transform", fim, t); w.tween_property(_plano, "fov", campo, t)


func _solta_camera() -> void: vila.camera.camera.current = true


func _poe(quem: CharacterBody3D, onde: Vector3, frente := 0.0) -> void:
	quem.global_transform = Transform3D(Basis.IDENTITY, onde); quem.velocity = Vector3.ZERO; quem.angulo_frente = frente; quem.corpo.rotation = Vector3(0, frente, 0); quem.reset_physics_interpolation()


func _fala(nome: String, texto: String, t := 2.6) -> void:
	var c := _corpo(vila.mico if nome == "Mico" else vila.menino)
	if c.cara: c.cara.falar(texto, t)
	tela.diz(nome, texto); await get_tree().create_timer(t, false).timeout; tela.diz("", ""); await get_tree().create_timer(.18, false).timeout


## Centro de cada degrau que resta, de baixo para cima
func degraus() -> Array:
	var r := []
	for c: Node in torre.get_node("ColisaoEscada").get_children(): if c is CollisionShape3D: r.append((c as Node3D).global_position + Vector3.UP * .08)
	r.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.y < b.y); return r

# Passarela de manutenção na reentrância da falésia, até abaixo da linha de nado.
func _rampa() -> void:
	var madeira := Pecas.new()
	var corpo := StaticBody3D.new()
	corpo.name = "RampaDeServico"
	ilha.add_child(corpo)
	var inicio := Vector3(118.5,7.3,77)
	var passo := Vector3(0,-.15,.3)
	for i in 55:
		var p := inicio + passo*i
		madeira.caixa(p-Vector3.UP*.09,Vector3(2.4,.18,.31),["8b6545","795035","956941"][i%3])
		if i%10 == 0:
			for lado in [-1.13,1.13]:
				var topo := p+Vector3(lado,.72,0)
				madeira.tubo(Vector3(topo.x,-4,topo.z),topo,.093,"65452e",9)
	# Cabos laterais até o último poste em seco. A ponta submersa é aberta.
	for lado in [-1.13,1.13]:
		var a := inicio+Vector3(lado,.65,0)
		madeira.tubo(a,a+passo*40,.046,"c49a63",8)
		var guia := CollisionShape3D.new()
		var forma := BoxShape3D.new()
		forma.size = Vector3(.14,.74,passo.length()*40)
		guia.shape = forma
		guia.rotation.x = atan(.5)
		guia.position = a+passo*20-Vector3.UP*.32
		corpo.add_child(guia)
	for lado in [-.68,.68]:
		var base := inicio+Vector3(lado,-.24,0)
		madeira.viga(base,base+passo*54,.19,"5b3e2d")
	madeira.juntar(corpo,"Madeira",0.,false)
	var col := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = Vector3(2.4,.22,passo.length()*55)
	col.shape = caixa
	col.rotation.x = atan(.5)
	col.position = inicio+passo*27-Vector3.UP*.11
	corpo.add_child(col)
