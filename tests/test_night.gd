extends SceneTree
## A noite da fuga: janela, rede, varanda, equipamento e barco. Com uma pasta e janela, tira fotos.
var falhas := 0
var contas := 0
var p: Node
var n: Node3D
var pasta := ""
var acoes := [&"mover_direita", &"mover_esquerda", &"mover_tras", &"mover_frente"]


func ver(certo: bool, texto: String) -> void:
	contas += 1
	if not certo: falhas += 1; print("FALHA ", texto)


func larga() -> void:
	for a: StringName in acoes: Input.action_release(a)


func empurra(quem: Node3D, alvo: Vector2) -> void:
	var d := (alvo - Vector2(quem.global_position.x, quem.global_position.z)).normalized(); var z := root.get_camera_3d().global_basis.z; var f := Vector2(z.x, z.z).normalized(); var x := d.dot(Vector2(f.y, -f.x)); var y := d.dot(f); var v := [x, -x, y, -y]
	for i in 4:
		if v[i] > .001: Input.action_press(acoes[i], v[i])
		else: Input.action_release(acoes[i])


func quadros(k: int) -> void:
	for q in k: await physics_frame


func aperta(acao := &"agir") -> void:
	Input.action_press(acao); await quadros(4); Input.action_release(acao); await quadros(4)


func ate(quem: Node3D, alvo: Vector2, perto: float, limite: int, fim := func() -> bool: return false) -> bool:
	var k := 0
	while Vector2(quem.global_position.x, quem.global_position.z).distance_to(alvo) > perto and k < limite and not fim.call(): empurra(quem, alvo); await physics_frame; k += 1
	larga(); return k < limite


func calado(limite := 1500) -> void:
	var k := 0
	while (n._falando or n.dupla._voando) and k < limite: await physics_frame; k += 1
	ver(k < limite, "a conversa acaba (%s)" % n.modo); await quadros(3)


