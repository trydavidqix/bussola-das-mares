extends Node3D
const F = preload("cove_lines.gd").TEXTO
const MUS = preload("res://music/music.gd")
const TATU = preload("res://characters/dreams/s-tatu.glb")
var ilha
var cena
var j: Jogador
var m: Companheiro
var lente = Camera3D.new()
var tela = Legenda.new()
var alvo = Vector3.ZERO
var guia = Label.new()
var bagagem = {}
var tatu = TATU.instantiate()
var forma = TATU.instantiate()
var maos = PoseAlvo.new()
var brilho
var lenco
var estrelas = []
var ocupado = false
var fala = -1
var tomada = ""
var pad = Legenda.controle
var em_tatu = false
var pos_tatu = Vector3(23.48,1.18,-100.69)
var toca = Vector3(24.1,1.18,-93.89)

func anim(n,clipe,fator=1.):
	var a = n.get_meta("anim")
	if a.current_animation!=clipe:
		a.play(clipe,.1)
		if n==forma and lenco:
			lenco.scale = Vector3.ONE*(.83 if clipe in ["fechar","rolar","abrir"] else 1.)
	a.speed_scale = fator

func preparar():
	j = ilha.menino
	m = ilha.mico
	cena = ilha.montagem
	var equipamento = preload("res://player/equipment/equipment.gd").new()
	j.add_child(equipamento)
	for item in [&"mochila",&"faixa"]: equipamento.vestir(j.corpo,item)
	j.corpo.esqueleto.add_child(maos)
	maos.alvo = {&"bracoE": Vector3(.1,-.72,.6), &"bracoD": Vector3(-.1,-.72,.6), &"antebracoE": Vector3(-.34,.1,.79), &"antebracoD": Vector3(.34,.1,.79)}
	maos.cabeca = Vector3(.26,0,0)
	add_child(tela)
	tela.add_child(guia)
	tela.preparar_metros(guia,Color("ffe587"))
	add_child(lente)
	lente.environment = ilha.ar_livre
	lente.near = .045
	lente.fov = 52
	lente.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	lente.make_current()
	j.referencia_camera = lente
	m.camera = lente
	m.distancia_correr = 1.65
	m.margem_camera = .42
	ilha.camera.process_mode = Node.PROCESS_MODE_DISABLED
	for n in [tatu,forma]:
		add_child(n)
		n.set_meta("anim",n.find_children("*","AnimationPlayer",true,false)[0])
		for pele in n.find_children("*","MeshInstance3D",true,false):
			pele.extra_cull_margin = 1.
			for i in pele.mesh.get_surface_count():
				var mat = pele.get_active_material(i)
				if not mat is StandardMaterial3D or not mat.albedo_texture: continue
				var tinta = ShaderMaterial.new()
				tinta.shader = preload("res://characters/painting.gdshader")
				tinta.set_shader_parameter("mapa",mat.albedo_texture)
				pele.set_surface_override_material(i,tinta)
		anim(n,"parado")
	tatu.position = Vector3(23.56,1.18,-103.)
	tatu.rotation.y = .3
	tatu.scale *= 1.29
	forma.hide()
	forma.scale *= 1.5
	var eixo = forma.find_children("*","Skeleton3D",true,false)[0]
	var faixa = BoneAttachment3D.new()
	eixo.add_child(faixa)
	faixa.bone_name = "Neck"
	var apoio = cena.grupo(faixa,Vector3.ZERO)
	lenco = apoio
	apoio.basis = eixo.get_bone_global_rest(eixo.find_bone("Neck")).basis.inverse()
	# Lenço preso ao pescoço, com uma dobra clara na borda e duas pontas.
	var pano = cena.iniciar()
	var anterior = []
	for i in 25:
		var a = TAU*i/24.
		var v = Vector3(cos(a),sin(a),0)
		var b = v*Vector3(.158,.141,0)+Vector3.BACK*(.009*cos(3*a))
		var borda = [b+Vector3.BACK*.031,b+v*.011-Vector3.BACK*.018,b+v*.009-Vector3.BACK*.031]
		if i:
			for k in 2:
				var cor = Color("1685e6") if not k else Color("58cdff")
				cena.face(pano,anterior[k],anterior[k+1],borda[k],cor)
				cena.face(pano,borda[k],anterior[k+1],borda[k+1],cor)
		anterior = borda
	cena.fechar(pano,apoio,Vector3.ZERO)
	cena.oval(apoio,Vector3(.154,.036,0),Vector3(.031,.033,.031),"20b9ff")
	for i in 2:
		var ponta = cena.caixa(apoio,Vector3(.19,.027+i*.074,-.105),Vector3(.014,.047,.224),"168cf7" if i else "056bd8")
		ponta.rotation = Vector3(.69 if i else -.13,-.32,-.22)
	brilho = cena.luz(Vector3.ZERO,"ffdc7f",1.56,1.89)
	brilho.hide()
	var ouro = StandardMaterial3D.new()
	ouro.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ouro.albedo_color = Color(1.,.92,.58)
	ouro.emission_enabled = true
	ouro.emission = Color(1.,.79,.16)
	ouro.emission_energy_multiplier = 1.65
	for i in 18:
		var estrela = cena.oval(self,Vector3.ZERO,Vector3.ONE*.01,"fff7bc")
		estrela.material_override = ouro
		estrela.hide()
		estrelas.append(estrela)

