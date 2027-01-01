extends Node3D
signal recado_enviado(bagagem:Dictionary)
const SOM = preload("res://sounds/sounds.gd")
const MUS = preload("res://music/music.gd")
const F = preload("cliffs_lines.gd").TEXTO
const SAVE = "user://falesias.cfg"
const INICIO = {
	"mar":[-224,31.4],"cais":[-147,28],"cabana":[-104,93.6],
	"rede":[-152, -91.8],"voo":[-151,-91.8],"corda":[35,-43],
	"patio":[35,-22],"vigia":[11,-11.7],"fuga":[12,-11.8],
	"volta":[16,-4],"recado":[-104,93.6]}
const TRILHA = {
	"cais":[[-144,29],[-126,36],[-117,48],[-113,65],[-107,81],[-104,89],[-104,93.6]],
	"trilha":[[-104,89],[-82,91],[-61,88],[-48,74],[-45,46],[-51,12],[-59,-16],[-62,-44],[-55,-78],[-82,-90],[-113,-93],[-143,-92],[-152,-92]],
	"patio":[[35,-16],[35,-4],[17,-4],[11,-4],[11,-11.7]],
	"saida":[[11,-4],[16,-4]],
	"retorno":[[-104,89],[-104,93.6]]}
var ilha
var j:Jogador
var m:Companheiro
var tela = Legenda.new()
var guia = Label.new()
var livro = preload("cliffs_book.gd").new()
var lente = Camera3D.new()
var barco = preload("res://world/village/grandpa_boat.tscn").instantiate()
var ave = preload("res://combat/beasts/gaviao.scn").instantiate()
var tatu = preload("res://characters/dreams/s-tatu.glb").instantiate()
var oficial = preload("res://combat/lookout/officer.gd").new()
var mara
var guardas = []
var emblema = MeshInstance3D.new()
var maos = PoseAlvo.new()
var portinha
var pedra
var rede
var faixa
var telha
var luz = OmniLight3D.new()
var bagagem = {}
var etapa = ""
var trecho = ""
var alvo = Vector3.ZERO
var rota = 0
var tempo = 0.
var relogio = 0.
var congelado = 0.
var pad = Legenda.controle
var ocupado = false
var fala = -1
var anel = 1
var parado_anel = 0.
var usou_relogio = false
var vento = Vector3.LEFT
var passos = [[-113,-93],[-82,-90],[-55,-78],[-48,-109],[-48,-131],[-46,-147],[-35,-158],[-13,-164],[53,-160],[83,-162],[102,-147],[108,-117],[102,-84],[88,-61],[70,-50],[35,-44],[35,-29]]
var recuos = 0
var grade = CollisionShape3D.new()
var escada
var guia_voo = []

static func continuar(arvore:SceneTree):
	var cfg = ConfigFile.new()
	if cfg.load(SAVE)!=OK: return null
	var e = cfg.get_value("jogo","ponto",{})
	if e.get("trecho") in INICIO: return abrir(e.bagagem,arvore,e.trecho)
	return null

static func abrir(mochila:Dictionary,arvore:SceneTree,onde="mar"):
	var mapa = load("res://world/painted/cliffs/island.tscn").instantiate()
	var cap = new()
	cap.bagagem = mochila.duplicate(true)
	mapa.set_meta("capitulo10",true)
	if arvore.current_scene:
		var velho = arvore.current_scene
		arvore.root.remove_child(velho)
		velho.queue_free()
	arvore.root.add_child(mapa)
	arvore.current_scene = mapa
	mapa.add_child(cap)
	cap.montar(mapa,onde if onde in INICIO else "mar")
	return cap

func salvar(nome):
	trecho = nome
	var e = {"trecho":nome,"bagagem":bagagem.duplicate(true)}
	if get_tree().has_meta("campanha"):
		get_tree().get_meta("campanha").call({"falesias":e})
		return
	var cfg = ConfigFile.new()
	cfg.set_value("jogo","ponto",e)
	if cfg.save(SAVE+".novo")!=OK or DirAccess.rename_absolute(ProjectSettings.globalize_path(SAVE+".novo"),ProjectSettings.globalize_path(SAVE))!=OK:
		push_warning("Falha ao salvar Falésias")

func solo(x,z):
	return Vector3(x,ilha.altura(x,z),z)

func ator(id,x,z,olhar):
	var a = Ator.criar(id,Color("d69374"),.7)
	add_child(a)
	a.de_pe(solo(x,z),olhar)
	return a

