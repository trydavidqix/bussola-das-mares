extends Node3D
const SOM = preload("res://sounds/sounds.gd")
const MUS = preload("res://music/music.gd")
const F = preload("epilogue_lines.gd").TEXTO
const SENTADO = {
	&"coxaE":Vector3(.1,-.12,1),&"coxaD":Vector3(-.1,-.12,1),
	&"canelaE":Vector3(0,-1,.21),&"canelaD":Vector3(0,-1,.07),
	&"bracoE":Vector3(.12,-.9,.45),&"bracoD":Vector3(-.12,-.9,.45),
	&"antebracoE":Vector3(-.22,.25,1),&"antebracoD":Vector3(.22,.25,1)}
const RECEBER = {
	&"bracoE":Vector3(.1,-.61,.68),&"bracoD":Vector3(-.1,-.61,.68),
	&"antebracoE":Vector3(-.32,.68,.77),&"antebracoD":Vector3(.32,.68,.77)}
var bagagem = {}
var vila
var sala
var j: Jogador
var m: Companheiro
var pai: Ator
var mae: Ator
var familia = {}
var amigos = []
var tela = Legenda.new()
var guia = Label.new()
var titulo = Label.new()
var lente = Camera3D.new()
var espada = MeshInstance3D.new()
var estojo = MeshInstance3D.new()
var bussola = preload("res://world/painted/epilogue/repaired.gd").new()
var maos = PoseAlvo.new()
var fala = -1
var plano = ""
var punhos = {}
var palmas = []
var centro = Vector3.ZERO

func vestir_menino():
	var equipamento = preload("res://player/equipment/equipment.gd").new()
	j.add_child(equipamento)
	for item in [&"mochila",&"faixa"]:
		if bagagem.get(item,true): equipamento.vestir(j.corpo,item)

func montar(com_porto):
	vila = preload("res://world/painted/epilogue/island.tscn").instantiate()
	add_child(vila)
	sala = vila.sala
	j = vila.menino
	m = vila.mico
	vestir_menino()
	j.corpo.esqueleto.add_child(maos)
	add_child(tela)
	tela.add_child(guia)
	tela.preparar_metros(guia,Color("ffe598"))
	tela.add_child(titulo)
	titulo.add_theme_font_override("font",preload("res://menu/font/garamond-bold.ttf"))
	tela._texto(titulo,67,Color("fff0c1"))
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	titulo.offset_top = 92
	titulo.hide()
	add_child(lente)
	lente.environment = vila.ilha.ar_livre
	lente.near = .027
	lente.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	for id in ["avo-cozinheira","avo-pescador","mae","pai"]:
		var nome = sala.LUGARES.keys()[familia.size()]
		familia[nome] = ator(id)
	familia["Vovô"].pose.modification_processed.connect(palma_do_avo)
	pai = familia.Papai
	mae = familia["Mamãe"]
	for a in [j,pai,mae]:
		punhos[a] = {}
		a.corpo.esqueleto.skeleton_updated.connect(guardar_maos.bind(a))
	if com_porto:
		vila.preparar_volta()
		for nome in ["redeiro","mestre","aprendiz"]:
			var a = ator(nome)
			var p = vila.cidade.to_global(Vector3(-69,1.606,36.2)+Vector3(-.96,0,.285)*(amigos.size()-1))
			a.de_pe(p,p+Vector3(-.4,0,1))
			amigos.append(a)
	for obj in [estojo,espada,bussola]:
		add_child(obj)
		obj.hide()
		obj.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	espada.mesh = preload("res://combat/armas.res").get_meta("pecas")[&"espada"]
	estojo.mesh = preload("res://world/painted/epilogue/194.res")
	estojo.scale = Vector3.ONE*1.95
	bussola.scale = Vector3.ONE*.43
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func ator(id):
	var a = Ator.criar(id,Color("d69374"),.7)
	add_child(a)
	if a.corpo is Ator.Adulto: a.corpo.forcar = 1
	return a

func cais(x,z,acima=0.):
	return vila.converter("dock",Vector3(x,1.08+acima,z))

func dizer(i):
	if fala == i: return
	fala = i
	if i<0: tela.diz("","")
	else: tela.diz(F[i][0],F[i][1])

func cortar(nome):
	if plano == nome: return false
	plano = nome
	return true

func filmar(de,para,abertura=43.):
	lente.make_current()
	lente.fov = abertura
	lente.look_at_from_position(de,para)

func acenar(a,t):
	a.posar({&"bracoE":Vector3(.95,.3,.25),&"antebracoE":Vector3(sin(t*6)*.58,1,.28)})

