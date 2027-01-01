extends Node3D
const Trilha = preload("res://music/music.gd")
## Depois da festa: a mamae busca o menino, levam-se a casa, ele arruma o quarto e vao os dois a forja.
signal chegou_casa
signal quarto_arrumado
signal chegou_forja
signal pistas_achadas
signal hora_de_dormir
const CESTO := Vector3(1.75, .5, -.03)  ## cesto de roupa do quarto
const LUGAR_MAE := Vector3(1.3, 0, 1.1)
var CASA: Array[Vector2]:
	get: return [historia.PRACA,Vector2(95,47),Vector2(87.6,45.4),Vector2(79.4,26.6),Vector2(72,23),vila.plano("home",-9,-12.6)]
var FORJA: Array[Vector2]:
	get: return [Vector2(72,23),Vector2(79.4,26.6),Vector2(87.6,45.4),Vector2(95,47),historia.PRACA,vila.plano("tavern",3,3.4),vila.plano("smith",9.4,2.4),vila.plano("smith",12.4,3.35)]
var REGRESSO: Array[Vector2]:
	get:
		var pontos: Array[Vector2] = [vila.plano("smith",9.4,2.4),vila.plano("tavern",3,3.4)]
		pontos.append_array(CASA)
		return pontos
const NA_FORJA := Vector3(-.5, 0, -.95)
var historia: Node3D
var vila: Node3D
var tela: Legenda
var mae: Morador
var modo := "encontro"  ## encontro, casa, (espera), quarto, conversa, caminho, forja, busca, noite, fim
var arrumados := 0
var montes: Array[Node3D] = []
var convite := preload("res://party/invitation.gd").new()
var _na_sala: Ator
var _na_forja: Ator
var oficina: Node3D
var pistas := 0
var _caminho: Array[Vector2] = []
var _corpo := StaticBody3D.new()
var _rota: Array[Vector2] = []
var _falando := false
var _segurava := true
var _estava := false
var _brilhos: Array[Node3D] = []


func _ready() -> void:
	chegou_casa.connect(func(): SomDaCena.tocar("porta_fechar",vila.menino.global_position))
	hora_de_dormir.connect(func(): SomDaCena.tocar("cama",vila.menino.global_position))
	pistas_achadas.connect(func(): SomDaCena.lugar("noite"))
	vila = historia.vila; _caminho = CASA; tela = historia.tela; mae = historia.porto.get_node("Mae")
	var camada := CanvasLayer.new(); camada.layer = 14; add_child(camada); camada.add_child(convite); convite.festa = self
	for m: Node3D in historia.bagunca.get_children(): montes.append(m); _brilhos.append(_brilho(m))

	if not historia.maes.is_empty(): _na_sala = historia.maes[0]
	else: _na_sala = Ator.criar("mae", Color(.90, .62, .48), .58); vila.quarto.add_child(_na_sala); _na_sala.hide()
	var f := CollisionShape3D.new(); var c := CapsuleShape3D.new(); c.radius = .26; c.height = 1.6; f.shape = c; f.position.y = .8; f.disabled = true; _corpo.add_child(f); _corpo.position = LUGAR_MAE; vila.quarto.add_child(_corpo)
	oficina = historia.oficina
	if not historia.maes.is_empty(): _na_forja = historia.maes[1]
	else: _na_forja = Ator.criar("mae", Color(.90, .62, .48), .58); oficina.sala.add_child(_na_forja); _na_forja.hide()
	var na_forja := _corpo.duplicate() as StaticBody3D; (na_forja.get_child(0) as CollisionShape3D).disabled = false; na_forja.position = NA_FORJA; oficina.sala.add_child(na_forja)
	historia.preparar_pistas()
	oficina.sala.brilho_alto = .32
	oficina.entrou.connect(_na_oficina); oficina.saiu.connect(_saiu); oficina.efeito.connect(func(e: StringName) -> void: if e == &"achado": _achou(oficina.marca_atual))
	mae.position = vila.ponto("tavern",-8.5,3,.05); mae.velocity = Vector3.ZERO; mae.pontos_passeio.clear(); mae.pausa_min = 0.0; mae.pausa_max = 0.0; mae.velocidade_andar = 2.0; mae.distancia_acenar = 3.0; mae.distancia_olhar = 3.0; mae.reset_physics_interpolation()
	var livre: Array[Vector2] = [vila.plano("tavern",1.1,.85)]; historia._espera(&"AvoCozinheira", livre)  # ao lado do menino: colada a lente parecia tombar
	_rota.assign([vila.plano("tavern",-3.4,2.9), vila.plano("tavern",-1.3,1.6)]); _mostra(); objetivo()


