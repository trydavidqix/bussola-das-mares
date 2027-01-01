extends SceneTree
const CAP = preload("res://story/cove.gd")
const MUS = preload("res://music/music.gd")
const BASE = "res://capturas/cove/"
const PAD = {KEY_W:JOY_BUTTON_DPAD_UP, KEY_A:JOY_BUTTON_DPAD_LEFT, KEY_D:JOY_BUTTON_DPAD_RIGHT, KEY_S:JOY_BUTTON_DPAD_DOWN, KEY_E:JOY_BUTTON_X, KEY_Q:JOY_BUTTON_LEFT_SHOULDER, KEY_SHIFT:JOY_BUTTON_B, KEY_R:JOY_BUTTON_RIGHT_STICK}
var args = OS.get_cmdline_user_args()
var pad = "pad" in args
var erros = "erros" in args
var fotos = "fotos" in args
var teclas = []
var registro = []
var vistas = {}
var falas = []
var saiu = false
var sustos = 0
var recuos = 0
var carga = {}
var c
var n = 0
var duracao = 0
var minimo = INF
var pico = 0
var pior_quadro = ""
var desenhados = 0
var lentos = 0
var base = 0
var bloco = 0
var anterior = 0
var estado = ""
var comandos = 0
var ausentes = []

func _initialize():
	iniciar.call_deferred()

func iniciar():
	var entrada = preload("res://menu/campaign.gd").equipamento(7)
	entrada.merge({"peixe":true,"teste":{"carga":[1,2,3]}})
	SomDaCena.instancia.pedido.connect(func(id,_p,r):
		if r=="ausente": ausentes.append(id))
	if "vizinhanca" in args:
		var sonho = load("res://story/first_dream.gd").abrir(entrada,self,"despertar")
		entrada = await sonho.terminou
		print("RECEBEU ",entrada)
		await process_frame
	var onde = "descida"
	for arg in args:
		if arg in CAP.INICIO: onde = arg
	c = CAP.abrir(entrada,self,onde)
	conectar()
	while n<14500 and not saiu:
		await physics_frame
		n+=1
		medir()
		if c.trecho not in registro:
			registro.append(c.trecho)
			if "salvar" in args and c.trecho in CAP.INICIO:
				comandar([])
				await process_frame
				var atual = c.trecho
				var antes = c.bagagem.duplicate(true)
				sustos += c.sustos
				recuos += c.recuos
				c = CAP.continuar(self)
				var ponto = CAP.INICIO[atual]
				if not c or c.trecho!=atual or c.bagagem!=antes or c.j.position.distance_to(c.solo(ponto[0],ponto[1]))>.05:
					print("FALHA RETOMADA ",atual)
					quit(1)
					return
				conectar()
				print("RETOMOU ",atual," ",c.j.position)
				continue
		if c.fala>=0 and c.fala not in falas: falas.append(c.fala)
		var momento = c.trecho
		if c.fala>=0: momento = "fala%02d"%c.fala
		elif not c.tomada.is_empty(): momento = c.tomada
		elif c.trecho=="passos" and c.medo>.1: momento = "susto"
		elif c.trecho=="atalho" and c.j.position.x<4.2: momento = "tunel"
		elif c.trecho=="barco" and c.ocupado: momento = "embarque"
		elif c.trecho=="descida" and c.j.position.x<45: momento = "praia"
		if momento!=estado:
			estado = momento
			duracao = 0
		duracao+=1
		if n%300==0: print(n," ",estado," ",c.j.position," -> ",c.alvo," ",c.tela.alvo.text)
		if duracao>780:
			print("TRAVOU ",estado," ",c.j.position," ",c.m.position," ",c.j.estado," ",teclas)
			break
		var espera = {
			"susto":45, "passos":80, "fruta":5, "medalhao":110, "escalada":73, "embarque":93,
			"tunel":76, "atalho":29, "impacto":9, "parede":18, "rolar":20, "barco":24,
			"caixas":29, "pedra":18, "bau":30, "soltar":42, "levantar":53, "oferta":58,
			"abrir":108, "transformacao":49, "toca":29, "forma":5, "fala05":55
		}.get(estado,39 if c.fala>=0 else 9)
		if fotos and not vistas.has(estado) and duracao>=espera:
			vistas[estado] = true
			foto(estado)
		# A visão só orienta as teclas. Todo deslocamento passa pelo controle do jogo.
		var a = []
		var toque = n%13==0
		if not c.ocupado and duracao>=3:
			match c.trecho:
				"corda":
					if erros and duracao==5: a.append(KEY_E)
					if toque and duracao>15: a.append(KEY_Q)
				"empurrao":
					if toque and duracao>16: a.append(KEY_E)
				"subir":
					if duracao>15: a.append(KEY_W)
				_:
					var v = (c.alvo-c.j.position).rotated(Vector3.UP,-c.lente.rotation.y)
					var distancia = Vector2(v.x,v.z).length()
					if c.em_tatu:
						if not erros or duracao>23: a.append(KEY_G)
					if distancia>.46 or c.em_tatu:
						if distancia>1.5 and c.trecho not in ["passos","fruta"] and not c.em_tatu: a.append(KEY_SHIFT)
						if absf(v.x)>absf(v.z)*.414: a.append(KEY_D if v.x>0 else KEY_A)
						if absf(v.z)>absf(v.x)*.414: a.append(KEY_S if v.z>0 else KEY_W)
					elif toque and duracao>9: a.append(KEY_Q if c.trecho=="pedra" else KEY_E)
					if erros and c.trecho=="passos" and c.sustos==0: a.append(KEY_SHIFT)
					if erros and c.trecho=="descida" and duracao==5: a.append_array([KEY_Q,KEY_E])
					if "recuar" in args and c.trecho=="tabuas" and c.recuos==0: a=[KEY_R]
		comandar(a)
	comandar([])
	sustos += c.sustos
	recuos += c.recuos
	var ok = saiu and ausentes.is_empty() and carga.get("teste",{})=={"carga":[1,2,3]}
	for chave in ["amuleto_sonhos","peixe","relogio","marca_pai","tatu","carta_molhada","selo_dourado"]:
		if not carga.get(chave,false): ok = false
	if carga.has("selo_sol"): ok = false
	for chave in entrada:
		if carga.get(chave)!=entrada[chave]: ok = false
	if "salvar" in args and registro.slice(0,CAP.INICIO.size())!=CAP.INICIO.keys(): ok=false
	if onde=="descida":
		if falas!=range(17) or entrada.has("tatu") or (erros and not sustos): ok = false
		if recuos!=(1 if "recuar" in args else 0): ok = false
	print("MEDIA ",(n-60)*1000000./maxi(1,anterior-base)," min_60 ",minimo," blocos_lentos ",lentos," pico_ms ",pico/1000.," em ",pior_quadro," desenhados ",Engine.get_frames_drawn()-desenhados)
	print("FINAL ",ok," pad ",pad," quadros ",n," eventos ",comandos," sustos ",sustos," recuos ",recuos," falas ",falas," sons_ausentes ",ausentes)
	print("BAGAGEM ",carga)
	if fotos and saiu: await foto("fim")
	if "vizinhanca" in args and saiu:
		await process_frame
		var prox = load("res://story/cliffs.gd").abrir(carga,self,"mar")
		await physics_frame
		if prox.bagagem!=carga or prox.trecho!="mar": ok=false
		print("FALESIAS ",prox.trecho," ",prox.bagagem)
	await limpar()
	quit(0 if ok else 1)