func palma_do_avo():
	if plano!="presente_avo": return
	var avo = familia["Vovô"]
	var x: Vector3 = avo.pose.alvo.antebracoE.normalized()
	var y = Vector3.FORWARD.slide(x).normalized()
	OssosBussola.orientar(avo.corpo.esqueleto,"E",Basis(x,y,x.cross(y)))
	OssosBussola.fechar(avo.corpo.esqueleto,"E",Vector3(5,6,6),[Vector3(0,15,12),Vector3.ZERO,Vector3.ZERO])

func virar(b,d):
	b.angulo_frente = atan2(-d.x,-d.z)
	b.corpo.rotation.y = b.angulo_frente

func parar():
	# Ao subir nas costas Caju desliga as colisões. Reative-as antes de
	# trocar o estado para a pose da cena, inclusive ao abrir a carta.
	if m.estado==Companheiro.Estado.NAS_COSTAS: m._descer_das_costas()
	for b in [j,m]:
		b.velocity = Vector3.ZERO
		b.velocidade_plana = 0.
		b.set_physics_process(false)
	j._definir_estado(Jogador.Estado.PARADO)
	m._definir_estado(Companheiro.Estado.PARADO)
	guia.hide()
	tela.objetivo("")
	tela.pular.text = ""

func conves(t,reboque):
	var navio = vila.maior
	var fo = navio.transform
	navio.position.y = .07*sin(2*t)
	navio.rotation.z = .028*sin(t*1.5)
	j.position = fo*Vector3(-.52,1.07,-2.62)
	m.position = fo*Vector3(.41,1.07,-2.95)
	virar(j,-fo.basis.z)
	virar(m,-fo.basis.z)
	pai.de_pe(fo*Vector3(-.89,1.07,-1.72),j.position-fo.basis.z)
	mae.de_pe(fo*Vector3(.79,1.07,-1.89),m.position-fo.basis.z)
	vila.cabo.visible = reboque
	vila.barco.visible = reboque
	if reboque:
		vila.barco.position = fo*Vector3(0,0,11.44)
		vila.barco.rotation.y = navio.rotation.y+PI/2
		vila.cabo.position = fo*Vector3(0,1.23,5.02)
		vila.cabo.rotation = Vector3(.067,navio.rotation.y,0)
		vila.cabo.scale.z = 1.075

func chegada(t,preparo=false):
	var navio = vila.maior
	var avos = [familia["Vovó"],familia["Vovô"]]
	for i in 2:
		var p = cais(-10.52+i*1.06,17.08)
		avos[i].de_pe(p,cais(-10,22))
		acenar(avos[i],t+i)
	if t<3.:
		cortar("familia")
		vila.cidade.hide()
		navio.position = Vector3(306,0,-80-t*2.7)
		conves(t,false)
		if t>1.5: acenar(mae,t)
		filmar(navio.position+Vector3(-2.87,2.88,-8.6+t*.36),navio.position+Vector3(0,1.82,-2.2),36)
	elif t<8.5:
		if cortar("porto"):
			vila.cidade.show()
			if not preparo: SOM.tocar("gaivota")
			vila.barco.show()
			vila.barco.position = vila.cidade.to_global(Vector3(-71.4,.04,32.9))
			vila.barco.rotation.y = .289
			vila.barco.reset_physics_interpolation()
		var p = amigos[1].position
		for i in 3: acenar(amigos[i],t+i)
		if not preparo: dizer(0 if t<6.1 else 1)
		var lado = 1 if t<6.1 else -1
		filmar(p+Vector3(lado*.8,1.64,4.63-.15*(t-3.)),p+Vector3(lado*.66,.92,0),37)
	elif t<11.85:
		if cortar("reboque"):
			dizer(-1)
			SOM.tocar("cordame")
			for a in amigos: a.hide()
			vila.cidade.hide()
		navio.rotation.y = 2.4
		navio.position = cais(-12,63.-(t-8.5)*3.,-1.02)
		conves(t,true)
		var tr = navio.transform
		filmar(tr*Vector3(20,8.6,15.-t*.74),tr*Vector3(0,3.54,4.7),43)
	elif t<17.8:
		if cortar("avos"):
			vila.descansar()
			SOM.lugar("mar_praia")
			SOM.tocar("atracar")
			vila.maior.show()
			vila.maior.rotation.y = 2.4
			vila.maior.position = cais(-13.35,17.8,-1.02)
			vila.maior.reset_physics_interpolation()
		var primeiro = t<14.87
		dizer(2 if primeiro else 3)
		filmar(cais(-10.13 if primeiro else -9.1,21.6-(t-11.85)*.31,1.61),cais(-10.28 if primeiro else -9.66,17.08,.94),38)
	else:
		if cortar("troco"):
			SOM.tocar("desembarcar")
			vila.descansar()
			j.position = cais(-10.32,18.55)
			m.position = cais(-9.46,18.56)
			virar(j,m.position-j.position)
			virar(m,j.position-m.position)
			mae.de_pe(cais(-10.17,15.7),j.position)
			pai.de_pe(cais(-9.52,15.7),j.position)
			mae.pose.peso = 0.
		for i in 2:
			avos[i].de_pe(cais(-11.12+i*2.15,16.9),cais(-10,22))
			avos[i].pose.peso = 0.
		dizer(4)
		filmar(cais(-10,20.98,.96),cais(-9.97,18.56,.67),43)

