extends SceneTree
func _initialize():
	iniciar.call_deferred()

func iniciar():
	var cap = load("res://story/cliffs.gd")
	if not cap:
		quit(1)
		return
	var args = OS.get_cmdline_user_args()
	var onde = "mar" if args.is_empty() else args[0]
	if onde=="continuar" and cap.continuar(self): return
	cap.abrir({},self,onde)
