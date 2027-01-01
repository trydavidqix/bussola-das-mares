extends "res://story/dialogue_scene.gd"
const Trilha = preload("res://music/music.gd")
## A noite da fuga: janela do quarto, taverna fechada, equipamento e barco do avo. Sem pressa e sem derrota.
signal ouviram
signal reconheceu
signal fugiu
signal entrou_taverna
signal tudo_pronto
signal partiu
const Rede := preload("res://story/hammock.gd")
const INTERIOR := "res://party/night.tscn"
const SALA_CASA := "res://world/house/night_room.tscn"
const LONGE := Vector3(60, 82.3, 154)  ## onde o interior fica, fora da vista do porto
const REDE := Vector3(-3.4, 1.62, 1.36)
const PORTA_TAVERNA := Vector2(0, 1.0)
const PARTIDA := Vector2(-8.3, 10.9)  ## tabuado ao lado do barco
const COISAS := {&"mochila": "A minha mochila!", &"faixa": "A faixa azul do papai.", &"lanterna": "A lanterna. Assim não fica escuro.", &"corda": "Uma corda sempre ajuda.", &"luneta": "A luneta do vovô!", &"comida": "Peguei a comida!"}
const ALTAS := [&"luneta", &"comida"]  ## so o mico chega la
var historia: Node3D
var tela: Legenda
var rede: Node3D
var sala: Node3D
var escada := preload("res://story/stairs.gd").new()
var livro: LivroBrasoes
var modo := "espera"  ## espera, vozes, livro, janela, rua, porta, subir, equipar, saida, pier, fim
var levadas := {}
var festa := self  ## o convite le daqui
var _meio_objetivo := ""
var convite := preload("res://party/invitation.gd").new()
var cena_sala: PackedScene
var _segurava := true
var _aviso := 0.0


func _ready() -> void:
	fugiu.connect(func(): SomDaCena.tocar("janela",vila.menino.global_position))
	entrou_taverna.connect(func(): SomDaCena.lugar("taverna"))
	partiu.connect(func(): SomDaCena.lugar("mar_aberto"))
	vila = historia.vila; tela = historia.tela
	var camada := CanvasLayer.new(); camada.layer = 14; add_child(camada); camada.add_child(convite); convite.festa = self
	for q: Array in [["escada", "Espiar da escada"], ["livro", "Abrir o livro"], ["janela", "Sair pela janela"], ["varanda", "Entrar pela janela"], ["pegar", "Pegar"], ["porta", "Abrir"], ["fora", "Sair"], ["barco", "Partir"]]: convite.palavras[q[0]] = q[1]
	add_child(dupla); dupla.preparar(vila.menino, vila.mico, vila.camera); dupla.trocou.connect(func(_q: StringName) -> void: objetivo())
	rede = Rede.new().montar(); rede.transform = vila.lotes.tavern.transform * Transform3D(Basis.IDENTITY,REDE); add_child(rede)
	add_child(escada); escada.tela = tela
	if escada.cena == null and ResourceLoader.exists(SALA_CASA): escada.cena = load(SALA_CASA)
	if cena_sala == null and ResourceLoader.exists(INTERIOR): cena_sala = load(INTERIOR)


## Todas as pecas da noite ja estao no jogo?
func completa() -> bool:
	return escada.cena != null and cena_sala != null and ResourceLoader.exists("res://characters/%s.glb" % escada.capitao_glb)


## Depois do "vai dormir": escurece, passa um tempo e ouvem-se vozes la embaixo
func anoitecer() -> void:
	SomDaCena.lugar("noite")
	_falando = true; modo = "vozes"; await tela.escurece(1.0, 1.0).finished
	if historia.volta != null: historia.volta.modo = "acabou"; historia.volta._mostra(); historia.volta.process_mode = Node.PROCESS_MODE_DISABLED; historia.volta.convite.hide()
	_dorme_a_vila(); vila.trancada = true
	if not vila.dentro: vila.mudar(true)
	_poe(vila.menino, vila.origem_quarto + Vector3(.9, .05, .9), PI); _poe(vila.mico, vila.origem_quarto + Vector3(.2, .05, .6), PI)
	Trilha.tocar()
	tela.diz("", "( mais tarde, naquela noite... )"); await get_tree().create_timer(2.2, false).timeout; tela.diz("", ""); await tela.escurece(0.0, 1.0).finished
	await _fala("Mico", "Ei... está ouvindo? Vozes lá embaixo.", 2.8); await _fala("Você", "Vamos espiar. Sem barulho.", 2.4)
	_conversa(false)