func _brilho(m: Node3D) -> Node3D:
	var b := MeshInstance3D.new(); var g := SphereMesh.new(); g.radius = .055; g.height = .15; g.radial_segments = 4; g.rings = 1; b.mesh = g
	var t := StandardMaterial3D.new(); t.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; t.albedo_color = Color("ffd45c"); b.material_override = t; b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; b.hide(); m.get_parent().add_child(b); return b


## O que o menino tem de fazer agora
func objetivo() -> void:
	match modo:
		"encontro": tela.objetivo("A mamãe chegou!")
		"casa": tela.objetivo("Volte para casa com a mamãe")
		"quarto": tela.objetivo("Arrume o quarto: %d de %d" % [arrumados, montes.size()] if vila.dentro else "Volte para casa: falta arrumar o quarto")
		"caminho": tela.objetivo("Vá com a mamãe até a forja do papai")
		"forja": tela.objetivo("Abra a porta da forja")
		"busca": tela.objetivo("Procure pistas com o Caju: %d de 2" % pistas if oficina.modo != &"fora" else "Volte para a forja: ainda faltam pistas")
		"noite": tela.objetivo("Volte para casa com a mamãe" if oficina.modo == &"fora" else "Saia da forja com a mamãe")
		_: tela.objetivo("")


func em_festa() -> bool: return false


func pista() -> String:
	return "arrumar" if modo == "quarto" and not _falando and _perto() >= 0 else ""


func _perto() -> int:
	if not vila.dentro: return -1
	var p: Vector3 = vila.menino.position - vila.origem_quarto; var qual := -1; var menor := 1.25
	for i in montes.size():
		var d := Vector2(p.x - montes[i].position.x, p.z - montes[i].position.z).length() if not montes[i].has_meta(&"feito") else INF
		if d < menor: menor = d; qual = i
	return qual


## Dentro de casa a rua fica sem colisao: a mamae da rua espera, e a do quarto aparece
func _mostra() -> void:
	var rua: bool = not vila.dentro and modo != "espera" and modo not in ["quarto", "conversa", "fim"] and oficina.modo in [&"fora", &"porta"]
	mae.visible = rua; mae.process_mode = Node.PROCESS_MODE_INHERIT if rua else Node.PROCESS_MODE_DISABLED
	var sala: bool = vila.dentro and modo in ["quarto", "conversa", "fim"]
	_na_forja.visible = oficina.modo in [&"sala", &"olhar"]
	_na_sala.visible = sala; (_corpo.get_child(0) as CollisionShape3D).disabled = not sala


func _physics_process(_dt: float) -> void:
	_mostra()
	var segura := Input.is_action_pressed(&"agir"); var fazer: bool = convite.pedido or (segura and not _segurava); _segurava = segura; convite.pedido = false; convite.salto = false
	if historia.festa != null: historia.festa.porto = null  # a festa acabou: a taverna nao volta a abrir nesta parte
	vila.trancada = _falando and vila.dentro; oficina.ocupada = _falando or (modo in ["noite", "fim"] and oficina.modo == &"fora")
	convite.queue_redraw()
	if _estava != vila.dentro:
		_estava = vila.dentro
		if not _falando: objetivo()
	match modo:
		"encontro": if not _falando and _guiar(): _encontro()
		"casa":
			if vila.dentro: _quarto()
			elif not _falando: _guiar()
		"quarto":
			if fazer and pista() != "": _arruma(_perto())
		"caminho": if not _falando and _guiar(): _forja()
		"noite":
			if vila.dentro: _boa_noite()
			elif not _falando and oficina.modo == &"fora": _guiar()


func _process(_dt: float) -> void:
	if _na_sala.visible:
		var p: Vector3 = vila.menino.position - vila.origem_quarto; p.y = 0.0; _na_sala.de_pe(LUGAR_MAE, p)
	if _na_forja.visible:
		var q: Vector3 = oficina.sala.to_local(vila.menino.global_position); q.y = 0.0; _na_forja.de_pe(NA_FORJA, q)
	var t := Time.get_ticks_msec() * .001
	for i in _brilhos.size():
		_brilhos[i].visible = modo == "quarto" and not montes[i].has_meta(&"feito"); _brilhos[i].position = montes[i].position + Vector3(0, .62 + .06 * sin(t * 2.6 + i), 0); _brilhos[i].rotation.y = t * 1.6


## A mamae vai a frente e espera se o menino ficar para tras; verdadeiro quando os dois chegaram
## O menino correu a frente? Entao ela nao para: apressa-se atras dele
func _a_frente() -> bool:
	var fim: Vector2 = _caminho[-1]; var m := Vector2(vila.menino.position.x, vila.menino.position.z)
	var resta := 0.0; var de := Vector2(mae.position.x, mae.position.z)
	for q: Vector2 in _rota: resta += de.distance_to(q); de = q
	var dele := INF; var soma := 0.0; var pontos := _caminho
	for i in range(pontos.size() - 1, -1, -1):
		if i < pontos.size() - 1: soma += pontos[i].distance_to(pontos[i + 1])
		dele = minf(dele, soma + m.distance_to(pontos[i]))
	return dele < resta - 1.0 or m.distance_to(fim) < 3.0