func conectar():
	c.partiu.connect(func(b): saiu = true; carga = b)

func medir():
	var t = Time.get_ticks_usec()
	if n==60:
		base=t
		desenhados=Engine.get_frames_drawn()
	if n>60:
		if t-anterior>pico:
			pico = t-anterior
			pior_quadro = str(estado," ",n)
		if n%60==0:
			minimo = minf(minimo,60000000./(t-bloco))
			if t-bloco>1000000:
				lentos+=1
				print("BLOCO LENTO ",n," ",c.trecho," ",(t-bloco)/1000.)
	if n%60==0: bloco=t
	anterior=t

func comandar(a):
	for k in teclas:
		if k not in a: evento(k,false)
	for k in a:
		if k not in teclas: evento(k,true)
	teclas=a
	Input.flush_buffered_events()

func evento(k,pressionada):
	comandos+=1
	var e
	if pad and k==KEY_G:
		e = InputEventJoypadMotion.new()
		e.axis = JOY_AXIS_TRIGGER_RIGHT
		e.axis_value = 1. if pressionada else 0.
	elif pad:
		e = InputEventJoypadButton.new()
		e.button_index = PAD[k]
		e.pressed = pressionada
	else:
		e = InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = pressionada
	Input.parse_input_event(e)

func foto(nome):
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(BASE+"fotos/"))
	var resultado = root.get_texture().get_image().save_jpg(BASE+"fotos/"+nome+".jpg",.96)
	if resultado!=OK: push_error("Sem foto de "+nome)

func limpar():
	current_scene.queue_free()
	SomDaCena.limpar()
	MUS.limpar()
	for k in 232:
		await process_frame
		OS.delay_msec(4)