func faisca(centro):
	for i in estrelas.size():
		var n = estrelas[i]
		n.scale = Vector3.ONE*.002
		n.position = centro
		var ang = i*2.4
		var raio = .19+.19*absf(sin(i*2.6))
		var destino = centro+Vector3(raio*sin(ang),.18+.45*cos(ang),raio*cos(i))
		var t = n.create_tween()
		t.tween_interval(i*.054)
		t.tween_callback(n.show)
		t.tween_property(n,"position",destino,.92).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(n,"scale",Vector3(.017,.041,.017),.28)
		t.parallel().tween_property(n,"scale",Vector3.ONE*.001,.51).set_delay(.38)
		t.tween_callback(n.hide)

func solo(x,z):
	return cena.solo(x,z)

func plano(de,para):
	lente.look_at_from_position(de,para)
	ilha.distancia_foto = de.distance_to(para)

func virar(n,p):
	var d = p-n.position
	n.angulo_frente = atan2(-d.x,-d.z)
	n.corpo.rotation.y = n.angulo_frente

func parar():
	ocupado = true
	guia.hide()
	tela.objetivo("")
	for n in [j,m]:
		n.set_physics_process(false)
		n.velocity = Vector3.ZERO
	j._definir_estado(Jogador.Estado.PARADO)
	m._definir_estado(Companheiro.Estado.PARADO)

func devolver():
	tomada = ""
	ocupado = false
	j.set_physics_process(not em_tatu)
	m.set_physics_process(true)

func pausa(t):
	await get_tree().create_timer(t,false,true).timeout

func dizer(i,seg):
	fala = i
	tela.diz(F[i][0],F[i][1])
	await pausa(seg)
	tela.diz("","")
	fala = -1

func posicionar(jp,mp,destino,seg=.64):
	var t = create_tween().set_parallel()
	for n in [j,m]:
		var p = jp if n==j else mp
		if n.position.distance_to(p)>.2:
			virar(n,p)
			n._definir_estado(Jogador.Estado.ANDANDO if n==j else Companheiro.Estado.ANDANDO)
		t.tween_property(n,"position",p,seg)
	await t.finished
	parar()
	for n in [j,m]: virar(n,destino)

func salto(p,t):
	var de = m.position
	virar(m,p)
	m._definir_estado(Companheiro.Estado.PULANDO)
	await create_tween().tween_method(func(u): m.position = de.lerp(p,u)+Vector3.UP*.56*sin(u*PI),0.,1.,t).finished
	m._definir_estado(Companheiro.Estado.PARADO)

func investigar():
	parar()
	plano(Vector3(29.35,3.04,-108.35),Vector3(29.42,1.84,-105.43))
	await posicionar(solo(29.7,-105.34),solo(28.52,-104.36),solo(28.58,-105.46))
	await dizer(2,2.9)
	virar(j,solo(26,-108))
	plano(Vector3(27.03,2.69,-107.68),Vector3(29.34,2.08,-105.23))
	await dizer(3,3.32)

