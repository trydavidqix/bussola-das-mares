extends Node3D
## Todo o elenco e todos os bichos na praia de treino. Cada bicho tem esqueleto e movimentos em `bichos/`.
const JOGO := preload("res://world/game.gd")
const PASTA := "res://combat/beasts/"
## nome: [rótulo, maior medida em metros]
const FAZENDA := {"cavalo":["Cavalo",2.3], "burro":["Burro",1.8], "vaca":["Vaca",2.2], "cabra":["Cabra",1.25], "ovelha":["Ovelha",1.25], "porco":["Porco",1.2], "cao":["Cão",.95], "gato":["Gato",.6], "coelho":["Coelho",.48], "galinha":["Galinha",.48], "galo":["Galo",.6], "pato":["Pato",.5]}
const MATA := {"onca":["Onça",1.8], "veado":["Veado",1.75], "anta":["Anta",1.9], "capivara":["Capivara",1.2], "tamandua":["Tamanduá",1.7], "raposa":["Raposa",1.], "quati":["Quati",.85], "lontra":["Lontra",.95], "preguica":["Preguiça",.85], "jacare":["Jacaré",2.6], "iguana":["Iguana",1.1], "jabuti":["Jabuti",.65], "sapo":["Sapo",.3], "coruja":["Coruja",.55], "garca":["Garça",.95], "pelicano":["Pelicano",1.05]}
const VOAM := {"arara":["Arara",1.1], "tucano":["Tucano",.9], "gaviao":["Gavião",1.5], "gaivota":["Gaivota",1.2], "beija-flor":["Beija-flor",.35], "borboleta":["Borboleta",.35], "libelula":["Libélula",.35], "pterossauro":["Pterossauro",2.8], "magico-coruja-lua":["Coruja da Lua",1.6], "inimigo-morcego-lampiao":["Morcego-lampião",1.1], "inimigo-vespa-cristal":["Vespa de cristal",.9], "chefe-rainha-vespa":["Rainha das Vespas",2.6]}
const MAR := {"golfinho":["Golfinho",2.4], "peixe-boi":["Peixe-boi",2.8], "arraia":["Arraia",1.9], "magico-arraia-celeste":["Arraia celeste",3.2], "cavalo-marinho":["Cavalo-marinho",.7], "raro-tartaruga-ilha":["Tartaruga-ilha",9.], "raro-hipocampo":["Hipocampo",2.6], "chefe-serpente-do-mar":["Serpente do Mar",7.], "inimigo-enguia-raio":["Enguia-raio",2.4], "polvo":["Polvo",1.3], "chefe-polvo-farol":["Polvo do Farol",5.5]}
const BEIRA := {"tartaruga":["Tartaruga",1.1], "foca":["Foca",1.4], "caranguejo":["Caranguejo",.45], "guara":["Guará",.7]}
const MAGICOS := {"cervo-sonho":["Cervo dos Sonhos",2.], "magico-cervo-coral":["Cervo-coral",2.], "magico-raposa-aurora":["Raposa Aurora",1.5], "magico-dragaozinho-mar":["Dragãozinho do Mar",1.3], "magico-espirito-mata":["Espírito da Mata",1.1], "raro-cavalo-nuvem":["Cavalo-nuvem",2.5], "raro-grifo-falesia":["Grifo da Falésia",2.4], "raro-mamute-musgo":["Mamute de musgo",3.8]}
const INIMIGOS := {"inimigo-brasinha":["Brasinha",1.], "inimigo-caranguejo-barril":["Caranguejo-barril",1.3], "inimigo-cogumelo-ranzinza":["Cogumelo ranzinza",1.1], "inimigo-javali-pedra":["Javali de pedra",1.8], "inimigo-lobo-nevoa":["Lobo da névoa",1.9], "inimigo-sapo-pedra":["Sapo de pedra",1.3]}
const CHEFES := {"chefe-rei-caranguejo":["Rei Caranguejo",5.], "chefe-dragao-forja":["Dragão da Forja",5.], "chefe-urso-raiz":["Urso-raiz",3.8], "chefe-crocodilo-ruina":["Crocodilo da Ruína",5.], "chefe-colosso-engrenagem":["Colosso de engrenagem",4.6]}
const SONHOS := {"s-rochas":"Criatura das Rochas", "s-tatu":"Tatu", "s-filhote_trex":"Filhote de T-Rex", "s-mae_trex":"Mãe T-Rex", "s-triceratops":"Tricerátops", "s-estego":"Estegossauro", "s-pescocudo":"Pescoçudo"}
const NAVIO := {"n-capitao":"Capitão fantasma", "n-contramestre":"Contramestre", "n-cozinheira":"Cozinheira", "n-pirata":"Pirata", "n-vigia":"Vigia", "n-velho":"Velho marujo"}
const GENTE := {"moradora":"Moradora", "feirante":"Feirante", "mestre":"Mestre ferreiro", "aprendiz":"Aprendiz", "redeiro":"Redeiro", "marujo":"Marujo", "soldado":"Soldado", "capitao":"Capitão"}
const FAMILIA := [["pai","Papai",.30,1.72,Color(.80,.50,.34),Vector2(.751,1.889),1.25], ["mae","Mamãe",.28,1.6,Color(.90,.62,.48),Vector2(.58,2.066),1.], ["avo-cozinheira","Vovó",.32,1.47,Color(.82,.48,.30),Vector2(.511,1.82),.8], ["avo-pescador","Vovô",.28,1.66,Color(.86,.54,.36),Vector2(.734,1.844),.95]]
var praia: Node3D
var menino: Jogador
var visita: Node3D ## a câmera do passeio, quando está a passar
var moradores: Array[Morador] = []
var soltos: Array[Dictionary] = []
## [título, ponto (x, metros da água para dentro), recuo da câmera, altura da câmera]
var grupos: Array[Array] = []
var largo := Vector3(-30, -2.6, 118) ## onde nada a baleia
var bando_em := AABB(Vector3(-34,-5,-18),Vector3(60,40,48))
var _t := 0.
var _acaso := RandomNumberGenerator.new()


