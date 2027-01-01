extends SceneTree

func _initialize():
	iniciar.call_deferred()

func iniciar():
	var cap = load("res://story/giant_workshop.gd")
	if not cap:
		quit(1)
		return
	var args = OS.get_cmdline_user_args()
	var onde = "cabana" if args.is_empty() else args[0]
	if onde=="continuar":
		var salvo = cap.continuar(self)
		if salvo:
			if "verificar" in args: verificar(salvo)
			return
	var carga = preload("res://menu/campaign.gd").equipamento(7)
	carga.merge({"tatu":true,"peixe":true})
	if onde=="recado":
		var anterior = load("res://story/cliffs.gd").abrir(carga,self,"recado")
		carga = await anterior.recado_enviado
		await process_frame
		onde = "cabana"
	else:
		carga.merge({"selo_sol":true,"gaviao":true,"prova_sol":true,"recado_mae":true})
	var inicio = cap.abrir(carga,self,onde)
	if "verificar" in args: verificar(inicio)

func verificar(c):
	print("ABRIU ",c.trecho," ",c.bagagem)
	if c.trecho=="cabana":
		while c.tempo<.5: await physics_frame
		if c.oficina.visible or not c.lembranca.cabana.visible or c.tela.preto.color.a>.01:
			push_error("A cabana ficou encoberta")
			quit(1)
			return
		while c.trecho=="cabana": await physics_frame
		var inicio = c.lente.transform
		await physics_frame
		if not c.oficina.visible or c.lembranca.cabana.visible or not c.lente.transform.is_equal_approx(inicio):
			push_error("Salto de câmera na entrada da mesa")
			quit(1)
			return
		print("TRANSICAO cabana -> mesa OK")
	for i in 12: await process_frame
	c.queue_free()
	SomDaCena.limpar()
	preload("res://music/music.gd").limpar()
	# Aguarda as duas passagens de áudio se a prova terminar entre faixas.
	for i in 230:
		await process_frame
		OS.delay_msec(6)
	quit()