func _espia() -> void:
	_conversa(true); await tela.escurece(1.0, .5).finished
	vila.quarto.hide(); escada.tocar(); await escada.acabou
	vila.quarto.show(); vila.vista_quarto.current = true
	_poe(vila.menino, vila.origem_quarto + Vector3(.6, .05, .4)); _poe(vila.mico, vila.origem_quarto + Vector3(1.3, .05, .7)); modo = "livro"; ouviram.emit()
	await tela.escurece(0.0, .6).finished; await _fala("Você", "O brasão do mapa! Vamos procurar no livro.", 3.0); _conversa(false)


func _le() -> void:
	_conversa(true)
	if livro == null: livro = LivroBrasoes.new(); add_child(livro)
	Trilha.tocar("11-O-Livro-e-a-Agulha_loop")
	if not livro.acertou.is_connected(Trilha.tocar): livro.acertou.connect(Trilha.tocar)
	livro.abrir(); var certo: bool = await livro.fechou
	Trilha.tocar()
	if not certo: _conversa(false); return
	reconheceu.emit()
	await _fala("Você", "É este! O papai deve estar lá.", 2.8); await _fala("Mico", "Então a gente precisa salvar o papai!", 2.8); await _fala("Você", "Vamos. Pela janela!", 2.2)
	_conversa(false); vila.trancada = true; comecar()


func _dorme_a_vila() -> void:
	historia.relogio.hora(historia.porto, 2.0, 1.0)
	for m: Morador in historia.porto.moradores.duplicate():
		historia.porto.moradores.erase(m); m.visible = false; m.process_mode = Node.PROCESS_MODE_DISABLED
	if historia.pesca != null: historia.pesca.painel.hide()


## Chamado quando os dois decidem salvar o papai, ainda no quarto
func comecar() -> void:
	Trilha.tocar("12-Pela-Janela_loop")
	modo = "janela"; _dorme_a_vila()
	objetivo()


func objetivo() -> void:
	if _falando: tela.objetivo(""); return
	var troca := Entradas.rotulo("LB") if convite.meio == Entradas.rotulo("X") else "Q"
	match modo:
		"vozes": tela.objetivo("Vá até a porta do quarto e escute")
		"livro": tela.objetivo("Abra o livro de brasões")
		"janela": tela.objetivo("Vá até a janela do quarto")
		"rua", "porta": tela.objetivo("Vá até a taverna da vovó, sem fazer barulho")
		"subir": tela.objetivo("%s   Troque para o Caju" % troca if dupla.atual() == &"menino" else "Suba pela rede, pelo lado de fora, até a varanda")
		"equipar":
			var faltam_altas := ALTAS.any(func(c: StringName) -> bool: return not levadas.has(c)); var baixas := COISAS.size() - ALTAS.size(); var feitas := 0
			for c: StringName in levadas: if c not in ALTAS: feitas += 1
			if feitas == baixas and faltam_altas and dupla.atual() == &"menino": tela.objetivo("O resto está no alto. %s   Troque para o Caju" % troca)
			else: tela.objetivo("Pegue as coisas da viagem: %d de %d" % [levadas.size(), COISAS.size()])
		"saida": tela.objetivo("Tudo pronto! Saiam pela porta")
		"pier": tela.objetivo("Vá até o barco do vovô, no píer")
		_: tela.objetivo("")


func _plano(p: Vector3) -> Vector2: return Vector2(p.x, p.z)


