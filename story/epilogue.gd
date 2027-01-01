extends "res://story/epilogue_scenes.gd"

signal terminou(bagagem:Dictionary)
signal mundo_livre(bagagem:Dictionary)
signal navegar(bagagem:Dictionary, destino:String)
signal sonho_secreto(bagagem:Dictionary)

const SAVE = "user://epilogo.cfg"
const INICIO = ["mar","porto","reboque","chegada","vila","ceia","taverna","baile","pier","bussola","creditos","livre"]
const MONTAGEM = {"mar":0.,"porto":3.,"reboque":8.5,"chegada":11.85}
const PRESENTES = {"espada":false,"espada_devolvida":true,"barco_avo":true,"bussola_livre":true,"bussola_consertada":true,"modo_livre":true,"epilogo":true}
var etapa = ""
var trecho = ""
var tempo = 0.
var rota = 0
var pad = Legenda.controle
var passeio = []
var pegadas = []
var perto = ""
var conversa = ""
var alvo = Vector3.ZERO
var socorros = 0
var agua = 0.
var apoios = []
var carta = preload("res://story/free_epilogue.gd").new()
var desafio
var caminha = false
var espera_porta = 0.

static func continuar(arvore: SceneTree):
	var e = preload("res://story/point.gd").ler(SAVE,INICIO)
	return abrir(e.bagagem,arvore,e.trecho) if e else null


static func abrir(mochila:Dictionary,arvore:SceneTree,onde="mar"):
	var cap = new()
	cap.name = "VoltaParaCasa"
	cap.bagagem = mochila.duplicate(true)
	if arvore.current_scene:
		var velho = arvore.current_scene
		arvore.root.remove_child(velho)
		velho.queue_free()
	arvore.root.add_child(cap)
	arvore.current_scene = cap
	if onde not in INICIO: onde = "mar"
	cap.montar(onde in MONTAGEM)
	cap.restaurar(onde)
	return cap

func salvar():
	var e = {"trecho":trecho,"bagagem":bagagem.duplicate(true)}
	if get_tree().has_meta("campanha"):
		get_tree().get_meta("campanha").call({"epilogo":e})
		return
	var cfg = ConfigFile.new()
	cfg.set_value("jogo","ponto",e)
	if cfg.save(SAVE+".novo")!=OK or DirAccess.rename_absolute(ProjectSettings.globalize_path(SAVE+".novo"),ProjectSettings.globalize_path(SAVE))!=OK:
		push_warning("Falha ao salvar o epílogo")

func marcar(nome):
	etapa = nome
	tempo = 0.
	rota = 0
	perto = ""
	plano = ""
	dizer(-1)
	guia.hide()
	tela.objetivo("")
	tela.pular.text = ""
	if nome in INICIO:
		trecho = nome
		salvar()

func restaurar(nome):
	parar()
	if nome in MONTAGEM:
		SOM.lugar("mar_aberto","barco_agua")
		MUS.tocar("08-Na-Volta-pra-Casa")
		marcar(nome)
		if nome=="mar" and DisplayServer.get_name()!="headless":
			# Preparar o cais e o elenco durante a abertura do quadro.
			tela.preto.color.a = 1.
			chegada(3.1,true)
			etapa = "preparo"
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			etapa = "mar"
			tempo = 0.
			dizer(-1)
			tela.escurece(0.,.48)
		chegada(MONTAGEM[nome])
		return
	bagagem.barco_rebocado = true
	for a in familia.values(): a.hide()
	SOM.lugar("mar_praia")
	MUS.tocar("10-Depois-do-Sol_loop")
	match nome:
		"vila": desembarcar()
		"ceia","taverna","baile": entrar(nome)
		"pier": voltar()
		"bussola","creditos":
			j.position = cais(-10.52,18.3)
			m.position = cais(-10.89,17.64)
			preparar_entrega()
			if nome=="creditos":
				espada.hide()
				maos.peso = 0.
				pai.pose.peso = 0.
				entrega(18.)
				creditos()
			else: marcar("bussola")
		"livre":
			livre(false)
			var lugar = bagagem.get("destino_livre","vila")
			if lugar!="vila" and lugar in carta.PORTOS:
				parar()
				carta.viajar(self,lugar)

func colocar(p,giro):
	if m.estado==Companheiro.Estado.NAS_COSTAS: m._descer_das_costas(true)
	j.position = p
	m.position = p+Vector3(.65,.04,.14).rotated(Vector3.UP,giro)
	for b in [j,m]:
		b.angulo_frente = giro
		b.corpo.rotation.y = giro
		b.velocity = Vector3.ZERO
		b.reset_physics_interpolation()
	vila.camera._guinada = giro
	vila.camera._inclinacao = -.24
	vila.camera.teletransportar()