func caixa(p,tam,cor):
	var n = MeshInstance3D.new()
	n.mesh = BoxMesh.new()
	n.mesh.size = tam
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(cor)
	n.material_override = mat
	add_child(n)
	n.position = p
	return n

func pintar_ave(n):
	var pele = n.find_children("*","MeshInstance3D",true,false)[0]
	var mat = ShaderMaterial.new()
	mat.shader = preload("res://characters/painting.gdshader")
	mat.set_shader_parameter("mapa",pele.mesh.get_meta("cor"))
	pele.material_override = mat
	pele.extra_cull_margin = .8

func anim(n,clipe):
	var player = n.find_children("*","AnimationPlayer",true,false)[0]
	player.play(clipe,.16)

func montar(mapa,onde):
	ilha = mapa
	j = ilha.menino
	m = ilha.mico
	ilha.camera.atraso_alinhar = 600.
	ilha.camera._guinada = -PI*.79
	ilha.camera.distancia_base = 3.6
	var e = preload("res://player/equipment/equipment.gd").new()
	j.add_child(e)
	for item in [&"mochila",&"faixa"]: e.vestir(j.corpo,item)
	for a in [["fal_troca",KEY_Q,JOY_BUTTON_LEFT_SHOULDER],["fal_tempo",KEY_L,JOY_BUTTON_Y]]:
		Dupla._criar_acao(a[0],.2,[Dupla._tecla(a[1]),Dupla._botao_controle(a[2])])
	add_child(tela)
	tela.add_child(guia)
	tela.preparar_metros(guia,Color("ffdf80"))
	add_child(livro)
	livro.layer = 30
	livro.fechou.connect(_leu)
	add_child(lente)
	lente.environment = ilha.ar_livre
	lente.near = .04
	lente.fov = 52
	lente.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for n in [barco,ave,tatu,luz,emblema]: add_child(n)
	barco.position = Vector3(-162,0,31.4)
	mara = ator("feirante",-102.6,94.72,Vector3(-104,8,94))
	mara.position.y = 8.24
	ator("soldado",-49.6,-131,Vector3(-48,35,-125))
	ator("soldado",9.49, -14.6,Vector3(11,76,-14))
	for i in 2:
		var a = ator("soldado",26+i*7,-6,Vector3(26,76,-9))
		a.toca(&"andar")
		guardas.append(a)
	oficial.vestir("res://combat/lookout/oficial")
	add_child(oficial)
	oficial.position = solo(12.04,-14.42)
	oficial.rotation.y = PI/2
	oficial.tocar(&"parado")
	telha = caixa(Vector3(11.94,80.16,-12.86),Vector3(.58,.1,.61),"42768a")
	portinha = StaticBody3D.new()
	grade.shape = BoxShape3D.new()
	grade.shape.size = Vector3(.26,2.64,4)
	grade.position.y = 1.32
	portinha.add_child(grade)
	add_child(portinha)
	portinha.position = Vector3(14.2,76,-4)
	for i in 9:
		var r = caixa(portinha.position+Vector3(0,1.3,(i-4)*.43),Vector3(.17,2.6,.15),"554434")
		r.reparent(portinha)
	for y in [.34,2.46]:
		caixa(portinha.position+Vector3(0,y,0),Vector3(.2,.19,4),"ab7639").reparent(portinha)
	portinha.position.y = 79
	for z in [-6.15,-1.85]:
		caixa(Vector3(14.2,78.88,z),Vector3(.32,5.78,.32),"674633")
	caixa(Vector3(14.2,81.76,-4),Vector3(.45,.32,4.7),"98642c")
	emblema.mesh = load("res://world/painted/cliffs/126.res")

	j.corpo.esqueleto.add_child(maos)
	maos.alvo = {&"bracoE": Vector3(.1,-.61,.68), &"bracoD": Vector3(-.1,-.61,.68), &"antebracoE": Vector3(-.32,.68,.77), &"antebracoD": Vector3(.32,.68,.77)}
	maos.cabeca = Vector3(.24,0,0)
	var b = emblema.get_aabb()
	emblema.scale = Vector3.ONE*.53/b.size[b.size.max_axis_index()]
	emblema.position = solo(15.6,-4)+Vector3.UP*.61-b.get_center()*emblema.scale
	luz.light_color = Color("ffcd52")
	luz.omni_range = 2.
	luz.light_energy = 2.
	luz.hide()
	emblema.hide()
	tatu.hide()
	ave.position = Vector3(-150.6,36,-93.14)
	pintar_ave(ave)
	ave.rotation.y = -.84
	anim(ave,"parado")
	faixa = MeshInstance3D.new()
	faixa.mesh = TorusMesh.new()
	faixa.mesh.inner_radius = .09
	faixa.mesh.outer_radius = .178
	faixa.material_override = StandardMaterial3D.new()
	faixa.material_override.albedo_color = Color("0085fc")
	ave.add_child(faixa)
	faixa.position = Vector3(0,.344,.148)
	faixa.rotation.x = PI*.45
	faixa.hide()
	escada = ilha.montagem.get_node("Corda")
	separar_rede()
	var idx = INICIO.keys().find(onde)
	var xy = INICIO[onde]
	j.position = solo(xy[0],xy[1])+Vector3.UP*.09
	m.position = j.position+Vector3(.6,.12,0)
	if onde in ["cabana","recado"]:
		j.position.y = 8.24
		m.position = Vector3(-105,8.24,93.25)
	elif onde in ["rede","voo"]:
		j.position.y = 36.
		m.position = solo(-149.3,-92.45)
	ilha.camera.teletransportar()
	if idx>=3: ilha.hora(.4)
	if idx>=3: bagagem.selo_sol = true
	if idx>=4:
		bagagem.gaviao = true
		retirar_pedra()
		rede.hide()
		ave.hide()
	if idx>=9: bagagem.prova_sol = true
	if idx>=8: oficial.hide()
	if idx==8: m.position = Vector3(11.94,80.2,-13)
	if idx>=8: telha.hide()
	if idx==5: m.position = solo(34,-29)
	escada.visible = idx>=6
	ilha.aneis.visible = idx==4
	SOM.lugar("mar_praia")
	MUS.tocar("06-Uma-Pitada-de-Sol_loop")
	mudar(onde)
	if idx==0:
		barco.position.x = -224
		parar()
		navegar(0.)
	if idx==5: m.set_physics_process(false)
	if idx==4:
		parar()
		plano(Vector3(-150,38.2,-88),Vector3(-151,36.8,-93.3))
	if idx==8: fuga()
	if idx==9: portinha.hide()

