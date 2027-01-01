extends Node3D
signal terminou(bagagem:Dictionary)
const MUS = preload("res://music/music.gd")
const F = preload("res://story/forge_prison_lines.gd").TEXTO
const SALA = preload("res://world/painted/forge_prison/room.gd")
const SAVE = "user://forja_prisao.cfg"
const INICIO = ["corredor","grade","janela","gancho","volta","descer","fechadura","pai","abraco","verdade","emblema","escolha","ajuda","fresta"]
const CENTRO = Vector3(0,0,-4.75)
const BIGORNA = Vector3(-.08,0,-6.75)
const MESA = Vector3(-2.57,.877,-5.84)
const ESPERA = Vector3(.06,0,1.56)
const PE = Vector3(-.96,0,.62)
const BEIRAL = Vector3(0,2.785,-.677)
const VIGA = 2.15
const CANTO_BALDE = Vector3(3.32,0,-5.29)
const OMBRO = Vector3(.612,1.273,.274)
const OMBRO_BAIXO = Vector3(.12,.891,.246)
const TRILHO = [PE,Vector3(-.96,2.03,.62),Vector3(-.5,2.58,.65),Vector3(0,2.795,.36),BEIRAL]
const ABERTA = deg_to_rad(175.)
const MAOS = {&"bracoE":Vector3(.1,-.61,.68),&"bracoD":Vector3(-.1,-.61,.68),&"antebracoE":Vector3(-.32,.68,.77),&"antebracoD":Vector3(.32,.68,.77)}
var sala = SALA.new()
var tela = Legenda.new()
var lente = Camera3D.new()
var j:Ator
var m:Ator
var pai:Ator
var guarda:Ator
var escolta = []
var emblema = Node3D.new()
var sol = MeshInstance3D.new()
var labareda
var poses = []
var bagagem = {}
var trecho = ""
var etapa = ""
var tempo = 0.
var total = 0.
var fala = -1
var ocupado = false
var pad = Legenda.controle
var recuos = 0
var reconsiderou = false
var opcao = 1
var batidas = 0
var compasso = .28
var passo = 0.
var percurso = Curve3D.new()
var altura = 0.
var caminho = 0.
var chave_com_caju = false
var com_martelo = false
var espera_bancada = 0.
var alvo = Vector3.ZERO
var marcha = 0.

static func continuar(arvore: SceneTree):
	var e = preload("res://story/point.gd").ler(SAVE,INICIO)
	return abrir(e.bagagem,arvore,e.trecho) if e else null


static func abrir(mochila:Dictionary,arvore:SceneTree,onde="corredor"):
	var cap = new()
	cap.name = "ForjaPrisao"
	cap.bagagem = mochila.duplicate(true)
	if arvore.current_scene:
		var velho = arvore.current_scene
		arvore.root.remove_child(velho)
		velho.queue_free()
	arvore.root.add_child(cap)
	arvore.current_scene = cap
	cap.restaurar(onde if onde in INICIO else "corredor")
	return cap

func salvar():
	var dados = {"trecho":trecho,"bagagem":bagagem.duplicate(true)}
	if get_tree().has_meta("campanha"):
		get_tree().get_meta("campanha").call({"forja_prisao":dados})
		return
	var cfg = ConfigFile.new()
	cfg.set_value("jogo","ponto",dados)
	if cfg.save(SAVE+".novo")!=OK or DirAccess.rename_absolute(ProjectSettings.globalize_path(SAVE+".novo"),ProjectSettings.globalize_path(SAVE))!=OK:
		push_warning("Falha ao salvar a forja-prisão")

func _input(e):
	pad = Legenda.dispositivo(e)

func controles():
	for a in [["esq",KEY_A,KEY_LEFT,JOY_BUTTON_DPAD_LEFT],["dir",KEY_D,KEY_RIGHT,JOY_BUTTON_DPAD_RIGHT],["frente",KEY_W,KEY_UP,JOY_BUTTON_DPAD_UP],["tras",KEY_S,KEY_DOWN,JOY_BUTTON_DPAD_DOWN]]:
		var eixo = InputEventJoypadMotion.new()
		eixo.device = -1
		eixo.axis = JOY_AXIS_LEFT_X if a[0] in ["esq","dir"] else JOY_AXIS_LEFT_Y
		eixo.axis_value = -1. if a[0] in ["esq","frente"] else 1.
		Dupla._criar_acao("fp_"+a[0],.22,[Dupla._tecla(a[1]),Dupla._tecla(a[2]),Dupla._botao_controle(a[3]),eixo])
	for a in [["fp_agir",KEY_E,JOY_BUTTON_X],["fp_caju",KEY_Q,JOY_BUTTON_LEFT_SHOULDER],["fp_correr",KEY_SHIFT,JOY_BUTTON_B]]:
		Dupla._criar_acao(a[0],.2,[Dupla._tecla(a[1]),Dupla._botao_controle(a[2])])

