extends Node3D
signal terminou(bagagem:Dictionary)
const MUS = preload("res://music/music.gd")
const F = preload("res://story/fortress_lines.gd").FALAS
const SAVE = "user://fortaleza.cfg"
const INICIO = ["bruma","ancora","rocha","canal","alavanca","escada","ponte","relogio","galeria","duto","casco","subsolo"]
const PORTO = preload("res://world/painted/fortress/harbour.gd")
const CANAL = preload("res://world/painted/fortress/channel.gd")
const PONTE = preload("res://world/painted/fortress/bridge.gd")
const GALERIA = preload("res://world/painted/fortress/gallery.gd")
const ROCHA = Vector3(-17.53,.624,.44)
const MICO = Vector3(-18.51,.624,.35)
const ENTRADA = Vector3(-16.02,-1.47,0)
const ALAVANCA = Vector3(-2.44,-2.28,0)
const TOPO = Vector3(.06,3.,1.21)
const INICIO_VIGA = Vector3(1.78,5.84,.08)
const SALA = Vector3(12,3,-2.36)
const DUTO = Vector3(12,3,-20.56)
const SAIDA = Vector3(12,2.78,-28.)
var bagagem = {}
var trecho = ""
var etapa = ""
var tempo = 0.
var total = 0.
var fala = -1
var pad = Legenda.controle
var recuos = 0
var relogio = 0.
var gelado = 0.
var passo = 0.
var bloqueado = false
var avisou_viga = false
var liberacao = 0.
var v = Vector2.ZERO
var agir = false
var j:Ator
var m:Ator
var barco = preload("res://world/village/grandpa_boat.tscn").instantiate()
var proa = Node3D.new()
var bussola = BussolaMao.new()
var peixe = preload("res://world/fish/fish_model.gd").new()
var tatu = preload("res://characters/dreams/s-tatu.glb").instantiate()
var casco:AnimationPlayer
var tela = Legenda.new()
var lente = Camera3D.new()
var luz = preload("res://world/painted/fortress/light.gd").new()
var porto = PORTO.new()
var canal = CANAL.new()
var ponte = PONTE.new()
var galeria = GALERIA.new()
var guardas = []
var largada = Vector3.ZERO
var inicio_caju = Vector3.ZERO
var controle = Node3D.new()
var rota = []
var colosso
var indicacao = preload("res://story/fortress_guide.gd").new()

static func continuar(arvore: SceneTree):
	var e = preload("res://story/point.gd").ler(SAVE,INICIO)
	return abrir(e.bagagem,arvore,e.trecho) if e else null


static func abrir(mochila:Dictionary,arvore:SceneTree,onde="bruma"):
	var cap = new()
	cap.bagagem = mochila.duplicate(true)
	if arvore.current_scene:
		var velho = arvore.current_scene
		arvore.root.remove_child(velho)
		velho.queue_free()
	arvore.root.add_child(cap)
	arvore.current_scene = cap
	cap.iniciar(onde if onde in INICIO else "bruma")
	return cap

func salvar():
	var dados = {"trecho":trecho,"bagagem":bagagem.duplicate(true)}
	if get_tree().has_meta("campanha"):
		get_tree().get_meta("campanha").call({"fortaleza":dados})
		return
	var cfg = ConfigFile.new()
	cfg.set_value("jogo","ponto",dados)
	if cfg.save(SAVE+".novo")!=OK or DirAccess.rename_absolute(ProjectSettings.globalize_path(SAVE+".novo"),ProjectSettings.globalize_path(SAVE))!=OK:
		push_warning("Falha ao salvar Fortaleza da Torre")

func _input(e):
	pad = Legenda.dispositivo(e, .3)
	if etapa in ["relogio","travessia"]: tela.pausar_relogio(e)

