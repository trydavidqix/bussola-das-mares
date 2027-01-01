extends SceneTree
func _initialize():
	iniciar.call_deferred()

func iniciar():
	var cap = load("res://story/bell_tower.gd")
	if not cap:
		quit(1)
		return
	var args = OS.get_cmdline_user_args()
	var onde = "fresta" if args.is_empty() else args[0]
	var c = cap.continuar(self) if onde=="continuar" else null
	if not c: c = cap.abrir(cap.carga_revisao(),self,onde)
	var bagagem = await c.terminou
	await process_frame
	ir_epilogo(bagagem,self)

static func ir_epilogo(bagagem:Dictionary,arvore:SceneTree):
	const EPILOGO = "res://story/epilogue.gd"
	if ResourceLoader.exists(EPILOGO):
		var epilogo = load(EPILOGO)
		if epilogo and epilogo.has_method("abrir"): return epilogo.abrir(bagagem,arvore)
	return null