func vestir_sala():
	for nome in familia:
		var a = familia[nome]
		var p = sala.to_global(sala.LUGARES[nome])
		a.show()
		a.pose.peso = 0.
		a.corpo.position = Vector3.ZERO
		a.de_pe(p,sala.to_global(Vector3(0,0,1.94)))

func lembrar(t):
	if t<5.9 or t>=12.45:
		if cortar("pergunta" if t<5.9 else "risada"):
			sala.lembrar(false)
			vestir_sala()
			j.show()
			m.show()
			virar(j,mae.position-j.position)
			for a in [pai,mae]:
				a.de_pe(a.position,j.position)
		dizer(5 if t<2.8 else (6 if t<5.9 else 8))
		var u = smoothstep(0.,5.8,t)
		# Do lado do pai, abrir a linha de visão entre os dois adultos.
		if sala.to_local(j.position).z<.35:
			sala.lente.olhar(Vector3(-.5+u*.24,1.61,3.3),Vector3(3.12,1.02,.32),33.-u*2.)
		else:
			sala.lente.olhar(Vector3(1.23+u*.36,1.61,3.91),Vector3(2.94,1.02,.71),37.-u*3.)
		mae.posar({&"bracoD":Vector3(-.2,-1,.29),&"antebracoD":Vector3(.46,.51,1)})
		mae.pose.cabeca = Vector3(.03*sin(5*t),.1*sin(3*t),.06)
		return
	if plano!="aposta" and cortar("baile"):
		dizer(-1)
		sala.lembrar(true)
		SOM.tocar("passagem")
		j.hide()
		m.hide()
		for a in familia.values(): a.hide()
		for i in 2:
			var a = [pai,mae][i]
			a.show()
			a.de_pe(sala.to_global(Vector3(-.61+i*1.22,0,-.864)),sala.to_global(Vector3(0,0,.4)))
			a.posar(SENTADO.duplicate())
			a.assenta()
		palmas.clear()
		for copa in sala.copos: palmas.append(copa.position)
	var u = t-5.9
	sala.lente.olhar(Vector3(-.55+u*.14,1.53,2.82-u*.08),Vector3(0,1.03,-.57),34.)
	for i in 6:
		var k = u-[.25,1.47,2.83,.16,1.04,2.17][i]
		var h = smoothstep(0.,.31,k)*(1.-smoothstep(.48,.82,k))
		var a = pai if i<3 else mae
		var lado = 1. if i<3 else -1.
		var copa = sala.copos[i]
		var mao_ativa = "E" if i<3 else "D"
		var pos = sala.to_local(mao(a,mao_ativa))
		copa.position = palmas[i].lerp(pos-Vector3.UP*.054+Vector3.BACK*.048,h)
		copa.rotation.x = -h*.43
		if k>0 and k<.82:
			a.pose.alvo["antebraco"+mao_ativa] = Vector3(-.22*lado,.25+.92*h,1.-h*.72)
	if u>3.74:
		if cortar("aposta"): SOM.tocar("prato")
		dizer(7)
		for s in [-1,1]:
			var lado = "E" if s==1 else "D"
			pai.pose.alvo["braco"+lado] = Vector3(s,.23,.1)
			pai.pose.alvo["antebraco"+lado] = Vector3(.39*s,.89,.34)
			pai.pose.alvo["mao"+lado] = Vector3(.35*s,.68,.57)
		pai.pose.cabeca = Vector3(-.12+.05*sin(11*t),.11,.04)