## O passeio guiado tem um único destino por vez. Mantém o lado escolhido
## até passar pelo menino, sem gravar um ponto temporário na rota da história.
var _desvio := 0.0

func _contornar(p: Vector2, filho: Vector2, alvo: Vector2) -> Vector2:
	var rumo := p.direction_to(alvo)
	var ate := filho - p
	var d := ate.length()
	if d > 1.65 or ate.dot(rumo) <= 0.0 or absf(ate.cross(rumo)) >= .80:
		_desvio = 0.0
		return alvo
	if _desvio == 0.0:
		_desvio = 1.0 if ate.cross(rumo) >= 0.0 else -1.0
	# O alvo da tangente avança com ela, fora do raio de parada do Morador.
	var angulo := asin(minf(.81 / maxf(.01, d), 1.0))
	return p + ate.normalized().rotated(_desvio * angulo)


func _guiar() -> bool:
	if vila.dentro: return false
	var p := Vector2(mae.position.x, mae.position.z); var perto: float = mae.position.distance_to(vila.menino.position)
	var filho := Vector2(vila.menino.position.x, vila.menino.position.z)
	if not _rota.is_empty():
		var ocupado := filho.distance_to(_rota[0]) < .85 and perto < 1.6
		if p.distance_to(_rota[0]) < .6 or (ocupado and p.distance_to(_rota[0]) < 1.05):
			_rota.pop_front()
			_desvio = 0.0
	mae.pontos_passeio.clear()
	if _rota.is_empty(): return perto < 4.0
	if modo == "encontro" and perto < 2.4: _rota.clear(); return true
	var frente := modo != "encontro" and _a_frente(); mae.velocidade_andar = 3.4 if frente and perto > 3.0 else 2.0
	if perto < 6.0 or frente or modo == "encontro":
		var alvo := _contornar(p, filho, _rota[0])
		mae.pontos_passeio.append(Vector3(alvo.x, vila.altura(alvo.x, alvo.y), alvo.y))
	return false


func _ator() -> Ator:
	return _na_sala if _na_sala.visible else (_na_forja if _na_forja.visible else null)


func _leva(pontos: Array[Vector2]) -> void:
	_desvio = 0.0
	_caminho = pontos; _rota.assign(pontos)


func _fala(nome: String, texto: String, t := 2.8) -> void:
	if nome == "Vovó":
		var avo: Morador = historia.porto.get_node("AvoCozinheira")
		avo.corpo.cara.falar(texto,t)
	if nome == "Mamãe":
		var rosto = _ator().corpo.cara if _ator() != null else mae.corpo.cara
		if rosto: rosto.falar(texto,t)
		if _ator() != null: _ator().toca(&"conversar")
		else: mae.get_node("Animador").gesto(&"conversar", t)
	tela.diz(nome, texto); await get_tree().create_timer(t, false).timeout; tela.diz("", "")
	if nome == "Mamãe" and _ator() != null: _ator().toca(&"parado")
	await get_tree().create_timer(.2, false).timeout


func _encontro() -> void:
	_falando = true; tela.objetivo("")
	await _fala("Mamãe", "Oi, mãe! Oi, pai! Oi, meu amor!"); await _fala("Vovó", "Ele cozinhou comigo. Que ajudante!")
	await _fala("Mamãe", "Cadê seu pai, filho? Papai não chegou?", 3.2); await _fala("Você", "Não, mamãe. Ainda não."); await _fala("Mamãe", "Então vamos para casa esperar.")
	_leva(CASA); modo = "casa"; _falando = false; objetivo()


func _quarto() -> void:
	_falando = true; tela.objetivo("")
	if mae.position.distance_to(vila.ponto("home",-9,-12.6)) > 5.0:  # ele chegou primeiro
		modo = "espera"; await _fala("Mico", "Ganhamos da mamãe!", 2.6)
	Trilha.tocar()
	modo = "quarto"; chegou_casa.emit(); _mostra()
	await _fala("Mamãe", "Filho, seu quarto está uma bagunça!"); await _fala("Mamãe", "Arruma para mim, por favor?")
	_falando = false; objetivo()


func _arruma(i: int) -> void:
	SomDaCena.tocar("arrumar",vila.menino.global_position)
	var m := montes[i]; m.set_meta(&"feito", true); arrumados += 1; objetivo()
	vila.menino.get_node("Animador").gesto(&"pegar", .9)
	var de := m.position; var w := create_tween(); w.tween_interval(.25)
	w.tween_method(func(k: float) -> void: m.position = de.lerp(CESTO, k) + Vector3.UP * sin(PI * k) * .7; m.scale = Vector3.ONE * lerpf(1.0, .05, k * k); m.rotation.y = k * 3.0, 0.0, 1.0, .75).set_trans(Tween.TRANS_SINE)
	w.tween_callback(m.hide)
	_hora(float(arrumados) / montes.size())
	if arrumados == montes.size(): _preocupada()
	elif arrumados == 2: _mico("Essa meia é minha! Eu acho...")


