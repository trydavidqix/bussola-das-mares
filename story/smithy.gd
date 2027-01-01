extends "res://story/lighthouse.gd"
## A ferraria da cidade: mostrar a marca, desconfiar, espreitar com o mico e ouvir o segredo do aprendiz.
## Sem pressa e sem derrota: quem cai das vigas sobe outra vez, e os soldados nunca veem ninguem.
signal mostrou_marca
signal viu_soldados
signal soube_do_pai
signal olhou_o_mar
const SALA := Vector3(-64, 60, 1000)
const MOSTRA := {&"bracoD": Vector3(-.15, -.35, .95), &"antebracoD": Vector3(.1, .55, .85)}
const NEGA := {&"bracoE": Vector3(.5, -.75, .45), &"antebracoE": Vector3(.75, .1, .65), &"bracoD": Vector3(-.5, -.75, .45), &"antebracoD": Vector3(-.75, .1, .65)}
const SUSSURRA := {&"coluna": Vector3(0, 1, .16), &"bracoD": Vector3(-.45, -.8, .45), &"antebracoD": Vector3(.35, .85, .5)}
const VIVA := {&"bracoE": Vector3(.5, 1, .1), &"antebracoE": Vector3(.15, 1, .1), &"bracoD": Vector3(-.5, 1, .1), &"antebracoD": Vector3(-.15, 1, .1)}
static var molde := {}   ## so nos testes: que corpo usar enquanto falta um modelo
var chegada: Node3D
var cidade: Node3D
var forja: Node3D
var mestre: Ator
var aprendiz: Ator
var soldados: Array[Ator] = []
var _peca: Node3D
var _moldura: Node3D
var _bate := 0.0
var _meio_ferraria := ""


static func completa() -> bool: return ["mestre", "aprendiz", "soldado"].all(func(q: String) -> bool: return ResourceLoader.exists("res://characters/%s.glb" % q))


func _init() -> void:
	# O convite ainda consulta a Dupla de Farol antes de comecar(). A conexão
	# guarda só essa instância sem pai, nunca a da cidade que a substitui.
	var provisoria := dupla
	tree_exiting.connect(func() -> void: provisoria.free(), CONNECT_ONE_SHOT)


func _ready() -> void:
	super()
	for q: Array in [["falar", "Falar com o mestre"], ["espreitar", "Espiar pela janela"], ["fora", "Sair"], ["olhar", "Olhar o mar"]]: convite.palavras[q[0]] = q[1]


func _ator(nome: String, palpebra: Color) -> Ator: var a := Ator.criar(molde.get(nome, nome), palpebra, .7); add_child(a); return a


func _process(dt: float) -> void:
	if is_instance_valid(_moldura):
		for a in soldados:
			a.position.y = cidade.altura(a.position.x,a.position.z)
	if mestre == null or modo != "fala" or _falando: return
	_bate -= dt  # o mestre trabalha enquanto ninguem fala com ele
	if _bate <= 0.0 and mestre.pose.alvo.get(&"bracoD", Vector3.ZERO).y < 0.0: SomDaCena.tocar("martelo",mestre.global_position)
	if _bate <= 0.0: _bate = 1.5; mestre.posar({&"bracoD": Vector3(-.2, .7, .5), &"antebracoD": Vector3(.05, 1, .3)} if mestre.pose.alvo.get(&"bracoD", Vector3.ZERO).y < 0.0 else {&"bracoD": Vector3(-.15, -.35, .9), &"antebracoD": Vector3(.1, -.2, 1)}); mestre.pose.peso = .8


## Vem da porta da ferraria, com o ecra a escurecer
func comecar() -> void:
	cidade = chegada.cidade; dupla = chegada.dupla; _falando = true; await tela.escurece(1.0, .7).finished
	chegada.set_physics_process(false); chegada.convite.hide(); dupla.trocou.connect(func(_q: StringName) -> void: objetivo())
	forja = ForjaMestre.new(); forja.position = SALA; add_child(forja); await get_tree().physics_frame
	mestre = _ator("mestre", Color(.86, .56, .42)); mestre.de_pe(_marca(forja, "mestre"), _marca(forja, "menino"))
	aprendiz = _ator("aprendiz", Color(.9, .64, .5)); aprendiz.de_pe(_marca(forja, "aprendiz"), _marca(forja, "aprendiz") + Vector3.FORWARD)
	for ator in [mestre,aprendiz]:
		if ator.corpo is Ator.Adulto: ator.corpo.preparar_entrada()
	dupla.set_physics_process(true); dupla.ativa = false; cidade.hide(); cidade.acabamento.hide(); vila.camera.camera.environment = null; _plano.environment = null; _gente(false)
	await _espera_elenco([mestre, aprendiz])
	var entrada := _marca(forja, "entrada") + Vector3(.5, 0, -.87)
	_poe(vila.menino, entrada, .45)
	_poe(vila.mico, entrada + Vector3(-.75, 0, -.2), .45)
	vila.camera._guinada = .45
	vila.camera._inclinacao = -.18
	vila.camera.teletransportar()
	_solta_camera()
	modo = "fala"; dupla.ativa = true; tela.escurece(0.0, .9); _conversa(true); await _fala("Mico", "Que quentinho aqui dentro!", 2.0); _conversa(false)