func _ready():
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	controles()
	add_child(tela)
	tela.preparar_metros(tela.pular,Color("ffe598"))
	tela.fala.add_theme_font_size_override("font_size",34)
	add_child(lente)
	lente.near = .035
	lente.make_current()
	add_child(sala)
	sala.montar(lente)
	for pos in TRILHO: percurso.add_point(pos)
	j = Ator.criar("menino",Color(.87,.55,.4),.65)
	m = Ator.criar("mico",Color(.42,.28,.27),.21)
	pai = Ator.criar("pai",Color("de966b"),.751)
	for a in [j,m,pai]:
		add_child(a)
		a.corpo.material.set_shader_parameter("rebote",.58)
	var itens = preload("res://player/equipment/equipment.gd").new()
	j.add_child(itens)
	for id in [&"mochila",&"faixa"]: itens.vestir(j.corpo,id)
	guarda = Ator.new()
	guarda.corpo = preload("res://characters/final/actor.gd").new()
	guarda.corpo.preparar("carcereiro")
	guarda.add_child(guarda.corpo)
	add_child(guarda)
	guarda.de_pe(Vector3(1.96,0,1.15),Vector3(1.23,0,2.71))
	guarda.posar({"coluna":Vector3(0,1,.34),"peito":Vector3(0,1,.25),"coxaE":Vector3(.29,-.06,1),"coxaD":Vector3(-.29,-.06,1),"canelaE":Vector3(.15,-1,.21),"canelaD":Vector3(-.12,-1,.16),"bracoE":Vector3(.13,-1,.55),"bracoD":Vector3(-.13,-1,.55),"antebracoE":Vector3(-.55,-.32,.7),"antebracoD":Vector3(.55,-.21,.7)})
	guarda.assenta()
	guarda.corpo.position.y += .038
	guarda.corpo.cara.set_process(false)
	guarda.corpo.material.set_shader_parameter("olhos",Vector3(0,0,1))
	for s in [-1,1]:
		var soldado = Ator.criar("soldado",Color("d69374"),.73)
		add_child(soldado)
		soldado.de_pe(Vector3(.86*s,0,6),CENTRO)
		soldado.hide()
		escolta.append(soldado)
	add_child(emblema)
	emblema.add_child(sol)
	sol.mesh = preload("res://world/painted/cliffs/126.res")
	sol.scale = Vector3.ONE*2.
	sol.position = -sol.mesh.get_aabb().get_center()*2.
	emblema.hide()
	pai.pose.modification_processed.connect(empunhar)
	sala.sombra(m,.54,.39)
	for a in [j,pai,guarda]+escolta: sala.sombra(a,1.03,.69)
	labareda = sala.luz(CENTRO+Vector3(0,1.23,.42),"ffcd68",.93,.53)
	labareda.hide()

func restaurar(nome):
	var i = INICIO.find(nome)
	j.position = Vector3(0,0,14.4) if i==0 else (Vector3(0,0,4.7) if i==1 else ESPERA)
	m.position = j.position+Vector3(-.7,0,.35) if i<2 else PE
	pai.de_pe(BIGORNA+Vector3(.85,0,0),BIGORNA)
	if i in [3,4,5]:
		altura = percurso.get_baked_length()
		caminho = VIGA if i==4 else 0.
		m.position = BEIRAL+Vector3.RIGHT*caminho
		m.rotation.y = -PI*.5 if i==3 else PI*.5
	chave_com_caju = i in [4,5,6]
	sala.halo.visible = i<4
	sala.chave.visible = i<7
	if i>=7:
		sala.porta.rotation.y = ABERTA
		pai.de_pe(pai.position,j.position)
		soltar_martelo()
	if i==8:
		j.position = Vector3(0,0,-3.3)
		m.position = j.position+Vector3(-.67,0,.37)
	if i>=9:
		colocar_dupla()
		bagagem.pai_encontrado = true
	if i>=11: bagagem.emblema_confirmado = true
	if i>=12:
		bagagem.levar_prova = true
		m.pose.peso = 0.
		m.toca(&"parado",1.,.0)
		j.pose.peso = 0.
		pai.pose.peso = 0.
		if i==12:
			m.position = Vector3(-1.04,0,-4.33)
			m.de_pe(m.position,j.position)
	if i==13:
		j.position = Vector3(-2.5,0,-4.98)
		m.position = j.position+Vector3(.6,0,.3)
		pai.position = Vector3(0,0,-.8)
		for a in escolta: a.hide()
		guardar()
	MUS.tocar("" if i<7 else ("22-Ele-Esta-Vivo" if i<9 else "10-Depois-do-Sol_loop"))
	SomDaCena.lugar("torre","lareira" if i>=7 else "")
	mudar(nome)
	enquadrar()
	if i<7: forjar(.0)