func andar(dentro=false):
	if dentro:
		sala.camera.make_current()
		sala.lente.seguir(j,0.)
	else: vila.camera.camera.make_current()
	j.set_physics_process(true)
	m.set_physics_process(true)
	agua = 0.
	apoios.clear()

func caminho():
	# A fachada abre do lado oposto ao mar. Passe pelo beiral oeste.
	return [cais(-10,6.8),Vector3(98.4,1.35,38.67),Vector3(96.86,1.41,43.72),
		Vector3(100.56,1.4,46.56),vila.ponto("tavern",0,1.61)]

func desembarcar():
	bagagem.barco_rebocado = true
	for a in familia.values(): a.hide()
	vila.descansar()
	colocar(cais(-10,17.72,.05),2.4)
	passeio = caminho()
	marcar("vila")
	andar()

func entrar(nome="ceia"):
	parar()
	vila.interior(true)
	SOM.lugar("taverna","lareira")
	MUS.tocar("07-Mesa-Comprida_loop")
	colocar(sala.to_global(Vector3(0,.04,4.23)),0.)
	vestir_sala()
	marcar(nome)
	if nome=="taverna": andar(true)
	elif nome=="baile":
		colocar(sala.to_global(Vector3(2.84,.04,2.13)),0.)
		lembrar(0.)
	else:
		SOM.tocar("prato")
		sala.lente.olhar(Vector3(.17,1.59,1.54),Vector3(.02,.84,.52),34.)

func voltar():
	parar()
	vila.interior(false)
	SOM.lugar("mar_praia")
	MUS.tocar("10-Depois-do-Sol_loop")
	passeio = caminho()
	colocar(passeio.pop_back()+Vector3.UP*.05,1.02)
	# Deixe o lado da varanda para o pai ao sair da taverna.
	m.position = j.position+Vector3(-.69,.04,.16).rotated(Vector3.UP,1.02)
	m.reset_physics_interpolation()
	passeio.reverse()
	passeio.append(cais(-10,18.24))
	for a in familia.values(): a.hide()
	pai.show()
	pai.de_pe(vila.ponto("tavern",.31,.91),j.position)
	pegadas = [j.position]
	marcar("pier")
	andar()

func seguir_pai(dt):
	if j.is_on_floor() and (pegadas.is_empty() or j.position.distance_to(pegadas[-1])>.24):
		pegadas.append(j.position)
	var move = pegadas.size()>5 or (not pegadas.is_empty() and pai.position.distance_to(j.position)>1.86)
	if move:
		var p = pegadas[0]
		var d = p-pai.position
		var vel = clampf(2.4+(pegadas.size()-6)*1.12,2.4,6.2)
		pai.position = pai.position.move_toward(p,vel*dt)
		pai.rotation.y = lerp_angle(pai.rotation.y,atan2(-d.x,-d.z),minf(1,dt*12.))
		if pai.position.distance_to(p)<.04: pegadas.pop_front()
	if move!=caminha:
		caminha = move
		pai.toca(&"andar" if move else &"parado",1.56 if move else 1.,.17)

func chave():
	return "X" if pad else "E"

func orientar(texto,mostrar=true):
	tela.objetivo(texto)
	guia.visible = mostrar and j.position.distance_to(alvo)>1.35
	if not guia.visible: return
	var cam = get_viewport().get_camera_3d()
	var ponto = alvo+Vector3.UP*1.41
	var meio = get_viewport().get_visible_rect().size*.5
	# Na sala, a soleira pode estar à frente da câmera e a porta atrás.
	var referencia = ponto if etapa=="taverna" else alvo
	var d
	if cam.is_position_behind(referencia):
		var l = cam.to_local(referencia)
		d = Vector2(l.x,l.z).normalized()*3000.
	else: d = cam.unproject_position(ponto)-meio
	guia.position = meio+d/maxf(1.,maxf(absf(d.x)/(meio.x-95),absf(d.y)/(meio.y-130)))-Vector2(36,16)
	guia.text = "%d m" % ceili(j.position.distance_to(alvo))