func criar(p: Node3D, m: Jogador) -> void:
	praia = p; menino = m; _acaso.seed = 30
	_gente(); _terra(); _agua(); _ceu()


func costa(x: float) -> float: return 18.+14.*sin(x*.028)+praia._r.get_noise_2d(x, 0.)*9.
## Para onde fica o mar: 0 é +z.
func para_mar(_x: float) -> float: return 0.
func lugar(x: float, dentro: float) -> Vector3:
	var z := costa(x)-dentro
	return Vector3(x, praia.altura(x, z), z)


func _gente() -> void:
	grupos.append(["A família e o Caju", 8.5, 6., 7.6, 1.9])
	for i in FAMILIA.size():
		var q: Array = FAMILIA[i]; var x := 5.6+i*1.7
		_morador(q[0], q[1], "res://characters/%s.glb" % q[0], q[2], q[3], q[4], q[5], q[6], [Vector2(x,7.), Vector2(x+.8,5.6)])
	var mico := Companheiro.new(); mico.name = "Mico"; mico.add_child(JOGO._capsula(.16,.6)); mico.jogador = menino; mico.encaixe_costas = JOGO._encaixe(menino.get_node("Corpo"), &"peito", Vector3(0,.63,.19)); mico.altura_quadril = .22
	mico.velocidade_andar = 2.6; mico.velocidade_correr = 6.4; mico.velocidade_passear = 1.1; mico.distancia_lado = 1.4; mico.distancia_atras = 1.; mico.velocidade_salto = 7.6; mico.gravidade = 22.
	JOGO.veste(mico, "res://characters/mico.glb", Color(.42,.28,.27), .21, .45); mico.position = menino.position+Vector3(-1.5,.1,2.2); add_child(mico); mico.camera = menino.referencia_camera; _rotulo(mico, "Caju", 1.)
	grupos.append(["A gente da vila e da cidade", 18., 6., 8.5, 2.])
	var i := 0
	for n: String in GENTE:
		var x := 14.+(i%4)*2.6+(i/4)*1.2; var d := 4.6+(i/4)*2.8; i += 1
		_morador(n, GENTE[n], "res://characters/%s.glb" % n, .3, 1.7, Color(.8,.5,.36), Vector2(.7,1.8), .95, [Vector2(x,d), Vector2(x+1.1,d+.7)])
	grupos.append(["A tripulação do navio fantasma", 30., 6., 7.5, 1.9]); i = 0
	for n: String in NAVIO:
		_vivo("res://characters/ship/%s.glb" % n, NAVIO[n], 26.8+(i%3)*2.6+(i/3)*1.1, 4.8+(i/3)*2.6, .9, .8, 1.9); i += 1