func colocar_dupla():
	j.de_pe(CENTRO+Vector3(-.59,0,0),CENTRO)
	pai.de_pe(CENTRO+Vector3(.59,0,0),CENTRO)
	m.de_pe(CENTRO+OMBRO,CENTRO+Vector3(-.5,1.1,.48))
	animar(m,&"sentado")
	m.posar({"coxaD":Vector3(-.13,-.04,1),"canelaD":Vector3(.32,-.86,.48)})
	pai.pose.cabeca = Vector3(.32,0,0)
	j.pose.cabeca = Vector3(-.24,0,0)
	for a in [j,pai]: a.posar({})

func mudar(nome):
	etapa = nome
	tempo = 0.
	tela.objetivo("")
	if nome in INICIO and trecho!=nome:
		trecho = nome
		salvar()

func plano(de,para,fov=47.):
	lente.look_at_from_position(de,para)
	lente.fov = fov

func enquadrar():
	var z = j.position.z
	var x = j.position.x
	match etapa:
		"corredor","grade","recuo":
			var u = smoothstep(1.6,6.,z)
			plano(Vector3(.42*x,lerpf(1.62,2.13,u),z+3.98),Vector3(.49*x,lerpf(1.48,.89,u),z-1.42),51.)
		"janela","descer","fechadura","abrir":
			var y = smoothstep(.1,2.6,m.position.y)
			plano(Vector3(-.62,1.62+y*1.13,4.97-1.36*y),Vector3(0,1.24+y*1.51,0),49.)
		"gancho","volta":
			plano(Vector3(1.34,3.54,-3.68),Vector3(1.18,3.16,-.52),42.)
		"pai":
			var u = smoothstep(-3.,.5,z)
			plano(Vector3(x*.25,1.68,z+3.51),Vector3(.25,.96,-5.05+u*1.9),54.)
		"abraco","verdade","emblema","escolha":
			plano(CENTRO+Vector3(-.48,1.51,2.74),CENTRO+Vector3(.05,1.02,0),44.)
		"ajuda","fresta","fim":
			var u = smoothstep(-7.3,-4.4,z)
			plano(Vector3(x*.83,2.3+1.23*u,minf(-1.32,z+3.82)),Vector3(x*.82,.93,z-1.31),54.)

func orientar(msg):
	if pad:
		msg = msg.replace("E   ","X   ").replace("Q   ","LB   ").replace("W   ","↑   ").replace("S   ","↓   ").replace("A   ","←   ").replace("D   ","→   ").replace("Shift","B")
	tela.objetivo(msg)

func dizer(i,duracao=0.):
	fala = i
	if i<0:
		tela.diz("","")
		return
	tela.diz(F[i][0],F[i][1])
	var a = {"Menino":j,"Mico":m,"Papai":pai}[F[i][0]]
	if a.corpo.cara: a.corpo.cara.falar(F[i][1],duracao*.86)

func esperar(duracao):
	await get_tree().create_timer(duracao,false,true).timeout

func frase(i,duracao):
	dizer(i,duracao)
	await esperar(duracao)
	dizer(-1)

func animar(a,clipe,ritmo=1.):
	if a.anim.current_animation!=clipe: a.toca(clipe,ritmo,.12)

func mover(a,destino,dt):
	var d = destino-a.position
	var rapido = d.length()>dt*2.97
	if d.length()>.0001:
		a.rotation.y = lerp_angle(a.rotation.y,atan2(-d.x,-d.z),1.-exp(-dt*15.))
		if a==j:
			passo+=d.length()
			if passo>.74:
				passo = 0.
				SomDaCena.tocar("correr_pedra" if rapido else "andar_pedra",a.position,-3.)
		animar(a,&"correr" if rapido else &"andar",1.3)
	else: animar(a,&"parado")
	a.position = destino

