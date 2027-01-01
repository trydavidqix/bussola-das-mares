extends "res://tests/key_base.gd"
const DIR = "res://capturas/cliffs/"
var foto = "foto" in args or "fotos2" in args or "corda" in args or "recado" in args
var erro = "erros" in args
var anterior = []
var feitos = {}
var ultimo = 0
var pico = 0
var bloco = 0
var minimo = INF
var lentos = 0
var pagina = 0
var base = 0
var n = 0
var c
var saiu = false
var estado = ""
var duracao = 0
var errou = false
var fechou = false


func iniciar():
	var cap = load("res://story/cliffs.gd")
	if not cap:
		quit(1)
		return
	if "salvar" in args:
		for nome in cap.INICIO:
			var a = cap.abrir({"teste":12},self,nome)
			await physics_frame
			var b = cap.continuar(self)
			if not b or b.trecho!=nome or b.bagagem.teste!=12 or a.j.position.distance_to(b.j.position)>.35:
				print("FALHA ",nome)
				quit(1)
				return
			print("RETOMOU ",nome," ",b.j.position)
			await process_frame
		quit()
		return
	var onde = "mar"
	for arg in args:
		if arg in cap.INICIO: onde = arg
	c = cap.abrir({},self,onde)
	c.recado_enviado.connect(func(b): saiu = b.get("recado_mae",false) and b.get("prova_sol",false) and b.get("gaviao",false))
	while n<26000 and not saiu:
		await physics_frame
		n+=1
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
		var id = c.etapa+str(c.rota)+"_"+str(c.fala)+"_"+str(c.anel)
		if estado!=id:
			estado = id
			duracao = 0
		duracao+=1
		if n%300==0: print(n," ",estado," ",c.j.position," -> ",c.alvo," ",c.tela.alvo.text)
		if duracao>1300:
			print("TRAVOU ",estado," ",c.j.position," ",c.m.position," ",c.j.estado)
			quit(2)
			return
		var teclas = []
		if erro and duracao==5 and c.etapa in ["cais","trilha","pedra","corda","patio","tranca"]:
			teclas.append(KEY_Q)
			if c.etapa!="patio": teclas.append(KEY_L)
			if c.etapa in ["trilha","corda","cais"]: teclas.append(KEY_E)
			print("FORA DE ORDEM ",c.etapa," ",c.rota)
		var nome = c.etapa
		if c.fala>=0: nome = "fala%02d"%c.fala
		elif c.livro.aberto: nome = "pagina"+str(c.livro.pagina_atual)
		elif c.etapa=="aneis": nome += str(c.anel)
		elif c.etapa in ["cais","patio","trilha"]: nome += str(c.rota)
		if c.livro.aberto:
			if c.livro.esta_virando(): pagina=0
			else: pagina+=1
			if c.livro.esta_resolvendo(): nome = "brasao"
		if c.etapa=="pedra" and c.tatu.visible: nome = "tatu"
		if c.etapa=="galho" and c.m.position.y>37.9 and c.fala<0: nome = "no_solto"
		if c.etapa=="vigas" and c.m.position.y>79.8 and c.fala<0: nome = "telha"
		if c.etapa=="fuga" and c.congelado>0 and c.j.position.x>12 and c.fala<0: nome = "peca"
		if c.etapa=="corda" and c.j.position.y>72 and c.fala<0: nome = "subida"
		if c.etapa=="patio" and c.congelado>0 and c.j.position.z> -10: nome = "relogio"
		var pronto = duracao>7 and (not c.livro.aberto or pagina>6)
		if nome=="brasao": pronto = c.livro._tempo_acerto>.88
		if nome=="planar": pronto = duracao>75
		if nome=="tatu": pronto = c.tatu.visible and c.ocupado
		if nome=="vigas": pronto = duracao>2
		if foto and pronto and not feitos.has(nome):
			feitos[nome] = true
			captura(nome)
		var toque = n%12==0
		if c.livro.aberto:
			if toque and pagina>14 and not c.livro.esta_virando() and not c.livro.esta_resolvendo():
				if erro and not fechou:
					teclas.append(KEY_ESCAPE)
					fechou = true
				elif erro and not errou:
					teclas.append(KEY_E)
					errou = true
				else: teclas.append(KEY_RIGHT if c.livro.pagina_atual==0 else KEY_E)
		elif not c.ocupado:
			match c.etapa:
				"mar","aneis","planar","galho","vigas":
					teclas.append(KEY_W)
					if toque and c.etapa=="mar": teclas.append(KEY_E)
				"livro","pedra","voo","volta":
					if toque: teclas.append(KEY_E)
				"no","vigia":
					if toque: teclas.append(KEY_Q)
				"cais","trilha","corda","patio","fuga","tranca","saida","retorno":
					if duracao>2:
						if c.etapa=="patio" and c.rota==1 and (not erro or c.recuos>0) and c.congelado<=0: teclas.append(KEY_L)
						if c.etapa=="fuga" and c.congelado<=0 and c.j.position.distance_to(c.alvo)<1: teclas.append(KEY_L)
						var d = c.alvo-c.j.position
						var local = d.rotated(Vector3.UP,-c.ilha.camera._guinada)
						var v = Vector2(local.x,local.z)
						if v.length()>.57:
							if v.length()>1.4: teclas.append(KEY_SHIFT)
							if absf(v.x)>absf(v.y)*.414: teclas.append(KEY_D if v.x>0 else KEY_A)
							if absf(v.y)>absf(v.x)*.414: teclas.append(KEY_S if v.y>0 else KEY_W)
						elif toque: teclas.append(KEY_E)
		for k in anterior:
			if k not in teclas: evento(k,false)
		for k in teclas:
			if k not in anterior: evento(k,true)
		anterior = teclas
		Input.flush_buffered_events()
	print("MEDIA ",(n-60)*1000000./maxi(1,ultimo-base)," blocos abaixo de 60 ",lentos)
	print("FINAL ",saiu," pad ",pad," quadros ",n," fps_min ",minimo," pico_ms ",pico/1000.," recuos ",c.recuos," livro ",c.livro.erros)
	current_scene.queue_free()
	SomDaCena.limpar()
	preload("res://music/music.gd").limpar()
	# O driver Dummy consome o áudio em tempo real, mesmo com --fixed-fps.
	for k in 130:
		await process_frame
		if DisplayServer.get_name()=="headless": OS.delay_msec(3)
	await process_frame
	await process_frame
	if foto and onde!="recado": await arco()
	quit(0 if saiu else 1)

# Vista isolada, depois do fim da partida. O percurso principal não muda de posição.
func arco():
	var costa = load("res://world/painted/cliffs/island.tscn").instantiate()
	root.add_child(costa)
	current_scene = costa
	costa.menino.position = Vector3(-190.5,0,-5)
	costa.mico.position = Vector3(-190.8,0,-5)
	costa.camera._guinada = PI*.5
	costa.camera._inclinacao = -.39
	costa.camera.distancia_base = 4.1
	costa.camera.teletransportar()
	for k in anterior: evento(k,false)
	for i in 120: await physics_frame
	print("ARCO ",costa.menino.position," ",costa.menino.estado)
	await captura("arco")


func captura(nome):
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR+"fotos/"))
	root.get_texture().get_image().save_jpg(DIR+"fotos/"+nome+".jpg",.96)
