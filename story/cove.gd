extends "res://story/cove_scenes.gd"
signal partiu(bagagem:Dictionary)
const SAVE = "user://enseada.cfg"
# Entradas seguras e reproduzíveis. Nenhum ponto salvo a meio de uma animação.
const INICIO = {
	"descida":[56,-106], "tabuas":[34.5,-106], "fogueira":[32.2,-106.98],
	"pedra":[29.7,-105.34], "subir":[26.72,-106.14], "caixas":[26.72,-106.14],
	"corda":[24.34,-102.47], "empurrao":[24.34,-102.47],
	"passos":[24.21,-102.84], "fruta":[23.6,-95.31],
	"forma":[23.37,-94.96], "rolar":[23.37,-94.96],
	"parede":[19.52,-96], "bau":[15.26,-96],
	"atalho":[9.59,-96.02], "barco":[3,-108.42]}
var trecho = ""
var tempo = 0.
var medo = 0.
var sustos = 0
var recuos = 0
var rolo = false
var carga = 0.
var progresso = 0.
var retorno = 0.
var longe_tarefa = 0.
var ultimo_passo = 0.

static func abrir(mochila:Dictionary,arvore:SceneTree,onde="descida"):
	var mapa = preload("res://world/painted/cove/island.tscn").instantiate()
	var cap = new()
	cap.bagagem = mochila.duplicate(true)
	var velho = arvore.current_scene
	if velho:
		arvore.root.remove_child(velho)
		velho.queue_free()
	arvore.root.add_child(mapa)
	arvore.current_scene = mapa
	mapa.add_child(cap)
	cap.montar(mapa,onde if onde in INICIO else "descida")
	return cap

static func continuar(arvore: SceneTree):
	var e = preload("res://story/point.gd").ler(SAVE,INICIO)
	return abrir(e.bagagem,arvore,e.trecho) if e else null


func salvar():
	var dados = {"trecho":trecho,"bagagem":bagagem.duplicate(true)}
	if get_tree().has_meta("campanha"):
		get_tree().get_meta("campanha").call({"enseada":dados})
		return
	var cfg = ConfigFile.new()
	cfg.set_value("jogo","ponto",dados)
	if cfg.save(SAVE+".novo")!=OK or DirAccess.rename_absolute(ProjectSettings.globalize_path(SAVE+".novo"),ProjectSettings.globalize_path(SAVE))!=OK:
		push_warning("Falha ao salvar a Enseada Norte")

func montar(mapa,onde):
	ilha = mapa
	preparar()
	Dupla._criar_acao(&"enseada_caju",.2,[Dupla._tecla(KEY_Q),Dupla._botao_controle(JOY_BUTTON_LEFT_SHOULDER)])
	var ordem = INICIO.keys()
	var idx = ordem.find(onde)
	if idx>=ordem.find("caixas"): bagagem.marca_pai = true
	if idx>=ordem.find("empurrao"): cena.no.hide()
	if idx>=ordem.find("passos"):
		cena.soltar()
		tatu.position = pos_tatu
		tatu.rotation.y = 0.
	if idx>=ordem.find("fruta"):
		for marca in cena.pegadas: marca.show()
		tatu.position = toca
		progresso = 1.
	if idx>=ordem.find("forma"):
		tatu.hide()
		bagagem.tatu = true
	if idx>=ordem.find("rolar") and idx<=ordem.find("parede"):
		em_tatu = true
		m.distancia_lado = 1.38
		m.distancia_atras = 1.04
		forma.show()
		j.hide()
	if idx>=ordem.find("parede"): cena.quebrado(cena.cascalho)
	if idx>=ordem.find("bau"): cena.quebrado(cena.parede)
	if idx>=ordem.find("atalho"):
		cena.abrir_bau()
		cena.luz_bau.light_energy = 1.45
		bagagem.carta_molhada = true
		bagagem.selo_dourado = true
	posicionar_inicio(onde)
	mudar(onde)
	SomDaCena.lugar("mar_praia","vento")
	MUS.tocar("06-Uma-Pitada-de-Sol_loop")
	if onde in ["bau","atalho"]: som_gruta()
	if onde in ["subir","corda","empurrao"]:
		parar()
		plano_acao(onde)
		ocupado = false
	else:
		devolver()
		acompanhar()

func plano_acao(onde):
	if onde=="subir":
		plano(Vector3(26.52,3.97,-101.6),Vector3(26.17,2.85,-108.21))
	else:
		plano(Vector3(23.75,2.26,-100.07),Vector3(23.46,1.82,-103.19))