func _morador(id: String, rot: String, glb: String, raio: float, alto: float, palpebra: Color, passada: Vector2, andar: float, pontos: Array) -> void:
	var m := Morador.new(); m.name = id; m.add_child(JOGO._capsula(raio, alto)); m.velocidade_andar = andar; m.pausa_min = 3.; m.pausa_max = 7.
	for q: Vector2 in pontos: m.pontos_passeio.append(lugar(q.x, q.y))
	JOGO.veste(m, glb, palpebra, passada.x, passada.y); m.position = m.pontos_passeio[0]+Vector3.UP*.1; m.get_node("Corpo").rotation.y = PI; moradores.append(m); m._timer_pausa = _acaso.randf_range(9.,22.); add_child(m); _rotulo(m, rot, alto+.35)


func _terra() -> void:
	grupos.append(["Bichos da fazenda", -20., 6., 9.5, 2.4]); _fila(FAZENDA, -14.5, 6, 3., 3.4)
	grupos.append(["Bichos e aves da mata", -37.5, 6., 11., 2.6]); _fila(MATA, -30., 6, 2.6, 3.)
	grupos.append(["Inimigos", -20., 19., 9.5, 2.6]); _fila(INIMIGOS, -14.5, 3, 16.6, 4., 4.4)
	grupos.append(["Criaturas mágicas", -37., 20., 11., 3.]); _fila(MAGICOS, -31., 5, 16.8, 4.4, 3.4)
	grupos.append(["Ilha dos Sonhos: os dinossauros", -60., 8., 17., 4.2])
	var onde := {"s-filhote_trex":Vector2(-52.5,3.4), "s-tatu":Vector2(-56.,2.8), "s-triceratops":Vector2(-60.5,4.2), "s-mae_trex":Vector2(-53.,10.), "s-estego":Vector2(-66.,5.), "s-pescocudo":Vector2(-61.5,13.5), "s-rochas":Vector2(-69.5,12.)}
	for n: String in SONHOS: _vivo("res://characters/dreams/%s.glb" % n, SONHOS[n], onde[n].x, onde[n].y, 1.3, .7, 0.)
	_estatua("anquilossauro", ["Anquilossauro",2.8], -71.,3.6, 1.); _estatua("parassaurolofo", ["Parassaurolofo",2.6], -57.,6.6, 1.)
	grupos.append(["Os chefes", -84., 9., 17., 4.4]); _fila(CHEFES, -76., 3, 5., 8., 7.)


func _fila(l: Dictionary, x0: float, por_fila: int, d0: float, dd: float, dx := 2.5) -> void:
	var i := 0
	for n: String in l:
		var f := i/por_fila; _estatua(n, l[n], x0-(i%por_fila)*dx-(dx*.45 if f%2 else 0.), d0+f*dd, minf(.8, dx*.28)); i += 1


func _agua() -> void:
	grupos.append(["Bichos do mar", -5., -17., 15., 3.2])
	var p := {"golfinho":Vector2(-6,-15), "peixe-boi":Vector2(-12,-13), "arraia":Vector2(1,-13), "magico-arraia-celeste":Vector2(6,-18), "cavalo-marinho":Vector2(-3,-11), "raro-tartaruga-ilha":Vector2(-22,-26), "raro-hipocampo":Vector2(-13,-19.5), "chefe-serpente-do-mar":Vector2(6,-30), "inimigo-enguia-raio":Vector2(-9,-10.5), "polvo":Vector2(3,-9.5), "chefe-polvo-farol":Vector2(-8,-28)}
	for n: String in MAR:
		var s := _estatua(n, MAR[n], p[n].x, p[n].y, 1.6)
		s.boia = {"golfinho":-.5, "peixe-boi":-.72, "arraia":-.16, "magico-arraia-celeste":-.2, "cavalo-marinho":-.2, "raro-tartaruga-ilha":-2.4, "raro-hipocampo":-1.8, "chefe-serpente-do-mar":-1.7, "inimigo-enguia-raio":-.12, "polvo":-.35, "chefe-polvo-farol":-1.1}[n]
		s.salta = n == "golfinho"
	var x := -9.
	for n: String in BEIRA: _estatua(n, BEIRA[n], x, 1.4, 1.); x += 4.5
	var peixes = preload("res://fishing/fishes.gd")
	for i in 5:
		var o := MeshInstance3D.new(); var g = peixes.new(); o.mesh = g.criar(i)
		if g is Node: g.free()
		var no := Node3D.new(); no.add_child(o); o.rotation.y = -PI*.5; no.scale = Vector3.ONE*.75; add_child(no)
		var c := lugar(-1.+i*2.2, -10.5-i%2*2.); soltos.append({"no":no, "peixe":true, "casa":c, "f":i*1.3})
	var b := Baleia.new(); b.name = "Baleia"; b.position = largo; b.rotation.y = -PI*.5; b.nivel_agua = -.05; add_child(b); _rotulo(b, "Baleia", 12., 140.)
	soltos.append({"no":b, "baleia":true, "casa":b.position, "f":0.})


