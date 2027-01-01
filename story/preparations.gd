extends "res://story/smithy.gd"
## Preparativos: o mico recolhe mantimentos no mercado e o menino procura um barco maior no cais.
## Troca-se de um para o outro quando se quiser. Ninguem perde: os soldados vao almocar e a feirante so se enganou.
signal pegou(quantos: int)
signal viu_barco
signal assobio
signal ajudou
signal zarpou
const ESPIA := Vector3(-87.25, 1.6, 1.65)
const TEIMA := {&"bracoE": Vector3(.75, -.65, -.1), &"antebracoE": Vector3(-.7, -.45, .45), &"bracoD": Vector3(-.4, -.35, .85), &"antebracoD": Vector3(.05, .25, 1)}
const LEME := {&"bracoE": Vector3(.3, -.25, .95), &"antebracoE": Vector3(-.1, .15, 1), &"bracoD": Vector3(-.3, -.25, .95), &"antebracoD": Vector3(.1, .15, 1)}
const MOLE := {&"bracoD": Vector3(-.4, -.2, .9), &"antebracoD": Vector3(-.1, .1, 1)}
const COMIDA: Array[String] = ["Peixe seco! Uma moeda para a moça.", "Maçãs! Deixei a moeda aqui.", "Cenouras fresquinhas!", "Pão quentinho! Que cheiro bom!", "Castanhas! Essas são para mim."]
var grande: Node3D
var sacos: Array[Node3D] = []
var itens := 0
var _busca_saco := 0.0
var _brilho_saco: MeshInstance3D
var espiou := false
var serve := false
var junto := false
var _bordo := {}
var desatracar: Tween
var _tempo := 0.0


static func completa() -> bool: return ResourceLoader.exists("res://world/bigger_boat/bigger_boat.gd") and ["feirante", "soldado"].all(func(q: String) -> bool: return ResourceLoader.exists("res://characters/%s.glb" % q))


func _ready() -> void:
	super()
	for q: Array in [["espiar", "Espiar"], ["ver_barco", "Ver o barco"], ["embarcar", "Subir a bordo"]]: convite.palavras[q[0]] = q[1]


func _process(dt: float) -> void:
	_tempo += dt
	for s: Node3D in sacos: if is_instance_valid(s) and s.has_meta(&"y"): s.position.y = s.get_meta(&"y") + .05 * sin(_tempo * 2.2 + s.get_meta(&"y")); s.rotation.y += dt * .8
	if is_instance_valid(_brilho_saco):
		if itens != 4 or _falando or dupla._voando or dupla.atual() != &"mico":
			_brilho_saco.queue_free()
		else:
			_brilho_saco.show()
			_brilho_saco.position.y = .65 + .05 * sin(_tempo * 2.6)
			_brilho_saco.rotation.y = _tempo * .8
	for q: Node3D in _bordo: q.global_transform = grande.global_transform * (_bordo[q] as Transform3D)


## Os dois ainda na ponta do cais, a olhar o mar
func comecar() -> void:
	SomDaCena.lugar("mercado","porto")
	cidade = chegada.cidade; dupla = chegada.dupla; dupla.trocou.connect(_trocou); _falando = true; tela.objetivo(""); _arruma(); var g := _cais()
	_vira(vila.menino, vila.mico.global_position); _vira(vila.mico, vila.menino.global_position); var p: Vector3 = vila.menino.global_position; var alegre := _pose(vila.menino, VIVA)
	_mostra(g * Vector3(1.9, 2.5, 13.2), g * Vector3(-.1, 1.85, 15.4), .8, 44.0); tela.escurece(0.0, .5); await _fala("Você", "Vamos logo! O papai está esperando!", 2.8); _tira(alegre)
	var conta := _pose(vila.mico, MOLE); _mostra(p + g.basis * Vector3(-1.9, 1.5, 2.0), g * Vector3(1.6, .9, 11.4), 1.4, 52.0); await _fala("Mico", "Calma! O barco do vovô é pequeno para o mar aberto.", 3.4); await _fala("Mico", "E a nossa comida acabou.", 2.4)
	_mostra(g * Vector3(1.9, 2.3, 13.6), g * Vector3(.1, 1.7, 15.4), 1.0, 42.0); await _fala("Você", "Tem razão. Eu procuro um barco maior.", 3.0); await _fala("Mico", "E eu busco comida no mercado!", 2.6); await _fala("Você", "Leve as moedas do vovô. Se precisar, assobie!", 3.2); _tira(conta)
	await tela.escurece(1.0, .5).finished
	vila.mico.set_physics_process(true); _poe(vila.mico, Vector3(-56,2.91,-1.3), 0.0); _poe(vila.menino, Vector3(-81,1.61,2.0), PI * .5); vila.camera._guinada = PI*.5; vila.camera._inclinacao = -.16; vila.camera.teletransportar(); _solta_camera(); chegada._firme = vila.menino.global_position
	dupla.set_physics_process(true); dupla.ativa = true; dupla.ocupar(&"mico", true); modo = "reparte"; tela.escurece(0.0, .6); _conversa(false); await get_tree().create_timer(.7, false).timeout; dupla.controlar(&"mico")