func andar(v,dt,correr):
	var p = j.position+Vector3(v.x,0,v.y)*dt*(4.48 if correr else 2.18)
	if etapa in ["corredor","grade"]:
		p.z = clampf(p.z,5. if fala==0 else .72,14.68)
		p.x = clampf(p.x,-2.,2.)
	elif etapa=="pai":
		p.z = clampf(p.z,-5.26,2.)
		var margem = lerpf(.57,1.45,smoothstep(.72,2.4,-p.z))
		p.x = clampf(p.x,-margem,margem)
	else:
		p.x = clampf(p.x,-2.74,4.)
		p.z = clampf(p.z,-8.77,-3.58)
		# Corredor livre à frente da bigorna, da mesa e do balde.
		if j.position.z<CANTO_BALDE.z: p.x = maxf(p.x,CANTO_BALDE.x)
		if p.x<CANTO_BALDE.x: p.z = maxf(p.z,CANTO_BALDE.z)
		if etapa=="ajuda": p.x = clampf(p.x,-2.74,-.1)
	mover(j,p,dt)
	var margem = .29 if etapa=="pai" and p.z> -2. else .66
	var lado = 1 if p.x<-.8 else -1
	var apoio = p+Vector3(margem*lado,0,.28)
	if p.z< -5.3: apoio.x = maxf(3.23,apoio.x)
	mover(m,m.position.move_toward(apoio,dt*minf(5.2,apoio.distance_to(m.position)*6.)),dt)

func forjar(dt):
	compasso-=dt
	if compasso<=0:
		batidas+=1
		compasso = 1.75 if batidas%3==0 else .63
		SomDaCena.tocar("martelo",BIGORNA,1.)
		sala.brilho.light_energy = 2.4
	sala.brilho.light_energy = maxf(.0,sala.brilho.light_energy-dt*13.)
	var u = sin(clampf(compasso/.63,0.,1.)*PI)
	pai.posar({"bracoD":Vector3(-.19,-.38+u*.63,.82),"antebracoD":Vector3(.04,-.02+u*1.21,.94),"bracoE":Vector3(.28,-.85,.37)})
	sala.martelo.rotation = Vector3(-u*.82,-PI/2,0)

func empunhar():
	# Usa o pulso já transformado pela pose, inclusive durante a subida.
	if sala.porta.rotation.y>=ABERTA-.001: return
	var rig = pai.corpo.esqueleto
	var pulso = rig.get_bone_global_pose(OssosBussola.id(rig,&"maoD")).origin
	var cotovelo = rig.get_bone_global_pose(OssosBussola.id(rig,&"antebracoD")).origin
	var palma = rig.global_transform*(pulso+cotovelo.direction_to(pulso)*.068)
	sala.martelo.global_position = palma
	var dist = sala.martelo.basis.z*.26
	sala.martelo.position.y = maxf(sala.martelo.position.y,1.252-dist.y)
	OssosBussola.fechar(rig,"D",Vector3(55,70,37),[Vector3(23,-12,28),Vector3(30,18,16),Vector3(18,12,16)])

func soltar_martelo():
	sala.brilho.light_energy = 0.
	sala.martelo.position = BIGORNA+Vector3(.21,1.207,0)
	sala.martelo.rotation = Vector3(0,-PI/2,PI/2)
	pai.pose.peso = 0.

func guardar():
	com_martelo = false
	sala.martelo.position = MESA
	sala.martelo.rotation = Vector3(0,-PI/2,PI/2)
	bagagem.pai_preparado = true

func recuar():
	ocupado = true
	recuos += 1
	mudar("recuo")
	guarda.corpo.material.set_shader_parameter("olhos",Vector3(0,0,.24))
	orientar("O guarda se mexeu!   Passe devagar pela esquerda")
	SomDaCena.tocar("mico_aviso")
	for a in [j,m]:
		a.rotation.y = PI
		animar(a,&"correr")
	var t = create_tween().set_parallel()
	t.tween_property(j,"position",Vector3(-.44,0,4.14),.88)
	t.tween_property(m,"position",Vector3(-1.07,0,4.39),.88)
	await t.finished
	for a in [j,m]:
		a.rotation.y = 0.
		animar(a,&"parado")
	await esperar(.78)
	guarda.corpo.material.set_shader_parameter("olhos",Vector3(0,0,1))
	mudar("grade")
	ocupado = false

