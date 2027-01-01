extends "res://tests/test_island.gd"
## A baleia e as ondas, com teclas: vira a proa para cada onda, troca para o mico, baixa e sobe a vela. Uma onda e errada de proposito.


func _initialize() -> void:
	ver(preload("res://story/whale.gd").completa(), "falta a baleia res://world/whale/whale.gd")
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
	m._poses.clear(); m.barco.desembarcar(); m.rumo.process_mode = Node.PROCESS_MODE_DISABLED; m.modo = "espera"
	for c: Node in m.rumo.get_children(): if c is CanvasLayer or c is CanvasItem or c is Node3D: c.hide()
	var Ch: GDScript = load("res://story/arrival.gd")
	var c: Node3D = Ch.new(); c.historia = p; c.mar = m; p.add_child(c); await quadros(2); c.comecar(); await espera(func() -> bool: return not c._falando, "a cidade abre"); c.modo = "fim"; c.set_physics_process(false); m.modo = "espera"; m.barco.desembarcar(); m.barco.set_physics_process(false); m.camera.set_physics_process(false)
	c.add_child(c.dupla); c.dupla.preparar(p.vila.menino, p.vila.mico, p.vila.camera); m.rumo.process_mode = Node.PROCESS_MODE_DISABLED; for k: Node in m.rumo.get_children(): if k is CanvasLayer or k is CanvasItem or k is Node3D: k.hide()
	var Pr: GDScript = load("res://story/preparations.gd")
	var a: Node3D = Pr.new(); a.historia = p; a.mar = m; a.chegada = c; p.add_child(a); a.cidade = c.cidade; a.dupla = c.dupla; a._arruma()
	# A partida não vale se a cena anterior ficou sem os atores funcionais.
	ver(a.soldados.size() == 2 and a.soldados.all(func(s: Ator) -> bool: return is_instance_valid(s.anim) and is_instance_valid(s.corpo.esqueleto)), "soldados dos preparativos com esqueleto e animação")
	if falhas:
		p.queue_free(); await quadros(8); quit(1); return
	# A partida real dos preparativos deve abrir a fase da baleia.
	p.preparativos = a
	a.zarpou.connect(p._mar_alto)
	a._parte()
	if not await espera(func() -> bool: return p.baleia != null, "partida inicia encontro"):
		p.queue_free(); await quadros(8); quit(1); return
	n = p.baleia
	ver(n.bicho != null and n.bicho.get_script().resource_path == "res://world/whale/whale.gd", "baleia original a bordo da fase")
	ver(n.bicho.find_children("*", "MeshInstance3D", true, false).size() > 0, "geometria da baleia")
	print("ENCONTRO ", n.bicho.get_script().resource_path, " barco=", n.leva.position)
	var certas := []; var visto := {}; n.passou_onda.connect(func(ok: bool) -> void: certas.append(ok))
	for s: StringName in [&"apareceu", &"baixou_vela", &"acalmou", &"zarpou"]: n.connect(s, func() -> void: visto[s] = visto.get(s, 0) + 1)
	await quadros(200); await foto("01-mar"); var x: float = n.leva.position.z; await quadros(120); ver(n.leva.position.z > x + 4.0, "o barco anda %.1f" % (n.leva.position.z - x))
	Input.action_press(&"mover_direita"); await quadros(50); Input.action_release(&"mover_direita"); ver(absf(angle_difference(n.leva._guinada, PI)) > .1, "o leme responde")
	await espera(func() -> bool: return n._falando, "algo passa por baixo"); await quadros(170); await foto("02-sombra"); await quadros(330); await foto("03-sobe"); await espera(func() -> bool: return visto.has(&"apareceu"), "aparece"); ver(n.bicho.is_visible_in_tree(), "a baleia aparece"); await quadros(100); await foto("04-baleia"); await quadros(200); await foto("05-olho"); await quadros(230); await foto("06-menino"); await quadros(230); await foto("07-cauda")
	await espera(func() -> bool: return n.modo == "ondas" and not n._falando, "vem as ondas"); var tirou := 0; var k := 0
	while n.modo != "icar" and k < 9000:
		if n.modo == "vela":
			if n.quem == &"menino": await toca(&"trocar"); await quadros(50); ver(n.quem == &"mico", "vira o mico"); await espera(func() -> bool: return n._aviso <= 0.0, "acaba a fala"); await foto("10-mico"); ver(n.pista() == "vela", "convite da vela"); Input.action_press(&"agir"); await quadros(80); await foto("11-puxa"); await espera(func() -> bool: return n.modo != "vela", "vela baixa"); Input.action_release(&"agir"); await toca(&"trocar"); ver(n.quem == &"menino", "volta ao leme")
		elif not n.ondas.is_empty():
			var o: Array = n.ondas[-1]; var quero: float = o[3] + (1.3 if n.feitas == 1 else 0.0); var d := angle_difference(n.leva._guinada, quero); Input.action_release(&"mover_esquerda"); Input.action_release(&"mover_direita")
			if absf(d) > .06 and not o[4]: Input.action_press(&"mover_esquerda" if d > 0 else &"mover_direita")
			var falta: float = Vector2(n.leva.position.x - 260, n.leva.position.z - 260).dot(Vector2(sin(o[3]), cos(o[3]))) - o[0]
			if tirou == 0 and falta < 26: tirou = 1; await foto("08-onda")
			elif tirou == 1 and n.feitas == 1: tirou = 2; await quadros(12); await foto("09-por-cima")
			elif tirou == 2 and n.feitas == 2: tirou = 3; await foto("09b-errada")
			elif tirou == 3 and n.feitas == 5 and falta < 16 and not o[4]: tirou = 4; await foto("12-ultima")
			elif tirou == 4 and n.feitas == 6: tirou = 5; await quadros(6); await foto("13-crista")
		await physics_frame; k += 1
	Input.action_release(&"mover_esquerda"); Input.action_release(&"mover_direita"); ver(certas.size() == 6, "seis ondas %s" % [certas]); ver(certas.count(false) == 1 and certas[1] == false, "so a errada de proposito falha %s" % [certas]); await quadros(40)
	await toca(&"trocar"); await quadros(40); await espera(func() -> bool: return n._aviso <= 0.0, "acaba a fala"); ver(n.pista() == "icar", "convite de subir a vela"); Input.action_press(&"agir"); await espera(func() -> bool: return n.modo == "volta", "vela em cima"); Input.action_release(&"agir"); await quadros(260); await foto("14-tchau")
	await espera(func() -> bool: return n.modo == "fim", "segue viagem"); print("VIAGEM modo=",n.modo," barco=",n.leva.position," ondas=",certas," sinais=",visto); ver(visto == {&"apareceu": 1, &"baixou_vela": 1, &"acalmou": 1, &"zarpou": 1}, "cada momento uma vez %s" % visto); await conferir_saida()
	print("TESTES BALEIA %d, falhas %d" % [contas, falhas]); quit(1 if falhas else 0)