func _pose(q: Node, alvo: Dictionary) -> PoseAlvo: var p := PoseAlvo.new(); p.alvo = alvo; _corpo(q).esqueleto.add_child(p); create_tween().tween_property(p, "peso", 1.0, .35); return p


func _tira(p: PoseAlvo) -> void: var w := create_tween(); w.tween_property(p, "peso", 0.0, .35); w.tween_callback(p.queue_free)


## Mantimentos, barco grande e soldados nos seus lugares
func _arruma() -> void:
	var g := cidade.global_transform
	var postos := [Vector3(-56.5,3.905,-3.35), chegada._la("telhado0"), chegada._la("telhado1"),
		chegada._la("telhado2"), Vector3(-50.1,4.485,-7.2)]
	for q: Vector3 in postos:
		var s := _saco(["8fa3a0", "b8543c", "c9843c", "c79a5c", "8a6a48"][sacos.size()]); add_child(s); s.global_position = g * (q + Vector3.UP * .16); s.set_meta(&"y", s.position.y); sacos.append(s)
	grande = cidade.porto.navio
	grande.vela(0.0)
	for i in 2:
		var a := _ator("soldado", Color(.88, .62, .48))
		soldados.append(a)
		a.de_pe(g * Vector3(-91.75 + i*.98, 1.1, 10.1+i*.36),g * Vector3(-90.77-i*.98,1.1,10.46-i*.36))


func _saco(cor: String) -> Node3D:
	var n := Node3D.new(); var o: Object = pecas; o.camada = 6
	o.torno(Vector3.ZERO, [0, .1, .03, .17, .12, .215, .24, .19, .33, .1, .37, .055, .4, .085, .44, .11], "cfae78", 14); o.tubo(Vector3(0, .355, 0), Vector3(0, .385, 0), .066, cor, 10); o.caixa(Vector3(0, .17, .2), Vector3(.13, .13, .02), cor, .008)
	o.camada = -1; o.juntar(n, "Saco"); return n


func objetivo() -> void:
	if _falando: tela.objetivo(""); return
	var troca := Entradas.rotulo("LB") if convite.meio == Entradas.rotulo("X") else "Q"; var mico := dupla.atual() == &"mico"; var outro := "%s   %s" % [troca, "Volte para o menino" if mico else "Troque para o Caju"]
	match modo:
		"reparte":
			if mico: tela.objetivo("Pule pelo mercado e pegue a comida: %d de 5" % itens)
			elif not espiou: tela.objetivo("Espie o barco grande atrás da carga do cais")
			elif not serve: tela.objetivo("Chegue perto do barco grande")
			else: tela.objetivo(outro)
		"socorro": tela.objetivo(outro if mico else "Corra até o Caju, no mercado")
		"junta":
			if mico: tela.objetivo(outro)
			elif not espiou: tela.objetivo("Espie o barco grande atrás da carga do cais")
			else: tela.objetivo("Suba no barco grande")
		_: tela.objetivo("")


func pista() -> String:
	if _falando or dupla._voando or dupla.atual() != &"menino" or not modo in ["reparte", "junta"]: return ""
	var p: Vector3 = vila.menino.global_position
	if not espiou: return "espiar" if _longe(p, cidade.to_global(ESPIA)) < 1.5 else ""
	if _longe(p, _marca(grande, "prancha")) < 2.6: return "embarcar" if modo == "junta" else ("" if serve else "ver_barco")
	return ""


