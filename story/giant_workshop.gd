extends Node3D
signal terminou(bagagem:Dictionary)

const MUS = preload("res://music/music.gd")
const FALAS = preload("res://story/giant_workshop_lines.gd").FALAS
const CIRCUITO = preload("res://world/painted/giant_workshop/circuit.gd")
const INICIO = CIRCUITO.INICIO
const SAVE = "user://oficina_gigante.cfg"
const SONHO = ["mesa","regua","livros","lapis","salto","sombra","subida","estante"]
const CORRIDA = "28-Correnteza_loop"
var pista = CIRCUITO.new()
var oficina = preload("res://world/painted/giant_workshop/workshop.gd").new()
var lembranca = preload("res://world/painted/giant_workshop/memory.gd").new()
var tela = Legenda.new()
var lente = Camera3D.new()
var ambiente = Environment.new()
var sol = DirectionalLight3D.new()
var bagagem = {}
var trecho = ""
var fala = -1
var tempo = 0.
var pad = Legenda.controle
var guiando = false
var retorno = 0.
var lembrete_vao = 0.
var mostrar_volta = false
var rolamento = 0.
var terminou_plano = false

static func continuar(arvore: SceneTree):
	var e = preload("res://story/point.gd").ler(SAVE,INICIO)
	return abrir(e.bagagem,arvore,e.trecho) if e else null


static func abrir(mochila:Dictionary,arvore:SceneTree,onde="cabana"):
	var cap = new()
	cap.bagagem = mochila.duplicate(true)
	if arvore.current_scene:
		var velho = arvore.current_scene
		arvore.root.remove_child(velho)
		velho.queue_free()
	arvore.root.add_child(cap)
	arvore.current_scene = cap
	cap.iniciar(onde if onde in INICIO else "cabana")
	if cap.trecho=="cabana" and DisplayServer.get_name()!="headless":
		cap.preparar_mesa()
	return cap

func preparar_mesa():
	# Prepara as sombras e os materiais do sonho durante a abertura da cabana.
	tela.preto.color.a = 1.
	lembranca.cabana.hide()
	oficina.show()
	sol.show()
	ambiente.fog_enabled = true
	oficina.atualizar(pista,1.)
	apresentar_carro(0.)
	await RenderingServer.frame_post_draw
	if trecho!="cabana": return
	ambiente.fog_enabled = false
	sol.hide()
	oficina.hide()
	lembranca.cabana.show()
	enquadrar(Vector3(.19,1.8,2.4),Vector3(.1,1.04,.04))
	tela.escurece(0.,.32)

func salvar():
	var dados = {"oficina_gigante":{"trecho":trecho,"bagagem":bagagem.duplicate(true)}}
	if get_tree().has_meta("campanha"):
		get_tree().get_meta("campanha").call(dados)
		return
	var cfg = ConfigFile.new()
	cfg.set_value("jogo","ponto",dados.oficina_gigante)
	if cfg.save(SAVE+".novo")!=OK or DirAccess.rename_absolute(ProjectSettings.globalize_path(SAVE+".novo"),ProjectSettings.globalize_path(SAVE))!=OK:
		push_warning("Falha ao salvar Oficina Gigante")

func _input(e):
	pad = Legenda.dispositivo(e, .3)

func _ready():
	for a in [["esq",KEY_A,KEY_LEFT,JOY_BUTTON_DPAD_LEFT],["dir",KEY_D,KEY_RIGHT,JOY_BUTTON_DPAD_RIGHT],["frente",KEY_W,KEY_UP,JOY_BUTTON_DPAD_UP],["re",KEY_S,KEY_DOWN,JOY_BUTTON_DPAD_DOWN]]:
		var eixo = InputEventJoypadMotion.new()
		eixo.device = -1
		eixo.axis = JOY_AXIS_LEFT_X if a[0] in ["esq","dir"] else JOY_AXIS_LEFT_Y
		eixo.axis_value = -1. if a[0] in ["esq","frente"] else 1.
		Dupla._criar_acao("og_"+a[0],.22,[Dupla._tecla(a[1]),Dupla._tecla(a[2]),Dupla._botao_controle(a[3]),eixo])
	for a in [["og_saltar",KEY_SPACE,JOY_BUTTON_A],["og_voltar",KEY_R,JOY_BUTTON_Y]]:
		Dupla._criar_acao(a[0],.2,[Dupla._tecla(a[1]),Dupla._botao_controle(a[2])])
	add_child(tela)
	add_child(lente)
	lente.near = .035
	lente.environment = ambiente
	lente.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	lente.make_current()
	ambiente.background_mode = Environment.BG_COLOR
	ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiente.glow_enabled = true
	ambiente.glow_intensity = .55
	ambiente.glow_hdr_threshold = 1.
	ambiente.ssao_enabled = true
	ambiente.ssao_radius = .66
	ambiente.ssao_intensity = 1.4
	sol.rotation = Vector3(-.92,-.55,0.)
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 42
	sol.shadow_opacity = .72
	sol.shadow_bias = .04
	add_child(sol)
	var camada = CanvasLayer.new()
	camada.layer = -1
	var folha = ColorRect.new()
	folha.set_anchors_preset(Control.PRESET_FULL_RECT)
	folha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	folha.material = ShaderMaterial.new()
	folha.material.shader = preload("res://world/painted/wash.gdshader")
	folha.material.set_shader_parameter("uNoiseTex",preload("res://world/painted/uNoiseTex.res"))
	camada.add_child(folha)
	add_child(camada)
	add_child(lembranca)
	lembranca.montar()
	add_child(oficina)
	oficina.montar()

