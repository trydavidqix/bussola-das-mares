extends "res://tests/key_base.gd"
const DIR = "res://capturas/fortress/"
const CAP = preload("res://story/fortress.gd")
const ENTRADA = preload("res://story/fortress_start.gd")
var erros = "erros" in args
var fotos = "fotos" in args
var retomar = "continuar" in args
var anterior = []
var c
var saiu = false
var carga
var quadro = 0
var fotos_feitas = {}
var modo = ""
var duracao = 0
var falas = []
var trechos = []
var recuou = false
var cedo = false
var bateu = false
var fim = {}
var congelado = 0
var tempos = []
var ausentes = []
var atrasa = 0
var passo = 0
var inicio = "bruma"
var falhou = false


func ver(ok,mensagem):
	if not ok:
		print("FALHA ",mensagem)
		falhou = true

func iniciar():
	carga = ENTRADA.carga()
	carga["itens_teste"] = {"bussola":[12,37]}
	if "plano" in args:
		var oficina = load("res://story/giant_workshop.gd").abrir(carga,self,"plano")
		carga = await oficina.terminou
		await process_frame
		print("DA OFICINA ",carga)
	else: carga.merge({"segundo_sonho":true,"plano_pequenos":true})
	for arg in args:
		if arg in CAP.INICIO: inicio=arg
	SomDaCena.instancia.pedido.connect(func(id,_p,r):
		if r=="ausente": ausentes.append(id))
	c = CAP.abrir(carga,self,inicio)
	ligar()
	var inicio_us = 0
	var ultimo = 0
	var anterior_us = 0
	var pico = 0
	var minimo = INF
	var lentos = 0
	var n = 0
	var anterior_guarda = Vector3.ZERO
	var angulo = 0.
	while quadro<14800 and not saiu and not falhou:
		await physics_frame
		quadro+=1
		var agora = Time.get_ticks_usec()
		if quadro==60:
			inicio_us = agora
			anterior_us = agora
		if quadro>60:
			pico = maxi(pico,agora-ultimo)
			if quadro%60==0:
				n+=1
				var fps = 60000000./(agora-anterior_us)
				minimo = minf(minimo,fps)
				if fps<60.:
					print("BLOCO LENTO ",quadro," ",c.etapa," ",fps)
					lentos+=1
				anterior_us = agora
		ultimo = agora
		if c.trecho not in trechos:
			trechos.append(c.trecho)
			if retomar:
				teclar([])
				var trecho = c.trecho
				var b = c.bagagem.duplicate(true)
				c = CAP.continuar(self)
				ver(c and c.trecho==trecho and c.etapa==trecho and c.bagagem==b,"Continuar "+trecho)
				if falhou: break
				ligar()
				print("CONTINUOU ",trecho," ",c.luz.modo)
		if modo!=c.etapa:
			modo = c.etapa
			duracao = 0
		duracao += 1
		if c.fala>=0 and c.fala not in falas: falas.append(c.fala)
		if c.gelado>0:
			if congelado==0:
				angulo = c.ponte.rodas[0].rotation.z
				anterior_guarda = c.guardas[0].position
			congelado+=1
			ver(is_equal_approx(angulo,c.ponte.rodas[0].rotation.z),"Roda girou")
			ver(c.guardas[0].position==anterior_guarda,"Patrulha andou")
		elif congelado>0:
			tempos.append(congelado)
			ver(congelado==300,"Relógio "+str(congelado))
			congelado = 0
		if quadro%300==0: print(quadro," ",modo," ",c.tela.alvo.text," ",c.j.position," ",c.peixe.position)
		if duracao>1170:
			ver(false,"Travou "+modo+" "+str(c.j.position)+" "+str(c.m.position)+" "+str(c.peixe.position))
			break
		if fotos: fotografar()
		teclar(comandos())
	if inicio=="bruma":
		ver(falas==[0,1,2,3,4,5,6,7],"Falas "+str(falas))
		ver(trechos==CAP.INICIO,"Trechos "+str(trechos))
		if erros: ver(cedo and recuou and bateu,"Faltou prova de falha")
	ver(saiu and fim.get("fortaleza_infiltrada") and fim.get("subsolo_torre"),"Sinal final")
	for k in carga:
		ver(fim.get(k)==carga[k],"Bagagem "+str(k))
	ver(not carga.has("subsolo_torre"),"Alterou entrada")
	ver(ausentes.is_empty(),"Sons "+str(ausentes))
	print("FINAL ",saiu and not falhou," pad ",pad," quadros ",quadro," falas ",falas," trechos ",trechos.size()," recuos ",c.recuos," relógio ",tempos," fotos ",fotos_feitas.size())
	print("MEDIA ",(quadro-60)*1000000./maxi(1,ultimo-inicio_us)," minimo ",minimo," blocos ",n," abaixo60 ",lentos," pico_ms ",pico/1000.)
	if fotos and saiu:
		await RenderingServer.frame_post_draw
		await process_frame
	teclar([])
	if "forja" in args and saiu:
		await process_frame
		await physics_frame
		teclar([KEY_E])
		for i in 12:
			await physics_frame
			if current_scene!=c: break
		teclar([])
		var prox = current_scene
		ver(prox and prox!=c and prox.trecho=="corredor" and prox.bagagem==fim,"Entrada na Forja-Prisão")
		if not falhou: print("NA FORJA ",prox.trecho," ",prox.bagagem)
	current_scene.queue_free()
	c = null
	SomDaCena.limpar()
	preload("res://music/music.gd").limpar()
	for k in 205:
		await process_frame
		OS.delay_msec(4)
	quit(1 if falhou else 0)