func _ceu() -> void:
	grupos.append(["As aves", -4., 4., 13., 1.3])
	var i := 0
	for n: String in VOAM:
		var s := _estatua(n, [VOAM[n][0], VOAM[n][1]], 0., 0., 0.)
		s.voo = true; s.f = i*TAU/VOAM.size(); s.alto = 2.6+(i%4)*.9 if VOAM[n][1] < 2. else 6.5+i%3; s.raio = 3.6+(i%3)*1.8 if VOAM[n][1] < 2. else 8.
		s.giro = (.42 if i%2 else -.34)*(1. if VOAM[n][1] < 2. else .55); s.casa = lugar(-4., 11.); i += 1
	var bando = preload("res://wildlife/flock.gd").new(); add_child(bando); bando.preparar(menino, praia.altura, bando_em, -.05)


## Personagem com esqueleto e movimentos próprios.
func _vivo(glb: String, rot: String, x: float, d: float, raio: float, vel: float, alto: float) -> void:
	var c: Node3D = load(glb).instantiate(); var n := glb.get_file().get_basename(); var ap: AnimationPlayer = c.find_children("*","AnimationPlayer",true,false)[0]
	for m: MeshInstance3D in c.find_children("*","MeshInstance3D",true,false):
		var b := m.get_active_material(0) as BaseMaterial3D; var t := ShaderMaterial.new(); t.shader = preload("res://characters/painting.gdshader"); t.set_shader_parameter("mapa", b.albedo_texture); m.material_override = t
		if alto == 0.: alto = m.get_aabb().size.y
	if n == "s-rochas": c.add_child(preload("res://characters/dreams/crevice.gd").new())
	for a in ap.get_animation_list(): if a in ["parado","andar","pastar"]: ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	ap.playback_default_blend_time = .3; ap.play("parado"); ap.seek(_acaso.randf()*2.)
	var extras := []
	for a in ap.get_animation_list(): if a in ["pastar","farejar","olhar_em_volta","chamar","baixar_focinho","golpe_lento","olhar_cima","socar_chao"]: extras.append(a)
	_solto(c, rot, x, d, raio, vel, alto, {"ap":ap, "extras":extras})


func _estatua(n: String, q: Array, x: float, d: float, raio: float) -> Dictionary:
	return _cavalo(q, x, d, raio) if n == "cavalo" else _ossos(n, q, x, d, raio)


## Bicho com esqueleto feito por nós: `parado`, `andar`, `voar` ou `nadar`, e gestos seus.
func _ossos(n: String, q: Array, x: float, d: float, raio: float) -> Dictionary:
	var c: Node3D = load(PASTA+n+".scn").instantiate(); var m: MeshInstance3D = c.find_children("Pele","MeshInstance3D",true,false)[0]; var ap: AnimationPlayer = c.find_children("*","AnimationPlayer",true,false)[0]
	var t := ShaderMaterial.new(); t.shader = preload("res://characters/painting.gdshader"); t.set_shader_parameter("mapa", m.mesh.get_meta("cor")); m.material_override = t; m.extra_cull_margin = .6
	var extras := []
	for a: String in ap.get_animation_list(): if not a in ["parado","andar","correr","voar","planar","nadar","dano","derrota"]: extras.append(a)
	ap.playback_default_blend_time = .3
	if ap.has_animation("parado"): ap.play("parado"); ap.seek(_acaso.randf()*2.)
	var v: Dictionary = c.get_meta("vel"); var vel: float = clampf(v.get("andar", 0.), .15, 1.6) if v.get("andar", 0.) > 0. else .3
	var passo: float = v.get("andar", 0.)
	if n == "galo": c.rotation.y = PI*.5
	elif n == "caranguejo": c.rotation.y = -PI*.5; passo = .095; vel = .19
	return _solto(c, q[0], x, d, raio, vel, c.get_meta("alto"), {"ap":ap, "extras":extras, "comprido":c.get_meta("comprido"), "passo_vel":passo})