func posicionar_inicio(onde):
	var q = INICIO[onde]
	j.position = solo(q[0],q[1])+Vector3.UP*.035
	m.position = j.position+Vector3.BACK*.74
	if onde=="subir": m.position = solo(24.7,-106.56)
	if onde in ["empurrao","corda"]: m.position = solo(22.29,-102.54)
	if onde=="passos": m.position = solo(22.39,-102.28)
	if onde in ["fruta","forma","rolar"]: m.position = solo(25.09,-94.73)
	if onde=="atalho": m.position = solo(8.42,-96.14)
	forma.position = j.position
	forma.rotation.y = -PI*.5
	for n in [j,m]:
		n.velocity = Vector3.ZERO
		n.reset_physics_interpolation()
		virar(n,tatu.position if onde in ["corda","empurrao","passos","fruta"] else j.position+Vector3.LEFT*3)

func mudar(nome):
	trecho = nome
	tomada = ""
	tempo = 0.
	guia.hide()
	tela.objetivo("")
	if nome in INICIO: salvar()
	if nome=="bau": som_gruta()
	if nome=="barco":
		MUS.tocar("06-Uma-Pitada-de-Sol_loop")
		SomDaCena.lugar("mar_praia","vento")

func som_gruta():
	SomDaCena.lugar("vento")
	MUS.tocar("11-O-Livro-e-a-Agulha_loop")

func _input(e):
	pad = Legenda.dispositivo(e, .31)

func acompanhar():
	var p = j.position
	var de = Vector3(4.6,2.91,.73)
	var para = Vector3(-1.,.72,0)
	match trecho:
		"descida":
			de = Vector3(4.28,3.8,.22)
			para = Vector3(-2.01,.36,0)
		"tabuas":
			de = Vector3(4.,3.12,.36)
			para = Vector3(-1.,.55,-.4)
		"fogueira","pedra":
			de = Vector3(2.18,3.42,4.36)
			para = Vector3(-.84,.77,-.49)
		"caixas":
			de = Vector3(4.19,3.61,1.75)
			para = Vector3(-.74,.61,.45)
		"passos","fruta":
			de = Vector3(2.27,3.41,-3.69)
			para = Vector3(0,.61,.96)
		"forma":
			de = Vector3(4.29,2.12,1.54)
			para = Vector3(-.69,.55,-.19)
		"rolar","parede":
			de = Vector3(3.21,1.93,.44)
			para = Vector3(-1.06,.53,-.05)
		"bau","atalho":
			var curva = smoothstep(0.,2.84,6.12-p.x) if trecho=="atalho" else 0.
			de = Vector3(2.81,1.98,.12).lerp(Vector3(0,2.03,2.84),curva)
			para = Vector3(-1.,.82,-.14).lerp(Vector3(0,.69,-1.),curva)
			de.z = clampf(p.z+de.z,-97.42,-94.54)-p.z if p.x>5.4 else minf(de.z,-94.54-p.z)
			if p.x<5.4 and p.z< -97.65: de.x = clampf(p.x+de.x,1.64,4.32)-p.x
		"barco":
			de = Vector3(.35,2.56,3.26)
			para = Vector3(.01,.74,-1.62)
	# Na toca, o recuo pode levar a lente para trás da fileira de rochedos.
	if trecho in ["forma","rolar"]:
		de.z = minf(de.z,-93.4-p.z)
	plano(p+de,p+para)

func dica(txt):
	if pad:
		txt = txt.replace("E   ","X   ").replace("Q   ","LB   ").replace("G   ","RT   ").replace("W   ","↑   ").replace("Shift","B")
	tela.objetivo(txt)