func pista() -> String:
	if _falando or dupla._voando: return ""
	var p: Vector3 = _quem().global_position
	match modo:
		"vozes": if vila.dentro and p.z - vila.origem_quarto.z < -2.4 and absf(p.x - vila.origem_quarto.x) < 1.5: return "escada"
		"livro": if vila.dentro: return "livro"
		"janela":
			var q: Vector3 = p - vila.origem_quarto
			if vila.dentro and q.z > 2.2 and absf(q.x) < 1.6: return "janela"
		"rua": if not vila.dentro and _plano(p).distance_to(vila.plano("tavern",PORTA_TAVERNA.x,PORTA_TAVERNA.y)) < 2.2: return "porta"
		"subir": if dupla.atual() == &"mico" and _na_varanda(): return "varanda"
		"equipar": if _perto() != &"": return "pegar"
		"saida": if p.distance_to(_marca("saida")) < 1.7: return "fora"
		"pier": if dupla.atual() == &"menino" and _plano(p).distance_to(_plano(vila.get_node("barco").global_position)) < 2.0: return "barco"
	return ""


func _na_varanda() -> bool:
	var p: Vector3 = vila.lotes.tavern.to_local(vila.mico.global_position)
	return p.y > 4.5 and p.z < 1.5 and p.z > -.2 and absf(p.x) < 5.0 and vila.mico.is_on_floor()


func _marca(nome: String) -> Vector3: return (sala.get_node(nome) as Node3D).global_position


## A coisa ao alcance de quem o jogador comanda. As altas pedem o mico la em cima.
func _perto() -> StringName:
	var p: Vector3 = _quem().global_position; var qual := &""; var menor := 1.35
	for c: StringName in COISAS:
		if levadas.has(c): continue
		if c in ALTAS and dupla.atual() != &"mico": continue
		var m := _marca("item_" + c); var d := _plano(p).distance_to(_plano(m))
		if absf(p.y - m.y) < (.7 if c in ALTAS else 1.5) and d < menor: menor = d; qual = c
	return qual


func _physics_process(dt: float) -> void:
	var segura := Input.is_action_pressed(&"agir"); var fazer: bool = convite.pedido or (segura and not _segurava); _segurava = segura; convite.pedido = false; convite.salto = false
	convite.queue_redraw()
	if modo in ["espera", "fim"] or _falando: return
	if modo in ["subir", "equipar"] and convite.meio != _meio_objetivo:
		_meio_objetivo = convite.meio
		objetivo()
	var id := pista(); _aviso -= dt
	if id == "barco": Trilha.tocar()
	if not fazer or id == "":
		if modo == "equipar" and fazer: _alto_demais()
		return
	match id:
		"escada": _espia()
		"livro": _le()
		"janela": _foge()
		"porta": _trancada()
		"varanda": _entra()
		"pegar": _pega(_perto())
		"fora": _sai()
		"barco": _parte()


func _fala(nome: String, texto: String, t := 2.6) -> void:
	var quem: CharacterBody3D = {"Você": vila.menino, "Mico": vila.mico}.get(nome)
	if quem != null:
		var corpo := quem.find_children("*", "ModeloPersonagem", true, false)
		if not corpo.is_empty() and corpo[0].cara: corpo[0].cara.falar(texto, t)
	tela.diz(nome, texto); await get_tree().create_timer(t, false).timeout; tela.diz("", ""); await get_tree().create_timer(.18, false).timeout


func _poe(quem: CharacterBody3D, onde: Vector3, frente := 0.0) -> void:
	quem.global_position = onde; quem.velocity = Vector3.ZERO; quem.angulo_frente = frente; quem.corpo.rotation.y = frente; quem.reset_physics_interpolation()


func _foge() -> void:
	_conversa(true)
	await _fala("Mico", "Pela janela? Adoro janelas!", 2.4); await _fala("Você", "Shhh! Não acorda a mamãe.", 2.4)
	await tela.escurece(1.0, .6).finished
	tela.diz("", "( os lençóis viram uma corda... )")
	vila.trancada = false; vila.mudar(false)
	_poe(vila.menino, vila.ponto("home",-10.6,-12.4,.06), PI); _poe(vila.mico, vila.ponto("home",-11.3,-12.2,.06), PI); vila.camera.teletransportar()
	await get_tree().create_timer(1.8, false).timeout; tela.diz("", ""); tela.escurece(0.0, .8)
	modo = "rua"; _conversa(false); fugiu.emit()