func _mico(texto: String) -> void:
	tela.diz("Mico", texto); await get_tree().create_timer(2.4, false).timeout
	if tela.quem.text == tela.NOMES.get("Mico", "Mico") and tela.fala.text == texto: tela.diz("", "")


## O dia vai escurecendo enquanto o quarto fica arrumado
func _hora(h: float) -> void:
	historia.relogio.hora(historia.porto, h, 3.0)


func _preocupada() -> void:
	modo = "conversa"; _falando = true; tela.objetivo(""); quarto_arrumado.emit(); await get_tree().create_timer(1.4, false).timeout
	await _fala("Mamãe", "Que quarto lindo! Obrigada, filho."); await _fala("Mamãe", "Já está escurecendo e o papai não voltou..."); await _fala("Mamãe", "Filho, tô preocupada com o papai."); await _fala("Você", "Vamos na forja procurar ele!"); await _fala("Mamãe", "Vamos. Fica perto de mim.")
	mae.position = vila.ponto("home",-8.9,-12,.05); mae.velocity = Vector3.ZERO; mae.reset_physics_interpolation()
	_leva(FORJA); modo = "caminho"; _falando = false; objetivo()


func _forja() -> void:
	modo = "forja"; _falando = true; tela.objetivo("")
	await _fala("Mamãe", "A porta está fechada..."); await _fala("Mamãe", "Calma. Eu tenho a chave.")
	oficina.revirada(true); oficina.com_chave = true; _falando = false; objetivo(); chegou_forja.emit()


func _na_oficina() -> void:
	_mostra()
	if modo != "forja": objetivo(); return
	Trilha.tocar("09-Cinzas-na-Oficina_loop")
	modo = "busca"; _falando = true; tela.objetivo(""); historia.relogio.hora(historia.porto, 1.45, 12.0)
	await _fala("Mamãe", "Está tudo quebrado..."); await _fala("Você", "Papai? Papai!", 2.2); await _fala("Mamãe", "Ele não está aqui. Fica calmo, filho."); await _fala("Mico", "Vamos procurar pistas!", 2.4)
	_falando = false; objetivo()


## O menino acha o mapa, o mico acha a bussola; ficam os dois com o segredo
func _achou(marca: StringName) -> void:
	if _falando or oficina.feitas.has(marca): return
	Trilha.baixo = true
	_falando = true; tela.objetivo(""); await get_tree().create_timer(1.2, false).timeout
	if marca == &"achado_menino": await _fala("Você", "Um mapa... com uma faca neste reino!", 3.2); await _fala("Você", "E um brasão. De quem será?")
	else: await _fala("Mico", "Olha! Uma bússola quebrada.", 2.8); await _fala("Mico", "A agulha não mexe. Só aponta para um lado!", 3.2)
	pistas += 1; oficina.recolher(marca); oficina.afastar()
	Trilha.baixo = false
	if pistas == 2:
		Trilha.tocar()
		oficina.dupla.parar(); historia.relogio.hora(historia.porto, 2.0, 8.0)
		await _fala("Mico", "Shhh... vamos guardar isso com a gente."); await _fala("Mamãe", "Não achei nada, filho. Já é noite."); await _fala("Mamãe", "Vamos esperar o papai em casa.")
		Trilha.tocar("10-Depois-do-Sol_loop")
		oficina.dupla.andar(); modo = "noite"; _leva(REGRESSO); pistas_achadas.emit()
	_falando = false; objetivo()


func _saiu() -> void:
	if modo == "noite": SomDaCena.lugar("noite")
	if modo == "forja": objetivo(); return  # desistiu com a chave na porta: ninguem entrou
	mae.position = vila.ponto("smith",15.7,2.7,.05); mae.velocity = Vector3.ZERO; mae.pontos_passeio.clear(); mae.reset_physics_interpolation(); _mostra()
	if not _falando: objetivo()


func _boa_noite() -> void:
	_falando = true; tela.objetivo("")
	if mae.position.distance_to(vila.ponto("home",-9,-12.6)) > 5.0:  # ele chegou primeiro
		modo = "espera"; await _fala("Mico", "Ganhamos da mamãe de novo!", 2.6)
	modo = "fim"; _mostra()
	await _fala("Mamãe", "Vai tomar banho e dormir, filho."); await _fala("Mamãe", "Daqui a pouco o papai chega.")
	_falando = false; hora_de_dormir.emit()