func escalar():
	parar()
	tomada = "escalada"
	plano(Vector3(26.63,3.65,-101.98),Vector3(26.12,2.78,-108.04))
	await posicionar(solo(26.72,-106.14),solo(24.7,-106.56),Vector3(26,3.8,-108.1))
	SomDaCena.tocar("escalar")
	await salto(Vector3(24.12,2.29,-107.38),.71)
	await salto(Vector3(24.42,3.54,-108.05),.78)
	virar(m,j.position)
	plano(Vector3(25.47,4.49,-105.08),Vector3(25.45,3.87,-108.11))
	await dizer(4,2.76)
	SomDaCena.tocar("achado")
	plano(Vector3(26.53,4.13,-105.9),Vector3(25.93,3.78,-108.08))
	await dizer(5,2.95)
	bagagem.marca_pai = true
	plano(Vector3(25.68,2.6,-107.82),Vector3(26.6,1.98,-106.19))
	await dizer(6,3.07)
	SomDaCena.tocar("madeira_impacto",cena.caido.position,-3.,1.16)
	plano(Vector3(26.8,3.85,-106.95),Vector3(23.57,2.06,-103.53))
	await dizer(7,3.3)
	await salto(solo(24.04,-106.21),.89)

func notar():
	parar()
	plano(Vector3(23.75,2.26,-100.07),Vector3(23.46,1.82,-103.19))
	await posicionar(solo(24.34,-102.47),solo(22.29,-102.54),tatu.position)
	await dizer(8,3.)

func desatar():
	parar()
	tomada = "soltar"
	plano(Vector3(22.75,2.62,-100.48),Vector3(23.39,2.11,-102.88))
	await salto(Vector3(22.97,2.27,-102.94),.63)
	virar(m,cena.no.position)
	SomDaCena.tocar("cordame")
	await create_tween().tween_property(cena.no,"position:y",1.08,.72).finished
	cena.no.hide()
	await salto(solo(22.39,-102.28),.53)
	virar(m,tatu.position)

func libertar():
	parar()
	tomada = "levantar"
	virar(j,Vector3(23.96,2,-103.17))
	plano(Vector3(23.01,2.32,-100.16),Vector3(23.47,1.88,-103.04))
	maos.peso = 1.
	SomDaCena.tocar("empurrao")
	var t = create_tween().set_parallel()
	t.tween_property(cena.caido,"position",Vector3(23.75,2.54,-103.75),.68)
	t.tween_property(cena.caido,"rotation:z",.04,.68)
	t.tween_property(j,"position",solo(24.21,-102.84),.68)
	await t.finished
	anim(tatu,"andar")
	tatu.rotation.y = 0.
	create_tween().tween_property(tatu,"position",pos_tatu,1.58)
	await create_tween().tween_property(cena.caido,"position",Vector3(24.45,1.68,-104.19),.8).finished
	cena.soltar()
	SomDaCena.tocar("madeira_impacto")
	maos.peso = 0.
	await pausa(.82)
	anim(tatu,"parado")
	virar(j,pos_tatu)
	virar(m,pos_tatu)
	plano(Vector3(23.68,2.56,-97.72),Vector3(23.41,1.44,-101.67))
	await dizer(9,3.1)

func vinculo():
	parar()
	plano(Vector3(23.78,2.69,-97.03),Vector3(24,1.94,-94.46))
	var p = solo(23.37,-94.96)
	tomada = "toca"
	await posicionar(p,solo(25.09,-94.73),toca)
	tatu.rotation.y = atan2(p.x-toca.x,p.z-toca.z)
	j.get_node("Animador").gesto(&"pegar")
	cena.fruta.position = p+Vector3(.23,.71,.29)
	cena.fruta.show()
	tomada = "oferta"
	await create_tween().tween_property(cena.fruta,"position",toca+Vector3(-.37,.11,-.52),.91).finished
	await pausa(1.)
	SomDaCena.tocar("comer")
	await create_tween().tween_property(cena.fruta,"scale",Vector3.ONE*.01,.58).finished
	cena.fruta.hide()
	maos.peso = 1.
	cena.medalhao.position = p+Vector3(.201,.607,.309)
	cena.medalhao.rotation.y = 1.09
	cena.medalhao.show()
	tomada = "medalhao"
	var contato = cena.medalhao.position+Vector3.UP*.106
	plano(Vector3(24.86,2.18,-95.48),contato)
	var t = create_tween().set_parallel()
	t.tween_property(tatu,"position",toca+Vector3(-.381,.065,-.584),1.2)
	t.tween_property(tatu,"rotation:x",-.83,1.2)
	await t.finished
	SomDaCena.tocar("medalhao")
	faisca(contato)
	brilho.position = contato+Vector3(.11,.15,.11)
	brilho.show()
	await pausa(1.41)
	bagagem.tatu = true
	plano(Vector3(25.55,2.59,-96.89),Vector3(23.94,1.98,-94.63))
	await dizer(10,3.26)
	brilho.hide()
	cena.medalhao.hide()
	maos.peso = 0.
	tatu.rotation.x = 0.
	tatu.rotation.y = .04
	anim(tatu,"andar")
	await create_tween().tween_property(tatu,"position",solo(24,-91.5),1.89).finished
	tatu.hide()

