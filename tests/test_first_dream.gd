extends SceneTree
## Partida por eventos de teclado. Só lê a posição e a etapa do jogador.
var jogo: Node3D
var h: Node
var visitadas: Array[String] = []
var apertadas: Array[Key] = []
var capturas := {}
var fotos := "--fotos" in OS.get_cmdline_user_args()
var pular := "--pular" in OS.get_cmdline_user_args()
var erros := 0
var fim := false
var mochila := {"amuleto_sonhos":true,"lanterna":true,"mochila":true,"frutas":2}
var tempo := 0.
var na_tora := false
var apagou := false
var respondeu := false
var medir_fps := "--medir" in OS.get_cmdline_user_args()
var quadros := {}
var ultimo := 0
var rnd := RandomNumberGenerator.new()
var variante := 0
var desvio := 0.
var espera := .42
var curva := -7.
var andando := false
var eventos := 0
var anterior := Transform3D.IDENTITY
var fov_anterior := 0.
var transparente := false
var pulos := 0
var salto_max := .0
var angulo_max := .0
var zoom_max := .0
var pior := ""
var angulo_pior := ""

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--semente="): variante = int(arg.get_slice("=",1))
	if variante:
		rnd.seed = variante
		desvio = rnd.randf_range(-.24,.24)
		espera = rnd.randf_range(.27,.96)
		curva = rnd.randf_range(-7.3,-5.7)
		print("SEMENTE ",variante," eixo ",desvio," curva ",curva," resposta ",espera)
	partida.call_deferred()

func conferir(ok: bool, nome: String) -> void:
	if not ok:
		erros += 1
		print("FALHA ",nome)
	else: print("OK ",nome)

func tecla(k: Key, pressionar: bool) -> void:
	if apertadas.has(k)==pressionar: return
	if pressionar: apertadas.append(k)
	else: apertadas.erase(k)
	if "--pad" in OS.get_cmdline_user_args():
		var e
		if k in [KEY_A,KEY_D,KEY_S,KEY_W]:
			e=InputEventJoypadMotion.new()
			e.axis=JOY_AXIS_LEFT_X if k in [KEY_A,KEY_D] else JOY_AXIS_LEFT_Y
			e.axis_value=(-1. if k in [KEY_A,KEY_W] else 1.) if pressionar else 0.
		else:
			e=InputEventJoypadButton.new()
			e.button_index=JOY_BUTTON_X if k==KEY_E else JOY_BUTTON_B
			e.pressed=pressionar
		eventos += 1
		Input.parse_input_event(e)
		Input.flush_buffered_events()
		return
	var evento := InputEventKey.new()
	evento.physical_keycode = k
	evento.keycode = k
	evento.pressed = pressionar
	eventos += 1
	Input.parse_input_event(evento)
	Input.flush_buffered_events()

func passo(x: float,z: float) -> void:
	var entrada := Vector2(x,z).normalized().rotated(jogo.camera.rotation.y)
	tecla(KEY_W,entrada.y<-.38)
	tecla(KEY_S,entrada.y>.38)
	tecla(KEY_A,entrada.x<-.38)
	tecla(KEY_D,entrada.x>.38)
	tecla(KEY_SHIFT,absf(z)+absf(x)>.1 and not andando)

func renderizado() -> void:
	var agora := Time.get_ticks_usec()
	if ultimo:
		if not quadros.has(h.etapa): quadros[h.etapa] = []
		quadros[h.etapa].append((agora-ultimo)/1000.)
	ultimo = agora

func custos() -> void:
	RenderingServer.frame_post_draw.disconnect(renderizado)
	var todos := []
	var baixa := INF
	var trecho := ""
	var demorado := ""
	var duracao := .0
	for etapa: String in quadros:
		var ms: Array = quadros[etapa]
		ms.sort()
		todos.append_array(ms)
		print("MEDIA ",etapa," ",1000.*ms.size()/ms.reduce(func(acc,x): return acc+x,0.))
		var mediana := 1000./float(ms[ms.size()/2])
		if mediana<baixa:
			baixa = mediana
			trecho = etapa
		if ms.back()>duracao:
			duracao = ms.back()
			demorado = etapa
		print("JOGANDO %s %d quadros mediana %.2f fps p95 %.2f ms longo %.2f ms" % [etapa,ms.size(),mediana,ms[floori(.95*ms.size())],ms.back()])
	conferir(quadros.size()==visitadas.size(),"mediu todas as etapas")
	if todos.is_empty(): return
	todos.sort()
	print("PARTIDA %d quadros mediana %.2f fps pior mediana %s %.2f fps p95 %.2f ms quadro longo %s %.2f ms" % [todos.size(),1000./float(todos[todos.size()/2]),trecho,baixa,todos[floori(.95*todos.size())],demorado,duracao])

func observar() -> void:
	var cam := root.get_camera_3d()
	var claro: bool = h.tela.preto.color.a<.975
	var atual := cam.global_transform
	if transparente and claro:
		var dist := anterior.origin.distance_to(atual.origin)
		var angulo := rad_to_deg(anterior.basis.get_rotation_quaternion().angle_to(atual.basis.get_rotation_quaternion()))
		var zoom := absf(fov_anterior-cam.fov)
		if dist>salto_max:
			salto_max = dist
			pior = "%s/%.2f" % [h.etapa,h.tempo]
		if angulo>angulo_max:
			angulo_max = angulo
			angulo_pior = "%s/%.2f" % [h.etapa,h.tempo]
		zoom_max = maxf(zoom_max,zoom)
		if dist>.54 or angulo>12. or zoom>4.:
			if pulos<10: print("CORTE %s %.3f distancia %.3f angulo %.2f fov %.1f" % [h.etapa,h.tempo,dist,angulo,zoom])
			pulos += 1
	anterior = atual
	fov_anterior = cam.fov
	transparente = claro

