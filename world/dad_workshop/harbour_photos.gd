extends "res://world/dad_workshop/shared_photos.gd"
## --resolution 1920x1080 --script res://world/dad_workshop/harbour_photos.gd -- <pasta> [medir]
const VISTAS=preload("res://world/village/photos.gd").VISTAS
var cam:Camera3D
var porto:Node3D
var ceu:=preload("res://wildlife/sky/time_of_day.gd").new()

func executar() -> void:
	root.size=Vector2i(1920,1080)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	pasta=OS.get_cmdline_user_args()[0]
	porto=preload("res://world/harbour.tscn").instantiate()
	root.add_child(porto)
	cam=Camera3D.new()
	cam.far=1500
	root.add_child(cam)
	cam.current=true
	for i in 12: await process_frame
	if "medir" in OS.get_cmdline_user_args():
		for nome in ["porto-geral","taverna","casa-do-menino"]:
			olhar(nome)
			for h in [0.,2.]:
				ceu.hora(porto,h)
				await medir(nome,h)
		quit()
		return
	olhar("forja")
	await foto("fachada")
	for h in [0.,1.,2.]:
		ceu.hora(porto,h)
		for nome in ["porto-geral","taverna","casa-do-menino"]:
			olhar(nome)
			var id:String={"porto-geral":"porto","casa-do-menino":"casa","taverna":"taverna"}[nome]
			await foto(id+"-"+["dia","entardecer","noite"][int(h)])
	porto.vila.mudar(true)
	cam.current=true
	olhar("quarto",porto.vila.origem_quarto)
	await foto("quarto-noite")
	ceu.hora(porto,0.)
	quit()

func olhar(id:String,origem:=Vector3.ZERO) -> void:
	var v:Array=VISTAS[id]
	cam.fov=v[2]
	cam.position=origem+Vector3(v[0][0],v[0][1],v[0][2])
	cam.look_at(origem+Vector3(v[1][0],v[1][1],v[1][2]))
	cam.reset_physics_interpolation()

