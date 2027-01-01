extends "bell_tower_stage.gd"
signal justica_feita(bagagem:Dictionary)
signal terminou(bagagem:Dictionary)
const INICIO = ROTA
const SAVE = "user://torre_sino.cfg"
var anel = 0
var desvio = 0.
var passagem = 0.
var ventania = 0.
var lembrete_relogio = ""
var usou_relogio = ""
var avisou_relogio = false

static func carga_revisao():
	var carga = preload("res://menu/campaign.gd").equipamento(7)
	carga.merge({"selo_sol":true,"gaviao":true,"tatu":true,"recado_mae":true,"prova_sol":true,"segundo_sonho":true,"pai_encontrado":true,"emblema_confirmado":true,"levar_prova":true,"fresta_torre":true,"peixe":true,"plano_pequenos":true,"fortaleza_infiltrada":true,"subsolo_torre":true,"pai_preparado":true})
	return carga

static func continuar(arvore:SceneTree):
	var cfg = ConfigFile.new()
	if cfg.load(SAVE)!=OK: return null
	var e = cfg.get_value("jogo","ponto",{})
	if e is Dictionary and e.get("trecho") in ROTA and e.get("bagagem") is Dictionary:
		return abrir(e.bagagem,arvore,e.trecho)
	return null

static func abrir(mochila:Dictionary,arvore:SceneTree,onde="fresta"):
	var cap = new()
	cap.name = "TorreDoSino"
	cap.bagagem = mochila.duplicate(true)
	if arvore.current_scene:
		var velho = arvore.current_scene
		arvore.root.remove_child(velho)
		velho.queue_free()
	arvore.root.add_child(cap)
	arvore.current_scene = cap
	cap.construir()
	cap.restaurar(onde if onde in ROTA else "fresta")
	return cap

func salvar():
	var e = {"trecho":trecho,"bagagem":bagagem.duplicate(true)}
	if get_tree().has_meta("campanha"):
		get_tree().get_meta("campanha").call({"torre_sino":e})
		return
	var cfg = ConfigFile.new()
	cfg.set_value("jogo","ponto",e)
	if cfg.save(SAVE+".novo")!=OK or DirAccess.rename_absolute(ProjectSettings.globalize_path(SAVE+".novo"),ProjectSettings.globalize_path(SAVE))!=OK:
		push_warning("Falha ao salvar o capítulo da Torre do Sino")

func marca(nome):
	trecho = nome
	mudar(nome)
	salvar()

func restaurar(nome):
	var i = ROTA.keys().find(nome)
	j.position = ROTA[nome]
	m.position = j.position+Vector3(.78,0,.17)
	if i<3:
		situar("Fresta")
		m.position = Mapa.BASE_CORDA
		if i>=1:
			for a in mapa.ventos: a.hide()
			forma_ave(true)
		if i==2:
			mapa.corda.show()
			mapa.vidro.rotation.y = -1.73
			m.position = Vector3(1.48,3.8,2.55)
		else: mapa.corda.hide()
	elif i<5:
		situar("Salao")
		if nome=="prova": andar()
		else: mapa.emblema.show()
	else:
		situar("Torre")
		mapa.ponte.visible = nome=="escada"
		if nome=="escada": andar()
		if nome in ["cordas","ponte"]: m.position = Vector3(1.59,1.3,-.31)
		if i>=6: no_elevador()
		if i>=8: andar()
		if i>=9:
			for a in guardas: a.hide()
			andar(false)
			m.position = Vector3(-2.91,0,-33.5)
		if i>=10:
			parar()
			campanario()
			andar(false)
		if i>=11:
			parar()
			m.position = Vector3(1.6,0,-33.95)
			rendido()
		if nome=="fim":
			reuniao()
			otavio.hide()
			sabre.hide()
			for a in companhia: a.hide()
			frente(j,pai.position)
			pai.de_pe(pai.position,j.position)
	if i>=4: bagagem.emblema_encaixado = true
	if i>=5: bagagem.registro_revelado = true
	if i>=10: bagagem.elevador_travado = true
	if i>=11: bagagem.livro_salvo = true
	if nome=="fim": liberar_familia()
	marca(nome)
	camera_jogo()
	reset_physics_interpolation()

func forma_ave(sim):
	j.visible = not sim
	ave.visible = sim
	if sim:
		ave.position = j.position
		anim(ave,"pousado")