func enquadrar(de,para,fov=48.):
	lente.fov = fov
	lente.look_at_from_position(de,para)

func dizer(i):
	if i==fala: return
	fala = i
	if i<0: tela.diz("","")
	else:
		tela.diz(FALAS[i][0],FALAS[i][1])
		var ator = lembranca.menino
		if i in [2,8]: ator = lembranca.caju
		if i in [3,4]: ator = oficina.piloto
		if i==5: ator = lembranca.pai
		if ator.corpo.cara:
			ator.corpo.cara.falar(FALAS[i][1],[3.6,2.1,3.55,2.8,3.,4.18,3.,3.3,2.45][i])

func marcar(nome):
	tempo = 0.
	trecho = nome
	salvar()

func iniciar(nome):
	guiando = nome in SONHO
	oficina.visible = guiando or nome=="chave"
	lembranca.cabana.visible = nome in ["cabana","plano"]
	lembranca.ferraria.visible = nome=="forja"
	var dia = nome=="plano"
	ambiente.ambient_light_color = Color("c6d6ff" if oficina.visible or dia else "a99ec9")
	ambiente.ambient_light_energy = .55 if oficina.visible or dia else .32
	ambiente.background_color = Color("9fcee7" if dia else "213867")
	ambiente.fog_enabled = oficina.visible
	ambiente.fog_light_color = Color("8f86c2")
	ambiente.fog_density = .009
	ambiente.fog_sky_affect = 0.
	sol.visible = oficina.visible
	sol.light_energy = .95
	sol.light_color = Color("fff0ca")
	tela.abertura = 1.
	tela.preto.color = Color(.05,.04,.17,0.)
	tela.objetivo("")
	tela.pular.text = ""
	dizer(-1)
	if oficina.visible:
		if nome!="chave" or trecho!="estante": pista.partir(nome)
		oficina.atualizar(pista,1.)
		SomDaCena.lugar("sotao")
		if guiando:
			MUS.tocar("03-O-Rabo-do-Caju_loop" if nome=="mesa" else CORRIDA)
			if nome=="mesa": apresentar_carro(0.)
			else: seguir()
		else:
			MUS.tocar("22-Ele-Esta-Vivo")
			SomDaCena.tocar("chave")
			enquadrar(Vector3(4.3,10.96,-113.9),Vector3(2,10.25,-117.4))
	elif nome=="forja":
		MUS.tocar("22-Ele-Esta-Vivo")
		SomDaCena.lugar("lareira")
		SomDaCena.tocar("martelo")
		enquadrar(Vector3(-1.83,1.52,.88),Vector3(-1.93,1.46,-1.62))
	else:
		lembranca.preparar(dia)
		SomDaCena.lugar("mar_praia" if dia else "noite","lareira")
		MUS.tocar("18-Cafe-na-Proa_loop" if dia else "10-Depois-do-Sol_loop")
		enquadrar(Vector3(.19,1.8,2.4),Vector3(.1,1.04,.04))
	marcar(nome)