func transformar():
	parar()
	tomada = "transformacao"
	plano(Vector3(22.52,2.29,-97.1),Vector3(23.45,1.65,-94.93))
	SomDaCena.tocar("troca")
	brilho.position = j.position+Vector3.UP*.61
	faisca(brilho.position)
	brilho.show()
	await pausa(.34)
	em_tatu = true
	j.hide()
	forma.position = j.position
	forma.rotation.y = -2.13
	forma.show()
	anim(forma,"parado")
	var tamanho = forma.scale
	forma.scale = tamanho*.43
	await create_tween().tween_property(forma,"scale",tamanho,.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).finished
	await pausa(.38)
	brilho.hide()
	m.distancia_lado = 1.38
	m.distancia_atras = 1.04
	plano(Vector3(21.31,2.03,-95.37),Vector3(23.5,1.55,-94.96))
	await dizer(11,3.36)
	plano(Vector3(22.94,3.14,-95.48),Vector3(18.45,2.39,-96))
	await dizer(12,2.7)

func examinar():
	parar()
	tomada = "abrir"
	plano(Vector3(8.84,3.3,-94.28),Vector3(9.12,1.9,-96.62))
	await posicionar(solo(9.59,-96.02),solo(8.42,-96.14),cena.fechado.position)
	j.get_node("Animador").gesto(&"pegar")
	SomDaCena.tocar("dobradica")
	await pausa(.56)
	cena.prancha.hide()
	var mapa = cena.ordem
	mapa.position = Vector3(9,1.81,-97.14)
	mapa.scale = Vector3.ONE*.41
	mapa.rotation.x = -PI*.5
	mapa.show()
	await create_tween().tween_property(cena.tampa,"rotation:x",-1.82,.63).finished
	cena.luz_bau.light_energy = .34
	await pausa(.36)
	SomDaCena.tocar("papel_abrir")
	var pos = Vector3(9,2.51,-96.82)
	var t = create_tween().set_parallel()
	t.tween_property(mapa,"position",pos,.69)
	t.tween_property(mapa,"rotation:x",0.,.69)
	t.tween_property(mapa,"scale",Vector3.ONE,.69)
	await t.finished
	plano(pos+Vector3(.08,.08,1.43),pos-Vector3.UP*.05)
	await dizer(13,4.31)
	plano(pos+Vector3(.57,-.14,.63),pos+Vector3(.48,-.26,0))
	await dizer(14,2.85)
	mapa.hide()
	cena.luz_bau.light_energy = 1.45
	virar(j,m.position)
	plano(Vector3(8.87,2.77,-94.37),Vector3(9.01,1.79,-96.28))
	await dizer(15,3.14)
	SomDaCena.tocar("guardar")
	bagagem.carta_molhada = true
	bagagem.selo_dourado = true

func embarcar():
	parar()
	SomDaCena.tocar("embarcar")
	plano(Vector3(6.7,2.63,-111.15),Vector3(3,1.24,-116.6))
	var t = create_tween().set_parallel()
	for n in [j,m]:
		virar(n,cena.barco.position)
		var de = n.position
		var para = cena.barco.position+(Vector3(-.69,.5,.18) if n==j else Vector3(-1.41,.63,0))
		t.tween_method(func(u): n.position = de.lerp(para,u)+Vector3.UP*sin(u*PI)*1.03,0.,1.,1.17)
	await t.finished
	j.corpo.rotation.y = -PI/2
	m.corpo.rotation.y = -PI/2
	SomDaCena.lugar("mar_aberto","barco_agua")
	await pausa(.84)