func camera_jogo():
	var p = j.position
	match etapa:
		"fresta": plano(Vector3(-4.84,-8.62,5.08),Vector3(.34,-10.03,1.68),48)
		"voo":
			var v = ave.position
			var adiante = v.lerp(Mapa.CORRENTES[anel],.3)
			plano(v+Vector3(-2.4,1.62,6.45),adiante+Vector3(0,.71,0),57)
		"janela","veredito": plano(Vector3(3.55,6.31,7.74),Vector3(.03,5.52,1.24))
		"subir":
			var v = m.position
			plano(v+Vector3(2.42,.97,2.1),v+Vector3(-.35,.49,-.2))
		"prova","mae":
			var v = Vector3(p.x*.68,0,minf(-3.,p.z))
			plano(v+Vector3(0,2.51,3.56),v+Vector3(0,.82,-2.05),55)
		"escada","ponte":
			plano(Vector3(p.x*.54,p.y+2.35,p.z+4.13),Vector3(p.x*.54,p.y+1.,p.z-4.1),54)
		"planar":
			plano(p+Vector3(-2.87,1.55,4.27),p+Vector3(1.,-.6,-2.),57)
		"cordas":
			var v = m.position
			plano(Vector3(v.x-.44,2.57+(v.y-1.3)*.33,v.z+2.88),Vector3(v.x-.41,1.62+(v.y-1.3)*.52,v.z-1.26),55)
		"guardas","peso":
			var v = Vector3(p.x*.59,0,p.z)
			plano(v+Vector3(0,2.68,4.28),v+Vector3(0,.71,-2.8),52)
		"sino","perdao":
			var v = Vector3(p.x*.59,0,p.z)
			plano(v+Vector3(-.62,1.97,4.02),Vector3(0,1.77,minf(-34.9,p.z-1)),55)
		"fim": plano(Vector3(2.38,1.62,-30.51),Vector3(-.37,.96,-33.89),45)

func voo(dt):
	var fim = anel==4
	var alvo_voo = Mapa.CORRENTES[anel]
	var v = Input.get_vector("mover_esquerda","mover_direita","mover_frente","mover_tras")
	var a = j.position
	var proximo = a.move_toward(alvo_voo,dt*4.25*maxf(0,-v.y))
	desvio = clampf(move_toward(desvio,v.x*1.6 if not fim else 0.,dt*2.7),-1.6,1.6)
	j.position = proximo
	ave.position = proximo+Vector3.RIGHT*desvio
	if a!=proximo: ave.look_at(to_global(ave.position+proximo-a))
	ave.rotation.z = -.37*v.x
	if proximo.distance_to(alvo_voo)<.055 and absf(desvio)<1.02:
		if fim:
			ave.rotation = Vector3.ZERO
			forma_ave(true)
			marca("janela")
		else:
			mapa.ventos[anel].hide()
			SOM.tocar("asas")
			anel+=1
	elif absf(desvio)>1.02: pedir("Pare de virar para voltar ao vento")
	else: pedir("W   Pouse junto à janela" if fim else "W   Siga o vento   ·   %d / 4   ·   A / D   Ajuste o voo"%(anel+1))

func soltar():
	travar()
	SOM.tocar("cordame")
	mapa.corda.show()
	mapa.corda.scale.y = .02
	var t = create_tween().set_parallel()
	t.tween_property(mapa.corda,"scale:y",1.,.86)
	t.tween_property(mapa.vidro,"rotation:y",-1.73,1.13)
	await t.finished
	mudar("troca")

func subir(dt):
	var eixo = Input.get_axis("mover_tras","mover_frente")
	m.position.y = clampf(m.position.y+eixo*4.5*dt,-11.,3.8)
	m._definir_estado(Companheiro.Estado.ANDANDO if eixo else Companheiro.Estado.PARADO)
	m.corpo.rotation.y = .19*sin(m.position.y*5.)
	garras.peso = 1.
	var h = .46*sin(m.position.y*5.)
	garras.alvo = {&"bracoD":Vector3(-.32,.41+h,.8),&"bracoE":Vector3(.32,.41-h,.8),&"antebracoD":Vector3(.34,.92+h,.34),&"antebracoE":Vector3(-.34,.92-h,.34)}
	pedir("W   Suba pela corda da bandeira com Caju")
	if m.position.y>=3.799:
		garras.peso = 0.
		m._definir_estado(Companheiro.Estado.PARADO)
		marca("veredito")

