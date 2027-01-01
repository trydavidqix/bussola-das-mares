extends "res://world/dad_workshop/shared_photos.gd"
var o
var cam:Camera3D

func executar() -> void:
	root.size=Vector2i(1920,1080)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	pasta=OS.get_cmdline_user_args()[0]
	o=preload("res://world/dad_workshop/workshop.tscn").instantiate()
	root.add_child(o)
	await esperar(16)
	cam=Camera3D.new()
	cam.far=96.
	o.sala.add_child(cam)
	cam.environment=o.sala.ambiente
	if "medir" in OS.get_cmdline_user_args():
		o.entrar(o.porto)
		for a in [false,true]:
			o.revirada(a)
			geral()
			await medir("oficina",float(a))
		o.sair()
		quit()
		return
	await foto("rua")
	Input.action_press("agir")
	await esperar(2)
	Input.action_release("agir")
	await esperar(55)
	await foto("porta")
	await esperar(122)
	await foto("abrindo")
	await esperar(110)
	await foto("entrada")
	Input.action_press("mover_esquerda")
	await esperar(39)
	Input.action_release("mover_esquerda")
	Input.action_press("mover_frente")
	await esperar(14)
	Input.action_release("mover_frente")
	await esperar(39)
	geral()
	await foto("sala-em-ordem")
	olhar(Vector3(3.994,2.017,2.918),Vector3(-1.486,1.315,-1.809),55.)
	await foto("oficina")
	olhar(Vector3(2.74,1.97,-1.62),Vector3(-3.59,1.37,.13),61.)
	await foto("janela")
	olhar(Vector3(-.25,1.76,1.35),Vector3(-2.51,1.28,-2.31),44.)
	await foto("fornalha")
	o.revirada(true)
	geral()
	await foto("sala-revirada")
	olhar(Vector3(3.994,2.017,2.918),Vector3(-1.486,1.315,-1.809),55.)
	await foto("rastro")
	o.sala.camera.current=true
	for i in 2:
		var b:Vector3=[Vector3(1.65,.025,-1.498),Vector3(-2.16,.025,.44)][i]
		var m:Vector3=[Vector3(.961,.026,-1.24),Vector3(-2.236,.03,1.23)][i]
		o.dupla.colocar(o.dupla.menino,o.sala.to_global(b),-.36 if i==0 else 1.63)
		o.dupla.colocar(o.dupla.mico,o.sala.to_global(m),0.)
		await esperar(24)
		await foto("busca-"+str(i+1))
		o.aproximar(o.MARCAS[i])
		await esperar(96)
		await foto("achado-menino" if i==0 else "achado-mico")
		o.afastar()
		await esperar(90)
	o.sair()
	quit()

func geral() -> void:
	olhar(Vector3(.82,2.491,3.304),Vector3(-.226,.873,-1.445),65.)
func olhar(de:Vector3,para:Vector3,fov:float) -> void:
	cam.current=true
	cam.fov=fov
	cam.position=de
	cam.look_at(o.sala.to_global(para))
	cam.reset_physics_interpolation()
func esperar(n:int) -> void:
	for i in n: await physics_frame