func trocar():
	ocupado = true
	tela.objetivo("")
	animar(m,&"parado")
	animar(j,&"parado")
	var reunir = create_tween().set_parallel()
	animar(m,&"andar")
	animar(j,&"andar")
	reunir.tween_property(m,"position",Vector3(-.83,0,1.49),.57)
	reunir.tween_property(j,"position",ESPERA,.57)
	await reunir.finished
	j.de_pe(j.position,m.position)
	m.de_pe(m.position,j.position)
	animar(m,&"parado")
	animar(j,&"parado")
	plano(Vector3(-.94,1.34,4.52),Vector3(.05,.52,1.28),40.)
	await frase(1,3.5)
	SomDaCena.tocar("troca")
	var t = create_tween().set_parallel()
	for a in [m,j]:
		var alvo_final = PE if a==m else ESPERA
		animar(a,&"andar")
		t.tween_property(a,"position",alvo_final,.61)
		t.tween_property(a,"rotation:y",0.,.61)
	await t.finished
	for a in [m,j]: animar(a,&"parado")
	mudar("janela")
	ocupado = false

func escalar(dt,v,subindo):
	var fim = percurso.get_baked_length()
	var antes = altura
	altura = clampf(altura-v.y*dt*1.57,0.,fim)
	m.position = percurso.sample_baked(altura)
	m.rotation.y = 0. if subindo or altura<2.1 else PI
	if absf(antes-altura)>.0001:
		animar(m,&"escalar" if altura<2.3 else &"andar",1.24)
		if int(antes*2)!=int(altura*2): SomDaCena.tocar("escalar_madeira",m.position,-5.)
	else: animar(m,&"parado")
	if subindo and altura>=fim:
		mudar("gancho")
	elif not subindo and altura<=0:
		animar(m,&"parado")
		mudar("fechadura")

func atravessar(dt,v):
	var anterior = caminho
	caminho = clampf(caminho-v.x*dt*1.31,0.,VIGA)
	mover(m,BEIRAL+Vector3.RIGHT*caminho,dt)
	if int(anterior*3)!=int(caminho*3): SomDaCena.tocar("mico_madeira",m.position,-6.)
	if etapa=="volta" and caminho<=0: mudar("descer")

func pegar_chave():
	ocupado = true
	tela.objetivo("")
	m.de_pe(m.position,Vector3(2.48,3.,-.56))
	animar(m,&"pegar")
	plano(Vector3(1.81,3.26,-2.05),Vector3(2.3,3.1,-.53),41.)
	await esperar(.46)
	SomDaCena.tocar("chave")
	sala.halo.hide()
	await create_tween().tween_property(sala.chave,"position",m.position+Vector3(.1,.17,-.16),.32).finished
	chave_com_caju = true
	aguardar_mico()
	await esperar(.54)
	mudar("volta")
	ocupado = false

func aguardar_mico():
	animar(m,&"parado")
	m.rotation.y = PI*.5

func abrir_grade():
	ocupado = true
	mudar("abrir")
	aguardar_mico()
	j.rotation.y = 0.
	chave_com_caju = false
	plano(Vector3(-1.71,1.28,3.28),Vector3(-.1,.94,.13),42.)
	m.de_pe(m.position,Vector3(0,.3,.33))
	SomDaCena.tocar("mico_subiu")
	var inicio = m.position
	animar(m,&"saltar")
	var t = create_tween().set_parallel()
	t.tween_method(func(u): m.position = inicio.lerp(Vector3(-.35,0,.6),u)+Vector3.UP*sin(u*PI)*.91,0.,1.,.89)
	t.tween_property(sala.chave,"position",Vector3(0,1.11,.29),.44)
	await esperar(.44)
	SomDaCena.tocar("ferrolho")
	sala.chave.hide()
	await t.finished
	aguardar_mico()
	SomDaCena.tocar("dobradica")
	plano(Vector3(0,1.45,4.92),Vector3(0,1.04,-4.),47.)
	await create_tween().tween_property(sala.porta,"rotation:y",ABERTA,1.4).set_trans(Tween.TRANS_SINE).finished
	soltar_martelo()
	SomDaCena.lugar("torre","lareira")
	MUS.tocar("22-Ele-Esta-Vivo")
	animar(j,&"parado")
	dizer(2,1.7)
	plano(Vector3(-.51,1.56,-3.96),Vector3(.43,1.31,-6.7),39.)
	pai.corpo.cara.expressao(&"surpreso")
	await create_tween().tween_property(pai,"rotation:y",PI,.59).finished
	await esperar(1.08)
	dizer(-1)
	mudar("pai")
	ocupado = false