func _ready():
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for a in [["esq",KEY_A,KEY_LEFT,JOY_BUTTON_DPAD_LEFT],["dir",KEY_D,KEY_RIGHT,JOY_BUTTON_DPAD_RIGHT],["frente",KEY_W,KEY_UP,JOY_BUTTON_DPAD_UP],["re",KEY_S,KEY_DOWN,JOY_BUTTON_DPAD_DOWN]]:
		var eixo = InputEventJoypadMotion.new()
		eixo.device = -1
		eixo.axis = JOY_AXIS_LEFT_X if a[0] in ["esq","dir"] else JOY_AXIS_LEFT_Y
		eixo.axis_value = -1. if a[0] in ["esq","frente"] else 1.
		Dupla._criar_acao("ft_"+a[0],.22,[Dupla._tecla(a[1]),Dupla._tecla(a[2]),Dupla._botao_controle(a[3]),eixo])
	for a in [["ft_acao",KEY_E,JOY_BUTTON_X],["ft_mico",KEY_Q,JOY_BUTTON_LEFT_SHOULDER],["ft_tempo",KEY_L,JOY_BUTTON_Y],["ft_correr",KEY_SHIFT,JOY_BUTTON_B]]:
		Dupla._criar_acao(a[0],.2,[Dupla._tecla(a[1]),Dupla._botao_controle(a[2])])
	add_child(tela)
	tela.add_child(indicacao)
	add_child(lente)
	lente.near = .045
	lente.make_current()
	add_child(luz)
	luz.montar(lente)
	for cena in [porto,canal,ponte,galeria]:
		var grupo = Node3D.new()
		add_child(grupo)
		cena.montar(grupo)
	for p in porto.guardas:
		var a = Ator.criar("soldado",Color("d69374"),.7)
		porto.raiz.add_child(a)
		a.de_pe(p,p+Vector3.BACK)
		a.corpo.preparar_entrada()
	for i in 2:
		var a = Ator.criar("soldado",Color("d69374"),.7)
		ponte.raiz.add_child(a)
		guardas.append(a)
		a.toca(&"andar")
		a.corpo.preparar_entrada()
	add_child(barco)
	add_child(proa)
	barco.rotation.y = PI*.5

	j = Ator.criar("menino",Color(.87,.55,.4),.65)
	m = Ator.criar("mico",Color(.42,.28,.27),.21)
	add_child(j)
	add_child(m)
	var itens = preload("res://player/equipment/equipment.gd").new()
	j.add_child(itens)
	for id in [&"mochila",&"faixa"]: itens.vestir(j.corpo,id)
	add_child(bussola)
	bussola.fracao_altura_tela = .197
	bussola.deslocamento_canto = Vector2(.77,-.44)
	add_child(controle)
	controle.add_child(peixe)
	add_child(tatu)
	tatu.scale = Vector3.ONE*1.52
	tatu.rotation.y = PI
	casco = tatu.find_children("*","AnimationPlayer",true,false)[0]
	casco.play("parado")
	j.rotation.y = -PI*.5
	m.rotation.y = -PI*.5

func local(cenario):
	luz.troca(cenario)
	porto.raiz.visible = cenario=="porto"
	barco.visible = porto.raiz.visible
	canal.raiz.visible = cenario=="canal"
	peixe.visible = canal.raiz.visible
	ponte.raiz.visible = cenario=="ponte"
	galeria.raiz.visible = cenario=="galeria"
	bussola.visible = false
	tatu.visible = false
	j.visible = not peixe.visible
	m.visible = j.visible
	match cenario:
		"porto":
			SomDaCena.lugar("mar_aberto","barco_agua")
			MUS.tocar("11-O-Livro-e-a-Agulha_loop")
		"canal":
			SomDaCena.lugar("fundo")
			MUS.tocar("19-Escamas-de-Vidro_loop")
		"ponte":
			SomDaCena.lugar("mar_praia","corrente")
			MUS.tocar("21-Passos-Sob-as-Vigas_loop")
		"galeria":
			SomDaCena.lugar("torre")
			MUS.tocar("12-Pela-Janela_loop")

func iniciar(nome):
	var i = INICIO.find(nome)
	barco.position = Vector3(-18,0,3.8)
	bussola.configurar(proa,lente,Vector3(-32,0,42))
	bussola.destino = PORTO.TORRE
	ponte.baixar(1. if i>=5 else 0.)
	if i>=8:
		ponte.aberta = true
		ponte.portao.position.y = 5.84
		ponte.trava.rotation.z = -PI
	if i>=11: galeria.quebrar(1.)
	if i<3:
		local("porto")
		if nome=="bruma": barco.position = Vector3(-11,0,48.)
		if nome=="ancora": barco.position = Vector3(-18,0,15.)
		a_bordo()
		bussola.visible = nome!="rocha"
		if nome=="rocha":
			j.position = ROCHA
			m.position = MICO
			j.rotation.y = -PI*.5
			m.rotation.y = -PI*.5
	elif i<5:
		local("canal")
		peixe.position = ENTRADA if i==3 else ALAVANCA
		peixe.rotation.y = -PI*.5
	elif i<9:
		local("ponte")
		j.position = TOPO
		m.position = Vector3(0,.61,2.95) if i==5 else PONTE.PE
		if i>=7: m.position = INICIO_VIGA
		if i>=8: m.position = Vector3(11.13,3.,1.32)
		if i>=8:
			for k in 2:
				guardas[k].position = Vector3(9.71+k*4.56,3.,-.71)
				guardas[k].rotation.y = 0.
		if i>=7: j.rotation.y = -2.32
		if i==5:
			j.position = Vector3(-.84,.61,2.62)
			m.rotation.y = 0.
	else:
		local("galeria")
		j.position = DUTO if i<11 else SAIDA
		m.position = j.position+Vector3(-.72,0,.33)
		j.rotation.y = 0.
		m.rotation.y = 0.
		if i==11: m.position.y = GALERIA.chao(m.position.z)
		if i==10:
			tatu.position = j.position
			tatu.show()
			j.hide()
	mudar(nome)
	if nome=="galeria" and bagagem.has("passagem_galeria"):
		entrar_galeria()
	camera_atual()