func foto(nome: String) -> void:
	if pasta == "" or DisplayServer.get_name() == "headless": return
	await quadros(20); await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg("%s/%s.jpg" % [pasta, nome], .92)


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args(): if "/" in a: pasta = a
	p = load("res://story/opening.tscn").instantiate(); root.add_child(p); await process_frame; p.pulou = true
	while p.em_cena: await process_frame
	await quadros(60)
	n = load("res://story/night.gd").new(); n.historia = p
	p.add_child(n); await quadros(5)
	ver(n.cena_sala != null and n.cena_sala.resource_path == n.INTERIOR, "falta a taverna " + n.INTERIOR)
	ver(n.escada.cena != null and n.escada.cena.resource_path == n.SALA_CASA, "falta a casa " + n.SALA_CASA)
	ver(n.completa() and FileAccess.file_exists("res://characters/capitao.glb"), "a noite exige as duas salas e o capitão")
	if falhas:
		p.queue_free(); await quadros(3); quit(1); return
	n.comecar(); await quadros(80)
	var m: CharacterBody3D = p.vila.menino; var c: CharacterBody3D = p.vila.mico; var o: Vector3 = p.vila.origem_quarto
	ver("janela" in p.tela.alvo.text, "objetivo da janela"); ver(n.pista() == "", "longe da janela nao ha convite")
	ver(await ate(m, Vector2(o.x, o.z + 2.6), .3, 700, func() -> bool: return n.pista() == "janela"), "chega a janela %s" % (m.position - o)); await foto("1-janela")
	await aperta(); await calado(); await quadros(40); ver(n.modo == "rua" and not p.vila.dentro, "esta na rua"); ver(m.is_on_floor(), "no chao fora de casa %s" % m.position); await foto("2-rua")
	for q: Vector2 in [Vector2(72,23),Vector2(79.4,26.6),Vector2(87.6,45.4),Vector2(95,47),p.PRACA,p.vila.plano("tavern",0,2.4)]: ver(await ate(m, q, .7, 900), "caminho ate %s, parou em %s" % [q, m.position])
	ver(n.pista() == "porta", "porta da taverna"); await foto("3-porta"); await aperta(); await calado(); ver(n.modo == "subir" and n.dupla.ativa, "pode trocar")
	ver("Caju" in p.tela.alvo.text, "explica a troca"); await aperta(&"trocar"); await calado(); ver(n.dupla.atual() == &"mico", "e o mico")
	ver(await ate(c, p.vila.plano("tavern",n.REDE.x, 2.4), .3, 900), "mico chega a rede %s" % c.position)
	var k := 0
	while not n._na_varanda() and k < 700:
		if n.dupla._controle_mico.escalando: larga(); Input.action_press(&"mover_frente")
		else: empurra(c, p.vila.plano("tavern",n.REDE.x, .5))
		await physics_frame; k += 1
		if k == 60: await foto("4-rede")
	larga(); ver(k < 700, "mico na varanda em %.1f s %s" % [k / 60.0, c.position]); await quadros(20); await foto("5-varanda")
	ver(n.pista() == "varanda", "convite na varanda"); await aperta(); await calado(); ver(n.modo == "equipar" and n.dupla.atual() == &"menino", "dentro, com o menino"); await foto("6-dentro")
	if n.sala == null:
		ver(false, "não entrou na taverna"); quit(1); return
	ver(n.sala.scene_file_path == n.INTERIOR, "interior original")
	for item: StringName in n.COISAS:
		var ponto := n.sala.get_node_or_null("item_" + item) as Marker3D
		var objeto: Node3D = ponto.get_node_or_null(String(item).capitalize()) as Node3D if ponto else null
		var visivel := false
		if objeto:
			for parte: MeshInstance3D in objeto.find_children("*", "MeshInstance3D", true, false):
				if parte.is_visible_in_tree() and parte.mesh != null and parte.mesh.get_surface_count() > 0:
					visivel = true
					break
		ver(visivel, "falta a peça visível na sala: " + item)
	if falhas: quit(1); return
	# Os bancos ficam dos dois lados do corredor central.
	var centro: float = n.sala.global_position.x
	for i: StringName in [&"mochila", &"faixa", &"lanterna", &"corda"]:
		var a: Vector3 = n._marca("item_" + i)
		ver(await ate(m, Vector2(centro, a.z), .28, 500), "corredor para " + i)
		ver(await ate(m, Vector2(a.x, a.z), .9, 500), "ate %s %s" % [i, m.position])
		await aperta(); await calado()
		ver(n.levadas.has(i), "pegou %s" % i)
		ver(await ate(m, Vector2(centro, a.z), .28, 500), "volta ao corredor")
	await foto("7-equipado"); ver("alto" in p.tela.alvo.text, "manda trocar: " + p.tela.alvo.text)
	await aperta(&"trocar"); await calado()
	for i: StringName in n.ALTAS:
		var a: Vector3 = n._marca("item_" + i)
		var frente := Vector2(a.x, a.z - 1.15)
		ver(await ate(c, Vector2(centro, frente.y), .36, 600), "volta pelo corredor")
		ver(await ate(c, frente, .24, 500), "de frente para " + i)
		k = 0
		while n._perto() != i and k < 1500:
			if n.dupla._controle_mico.escalando: larga(); Input.action_press(&"mover_frente")
			else: empurra(c, Vector2(a.x, a.z))
			await physics_frame; k += 1
		larga(); ver(k < 1500, "mico alcanca %s %s" % [i, c.position]); await foto("8-" + i); await aperta(); await calado(); ver(n.levadas.has(i), "pegou %s" % i)
		ver(await ate(c, frente, .32, 500), "desce da estante " + i)
		await quadros(35)
	ver(n.modo == "saida", "tudo pronto"); var s: Vector3 = n._marca("saida")
	ver(await ate(c, Vector2(s.x, s.z), 1.2, 1200), "volta a porta"); await aperta(); await calado(); await quadros(40); ver(n.modo == "pier" and n.dupla.atual() == &"menino", "la fora com o menino"); await foto("9-pier")
	for q: Vector2 in [p.vila.plano("tavern",-4,2),Vector2(98,41),p.vila.plano("dock",-10,4),p.vila.plano("dock",-10,9),p.vila.plano("dock",-9,16.5)]: ver(await ate(m, q, .7, 900), "pier %s, parou em %s" % [q, m.position])
	ver(n.pista() == "barco", "convite do barco %s" % m.position); await foto("10-barco"); var foi := [false]; n.partiu.connect(func() -> void: foi[0] = true)
	await aperta(); await quadros(480); ver(foi[0] and n.modo == "fim", "partiram")
	print("TESTES NOITE %d, falhas %d" % [contas, falhas]); quit(1 if falhas else 0)