## Quem fica espera quieto; o mico so segue depois de os dois se juntarem
func _trocou(_q: StringName) -> void:
	if modo == "reparte": Trilha.tocar("23-Troco-na-Feira_loop")
	if modo == "socorro" and dupla.atual() == &"mico": _prende_mico()
	objetivo()


func _prende_mico() -> void: if dupla._controle_mico: dupla._controle_mico.set_physics_process(false)


func _physics_process(_dt: float) -> void:
	var segura := Input.is_action_pressed(&"agir"); var fazer: bool = convite.pedido or (segura and not _segurava); _segurava = segura; convite.pedido = false; convite.salto = false; convite.queue_redraw()
	if modo in ["espera", "fim"] or _falando: return
	if dupla._voando: return
	_atualiza_comando()
	if chegada._molhou(self): return
	if modo == "socorro" and dupla.atual() == &"mico": vila.mico.velocity = Vector3.DOWN; vila.mico.move_and_slide()  # encurralado: fica no sitio
	if modo == "reparte" and dupla.atual() == &"mico":
		_recolhe()
		if itens == 4 and _busca_saco < 20.0:
			_busca_saco += _dt
			if _busca_saco >= 20.0:
				for s in sacos:
					if is_instance_valid(s) and not s.has_meta(&"foi"):
						_brilho_saco = preload("res://story/night.gd").brilho_item()
						s.add_child(_brilho_saco)
						get_tree().create_timer(5.0, false).timeout.connect(_brilho_saco.queue_free)
						break
	if modo == "socorro" and dupla.atual() == &"menino" and _longe(vila.menino.global_position, vila.mico.global_position) < 4.2: _explica(); return
	var id := pista(); if not fazer or id == "": return
	match id:
		"espiar": _espia()
		"ver_barco": _ve_barco()
		"embarcar": _parte()


## --- mercado ---
func _recolhe() -> void:
	for i in sacos.size():
		var s := sacos[i]; if not is_instance_valid(s) or s.has_meta(&"foi") or s.global_position.distance_to(vila.mico.global_position + Vector3.UP * .3) > .95: continue
		s.set_meta(&"foi", true); var y: float = s.get_meta(&"y"); s.remove_meta(&"y"); itens += 1; _moeda(Vector3(s.position.x, y - .13, s.position.z)); SomDaCena.tocar("moedas",s.global_position); pegou.emit(itens); objetivo()
		var w := create_tween().set_parallel(); w.tween_property(s, "global_position", vila.mico.global_position + Vector3.UP * .5, .3).set_trans(Tween.TRANS_BACK); w.tween_property(s, "scale", Vector3.ONE * .05, .34); w.chain().tween_callback(s.hide)
		if itens < 5: chegada._solto("Mico", COMIDA[i])
		else: _apuros()
		return


func _moeda(onde: Vector3) -> void:
	var n := Node3D.new(); var o: Object = pecas; o.camada = 5; o.torno(Vector3.ZERO, [0, .001, .001, .055, .014, .055, .015, .001], "f0b93c", 14); o.camada = -1; o.juntar(n, "Moeda", 30.0, false); add_child(n); n.position = onde


## A feirante so viu o mico com o saco: nao viu as moedas
func _apuros() -> void:
	_conversa(true); await get_tree().create_timer(.6, false).timeout; await tela.escurece(1.0, .4).finished; tela.diz("", ""); var m := _feirante(); var frente := -m.global_position.direction_to(cidade.global_transform * _meio_rua()); var aqui := m.global_position - frente * 1.7
	var cm: Node = dupla._controle_mico; cm.escalando = false; cm._topo_t = -1.0; vila.mico._definir_estado(Companheiro.Estado.PARADO)  # podia vir a trepar ou no ar
	m.set_physics_process(false); _poe(vila.mico, Vector3(aqui.x, m.global_position.y + .05, aqui.z)); _vira(vila.mico, m.global_position); var d := aqui - m.global_position; m.angulo_frente = atan2(-d.x, -d.z); m.corpo.rotation.y = m.angulo_frente
	var brabo := _pose(m, TEIMA); var medo := _pose(vila.mico, SUSSURRA); var lado := frente.cross(Vector3.UP); var meio: Vector3 = (m.global_position + vila.mico.global_position) * .5
	_mostra(_livre(meio + Vector3.UP * .9, lado * 2.9 - frente * .9 + Vector3.UP * .5), meio + Vector3.UP * .85, 0.0, 46.0); tela.escurece(0.0, .4)
	await _dele(m, "Ei! Esse mico pegou a minha comida!", 3.0); await _fala("Mico", "Eu paguei! Olha a moeda!", 2.2); await _dele(m, "Quantos guinchos! De quem é este mico?", 3.0)
	var c: Vector3 = vila.mico.global_position; _mostra(c + frente * .9 + Vector3.UP * .75 + lado * .75, c + Vector3.UP * .32, .8, 40.0); tela.diz("Mico", "Fiuuu! Fiuuu!"); SomDaCena.tocar("assobio",c); assobio.emit(); await get_tree().create_timer(2.0, false).timeout; tela.diz("", "")
	_tira(brabo); _tira(medo); modo = "socorro"; vila.camera.teletransportar(); _solta_camera(); _conversa(false); _prende_mico()