func mudar(nome):
	etapa = nome
	tempo = 0.
	largada = j.position
	inicio_caju = m.position
	bloqueado = false
	dizer(-1)
	indicacao.apagar()
	tela.objetivo("")
	if nome in INICIO:
		trecho = nome
		salvar()
	if nome=="bruma": SomDaCena.tocar("bussola")
	if nome=="galeria":
		for a in guardas: anim(a,&"parado")
	if nome=="subsolo":
		MUS.tocar()
		j.rotation.y = 0.

func dizer(i):
	if fala==i: return
	fala = i
	if i<0: tela.diz("","")
	else: tela.diz(F[i][0],F[i][1])

func orientar(texto,alvo=null):
	if pad:
		texto = texto.replace("WASD","Direcional").replace("E   ","X   ").replace("Q   ","LB   ").replace("L   ",Entradas.rotulo("Y")+"   ").replace("W   ","↑   ").replace("D   ","→   ").replace("W / S","↑ / ↓").replace("A / D","← / →")
	tela.objetivo(texto)
	indicacao.marcar(lente,alvo,gelado)

func anim(a,clipe,ritmo=1.):
	if a.get_meta("acao","")!=clipe:
		a.set_meta("acao",clipe)
		a.toca(clipe,ritmo,.12)

func a_bordo():
	proa.position = barco.position
	j.position = barco.position+Vector3(-.37,.209+barco.casco.position.y,.25)
	m.position = barco.position+Vector3(-.28,.552+barco.casco.position.y,1.02)
	j.rotation.y = 1.26
	m.rotation.y = .37

func mar(dt):
	match etapa:
		"bruma":
			var u = minf(1.,tempo/12.)
			barco.position = Vector3(-11,0,48).lerp(Vector3(-18,0,15),u)
			a_bordo()
			dizer(-1 if tempo<1.38 else (0 if tempo<4.64 else (1 if tempo<8.05 else 2)))
			bussola.visible = tempo<4.64
			if tempo>=8.05:
				j.rotation.y = lerp_angle(1.26,2.57,smoothstep(8.35,9.44,tempo))
				anim(j,&"conversar")
			if tempo>=12.:
				anim(j,&"parado")
				bussola.show()
				mudar("ancora")
		"ancora":
			barco.position.z = clampf(barco.position.z+v.y*dt*3.1,3.8,16.)
			a_bordo()
			var perto = barco.position.z<=3.81
			orientar("E   Pare atrás da pedra" if perto else "W   Navegue até a pedra",ROCHA+Vector3.UP*.43)
			if agir and perto:
				bussola.hide()
				SomDaCena.tocar("ancora")
				mudar("desembarque")
		"desembarque":
			var u = clampf(tempo/1.26,0.,1.)
			j.rotation.y = 0.
			m.rotation.y = 0.
			var w = clampf((tempo-.28)/1.24,0.,1.)
			anim(j,&"saltar")
			anim(m,&"saltar")
			j.position = largada.lerp(ROCHA,u)+Vector3.UP*sin(u*PI)*1.21
			m.position = inicio_caju.lerp(MICO,w)+Vector3.UP*sin(w*PI)*1.46
			if w==1.:
				anim(j,&"parado")
				anim(m,&"parado")
				j.rotation.y = -PI*.5
				m.rotation.y = -PI*.5
				SomDaCena.tocar("desembarcar")
				mudar("rocha")
		"rocha":
			orientar("E   Vire Peixe e mergulhe no canal",Vector3(-16.15,.42,.3))
			if agir:
				SomDaCena.tocar("virar_peixe")
				mudar("mergulho")
		"mergulho":
			var u = minf(1.,tempo/1.16)
			j.position = ROCHA.lerp(ENTRADA,u)+Vector3.UP*sin(u*PI)
			anim(j,&"saltar")
			tela.preto.color.a = smoothstep(.57,.84,u)
			if u>=1.:
				SomDaCena.tocar("mergulhar")
				local("canal")
				peixe.position = ENTRADA
				peixe.rotation.y = -PI*.5
				mudar("canal")

