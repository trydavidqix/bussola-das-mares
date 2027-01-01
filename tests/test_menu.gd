extends SceneTree
## Menu e gravacao: sair e voltar em cada passo, duas vezes, devolve o mesmo lugar, hora, objetivo e coisas.
## Argumento: nomes de passos, para correr so esses.
var falhas := 0
var contas := 0
const ARQ := "user://viagem_teste.cfg"
const OBJETIVO := {&"casa": "taverna", &"pesca": "vovô no píer", &"peixe": "Leve o peixe", &"encontro": "chegou", &"com_mamae": "casa com a mamãe", &"quarto": "2 de 5", &"caminho": "até a forja", &"forja": "Abra a porta", &"busca": "1 de 2", &"regresso": "casa com a mamãe", &"vozes": "escute", &"livro": "livro", &"janela": "janela", &"rua": "sem fazer barulho", &"subir": "Caju", &"equipar": "3 de 6", &"pier": "barco do vovô", &"mar": "Suba a vela", &"farol": "barco quebrado"}
## Onde o jogador saiu em cada passo: [menino, dentro]
const SAIU := {&"casa": [Vector3(83.5, 0, 36), false], &"pesca": [Vector3(98, 0, 41), false], &"peixe": [Vector3(99.9, 0, 47.15), false], &"encontro": [Vector3(105.26, 0, 50.71), false], &"com_mamae": [Vector3(87, 0, 44), false], &"caminho": [Vector3(79.4, 0, 26.6), false], &"forja": [Vector3(120.02, 0, 58.55), false], &"regresso": [Vector3(105.53, 0, 50.17), false], &"rua": [Vector3(83.5, 0, 36), false], &"pier": [Vector3(99.9, 0, 47.15), false]}


func ver(certo: bool, texto: String) -> void:
	contas += 1
	if not certo: falhas += 1; print("FALHA ", texto)


func quadros(n: int) -> void:
	for q in n: await physics_frame


func abre(e: Dictionary) -> Node3D:
	var m: Node3D = load("res://menu/menu.tscn").instantiate(); m.viagem.arquivo = ARQ; root.add_child(m); await process_frame
	m.abre(e); await m.pronto; return m


func fecha(m: Node3D) -> void:
	m.queue_free(); await quadros(4); Engine.time_scale = 1.0


func apaga() -> void:
	if FileAccess.file_exists(ARQ): DirAccess.remove_absolute(ProjectSettings.globalize_path(ARQ))


func _initialize() -> void:
	apaga(); var pedidos := Array(OS.get_cmdline_user_args())
	var m: Node3D = load("res://menu/menu.tscn").instantiate(); m.viagem.arquivo = ARQ; root.add_child(m); await quadros(5)
	ver(m.continuar.disabled, "sem gravacao, Continuar apagado"); m.queue_free(); await quadros(3)
	for lixo: String in ["", "isto nao e uma gravacao", "[viagem]\nversao=1\nestado={\"passo\": &\"nada\"}\n", "[viagem]\nversao=99\nestado={}\n"]:
		var f := FileAccess.open(ARQ, FileAccess.WRITE); f.store_string(lixo); f.close(); var v := Viagem.new(); v.arquivo = ARQ; ver(v.le().is_empty(), "gravacao estragada recusada: " + lixo.left(20)); v.free()
	apaga()
	for nome: StringName in Viagem.PASSOS:
		if pedidos.is_empty() or String(nome) in pedidos: await _passo(nome)
	apaga(); print("TESTES MENU %d, falhas %d" % [contas, falhas]); quit(1 if falhas else 0)


