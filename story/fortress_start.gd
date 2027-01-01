extends SceneTree

func _initialize():
	iniciar.call_deferred()

static func carga():
	var b = preload("res://menu/campaign.gd").equipamento(7)
	b.merge({"tatu":true,"peixe":true,"selo_sol":true,"gaviao":true,"prova_sol":true,"recado_mae":true})
	return b

func iniciar():
	var cap = load("res://story/fortress.gd")
	if not cap:
		quit(1)
		return
	var args = OS.get_cmdline_user_args()
	var onde = "bruma" if args.is_empty() else args[0]
	if onde=="continuar":
		var salvo = cap.continuar(self)
		if salvo:
			seguir(salvo)
			return
	var b = carga()
	if onde=="plano":
		var oficina = load("res://story/giant_workshop.gd").abrir(b,self,"plano")
		b = await oficina.terminou
		await process_frame
	else:
		b.merge({"segundo_sonho":true,"plano_pequenos":true})
	seguir(cap.abrir(b,self,onde))

static func seguir(torre):
	var arvore = torre.get_tree()
	var b = await torre.terminou
	var caminho = "res://story/forge_prison.gd"
	if not ResourceLoader.exists(caminho): return
	await arvore.process_frame
	torre.tela.objetivo("Subsolos da Torre  ·  E / X   Seguir para a forja-prisão")
	while not Input.is_action_just_pressed("ft_acao"): await arvore.physics_frame
	await arvore.process_frame
	load(caminho).abrir(b,arvore)