func ligar():
	if "forja" in args: ENTRADA.seguir(c)
	c.terminou.connect(func(b):
		fim = b
		saiu = true)

func comandos():
	var k = []
	var toque = quadro%12==0
	if erros and duracao==5 and modo in ["ancora","canal","escada","ponte","corredor","subsolo"]:
		k.append_array([KEY_E,KEY_Q,KEY_L])
	match modo:
		"ancora":
			k.append(KEY_W)
			if toque and c.barco.position.z<=3.81: k.append(KEY_E)
		"rocha","duto":
			if toque and duracao>35: k.append(KEY_E)
		"canal","alavanca":
			var p = c.peixe.position
			if erros and not bateu:
				k.append(KEY_D)
				if p.x>=-13.66:
					atrasa+=1
					if atrasa>=36:
						ver(p.x< -13.49,"Atravessou a grade")
						bateu = true
						print("GRADE barrou ",p)
			else:
				var caminho = [Vector2(-14.21,-5.27),Vector2(-11.94,-5.27),Vector2(-11.94,-1.84),Vector2(-9.18,-1.84),Vector2(-9.18,-4.73),Vector2(-7.23,-4.73),Vector2(-7.23,-2.14),Vector2(-4.52,-2.14),Vector2(-4.52,-5.46),Vector2(-2.51,-5.46),Vector2(-2.51,-2.21),Vector2(-2.42,-2.21)]
				if modo=="alavanca" and retomar: passo = caminho.size()
				if passo<caminho.size():
					var d = caminho[passo]-Vector2(p.x,p.y)
					if absf(d.x)>.056: k.append(KEY_D if d.x>0 else KEY_A)
					if absf(d.y)>.056: k.append(KEY_W if d.y>0 else KEY_S)
					if d.length()<.08: passo+=1
				elif toque: k.append(KEY_E)
		"escada","subida","escalar","casco","subsolo":
			if duracao>22 or modo=="subida": k.append(KEY_W)
		"ponte":
			if toque and duracao>387: k.append(KEY_Q)
		"relogio":
			if erros and not cedo:
				if c.ponte.altura>.11:
					cedo = true
					k.append(KEY_L)
					print("CEDO ",c.ponte.altura)
			elif c.ponte.altura==0 and duracao>25 and toque: k.append(KEY_L)
		"travessia":
			if erros and not recuou and duracao>75: return []
			k.append(KEY_D)
			if c.m.position.x>11.71 and duracao>175 and toque: k.append(KEY_E)
		"recuo": recuou = true
		"galeria":
			k.append(KEY_D if c.j.position.x<11.98 else KEY_W)
		"corredor":
			var p = c.j.position
			var x = 12.
			if p.z> -8.73: x = 13.28
			elif p.z> -13.29: x = 10.77
			elif p.z> -18.24: x = 13.1
			if absf(p.x-x)>.08: k.append(KEY_D if p.x<x else KEY_A)
			k.append(KEY_W)
			if "correr" in args: k.append(KEY_SHIFT)
	return k

func teclar(teclas):
	for k in anterior:
		if k not in teclas: evento(k,false)
	for k in teclas:
		if k not in anterior: evento(k,true)
	anterior = teclas
	Input.flush_buffered_events()


func fotografar():
	if c.fala>=0:
		if c.tempo>[2.,5.72,8.94,.76,4.27,2.72,1.23,2.94][c.fala]: foto("fala"+str(c.fala))
		return
	if duracao==15 and modo in ["ancora","rocha","escada","escalar","relogio","galeria","duto","casco","subsolo","fim","recuo"]: foto(modo)
	match modo:
		"ancora":
			if c.barco.position.z<=3.81: foto("abrigo")
		"desembarque","mergulho":
			if duracao==(42 if modo=="desembarque" else 29): foto(modo)
		"canal","alavanca":
			for i in [0,1,3,5,7,9,11]:
				if passo==i and duracao>20: foto("canal%02d"%i)
		"empurrar":
			if duracao==38: foto("alavanca")
		"comporta":
			if duracao in [88,147,209]: foto("comporta"+str(duracao))
		"subida":
			if duracao==110: foto("subida")
		"escalar":
			if duracao==70: foto("alto")
		"travessia":
			if duracao==66: foto("tempo")
			if duracao==162 and c.m.position.x>11.: foto("trava")
		"galeria":
			if duracao==112: foto("ponte")
			if duracao==245: foto("porta")
		"corredor":
			if duracao in [28,209,396]: foto("corredor"+str(duracao))
		"casco":
			if duracao==63: foto("rolar")
		"quebra":
			if duracao==21: foto("impacto")
		"subsolo":
			if duracao==168: foto("rampa")
		"fim": foto("fim")

func foto(nome):
	if fotos_feitas.has(nome): return
	fotos_feitas[nome] = true
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR+"fotos/"))
	ver(root.get_texture().get_image().save_jpg(DIR+"fotos/"+nome+".jpg",.96)==OK,"Foto "+nome)