func _passo(nome: StringName) -> void:
	apaga()
	# 1.a vez: chega ao passo com um estado escrito a mao; anda e grava
	var e := {"passo": nome, "hora": 0.0, "peixe": &"pescada", "montes": [1, 3], "pistas": [&"achado_mico"], "levadas": [&"mochila", &"corda", &"luneta"]}
	if nome in [&"caminho", &"forja"]: e.hora = 1.0; e.montes = [0, 1, 2, 3, 4]
	elif Viagem.PASSOS.find(nome) >= 8: e.hora = 1.45 if nome == &"busca" else 2.0
	if nome == &"mar": e.onde = Vector3(156.82, 0, -17.89); e.guinada = -.872664626
	var m := await abre(e); var h: Node3D = m.historia
	ver(not m.falhou, "%s: chegou" % nome)
	if m.falhou: await fecha(m); return
	ver(Engine.time_scale == 1.0, "%s: tempo normal" % nome)
	if SAIU.has(nome):
		var p: Vector3 = SAIU[nome][0]; if h.vila.dentro: h.vila.mudar(false)
		p.y = h.vila.altura(p.x, p.z) + .05; m.viagem._poe(h.vila.menino, p); m.viagem._poe(h.vila.mico, p + Vector3(.8, .05, 0))
	if nome == &"busca": h.vila.mudar(false); h.oficina.entrar(h.porto)  # saiu do jogo dentro da forja
	await quadros(40)
	for volta in 2:
		var a: Dictionary = {}; var k := 0
		while a.is_empty() and k < 900: a = m.viagem.estado(); await physics_frame; k += 1
		ver(not a.is_empty() and a.passo == nome, "%s volta %d: grava o passo certo (%s)" % [nome, volta, a.get("passo", "nada")])
		if a.is_empty(): break
		if volta == 0:
			for espera in 90:
				if m.viagem.le().get("passo") == nome: break
				await physics_frame
			ver(m.viagem.le().get("passo") == nome, "%s: grava automaticamente" % nome)
		m.viagem.guarda(); var lido: Dictionary = m.viagem.le(); ver(lido.get("passo") == nome, "%s volta %d: no disco" % [nome, volta])
		if not lido.has("hora"): break
		var alvo: String = h.tela.alvo.text; ver(OBJETIVO[nome] in alvo, "%s volta %d: objetivo antes: %s" % [nome, volta, alvo])
		var ficheiro := lido.duplicate(true); await fecha(m)
		var t := Time.get_ticks_msec(); m = await abre(ficheiro); h = m.historia; ver(not m.falhou, "%s volta %d: voltou" % [nome, volta])
		if m.falhou: break
		var onde: Vector3 = h.mar.barco.global_position if nome == &"mar" else h.vila.menino.global_position
		if ficheiro.has("onde"): ver(Vector2(onde.x - ficheiro.onde.x, onde.z - ficheiro.onde.z).length() < .6 and absf(onde.y - ficheiro.onde.y) < .6, "%s volta %d: lugar %s, gravado %s" % [nome, volta, onde, ficheiro.onde])
		ver(absf(h.relogio.atual - ficheiro.hora) < .03, "%s volta %d: hora %.2f, gravada %.2f" % [nome, volta, h.relogio.atual, ficheiro.hora])
		ver(h.tela.alvo.text == alvo, "%s volta %d: objetivo %s, era %s" % [nome, volta, h.tela.alvo.text, alvo])
		await quadros(30); var b: Dictionary = m.viagem.estado()
		for c: String in ["montes", "pistas", "levadas", "oficina", "dentro", "peixe"]:
			if ficheiro.has(c) and not b.is_empty(): ver(str(b.get(c)) == str(ficheiro[c]), "%s volta %d: %s %s, era %s" % [nome, volta, c, b.get(c), ficheiro[c]])
		print("OK? %s volta %d em %d ms reais, menino %s" % [nome, volta, Time.get_ticks_msec() - t, onde])
		# o jogador manda mesmo: anda para algum lado
		if nome not in [&"mar"]:
			var de: Vector3 = h.vila.menino.global_position; var maior := 0.0
			for acao: StringName in [&"mover_frente", &"mover_tras", &"mover_esquerda", &"mover_direita"]:
				Input.action_press(acao); await quadros(24); Input.action_release(acao); await quadros(4); maior = maxf(maior, de.distance_to(h.vila.menino.global_position))
			ver(maior > .25, "%s volta %d: o menino anda (%.2f m)" % [nome, volta, maior])
	await fecha(m)