func _meio_rua() -> Vector3: return Vector3(-53.5, 3.06, 1)


func _feirante() -> Morador: return chegada.gente[8]


func _dele(m: Morador, texto: String, t: float) -> void:
	var c := _corpo(m); if c.cara: c.cara.falar(texto, t)
	tela.diz("Feirante", texto); await get_tree().create_timer(t, false).timeout; tela.diz("", ""); await get_tree().create_timer(.18, false).timeout


## Recua do ponto olhado ate onde a camera nao bate em nada
func _livre(meio: Vector3, vai: Vector3) -> Vector3:
	var melhor := meio + vai * .5; var longe := 0.0
	for giro: float in [0.0, .5, -.5, PI, PI - .5, PI + .5]:
		var para := meio + vai.rotated(Vector3.UP, giro); var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(meio, para, 1)); var l: float = 1.0 if r.is_empty() else meio.distance_to(r.position) / vai.length()
		if l > longe + .05: longe = l; melhor = meio.lerp(para, l * (1.0 if l >= 1.0 else .86))
		if l >= 1.0: break
	return melhor


func _explica() -> void:
	_conversa(true); var m := _feirante(); await tela.escurece(1.0, .3).finished; var frente: Vector3 = vila.mico.global_position.direction_to(m.global_position); frente.y = 0; frente = frente.normalized(); var lado := frente.cross(Vector3.UP); var c: Vector3 = vila.mico.global_position
	_poe(vila.menino, c + lado * .75 + frente * .1); _vira(vila.menino, m.global_position); var meio := (c + m.global_position) * .5; _mostra(_livre(meio + Vector3.UP, lado * -2.7 - frente * 1.3 + Vector3.UP * .5), meio + Vector3.UP * .67 + lado * .2, 0.0, 48.0); tela.escurece(0.0, .4)
	await _fala("Você", "Moça! Ele está comigo. As moedas ficaram na banca!", 3.4); await _dele(m, "Moedas? Ora... estão aqui mesmo! As cinco!", 3.4)
	var riso := _pose(m, VIVA); if _corpo(m).cara: _corpo(m).cara.expressao(&"alegre", .8)
	await _dele(m, "Que mico honesto! Me desculpe, pequeno. Boa viagem!", 3.6); await _fala("Mico", "Você veio rápido!", 1.8); await _fala("Você", "Você assobiou, eu corri.", 2.2); _tira(riso)
	Trilha.tocar()
	m.set_physics_process(true); junto = true; modo = "junta"; dupla.ocupar(&"mico", false); vila.mico.set_physics_process(true); ajudou.emit(); vila.camera.teletransportar(); _solta_camera(); _conversa(false)