func salto(ate,duracao):
	var origem = m.position
	animar(m,&"saltar")
	SomDaCena.tocar("mico_subiu" if ate.y>1. else "mico_desceu")
	await create_tween().tween_method(func(u): m.position = origem.lerp(ate,u)+Vector3.UP*.58*sin(u*PI),0.,1.,duracao).finished
	animar(m,&"parado")

func abracar():
	ocupado = true
	mudar("abraco")
	pai.corpo.cara.expressao(&"surpreso")
	j.corpo.cara.expressao(&"alegre")
	j.de_pe(j.position,pai.position)
	animar(j,&"parado")
	animar(m,&"parado")
	plano(CENTRO+Vector3(-1.83,1.56,2.67),CENTRO+Vector3(.12,1.,-.74),43.)
	dizer(3,4.)
	var t = create_tween()
	t.tween_interval(1.31)
	t.tween_callback(func(): animar(j,&"correr"))
	t.tween_callback(func(): pai.anda(CENTRO+Vector3(.58,0,-.18),1.27))
	t.tween_property(j,"position",CENTRO+Vector3(-.62,0,.15),1.19)
	t.tween_callback(func(): animar(j,&"parado"))
	await t.finished
	await esperar(1.43)
	dizer(-1)
	plano(CENTRO+Vector3(-.79,1.48,2.52),CENTRO+Vector3(.06,.97,0),44.)
	pai.corpo.cara.expressao(&"alegre")
	var aproximar = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	for a in [pai,j]:
		var adulto = a==pai
		var lado = 1. if adulto else -1.
		var pose = preload("res://story/hug.gd").new()
		pose.adulto = adulto
		a.corpo.esqueleto.add_child(pose)
		pose.influence = 0.
		poses.append(pose)
		aproximar.tween_property(pose,"influence",1.,.63)
		aproximar.tween_property(a,"position",CENTRO+Vector3(lado*.18,0,0),.63)
		aproximar.tween_property(a,"rotation:y",lado*PI*.5,.53)
	animar(m,&"correr")
	aproximar.tween_property(m,"position",CENTRO+Vector3(.81,0,.54),.96)
	await aproximar.finished
	SomDaCena.tocar("abraco",CENTRO)
	m.rotation.y = 1.92
	await salto(CENTRO+OMBRO_BAIXO,.84)
	animar(m,&"sentado")
	await frase(4,4.48)
	plano(CENTRO+Vector3(-.56,1.37,1.98),CENTRO+Vector3(.04,1.05,0),39.)
	await frase(5,4.31)
	var abrir_bracos = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	for pose in poses: abrir_bracos.tween_property(pose,"influence",.0,.78)
	abrir_bracos.tween_property(pai,"position",CENTRO+Vector3(.59,0,0),.83)
	abrir_bracos.tween_property(j,"position",CENTRO+Vector3(-.59,0,0),.83)
	abrir_bracos.tween_property(m,"position",CENTRO+OMBRO,.83)
	abrir_bracos.tween_property(lente,"position",CENTRO+Vector3(-.64,1.63,2.95),.83)
	await abrir_bracos.finished
	for pose in poses: pose.queue_free()
	poses.clear()
	colocar_dupla()
	enquadrar()
	j.posar({"bracoE":Vector3(.34,-.53,1),"antebracoE":Vector3(.25,.36,1)},.24)
	await frase(6,4.28)
	j.posar({})
	bagagem.pai_encontrado = true
	mudar("verdade")
	ocupado = false

func contar():
	ocupado = true
	MUS.tocar("10-Depois-do-Sol_loop")
	j.corpo.cara.expressao(&"neutro")
	pai.corpo.cara.expressao(&"neutro")
	pai.posar({"bracoD":Vector3(-.26,-.53,1),"antebracoD":Vector3(.24,.57,1)})
	plano(CENTRO+Vector3(-1.37,1.49,1.84),CENTRO+Vector3(.16,1.29,0),44.)
	await frase(7,3.64)
	pai.posar({})
	await frase(8,3.84)
	plano(CENTRO+Vector3(-.11,1.56,2.51),CENTRO+Vector3(.09,1.24,0),39.)
	pai.pose.cabeca.x = .52
	await frase(9,3.73)
	pai.pose.cabeca.x = .28
	await frase(10,4.11)
	mudar("emblema")
	ocupado = false