func retirar_pedra():
	pedra.hide()
	ilha.montagem.apoio_pedra.set_deferred("disabled",true)

func separar_rede():
	# A rede e a pedra são parte da mesma superfície do ninho.
	var original = ilha.montagem.get_node("Gaviao").get_child(0)
	var dados = MeshDataTool.new()
	dados.create_from_surface(original.mesh,0)
	var partes = [SurfaceTool.new(),SurfaceTool.new(),SurfaceTool.new()]
	for st in partes: st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in dados.get_face_count():
		# Ordem da montagem em Gaviao.res. Os 38 fios têm quatro segmentos
		# de 16 faces, depois vêm dois cabos de 28 e a pedra de 70.
		var restantes = dados.get_face_count()-i
		var grupo = 2 if restantes<=ilha.montagem.FACES_PEDRA else (1 if restantes<=ilha.montagem.FACES_PEDRA+ilha.montagem.FACES_REDE else 0)
		for k in 3:
			var v = dados.get_face_vertex(i,k)
			partes[grupo].set_normal(dados.get_vertex_normal(v))
			partes[grupo].set_color(dados.get_vertex_color(v))
			partes[grupo].add_vertex(dados.get_vertex(v))
	rede = original.duplicate()
	pedra = original.duplicate()
	original.get_parent().add_child(rede)
	original.get_parent().add_child(pedra)
	for i in 3: [original,rede,pedra][i].mesh = partes[i].commit()

func mudar(nome):
	etapa = nome
	tempo = 0.
	rota = 0
	guia.hide()
	if nome in INICIO: salvar(nome)
	if nome=="volta": portinha.hide()
	if nome in ["cais","trilha","vigia","retorno","patio","corda","fuga","tranca"]:
		ilha.camera._inclinacao = -.28
		ilha.camera._guinada = {"cais":-PI*.5,"trilha":0.,"vigia":0.,"retorno":PI,"patio":PI,"corda":PI,"fuga":PI,"tranca":0.}[nome]
	if nome=="trilha": ilha.hora(.4)
	if nome=="corda": ilha.aneis.hide()
	if nome in ["patio","vigia","fuga","volta"]:
		ilha.hora(.85)
		MUS.tocar("12-Pela-Janela_loop")
	if nome=="recado":
		ilha.hora(1.)
		MUS.tocar("10-Depois-do-Sol_loop")