func _cavalo(q: Array, x: float, d: float, raio: float) -> Dictionary:
	var c: Node3D = load(PASTA+"cavalo.scn").instantiate(); var m: MeshInstance3D = c.find_children("*","MeshInstance3D",true,false)[0]; var ap: AnimationPlayer = c.find_children("*","AnimationPlayer",true,false)[0]
	var t := ShaderMaterial.new(); t.shader = preload("res://characters/painting.gdshader"); t.set_shader_parameter("mapa", m.mesh.get_meta("cor")); m.material_override = t
	for a in ["heavyhooved_000003","heavyhooved_000013"]: ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	ap.playback_default_blend_time = .3; ap.play("heavyhooved_000003")
	c.scale = Vector3.ONE*q[1]/1.9
	return _solto(c, q[0], x, d, raio, 1.1, 2.2, {"ap":ap, "extras":["heavyhooved_000001","heavyhooved_000025","heavyhooved_000019"], "cavalo":true})


func _solto(c: Node3D, rot: String, x: float, d: float, raio: float, vel: float, alto: float, mais: Dictionary) -> Dictionary:
	var no := StaticBody3D.new(); no.collision_layer = 2; no.collision_mask = 0; no.add_child(c); no.position = lugar(x, d); no.rotation.y = _acaso.randf_range(-.6,.6); add_child(no)
	var r := clampf(alto*.3, .12, 1.6); no.add_child(JOGO._capsula(r, maxf(alto*.9, r*2.)))
	_rotulo(no, rot, alto*1.08+.22, 10.+alto*3.)
	var s := {"no":no, "casa":no.position, "raio":raio, "vel":vel, "alvo":no.position, "pausa":_acaso.randf_range(.5,5.), "f":_acaso.randf()*TAU, "voo":false, "boia":INF, "salta":false}; s.merge(mais, true); soltos.append(s)
	return s


func _rotulo(no: Node3D, texto: String, y: float, ate := 13.) -> void:
	var l := Label3D.new(); l.text = texto; l.position.y = y; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.font_size = 64; l.outline_size = 18; l.pixel_size = .0029*(1.+maxf(0., ate-14.)*.045) if ate < 100. else .03; l.modulate = Color("fff3d6"); l.outline_modulate = Color(.06,.12,.2,.9)
	l.visibility_range_begin = 1.8; l.visibility_range_end = ate+4.; l.visibility_range_end_margin = 2.; l.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF; no.add_child(l)


func _process(dt: float) -> void:
	_t += dt
	if visita:
		for m in moradores:
			var d := visita.global_position-m.global_position
			if m.velocidade_plana < .1 and d.length() < 14.: m.angulo_frente = lerp_angle(m.angulo_frente, atan2(-d.x,-d.z), 1.-exp(-3.*dt))
	for s in soltos:
		if s.has("peixe"): _peixe(s); continue
		if s.has("baleia"): s.no.position.x = s.casa.x+sin(_t*.03)*40.; s.no.position.y = s.casa.y+sin(_t*.4)*.7; s.no.rotation.y = -PI*.5 if cos(_t*.03) > 0. else PI*.5; continue
		if s.voo: _voa(s, dt)
		elif s.boia < INF: _nada(s, dt)
		else: _passeia(s, dt)


func _passeia(s: Dictionary, dt: float) -> void:
	var no: Node3D = s.no; var ate: Vector3 = s.alvo-no.position; ate.y = 0.; var perto := no.position.distance_to(menino.global_position); var quer := 0.
	if s.pausa > 0.:
		s.pausa -= dt
		if s.pausa <= 0.:
			var a := _acaso.randf()*TAU; var p: Vector3 = s.casa+Vector3(cos(a),0,sin(a))*s.raio*_acaso.randf_range(.5,1.); p.y = praia.altura(p.x,p.z); s.alvo = p
		else:
			var v: Vector3 = (visita if visita else menino).global_position-no.position
			if v.length() < (26. if visita else 2.6+s.raio): no.rotation.y = lerp_angle(no.rotation.y, atan2(v.x,v.z)+sin(s.casa.x*7.)*(.5 if visita else 0.), 1.-exp(-1.8*dt))
	elif ate.length() < .12 or perto < 1.3+s.raio*.6: s.pausa = _acaso.randf_range(2.5,7.); _extra(s)
	else:
		quer = 1.; var g := atan2(ate.x, ate.z); no.rotation.y = lerp_angle(no.rotation.y, g, 1.-exp(-3.5*dt))
		if absf(angle_difference(no.rotation.y, g)) < .7: no.position += Vector3(sin(no.rotation.y),0,cos(no.rotation.y))*s.vel*dt
	no.position.y = praia.altura(no.position.x, no.position.z)
	_toca(s, quer > .5)