func veredito():
	travar()
	situar("Salao")
	plano(Vector3(.5,4.9,-1.6),Vector3(0,1.14,-11.43),36)
	await falar(0,3.35)
	plano(Vector3(-1.85,1.72,-9.6),Vector3(0,1.33,-12.49),40)
	await falar(1,3.)
	plano(Vector3(2.12,1.66,-5.17),Vector3(0,3.19,-.37),58)
	j.position = Vector3(-.25,4.04,.46)
	m.position = Vector3(.65,3.8,.31)
	ave.position = j.position
	anim(ave,"bater_asas")
	SOM.tocar("asas")
	deslizar(m,Vector3(.84,0,-3.3),1.53,.63)
	await deslizar(ave,ROTA.prova,1.48,.68).finished
	j.position = ave.position
	forma_ave(false)
	SOM.tocar("voltar_menino")
	plano(Vector3(.85,1.28,-5.49),Vector3(.32,.76,-3.24),42)
	await falar(2,2.75)
	rei.posar({&"bracoD":Vector3(-.46,0,.91),&"antebracoD":Vector3(-.05,.44,1)},.33)
	plano(Vector3(1.21,1.67,-9.36),Vector3(-.41,1.17,-12.36),46)
	await falar(3,3.)
	rei.solta()
	andar()
	marca("prova")

func encaixar():
	travar()
	frente(j,Mapa.PUNHO)
	maos.alvo = ABRACAR
	maos.peso = 1.
	await deslizar(j,ROTA.mae,.39).finished
	var p = Mapa.PUNHO+Vector3.UP*.014
	mapa.emblema.position = p+Vector3(.13,.5,.34)
	mapa.emblema.show()
	plano(p+Vector3(.08,.99,.43),p+Vector3(.23,0,0),45)
	await deslizar(mapa.emblema,p,1.2).finished
	SOM.tocar("medalhao")
	mapa.brilho.light_energy = .41
	await espera(1.36)
	maos.peso = 0.
	bagagem.emblema_encaixado = true
	rei.de_pe(REI,VILAO)
	plano(Vector3(1.86,1.68,-9.31),Vector3(1,1.27,-12.21),41)
	await falar(4,2.6)
	plano(Vector3(-.11,1.59,-11.33),VILAO+Vector3.UP*1.36,33)
	await falar(5,3.4)
	marca("mae")

func chegada():
	travar()
	frente(j,Vector3(-6,0,-10.71))
	mostrar(mae,Vector3(-7.48,0,-10.55),REI)
	mostrar(capitao,Vector3(-8.03,0,-11.51),REI)
	mae.posar(ABRACAR)
	livro.show()
	livro_com = mae
	SOM.tocar("porta")
	companhia[0].hide()
	plano(Vector3(-2.71,1.24,-10.55),Vector3(-6.64,1.14,-10.89),45)
	for i in 2: create_tween().tween_property(mapa.portas[i],"position:z",-10.75+(-1 if i==0 else 1)*2.87,.56).set_trans(Tween.TRANS_SINE)
	await espera(.44)
	capitao.anda(Vector3(-4.4,0,-11.27),1.36)
	mae.anda(Vector3(-3.2,0,-9.54),1.36)
	await falar(6,3.33)
	plano(Vector3(-2.21,1.34,-9.1),j.position+Vector3.UP*.9,42)
	await falar(7,1.48)
	plano(Vector3(-.97,1.51,-7.51),Vector3(-2.34,1.21,-9.72),42)
	mae.anda(Vector3(-1.54,0,-9.57),1.12)
	await falar(8,2.81)
	livro_com = null
	mae.solta()
	await deslizar(livro,Vector3(-.72,.95,-9.3),.52,.17).finished
	SOM.tocar("papel_abrir")
	mae.de_pe(mae.position,REI)
	plano(Vector3(.18,1.91,-8.04),Vector3(-1.07,1.26,-9.56),44)
	await falar(9,3.65)
	plano(Vector3(1.65,1.61,-11.66),Vector3(.08,1.45,-12.45),35)
	companhia[1].anda(Vector3(4.31,0,-9.13),1.37)
	await falar(10,3.84)
	companhia[1].de_pe(companhia[1].position,Vector3(2.4,0,-10.65))
	plano(Vector3(1.72,2.5,-6.46),Vector3(.06,1.01,-10.03),52)
	diz(11)
	await otavio.anda(Vector3(-.29,0,-10.31),2.68).finished
	otavio.posar({&"bracoE":Vector3(.06,-.69,.67),&"antebracoE":Vector3(-.13,-.05,1.)},.17)
	await espera(.2)
	livro_com = otavio
	SOM.tocar("pegar")
	plano(Vector3(2.62,1.59,-7.44),Vector3(3.22,1.03,-10.72),57)
	await otavio.anda(Vector3(6.76,0,-10.76),3.7).finished
	diz(-1)
	otavio.solta(.1)
	await tela.escurece(1.,.28).finished
	bagagem.registro_revelado = true
	situar("Torre")
	j.position = ROTA.escada
	m.position = j.position+Vector3(.8,0,0)
	frente(j,Vector3.ZERO)
	frente(m,Vector3.ZERO)
	reset_physics_interpolation()
	andar()
	marca("escada")
	camera_jogo()
	tela.escurece(0.,.35)