func rua(agir,dt):
	if vila.dentro:
		guia.hide()
		tela.objetivo("Saia pela porta do quarto")
		return
	if etapa=="pier": seguir_pai(dt)
	var fim = passeio.size()-1
	if j.position.distance_to(passeio[fim])<1.6: rota = fim
	while rota<fim:
		var p = passeio[rota]
		var q = passeio[rota+1]
		if j.position.distance_to(p)>1.14 and j.position.distance_to(q)>p.distance_to(q)-.42: break
		rota+=1
	alvo = passeio[rota]
	# Contorne a quina pelo lado livre. O comando manual tem prioridade.
	if etapa=="vila" and rota>=2 and vila.camera._tempo_sem_mexer>.9:
		var azimute = lerp_angle(2.4,TAU-.64,smoothstep(39.,46.,j.position.z))
		vila.camera._guinada = rotate_toward(vila.camera._guinada,azimute,dt*2.7)
	var perto_do_fim = rota==fim and j.position.distance_to(alvo)<1.36
	if etapa=="vila":
		orientar(chave()+"   Entrar na taverna" if perto_do_fim else "Vá à taverna da vovó",not perto_do_fim)
		if agir and perto_do_fim and j.is_on_floor(): transicao(true)
	else:
		orientar(chave()+"   Devolver a espada ao papai" if perto_do_fim else "Vá com o papai até a ponta do píer",not perto_do_fim)
		if agir and perto_do_fim and j.is_on_floor():
			parar()
			pai.toca(&"parado")
			marcar("encontro")

func transicao(entrada):
	parar()
	marcar("porta")
	SOM.tocar("porta")
	await tela.escurece(1.,.27).finished
	if entrada: entrar()
	else: voltar()
	tela.escurece(0.,.32)

func taverna(agir,dt):
	sala.lente.seguir(j,dt)
	var p = sala.to_local(j.position)
	var dist = 1.52
	perto = ""
	for nome in familia:
		var d = p.distance_to(sala.LUGARES[nome])
		if d<dist:
			perto = nome
			dist = d
	var sair = absf(p.x)<1.5 and p.z>5.04
	if sair:
		tela.objetivo(chave()+"   Ir com o papai até o píer")
	elif perto!="":
		var texto = "Conversar com "+perto if perto.begins_with("Vov") else "Como vocês se conheceram?"
		tela.objetivo(chave()+"   "+texto)
	else: tela.objetivo("Converse com a família ou volte ao píer")
	# O marcador da porta não substitui o convite para conversar.
	if espera_porta>=0.:
		alvo = sala.to_global(Vector3(0,0,6.65))
		if sair or (agir and perto!="") or sala.camera.is_position_in_frustum(alvo+Vector3.UP*1.41):
			espera_porta = -1. if guia.visible else 0.
		elif guia.visible or j.velocidade_plana<.12:
			espera_porta += dt
			if espera_porta>=8.: espera_porta = -1.
		else: espera_porta = 0.
		if espera_porta>=3.:
			orientar(tela.alvo.text)
			guia.text = "Porta"
		else: guia.hide()
	if not agir or not j.is_on_floor(): return
	if sair: transicao(false)
	elif perto!="":
		parar()
		conversa = perto
		virar(j,familia[perto].position-j.position)
		if perto.begins_with("Vov"):
			bagagem["falou_vovo" if perto=="Vovô" else "falou_vovo_cozinheira"] = true
			marcar("conversa")
			dizer(2 if conversa=="Vovó" else 3)
			var a = familia[conversa]
			a.de_pe(a.position,j.position)
			var alvo_local = sala.to_local(a.position)
			if conversa=="Vovô" and p.x<alvo_local.x:
				sala.lente.olhar(Vector3(-4.84,1.61,-2.36),alvo_local+Vector3(-.25,1.,.04),41)
			else:
				sala.lente.olhar(alvo_local+Vector3(1.37,1.64,2.58),alvo_local+Vector3.UP*.96,37)
		else:
			marcar("baile")
			lembrar(0.)

func creditos():
	dizer(-1)
	bagagem.merge(PRESENTES,true)
	titulo.show()
	titulo.text = "Bússola das Marés"
	marcar("creditos")

func livre(emitir=true):
	bagagem.merge(PRESENTES,true)
	titulo.hide()
	titulo.offset_top = 92
	espada.hide()
	estojo.hide()
	bussola.hide()
	maos.peso = 0.
	for a in familia.values(): a.hide()
	carta.montar(self)
	marcar("livre")
	colocar(cais(-10,17.7,.03),-1.6)
	m._definir_estado(Companheiro.Estado.PARADO)
	andar()
	alvo = cais(-9.24,16.51)
	if emitir:
		mundo_livre.emit(bagagem.duplicate(true))
		terminou.emit(bagagem.duplicate(true))