func orientar(p,longe,perto="",raio=1.18):
	alvo = p
	var dist = j.position.distance_to(p)
	var pode = dist<raio and j.is_on_floor()
	var texto = perto if pode and perto!="" else longe
	if longe_tarefa>=0.:
		# Voltar só ajuda se o ponto seguro também estiver longe.
		var inicio = INICIO[trecho]
		var fora = Vector2(j.position.x,j.position.z).distance_to(Vector2(inicio[0],inicio[1]))>3.
		if fora and dist>6. and j.velocity.dot(j.position.direction_to(p))<.25:
			longe_tarefa += get_physics_process_delta_time()
		else:
			longe_tarefa = -1. if longe_tarefa>=20. else 0.
		if longe_tarefa>=20. and longe_tarefa<25.:
			texto = "Aperte e segure o analógico direito para voltar ao ponto seguro" if pad else "Segure R para voltar ao ponto seguro"
	dica(texto)
	guia.visible = dist>2.32
	if guia.visible:
		var meio = get_viewport().get_visible_rect().size*.5
		var d = lente.unproject_position(p+Vector3.UP*.86)-meio
		if lente.is_position_behind(p): d = -d.normalized()*3000.
		guia.position = meio+d/maxf(1.,maxf(absf(d.x)/(meio.x-104),absf(d.y)/(meio.y-138)))-Vector2(34,12)
		guia.text = "%d m"%ceili(dist)
	return pode

func seguir_tatu(dt):
	var dist = j.position.distance_to(tatu.position)
	var corre = Input.is_action_pressed("correr") and j.velocity.length()>.36
	medo = maxf(0.,medo-dt)
	if corre and dist<3.6 and medo<=0.:
		sustos += 1
		medo = 1.65
		SomDaCena.tocar("mico_aviso")
		anim(tatu,"fechar")
	if medo>0.:
		dica("Ele se assustou  ·  Solte Shift e espere o tatu se abrir")
		if medo<=dt: anim(tatu,"abrir")
		guia.hide()
		return
	var avanca = dist<2.86 and not corre
	if avanca:
		progresso = minf(1.,progresso+dt*.274)
		tatu.position = pos_tatu.lerp(toca,progresso)+Vector3.RIGHT*.32*sin(progresso*TAU)
		tatu.rotation.y = atan2(.62+2.01*cos(progresso*TAU),6.8)
		for i in cena.pegadas.size(): cena.pegadas[i].visible = progresso>(i+.68)/9.65
	anim(tatu,"andar" if avanca else "parado")
	orientar(tatu.position+Vector3.FORWARD*.88,"Acompanhe o tatu até a toca  ·  Sem correr")
	if progresso>=1.:
		tatu.rotation.y = PI
		mudar("fruta")

func tocar_forma(dt):
	var v = Input.get_vector("mover_esquerda","mover_direita","mover_frente","mover_tras")
	var dir = j._entrada_para_mundo(v)
	var quer = Input.is_action_pressed("rolar")
	if quer and not rolo:
		anim(forma,"fechar",1.82)
		SomDaCena.tocar("rolar")
		carga = 0.
	elif not quer and rolo:
		anim(forma,"abrir",1.82)
		carga = 0.
	rolo = quer
	carga += dt
	var rapido = rolo and carga>.24
	if carga>.24: anim(forma,"rolar" if rapido else ("andar" if v.length()>.02 else "parado"),1.48 if rapido else 1.)
	if dir.length()>.05: forma.rotation.y = lerp_angle(forma.rotation.y,atan2(dir.x,dir.z),minf(1.,dt*17.))
	var vel = dir*(6.62 if rapido else 2.38)
	j.velocity = Vector3(vel.x,-3.,vel.z)
	j.move_and_slide()
	forma.position = j.position
	j.angulo_frente = forma.rotation.y+PI
	j.corpo.rotation.y = j.angulo_frente
	var alvo_rocha = cena.cascalho if trecho=="rolar" else cena.parede
	orientar(solo(alvo_rocha.position.x,-96),"G   Segure e role contra as pedras" if trecho=="rolar" else "G   Segure e role contra a parede")
	if not rapido: return
	for i in j.get_slide_collision_count():
		if j.get_slide_collision(i).get_collider()!=alvo_rocha: continue
		cena.romper(alvo_rocha)
		SomDaCena.tocar("pedra_quebra")
		if trecho=="rolar": mudar("parede")
		else: entrar()
		break

func entrar():
	parar()
	tomada = "impacto"
	var t = create_tween().set_parallel()
	var fim = solo(15.15,-96)
	for n in [j,forma]: t.tween_property(n,"position",fim,.48)
	await t.finished
	anim(forma,"abrir")
	await pausa(.43)
	forma.hide()
	m.distancia_lado = .9
	m.distancia_atras = .5
	em_tatu = false
	j.show()
	j._entrada_em_pausa()
	SomDaCena.tocar("voltar_menino")
	mudar("bau")
	devolver()

func socorro():
	parar()
	recuos += 1
	await tela.escurece(1.,.22).finished
	posicionar_inicio(trecho)
	if trecho=="passos":
		tatu.position = pos_tatu
		for marca in cena.pegadas: marca.hide()
		progresso = 0.
		medo = 0.
	acompanhar()
	await tela.escurece(0.,.26).finished
	devolver()