func derrubar():
	travar()
	plano(Vector3(.57,1.49,-11.69),Vector3(0,1.19,-14.53),40)
	await falar(12,3.6)
	plano(Vector3(12.7,5.37,-2.),Vector3(0,1.4,-7.),56)
	SOM.tocar("madeira_quebra")
	otavio.anda(Vector3(0,0,-27.1),4.35).finished.connect(func():
		if etapa in ["ponte","planar","cordas","escada"]: otavio.anda(Vector3(4.5,0,-29.22),3.7))
	var t = create_tween().set_parallel()
	t.tween_property(mapa.ponte,"rotation:x",-1.42,1.39).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(mapa.ponte,"position:y",-3.,1.55)
	await t.finished
	mapa.ponte.hide()
	await saltar(Vector3(1.59,1.3,-.31),.63,.67)
	await deslizar(j,ROTA.ponte,.42).finished
	marca("ponte")

func planar(dt):
	var v = Input.get_vector("mover_esquerda","mover_direita","mover_frente","mover_tras")
	passagem = clampf(passagem-v.y*dt*.29,0.,1.)
	j.position = ROTA.ponte.lerp(ROTA.cordas,passagem)
	j.position.x = -minf(1.,sin(passagem*PI)*1.46)*(4.89+1.09*clampf(-v.x,-1,1))
	j.position.y = sin(passagem*PI)*2.45
	ave.position = j.position
	ave.rotation.y = cos(passagem*PI)*.57
	ave.rotation.z = -.21*v.x
	pedir("W   Plane por fora da ponte até a outra margem")
	if passagem>=1.:
		forma_ave(false)
		SOM.tocar("voltar_menino")
		marca("cordas")

func tempo_parado():
	if congelado>0: return
	congelado = 5.
	usou_relogio = etapa
	SOM.tocar("pausa")
	for a in guardas: a.toca(&"parado")

func cordas(dt):
	pedir("L   Pare o tempo e ajude o Caju" if congelado<=0 else "W   Atravesse com Caju   ·   %.1f s"%congelado)
	var v = Input.get_axis("mover_tras","mover_frente")
	var antes = m.position.z
	m.position.z = clampf(antes-v*4.5*dt,-13.74,-.31)
	m.velocidade_plana = absf(m.position.z-antes)/dt
	# Um pêndulo pode parar exatamente sobre a corda. O salto depende
	# da posição em que a engrenagem ficou congelada, inclusive na volta.
	var salto = 0.
	for p in mapa.pendulos:
		var x = 3.25*sin(p.rotation.z)
		if absf(x-m.position.x)>.875: continue
		var distancia = absf(m.position.z-p.position.z)
		var arco = maxf(0.,1.-pow(distancia/1.61,2.))
		salto = maxf(salto,arco*(4.58-3.25*cos(p.rotation.z)-1.3+.81))
	m.position.y = 1.3+salto
	var estado = Companheiro.Estado.CORRENDO if m.velocidade_plana>0. else Companheiro.Estado.PARADO
	m._definir_estado(Companheiro.Estado.PULANDO if salto>.06 else estado)
	m.corpo.rotation.y = 0 if v>=0 else PI
	if congelado<=0 and m.position.z<-.75 and m.position.z> -13.1:
		recuar(true)
	elif m.position.z<=-13.739:
		travar()
		await saltar(Vector3(.85,0,-15.31),.57,.32)
		congelado = 0
		no_elevador()
		andar()
		marca("guardas")