func cabana():
	if tempo<.55: return
	if tempo<4.4:
		dizer(0)
		enquadrar(Vector3(.24,2.04-tempo*.086,2.55-tempo*.09),Vector3(.03,1.01,.07))
	elif tempo<6.9:
		lembranca.menino.pose.cabeca.x = .23-.19*smoothstep(4.4,5.8,tempo)
		dizer(1)
		enquadrar(Vector3(.18,1.075,.85),Vector3(-.32,.94,-.093),38.)
	elif tempo<10.8:
		dizer(2)
		enquadrar(Vector3(-.62,1.285,.84),Vector3(.51,1.013,.32),40.)
	else:
		if fala==2:
			SomDaCena.tocar("medalhao")
			lembranca.menino.posar({&"coluna":Vector3(0,1,.48),&"bracoD":Vector3(-.26,-.98,.42),&"antebracoD":Vector3(.34,-.07,1),&"bracoE":Vector3(.26,-.98,.42),&"antebracoE":Vector3(-.34,-.07,1)},.66)
			lembranca.menino.dormir(true)
			lembranca.caju.dormir(true)
		dizer(-1)
		lembranca.menino.pose.cabeca.x = .32+.54*smoothstep(10.8,11.58,tempo)
		lembranca.magia.show()
		lembranca.brilho.light_energy = .68*smoothstep(10.8,12.2,tempo)
		enquadrar(Vector3(-.17,1.28,1.094),Vector3(-.41,.897,.34),46.)
		tela.abertura = 1.-smoothstep(11.9,12.7,tempo)
		if tempo>=12.8: iniciar("mesa")

func seguir():
	var s = pista.s
	var x = pista.x
	var h = CIRCUITO.altura(s)
	var teto = smoothstep(33.,37.,s)*(1.-smoothstep(48.5,50.9,s))
	var alto = smoothstep(48.,54.,s)*(1.-smoothstep(77.,82.,s))
	var corredor = smoothstep(37.,40.,s)*(1.-smoothstep(48.,49.,s))
	var de = Vector3(lerpf(x,clampf(x,.57,2.83),corredor),h+2.68-1.08*teto+.74*alto+maxf(0,pista.ar)*.52,-s+4.45)
	var alvo = Vector3(x,h+.62+.24*teto+maxf(0,pista.ar)*.4,-s-2.85)
	var inclinacao = (CIRCUITO.altura(s+4.)-CIRCUITO.altura(s-3.))/7.
	de.y -= inclinacao*2.7
	alvo.y += inclinacao*1.35+minf(0.,pista.ar)*.7
	de.y += minf(0.,pista.ar)*.28
	enquadrar(de,alvo,57.+alto*4.)

func orientar():
	var pulo = Entradas.rotulo("A") if pad else "Espaço"
	var dica = ""
	match "sombra" if trecho=="salto" and pista.s>=77.4 else trecho:
		"mesa":
			dica = "Desvie da sombra e suba a régua"
			if pista.s<4.: dica = "Siga as setas até a régua"
			if pista.s>10.5: dica = "Alinhe o carrinho com a régua"
		"regua": dica = "Suba pela régua"
		"livros":
			dica = "Passe pela fresta entre os livros"
			var dif = CIRCUITO.FRESTA-pista.x
			if pista.s>36. and pista.s<37.5 and absf(dif)>CIRCUITO.MARGEM_FRESTA:
				dica = "Vá para a direita até a fresta" if dif>0 else "Vá para a esquerda até a fresta"
		"lapis","salto":
			dica = pulo+"   Acelere e salte na faixa dourada"
			if pista.s<51. or pista.ar>0.: dica = "Atravesse pelos lápis de cor"
		"sombra": dica = "Desvie da sombra e procure a régua à esquerda"
		"subida": dica = "Suba até a prateleira"
		"estante":
			dica = "Alcance a chave dourada"
			if pista.s>118.6: dica = ("Direcional para baixo" if pad else "S")+"   Dê ré até a chave"
	tela.objetivo(dica)
	var voltar = (Entradas.rotulo("Y") if pad else "R")+"   Voltar"
	var ponto = mostrar_volta and tempo<2.
	var tamanho = 28 if ponto else 20
	if tela.pular.get_theme_font_size("font_size")!=tamanho:
		tela.pular.add_theme_font_size_override("font_size",tamanho)
	if ponto:
		tela.pular.text = voltar+(" à régua" if trecho=="regua" else " aos lápis")
	else:
		tela.pular.text = ("Direcional" if pad else "WASD")+"   Pilotar      "+voltar

func apresentar_carro(t):
	var u = smoothstep(1.94,3.36,t)
	var ang = 2.39*(1.-u)
	enquadrar(Vector3(3.73*sin(ang),1.47+1.21*u,lerpf(3.45,4.45,u)*cos(ang)),Vector3(0,.59+.09*u,-2.85*u),lerpf(43.,57.,u))

