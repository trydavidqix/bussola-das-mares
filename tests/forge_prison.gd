extends "res://tests/key_base.gd"
# Os únicos comandos do robô são eventos de teclado ou do controle.
const DIR = "res://capturas/forge_prison/"
const CAP = preload("res://story/forge_prison.gd")
const ENTRADA = preload("res://story/forge_prison_start.gd")
var erros = "erros" in args
var foto = "foto" in args
var anterior = []
var fotos = {}
var falas = []
var salvos = []
var sinais = {}
var c
var saiu = {}
var quadro = 0
var duracao = 0
var estado = ""
var desenhados = 0
var inicio = 0
var ultimo = 0
var bloco = 0
var minimo = INF
var pico = 0
var lentos = 0
var falhou = false
var carga = {}
var campanha = []
var max_passo = 0.
var max_caju = 0.
var max_pai = 0.
var acima = 0


func enviar(teclas):
	for k in anterior:
		if k not in teclas: evento(k,false)
	for k in teclas:
		if k not in anterior: evento(k,true)
	anterior = teclas
	Input.flush_buffered_events()

func validar(ok,msg):
	if not ok:
		falhou = true
		print("FALHA ",msg)

func medir():
	var t = Time.get_ticks_usec()
	if quadro==60:
		inicio=t
		desenhados=Engine.get_frames_drawn()
	if quadro>60:
		pico = maxi(pico,t-ultimo)
		if t-ultimo>16667:
			acima+=1
			if Engine.get_frames_drawn()>0: print("QUADRO ",quadro," ",c.etapa," ",(t-ultimo)*.001," ms")
		if quadro%60==0:
			minimo = minf(minimo,60000000./(t-bloco))
			if t-bloco>1000000:
				lentos+=1
				print("BLOCO LENTO ",quadro," ",c.etapa," ",(t-bloco)/1000.)
	if quadro%60==0: bloco=t
	ultimo=t

func captura(nome):
	if fotos.has(nome): return
	fotos[nome] = true
	await RenderingServer.frame_post_draw
	var img = root.get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	validar(img.save_jpg(DIR+nome+".jpg",.96)==OK,nome)

func registrar():
	if c.fala>=0 and duracao>34: captura("fala%02d"%c.fala)
	if c.ocupado:
		if c.etapa=="recuo" and c.tempo>.95: captura("recuo")
		if c.etapa=="gancho" and duracao>15: captura("chave")
		if c.etapa=="abrir" and c.tempo>1.82 and c.fala<0: captura("abrindo")
		if c.etapa=="abraco" and c.tempo>5.33 and c.fala<0: captura("salto")
		if c.etapa=="ajuda" and duracao>335: captura("escolta")
		return
	if c.etapa=="corredor" and quadro==21: captura("corredor")
	if c.etapa=="grade" and c.j.position.z<2.24: captura("grade")
	if c.etapa=="janela" and c.altura>2.91: captura("janela")
	if c.etapa=="gancho" and c.caminho>.42: captura("gancho")
	if c.etapa=="volta" and c.caminho<1.46: captura("volta")
	if c.etapa=="descer" and c.altura<1.86: captura("descer")
	if c.etapa in ["fechadura","emblema","escolha","ajuda"] and duracao==10: captura(c.etapa)
	if c.etapa=="pai" and c.j.position.z< -2.72: captura("pai")
	if c.etapa=="fresta" and c.j.position.x>2.7: captura("fresta")
	if c.etapa=="fresta" and c.j.position.z< -7.46: captura("saida")
	if c.com_martelo and c.j.position.x< -1.32: captura("bancada")

func comandos():
	var teclas = []
	var toque = duracao>15 and quadro%10==0
	if c.ocupado: return []
	if erros and duracao==4 and c.etapa in ["corredor","janela","gancho","descer","pai","fresta"]: return [KEY_E,KEY_Q]
	match c.etapa:
		"corredor":
			teclas.append(KEY_W)
			if "rapido" in args: teclas.append(KEY_SHIFT)
		"grade":
			if c.j.position.z>1.76:
				teclas.append(KEY_W)
				if erros and c.recuos==0: teclas.append(KEY_SHIFT)
			elif toque: teclas.append(KEY_Q)
		"janela": teclas.append(KEY_W)
		"gancho":
			if c.caminho<2.13: teclas.append(KEY_A)
			elif toque: teclas.append(KEY_E)
		"volta": teclas.append(KEY_D)
		"descer": teclas.append(KEY_S)
		"fechadura","emblema":
			if toque: teclas.append(KEY_E)
		"pai":
			teclas.append(KEY_W)
			if "lento" not in args: teclas.append(KEY_SHIFT)
		"escolha":
			if erros and not c.reconsiderou and duracao==14: teclas.append(KEY_A)
			if toque and duracao>=30: teclas.append(KEY_E)
		"ajuda":
			if duracao>4:
				if c.j.position.z> -5.14: teclas.append(KEY_W)
				elif c.com_martelo and c.j.position.x> -2.51: teclas.append(KEY_A)
				elif toque: teclas.append(KEY_E)
		"fresta":
			if c.j.position.x<3.6: teclas.append(KEY_D)
			elif c.j.position.z> -8.13: teclas.append(KEY_W)
			elif toque: teclas.append(KEY_E)
	return teclas