func recuar(fio):
	travar()
	recuos += 1
	SOM.tocar("mico_aviso" if fio else "pedra_aviso")
	if not avisou_relogio and usou_relogio!=etapa:
		avisou_relogio = true
		lembrete_relogio = "Use o relógio para parar o tempo" if fio else "Os guardas viram você! Pare o tempo"
	else:
		pedir("Use o relógio para parar o tempo" if fio else "Os guardas viram você! Use o relógio antes de passar")
	if fio:
		if m.position.z< -3.2:
			await tela.escurece(1.,.21).finished
			m.position = Vector3(1.59,1.3,-.31)
			m._definir_estado(Companheiro.Estado.PARADO)
			camera_jogo()
			reset_physics_interpolation()
			await tela.escurece(0.,.26).finished
		else:
			await saltar(Vector3(1.59,1.3,-.31),.81,.57)
	else:
		deslizar(m,Vector3(.86,0,-16.2),.93,.32)
		await deslizar(j,Vector3(0,0,-16.24),.93,.18).finished
		andar()
	lembrete_relogio = ""
	ocupado = false

func no_elevador():
	mostrar(otavio,Vector3(4.5,.04,-29.22),Vector3(0,0,-24))
	for a in guardas: a.toca(&"andar")

func patrulha(dt):
	if congelado>0:
		congelado = maxf(0,congelado-dt)
		if congelado<=0:
			SOM.tocar("retomar")
			for a in guardas: a.toca(&"andar")
		return
	mapa.mecanismos(dt)
	for i in 2:
		var a = guardas[i]
		var u = mapa.hora*1.2+i*PI
		a.position.x = sin(u)*1.48
		a.rotation.y = -PI*.5 if cos(u)>0 else PI*.5

func perseguir():
	travar()
	for a in guardas:
		a.anda(Vector3(a.position.x,0,-15),3.3).finished.connect(a.hide)
	congelado = 0.
	frente(j,Vector3(-2.91,0,-33.5))
	plano(j.position+Vector3(-.78,1.38,-2.36),j.position+Vector3(.12,.89,0),42)
	await falar(13,2.64)
	var destino = Vector3(-2.91,0,-33.5)
	m._definir_estado(Companheiro.Estado.CORRENDO)
	m.velocidade_plana = m.position.distance_to(destino)/2.
	var corrida = deslizar(m,destino,2.)
	andar(false)
	marca("peso")
	await corrida.finished
	m.velocidade_plana = 0.
	if m.estado==Companheiro.Estado.CORRENDO: m._definir_estado(Companheiro.Estado.PARADO)

func romper():
	travar()
	tatu.position = j.position
	tatu.show()
	j.hide()
	anim(tatu,"rolar")
	SOM.tocar("rolar")
	plano(Vector3(-.24,1.94,-25.26),Vector3(2.78,.96,-28.32),43)
	create_tween().tween_property(mapa.elevador,"position:y",-.79,.88)
	deslizar(otavio,otavio.position-Vector3.UP*.48,.88)
	await deslizar(tatu,Mapa.PESO+Vector3.BACK*.13,.82,.22).finished
	SOM.tocar("pedra_quebra")
	mapa.pedra.hide()
	create_tween().tween_property(mapa.fio_peso,"scale:y",.03,.37)
	for i in 10:
		var d = Vector3(cos(i*2.4),0,sin(i*2.4))
		var r = mapa.peca("granito",Mapa.PESO+Vector3.UP*.7,.09+i*.009,i*2.83,mapa.formas.Torre)
		r.scale.y *= .54
		r.rotation.z = .64*sin(i*1.35)
		deslizar(r,Mapa.PESO+d*(.56+.07*i),.53,.61)
	create_tween().tween_property(mapa.elevador,"position:y",Mapa.ELEVADOR.y,.34)
	await deslizar(otavio,Vector3(4.5,.03,-29.22),.34).finished
	await deslizar(tatu,j.position,.34).finished
	tatu.hide()
	j.show()
	SOM.tocar("voltar_menino")
	plano(Vector3(.42,3.25,-28.74),Vector3(-1.99,3.97,-33.54),59)
	otavio.anda(BEIRA,2.6)
	await saltar(Mapa.SINO,1.72,1.07)
	frente(m,BEIRA)
	plano(Vector3(-.22,5.79,-30.79),Mapa.SINO+Vector3.UP*.14,38)
	await falar(14,2.4)
	bagagem.elevador_travado = true
	campanario()
	andar(false)
	marca("sino")