func resgatar(dt):
	# Acompanhe também o passeio pela Vila fora do caminho sugerido.
	# O penúltimo apoio evita recolocar o menino na beirada da água.
	if j.is_on_floor() and j.position.y>.54 and (apoios.is_empty() or j.position.distance_to(apoios[-1])>.97):
		apoios.append(j.position)
		if apoios.size()>2: apoios.pop_front()
	agua = agua+dt if j.position.y<.06 else 0.
	if agua<1.2 and j.position.y> -3.: return
	socorros+=1
	agua = 0.
	var ponto = cais(-10,13.4,.08)
	if etapa=="pier" and rota<3: ponto = vila.ponto("tavern",0,1.61,.07)
	var giro = 2.4 if etapa=="vila" else 2.4-PI
	if not apoios.is_empty():
		ponto = apoios[0]+Vector3.UP*.08
		giro = vila.camera._guinada
	elif etapa=="pier": rota = 0 if ponto.z>40 else passeio.size()-1
	elif etapa=="vila": rota = 0
	# A subida automática não pode continuar depois do resgate no cais.
	j._saida_t = -1.
	j._empurra_borda = 0.
	j._trajeto.clear()
	j._topo_t = -1.
	j._definir_estado(Jogador.Estado.PARADO)
	colocar(ponto,giro)
	if etapa=="pier":
		pai.position = j.position+Vector3(-.57,0,.34).rotated(Vector3.UP,giro)
		pegadas = [j.position]
	SOM.tocar("voltar_menino")

func _input(e):
	var anterior = pad
	pad = Legenda.dispositivo(e)
	if etapa=="carta" and anterior!=pad: carta.mostrar(self)

func _physics_process(dt):
	tempo += dt
	var agir = Input.is_action_just_pressed("agir")
	if etapa in MONTAGEM:
		var t = tempo+MONTAGEM[etapa]
		for nome in MONTAGEM:
			if MONTAGEM[nome]>MONTAGEM[etapa] and t>=MONTAGEM[nome]:
				marcar(nome)
				break
		chegada(t)
		if t>=20.54: desembarcar()
		return
	match etapa:
		"vila","pier":
			resgatar(dt)
			rua(agir,dt)
		"ceia":
			if tempo<2.1:
				sala.lente.olhar(Vector3(.17,1.59,1.54),Vector3(.02,.84,.52),34.+tempo*4.)
			elif tempo<4.2:
				sala.lente.olhar(Vector3(0,2.27,4.14),Vector3(0,.94,.13),63.)
			else:
				marcar("taverna")
				andar(true)
		"taverna": taverna(agir,dt)
		"conversa":
			acenar(familia[conversa],tempo)
			if tempo>3.32:
				vestir_sala()
				marcar("taverna")
				andar(true)
		"baile":
			lembrar(tempo)
			if tempo>15.35:
				bagagem.baile = true
				vestir_sala()
				marcar("taverna")
				andar(true)
		"encontro":
			j.position = j.position.move_toward(cais(-10.52,18.3),dt*2.35)
			m.position = m.position.move_toward(cais(-10.89,17.64),dt*3.1)
			pai.position = pai.position.move_toward(cais(-9.55,18.31),dt*2.75)
			if tempo>.85:
				preparar_entrega()
				marcar("bussola")
		"bussola":
			entrega(tempo)
			if tempo>=19.1: creditos()
		"creditos":
			poente(4.82+tempo)
			if tempo>2.65:
				titulo.offset_top = 47
				titulo.add_theme_font_size_override("font_size",39)
				titulo.text = "Paisagens   ·   Shadeland, de Shikhar\nTrilha original   ·   Viagem"
			if tempo>5.64: livre()
		"livre":
			if vila.dentro:
				guia.hide()
				tela.objetivo("Saia pela porta do quarto")
				return
			resgatar(dt)
			if not desafio:
				desafio = load("res://combat/bosses/crab_king.gd").new()
				desafio.ligar(self)
			if desafio.atualizar(dt): return
			var aqui = j.position.distance_to(alvo)<2.13
			orientar(chave()+"   Escolher destino" if aqui else "Explore a vila ou volte ao barco",not aqui)
			if aqui and agir: carta.abrir(self)
		"carta": carta.escolher(self,agir)
		"visita": carta.visitar(self,agir)
		"sonho": carta.sonhar(self,agir,dt)
