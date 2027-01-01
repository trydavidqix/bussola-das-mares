extends "res://tests/test_island.gd"
## Preparativos jogados com teclas: mico no mercado, menino no cais, assobio, troca pelo ar e partida no barco maior.



func _troca(quem: StringName) -> void:
	await toca(&"trocar"); await espera(func() -> bool: return n.dupla.atual() == quem and not n.dupla._voando, "passa a ser o %s" % quem, 300)


func _initialize() -> void:
	ver(preload("res://story/arrival.gd").completa(), "faltam a cidade ou seus moradores")
	ver(preload("res://story/preparations.gd").completa(), "faltam o barco maior ou os personagens dos preparativos")
	for pessoa: String in preload("res://story/arrival.gd").GENTE.keys() + ["soldado"]:
		if not FileAccess.file_exists("res://characters/%s.glb" % pessoa):
			ver(false, "falta o modelo original de " + pessoa)
	# Os GLBs do elenco não trazem as animações dentro de cada arquivo.
	if not ResourceLoader.exists("res://characters/cast/motions.tres", "AnimationLibrary"):
		ver(false, "falta a biblioteca de movimentos do elenco")
	if falhas: quit(1); return
	for a: String in OS.get_cmdline_user_args(): if "/" in a: pasta = a
	p = load("res://story/opening.tscn").instantiate(); root.add_child(p); await process_frame; p.pulou = true
	while p.em_cena: await process_frame
	await quadros(20); if p.vila.dentro: p.vila.mudar(false)
	var m: Node3D = load("res://story/sea.gd").new(); m.historia = p; p.add_child(m); p.mar = m; await quadros(2); m.comecar(); await quadros(10)
	for pose: PoseAlvo in m._poses: pose.queue_free()
	m._poses.clear(); m.barco.desembarcar(); m.rumo.process_mode = Node.PROCESS_MODE_DISABLED
	var Ch: GDScript = load("res://story/arrival.gd"); var c: Node3D = Ch.new(); c.historia = p; c.mar = m; p.add_child(c); await quadros(2); c.comecar(); await espera(func() -> bool: return not c._falando, "a cidade abre")
	c._atraca(); await espera(func() -> bool: return c.modo == "amarra", "encosta"); c._amarra(); await espera(func() -> bool: return c.modo == "procura" and not c._falando, "desembarca"); c.modo = "fim"; c.set_physics_process(false); c.convite.hide()
	var Pr: GDScript = load("res://story/preparations.gd")
	n = Pr.new(); n.historia = p; n.mar = m; n.chegada = c; p.add_child(n); await quadros(2); c.dupla.set_physics_process(false); c.dupla.ativa = false; n._poe(p.vila.menino, c.cidade.to_global(Vector3(-77.1,.99,37))); n._poe(p.vila.mico, c.cidade.to_global(Vector3(-76.97,.99,37.85))); p.vila.menino.set_physics_process(false); p.vila.mico.set_physics_process(false)
	para_na_fala = true; var visto := {}; for s: StringName in [&"viu_barco", &"assobio", &"ajudou", &"zarpou"]: n.connect(s, func() -> void: visto[s] = visto.get(s, 0) + 1)
	n.comecar(); await quadros(100); await foto("01-vamos"); await quadros(200); await foto("02-calma"); await quadros(430); await foto("03-plano"); await espera(func() -> bool: return n.modo == "reparte" and not n._falando, "divide as tarefas")
	await quadros(100); await foto("04-voo"); await espera(func() -> bool: return n.dupla.atual() == &"mico" and not n.dupla._voando, "comeca com o mico"); await quadros(20); await foto("05-mico")
	var g: Transform3D = n.cidade.global_transform
	var r := []
	for i in [0,3,4]:
		var alvo: Vector3 = n.sacos[i].global_position - Vector3.UP*.16
		var de: Vector3 = [Vector3(-56.25,2.9,-2.25),Vector3(-54,5.5,-7),Vector3(-52.2,5.8,-8.7)][r.size()]
		r.append([{"pos":de},{"pos":alvo},{"pos":alvo},{"pos":alvo}])
	var falta := func(i: int) -> bool: return not n.sacos[i].has_meta(&"foi")
	var rua := func(u: float) -> Vector3: return g * {
		.2:Vector3(-56.5,3.9,-3.35),.24:Vector3(-56.5,3.9,-3.35),.37:Vector3(-55.8,5.1,-5.32),
		.45:Vector3(-54,5.5,-7),.6:Vector3(-52.2,5.8,-8.7),.75:Vector3(-52.2,5.8,-8.7),
		.21:Vector3(-59,2.4,3),.05:Vector3(-62,2.3,4),.35:Vector3(-57,2.6,2),.4:Vector3(-58,2.5,3),.25:Vector3(-62,2.3,4),
		.1:Vector3(-66,1.9,6.75),.02:Vector3(-71,1.6,5.25)}[u]
	if "fim" in OS.get_cmdline_user_args():  # atalho: so do aperto em diante
		n.itens = 4; n.espiou = true; n.serve = true; for i in 4: n.sacos[i].set_meta(&"foi", true)
		n._poe(p.vila.menino, g * Vector3(-91.5,1.1,11)); await vai(g * r[2][0].pos, "rota 2", .5); await vai(g * r[2][1].pos, "caixote", .45, true, 900); await vai(g * r[2][2].pos, "caixote alto", .45, true, 900); visto[&"viu_barco"] = 1
		for s: Node in n.soldados: s.queue_free()
		n.soldados.clear()
	else:
		await vai(g * r[0][0].pos, "rota 0", .5)
		for k in [1, 2, 3]: if falta.call(0): await vai(g * r[0][k].pos, "rota 0 passo %d" % k, .45, true, 900)
		ver(n.itens == 1, "peixe no toldo"); await foto("06-toldo"); await vai(rua.call(.2), "volta a rua", .8)
		for i in [1, 2]: await vai(rua.call([.24, .37][i - 1]), "rua", .7); if falta.call(i): await vai(n.sacos[i].global_position - Vector3.UP * .1, "saco %d" % i, .6, true, 900)
		ver(n.itens == 3, "tres sacos %d" % n.itens); await foto("07-tres"); await vai(rua.call(.45), "rua .45", .8)
		await _troca(&"menino"); await quadros(10); await foto("08-menino"); await vai(g * n.ESPIA, "atras da carga", .8); ver(n.pista() == "espiar", "convite de espiar"); await toca(&"agir"); await quadros(90); await foto("09-espia"); await quadros(150); await foto("10-soldados"); await quadros(330); await foto("11-vao")
		await espera(func() -> bool: return n.espiou and not n._falando, "os soldados vao almocar"); await vai(g * Vector3(-89,1.6,3.7), "pe do molhe", .8); await vai(g * Vector3(-90,1.1,7.5), "molhe", .8); await vai(g * Vector3(-91.5,1.1,11), "junto do barco", .8); ver(n.pista() == "ver_barco", "convite de ver o barco"); await toca(&"agir"); await quadros(110); await foto("12-barco"); await espera(func() -> bool: return n.serve and not n._falando, "o barco serve")
		await _troca(&"mico"); await vai(g * r[1][0].pos, "rota 1", .5)
		for k in [1, 2, 3]: if falta.call(3): await vai(g * r[1][k].pos, "rota 1 passo %d" % k, .45, true, 900)
		ver(n.itens == 4, "pao no toldo"); await vai(rua.call(.6), "rua .6", .9); await vai(rua.call(.75), "rua .75", .9); await vai(g * r[2][0].pos, "rota 2", .5)
		for k in [1, 2]: if falta.call(4): await vai(g * r[2][k].pos, "rota 2 passo %d" % k, .45, true, 900)
	ver(n.itens == 5, "cinco mantimentos"); await quadros(150); await foto("13-apuros"); await espera(func() -> bool: return visto.has(&"assobio"), "assobia"); await quadros(60); await foto("14-assobio"); await espera(func() -> bool: return n.modo == "socorro" and not n._falando, "pede ajuda"); await quadros(20); await foto("15-troca")
	var antes: Vector3 = p.vila.mico.global_position; Input.action_press(&"mover_frente"); await quadros(30); Input.action_release(&"mover_frente"); ver(p.vila.mico.global_position.distance_to(antes) < .2, "o mico espera")
	await toca(&"trocar"); await quadros(65); await foto("16-pelo-ar"); await espera(func() -> bool: return n.dupla.atual() == &"menino" and not n.dupla._voando, "volta ao menino")
	for q: Vector3 in [Vector3(-89.5,1.25,5.5), Vector3(-89,1.6,1.3), Vector3(-79,1.6,3.5), Vector3(-67.5,1.8,6.5)]: await vai(g * q, "corre pelo cais", 1.2)
	for u: float in [.05, .21, .35]: await vai(rua.call(u), "sobe a rua", 1.0)
	n._quem(); Input.action_press(&"mover_frente"); await espera(func() -> bool: var d: Vector3 = p.vila.mico.global_position - p.vila.menino.global_position; p.vila.camera._guinada = atan2(-d.x, -d.z); return n._falando, "chega ao mico", 900); Input.action_release(&"mover_frente"); await quadros(120); await foto("17-explica"); await quadros(420); await foto("18-riso")
	await espera(func() -> bool: return n.modo == "junta" and not n._falando, "tudo esclarecido"); for u: float in [.4, .25, .1, .02]: await vai(rua.call(u), "desce a rua", 1.0)
	for q: Vector3 in [Vector3(-79,1.6,3.5), Vector3(-89,1.6,1.3), Vector3(-89.5,1.25,5.5), Vector3(-91.5,1.1,11)]: await vai(g * q, "volta ao barco", 1.0)
	ver(_longe_mico() < 9.0, "o mico veio junto %.1f" % _longe_mico()); ver(n.pista() == "embarcar", "convite de embarcar"); await toca(&"agir"); await quadros(130); await foto("19-a-bordo"); await quadros(430); await foto("20-vela"); await quadros(300); await foto("21-parte"); await espera(func() -> bool: return n.modo == "fim", "zarpa"); await foto("22-fim")
	ver(visto == {&"viu_barco": 1, &"assobio": 1, &"ajudou": 1, &"zarpou": 1}, "cada momento uma vez %s" % visto); await conferir_saida()
	print("TESTES PREPARATIVOS %d, falhas %d" % [contas, falhas]); quit(1 if falhas else 0)


func _longe_mico() -> float: return p.vila.mico.global_position.distance_to(p.vila.menino.global_position)