func campanario():
	mapa.pedra.hide()
	mapa.bloqueio_pedra.disabled = true
	mapa.fio_peso.hide()
	mapa.elevador.position = Mapa.ELEVADOR
	m.position = Mapa.SINO
	frente(m,BEIRA)
	mostrar(otavio,BEIRA,ROTA.perdao)
	livro_com = otavio
	espada_com = otavio
	sabre.show()
	otavio.posar({&"bracoD":Vector3(-.52,-.72,.53),&"antebracoD":Vector3(-.14,.29,.88),&"bracoE":Vector3(.53,-.94,.23),&"antebracoE":Vector3(-.27,-.32,1.),&"maoE":Vector3(-.38,.05,1.)})
	angulo_espada = .64

func assobio():
	travar()
	frente(j,BEIRA)
	await deslizar(j,ROTA.perdao,.38).finished
	plano(Vector3(.51,1.34,-33.46),Vector3(.03,1.,-31.98),40)
	SOM.tocar("assobio")
	diz(15)
	await espera(.91)
	SOM.tocar("assobio")
	await espera(1.3)
	diz(-1)
	plano(Vector3(-.19,2.79,-28.24),Vector3(-.52,3.01,-33.85),58)
	await saltar(livro.position+Vector3.UP*.06,1.02,.52)
	espada_com = null
	livro_com = m
	otavio.corpo._visual.mesh = sem_coroa
	coroa.position = BEIRA+Vector3.UP*1.77
	coroa.show()
	deslizar(coroa,Vector3(1.14,.043,-33.5),.78,.59)
	create_tween().tween_property(coroa,"rotation:z",TAU,.78)
	plano(Vector3(2.97,1.38,-31.25),Vector3(1.,.98,-34.18),43)
	SOM.tocar("sacar")
	var t = create_tween().set_parallel()
	t.tween_property(sabre,"rotation",Vector3(PI/2,0,0),.38)
	t.tween_property(sabre,"position",Vector3(-.19,.068,-34.62),.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	# O modificador do traje já baixa o quadril até a sola tocar o piso.
	otavio.posar(ajoelhado(),.15)
	abracar_livro()
	m.corpo.rotation.y = PI+.52
	m._definir_estado(Companheiro.Estado.PULANDO)
	await deslizar(m,Vector3(1.64,0,-33.93),.78,.65).finished
	m._definir_estado(Companheiro.Estado.PARADO)
	rendido()
	plano(Vector3(2.09,.96,-31.35),Vector3(1.37,.47,-33.91),40)
	bagagem.livro_salvo = true
	await falar(16,2.55)
	marca("perdao")

func ajoelhado():
	return {&"coxaD":Vector3(-.12,-.11,1.),&"coxaE":Vector3(.18,-1.,.16),&"canelaD":Vector3(.14,-1.,-.14),&"canelaE":Vector3(0,-.1,-1.),&"coluna":Vector3(0,.92,.35),&"bracoD":Vector3(-.4,-1.,.32),&"bracoE":Vector3(.4,-1.,.32)}

func abracar_livro():
	m.corpo.rotation.y = PI+.26
	garras.alvo = {&"bracoD":Vector3(-1.25,-1.,.83),&"bracoE":Vector3(1.25,-1.,.83),&"antebracoD":Vector3(-.13,-.73,1.),&"antebracoE":Vector3(.24,-.73,1.)}
	garras.peso = 1.

func rendido():
	otavio.corpo._visual.mesh = sem_coroa
	coroa.show()
	coroa.position = Vector3(1.14,.043,-33.5)
	mostrar(otavio,BEIRA,ROTA.perdao)
	otavio.posar(ajoelhado())
	otavio.pose.cabeca.x = .33
	espada_com = null
	sabre.show()
	sabre.rotation = Vector3(PI/2,0,0)
	sabre.position = Vector3(-.19,.068,-34.62)
	livro_com = m
	abracar_livro()
	angulo_espada = 2.45

func reuniao():
	mostrar(rei,Vector3(-.86,0,-34.52),BEIRA)
	mostrar(pai,Vector3(-1.79,0,-32.66),BEIRA)
	mostrar(mae,Vector3(-2.26,0,-33.89),BEIRA)
	for i in 2: mostrar(companhia[i],Vector3(1.26+i*.94,0,-35.54),BEIRA)

func perdao():
	travar()
	MUS.tocar("22-Ele-Esta-Vivo")
	reuniao()
	plano(Vector3(3.12,1.79,-30.83),Vector3(-.27,1.48,-34.05),48)
	for a in [rei,pai,mae]+companhia:
		var fim = a.position
		a.position += Vector3(-1.5,0,2.15) if a!=rei else Vector3(-2.4,0,-.1)
		a.anda(fim,1.72)
	await espera(1.67)
	for a in [pai,mae]+companhia: a.de_pe(a.position,BEIRA)
	rei.de_pe(rei.position,BEIRA)
	rei.posar({&"coluna":Vector3(0,.62,.85),&"bracoD":Vector3(-.15,-1.,.24),&"antebracoD":Vector3(.04,-1.,.12)},.43)
	await espera(.47)
	fechar_mao_rei()
	espada_com = rei
	SOM.tocar("sacar")
	rei.posar({&"bracoD":Vector3(-.4,.74,.72),&"antebracoD":Vector3(.04,1.,.26)})
	create_tween().tween_property(self,"angulo_espada",.34,.76)
	await falar(17,2.74)
	frente(j,rei.position)
	j._definir_estado(Jogador.Estado.ANDANDO)
	await deslizar(j,ROTA.fim,.71).finished
	j._definir_estado(Jogador.Estado.PARADO)
	maos.alvo = {&"bracoE":Vector3(.36,-.76,.67),&"antebracoE":Vector3(-.03,.41,1.)}
	maos.peso = 1.
	relogio.show()
	plano(j.position+Vector3(.39,1.49,-1.56),j.position+Vector3(-.03,1.18,-.13),47)
	await falar(18,3.66)
	plano(Vector3(.61,1.4,-33.76),j.position+Vector3(-.1,1.17,-.05),43)
	await falar(19,2.57)
	plano(Vector3(1.81,1.69,-32.08),Vector3(-.65,1.19,-33.91),39)
	await falar(20,2.45)
	plano(Vector3(1.91,1.87,-31.78),Vector3(-.57,1.21,-34.27),50)
	SOM.tocar("rajada")
	await espera(.8)
	create_tween().tween_property(self,"angulo_espada",3.03,1.74).set_trans(Tween.TRANS_SINE)
	create_tween().tween_property(rei.pose,"peso",0.,1.73)
	await espera(1.84)
	rei.de_pe(rei.position,j.position)
	rei.posar({&"bracoD":Vector3(-.34,-1.,-.12),&"antebracoD":Vector3(-.33,-.94,.04)},.32)
	relogio.hide()
	maos.peso = 0.
	await falar(21,3.25)
	plano(Vector3(2.28,1.83,-30.37),Vector3(.09,1.01,-34.32),44)
	await falar(22,2.93)
	for i in 2: companhia[i].anda(Vector3(.11+i*1.22,0,-34.98),1.33)
	otavio.solta(.66)
	await espera(.8)
	for a in [otavio]+companhia: a.anda(a.position+Vector3(4,0,-.62),1.48)
	rei.de_pe(rei.position,pai.position)
	rei.posar({&"bracoD":Vector3(-.34,-1.,.12),&"antebracoD":Vector3(-.25,-.94,.56)})
	pai.de_pe(pai.position,rei.position)
	mae.de_pe(mae.position,rei.position)
	frente(j,pai.position)
	plano(Vector3(1.31,1.72,-31.63),Vector3(-1.39,1.17,-33.6),42)
	await falar(23,2.87)
	pai.de_pe(pai.position,j.position)
	plano(Vector3(.18,1.54,-34.03),Vector3(-1.55,1.25,-32.99),41)
	mae.de_pe(mae.position,j.position)
	await falar(24,3.53)
	otavio.hide()
	for a in companhia: a.hide()
	liberar_familia()
	marca("fim")

func liberar_familia():
	bagagem.merge({"pai_livre":true,"otavio_preso":true,"guerra_evitada":true,"livro_salvo":true},true)

func concluir():
	travar()
	pedir("Família reunida   ·   Fim do capítulo 14")
	justica_feita.emit(bagagem.duplicate(true))
	terminou.emit(bagagem.duplicate(true))

func _physics_process(dt):
	tempo += dt
	ventania += dt
	mapa.pano.rotation.z = sin(ventania*2.35)*.04
	if mapa.formas.Torre.visible: patrulha(dt)
	acessorios()
	if ocupado:
		if lembrete_relogio!="":
			pedir("["+(Entradas.rotulo("Y") if pad else "L")+"]   "+lembrete_relogio)
		return
	if j.is_physics_processing() and (j.position.y< -3.2 or absf(j.position.x)>7.):
		# Rede de segurança também para saltos ou escaladas sobre o parapeito.
		recuos += 1
		j.position = ROTA[trecho]
		j.velocity = Vector3.ZERO
		j._trajeto.clear()
		j._definir_estado(Jogador.Estado.PARADO)
		if m.is_physics_processing():
			m.position = j.position+Vector3.RIGHT*.76
			m.velocity = Vector3.ZERO
		reset_physics_interpolation()
	camera_jogo()
	var agir = Input.is_action_just_pressed("agir")
	var troca = Input.is_action_just_pressed("trocar")
	if etapa in ["guardas","cordas"] and Input.is_action_just_pressed("sino_tempo"): tempo_parado()
	match etapa:
		"fresta":
			pedir("E   Vire Gavião-do-Mar e alcance a janela")
			if agir:
				SOM.tocar("asas")
				forma_ave(true)
				for a in mapa.ventos: a.show()
				anim(ave,"bater_asas")
				mudar("voo")
		"voo": voo(dt)
		"janela":
			pedir("E   Solte a corda da bandeira e abra a janela")
			if agir: soltar()
		"troca":
			pedir("Q   Troque para o Caju")
			if troca: mudar("subir")
		"subir": subir(dt)
		"veredito": veredito()
		"prova":
			alvo = ROTA.mae
			var perto = j.position.distance_to(alvo)<.91 and j.is_on_floor()
			pedir("E   Encaixe o Emblema do Sol no cabo" if perto else "Leve o Emblema do Sol até a espada")
			if perto and agir: encaixar()
		"mae": chegada()
		"escada":
			pedir("Suba a escadaria atrás de Otávio")
			if j.position.z<1.46 and j.is_on_floor(): derrubar()
		"ponte":
			pedir("E   Vire Gavião-do-Mar para cruzar a ponte")
			if agir:
				forma_ave(true)
				anim(ave,"planar")
				SOM.tocar("planar")
				mudar("planar")
		"planar": planar(dt)
		"cordas": cordas(dt)
		"guardas":
			pedir("L   Pare os guardas e atravesse o tapete" if congelado<=0 else "W   Passe pelos guardas   ·   %.1f s"%congelado)
			if j.position.z< -18.25 and j.position.z> -24.24 and congelado<=0: recuar(false)
			elif j.position.z<=-24.65 and j.is_on_floor(): perseguir()
		"peso":
			alvo = ROTA.sino
			var perto = j.position.distance_to(Mapa.PESO)<2.23 and j.is_on_floor()
			pedir("E   Vire Tatu-Casco e quebre a pedra" if perto else "Vá até a pedra ao lado do elevador")
			if not perto and j.position.z< -29.8: pedir("Volte até a pedra ao lado do elevador")
			if perto and agir: romper()
		"sino":
			alvo = ROTA.perdao
			var perto = j.position.distance_to(alvo)<1.56 and j.is_on_floor()
			pedir("T   Dê o assobio secreto para Caju" if perto else "Aproxime-se de Otávio sob o sino")
			if not perto and j.position.z< -32.9: pedir("Volte para o centro, em frente a Otávio")
			if perto and Input.is_action_just_pressed("assobiar"): assobio()
		"perdao": perdao()
		"fim": concluir()