func _gente(sim: bool) -> void:
	for m: Node3D in chegada.gente + [chegada.pescador]:
		if m: m.visible = sim; m.process_mode = Node.PROCESS_MODE_INHERIT if sim else Node.PROCESS_MODE_DISABLED


func objetivo() -> void:
	if _falando: tela.objetivo(""); return
	var troca := Entradas.rotulo("LB") if convite.meio == Entradas.rotulo("X") else "Q"
	match modo:
		"fala": tela.objetivo("Fale com o mestre ferreiro")
		"sobe": tela.objetivo("%s   Troque para o Caju" % troca if dupla.atual() == &"menino" else "Suba pelos caixotes e vigas até a janela alta")
		"sai": tela.objetivo("Saia da ferraria")
		"cais": tela.objetivo("Desça até a ponta do cais")
		_: tela.objetivo("")


func pista() -> String:
	if _falando or dupla._voando: return ""
	var p: Vector3 = _quem().global_position; var eu := dupla.atual() == &"menino"
	match modo:
		"fala": if eu and _longe(p, mestre.global_position) < 3.1: return "falar"
		"sobe": if not eu and p.distance_to(_marca(forja, "espreita")) < 1.1: return "espreitar"
		"sai": if eu and _longe(p, _marca(forja, "saida")) < 1.5: return "fora"
		"cais": if eu and _longe(p, _marca(cidade, "desembarque")) < 3.6: return "olhar"
	return ""


func _atualiza_comando() -> void:
	if convite.meio != _meio_ferraria:
		_meio_ferraria = convite.meio
		objetivo()


func _physics_process(_dt: float) -> void:
	var segura := Input.is_action_pressed(&"agir"); var fazer: bool = convite.pedido or (segura and not _segurava); _segurava = segura; convite.pedido = false; convite.salto = false; convite.queue_redraw()
	if modo in ["espera", "fim"] or _falando: return
	if modo == "sobe": _atualiza_comando()
	if modo == "cais" and chegada._molhou(self): return
	var id := pista(); if not fazer or id == "": return
	match id:
		"falar": _pergunta()
		"espreitar": _espreita()
		"fora": _sai_da_ferraria()
		"olhar": _horizonte()


func _diz(quem: Ator, nome: String, texto: String, t := 2.8) -> void:
	if quem.corpo.cara: quem.corpo.cara.falar(texto, t)
	tela.diz(nome, texto); await get_tree().create_timer(t, false).timeout; tela.diz("", ""); await get_tree().create_timer(.18, false).timeout


func _vira(q: CharacterBody3D, para: Vector3) -> void: var d := para - q.global_position; _poe(q, q.global_position, atan2(-d.x, -d.z))