func parar():
	j.set_physics_process(false)
	m.set_physics_process(false)
	j.velocity = Vector3.ZERO
	m.velocity = Vector3.ZERO
	j._definir_estado(Jogador.Estado.PARADO)
	m._definir_estado(Companheiro.Estado.PARADO)

func andar():
	j.set_physics_process(true)
	m.set_physics_process(true)
	ilha.camera.camera.make_current()

func plano(de,para):
	lente.make_current()
	lente.look_at_from_position(de,para)

func dizer(i):
	fala = i
	if i<0: tela.diz("","")
	else:
		var partes = F[i].split("|")
		tela.diz(partes[0],partes[1])

func dialogo(de,ate,duracao):
	guia.hide()
	tela.objetivo("")
	for i in range(de,ate+1):
		dizer(i)
		await get_tree().create_timer(duracao/(ate-de+1),false,true).timeout
	dizer(-1)

func _input(e):
	pad = Legenda.dispositivo(e, .3)
	if etapa in ["patio","fuga"] and not ocupado: tela.pausar_relogio(e)

func cabana(inicio):
	ocupado = true
	parar()
	j.corpo.rotation.y = j.position.direction_to(mara.position).signed_angle_to(Vector3.FORWARD,Vector3.DOWN)
	plano(Vector3(-106.85,9.95,96.4),Vector3(-103.6,9.05,94.6))
	if inicio==0:
		await dialogo(0,5,16.)
		mudar("livro")
	elif inicio==6:
		await dialogo(6,12,16.)
		andar()
		mudar("trilha")
	else:
		# Caju contorna o menino para os dois ouvirem Mara lado a lado.
		m.corpo.rotation.y = -2.52
		m._definir_estado(Companheiro.Estado.ANDANDO)
		await create_tween().tween_property(m,"position",Vector3(-103.25,8.24,94.25),.8).finished
		m._definir_estado(Companheiro.Estado.PARADO)
		await dialogo(25,27,8.)
		plano(Vector3(-147,5,35),Vector3(-164,1,31))
		create_tween().tween_property(barco,"position:x",-190.,6.)
		await dialogo(28,28,3.)
		bagagem.recado_mae = true
		mudar("fim")
		tela.objetivo("Recado enviado  ·  Fim do capítulo 10")
		recado_enviado.emit(bagagem)
	ocupado = false

func _leu(certo):
	if certo:
		bagagem.selo_sol = true
		cabana(6)

func navegar(dt):
	barco.position.x = minf(-162,barco.position.x+dt*9*Input.get_action_strength("mover_frente"))
	j.position = barco.position+Vector3(-.69,.5,.18)
	m.position = barco.position+Vector3(-1.41,.63,0)
	j.corpo.rotation.y = -PI/2
	plano(barco.position+Vector3(-6,3.8,5),barco.position+Vector3(2,1,0))
	tela.objetivo("Navegue para leste  ·  W / ↑" if barco.position.x < -162 else ("X   Parar na enseada" if pad else "E   Parar na enseada"))
	if barco.position.x>=-162 and Input.is_action_just_pressed("agir"):
		ocupado = true
		var t = create_tween().set_parallel()
		for n in [j,m]:
			t.tween_property(n,"position",Vector3(-161 if n==j else -162,1.67,28.6),.86).set_trans(Tween.TRANS_SINE)
		await t.finished
		andar()
		mudar("cais")
		ocupado = false

# Abaixo da trilha oeste, contorne as rochas pelo canal e saia ao lado do píer.
func _volta_ao_cais(p: Vector3):
	if p.z < 14 or (p.x < -174 and p.z < 21.5):
		if p.z < -78 and p.x > -186: return Vector3(-189,0,-94)
		for ponto in [Vector3(-189,0,-60),Vector3(-184,0,-24),Vector3(-184,0,-9),Vector3(-179,0,4)]:
			if p.z < ponto.z-2.5: return ponto
		return Vector3(-178,0,24)
	if p.x < -151:
		if p.y >= 1.5: return solo(-144,29)
		if p.z > 26 and p.y < 1.: return solo(-156,23)
		return solo(-145,24)
	for xy in TRILHA.cais:
		if p.z < xy[1]-2.5: return solo(xy[0],xy[1])
	return solo(-104,89)