func reconhecer():
	ocupado = true
	tela.objetivo("")
	SomDaCena.tocar("medalhao")
	j.pose.alvo = MAOS
	j.pose.cabeca.x = .18
	j.pose.segurar(emblema,.143)
	emblema.show()
	labareda.show()
	pai.pose.cabeca.x = .58
	plano(CENTRO+Vector3(.35,1.19,.99),CENTRO+Vector3(-.33,.99,0),41.)
	await frase(11,2.98)
	j.pose.disco = null
	pai.posar({"bracoE":Vector3(.1,-.77,.6),"bracoD":Vector3(-.1,-.77,.6),"antebracoE":Vector3(-.41,.4,.85),"antebracoD":Vector3(.41,.4,.85)})
	pai.pose.segurar(emblema,.181)
	plano(CENTRO+Vector3(-.76,1.51,1.26),CENTRO+Vector3(.36,1.32,0),44.)
	j.posar({})
	SomDaCena.tocar("achado")
	await frase(12,3.91)
	pai.pose.disco = null
	pai.posar({})
	j.posar(MAOS)
	j.pose.segurar(emblema,.143)
	await esperar(.58)
	j.pose.disco = null
	j.posar({})
	emblema.hide()
	labareda.hide()
	bagagem.emblema_confirmado = true
	alarme()
	await frase(13,3.69)
	mudar("escolha")
	ocupado = false

func alarme():
	enquadrar()
	pai.pose.cabeca = Vector3(-.045,-.42,0)
	j.pose.cabeca = Vector3(-.29,.33,0)
	SomDaCena.tocar("avistar",Vector3(0,4,0),1.,.8)
	marcha = 0.

func escolher():
	ocupado = true
	tela.objetivo("")
	if opcao==0:
		reconsiderou = true
		pai.pose.cabeca = Vector3(.3,0,0)
		await frase(8,3.81)
		opcao = 1
	else:
		j.corpo.cara.expressao(&"alegre")
		j.pose.cabeca = Vector3(-.26,0,0)
		plano(CENTRO+Vector3(.32,1.09,.73),CENTRO+Vector3(-.52,1.04,0),37.)
		await frase(14,3.28)
		enquadrar()
		pai.pose.cabeca = Vector3(.3,0,0)
		pai.corpo.cara.expressao(&"alegre")
		await frase(15,3.49)
		m.solta(.18)
		await salto(CENTRO+Vector3(-1.04,0,.42),.82)
		j.solta()
		pai.solta()
		bagagem.levar_prova = true
		mudar("ajuda")
	ocupado = false

func preparar():
	ocupado = true
	tela.objetivo("")
	animar(j,&"parado")
	animar(m,&"parado")
	j.de_pe(j.position,BIGORNA)
	j.pose.cabeca = Vector3(.11,0,0)
	j.posar(MAOS,.35)
	plano(Vector3(-2.01,1.82,-3.72),Vector3(-.11,.96,-5.89),43.)
	SomDaCena.tocar("pegar")
	await create_tween().tween_property(sala.martelo,"position",j.position+Vector3(0,.82,-.38),.53).finished
	com_martelo = true
	ocupado = false

func escoltar():
	ocupado = true
	tela.objetivo("")
	animar(j,&"parado")
	animar(m,&"parado")
	com_martelo = false
	j.solta()
	SomDaCena.tocar("guardar_arma")
	await create_tween().tween_property(sala.martelo,"position",MESA,.59).finished
	guardar()
	plano(Vector3(3.83,2.42,-4.95),Vector3(-.14,.86,-2.66),54.)
	j.de_pe(j.position,Vector3(0,0,-.11))
	pai.de_pe(pai.position,Vector3(0,0,.2))
	for a in escolta:
		a.show()
		a.anda(Vector3(a.position.x,0,-1.77 if a.position.x<0 else -2.55),2.19)
	await esperar(3.96)
	pai.anda(Vector3(0,0,-1.69),1.43)
	await esperar(2.1)
	for a in escolta: a.anda(Vector3(a.position.x,0,4.5),1.57)
	pai.anda(Vector3(0,0,3.92),1.52)
	await esperar(1.72)
	mudar("fresta")
	ocupado = false

func sair():
	ocupado = true
	tela.objetivo("")
	animar(m,&"parado")
	animar(j,&"parado")
	bagagem.fresta_torre = true
	mudar("fim")
	tela.objetivo("Capítulo 13   ·   A caminho do julgamento")
	terminou.emit(bagagem.duplicate(true))