func _physics_process(dt):
	if ocupado or trecho=="fim": return
	tempo += dt
	var agir = Input.is_action_just_pressed("agir")
	var troca = Input.is_action_just_pressed("enseada_caju")
	if trecho not in ["corda","empurrao","subir"]:
		acompanhar()
		retorno = retorno+dt if Input.is_action_pressed("camera_centralizar") else 0.
		var p = j.position
		if retorno>1.2 or p.y<-.3 or p.z< -114.8 or p.z> -91.5 or p.x>60 or p.x< -1. or (p.x<18.48 and not trecho in ["bau","atalho","barco","parede"]):
			if retorno>1.2: longe_tarefa = -1.
			retorno = 0.
			socorro()
			return
	match trecho:
		"descida":
			if orientar(solo(34.84,-106),"Desça a trilha até a Enseada Norte","",1.68):
				parar()
				await posicionar(solo(35.64,-106.41),solo(35,-105.46),solo(29,-106))
				acompanhar()
				await dizer(0,3.71)
				mudar("tabuas")
				devolver()
		"tabuas":
			if orientar(solo(32.16,-107.12),"Olhe as tábuas perto da marca do barco","E   Examine as tábuas") and agir:
				parar()
				virar(j,solo(32,-108.2))
				plano(Vector3(30.01,3.26,-108.83),Vector3(32.32,1.83,-107.29))
				SomDaCena.tocar("madeira_impacto")
				await dizer(1,3.02)
				mudar("fogueira")
				devolver()
		"fogueira":
			if orientar(solo(29.48,-105.53),"Procure o resto da fogueira","E   Examine as cinzas frias") and agir:
				await investigar()
				mudar("pedra")
				devolver()
		"pedra":
			if orientar(solo(26.77,-106.33),"Procure um sinal na pedra","Q   Troque para o Caju") and troca:
				parar()
				plano_acao("subir")
				mudar("subir")
				ocupado = false
		"subir":
			dica("W   Escale a pedra com Caju")
			if Input.is_action_pressed("mover_frente"):
				await escalar()
				mudar("caixas")
				devolver()
		"caixas":
			if int(tempo*2.)%6==0 and tempo-ultimo_passo>2.:
				ultimo_passo = tempo
				SomDaCena.tocar("madeira_impacto",cena.caido.position,-4.,1.16)
			if orientar(solo(24.34,-102.36),"Siga o ruído até as caixas azuis","E   Espie sob o caixote") and agir:
				await notar()
				mudar("corda")
				ocupado = false
		"corda":
			dica("Q   Troque para o Caju (ele solta a corda)")
			if troca:
				await desatar()
				plano_acao("empurrao")
				mudar("empurrao")
				ocupado = false
		"empurrao":
			dica("E   Empurre a caixa com o menino")
			if agir:
				await libertar()
				mudar("passos")
				devolver()
		"passos": seguir_tatu(dt)
		"fruta":
			if orientar(solo(23.6,-95.28),"Chegue devagar até a toca","E   Ofereça uma fruta da ilha") and agir:
				await vinculo()
				mudar("forma")
				devolver()
		"forma":
			if orientar(solo(23.37,-94.96),"Volte à toca","E   Vire Tatu-Casco  ·  2 de 8 formas") and agir:
				await transformar()
				mudar("rolar")
				devolver()
		"rolar","parede": tocar_forma(dt)
		"bau":
			if orientar(solo(9.56,-96.06),"Procure o baú na gruta","E   Abra o baú quebrado") and agir:
				await examinar()
				mudar("atalho")
				devolver()
		"atalho":
			var destino = solo(3.16,-96.3) if j.position.x>4.14 and j.position.z> -98. else solo(3,-108.64)
			if orientar(destino,"Atravesse o túnel até a luz da praia") and j.position.z< -106:
				parar()
				plano(Vector3(3.16,3.21,-107.09),Vector3(3,1.28,-114.9))
				await dizer(16,3.48)
				mudar("barco")
				devolver()
		"barco":
			if orientar(solo(3,-113.75),"Volte ao barco","E   Parta para o Posto das Falésias") and agir:
				await embarcar()
				mudar("fim")
				dica("Rumo ao Posto das Falésias  ·  Fim do capítulo 9")
				partiu.emit(bagagem)