func foto(id: String) -> void:
	if not fotos or capturas.has(id): return
	capturas[id] = true
	var img := root.get_texture().get_image()
	if img.save_jpg(OS.get_environment("SAIDA")+"/jogo-"+id+".jpg",.95)!=OK: erros += 1

func destino(b: Dictionary) -> void:
	conferir(b==mochila,"mesmos itens na saída")
	fim = true

func partida() -> void:
	print("RESOLUCAO ",root.size)
	h = preload("res://story/first_dream.gd").abrir(mochila,self)
	jogo = h.mundo
	h.terminou.connect(destino)
	for i in 60:
		await physics_frame
	if medir_fps: RenderingServer.frame_post_draw.connect(renderizado)
	foto("01-olhos")
	for i in 5100:
		await physics_frame
		var p: Vector3 = h.j.position
		var t: float = h.tempo
		observar()
		andando = false
		if not visitadas.has(h.etapa): visitadas.append(h.etapa)
		tecla(KEY_E,false)
		tecla(KEY_ESCAPE,pular and h.em_cena and t>.42 and t<.48)
		match h.etapa:
			"olhos":
				var rumo := Vector2(desvio*6.-p.x,23.-p.z)
				passo(rumo.x*2.,rumo.y)
				if p.z<24.75 and Vector2(p.x,p.z-23.).length()<2.02: tecla(KEY_E,true)
			"subida","trilha","chuva","voz":
				var alvo := desvio
				if variante:
					andando = (p.z>16. and p.z<18.+variante%4) or (p.z< -18. and p.z> -19.-variante%3)
					if p.z>8.: alvo += 1.15*sin(p.z*.59+variante)*smoothstep(8.,11.,p.z)
				if p.z>4.5 and p.z<12.: alvo = jogo.solo.caminho(p.z-.6)
				if p.z< -4.: alvo = minf(6.,(-p.z-4.)*.52)+desvio
				if h.etapa=="voz" and t>espera and not respondeu:
					tecla(KEY_E,true)
					respondeu = true
				var x := clampf((alvo-p.x)*.96,-1.,1.)
				passo(x,-1.)
				if p.z<.28 and p.z>-.28 and p.y>.45 and h.j.is_on_floor(): na_tora = true
				if h.etapa=="subida" and p.z<18.: foto("02-fetos")
				if h.etapa=="trilha" and p.z<7.: foto("03-lama")
				if h.etapa=="trilha" and p.z<4.2: foto("04-ponte")
				if h.etapa=="chuva" and t>2.: foto("05-chuva")
				if h.etapa=="voz" and t>.88:
					apagou = jogo.chao.get_shader_parameter("apagou")>.99
					foto("06-voz")
			_:
				passo(0.,0.)
				if h.etapa=="reflexo" and t>1.82: foto("02-reflexo")
				if h.etapa=="vista" and t>3.1: foto("03-mirante")
				if h.etapa=="encontro" and t>1.16: foto("07-inicio")
				if h.etapa=="encontro" and t>1.95: foto("07-focinho")
				if h.etapa=="encontro" and t>3.84: foto("08-acolher")
				if h.etapa=="forja" and t>.95: foto("09-inicio")
				if h.etapa=="forja" and t>2.65: foto("09-forja")
				if h.etapa=="forja" and t>4.42: foto("09-fim")
				if h.etapa=="abrigo" and t>1.99: foto("10-abrigo")
				if h.etapa=="abrigo" and t>5.09: foto("10-meio")
				if h.etapa=="abrigo" and t>7.38: foto("11-acordou")
				if h.etapa=="abrigo" and t>9.62: foto("11-fim")
				if h.etapa=="fim" and t==0.:
					for k in 100: await physics_frame
					foto("12-fim")
					break
		if i%240==0: print(i," ",h.etapa," ",p," estado ",h.j.estado)
		if t>22. and not h.em_cena: break
	passo(0.,0.)
	tecla(KEY_E,false)
	tecla(KEY_ESCAPE,false)
	if medir_fps: custos()
	print("CAMERA %d saltos, maior %.3f m em %s, giro %.2f em %s, zoom %.2f, teclas %d" % [pulos,salto_max,pior,angulo_max,angulo_pior,zoom_max,eventos])
	conferir(visitadas==["olhos","reflexo","subida","vista","trilha","chuva","voz","encontro","forja","abrigo","fim"],"ordem "+str(visitadas))
	conferir(na_tora,"cruzou no tronco")
	conferir(apagou and respondeu and h.eco.resposta>0.,"chuva e resposta")
	if pular: conferir(Engine.get_physics_frames()<2050,"Esc abreviou as cenas")
	conferir(h.som.pulsos>=2 and AudioServer.get_bus_index(h.som.bus)>=0 and h.som.stream.get_length()>1.5,"chamado espacial")
	conferir(fim,"sinal final")
	conferir(not fotos or capturas.size()==19,"capturas previstas")
	conferir(eventos>0 and apertadas.is_empty(),"teclas soltas")
	for k in 540:
		await physics_frame
		if current_scene and current_scene.name=="Menu": break
	conferir(current_scene!=null and current_scene.name=="Menu","volta ao menu")
	if current_scene and current_scene.name=="Menu":
		for i in 90000:
			if current_scene.caixa.visible and current_scene.continuar.has_focus(): break
			if i%10==0: OS.delay_msec(2)
			await process_frame
		conferir(current_scene.continuar.has_focus(),"Continuar disponível")
	if current_scene: current_scene.queue_free()
	await process_frame
	await process_frame
	if erros==0: print("VALE_OK partida", " com Esc" if pular else " integral")
	quit(0 if erros==0 else 1)