func livre_na_agua(p):
	for q in CANAL.GRADES:
		if absf(p.x-q[0])<.58 and p.y>q[1]-.37: return false
	for q in CANAL.RECIFES:
		var dx = absf(p.x-q[0])
		if dx<1.19 and p.y<q[1]+.46-.37*dx*dx: return false
	return true

func nado(dt):
	tela.preto.color.a = maxf(0.,tela.preto.color.a-dt*3.)
	canal.atualizar(dt,total)
	peixe.tinta.set_shader_parameter("fase",total*9.)
	peixe.tinta.set_shader_parameter("forca",v.length()*.8+.17)
	if etapa=="empurrar":
		var u = smoothstep(0.,.78,tempo)
		canal.haste.rotation.z = lerpf(.87,-.94,u)
		var ponta = CANAL.PIVO + Vector3(-.83*sin(canal.haste.rotation.z)-.59,.83*cos(canal.haste.rotation.z),.32)
		var contato = smoothstep(0.,.24,tempo)
		peixe.position = largada.lerp(ponta,contato)
		peixe.rotation.y = lerp_angle(peixe.rotation.y,-PI*.5,contato)
		peixe.rotation.x = lerpf(peixe.rotation.x,0.,contato)
		tela.preto.color.a = smoothstep(.96,1.29,tempo)
		if tempo>=1.31:
			local("ponte")
			# A saída do canal fica na base da escada. Caju vem pela passarela externa.
			j.position = Vector3(-1.,-.84,3.62)
			m.position = MICO
			anim(j,&"nadar")
			anim(m,&"correr",1.3)
			mudar("comporta")
			SomDaCena.tocar("corrente")
		return
	var antes = peixe.position
	var d = Vector3(v.x,-v.y,0)*dt*3.24
	var p = antes
	p.x = clampf(antes.x+d.x,-17.24,-2.39)
	if not livre_na_agua(p): p.x = antes.x
	p.y = clampf(antes.y+d.y,-6.09,-.77)
	if not livre_na_agua(p): p.y = antes.y
	peixe.position = p
	if absf(v.x)>.01: peixe.rotation.y = lerp_angle(peixe.rotation.y,-signf(v.x)*PI*.5,dt*11.)
	peixe.rotation.x = lerpf(peixe.rotation.x,-v.y*.47,dt*9.)
	var alvo = CANAL.PIVO+Vector3(-.56,.56,0)
	var dica = "Nade até a alavanca"
	for par in [[-13.,-5.09],[-10.54,-1.91],[-8.,-4.68],[-5.91,-2.51],[-3.65,-5.41]]:
		if p.x<par[0]+.13:
			alvo = Vector3(par[0],par[1],0)
			dica = "Passe por baixo da grade" if par[1]<-4. else "Suba por cima das pedras"
			break
	var perto = p.distance_to(ALAVANCA)<.68
	if p.x> -2.96 and etapa=="canal": mudar("alavanca")
	if perto:
		orientar("E   Empurre a alavanca da escada",CANAL.PIVO+Vector3(-.52,.88,0))
		if agir:
			mudar("empurrar")
			largada = p
			SomDaCena.tocar("ferrolho")
	else: orientar("WASD   "+dica,alvo)
	if fmod(tempo,1.22)<dt and v.length()>.3: SomDaCena.tocar("bolhas")