# Os modificadores de pose são aplicados depois da física e o esqueleto
# volta ao repouso ao terminar a atualização. Amostrar a pose desenhada.
func guardar_maos(a):
	# A pose pode terminar no mesmo quadro em que Continuar removeu a cena.
	if not is_inside_tree() or not is_instance_valid(a) or not a.is_inside_tree(): return
	var esq = a.corpo.esqueleto
	if not esq.is_inside_tree(): return
	for lado in ["E","D"]:
		punhos[a][lado] = esq.to_global(esq.get_bone_global_pose(OssosBussola.id(esq,"mao"+lado)).origin)

func mao(a,lado):
	return punhos[a].get(lado,a.position+Vector3.UP)

func preparar_entrega():
	pai.show()
	pai.de_pe(cais(-9.55,18.31),cais(-10.58,18.36))
	pai.pose.cabeca = Vector3(.36,0,0)
	pai.posar({&"bracoD":Vector3(-.18,-.72,.71),&"antebracoD":Vector3(.1,-.36,1)})
	var avo = familia["Vovô"]
	avo.show()
	avo.de_pe(cais(-10.5,9.96),j.position)
	virar(j,pai.position-j.position)
	maos.alvo = RECEBER
	maos.cabeca = Vector3(-.18,0,0)
	maos.peso = 1.
	espada.show()
	centro = (pai.position+j.position)*.5

func entrega(t):
	var tr = vila.lotes.dock.basis
	if t<3.15:
		cortar("espada")
		dizer(9)
		var k = smoothstep(1.9,2.37,t)
		var ponto = (mao(j,"E")+mao(j,"D"))*.5
		espada.position = ponto.lerp(mao(pai,"D"),k)+tr*Vector3(.048-.1*k,.081,.087)
		espada.basis = tr*Basis(Vector3.BACK,.52)*Basis(Vector3.RIGHT,2.45+k*.42)
		filmar(centro+tr*Vector3(.31,1.42,2.82-t*.17),centro+Vector3.UP*1.03,39)
	elif t<6.12:
		if cortar("presente"):
			espada.hide()
			estojo.show()
			pai.posar({&"bracoE":Vector3(.08,-.87,.4),&"antebracoE":Vector3(-.27,-.28,1)})
			SOM.tocar("guardar_arma")
		dizer(10)
		var k = smoothstep(4.91,5.36,t)
		estojo.position = mao(pai,"E").lerp((mao(j,"E")+mao(j,"D"))*.5,k)+tr*Vector3(-.067+.12*k,.018,0)
		estojo.rotation.y = 2.4
		filmar(centro+tr*Vector3(-.41,1.45,2.22),centro+Vector3.UP*1.16,39)
	elif t<9.36:
		if cortar("agulha"):
			estojo.hide()
			bussola.show()
			maos.alvo = RECEBER.duplicate()
			maos.alvo.antebracoE = Vector3(-.17,.16,1.)
			maos.alvo.antebracoD = Vector3(.17,.16,1.)
			maos.alvo.maoE = Vector3(-.59,.18,1.)
			maos.alvo.maoD = Vector3(.59,.18,1.)
			pai.solta()
			SOM.tocar("bussola")
		dizer(11)
		var p = (mao(j,"E")+mao(j,"D"))*.5+tr*Vector3(.069,.045,0)
		bussola.position = p
		bussola.rotation.y = 2.4
		bussola.girar((t-6.12)/3.2)
		filmar(p+tr*Vector3(.064,.46,.115),p+Vector3.UP*.036,36.)
	elif t<11.28:
		cortar("barco")
		dizer(12)
		maos.peso = 0.
		bussola.hide()
		filmar(cais(-10.56,21.13,1.62),cais(-8.75,17.7,.68),50)
	elif t<14.28:
		cortar("presente_avo")
		dizer(13)
		acenar(familia["Vovô"],t)
		filmar(cais(-9.1,14.4,1.32),cais(-10.47,9.96,1.02),32)
	else:
		if cortar("ombro"):
			SOM.tocar("mico_subiu")
			virar(j,tr.z)
			pai.de_pe(pai.position,pai.position+tr.z)
			virar(m,tr.z)
			m._definir_estado(Companheiro.Estado.PULANDO)
		var h = smoothstep(14.28,15.12,t)
		m.position = cais(-10.89,17.64).lerp(j.position+tr*Vector3(-.165,.86,-.087),h)+Vector3.UP*.38*sin(h*PI)
		if h>=1.: m._definir_estado(Companheiro.Estado.SENTADO)
		dizer(14 if t<16.8 else 15)
		poente(t-14.28)

func poente(t):
	var olho = cais(-10.09,15.62-.39*t,1.32+.127*t)
	filmar(olho,olho+Vector3(.795,.018-.012*t,-.595),48.)