func caminho():
	if etapa=="trilha" and j.position.x < -106 and j.position.y < 8.:
		rota = 0
		alvo = _volta_ao_cais(j.position)
		return false
	var pontos = TRILHA[etapa]
	if j.position.distance_to(solo(pontos[-1][0],pontos[-1][1]))<1.17:
		rota = pontos.size()-1
	while rota<pontos.size():
		var xy = pontos[rota]
		alvo = solo(xy[0],xy[1])
		if rota==pontos.size()-1: break
		if j.position.distance_to(alvo)>1.65:
			var proximo = pontos[rota+1]
			var fim = solo(proximo[0],proximo[1])
			if j.position.distance_to(fim)>alvo.distance_to(fim)-.5: break
		rota+=1
	return rota==pontos.size()-1 and j.position.distance_to(alvo)<1.17

func orientar(texto):
	if pad: texto = texto.replace("E   ","X   ").replace("Q   ","LB   ").replace("L   ",Entradas.rotulo("Y")+"   ")
	tela.objetivo(texto)
	var cam = get_viewport().get_camera_3d()
	var pos = cam.unproject_position(alvo+Vector3.UP*1.35)
	var centro = get_viewport().get_visible_rect().size*.5
	var d = pos-centro
	if cam.is_position_behind(alvo): d = -d.normalized()*3000.
	guia.position = centro+d/maxf(1.,maxf(absf(d.x)/(centro.x-95),absf(d.y)/(centro.y-130)))-Vector2(36,16)
	if etapa=="patio" and not cam.is_position_behind(alvo):
		var topo = cam.unproject_position(j.position+Vector3.UP*1.35)
		if absf(guia.position.x+36-topo.x)<84:
			guia.position.y = minf(guia.position.y,topo.y-42)
	guia.text = "%d m" % ceili(j.position.distance_to(alvo))
	guia.visible = j.position.distance_to(alvo)>2.3 and etapa not in ["planar","livro"]

func resgate():
	ocupado = true
	parar()
	var t = create_tween().set_parallel()
	t.tween_property(j,"position",solo(-152,-91.95),.45)
	t.tween_property(m,"position",solo(-149.3,-92.45),.45)
	j.corpo.rotation.y = -1.02
	plano(Vector3(-150.1,38.3,-88.4),Vector3(-151,36.8,-93.3))
	await t.finished
	SOM.tocar("gaivota")
	await dialogo(13,14,5.)
	mudar("pedra")
	ocupado = false

func quebrar():
	ocupado = true
	tatu.position = j.position
	tatu.rotation.y = 0
	tatu.show()
	j.hide()
	anim(tatu,"rolar")
	await create_tween().tween_property(tatu,"position",Vector3(-152.63,36,-93),.55).finished
	retirar_pedra()
	SOM.tocar("chave")
	await create_tween().tween_property(tatu,"position",j.position,.45).finished
	tatu.hide()
	j.show()
	mudar("no")
	ocupado = false

func subir_mico(destino,duracao):
	m._definir_estado(Companheiro.Estado.PULANDO)
	var inicio = m.position
	var t = create_tween()
	t.tween_method(func(u): m.position = inicio.lerp(destino,u)+Vector3.UP*sin(PI*u)*.64,0.,1.,duracao)
	await t.finished
	m._definir_estado(Companheiro.Estado.PARADO)

func libertar():
	ocupado = true
	await subir_mico(Vector3(-149.8,38.03,-93.45),1.2)
	await create_tween().tween_property(rede,"scale:y",.04,.45).finished
	rede.hide()
	anim(ave,"voar")
	var ponto = j.position+Vector3(.62,.44,-.21)
	ave.look_at(ave.position+(ponto-j.position))
	ave.rotation.x = 0
	await create_tween().tween_property(ave,"position",ponto,1.7).finished
	anim(ave,"mirar")
	plano(j.position+Vector3(.16,1.52,3.54),j.position+Vector3(.89,1.05,0))
	luz.position = ponto+Vector3.UP*.8
	luz.show()
	bagagem.gaviao = true
	await dialogo(15,15,3.)
	luz.hide()
	anim(ave,"voar")
	await create_tween().tween_property(ave,"position",ponto+Vector3(-6,6,-3),1.4).finished
	ave.hide()
	plano(Vector3(-150,38.2,-88),Vector3(-151,36.8,-93.3))
	await subir_mico(solo(-149,-92),.9)
	ilha.aneis.show()
	mudar("voo")
	ocupado = false