func mover_guarda(dt):
	if gelado>0:
		gelado = maxf(0.,gelado-dt)
		if gelado<.0001:
			gelado = 0.
			for a in guardas: a.process_mode = Node.PROCESS_MODE_INHERIT
			if etapa=="travessia":
				recuos += 1
				mudar("recuo")
				SomDaCena.tocar("mico_aviso")
	if gelado==0.: relogio+=dt
	ponte.atualizar(relogio,gelado)
	for i in 2:
		var a = guardas[i]
		if ponte.aberta:
			if gelado>0 and etapa=="abrir": continue
			var alvo = Vector3(9.71+i*4.56,3.,-.71)
			var d = a.position.direction_to(alvo)
			a.position = a.position.move_toward(alvo,dt*2.15)
			if a.position.distance_to(alvo)<.02:
				a.rotation.y = 0.
				anim(a,&"parado")
			else:
				anim(a,&"andar",1.36)
				a.rotation.y = atan2(-d.x,-d.z)
		else:
			var t = relogio*.72+i*PI
			var x = 6.+sin(t)*2.12
			var pos = Vector3(x-3.,0.,-.64-i*.92).rotated(Vector3.BACK,ponte.altura)
			a.position = ponte.tabuleiro.position+pos
			a.rotation.y = -signf(cos(t))*PI*.5

func mecanismo(dt):
	tela.preto.color.a = maxf(0.,tela.preto.color.a-dt*2.3)
	mover_guarda(dt)
	match etapa:
		"comporta":
			ponte.baixar(smoothstep(.22,1.86,tempo))
			var u = minf(1.,tempo/1.66)
			j.position = largada.lerp(Vector3(-.84,.61,2.62),u)+Vector3.UP*sin(u*PI)*.33
			if u>=1.: anim(j,&"parado")
			if tempo<.86:
				var k = tempo/.86
				m.position = inicio_caju.lerp(Vector3(-17.48,.61,2.86),k)+Vector3.UP*sin(k*PI)*.86
			else:
				m.position = Vector3(-17.48,.61,2.86).lerp(Vector3(0,.61,2.95),minf(1.,(tempo-.86)/3.45))
				m.position.z += .27*smoothstep(-2.,-.84,m.position.x)*smoothstep(0.,-.84,m.position.x)
			if tempo>=4.32:
				m.rotation.y = 0.
				anim(m,&"parado")
				SomDaCena.tocar("mico_feliz")
				mudar("escada")
		"escada","subida":
			orientar("W   Suba a escada com Caju",Vector3(.11,3.31,2.35))
			if v.y<-.1:
				if etapa=="escada":
					mudar("subida")
					SomDaCena.tocar("mico_subiu")
				passo = minf(passo+dt*(-v.y),3.76)
			var u = minf(passo/2.39,1.)
			var w = clampf((passo-1.41)/2.35,0.,1.)
			for a in [m,j]:
				var k = u if a==m else w
				var pe = Vector3(0,.61,2.98)
				var topo = Vector3(0,3.06,2.95)
				var fim = PONTE.PE if a==m else TOPO
				a.rotation.y = 0.
				if k<.69:
					a.position = (inicio_caju if a==m else largada).lerp(pe,minf(k*7.,1.))+Vector3.UP*2.45*smoothstep(.1,.69,k)
				else:
					a.position = topo.lerp(fim,(k-.69)/.31)+Vector3.UP*.34*sin((k-.69)/.31*PI)
				anim(a,&"escalar" if v.y<-.1 and k>0. and k<1. else &"parado")
			if passo>=3.76:
				passo = 0.
				for a in [m,j]:
					a.rotation.y = -PI*.5
					anim(a,&"parado")
				mudar("ponte")
		"ponte":
			if tempo<3.36: dizer(3)
			elif tempo<6.12:
				j.rotation.y = lerp_angle(j.rotation.y,-2.32,dt*6.7)
				m.rotation.y = lerp_angle(m.rotation.y,2.28,dt*6.7)
				anim(j,&"conversar")
				dizer(4)
			else:
				dizer(-1)
				anim(j,&"parado")
				orientar("Q   Troque para o Caju",m.position+Vector3.UP*.8)
				if Input.is_action_just_pressed("ft_mico"):
					SomDaCena.tocar("troca")
					mudar("escalar")
		"escalar":
			orientar("W   Escale até a viga",INICIO_VIGA+Vector3.UP*.38)
			var k = maxf(-v.y,0.)
			passo = minf(1.,passo+dt*k*.61)
			m.rotation.y = 0.
			anim(m,&"escalar" if k>.1 else &"parado")
			m.position = PONTE.PE.lerp(INICIO_VIGA,pow(passo,4))+Vector3.UP*2.84*(passo-pow(passo,4))
			if passo>=1.:
				m.rotation.y = -PI*.5
				anim(m,&"parado")
				passo = 0.
				mudar("relogio")
		"relogio":
			var pronto = ponte.altura<=.001
			if pronto and not avisou_viga:
				avisou_viga = true
				if not Input.is_action_just_pressed("ft_tempo"): SomDaCena.tocar("foco")
			var texto = "L   Congele a ponte agora!" if pronto else "Espere a viga ficar reta"
			if bloqueado and not pronto: texto = "Ainda está alta! Espere a viga baixar"
			orientar(texto,Vector3(3.2,5.92,.1))
			if Input.is_action_just_pressed("ft_tempo"):
				if pronto:
					gelado = 5.
					SomDaCena.tocar("pausa")
					for a in guardas: a.process_mode = Node.PROCESS_MODE_DISABLED
					mudar("travessia")
				else:
					bloqueado = true
					SomDaCena.tocar("errado")
		"travessia":
			m.position.x = clampf(m.position.x+v.x*dt*3.91,1.78,11.86)
			anim(m,&"correr" if absf(v.x)>.1 else &"parado",1.26)
			if absf(v.x)>.1: m.rotation.y = -signf(v.x)*PI*.5
			var perto = m.position.x>=11.28
			orientar("E   Gire a trava" if perto else "D   Corra pela viga até a trava",PONTE.TRAVA+Vector3.UP*.86)
			if perto and agir:
				m.rotation.y = -.79
				anim(m,&"pegar")
				mudar("abrir")
				ponte.aberta = true
				SomDaCena.tocar("ferrolho")
		"recuo":
			orientar("O tempo voltou! Tente de novo na viga")
			m.rotation.y = PI*.5
			anim(m,&"saltar")
			var u = minf(1.,tempo/1.47)
			m.position = inicio_caju.lerp(INICIO_VIGA,u)+Vector3.UP*sin(PI*u)*.46
			m.position.y += clampf(m.position.x-3.,0.,6.)*tan(ponte.altura)
			if u==1.:
				m.rotation.y = -PI*.5
				anim(m,&"parado")
				mudar("relogio")
		"abrir":
			ponte.trava.rotation.z = -PI*smoothstep(0.,.71,tempo)
			ponte.portao.position.y = lerpf(2.92,5.84,smoothstep(.64,2.,tempo))
			if tempo>.62:
				anim(m,&"parado")
				m.rotation.y = lerp_angle(m.rotation.y,2.52,dt*6.4)
				dizer(5)
			if gelado<=0: liberacao+=dt
			if tempo>3.32 and liberacao>.51:
				var u = minf(smoothstep(3.32,4.52,tempo),smoothstep(.51,1.65,liberacao))
				anim(m,&"saltar")
				m.position = inicio_caju.lerp(Vector3(11.13,3.,1.32),u)+Vector3.UP*.46*sin(PI*u)
				if u==1. and gelado<=0:
					anim(m,&"parado")
					mudar("galeria")
		"galeria":
			var x = j.position.x
			var z = j.position.z
			var direcao = v
			if x<10.89:
				direcao.y = 0
				z = move_toward(z,1.22 if x<2.66 else .93,dt*1.52)
			x = clampf(x+direcao.x*dt*3.01,.04,12.76)
			if z<-.22: x = clampf(x,11.21,12.76)
			elif z<.87: x = maxf(x,10.9)
			z = clampf(z+direcao.y*dt*3.01,-1.87 if absf(x-12.)<.81 else -.22,1.44)
			andar(Vector3(x,3.,z),dt)
			orientar("D   Passe atrás dos guardas" if x<11.22 else "W   Entre na galeria",Vector3(12,4.51,-1.8))
			if z<=-1.8 and absf(x-12.)<.81:
				mudar("entrada")
				SomDaCena.tocar("porta")
		"entrada":
			tela.preto.color.a = smoothstep(0.,.36,tempo)
			if tempo>.37:
				entrar_galeria()

