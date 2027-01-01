extends "res://tests/test_island.gd"
## A ferraria jogada com teclas: mostrar a marca, subir com o mico ate a janela, sair, ouvir o aprendiz e olhar o mar.


func _initialize() -> void:
	ver(preload("res://story/arrival.gd").completa(), "faltam a cidade ou seus moradores")
	ver(preload("res://story/smithy.gd").completa(), "faltam os personagens da ferraria")
	for pessoa: String in preload("res://story/arrival.gd").GENTE.keys() + ["mestre", "aprendiz", "soldado"]:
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
	c._atraca(); await espera(func() -> bool: return c.modo == "amarra", "encosta"); c._amarra(); await espera(func() -> bool: return c.modo == "procura" and not c._falando, "desembarca"); c.modo = "fim"
	var Fe: GDScript = load("res://story/smithy.gd"); n = Fe.new(); n.historia = p; n.mar = m; n.chegada = c; p.add_child(n); await quadros(2)
	var visto := {}; for s: StringName in [&"mostrou_marca", &"viu_soldados", &"soube_do_pai", &"olhou_o_mar"]: n.connect(s, func() -> void: visto[s] = visto.get(s, 0) + 1)
	n.comecar(); await espera(func() -> bool: return n.modo == "fala" and not n._falando, "entra na ferraria"); await foto("01-entra"); var v: Node3D = p.vila
	await vai(n._marca(n.forja, "menino"), "ate o mestre", .8); await quadros(6); await foto("02-mestre"); ver(n.pista() == "falar", "convite de falar"); await toca(&"agir"); await quadros(80); await foto("03-conversa")
	await espera(func() -> bool: return visto.has(&"mostrou_marca") or (n._peca != null and n._peca.is_inside_tree()), "mostra a marca"); await quadros(100); await foto("04-marca"); await espera(func() -> bool: return visto.has(&"mostrou_marca"), "marca vista"); await quadros(90); await foto("05-reage"); await quadros(170); await foto("06-nega")
	await espera(func() -> bool: return n.modo == "sobe" and not n._falando, "o mico vai subir"); await toca(&"trocar"); await espera(func() -> bool: return n.dupla.atual() == &"mico" and not n.dupla._voando, "e o mico"); await foto("07-mico")
	await vai(n._marca(n.forja, "caixote0") + Vector3(-1.3, -.82, 0), "ao pe dos caixotes", .4)
	for k: String in ["caixote0", "caixote1", "caixote2", "viga0"]: await vai(n._marca(n.forja, k), k, .42, true, 900)
	await foto("08-viga"); await vai(n._marca(n.forja, "viga1"), "viga1", .35); await vai(n._marca(n.forja, "espreita"), "janela alta", .5); await quadros(10); await foto("09-janela"); ver(n.pista() == "espreitar", "convite de espreitar"); await toca(&"agir")
	await espera(func() -> bool: return is_instance_valid(n._moldura), "espreita"); await quadros(110); await foto("10-soldados"); await espera(func() -> bool: return visto.has(&"viu_soldados"), "ve os soldados"); await quadros(100); await foto("11-sussurra")
	await espera(func() -> bool: return n.modo == "sai" and not n._falando, "o mestre pede que va"); await vai(n._marca(n.forja, "saida"), "ate a porta", .9); await foto("12-porta"); await toca(&"agir"); await espera(func() -> bool: return n.aprendiz.anim.current_animation == "andar", "o aprendiz corre atras"); await quadros(30); await foto("13-espera")
	await quadros(200); await foto("14-segredo"); await quadros(280); await foto("15-vivo"); await espera(func() -> bool: return visto.has(&"soube_do_pai"), "sabe do pai"); await quadros(90); await foto("16-alegria")
	await espera(func() -> bool: return n.modo == "cais" and not n._falando, "volta a andar"); await quadros(40); await foto("17-praca")
	for q: Vector3 in [Vector3(-39,3,28), Vector3(-42,2.9,31.5)]: await vai(n.cidade.to_global(q), "praca", 1.2)
	for u: Vector3 in [Vector3(-45,2.5,32),Vector3(-49,2.1,32),Vector3(-53,1.9,32),Vector3(-57,1.6,33),Vector3(-61,1.6,33),Vector3(-65,1,34),Vector3(-70,1,35.35)]: await vai(n.cidade.to_global(u), "desce %.2f" % u.x, .9)
	await vai(n.cidade.to_global(Vector3(-74,1,36.3)), "ate o molhe", 1.0); await vai(n._marca(n.cidade, "desembarque"), "ponta do cais", 2.5); await quadros(5); ver(n.pista() == "olhar", "convite de olhar o mar"); await toca(&"agir"); await quadros(200); await foto("18-mar")
	await espera(func() -> bool: return n.modo == "fim", "acaba o capitulo"); await foto("19-fim"); ver(visto == {&"mostrou_marca": 1, &"viu_soldados": 1, &"soube_do_pai": 1, &"olhou_o_mar": 1}, "cada momento uma vez %s" % visto)
	await conferir_saida()
	print("TESTES FERRARIA %d, falhas %d" % [contas, falhas]); quit(1 if falhas else 0)