func voar(volta):
	parar()
	if volta:
		portinha.hide()
	else: m._definir_estado(Companheiro.Estado.CORRENDO)
	ave.position = j.position
	j.hide()
	ave.show()
	faixa.show()
	anim(ave,"planar" if volta else "voar")
	vento = Vector3(-1,0,.7).normalized()
	mudar("planar" if volta else "aneis")
	if not volta:
		dizer(16)
		for i in 3:
			var a = preload("res://combat/beasts/gaivota.scn").instantiate()
			add_child(a)
			pintar_ave(a)
			guia_voo.append(a)
			var anims = a.find_children("*","AnimationPlayer",true,false)
			if anims and anims[0].has_animation("voar"): anims[0].play("voar")

func voo(dt):
	var volta = etapa=="planar"
	if tempo>3 and fala==16: dizer(-1)
	var fim = volta or anel>10
	alvo = solo(-104,87) if volta else ilha.marcas["plato" if fim else "anel-"+str(anel)].position
	var v = Input.get_vector("mover_esquerda","mover_direita","mover_frente","mover_tras")
	var delta = alvo-j.position
	delta.y = 0
	var rumo = delta.normalized()
	var dist = delta.length()
	var lateral = rumo.cross(Vector3.UP)
	var dir = (rumo*(-v.y)+lateral*v.x).normalized()
	vento = vento.lerp(rumo,dt*4).normalized()
	var p = j.position + dir*dt*minf(32.,dist*3.+4.)*v.length()
	p.x = clampf(p.x,-244,244)
	p.z = clampf(p.z,-244,244)
	var alto = alvo.y if not fim else alvo.y+minf(65.,dist*(.55 if volta else .28))
	p.y = move_toward(p.y,maxf(alto,ilha.altura(p.x,p.z)+minf(5.,dist)),dt*22)
	j.position = p
	ave.position = p
	ave.look_at(p-vento)
	ave.rotation.z = -.45*v.x
	for i in guia_voo.size():
		var a = guia_voo[i]
		a.position = p+vento*(9+i*2)+vento.cross(Vector3.UP)*(i-1)*3+Vector3.UP*(1.4+sin(tempo*2+i))
		a.look_at(a.position-vento)
	if volta:
		m.position = p+Vector3.UP*.42
		m.corpo.rotation.y = ave.rotation.y+PI
	plano(p-vento*5+Vector3.UP*2.35,p+vento*4-Vector3.UP*(1.9 if fim else .4))
	var dica = "Plane até a cabana de Dona Mara" if volta else ("Pouse no alto" if fim else "Siga o vento  ·  Anel %d de 10" % anel)
	if not volta and anel==1 and parado_anel>=0.:
		if v.is_zero_approx(): parado_anel += dt
		else: parado_anel = -1. if parado_anel>=5. else 0.
		if parado_anel>=5. and parado_anel<10.:
			dica = "Empurre o analógico esquerdo para cima" if pad else "Segure W para voar até o anel"
	orientar(dica)
	if not fim and dist<4.8 and absf(alvo.y-p.y)<4.:
		anel+=1
		SOM.tocar("asas")
	if fim and dist<.25 and absf(alvo.y-p.y)<.31:
		for a in guia_voo: a.queue_free()
		guia_voo.clear()
		ave.hide()
		j.show()
		andar()
		if not volta:
			m.set_physics_process(false)
			mudar("corda")
		else: mudar("retorno")

func corda():
	ocupado = true
	parar()
	escada.show()
	plano(Vector3(38.5,70.2,-32.8),Vector3(35,69.16,-28.3))
	await dialogo(17,17,3.)
	plano(Vector3(39.6,72,-37),Vector3(35,72,-27))
	await subir_mico(Vector3(34.85,68.12,-28.25),.8)
	j.set_physics_process(true)
	if ilha.usar_corda():
		await get_tree().create_timer(1.42,false,true).timeout
		await subir_mico(Vector3(35.4,76.4,-27.8),3.12)
		await subir_mico(solo(36,-23),.85)
		while not j._trajeto.is_empty(): await get_tree().physics_frame
		andar()
		mudar("patio")
	else:
		j.set_physics_process(true)
		ilha.camera.camera.make_current()
	ocupado = false