func entrar_galeria():
	local("galeria")
	mudar("corredor")
	colosso = preload("res://combat/bosses/colossus.gd").new()
	colosso.ligar(self)

func andar(destino,dt):
	var d = destino-j.position
	var movendo = d.length()>.001
	var rapido = d.length()>dt*3.23
	if movendo:
		j.rotation.y = lerp_angle(j.rotation.y,atan2(-d.x,-d.z),1.-exp(-dt*17.))
		passo+=d.length()
		if passo>.81:
			passo = 0.
			SomDaCena.tocar("andar_madeira" if etapa=="galeria" else "andar_pedra")
	anim(j,(&"correr" if rapido else &"andar") if movendo else &"parado",1.3)
	j.position = destino
	if etapa=="galeria": return
	# O mico refaz os passos do menino em vez de cortar as quinas dos montes.
	if rota.is_empty() or destino.distance_to(rota[-1])>.13: rota.append(destino)
	if rota.size()>6:
		var ponto = rota[0]
		var rumo = ponto-m.position
		m.rotation.y = lerp_angle(m.rotation.y,atan2(-rumo.x,-rumo.z),1.-exp(-dt*15.))
		m.position = m.position.move_toward(ponto,dt*5.64)
		if m.position.distance_to(ponto)<.04: rota.pop_front()
		anim(m,&"correr",1.16)
	else: anim(m,&"parado")

