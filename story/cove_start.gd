extends SceneTree

func _initialize():
	iniciar.call_deferred()

func iniciar():
	var cap = preload("res://story/cove.gd")
	var args = OS.get_cmdline_user_args()
	var onde = "descida" if args.is_empty() else args[0]
	var atual = cap.continuar(self) if onde=="continuar" else null
	var carga = preload("res://menu/campaign.gd").equipamento(7)
	carga.peixe = true
	if onde=="despertar":
		var anterior = load("res://story/first_dream.gd").abrir(carga,self,"despertar")
		carga = await anterior.terminou
		await process_frame
	if not atual: atual = cap.abrir(carga,self,onde)
	if "seguir" in args:
		var final = await atual.partiu
		await process_frame
		load("res://story/cliffs.gd").abrir(final,self,"mar")