func _trancada() -> void:
	_conversa(true); modo = "subir"
	await _fala("Você", "Trancada... A vovó já foi dormir.", 2.6); await _fala("Mico", "Olha a rede na varanda!", 2.2); await _fala("Mico", "Eu subo e abro por dentro.", 2.4)
	vila.mico.mascara_mundo |= Rede.CAMADA; vila.mico.collision_mask = vila.mico.mascara_mundo
	dupla.ativa = true; _conversa(false)


## No escuro as coisas da viagem confundem-se com a sala: o mesmo losango do quarto diz quais sao
var _brilhos := {}

func _poe_brilhos() -> void:
	for c: StringName in COISAS:
		if _brilhos.has(c): continue
		var b := brilho_item()
		sala.add_child(b)
		_brilhos[c] = b


static func brilho_item() -> MeshInstance3D:
	var b := MeshInstance3D.new(); var g := SphereMesh.new(); g.radius = .055; g.height = .15; g.radial_segments = 4; g.rings = 1; b.mesh = g
	var t := StandardMaterial3D.new(); t.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; t.albedo_color = Color("ffd45c"); b.material_override = t; b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; b.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; b.hide()
	return b


func _process(_dt: float) -> void:
	var t := Time.get_ticks_msec() * .001; var i := 0
	for c: StringName in _brilhos:
		var b: MeshInstance3D = _brilhos[c]; b.visible = modo == "equipar" and not levadas.has(c); i += 1
		if b.visible: b.global_position = _marca("item_" + c) + Vector3.UP * (.55 + .05 * sin(t * 2.6 + i)); b.rotation.y = t * 1.6


func preparar_interiores() -> void:
	escada.montar()
	sala = cena_sala.instantiate()
	sala.position = LONGE
	add_child(sala)
	sala.hide()
	sala.process_mode = Node.PROCESS_MODE_DISABLED

func _entra() -> void:
	SomDaCena.tocar("porta",vila.menino.global_position)
	if cena_sala == null: push_error("Falta o interior da taverna à noite"); return
	_conversa(true); await tela.escurece(1.0, .5).finished
	dupla.set_physics_process(true); dupla.ativa = false; vila.mico.mascara_mundo &= ~Rede.CAMADA; vila.mico.collision_mask = vila.mico.mascara_mundo
	if sala == null: sala = cena_sala.instantiate(); sala.position = LONGE; add_child(sala); await get_tree().physics_frame
	sala.process_mode = Node.PROCESS_MODE_INHERIT
	sala.show()
	vila.camera.sala_do_mico = sala
	var frente := PI if _marca("saida").z < sala.global_position.z else 0.0
	_poe(vila.menino, _marca("entra_menino") + Vector3.UP * .05, frente); _poe(vila.mico, _marca("entra_mico") + Vector3.UP * .05, frente)
	vila.camera._guinada = frente; vila.camera._inclinacao = -.2; vila.camera.teletransportar(); vila.exterior.hide()
	if sala.has_method("noite"): sala.noite(true)
	_poe_brilhos(); modo = "equipar"; tela.escurece(0.0, .7); await _fala("Mico", "Pode entrar! Sou bom nisso.", 2.4); await _fala("Você", "Vamos pegar tudo para a viagem.", 2.6)
	dupla.ativa = true; _conversa(false); entrou_taverna.emit()


func _alto_demais() -> void:
	if _aviso > 0.0 or dupla.atual() != &"menino": return
	for c: StringName in ALTAS:
		if not levadas.has(c) and _plano(vila.menino.global_position).distance_to(_plano(_marca("item_" + c))) < 1.8: _aviso = 4.0; _dica(); return


func _dica() -> void:
	_conversa(true); await _fala("Você", "Não alcanço. O mico consegue!", 2.4); _conversa(false)