func passagem(p):
	for q in GALERIA.MONTES:
		if absf(p.z-q[0]-.24)<1.17 and (p.x-12)*q[1]>-.18: return false
	return true

func interior(dt):
	tela.preto.color.a = maxf(0.,tela.preto.color.a-dt*2.7)
	match etapa:
		"corredor":
			if colosso:
				if colosso.atualizar(dt): return
				colosso.queue_free()
				colosso = null
			var d = v*dt*(4.4 if Input.is_action_pressed("ft_correr") else 2.61)
			var p = j.position
			p.x = clampf(p.x+d.x,9.97,14.03)
			if not passagem(p): p.x = j.position.x
			p.z = clampf(p.z+d.y,DUTO.z,-1.84)
			if not passagem(p): p.z = j.position.z
			andar(p,dt)
			var alvo = Vector3(12,4.,-25.74)
			for q in GALERIA.MONTES:
				if p.z>q[0]+.31:
					alvo = Vector3(12.-q[1]*1.17,3.54,q[0]-.98)
					break
			orientar("WASD   Desvie das pedras até o duto",alvo)
			if p.z<=DUTO.z:
				mudar("duto")
				anim(j,&"parado")
				anim(m,&"parado")
		"duto":
			j.position = largada.lerp(DUTO,smoothstep(0.,.86,tempo))
			m.position = inicio_caju.lerp(DUTO+Vector3(-.72,0,.33),smoothstep(0.,.86,tempo))
			if tempo<2.33 or tempo>=4.22: j.rotation.y = lerp_angle(j.rotation.y,0.,dt*7.)
			m.rotation.y = lerp_angle(m.rotation.y,-1.64,dt*7.)
			if tempo<2.33: dizer(6)
			elif tempo<4.22:
				anim(j,&"conversar")
				j.rotation.y = lerp_angle(j.rotation.y,1.62,dt*9.3)
				dizer(7)
			else:
				dizer(-1)
				anim(j,&"parado")
				orientar("E   Vire Tatu-Casco",Vector3(12,4.35,-25.72))
				if agir:
					SomDaCena.tocar("medalhao")
					tatu.position = j.position
					j.hide()
					tatu.show()
					casco.play("fechar")
					mudar("casco")
		"casco":
			var k = maxf(0.,-v.y)
			orientar("W   Role e rompa a parede rachada",Vector3(12,4.54,-25.7))
			if k>.1:
				if casco.current_animation!="rolar":
					casco.play("rolar",.12)
					SomDaCena.tocar("rolar")
				tatu.position.z = move_toward(tatu.position.z,-25.26,k*dt*5.16)
			elif casco.current_animation=="rolar": casco.play("parado",.16)
			if tatu.position.z<=-25.25:
				SomDaCena.tocar("pedra_quebra")
				mudar("quebra")
		"quebra":
			galeria.quebrar(minf(tempo/1.26,1.))
			var u = smoothstep(0.,1.16,tempo)
			tatu.position = Vector3(12,3.,-25.26).lerp(SAIDA,u)
			var k = smoothstep(.34,2.4,tempo)
			m.position = inicio_caju.lerp(SAIDA+Vector3(-.72,0,.33),k)
			m.position.y = GALERIA.chao(m.position.z)
			m.rotation.y = 0.
			anim(m,&"correr" if k>0. and k<1. else &"parado")
			if tempo>1.16 and tatu.visible:
				SomDaCena.tocar("voltar_menino")
				j.position = SAIDA
				tatu.hide()
				j.show()
			if k>=1.:
				rota.clear()
				mudar("subsolo")
		"subsolo":
			var p = j.position
			p.x = clampf(p.x+v.x*dt*2.73,10.94,13.06)
			p.z = clampf(p.z+v.y*dt*2.73,-38.46,-28.)
			p.y = GALERIA.chao(p.z)
			andar(p,dt)
			orientar("W   Desça aos subsolos da Torre",Vector3(12,2.33,-39.38))
			if p.z<=-38.4:
				anim(j,&"parado")
				anim(m,&"parado")
				mudar("fim")
				bagagem.fortaleza_infiltrada = true
				bagagem.subsolo_torre = true
				tela.objetivo("Subsolos da Torre  ·  Fim do capítulo 12")
				terminou.emit(bagagem.duplicate(true))