## --- a marca do pai ---
func _pergunta() -> void:
	_conversa(true); await tela.escurece(1.0, .3).finished; vila.mico.set_physics_process(false)
	_poe(vila.menino, _marca(forja, "menino")); _poe(vila.mico, _marca(forja, "mico")); _vira(vila.menino, mestre.global_position); _vira(vila.mico, mestre.global_position); mestre.de_pe(_marca(forja, "mestre"), _marca(forja, "menino")); mestre.solta(.1)
	var s := forja.global_position; _mostra(s + Vector3(3.3, 1.75, .75), s + Vector3(.5, 1.15, .0), 0.0, 44.0); tela.escurece(0.0, .5)
	await _fala("Você", "Bom dia, mestre! Procuro o meu pai.", 2.6); await _diz(mestre, "Mestre ferreiro", "Bom dia, rapaz. E quem é o seu pai?", 2.8)
	var mao := PoseAlvo.new(); mao.alvo = MOSTRA; mao.objeto = "placa"; _corpo(vila.menino).esqueleto.add_child(mao); create_tween().tween_property(mao, "peso", 1.0, .5); await get_tree().create_timer(.4, false).timeout
	_peca = _placa(); var e := _corpo(vila.menino).esqueleto; var b := OssosBussola.suporte(e,"D"); await get_tree().process_frame; await get_tree().process_frame; add_child(_peca)
	_peca.reparent(b,true)
	var onde := b.global_position; var frente: Vector3 = (mestre.global_position - vila.menino.global_position).normalized(); encaixar_placa(_peca,b,frente)
	_mostra(onde - frente * .5 + Vector3(.28, .28, 0) , onde + Vector3.UP * .08, 1.2, 40.0); _peca.global_basis = Basis.looking_at(frente, Vector3.UP); await _fala("Você", "Você conhece esta marca? É do meu pai.", 3.2); mostrou_marca.emit()
	_peca.global_basis = Basis.looking_at(-frente, Vector3.UP); var m := mestre.global_position; _mostra(m + frente * -1.7 + Vector3(.55, 1.5, 0), m + Vector3.UP * 1.42, 1.0, 36.0)
	if mestre.corpo.cara: mestre.corpo.cara.expressao(&"surpresa", .8)
	await _diz(mestre, "Mestre ferreiro", "Essa marca...", 2.0); create_tween().tween_property(mestre, "rotation:y", mestre.rotation.y + .75, .5).set_trans(Tween.TRANS_SINE); await get_tree().create_timer(1.2, false).timeout
	Trilha.tocar("21-Passos-Sob-as-Vigas_loop")
	create_tween().tween_property(mestre, "rotation:y", mestre.rotation.y - .75, .5).set_trans(Tween.TRANS_SINE); mestre.posar(NEGA, .5); await _diz(mestre, "Mestre ferreiro", "Não. Nunca vi isso.", 2.6)
	_peca.hide(); create_tween().tween_property(mao, "peso", 0.0, .4); mestre.solta()
	var c: Vector3 = vila.mico.global_position; _mostra(c + Vector3(.9, 1.0, -1.7), c + Vector3(-.35, .62, 0), .9, 42.0); await _fala("Mico", "Ele olhou para a janela. Está com medo!", 3.0)
	await _fala("Você", "Eu converso com ele. Você sobe e olha.", 2.8); mao.queue_free(); b.queue_free()
	vila.mico.set_physics_process(true); modo = "sobe"; _solta_camera(); _conversa(false)


func encaixar_placa(placa: Node3D, apoio: Node3D, frente: Vector3) -> void:
	placa.global_transform = Transform3D(Basis.looking_at(-frente,Vector3.UP),apoio.global_position+Vector3.UP*.062+frente*.011)

func _placa() -> Node3D:
	var n := Node3D.new(); pecas.caixa(Vector3.ZERO, Vector3(.15, .15, .022), "8b6a48", .012); pecas.juntar(n, "Tabua")
	var m := pecas.marca("2a1c16"); n.add_child(m); m.transform = Transform3D(Basis(Vector3.RIGHT, PI * .5).scaled(Vector3.ONE * .13), Vector3(0, .01, .015)); return n


## --- a janela alta ---
func _espreita() -> void:
	_prepara_marcha()
	_conversa(true); var m: Vector3 = vila.mico.global_position; _vira(vila.mico, m + Vector3(0, 0, 1)); _mostra(m + Vector3(.7, .75, -1.5), m + Vector3(0, .55, 1.0), .8, 46.0); await get_tree().create_timer(1.0, false).timeout; await tela.escurece(1.0, .35).finished
	await _espera_elenco(soldados)
	cidade.show(); _gente(true); var g := cidade.global_transform; _marcha(); var de := g * Vector3(-35.6,7.1,28.05); _mostra(de, g * Vector3(-37.55,4.05,24.3), 0.0, 53.0); _moldura = _janela(); _plano.add_child(_moldura); tela.escurece(0.0, .5)
	await get_tree().create_timer(1.2, false).timeout; await _fala("Mico", "Soldados de azul! Lá na praça!", 2.8); await get_tree().create_timer(1.6, false).timeout; viu_soldados.emit(); await tela.escurece(1.0, .4).finished
	_moldura.queue_free(); for s: Ator in soldados: s.queue_free()
	soldados.clear(); cidade.hide(); cidade.acabamento.hide(); vila.camera.camera.environment = null; _plano.environment = null; _gente(false); dupla.set_physics_process(true); dupla.ativa = false; dupla.set_physics_process(false); vila.menino.set_physics_process(false); vila.mico.set_physics_process(false)
	_poe(vila.menino, _marca(forja, "menino")); _vira(vila.menino, mestre.global_position); _poe(vila.mico, _marca(forja, "menino") + Vector3(.55, 0, .15)); _vira(vila.mico, vila.menino.global_position)
	var p: Vector3 = vila.menino.global_position; _mostra(p + Vector3(1.2, 1.25, -1.9), p + Vector3(.2, .85, 0), 0.0, 40.0); tela.escurece(0.0, .5)
	await _fala("Mico", "Tem soldados lá fora! Acho que ele esconde algo.", 3.4); var s := forja.global_position; _mostra(s + Vector3(3.3, 1.75, .75), s + Vector3(.5, 1.15, .0), .9, 44.0)
	await _diz(mestre, "Mestre ferreiro", "Vá para casa, menino. Por favor. É mais seguro.", 3.4); await _fala("Você", "Está bem... Obrigado, mestre.", 2.4)
	vila.mico.set_physics_process(true); dupla.ativa = true; vila.camera._guinada = PI; vila.camera.teletransportar(); modo = "sai"; _solta_camera(); _conversa(false)