func _pega(c: StringName) -> void:
	SomDaCena.tocar("equipar",_quem().global_position)
	levadas[c] = true; var quem := _quem(); var no := sala.get_node("item_" + c) as Node3D
	_conversa(true)
	var a := quem.get_node_or_null("Animador")
	if a: a.gesto(&"pegar", .9)
	var rig := quem.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var de := no.global_position
	var w := create_tween()
	w.tween_interval(.25)
	w.tween_callback(_recolher.bind(no, rig, de))
	await _fala("Mico" if quem == vila.mico else "Você", COISAS[c], 2.0)
	_veste(c)
	if levadas.size() == COISAS.size(): modo = "saida"; await _fala("Você", "Agora o barco do vovô.", 2.2); tudo_pronto.emit()
	_conversa(false)


func _palma(rig: Skeleton3D, lado: String) -> Vector3:
	if OssosBussola.ual(rig):
		var mao := rig.get_bone_global_pose(OssosBussola.id(rig, "mao" + lado))
		return rig.to_global(mao * OssosBussola.palma(rig, lado))
	var dedo := rig.find_bone("medio2E" if lado == "E" else "anelar2D")
	return rig.to_global(rig.get_bone_global_pose(dedo).origin)


func _recolher(no: Node3D, rig: Skeleton3D, de: Vector3) -> void:
	var lado := "E" if de.distance_squared_to(_palma(rig, "E")) < de.distance_squared_to(_palma(rig, "D")) else "D"
	var alta := no.name in [&"item_comida", &"item_luneta"]
	var w := create_tween()
	w.tween_method(func(k: float) -> void:
		var fim := _palma(rig, lado)
		# O apoio termina 21 cm à frente da marca. Sair pela quina antes de descer.
		var controle := de + Vector3(0, .21, -.39) if alta else de.lerp(fim, .5) + Vector3.UP * .21
		no.global_position = de.lerp(controle, k).lerp(controle.lerp(fim, k), k)
		no.scale = Vector3.ONE * lerpf(1.0, .025, k)
	, 0.0, 1.0, .45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	w.tween_callback(no.hide)


## Mochila e faixa ficam no menino para o resto da viagem
func _veste(c: StringName) -> void:
	if c not in [&"mochila", &"faixa", &"lanterna"]: return
	if c == &"lanterna" and not levadas.has(&"mochila"): return
	var e: Node = vila.menino.get_node_or_null("Equipamento")
	if e == null: e = preload("res://player/equipment/equipment.gd").new(); e.name = "Equipamento"; vila.menino.add_child(e)
	if c != &"lanterna": e.vestir(vila.menino.find_children("*", "ModeloPersonagem", true, false)[0], c)
	if c != &"faixa" and levadas.has(&"lanterna"):
		var luz: Node = e.presilhas[&"mochila"].get_node("Mochila/Lanterna")
		luz.show()
		luz.acender()


func _sai() -> void:
	SomDaCena.lugar("noite"); SomDaCena.tocar("porta_fechar",vila.menino.global_position)
	_conversa(true); await tela.escurece(1.0, .5).finished
	dupla.set_physics_process(true); dupla.ativa = false; vila.exterior.show(); sala.hide(); sala.process_mode = Node.PROCESS_MODE_DISABLED
	var frente: float = PI+vila.lotes.tavern.rotation.y
	_poe(vila.menino, vila.ponto("tavern",0,2.2,.06), frente); _poe(vila.mico, vila.ponto("tavern",.8,2.4,.06), frente); vila.camera._guinada = frente; vila.camera.teletransportar()
	modo = "pier"; dupla.ativa = true; tela.escurece(0.0, .7); _conversa(false)


func _parte() -> void:
	Trilha.tocar()
	_conversa(true); dupla.set_physics_process(true); dupla.ativa = false; vila.menino.set_physics_process(false); modo = "fim"
	await _fala("Você", "Papai, a gente está indo.", 2.6); await _fala("Mico", "Solta a corda, capitão!", 2.4)
	await tela.escurece(1.0, 1.2).finished
	_falando = false; objetivo(); partiu.emit()