func plano(de,para,fov=48.):
	lente.fov = fov
	lente.look_at_from_position(de,para)

func camera_atual():
	match etapa:
		"bruma":
			var p = barco.position
			var u = smoothstep(0.,7.14,tempo)
			var a = p+Vector3(4.5-2.*u,3.31,7.24)
			var centro = a.lerp(Vector3(0,9.,-21),.34)
			if tempo<4.64: plano(a,centro,49.)
			elif tempo<8.05: plano(Vector3(-8.04,3.37,-1.88),Vector3(-1.04,3.09,-10.),47.)
			else: plano(p+Vector3(-2.51,1.31,-.34),p+Vector3(-.21,.926,.54),36.)
		"ancora":
			var p = barco.position
			plano(p+Vector3(-5.11,4.17,5.37),p+Vector3(-.15,.96,-1.27),49.)
		"desembarque":
			plano(Vector3(-22.78,2.21,1.81),Vector3(-18,1.54,2.16),51.)
		"rocha","mergulho":
			plano(Vector3(-15.38,1.98,3.02),Vector3(-17.24,1.12,.01),46.)
		"canal","alavanca","empurrar":
			var x = minf(-2.01,peixe.position.x+1.14)
			var y = clampf(peixe.position.y,-4.43,-2.42)
			var foco = smoothstep(0.,.82,tempo) if etapa=="empurrar" else 0.
			plano(Vector3(x+.18,y+.32,6.51-2.79*foco),Vector3(x+.43*foco,y-.07+.32*foco,0),49.)
		"comporta":
			if tempo<1.88:
				plano(Vector3(-2.2,2.4,7.36),Vector3(-.16,1.58,2.65),43.)
				return
			var x = lerpf(m.position.x,0.,.14)
			plano(Vector3(x-1.42,3.72,10.26),Vector3(x,1.4,2.42),46.)
		"escada","subida":
			plano(Vector3(-3.12,3.91,7.2),Vector3(.18,1.92+passo*.32,2.26),46.)
		"ponte","escalar","relogio":
			if etapa=="ponte" and tempo>=3.36 and tempo<6.12:
				plano(Vector3(2.94,4.22,3.87),Vector3(.78,3.71,1.21),42.)
				return
			var t = 0. if etapa=="ponte" else (passo if etapa=="escalar" else 1.)
			plano(Vector3(3.88,5.91+t,10.86),Vector3(5.89,3.15+t*1.24,0),46.)
		"recuo","travessia":
			var x = clampf(m.position.x+1.54,4.1,10.61)
			plano(Vector3(x-1.34,6.71,6.36),Vector3(x,5.29,0),45.)
		"abrir":
			plano(Vector3(10.24,6.41,3.64),Vector3(11.92,5.85-1.82*smoothstep(3.22,4.61,tempo),-.45),40.)
		"galeria","entrada":
			var u = smoothstep(7.6,11.84,j.position.x)
			plano(j.position+Vector3(lerpf(-1.54,0.,u),lerpf(2.26,3.37,u),lerpf(5.43,4.46,u)),Vector3(lerpf(j.position.x+2.25,12.,u),4.,-.12-u),48.)
		"corredor":
			var x = lerpf(12.,j.position.x,.63)
			plano(Vector3(x,5.56,j.position.z+4.14),Vector3(x,3.8,j.position.z-1.87),52.)
		"duto":
			plano(Vector3(10.94,4.65,-18.04),Vector3(11.83,3.46,-21.24),52.)
		"casco","quebra":
			var z = tatu.position.z
			plano(Vector3(12.97,4.38,z+3.46),Vector3(12,3.64,z-.82),48.)
		"subsolo","fim":
			var p = j.position
			plano(Vector3(12.,GALERIA.chao(p.z+3.18)+1.62,p.z+3.18),Vector3(12.,p.y+.76,p.z-.81),54.)

func _physics_process(dt):
	if etapa=="fim": return
	tempo+=dt
	total+=dt
	v = Input.get_vector("ft_esq","ft_dir","ft_frente","ft_re")
	agir = Input.is_action_just_pressed("ft_acao")
	match luz.modo:
		"porto": mar(dt)
		"canal": nado(dt)
		"ponte": mecanismo(dt)
		"galeria": interior(dt)
	camera_atual()