func _physics_process(dt):
	if etapa=="fim" or etapa=="": return
	total += dt
	tempo += dt
	guarda.pose.cabeca.x = .64+.105*sin(total*1.94) if etapa!="recuo" else -.29
	if sala.porta.rotation.y<ABERTA-.001: forjar(dt)
	if chave_com_caju:
		sala.chave.position = m.position+Vector3(.06,.12,-.17 if etapa in ["volta","gancho"] else .17)
		sala.chave.rotation.z = .12*sin(total*7.)
	if com_martelo:
		sala.martelo.position = j.position-j.basis.z*.37+Vector3.UP*.82
		sala.martelo.rotation = Vector3(0,j.rotation.y+PI,PI/2)
	if etapa=="escolha" or etapa=="ajuda" or fala==13:
		marcha-=dt
		if marcha<=0:
			marcha = .46
			SomDaCena.tocar("andar_pedra",Vector3(.4,0,1.3),1.,.82)
	if ocupado:
		if etapa=="recuo": enquadrar()
		return
	var v = Input.get_vector("fp_esq","fp_dir","fp_frente","fp_tras")
	var agir = Input.is_action_just_pressed("fp_agir")
	var correr = Input.is_action_pressed("fp_correr")
	match etapa:
		"corredor","grade":
			andar(v,dt,correr)
			if etapa=="corredor":
				orientar("Siga o som do martelo")
				if fala<0 and tempo>.64 and tempo<.99: dizer(0,3.54)
				if tempo>4.18 and fala==0: dizer(-1)
				if j.position.z<=5. and fala!=0: mudar("grade")
			else:
				var perto = j.position.distance_to(ESPERA)<1.17
				orientar("Q   Troque para o Caju" if perto else "Aproxime-se da grade devagar, longe do guarda")
				if (correr and v.length()>.1 and j.position.z<3.31) or j.position.distance_to(guarda.position)<1.32: recuar()
				elif perto and Input.is_action_just_pressed("fp_caju"): trocar()
		"janela","descer":
			orientar("W   Suba até a janela da grade" if etapa=="janela" else "S   Desça com a chave")
			escalar(dt,v,etapa=="janela")
		"gancho":
			atravessar(dt,v)
			orientar("A   Ande pela viga até a chave" if caminho<1.96 else "E   Tire a chave do gancho")
			if caminho>=1.96 and agir: pegar_chave()
		"volta":
			orientar("D   Volte pela janela")
			atravessar(dt,v)
		"fechadura":
			orientar("E   Destranque a grade")
			if agir: abrir_grade()
		"pai":
			orientar("Corra até o papai")
			andar(v,dt,correr)
			if j.position.distance_to(CENTRO)<1.62: abracar()
		"abraco": abracar()
		"verdade": contar()
		"emblema":
			orientar("E   Mostre o Emblema do Sol")
			if agir: reconhecer()
		"escolha":
			if Input.is_action_just_pressed("fp_esq"): opcao = 0
			if Input.is_action_just_pressed("fp_dir"): opcao = 1
			orientar("E   Fugir pelos dutos        →   Levar a prova" if opcao==0 else "←   Fugir pelos dutos        E   Levar a prova")
			if agir: escolher()
		"ajuda":
			andar(v,dt,correr)
			alvo = Vector3(-2.51,0,-5.18) if com_martelo else Vector3(-.14,0,-5.19)
			var perto = j.position.distance_to(alvo)<.66
			if com_martelo:
				orientar("E   Guarde o martelo" if perto else "Leve o martelo à bancada da esquerda")
				if perto or v.x<-.2: espera_bancada = 4.
				elif espera_bancada<4.: espera_bancada += dt
				tela.pular.text = "%d m" % ceili(j.position.distance_to(alvo)) if espera_bancada>=.8 and espera_bancada<4. else ""
				if perto and agir: escoltar()
			else:
				orientar("E   Pegue o martelo" if perto else "Ajude o papai   ·   Vá até a bigorna")
				if perto and agir: preparar()
		"fresta":
			andar(v,dt,correr)
			var perto = j.position.distance_to(SALA.FRESTA)<.95
			orientar("E   Saia pela fresta" if perto else ("Siga à direita do balde até a fresta" if j.position.x<CANTO_BALDE.x else "Leve a prova até a fresta iluminada"))
			if perto and agir: sair()
	if not ocupado:
		enquadrar()
		if tela.pular.text!="":
			tela.pular.reset_size()
			tela.pular.position = lente.unproject_position(MESA+Vector3.UP*.43)-tela.pular.size*.5