func recuar(queda=false):
	ocupado = true
	parar()
	recuos += 1
	guia.hide()
	if queda:
		tela.objetivo("")
		# Depois de pegar a peça, retomar do lado da tranca. Caju ainda pode estar no telhado.
		var ponto = INICIO["volta" if etapa in ["tranca","saida"] else trecho]
		await tela.escurece(1.,.22).finished
		j.position = solo(ponto[0],ponto[1])+Vector3.UP*.09
		j.reset_physics_interpolation()
		if etapa not in ["fuga","tranca"]:
			m.position = j.position+Vector3(.6,.12,0)
			m.reset_physics_interpolation()
		await tela.escurece(0.,.26).finished
	else:
		tela.objetivo("Eles viram você!  ·  Use o relógio antes de cruzar")
		var t = create_tween().set_parallel()
		for n in [j,m]:
			t.tween_property(n,"position",solo(35 if n==j else 36,-16),1.2)
		await t.finished
	andar()
	if etapa in ["fuga","tranca"]: m.set_physics_process(false)
	rota = 0
	ocupado = false

func espiar():
	ocupado = true
	parar()
	plano(Vector3(10.4,79,-7),Vector3(11,78.4,-14))
	await subir_mico(Vector3(12.54,78.12,-12.86),.85)
	await subir_mico(Vector3(11.94,80.24,-12.86),1.)
	plano(Vector3(10.83,79.39,-12.68),Vector3(10.83,77.42,-14.55))
	await dialogo(18,21,17.)
	plano(Vector3(10.7,79.6,-4.3),Vector3(11.05,77.97,-13.8))
	telha.rotation.z = .5
	create_tween().tween_property(telha,"position",solo(13.2,-12.3),.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	SOM.tocar("chave")
	oficial.rotation.y = PI
	await dialogo(22,22,3.)
	oficial.tocar(&"andar",2.)
	plano(Vector3(8,79,-9),Vector3(14,77,-5))
	var t = create_tween()
	t.tween_property(oficial,"position",solo(12.04,-4),2.)
	t.tween_property(oficial,"rotation:y",-PI/2,.12)
	t.tween_property(oficial,"position",solo(16,-4),.84)
	await t.finished
	create_tween().tween_property(oficial,"position",solo(58,-6),6.).finished.connect(oficial.hide)
	mudar("fuga")
	fuga()
	ocupado = false

func fuga():
	emblema.show()
	luz.position = solo(15.6,-4)+Vector3.UP*.9
	luz.show()
	j.set_physics_process(true)
	m.set_physics_process(false)
	ilha.camera.camera.make_current()
	congelado = 0

func recolher():
	ocupado = true
	parar()
	var p = j.position
	j.corpo.rotation.y = -PI*.5
	var apoio = Node3D.new()
	add_child(apoio)
	emblema.reparent(apoio)
	var b = emblema.get_aabb()
	emblema.scale = Vector3.ONE*2./b.size[b.size.max_axis_index()]
	emblema.position = -b.get_center()*emblema.scale
	apoio.position = p+Vector3(.4,.96,0)
	maos.segurar(apoio,.135)
	maos.peso = 1.
	luz.position = p+Vector3(1,.92,.6)
	luz.light_energy = .64
	plano(p+Vector3(1.37,1.37,1.06),p+Vector3(.26,1.06,0))
	bagagem.prova_sol = true
	await dialogo(23,23,3.)
	maos.peso = 0.
	luz.hide()
	emblema.hide()
	ilha.camera.camera.make_current()
	mudar("tranca")
	j.set_physics_process(true)
	ocupado = false

func descer():
	ocupado = true
	parar()
	portinha.position.y = 79
	plano(Vector3(10.8,79.4,-6),Vector3(11.5,78,-12))
	var fio = caixa(Vector3(11.76,78.2,-12.59),Vector3(.06,4.2,.06),"ad783e")
	await subir_mico(solo(11.76,-12.49),1.5)
	fio.hide()
	await dialogo(24,24,3.)
	andar()
	mudar("saida")
	ocupado = false

func _physics_process(dt):
	tempo += dt
	if congelado>0:
		congelado = maxf(0,congelado-dt)
		if congelado==0:
			for a in guardas: a.toca(&"andar")
	if congelado==0:
		relogio += dt
		for i in 2:
			var a = guardas[i]
			var u = sin(relogio*.64+i*PI)
			a.position = solo(32+u*5,-10+i*3)
			a.rotation.y = -PI/2 if cos(relogio*.64+i*PI)>0 else PI/2
	if ocupado or livro.aberto or etapa=="fim": return
	if j.position.y<73. and etapa in ["patio","vigia","fuga","tranca","saida","volta"]:
		recuar(true)
		return
	var agir = Input.is_action_just_pressed("agir")
	var troca = Input.is_action_just_pressed("fal_troca")
	var parar_tempo = Input.is_action_just_pressed("fal_tempo")
	if etapa in ["patio","fuga"] and parar_tempo and congelado<=0:
		congelado = 5.
		if etapa=="patio": usou_relogio = true
		if etapa=="fuga":
			var d = j.position-solo(15.6,-4)
			ilha.camera._guinada = atan2(d.x,d.z)
			ilha.camera._inclinacao = -.24
		for a in guardas: a.toca(&"parado")
	match etapa:
		"mar": navegar(dt)
		"cais","retorno":
			var perto = caminho()
			orientar("E   Fale com Dona Mara" if perto else "Entre na cabana de Dona Mara")
			if perto and agir and j.is_on_floor(): mudar("cabana" if etapa=="cais" else "recado")
		"cabana": cabana(0)
		"livro":
			orientar("E   Abra o livro de brasões da sua mãe")
			if agir:
				tela.objetivo("")
				livro.abrir()
		"trilha":
			var perto = caminho()
			orientar("Siga os gritos até a pedra")
			if perto and j.is_on_floor(): mudar("rede")
		"rede": resgate()
		"pedra":
			tela.objetivo("E / X   Quebre a pedra com o Tatu-Casco")
			if agir: quebrar()
		"no":
			tela.objetivo("Q / LB   Troque para o Caju")
			if troca: mudar("galho")
		"galho":
			tela.objetivo("Caju  ·  ↑   Suba até o nó da rede")
			if Input.is_action_pressed("mover_frente"): libertar()
		"voo":
			tela.objetivo("E / X   Vire Gavião-do-Mar e voe  ·  3 de 8")
			if agir: voar(false)
		"aneis":
			if not passos.is_empty():
				var p = passos[0]
				var d = m.position.move_toward(solo(p[0],p[1]),dt*19.)
				m.position = solo(d.x,d.z)
				if m.position.distance_to(solo(p[0],p[1]))<.5: passos.pop_front()
			voo(dt)
		"planar": voo(dt)
		"corda":
			alvo = Vector3(35,68,-28.24)
			orientar("E   Solte a escada de corda para Caju")
			if agir and j.is_on_floor() and j.position.distance_to(alvo)<1.17: corda()
		"patio":
			var perto = caminho()
			var dica = "Chegue às vigas pelo lado oeste"
			if congelado>0.: dica = "Chegue às vigas  ·  %.1f s" % congelado
			elif rota<2:
				dica = "L   Pare o tempo e passe pelos guardas" if usou_relogio else "L   Pare o tempo por 5 s e passe pelos guardas"
			orientar(dica)
			if j.position.z>-11.5 and j.position.z< -5.7 and j.position.x>21 and congelado<=0: recuar()
			elif perto: mudar("vigia")
		"vigia":
			alvo = solo(11,-11.7)
			orientar("Q   Troque para o Caju")
			if troca and j.is_on_floor() and j.position.distance_to(alvo)<2:
				parar()
				plano(Vector3(10.4,79,-7),Vector3(11,78.4,-14))
				mudar("vigas")
		"vigas":
			tela.objetivo("Caju  ·  ↑   Escale a viga e escute")
			if Input.is_action_pressed("mover_frente"): espiar()
		"fuga":
			var sob_grade = absf(j.position.x-14.2)<.5 and absf(j.position.z+4)<2.2
			portinha.position.y = move_toward(portinha.position.y,79 if congelado>0 or sob_grade else 76,dt*3)
			alvo = solo(15.6,-4) if congelado>0 else solo(11,-4)
			orientar("L   Trave o portão com o relógio" if congelado<=0 else "E   Pegue a peça dourada  ·  %.1f s"%congelado)
			if congelado>0 and agir and j.position.distance_to(alvo)<1.35: recolher()
		"tranca":
			alvo = solo(14.8,-5.7)
			orientar("E   Abra a tranca para Caju descer")
			if agir and j.position.distance_to(alvo)<1.5: descer()
		"saida":
			alvo = solo(16,-4)
			if j.position.distance_to(alvo)<2.8: mudar("volta")
			else: orientar("Saia pelo portão")
		"volta":
			alvo = solo(16,-4)
			orientar("E   Plane com Caju até a enseada")
			if agir and j.is_on_floor(): voar(true)
		"recado": cabana(25)
