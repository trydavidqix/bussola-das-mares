extends "res://tests/epilogue.gd"

func iniciar():
	var inicial = TORRE.carga_revisao()
	inicial["lembranca_teste"] = 15
	c = CAP.abrir(inicial,self,"livre")
	var destinos = [1,2,3,4,5,0]
	var anterior = ""
	var dormir = false
	var retomou = false
	var acordou = false
	var viu = {}
	var fechar = false
	var atalho = false
	for i in 5600:
		await physics_frame
		n+=1
		if not is_instance_valid(c): c = current_scene
		var id = c.etapa+str(destinos.size())
		if anterior!=id:
			if id.begins_with("visita") and anterior.begins_with("repouso"):
				conferir(c.j.position.distance_to(c.carta.cama)<3.2,"despertar no acampamento")
			duracao = 0
			anterior = id
			print("ETAPA ",id," ",c.carta.local)
		duracao+=1
		var teclas = []
		if duracao>700:
			print("TRAVOU ",id," ",c.j.position)
			ruim = true
			break
		match c.etapa:
			"livre":
				if destinos.is_empty() and foto and duracao==46: capturar("43-volta")
				if destinos.is_empty() and duracao>50: break
				if duracao==28 and not destinos.is_empty(): teclas.append(KEY_E)
			"carta":
				if foto and duracao==9 and c.carta.local=="vila": capturar("33-destino")
				if destinos.is_empty(): pass
				elif (c.carta.local=="vila" and not fechar) or (destinos[0]==2 and not atalho):
					if duracao==16: teclas.append(KEY_M)
				elif duracao%13==0:
					if c.carta.indice!=destinos[0]: teclas.append(KEY_D)
					else:
						teclas.append(KEY_E)
						destinos.pop_front()
			"medalhao":
				var roda = c.carta.medalhao
				if destinos[0]==2:
					if duracao<43: teclas.append_array([KEY_W,KEY_D])
					if duracao==46:
						conferir(roda.qual==1,"destino pelo gavião")
						atalho = true
						destinos.pop_front()
						teclas.append(KEY_E)
				else:
					if duracao in [41,83,125,167]:
						viu[roda.qual] = roda.livre(roda.qual)
						if foto: capturar({0:"44-peixe",1:"45-gaviao",3:"46-tatu",6:"47-futura"}.get(roda.qual,""))
					if duracao in range(50,81): teclas.append_array([KEY_W,KEY_D])
					if duracao in range(90,123): teclas.append_array([KEY_S,KEY_D])
					if duracao in range(132,166): teclas.append(KEY_A)
					if duracao==170: teclas.append(KEY_E)
					if duracao==190:
						fechar=true
						teclas.append(KEY_Q)
			"sonho":
				var s = c.carta.sonho
				if s.atual==1 and retomar and not retomou:
					retomou=true
					soltar()
					c = CAP.continuar(self)
					conferir(c and c.bagagem.sonho_em_curso==1,"retomar sonho")
					print("RETOMOU sonho ",c.bagagem.sonho_em_curso)
					continue
				if foto and duracao==42: capturar("36-sonho")
				if foto and s.atual==2 and s.etapa>.62: capturar("37-engrenagens")
				if foto and s.pronto and s.etapa>1.3: capturar("38-robo")
				if duracao>50 and duracao%13==0 and not s.pronto and s.etapa>.74:
					if "acordar" in args and not acordou:
						teclas.append(KEY_Q)
						acordou = true
					elif s.giros[s.atual]==0: teclas.append(KEY_E)
					else: teclas.append(KEY_A if s.giros[s.atual]<0 else KEY_D)
			"visita":
				if duracao==3 and c.carta.concha:
					print("ILHA ",c.carta.local," ",c.j.position," -> ",c.carta.concha.position)
					visitas.append(c.carta.local)
				if duracao==26 and c.carta.concha:
					conferir(c.carta.concha.abertura>.85,"pérola à vista em "+c.carta.local)
				if foto and duracao==26 and c.carta.concha:
					capturar({"sonhos":"34-sonhos","falesias":"39-falesias","enseada":"40-enseada","cidade":"41-cidade","farol":"42-farol"}[c.carta.local])
				if duracao>28:
					if c.carta.concha and duracao<260:
						conduzir(c.carta.concha.position,teclas,false)
					elif c.carta.local=="sonhos" and not c.bagagem.get("sonho_secreto",false) and duracao<520:
						if c.j.position.distance_to(c.carta.cama)<3. and duracao%12==0:
							if foto: capturar("35-acampamento")
							teclas.append(KEY_E)
							dormir = true
						else: conduzir(c.carta.cama,teclas,false)
					elif duracao%15==0 and not c.carta.repouso:
						print("SAIDA ",c.j.position," ",c.bagagem.perolas_epilogo)
						teclas.append(KEY_Q)
		apertar(teclas)
	soltar()
	conferir(c.etapa=="livre" and visitas==["sonhos","falesias","enseada","cidade","farol"] and destinos.is_empty(),"viagens")
	conferir(viu=={0:true,1:true,3:true,6:false} and atalho and fechar,"medalhão "+str(viu))
	conferir(dormir and c.bagagem.get("dormiu_ilha_sonhos",false),"acampamento")
	conferir(c.bagagem.get("sonho_secreto",false) and not c.bagagem.has("sonho_em_curso"),"saída do sonho")
	if retomar: conferir(retomou,"continuar no sonho")
	if "acordar" in args: conferir(acordou,"sair do sonho")
	conferir(c.bagagem.get("perolas_epilogo",[]).size()==5,"pérolas")
	conferir(c.bagagem.lembranca_teste==15 and c.bagagem.bussola_livre,"bagagem livre")
	print("LIVRE ",n," ",visitas," ",c.bagagem.get("perolas_epilogo",[]))
	while fotos_pendentes>0: await process_frame
	if foto: conferir(feitas.size()==15,"fotos da carta")
	await encerrar()
	print("PROVA ","FALHOU" if ruim else "OK")
	quit(1 if ruim else 0)
