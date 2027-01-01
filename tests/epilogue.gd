extends SceneTree

const DIR = "res://capturas/epilogue/"
const CAP = preload("res://story/epilogue.gd")
const TORRE = preload("res://story/bell_tower.gd")
const BOTOES = {KEY_W:JOY_BUTTON_DPAD_UP,KEY_A:JOY_BUTTON_DPAD_LEFT,KEY_S:JOY_BUTTON_DPAD_DOWN,KEY_D:JOY_BUTTON_DPAD_RIGHT,KEY_E:JOY_BUTTON_X,KEY_SHIFT:JOY_BUTTON_B,KEY_Q:JOY_BUTTON_LEFT_SHOULDER,KEY_R:JOY_BUTTON_RIGHT_STICK,KEY_M:JOY_BUTTON_Y}
var args = OS.get_cmdline_user_args()
var pad = "pad" in args
var foto = "foto" in args
var retomar = "salvar" in args
var baile = "direto" not in args
var antes = []
var feitas = {}
var pontos = {}
var falas = {}
var c
var n = 0
var duracao = 0
var estado = ""
var rota_sala = 0
var enviado = false
var minimo = INF
var pico = 0
var base = 0
var ultimo = 0
var bloco = 0
var lentos = 0
var carga = {}
var salvo = {}
var ruim = false
var entrada = "mar"
var socorros = 0
var mergulho = false
var visitas = []
var passos = 0
var fotos_pendentes = 0

func _initialize():
	iniciar.call_deferred()

func conferir(ok,texto):
	if not ok:
		print("FALHA ",texto)
		ruim = true

func iniciar():
	for a in args:
		if a in CAP.INICIO: entrada = a
	carga = TORRE.carga_revisao()
	carga["teste"] = {"itens":["eco",15]}
	if "campanha" in args: set_meta("campanha",func(e): salvo = e)
	if "torre" in args:
		var fim = TORRE.abrir(carga,self,"fim")
		carga = await fim.justica_feita
		await process_frame
		print("TORRE ",carga)
	else: carga.merge({"pai_livre":true,"otavio_preso":true,"livro_salvo":true,"guerra_evitada":true})
	c = CAP.abrir(carga,self,entrada)
	ligar()
	while n<7900 and not ruim:
		await physics_frame
		n+=1
		medir()
		if c.fala>=0: falas[c.fala] = true
		if c.etapa in ["taverna","pier","livre"] and c.m.estado!=Companheiro.Estado.NAS_COSTAS:
			conferir(c.m.collision_mask!=0,"colisão de Caju após "+c.etapa)
		if not pontos.has(c.trecho):
			pontos[c.trecho] = true
			if retomar:
				soltar()
				var nome = c.trecho
				var mala = c.bagagem.duplicate(true)
				if "campanha" in args:
					var e = salvo.epilogo
					c = CAP.abrir(e.bagagem,self,e.trecho)
				else:
					c = CAP.continuar(self)
				conferir(c and c.trecho==nome and c.bagagem==mala,"retomada "+nome)
				if ruim: break
				ligar()
				print("RETOMOU ",nome," ",c.j.position)
				continue
		var id = c.etapa+str(c.rota)+"_"+str(rota_sala)
		if id!=estado:
			estado = id
			duracao = 0
		duracao+=1
		if duracao>1320:
			print("TRAVOU ",estado," ",c.j.position," ",c.j.estado," ",c.alvo," ",c.perto)
			ruim = true
			break
		if n%140==0: print(n," ",estado," ",c.j.position," ",c.tela.alvo.text," ",c.perto)
		if foto: fotografar()
		var teclas = []
		if c.etapa in ["vila","pier"] and duracao>2:
			if "agua" in args and c.etapa=="vila" and c.socorros==0:
				teclas.append(KEY_D)
				mergulho = true
			else:
				socorros = c.socorros
				conduzir(c.alvo,teclas,true)
		if c.etapa=="taverna": mesa(teclas)
		if c.etapa=="livre" and duracao>54: break
		apertar(teclas)
	soltar()
	relatar()
	if entrada=="mar":
		conferir(falas.size()==(16 if baile else 12),"falas "+str(falas))
		conferir(pontos.size()==(12 if baile else 11),"pontos "+str(pontos))
		conferir(c.bagagem.get("baile",false)==baile,"opção do baile")
		conferir(c.bagagem.get("falou_vovo",false) and c.bagagem.get("falou_vovo_cozinheira",false),"avós")
		conferir(c.bagagem.get("barco_rebocado",false),"reboque")
		if "agua" in args: conferir(mergulho and socorros==1,"resgate")
		for chave in carga:
			if chave!="espada": conferir(c.bagagem.get(chave)==carga[chave],"perdeu "+chave)
		conferir(carga.espada and not carga.has("modo_livre"),"entrada modificada")
		conferir(enviado,"sinal final")
	conferir(c.etapa=="livre" and c.j.is_physics_processing(),"saída livre")
	for k in CAP.PRESENTES: conferir(c.bagagem.get(k)==CAP.PRESENTES[k],k)
	print("FINAL ",args," ",n," quadros, falas ",falas.size()," pontos ",pontos.size()," fotos ",feitas.size()," socorros ",socorros," teclas ",passos)
	while fotos_pendentes>0: await process_frame
	if foto and entrada=="mar" and baile: conferir(feitas.size()==32,"fotos")
	print("PROVA ","FALHOU" if ruim else "OK")
	await encerrar()
	quit(1 if ruim else 0)

