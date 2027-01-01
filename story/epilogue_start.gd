extends SceneTree

func _initialize():
	iniciar.call_deferred()

func iniciar():
	var cap = load("res://story/epilogue.gd")
	if not cap:
		quit(1)
		return
	var args = OS.get_cmdline_user_args()
	var onde = "mar" if args.is_empty() else args[0]
	if onde=="continuar" and cap.continuar(self): return
	var torre = load("res://story/bell_tower.gd")
	var mochila = torre.carga_revisao()
	mochila.merge({"emblema_encaixado":true,"registro_revelado":true,"elevador_travado":true,
		"pai_livre":true,"livro_salvo":true,"otavio_preso":true,"guerra_evitada":true},true)
	cap.abrir(mochila,self,onde)