func _extra(s: Dictionary) -> void:
	if not s.extras.is_empty(): s.ap.play(s.extras[_acaso.randi()%s.extras.size()]); s.pausa = maxf(s.pausa, s.ap.current_animation_length)


func _toca(s: Dictionary, andar: bool) -> void:
	var ap: AnimationPlayer = s.ap; var a: String = ("heavyhooved_000013" if andar else "heavyhooved_000003") if s.has("cavalo") else ("andar" if andar else "parado")
	if not ap.has_animation(a): a = "voar" if ap.has_animation("voar") else "parado"
	ap.speed_scale = s.vel/s.passo_vel if andar and s.get("passo_vel", 0.) > 0. else 1.
	if andar and ap.current_animation != a or not andar and (ap.current_animation in ["andar","heavyhooved_000013",""]): ap.play(a)


## Voa ou nada: o movimento principal, com pausas para planar ou boiar e um gesto de vez em quando.
func _ar(s: Dictionary, a: String, b: String) -> void:
	var ap: AnimationPlayer = s.ap
	if s.get("troca", 0.) > _t: return
	var k := a
	if s.has("troca") and _acaso.randf() < .4 and ap.current_animation == a: k = b if _acaso.randf() < .6 or s.extras.is_empty() else s.extras[_acaso.randi()%s.extras.size()]
	if not ap.has_animation(k): k = a if ap.has_animation(a) else "parado"
	ap.play(k); s.troca = _t+(ap.current_animation_length if ap.get_animation(k).loop_mode == Animation.LOOP_NONE else _acaso.randf_range(2.5,5.))


func _voa(s: Dictionary, dt: float) -> void:
	var a: float = _t*s.giro+s.get("inicio", 0.)
	if not s.has("inicio"): s.inicio = s.f; a = s.f
	var c: Vector3 = s.casa; var no: Node3D = s.no; var p := c+Vector3(cos(a)*s.raio*1.5, s.alto+sin(a*2.+s.inicio)*.5, sin(a)*s.raio)
	no.position = p; var v := Vector3(-sin(a)*1.5,0,cos(a))*signf(s.giro); no.rotation = Vector3(0, atan2(v.x,v.z), 0); no.rotate_object_local(Vector3.BACK, -.28*signf(s.giro))
	_ar(s, "voar", "planar")


func _nada(s: Dictionary, dt: float) -> void:
	var a: float = _t*.28+s.casa.x; var no: Node3D = s.no; var r: float = s.raio; var grande: bool = s.comprido > 4.
	if grande: r *= .5
	var p: Vector3 = s.casa+Vector3(cos(a)*r*1.6,0,sin(a)*r); p.y = s.boia+sin(_t*1.2+s.casa.x)*.05; no.rotation = Vector3(0, atan2(-sin(a)*1.6,cos(a)), 0)
	if grande: no.rotation.y = PI+sin(_t*.2+s.casa.x)*.35
	if s.salta:
		var k := fposmod(_t*.27, 1.)*2.5
		if k < 1.: p.y += sin(k*PI)*1.7; no.rotation.x = -cos(k*PI)*.8
	no.position = p; _ar(s, "nadar", "parado")


func _peixe(s: Dictionary) -> void:
	var k := fposmod(_t*.33+s.f, 1.)*2.4; var no: Node3D = s.no; no.visible = k < 1.
	if k < 1.: no.position = Vector3(s.casa.x+(k-.5)*1.8, -.35+sin(k*PI)*1.15, s.casa.z); no.rotation = Vector3(0, PI*.5, 0); no.rotate_object_local(Vector3.RIGHT, -cos(k*PI)*.9)