func iniciar():
	if "campanha" in args:
		set_meta("campanha",func(ponto): campanha.append(ponto.duplicate(true)))
	carga = ENTRADA.carga()
	carga["controle"] = {"itens":["teste",13]}
	if "ligacao" in args:
		var forte = load("res://story/fortress.gd").abrir(carga,self,"subsolo")
		forte.terminou.connect(func(b): carga=b)
		enviar([KEY_W])
		for i in 420:
			await physics_frame
			if carga.get("subsolo_torre"): break
		enviar([])
		validar(carga.get("fortaleza_infiltrada") and carga.get("subsolo_torre"),"saída do 12")
		print("CAP12 ",forte.etapa," ",carga)
		await process_frame
	else: carga.merge({"subsolo_torre":true,"fortaleza_infiltrada":true})
	SomDaCena.instancia.pedido.connect(func(id,_pos,r):
		if r=="ausente": validar(false,"som "+id)
		if r.ends_with(".wav"): sinais[id]=sinais.get(id,0)+1)
	var onde = "corredor"
	for arg in args:
		if arg in CAP.INICIO: onde = arg
	c = CAP.abrir(carga,self,onde)
	c.terminou.connect(func(b): saiu=b)
	var pos = c.j.position
	var caju = c.m.position
	var pai = c.pai.position
	var recuos = 0
	var reconsiderou = false
	while quadro<11600 and saiu.is_empty() and not falhou:
		await physics_frame
		quadro+=1
		medir()
		reconsiderou = reconsiderou or c.reconsiderou
		if "salvar" in args and c.trecho not in salvos:
			recuos += c.recuos
			var ponto = c.trecho
			var bag = c.bagagem.duplicate(true)
			enviar([])
			c = CAP.continuar(self)
			if not c:
				validar(false,"leitura "+ponto)
				break
			c.terminou.connect(func(b): saiu=b)
			validar(c.trecho==ponto and c.bagagem==bag,"retomada "+ponto)
			salvos.append(ponto)
			print("RETOMOU ",ponto," ",c.j.position)
			pos = c.j.position
			caju = c.m.position
			pai = c.pai.position
			continue
		max_passo = maxf(max_passo,c.j.position.distance_to(pos))
		max_caju = maxf(max_caju,c.m.position.distance_to(caju))
		max_pai = maxf(max_pai,c.pai.position.distance_to(pai))
		pos = c.j.position
		caju = c.m.position
		pai = c.pai.position
		var codigo = c.etapa+str(c.fala)+str(c.ocupado)+str(c.com_martelo)
		if codigo!=estado:
			estado = codigo
			duracao = 0
		duracao+=1
		if c.fala>=0 and c.fala not in falas: falas.append(c.fala)
		if duracao>620:
			validar(false,"parou em "+estado+" "+str(c.j.position)+" "+str(c.m.position))
			break
		if foto: registrar()
		enviar(comandos())
	enviar([])
	recuos += c.recuos
	print("CONTAGEM falas ",falas," maior passo ",max_passo," retomadas ",salvos.size()," fotos ",fotos.size()," sons ",sinais)
	print("FINAL ",not saiu.is_empty()," pad ",pad," quadros ",quadro," recuos ",recuos," reconsiderou ",reconsiderou)
	print("PASSOS menino ",max_passo," Caju ",max_caju," pai ",max_pai)
	print("RENDER ",Engine.get_frames_drawn()-desenhados," quadros em ",(ultimo-inicio)*.000001," s acima de 16,67 ms ",acima)
	print("MEDIA ",(quadro-60)*1000000./maxi(1,ultimo-inicio)," fps_min ",minimo," blocos abaixo de 60 ",lentos," pico_ms ",pico/1000.)
	if "salvar" in args: validar(salvos==CAP.INICIO,"pontos")
	if onde=="corredor":
		validar(falas==range(16),"falas")
		validar(not erros or recuos>0 and reconsiderou,"falhas intencionais")
		validar(maxf(max_passo,maxf(max_caju,max_pai))<.19,"salto de posição")
		validar(pad==c.pad,"tipo de controle")
		validar("pai_encontrado" not in carga,"bagagem original")
	for k in carga: validar(saiu.get(k)==carga[k],"perdeu "+k)
	for k in ["pai_encontrado","emblema_confirmado","levar_prova","pai_preparado","fresta_torre"]: validar(saiu.get(k),k)
	if "ligacao" in args and not falhou:
		await process_frame
		var torre = load("res://story/bell_tower.gd").abrir(saiu,self)
		for n in 30: await physics_frame
		print("CAP14 ",torre.trecho," ",torre.bagagem)
		validar(torre.trecho=="fresta" and torre.bagagem==saiu,"entrada no 14")
	if "campanha" in args:
		var marcos = []
		for marco in campanha:
			if "forja_prisao" in marco:
				marcos.append(marco.forja_prisao.trecho)
				validar(marco.forja_prisao.bagagem.get("controle")==carga.controle,"bagagem de campanha")
		validar(marcos==CAP.INICIO,"marcos de campanha")
		if "ligacao" in args:
			validar(campanha.front().has("fortaleza") and campanha.back().get("torre_sino",{}).get("bagagem")==saiu,"marcos vizinhos")
		print("CAMPANHA ",marcos)
		remove_meta("campanha")
	current_scene.queue_free()
	SomDaCena.limpar()
	preload("res://music/music.gd").limpar()
	# Deixe o autoload encerrar a transição da música antes de sair.
	for k in 220:
		await process_frame
		OS.delay_msec(7)
	print("RESULTADO ","FALHOU" if falhou else "OK")
	quit(1 if falhou else 0)