## --- o barco grande ---
func _espia() -> void:
	_conversa(true); var g := cidade.global_transform; _poe(vila.menino, g * ESPIA); _vira(vila.menino, g * Vector3(-94, 1.2, 10))
	_mostra(g * Vector3(-85.2, 3.55, .3), g * Vector3(-92,2.4,9), .9, 48.0); await _fala("Você", "Que barco grande! Mas tem soldados...", 2.8)
	_mostra(g * Vector3(-89,2.7,8), g * Vector3(-91.25,2.08,10.3), .0, 44.0); await _diz(soldados[0], "Soldado", "Olha o sino da taverna! O almoço saiu!", 2.6); await _diz(soldados[1], "Soldado", "Já! Vamos. O barco não vai fugir sozinho.", 3.2)
	_mostra(g * Vector3(-85,3.65,-.4), g * Vector3(-90,2,6), 0.0, 50.0); var w: Tween
	# Mantém os 7,8 m a 1,9 m/s da cena original ao contornar a ponta do píer.
	var passo := 1.62
	for i in 2:
		w = soldados[i].anda(g * Vector3(-89.65+i*.95,1.1,5.6+i*.34), passo)
	await w.finished
	for i in 2:
		w = soldados[i].anda(g * Vector3(-89.1+i*.95,1.6,4.1+i*.34), passo)
	await w.finished
	for i in 2:
		w = soldados[i].anda(g * Vector3(-91.8+i,1.6,-2+i*.4),1.9)
	await _fala("Você", "Foram almoçar. É agora!", 2.4); await tela.escurece(1.0, .4).finished
	for s: Ator in soldados: s.queue_free()
	soldados.clear(); espiou = true; vila.camera.teletransportar(); _solta_camera(); tela.escurece(0.0, .4); _conversa(false)


func _ve_barco() -> void:
	_conversa(true); var b := grande.global_transform; var p: Vector3 = vila.menino.global_position; _vira(vila.menino, grande.global_position)
	_mostra(p + Vector3(3, 2.35, -3.3), b * Vector3(-.7, 2.2, 0), 1.2, 62.0); await _fala("Você", "Forte e bem grande. Este chega à Ilha dos Sonhos!", 3.4); await _fala("Você", "E na volta ainda cabe o papai.", 2.6)
	serve = true; viu_barco.emit(); _solta_camera(); _conversa(false)


func _parte() -> void:
	Trilha.tocar("24-Aguas-de-Fora_loop")
	_conversa(true); await tela.escurece(1.0, .6).finished; dupla.set_physics_process(true); dupla.ativa = false; dupla.set_physics_process(false); vila.menino.set_physics_process(false); vila.menino.estado = Jogador.Estado.PARADO; vila.mico.estado = Companheiro.Estado.PARADO; vila.mico.set_physics_process(false); modo = "parte"
	for q: CharacterBody3D in [vila.menino, vila.mico]: q.collision_layer = 0; q.collision_mask = 0; _poe(q, q.global_position)
	grande.reparent(self)
	var leme := _no_navio("leme"); var mastro := _no_navio("mico_vela"); _bordo = {vila.menino: Transform3D(Basis.IDENTITY, leme), vila.mico: Transform3D(Basis(Vector3.UP, PI), mastro)}
	for i in 5: var s := sacos[i]; s.remove_meta(&"y"); s.show(); s.scale = Vector3.ONE; s.reparent(grande); s.transform = Transform3D(Basis(Vector3.UP, i * 1.3), _no_navio("carga%d" % i))
	var b := grande.global_transform; _mostra(b * Vector3(-6.2, 4.4, -5.4), b * Vector3(0, 2.3, .8), 0.0, 50.0); tela.escurece(0.0, .8)
	await _fala("Mico", "Comida, corda, barco... Tudo pronto!", 2.8); await _fala("Você", "O barco do vovô fica com o pescador. A gente volta!", 3.4)
	var puxa := _pose(vila.mico, VIVA); create_tween().tween_method(grande.vela, 0.0, 1.0, 3.2).set_trans(Tween.TRANS_SINE); _mostra(b * Vector3(-2.4, 3.2, 5.6), b * Vector3(.2, 3.2, -1.5), 1.6, 62.0); await get_tree().create_timer(3.0, false).timeout; _tira(puxa)
	_pose(vila.menino, LEME); var longe := grande.position + grande.global_basis * Vector3(0, 0, -34); desatracar = create_tween()
	desatracar.tween_property(grande, "position", longe, 15.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await _fala("Você", "Rumo à Ilha dos Sonhos!", 2.8);
	_mostra(b * Vector3(13, 5.2, -12), b * Vector3(0, 2.5, -4), 0., 54.)
	_mostra(b * Vector3(16, 6.5, -15), b * Vector3(0, 2.5, -7), 2.2, 54.0); await _fala("Mico", "Segura firme, capitão!", 2.6); await get_tree().create_timer(3.4, false).timeout; modo = "fim"; SomDaCena.lugar("mar_aberto"); zarpou.emit()


func _no_navio(nome: String) -> Vector3: return grande.global_transform.affine_inverse() * _marca(grande, nome)