func encerrar():
	current_scene.queue_free()
	SomDaCena.limpar()
	preload("res://music/music.gd").limpar()
	# O autoload espera até 90 quadros antes de iniciar os 90 de saída.
	for i in 214:
		await process_frame
		OS.delay_msec(4)

func ligar():
	c.mundo_livre.connect(func(b): enviado = b.get("modo_livre",false) and b.get("bussola_livre",false))

func mesa(teclas):
	var roteiro = [Vector3(-2.87,0,2.1),Vector3(-3.85,0,1.58),Vector3(-3.85,0,-.52),Vector3(-3.85,0,2.34),Vector3(0,0,2.35)]
	if baile:
		roteiro.append(Vector3(2.84,0,2.12))
		if pad:
			roteiro.append_array([Vector3(3.84,0,1.78),Vector3(3.84,0,-.53),Vector3(3.84,0,2.28)])
		roteiro.append(Vector3(0,0,2.31))
	roteiro.append(Vector3(0,0,5.63))
	if rota_sala>=roteiro.size(): return
	var alvo = c.sala.to_global(roteiro[rota_sala])
	var interagir = rota_sala in [0,2] or (baile and rota_sala==(7 if pad else 5)) or rota_sala==roteiro.size()-1
	if conduzir(alvo,teclas,interagir) and (not interagir or KEY_E in teclas):
		rota_sala+=1

func conduzir(alvo,teclas,interagir):
	var d = alvo-c.j.position
	var cam = c.j.referencia_camera
	var v = Vector2(d.x,d.z).rotated(atan2(cam.global_basis.z.x,cam.global_basis.z.z))
	if v.length()<.22:
		if interagir and n%12==0 and c.j.is_on_floor(): teclas.append(KEY_E)
		return true
	if "correr" in args and v.length()>1.4: teclas.append(KEY_SHIFT)
	if absf(v.x)>absf(v.y)*.414: teclas.append(KEY_D if v.x>0 else KEY_A)
	if absf(v.y)>absf(v.x)*.414: teclas.append(KEY_S if v.y>0 else KEY_W)
	return false

func apertar(teclas):
	for k in antes:
		if k not in teclas: evento(k,false)
	for k in teclas:
		if k not in antes: evento(k,true)
	antes = teclas
	Input.flush_buffered_events()

func soltar():
	apertar([])

func evento(k,pressionada):
	var e
	if pad:
		e = InputEventJoypadButton.new()
		e.button_index = BOTOES[k]
	else:
		e = InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
	e.pressed = pressionada
	Input.parse_input_event(e)
	if pressionada: passos+=1

func relatar():
	if DisplayServer.get_name()=="headless": return
	print("MEDIA ",(n-60)*1000000./maxi(1,ultimo-base)," MINIMO ",minimo," blocos abaixo de 60 ",lentos," pico_ms ",pico/1000.)

func medir():
	if DisplayServer.get_name()=="headless": return
	var t = Time.get_ticks_usec()
	if n==60: base=t
	if n>60:
		pico = maxi(pico,t-ultimo)
		if n%60==0:
			minimo = minf(minimo,60000000./(t-bloco))
			if t-bloco>1000000:
				lentos+=1
				print("BLOCO LENTO ",n," ",c.etapa," ",(t-bloco)/1000.)
	if n%60==0: bloco=t
	ultimo=t

func fotografar():
	var nome = ""
	var t = c.tempo
	match c.etapa:
		"mar": nome = "01-familia" if t>1.8 else ""
		"porto": nome = "03-aprendiz" if t>4. else ("02-pescador" if t>1.3 else "")
		"reboque": nome = "04-reboque" if t>1.5 else ""
		"chegada":
			if t>7.23: nome = "07-caju"
			elif t>4.7: nome = "06-avo"
			elif t>1.42: nome = "05-vovo"
		"vila":
			if c.rota==0 and t>.48: nome = "08-desembarque"
			if c.rota==4 and duracao>13: nome = "09-taverna"
		"ceia": nome = "11-ceia" if t>2.65 else ("10-acai" if t>1. else "")
		"taverna":
			if t>.41: nome = "12-sala"
		"conversa":
			if t>1.: nome = "13-vovo" if c.fala==2 else "14-avo"
		"baile":
			if t>13.37: nome = "19-riso"
			elif t>10.9: nome = "18-aposta"
			elif t>7.34: nome = "17-baile"
			elif t>3.74: nome = "16-mae"
			elif t>1.: nome = "15-pergunta"
		"pier":
			if c.rota==0 and t>.42: nome = "20-caminho"
			if c.rota==4 and duracao>40: nome = "21-pier"
		"bussola":
			if t>17.61: nome = "29-vento"
			elif t>15.51: nome = "28-ombro"
			elif t>12.85: nome = "27-no"
			elif t>10.03: nome = "26-barco"
			elif t>8.34: nome = "25-livre"
			elif t>6.83: nome = "24-agulha"
			elif t>4.68: nome = "23-bussola"
			elif t>1.66: nome = "22-espada"
		"creditos": nome = "31-creditos" if t>3.5 else ("30-titulo" if t>1. else "")
		"livre": nome = "32-mundo" if t>.5 else ""
	capturar(nome)

func capturar(nome):
	if nome!="" and not feitas.has(nome):
		feitas[nome] = true
		fotos_pendentes+=1
		await RenderingServer.frame_post_draw
		var img = root.get_texture().get_image()
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR+"fotos/"))
		conferir(img.save_jpg(DIR+"fotos/"+nome+".jpg",.95)==OK,nome)
		fotos_pendentes-=1