## O capitao e tres soldados atravessam a praca, ao longe
func _prepara_marcha() -> void:
	if not soldados.is_empty(): return
	for i in 4:
		var a := _ator("capitao" if i == 0 else "soldado", Color(.88, .62, .48))
		soldados.append(a)
		a.hide()
		if a.corpo is Ator.Adulto:
			a.corpo.forcar = 1
			a.corpo._ver_distancia()

func _espera_elenco(elenco: Array) -> void:
	var limite := Time.get_ticks_msec() + 5000
	for a: Ator in elenco:
		while a.corpo is Ator.Adulto and a.corpo.nivel < 0 and Time.get_ticks_msec() < limite:
			await get_tree().process_frame

func _marcha() -> void:
	var g := cidade.global_transform
	var z := 24.5
	for i in soldados.size():
		var a := soldados[i]
		var x := -35.1 + i * .94
		var fila := z - .5 * (i % 2)
		a.position = g * Vector3(x,cidade.altura(x,fila),fila)
		a.rotation.y = cidade.global_rotation.y
		a.show()
		if a.corpo is Ator.Adulto: a.corpo.forcar = -2
		a.anda(g * Vector3(x-10,cidade.altura(x-10,fila),fila), 1.25)


## Caixilho escuro a volta da vista: percebe-se que se espreita de dentro
func _janela() -> Node3D:
	var n := Node3D.new(); var o: Object = pecas
	for s: float in [-1.0, 1.0]: o.caixa(Vector3(s * .5, 0, 0), Vector3(.24, .9, .1), "3a241a", .02); o.caixa(Vector3(0, s * .33, 0), Vector3(1.3, .2, .1), "3a241a", .02)
	o.juntar(n, "Caixilho", 0.0, false); n.position = Vector3(0, 0, -.48); return n


