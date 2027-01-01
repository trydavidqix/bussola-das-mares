extends SceneTree

static func carga():
	var b = preload("res://menu/campaign.gd").equipamento(7)
	b.merge({"tatu":true,"peixe":true,"selo_sol":true,"gaviao":true,"prova_sol":true,"recado_mae":true,"segundo_sonho":true,"plano_pequenos":true})
	return b

func _initialize():
	iniciar.call_deferred()

func iniciar():
	var cap = load("res://story/forge_prison.gd")
	if not cap:
		quit(1)
		return
	var args = OS.get_cmdline_user_args()
	var nome = "corredor" if args.is_empty() else args[0]
	var b = carga()
	if nome=="subsolo":
		var forte = load("res://story/fortress.gd").abrir(b,self,"subsolo")
		b = await forte.terminou
		await process_frame
	else:
		b.merge({"fortaleza_infiltrada":true,"subsolo_torre":true})
	var c = cap.continuar(self) if nome=="continuar" else null
	if not c: c = cap.abrir(b,self,nome)
	var saida = await c.terminou
	await process_frame
	load("res://story/bell_tower.gd").abrir(saida,self,"fresta")