func pilotar(dt):
	# A trilha do jogo encerra a vinheta de Caju após doze segundos.
	if MUS.faixa.is_empty(): MUS.tocar(CORRIDA)
	if trecho=="mesa" and tempo<3.36:
		dizer(3)
		apresentar_carro(tempo)
		pista.tempo += dt
		oficina.atualizar(pista,dt)
		return
	if retorno>0:
		retorno = maxf(0,retorno-dt)
		tela.preto.color.a = .81*sin(PI*retorno/.96)
		if retorno<.48 and pista.motivo!="":
			pista.partir(trecho)
			oficina.atualizar(pista,1.)
			oficina.carro.reset_physics_interpolation()
			seguir()
		return
	var controle = Input.get_vector("og_esq","og_dir","og_frente","og_re")
	var caindo = pista.queda
	pista.mover(dt,controle,Input.is_action_just_pressed("og_saltar"))
	# Verifique onde a queda começou, antes de o carrinho avançar no ar.
	if not caindo and pista.queda and lembrete_vao==0.:
		if (pista.s>62. and pista.s<64.4) or (pista.s>75. and pista.s<77.4):
			lembrete_vao = 3.6
	oficina.atualizar(pista,dt)
	seguir()
	if pista.motivo!="" or Input.is_action_just_pressed("og_voltar"):
		if mostrar_volta and tempo<2.: tela.pular.text = ""
		mostrar_volta = false
		if pista.motivo=="":
			pista.motivo = "De volta à pista"
			if lembrete_vao>0.: lembrete_vao = -1.
		dizer(-1)
		retorno = .96
		tela.objetivo(pista.motivo)
		SomDaCena.tocar("sopro")
		return
	rolamento += absf(pista.v)*dt
	if rolamento>4.5 and pista.ar==0:
		SomDaCena.tocar("rolar",Vector3.INF,-14.,1.24)
		rolamento = 0.
	if pista.trecho!=trecho:
		if pista.trecho=="chave":
			iniciar("chave")
			return
		marcar(pista.trecho)
		mostrar_volta = trecho in ["regua","lapis"]
		SomDaCena.tocar("foco")
	if trecho=="livros" and tempo<3.5: dizer(4)
	else: dizer(-1)
	orientar()

func final():
	match trecho:
		"chave":
			pista.tempo += get_physics_process_delta_time()
			oficina.atualizar(pista,0.)
			enquadrar(Vector3(7.25-tempo*.48,10.77,-113.48),Vector3(2.,10.41,-117.12),47.)
			tela.preto.color = Color(1.,.79,.4,smoothstep(1.55,2.37,tempo))
			if tempo>=2.4: iniciar("forja")
		"forja":
			dizer(5)
			tela.preto.color = Color(1.,.79,.4,1.-smoothstep(0.,.5,tempo)+smoothstep(4.35,4.97,tempo))
			enquadrar(Vector3(-1.99,1.51,.99-.13*tempo),Vector3(-1.92,1.42,-1.59),44.)
			lembranca.pai.pose.peso = 1.
			lembranca.pai.pose.cabeca = Vector3(.06*sin(tempo*4.),-.07,.055)
			if tempo>=5.: iniciar("plano")
		"plano":
			lembranca.mara.acompanhar(tempo)
			tela.abertura = smoothstep(0.,.64,tempo)
			if tempo<3.64:
				dizer(6)
				if tempo>.85 and not lembranca.caju.corpo.is_processing(): lembranca.caju.dormir(false)
				enquadrar(Vector3(.09,1.44,2.12),Vector3(.13,1.11,0),44.)
			elif tempo<7.24:
				if fala!=7:
					SomDaCena.tocar("papel_abrir")
					lembranca.menino.pose.cabeca.x = .33
				dizer(7)
				enquadrar(Vector3(.1,2.9,.58),Vector3(.1,.76,.535),24.4)
			elif tempo<10.04:
				if fala!=8:
					SomDaCena.tocar("mico_feliz")
					if lembranca.menino.corpo.cara: lembranca.menino.corpo.cara.expressao(&"neutro",.2)
					lembranca.caju.toca(&"acenar")
				dizer(8)
				enquadrar(Vector3(-.54,1.22,.39),Vector3(.55,1.007,.39),42.)
			else:
				dizer(-1)
				lembranca.caju.toca(&"parado")
				lembranca.menino.pose.cabeca.x = .025
				enquadrar(Vector3(.09,1.6,2.55),Vector3(.17,1.11,0),46.)
				tela.objetivo("Plano dos pequenos  ·  Rumo à Fortaleza da Torre")
				bagagem.segundo_sonho = true
				bagagem.plano_pequenos = true
				terminou_plano = true
				terminou.emit(bagagem.duplicate(true))

func _physics_process(dt):
	if terminou_plano: return
	tempo += dt
	if trecho=="cabana": cabana()
	elif guiando:
		pilotar(dt)
		if lembrete_vao>0.:
			lembrete_vao -= dt
			if pista.ar>0. or lembrete_vao<=0.: lembrete_vao = -1.
			else: tela.objetivo((Entradas.rotulo("A") if pad else "Espaço")+"   Pule na faixa dourada!")
	else: final()