## --- o segredo ---
func _sai_da_ferraria() -> void:
	Trilha.tocar()
	_conversa(true); await tela.escurece(1.0, .6).finished; dupla.set_physics_process(true); dupla.ativa = false; dupla.set_physics_process(false); vila.menino.set_physics_process(false)
	cidade.show(); _gente(true); forja.hide(); forja.process_mode = Node.PROCESS_MODE_DISABLED; mestre.hide()
	var g := cidade.global_transform; var aqui := g * Vector3(-36,3.2,26.75); var olha := g * Vector3(-37,3.2,23)
	vila.mico.set_physics_process(false); _poe(vila.menino, aqui); _vira(vila.menino, olha); _poe(vila.mico, g * Vector3(-36.65,3.17,26.1)); _vira(vila.mico, vila.menino.global_position); aprendiz.position = g * Vector3(-35.25,3.2,30.45)
	_mostra(g * Vector3(-33.8,4.9,23.75), g * Vector3(-36,4.17,27.7), 0.0, 46.0); tela.escurece(0.0, .7)
	await _fala("Você", "Ele não quis contar nada...", 2.4)
	if aprendiz.corpo.cara: aprendiz.corpo.cara.falar("Ei! Espera!", 1.3)
	tela.diz("Aprendiz", "Ei! Espera!"); var passo := aprendiz.anda(g * Vector3(-35.75,3.2,28.1), 2.1); await get_tree().create_timer(1.3, false).timeout; tela.diz("", ""); _vira(vila.menino, aprendiz.position)
	if passo.is_running(): await passo.finished
	aprendiz.de_pe(aprendiz.position, aqui); _vira(vila.menino, aprendiz.position); aprendiz.posar(SUSSURRA, .5)
	var meio := (aqui + aprendiz.position) * .5 + Vector3.UP * 1.05; var d := (aprendiz.position - aqui).normalized(); _mostra(meio + d.cross(Vector3.UP) * -2.3 + Vector3.UP * .25, meio, 1.0, 42.0)
	await _diz(aprendiz, "Aprendiz", "Fala baixo. Eu vi o seu pai.", 2.8); await _fala("Você", "O meu pai?!", 1.6)
	_mostra(aprendiz.position - d * 1.25 + Vector3(0, 1.5, 0) + d.cross(Vector3.UP) * -.5, aprendiz.position + Vector3.UP * 1.18, .9, 38.0); await _diz(aprendiz, "Aprendiz", "Ele está vivo! Os soldados puseram ele em outro navio.", 3.8)
	await _diz(aprendiz, "Aprendiz", "Falavam da Ilha dos Sonhos. Talvez ele esteja lá.", 3.8); soube_do_pai.emit()
	var p: Vector3 = vila.menino.global_position; _vira(vila.menino, vila.mico.global_position); var k: Vector3 = (vila.mico.global_position - p).normalized(); _mostra(p + k * 2.3 + Vector3.UP * 1.45, p + k * .2 + Vector3.UP * .9, .8, 42.0); var feliz := PoseAlvo.new(); feliz.alvo = VIVA; _corpo(vila.menino).esqueleto.add_child(feliz); create_tween().tween_property(feliz, "peso", 1.0, .35)
	if _corpo(vila.menino).cara: _corpo(vila.menino).cara.expressao(&"alegre", 1.0)
	Trilha.tocar("22-Ele-Esta-Vivo")
	SomDaCena.lugar("mercado","porto")
	await _fala("Você", "Caju! O papai está vivo!", 2.6); create_tween().tween_property(feliz, "peso", 0.0, .5); await _diz(aprendiz, "Aprendiz", "Eu não sei onde fica. Tomem cuidado!", 2.8); aprendiz.solta(); await _fala("Você", "Obrigado! De verdade!", 2.0); feliz.queue_free()
	await tela.escurece(1.0, .4).finished; aprendiz.hide(); vila.mico.set_physics_process(true); chegada._firme = vila.menino.global_position; vila.camera._guinada = 1.85; vila.camera.teletransportar(); _solta_camera(); dupla.set_physics_process(true); dupla.ativa = true; modo = "cais"; tela.escurece(0.0, .5); _conversa(false)


## --- o mar ---
func _horizonte() -> void:
	_conversa(true); await tela.escurece(1.0, .5).finished; dupla.set_physics_process(true); dupla.ativa = false; dupla.set_physics_process(false); vila.menino.set_physics_process(false); vila.mico.set_physics_process(false)
	var g := _cais(); var ponta := g * Vector3(-.4, 1.12, 15.2); var longe := g * Vector3(-3, 1.1, 60); _poe(vila.menino, ponta); _vira(vila.menino, longe); _poe(vila.mico, g * Vector3(.45, 1.12, 15.3)); _vira(vila.mico, longe)
	_mostra(g * Vector3(1.5, 2.5, 11.6), g * Vector3(-.6, 1.9, 20), 0.0, 50.0); tela.escurece(0.0, .9); await get_tree().create_timer(1.0, false).timeout
	await _fala("Mico", "A Ilha dos Sonhos... Deve ser bem longe.", 3.0); await _fala("Você", "Tudo bem. A gente vai achar.", 2.8)
	create_tween().tween_property(_plano, "global_position", g * Vector3(2.2, 4.6, 9.0), 5.0).set_trans(Tween.TRANS_SINE); await _fala("Você", "Aguenta firme, papai. Eu estou indo!", 3.4); await get_tree().create_timer(1.4, false).timeout; modo = "fim"; olhou_o_mar.emit()

# Referencial da cena na extremidade do quinto píer, +Z aponta para o mar.
func _cais() -> Transform3D:
	var base := cidade.get_node("Cidade/Porto/pier_251").global_transform.orthonormalized() as Transform3D
	return Transform3D(base.basis, _marca(cidade,"desembarque") - base.basis * Vector3(0,1.125,15.2))
