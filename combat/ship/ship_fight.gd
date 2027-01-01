extends "res://combat/group_fight.gd"
signal fuga_concluida
const Jogo = preload("res://world/game.gd")
const Pirata = preload("res://combat/ship/pirate.gd")
const CENTRO := Vector3(0,0,-5.5)
const CABO := Vector3(-3.2,0,-5.6)
const NO := Vector3(3.2,0,-3.65)
const CAIS := Vector3(4.55,0,-5)
const ELENCO := [["capitao","capitao"],["pirata","cutelo"],["cozinheira","barril"],["contramestre","pesado"],["vigia","cutelo"],["velho","barril"]]
var conves := preload("res://combat/ship/deck.gd").new()
var mare := preload("res://combat/ship/tide.gd").new()
var barco := BarcoMaior.new()
var arremessos := preload("res://combat/ship/cargo.gd").new()
var objetos: Array[Node3D] = []
var cam := Camera3D.new()
var som := preload("res://combat/rocks/sound.gd").new()
var painel := preload("res://combat/ship/panel.gd").new()
var caju: Node3D = preload("res://combat/caju.gd").criar()
var macaco: AnimationPlayer
var cristal := MeshInstance3D.new()
var grupo: Array[Pirata] = []
var chefe: Pirata
var foco: Pirata
# O som compartilhado das Rochas consulta a origem dos impactos.
var fera: Node3D:
	get: return foco if foco and foco.visible else chefe
var eixo := Vector3.FORWARD
var orbita := preload("res://player/manual_orbit.gd").new()
var defesa := 0.
var rolo := 0.
var saida := 0.
var montado := false
var lento := 0.
var relogio := 0.
var usado := false
var recado := ""
var tempo := 0.
var tranca := 0.
var cercado := false
var isca := CENTRO
var resgates := 0
var corda: MeshInstance3D
var verga: MeshInstance3D
var tirante: MeshInstance3D
var amarra: MeshInstance3D
var cair := -1.
var pedido := 0.
var inicio := Vector3.ZERO
var fim := Vector3.ZERO
var fuga := -1.
var neblina := ShaderMaterial.new()
var nevoa: Array[Node3D] = []
var sacos: Array[Node3D] = []
var perdas := false
var ataques := 0
var sem_aviso := 0
var devolvidos := 0
var quedas := 0
var aparos := 0
var pico := 0
var pancadas := 0
var foco_t := 0.
var sombras := {}
var ornamentos: Array[Node3D] = []
var lanternas: Array[Node3D] = []
var pegou := {}
var lado_camera := 0.
var descida := Vector3.ZERO

func solo(p: Vector3) -> Vector3:
	return p.slide(Vector3.UP)

func limite(p: Vector3, margem := .56) -> Vector3:
	p.z = clampf(p.z,-11.3+margem,-margem)
	var x := conves.largura(p.z)-margem
	p.x = clampf(p.x,-x,x)
	return p

func _ready() -> void:
	add_child(mare)
	mare.position.y = -3.65
	conves.montar(self)
	mare.ambiente.ambient_light_energy = .4
	mare.sol.light_energy = .49
	add_child(barco)
	barco.position = Vector3(7.46,-3.65,-5.4)
	barco.vela(.18)
	for i in 5:
		var saco: Node3D = preload("res://world/kit/pieces/saco.glb").instantiate()
		barco.add_child(saco)
		saco.scale = Vector3.ONE*.52
		sacos.append(saco)
	_cenario()

	menino.add_child(Jogo._capsula(.24,1.2))
	menino.add_to_group(&"jogador")
	menino.velocidade_andar = 3.8
	menino.velocidade_correr = 5.6
	menino.velocidade_salto = 13.6
	menino.corte_salto = .84
	menino.tempo_pedido_salto = .2
	menino.gravidade = 22.
	menino.floor_snap_length = .24
	menino.collision_mask |= 2
	Jogo.veste(menino,"res://characters/menino.glb",Color(.87,.55,.40),.65,1.39)
	add_child(menino)
	add_child(cam)
	cam.add_child(orbita)
	cam.fov = 52.
	cam.make_current()
	menino.referencia_camera = cam
	add_child(som)
	SomDaCena.lugar("mar_aberto")
	luta.arena = self
	menino.add_child(luta)
	luta.golpeou.connect(_espada)
	luta.comecou.connect(_mirar)
	arremessos.preparar(self)
	_elenco()
	add_child(caju)
	menino.get_node("Corpo").material.set_shader_parameter("rebote",.46)
	var recorte := DirectionalLight3D.new()
	add_child(recorte)
	recorte.rotation_degrees = Vector3(-26,155,0)
	recorte.light_color = Color("a6dfff")
	recorte.light_energy = .56
	recorte.light_cull_mask = 16
	for ator in [menino,caju]:
		for m in ator.find_children("*","MeshInstance3D",true,false):
			m.layers |= 16
	macaco = caju.find_children("*","AnimationPlayer",true,false)[0]
	cristal.mesh = PrismMesh.new()
	cristal.scale = Vector3(.35,.68,.35)
	cristal.material_override = _tinta(Color("45ffe6"),true)
	add_child(cristal)
	var camada := CanvasLayer.new()
	camada.layer = 10
	add_child(camada)
	camada.add_child(painel)
	painel.ligar(self)
	process_physics_priority = 5
	reiniciar()


func pausa() -> void:
	_alternar_pausa(painel)


func alternar() -> void:
	_alternar_calma(grupo,painel)


func _input(e: InputEvent) -> void:
	if e is InputEventJoypadMotion and absf(e.axis_value) > .3:
		painel.comando = true
	if not e.is_pressed() or e.is_echo(): return
	if e is InputEventKey or e is InputEventMouseButton: painel.comando = false
	if e is InputEventJoypadButton: painel.comando = true
	var k: int = e.keycode if e is InputEventKey else -1
	var b: int = e.button_index if e is InputEventJoypadButton else -1
	if not painel.menu.visible and (k==KEY_F or b==JOY_BUTTON_DPAD_RIGHT): arremessos.pedido = .22
	if not painel.menu.visible and not arremessos.mao and (k==KEY_T or b==JOY_BUTTON_DPAD_UP):
		pedido = .23
	if k==KEY_TAB or b==JOY_BUTTON_Y: get_viewport().set_input_as_handled()
	if k in [KEY_ESCAPE,KEY_TAB] or b==JOY_BUTTON_START: pausa()
	elif k==KEY_M: alternar()
	elif painel.menu.visible and (k==KEY_R or b==JOY_BUTTON_BACK):
		if painel.menu.visible: pausa()
		reiniciar()
	elif not painel.menu.visible and (k==KEY_H or b==JOY_BUTTON_Y):
		if not usado and a.estado==a.ABERTO:
			relogio = 1.65
			usado = true

var clarao := 0.
func forte(p: Vector3, bomba := false) -> void:
	anel(solo(p),2. if bomba else 1.)
	if not a.calmo: clarao = .095
	_peso(.077,.16)
	_particulas(p,Color("ffb034" if bomba else "ffeb94"),105 if bomba else 42,.043,true)
	_particulas(p,Color("765845"),44,.086,false)
	if bomba:
		_particulas(p,Color("ff5834"),75,.072,true)
		_particulas(p+Vector3.UP*.35,Color("ffc65c"),54,.082,true)
		if not a.calmo:
			var fogo := OmniLight3D.new()
			add_child(fogo)
			fogo.position = p
			fogo.light_color = Color("ff8022")
			fogo.omni_range = 4.3
			fogo.light_energy = 7.
			var apagar := fogo.create_tween()
			apagar.tween_property(fogo,"light_energy",0.,.31)
			apagar.tween_callback(fogo.queue_free)

	som.tocar("queda" if bomba else "pedra",.84)


func _elenco() -> void:
	var shader := preload("res://combat/ship/spectre.gdshader")
	for par in ELENCO:
		var f := Pirata.new()
		add_child(f)
		f.slot = grupo.size()
		f.criar(par[0],par[1],luta.esq,shader)
		grupo.append(f)
	chefe = grupo[0]
	var mancha := GradientTexture2D.new()
	mancha.fill = GradientTexture2D.FILL_RADIAL
	mancha.fill_from = Vector2(.5,.5)
	mancha.fill_to = Vector2(1.,.5)
	mancha.gradient = Gradient.new()
	mancha.gradient.colors = PackedColorArray([Color(.04,.026,.072,.63),Color(.08,.05,.1,0.)])
	var contato := StandardMaterial3D.new()
	contato.albedo_texture = mancha
	contato.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	contato.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for ator in [menino,caju]+grupo:
		var sombra := MeshInstance3D.new()
		var chao := PlaneMesh.new()
		chao.size = Vector2(1.34,.9)*(.68 if ator==caju else 1.)
		sombra.mesh = chao
		sombra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sombra.material_override = contato
		add_child(sombra)
		sombras[ator] = sombra

func _cabo(p: Vector3, q: Vector3, r: float, _cor: String) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var tubo := CylinderMesh.new()
	tubo.top_radius = r
	tubo.bottom_radius = r
	tubo.radial_segments = 24
	tubo.height = 1.
	m.mesh = tubo
	var tinta := conves.pintar(preload("res://combat/ship/rope.gdshader"))
	tinta.set_shader_parameter("madeira",r>.07)
	tinta.set_shader_parameter("lenco",p==NO)
	m.material_override = tinta
	tubo.rings = 136 if r<.07 else 1
	add_child(m)
	_esticar(m,p,q)
	return m


func _cenario() -> void:
	corda = _cabo(CABO,CENTRO+Vector3.UP*6.,.038,"d8ad68")
	tirante = _cabo(NO,NO+Vector3.UP*4.8,.044,"ff8331")
	conves.amarrar(tirante,-.31,true)
	conves.amarrar(corda,.495,false)
	verga = _cabo(Vector3(-3.85,4.8,NO.z),Vector3(3.85,4.8,NO.z),.14,"935635")
	amarra = _cabo(CAIS+Vector3.UP*.47,Vector3(6.14,-2.36,-5.),.038,"edcf89")
	_cabo(Vector3(0,5.25,-12.1),Vector3(0,6.6,1.),.04,"886842")
	_cabo(Vector3(0,6,-5.6),Vector3(0,6.6,1.),.029,"ab8755")
	_cabo(Vector3(-3.2,4.8,-3.65),Vector3(0,6.32,-3.65),.034,"be9858")
	for s in [-1,1]:
		for z in [-.48,-6.8,-10.]:
			var p := Vector3((2.3 if z> -1 else conves.largura(z)-.18)*s,1.77,z)
			lanternas.append(conves.poste_de_luz(p))
			var luz := OmniLight3D.new()
			add_child(luz)
			luz.position = p-Vector3(.32*s,0,.24)
			luz.light_color = Color("ffad54")
			luz.omni_range = 5.2
			luz.light_energy = 1.06
			luz.omni_attenuation = .85
	neblina.shader = preload("res://combat/ship/haze.gdshader")
	neblina.set_shader_parameter("ruido",preload("res://world/painted/uNoiseTex.res"))
	var plano := QuadMesh.new()
	plano.size = Vector2(4.35,1.24)
	for i in 36:
		var m := MeshInstance3D.new()
		m.mesh = plano
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.material_override = neblina
		add_child(m)
		m.position = Vector3(0,-.55,-.4-fmod(i*2.83,11.8))
		nevoa.append(m)

func formar(f: Pirata, p: Vector3, atraso: float) -> void:
	f.entrar("formar",.88)
	f.position = p
	f.rotation.y = PI
	f.t = -atraso
	f.vida = 4 if f.tipo=="pesado" else 3
	f.espera = randf_range(.15,.55)
	f.combo = 0
	f.vez = 0
	f.voo = 0.
	f.golpe = ""
	f.pintar(0.,0.)
	f.hide()

func reiniciar() -> void:
	if painel.menu.visible: pausa()
	Engine.time_scale = 1.
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var calmo := a.calmo
	a = Adversario.new()
	a.calmo = calmo
	arremessos.limpar()
	luta.largar()
	luta.limpar()
	luta.ap.play("luta/Sword_Idle",0.)
	luta.ap.advance(0.)
	lado_camera = 0.
	luta.set_physics_process(true)
	luta.empunhar(&"espada")
	luta._pedido = 0.
	luta.guarda = 0.
	luta._pausa = 0.
	menino.velocity = Vector3.ZERO
	menino.position = Vector3(0,.04,-9.6)
	menino.angulo_frente = PI
	caju.position = menino.position+Vector3.RIGHT
	vida = 10
	fuga = -1.
	saida = 0.
	tempo = 0.
	defesa = 0.
	rolo = 0.
	mira = 1.5
	ajuda = 10.
	nocaute = 0.
	usado = false
	relogio = 0.
	invulneravel = 0.
	lento = 0.
	pausa_hit = 0.
	clarao = 0.
	tremor = 0.
	orbita.zerar()
	eixo = Vector3.FORWARD
	foco = null
	cercado = false
	cair = -1.
	pedido = 0.
	tranca = 2.85
	cristal.hide()
	tirante.show()
	verga.show()
	verga.position.y = 4.8
	barco.position = Vector3(7.46,-3.65,-5.4)
	amarra.show()
	fim = CABO
	for i in sacos.size():
		sacos[i].position = barco.get_node("carga%d"%i).position
		sacos[i].visible = not perdas
	for f in grupo: f.entrar("ausente")
	chefe.entrar("popa")
	chefe.position = Vector3(0,2.906,.36)
	chefe.rotation.y = PI
	chefe.pintar(1.,0.)
	chefe.vez = 0
	chefe.combo = 0
	chefe.voo = 0.
	formar(grupo[1],Vector3(-1.85,0,-5.1),.26)
	formar(grupo[2],Vector3(1.2,0,-2.2),.82)
	formar(grupo[3],Vector3(2.,0,-5.),1.38)
	formar(grupo[4],Vector3(-.6,0,-3.3),1.96)
	for filho in get_children():
		if filho is CPUParticles3D: filho.queue_free()
	_camera(1.)
	reset_physics_interpolation()

func escolher() -> Pirata:
	var dir := luta._rumo()
	if a.calmo and dir==Vector3.ZERO and chefe.estado=="aberto": return chefe
	var melhor := INF
	var alvo: Pirata
	for f in grupo:
		if not f.solido(): continue
		var d := f.position-solo(menino.position)
		var peso := d.length()+(1.-dir.dot(d.normalized()))*(2.25 if dir!=Vector3.ZERO else .0)
		if f==foco: peso -= .38
		if f.estado=="aberto": peso -= .55
		if peso<melhor:
			melhor = peso
			alvo = f
	return alvo

func _mirar(nome: StringName) -> void:
	var f := escolher()
	if nome=="rolar":
		rolo = .46
		if f and luta._rumo()==Vector3.ZERO:
			var d := f.position.direction_to(solo(menino.position))
			luta._dir = d.rotated(Vector3.UP,2.52 if a.calmo else 1.15)
			menino.angulo_frente = atan2(-luta._dir.x,-luta._dir.z)
		return
	if a.calmo and nome in ["corte1","corte2","corte3"] and luta._rumo()==Vector3.ZERO:
		var meta := isca if cercado else (cristal.position if a.estado==a.PREMIO else (f.position if f else menino.position))
		if solo(meta-menino.position).length()>1.86 or cercado or a.estado==a.PREMIO:
			luta._dir = solo(meta-menino.position).normalized()
			menino.angulo_frente = atan2(-luta._dir.x,-luta._dir.z)
			return
	if nome=="queda": menino.velocity.y = -maxf(2.,menino.position.y/.4)
	if not f: return
	if nome in ["arremesso","corte1","corte2","corte3","pesado","queda","estocada","aparar","tombo"]:
		var d := f.position-solo(menino.position)
		if d.length()<6. or nome=="arremesso":
			luta._dir = d.normalized()
			menino.angulo_frente = atan2(-d.x,-d.z)
			foco = f
			foco_t = .45

func _espada(p: Vector3, frente: Vector3, alcance: float, forca: float) -> void:
	if vida<=0 or luta.acao=="aparar": return
	if cair<0. and solo(p).distance_to(NO)<1.64:
		cair = 0.
		tirante.hide()
		som.tocar("aco")
	for f in grupo:
		if not f.solido(): continue
		var d := f.position-solo(p)
		if absf(p.y-f.position.y)>1.95 or d.length()>alcance+.58: continue
		if forca<1.8 and d.normalized().dot(frente)<.12: continue
		atingir(f,2 if forca>=1.55 else 1,forca>=1.8,lento>0.)
		luta.pesar(pausa_hit)

func abrir() -> void:
	if a.estado in [a.ABERTO,a.ERGUER] or a.estado>=a.DERROTA: return
	a.tombar()
	a.entrar(a.ABERTO,4.)
	chefe.entrar("aberto",4.)
	chefe.combo = 0
	chefe.voo = 0.
	chefe.position = solo(chefe.position)
	som.tocar("aco",1.3)
	anel(chefe.position,1.42)

func atingir(f: Pirata, dano: int, pesado: bool, romper: bool) -> void:
	var p := f.position+Vector3.UP*1.1
	var dir := solo(menino.position).direction_to(solo(f.position))
	var acertou := true
	if f==chefe:
		if a.estado==a.ABERTO:
			acertou = a.ferir(dano)
			if a.vida==0:
				f.entrar("derrota",2.1)
				relogio = 0.
				cercado = false
				for outro in grupo.slice(1):
					if outro.estado not in ["ausente","derrota"]: outro.entrar("derrota",1.3)
		elif f.estado!="levantar" and (romper or f.basis.z.dot(dir)>.26 or f.estado=="recuo" and f.combo==0):
			abrir()
		else: acertou = false
	else:
		f.vida -= dano
		if f.estado=="tonto" and f.voo>0. and f.t<.58 and f.vida>0.:
			f.espera = .42
		elif f.vida<=0 or pesado or f.estado!="aviso" or f.tipo!="pesado":
			f.entrar("derrota" if f.vida<=0 else "tonto",1.58 if f.vida<=0 else (.86 if pesado else .32))
			f.voo = 1. if pesado else .0
			if not pesado: f.position = solo(f.position)
			f.rumo = dir
			f.origem = solo(f.position)
			f.espera = .42
	_peso(.077 if pesado else .052,.115 if pesado else .048)
	som.tocar("pedra" if acertou else "aco",randf_range(.84,1.1))
	_particulas(p,Color("79ffea" if acertou else "ffd078"),25,.037,true)
	if pesado: forte(p)


func ocupados() -> int:
	var total := 0
	for f in grupo:
		if f.estado=="aviso" or f.estado=="recuo" and f.combo>0: total += 1
	return total

func avisar(f: Pirata, golpe: String) -> void:
	f.golpe = golpe
	var dur := .86
	f.clip = "Sword_Regular_A"
	f.corte = .17
	match golpe:
		"pesado":
			dur = 1.36
			f.clip = "Sword_Heavy_Combo"
			f.corte = 2.59
		"barril":
			dur = 1.53
			f.clip = "OverhandThrow"
			f.corte = .42
		"bruma":
			dur = 1.55
			f.clip = "Sword_Dash"
			f.corte = .24
		"sabre":
			dur = [.89,.63,.79][f.combo]
			f.clip = ["Sword_Regular_A","Sword_Regular_B","Sword_Regular_C"][f.combo]
			f.corte = [.17,.24,.45][f.combo]
	f.entrar("aviso",dur*(2. if a.calmo else 1.))
	f.origem = solo(f.position)
	f.alvo = solo(menino.position)
	f.rumo = f.position.direction_to(f.alvo)
	if golpe=="bruma":
		f.alvo = limite(f.alvo+eixo.rotated(Vector3.UP,.76)*1.58)
		if f.alvo.distance_to(solo(menino.position))<1.: f.alvo = limite(solo(menino.position)-eixo*1.52)
		f.rumo = f.alvo.direction_to(solo(menino.position))
		_fumaca(f.position)
	f.rotation.y = atan2(f.rumo.x,f.rumo.z)
	f.marca.show()
	f.marca.position = (f.alvo if golpe in ["barril","bruma"] else f.position+f.rumo*1.04)+Vector3.UP*.045
	var r := 1.45 if golpe in ["barril","pesado"] else 1.08
	f.marca.scale = Vector3(r,.85,r)
	f.atras = (f.position-menino.position).dot(eixo)>.0 or golpe=="bruma"
	if f.atras: som.tocar("caju",1.24)
	else: som.tocar("aco",.8,-12.)
	tranca = .41


func acertar(f: Pirata) -> void:
	ataques += 1
	if f.aviso<.35: sem_aviso += 1
	var bomba := f.golpe=="barril"
	var d := menino.position-f.position
	var acertou := solo(d).length()<(2.55 if f.golpe=="pesado" else 2.19) and d.dot(f.rumo)>-.1
	if bomba: acertou = solo(menino.position).distance_to(f.alvo)<1.48
	acertou = acertou and d.y<1.46 and saida<=0.
	var ponto := f.alvo if bomba else f.position+f.rumo*1.25
	if acertou and defesa>0. and bomba:
		f.volta = true
		f.rebate = f.carga.position
		f.duracao += .48
		devolvidos += 1
		som.tocar("aco")
		return
	if bomba or f.golpe=="pesado": forte(ponto,bomba)
	else:
		_particulas(ponto+Vector3.UP*.83,Color("ffd986"),14,.029,true)
		som.tocar("aco",1.23)
	if acertou and defesa>0.:
		aparos += 1
		som.tocar("aparar")
		luta.comecar(&"aparar")
		if f==chefe: abrir()
		else: atingir(f,2,true,true)
		return
	if acertou and rolo>0.:
		if rolo>.22: lento = .72
	elif acertou and invulneravel<=0.:
		if luta.guarda>.55 and not luta.ocupado(): som.tocar("aco",.68)
		else: ferido(f.rumo,1 if a.calmo else 2)
	if f.golpe=="sabre": f.combo = (f.combo+1)%3
	f.entrar("recuo",.18 if f.combo else (1.36 if f==chefe else .74))
	f.espera = randf_range(.52,.98)

func preparar(f: Pirata, u: float, dt: float) -> void:
	if f.volta:
		var v := 1.-(f.duracao-f.t)/.48
		f.carga.position = arremessos.arco(f.rebate,f.position+Vector3.UP,v)
		if u>=1.:
			f.entrar("recuo",.8)
			arremessos.acertar(f.position+Vector3.UP,"devolvida")
		return
	var presenca := 1.
	if f.golpe=="bruma":
		presenca = 1.-smoothstep(.0,.19,u)+smoothstep(.48,.66,u)
		if u>=.49 and not f.lancado:
			f.lancado = true
			f.position = f.alvo
			_fumaca(f.alvo)
			anel(f.alvo,1.3)
			f.reset_physics_interpolation()
	if f.golpe=="barril":
		f.carga.show()
		if u<.48:
			f.carga.position = f.mao.global_position-Vector3.UP*.19
			f.origem = f.carga.position
		else:
			f.carga.position = arremessos.arco(f.origem,f.alvo+Vector3.UP*.49,(u-.48)/.52)
		f.carga.rotation.x = u*5.

	var v := minf(1.,u/.48) if f.golpe=="barril" else u
	var de := 2.29 if f.golpe=="pesado" else maxf(0.,f.corte-.57)
	f.pose("duelo/"+f.clip,lerpf(de,f.corte,.58*v+.42*smoothstep(.8,1.,v)),dt)
	f.pintar(presenca,.5+.49*u)
	if f.marca.visible and painel.visible and painel.get_viewport_rect().has_point(painel.indicado(f.position+Vector3.UP*2.15)): f.aviso += dt
	if u>=1.: acertar(f)

func buscar(f: Pirata, dt: float) -> void:
	var vai_caju := cercado and f!=chefe
	var p := isca if vai_caju else solo(menino.position)
	var d := p-f.position
	var livre := ocupados()<(1 if a.calmo else 2) and tranca<=0. and f.espera<=0.
	var distancia := 1.78 if f.tipo!="barril" else (1.72 if a.calmo else 7.5)
	if f==chefe and a.fase>=1 and f.vez%2==0: distancia = 20.
	if not vai_caju and livre and d.length()<distancia:
		if f==chefe:
			avisar(f,"bruma" if distancia>10. else "sabre")
			f.vez += 1
		else: avisar(f,f.tipo)
		return
	var alvo := p
	if vai_caju: alvo += Vector3.RIGHT.rotated(Vector3.UP,([1,3,4,5].find(f.slot))*TAU/4.+tempo*.39)*1.27
	elif not livre:
		alvo += Vector3.RIGHT.rotated(Vector3.UP,f.slot*1.52+tempo*.68)*2.65
	var andar := limite(alvo)-f.position
	var dir := andar.normalized() if andar.length()>.24 else d.normalized()
	f.rotation.y = rotate_toward(f.rotation.y,atan2(dir.x,dir.z),dt*6.7)
	if andar.length()>.24:
		var vel := (2.68 if f==chefe else 2.12) if livre or vai_caju else 1.32
		f.position += dir*dt*vel
		f.passo += dt*vel
		f.pose("andar",fmod(f.passo/1.14,1.)*f.ap.get_animation("andar").length,dt)
	else: f.pose("parado",fmod(f.t,2.),dt)

func atualizar(f: Pirata,dt: float) -> void:
	f.t += dt
	f.espera -= dt
	var u := clampf(f.t/f.duracao,0.,1.)
	if f.estado not in ["aviso","derrota","aberto","formar"]: f.pintar(1.,.0)
	match f.estado:
		"popa":
			f.pose("parado",fmod(f.t,2.),dt)
			if grupo.slice(1).all(func(g): return g.estado=="ausente"):
				f.entrar("descer",1.15)
				a.entrar(a.ACORDAR)
				descida = f.position
				foco = f
		"descer":
			f.position = descida.lerp(Vector3(0,0,-3.4),u)+Vector3.UP*5.8*u*(1.-u)
			f.pose("duelo/Sword_Dash",u*.6,dt)
			if u>=1.:
				forte(f.position)
				f.entrar("livre")
				a.entrar(a.BUSCAR)
		"formar":
			if f.t<0.: return
			if not f.visible: _fumaca(f.position)
			f.show()
			f.pose("parado",u,dt)
			f.pintar(smoothstep(.04,.94,u),.19*sin(PI*u))
			if u>=1.: f.entrar("livre")
		"livre": buscar(f,dt)
		"aviso": preparar(f,u,dt)
		"recuo":
			f.pose("duelo/"+f.clip,f.corte+f.t,dt)
			if u>=1.:
				if f.combo>0: avisar(f,"sabre")
				else: f.entrar("livre")
		"tonto","derrota":
			var v := minf(1.,f.t/.58)
			if f.voo>0.:
				f.position = limite(f.origem+f.rumo*(2.32*v)+Vector3.UP*4.65*v*(1.-v))
				if v>=1. and not f.contato:
					f.contato = true
					anel(f.position,1.26)
					som.tocar("queda",.93)
					_peso(.04,.07)
			var derrota := f.estado=="derrota"
			f.pose("duelo/Hit_Knockback" if derrota or f.voo>0. else "duelo/Hit_Chest",minf(f.t,.69),dt)
			if derrota:
				f.pintar(1.-smoothstep(.48,.91,u),.61*sin(PI*u))
				if u>.42 and u<.9 and int(f.t*8.)!=int((f.t-dt)*8.):
					_fumaca(f.position)
					_particulas(f.position+Vector3.UP*.7,Color("8affed"),21,.035,true)
				if f==chefe and u>.68:
					cristal.show()
					cristal.position = f.position+Vector3.UP*(.83+.4*sin((u-.68)*PI/.32))
				if u>=1.:
					f.entrar("ausente")
					if f==chefe: a.entrar(a.PREMIO)
			elif u>=1.: f.entrar("livre")
		"aberto":
			a.avancar(dt)
			f.pose("duelo/Hit_Chest",minf(.25,f.t),dt)
			f.pintar(1.,.65,true)
			if u>=1. or a.vida==a.minimo:
				var avancou := a.vida==a.minimo
				a.levantar()
				f.entrar("levantar",.85)
				f.vez = 0 if avancou else f.vez
				if avancou and a.fase==2:
					f.entrar("ordem",1.28)
					isca = limite(CENTRO+(CENTRO-solo(menino.position)).normalized()*2.2,1.95)
					cercado = true
					som.tocar("caju",.9)
					for i in [1,3,4,5]:
						formar(grupo[i],limite(isca+Vector3.RIGHT.rotated(Vector3.UP,([1,3,4,5].find(i))*TAU/4.)*2.7),.12*i)
		"ordem","levantar":
			f.pose("duelo/Sword_Heavy_Combo",2.3+.16*u,dt)
			if u>=1.:
				f.entrar("livre")
				a.entrar(a.BUSCAR)


func afastar_carga(obj: Node3D) -> void:
	for f in grupo:
		if f.solido(): obj.position = separar(obj.position,f.position,.84)
	obj.position = limite(separar(obj.position,solo(menino.position),.69),.49)

func separar(p: Vector3, q: Vector3, raio: float) -> Vector3:
	var d := solo(p-q)
	if d.length()>=raio or absf(p.y-q.y)>1.55: return p
	return p+(d.normalized() if d.length()>.001 else Vector3.RIGHT)*(raio-d.length())

func espacamento() -> void:
	for k in 4:
		for f in grupo:
			if not f.solido(): continue
			for outro in grupo:
				if outro.slot>=f.slot: break
				if not outro.solido(): continue
				var v := (separar(f.position,outro.position,1.12)-f.position)*.5
				f.position += v
				outro.position -= v
			if saida<=0.:
				var v := separar(menino.position,f.position,1.04)-menino.position
				menino.position += v*.67
				f.position -= v*.33
			f.position = limite(f.position)
		if saida<=0. and menino.position.y>=-.1:
			var p := menino.position
			if not (p.x>4. and p.z>-5.91 and p.z< -4.09): menino.position = limite(p,.4)

func _mico(dt: float) -> void:
	var p := isca if cercado else limite(solo(menino.position)+eixo.cross(Vector3.UP)*.95+eixo*.35)
	var acao := "correr" if p.distance_to(caju.position)>.35 else "parado"
	var olha := chefe.position
	for f in grupo:
		if f.estado=="aviso":
			acao = "acenar"
			olha = f.alvo if f.golpe=="bruma" else f.position
			if f.atras: break
	if cercado:
		acao = "acenar"
		if menino.position.distance_to(isca)<1.55 and chefe.estado!="ordem":
			cercado = false
			resgates += 1
			som.tocar("caju",1.3)
			anel(isca,2.4)
			for f in grupo.slice(1):
				if f.solido(): atingir(f,1,true,true)
			if chefe.solido(): abrir()
	for f in grupo:
		if f.solido(): p = separar(p,f.position,.79)
	caju.position = caju.position.lerp(p,1.-exp(-dt*(4. if cercado else 12.)))
	caju.rotation.y = atan2(olha.x-caju.position.x,olha.z-caju.position.z)
	if macaco.current_animation!=acao: macaco.play(acao,.1)

func _cordas(dt: float) -> void:
	pedido -= dt
	if pedido>0. and saida<=0. and menino.position.distance_to(fim)<1.85:
		inicio = menino.position
		fim = Vector3(-fim.x,0,fim.z)
		pegou.clear()
		saida = 1.18
		pedido = 0.
		luta.largar()
		menino.set_physics_process(false)
		luta.an.set_process(false)
		luta.an.set_physics_process(false)
		luta.empunhar(&"maos")
		luta.ap.play("escalar",.09)
		som.tocar("passo")
	if saida>0.:
		saida = maxf(0.,saida-dt)
		var u := 1.-saida/1.18
		menino.position = inicio.lerp(fim,smoothstep(0.,1.,u))+Vector3.UP*.94*sin(PI*u)
		menino.angulo_frente = -signf(fim.x)*PI*.5
		menino.corpo.rotation.y = menino.angulo_frente
		menino.velocity = Vector3.ZERO
		for f in grupo:
			if f.solido() and not pegou.has(f) and f.position.distance_to(solo(menino.position))<1.38:
				pegou[f] = true
				atingir(f,2,true,true)
				pancadas += 1
		if saida<=0.:
			luta.largar()
			luta.empunhar(&"espada")
			anel(fim,1.)
	_esticar(corda,Vector3(0,6,-5.6),menino.position+Vector3.UP*1.14 if saida>0. else fim+Vector3.UP*.65)
	if cair>=0.:
		cair += dt
		verga.position.y = maxf(.14,4.8-8.5*cair*cair)
		if verga.position.y<=.15 and verga.visible:
			for f in grupo:
				if f.solido() and absf(f.position.z-NO.z)<1.58: atingir(f,4,true,true)
			forte(Vector3(0,.25,NO.z))
			for x in [-3,-1,1,3]: _particulas(Vector3(x,.18,NO.z),Color("e9ab65"),28,.09,false)
			verga.hide()

func _fim(dt: float) -> void:
	if a.estado==a.PREMIO:
		cristal.rotate_y(dt*2.7)
		cristal.position.y = .81+.12*sin(tempo*4.)
		if menino.position.distance_to(cristal.position)<1.56:
			cristal.hide()
			som.tocar("caju",1.5)
			_particulas(cristal.position,Color("81fff5"),36,.045,true)
			a.entrar(a.FIM)
	if a.estado!=a.FIM: return
	if fuga<0.:
		if menino.position.distance_to(CAIS)>1.35: return
		fuga = 0.
		inicio = menino.position
		luta.largar()
		menino.set_physics_process(false)
		luta.set_physics_process(false)
		luta.an.set_process(false)
		luta.an.set_physics_process(false)
		luta.ap.play("transpor")
	fuga += dt
	var u := smoothstep(0.,1.22,fuga)
	menino.position = inicio.lerp(barco.position+Vector3(-.84,1.05,.46),u)+Vector3.UP*sin(PI*u)
	caju.position = menino.position+Vector3(.58,0,.2)
	if fuga>1.22 and amarra.visible and Input.is_action_just_pressed("atacar"):
		amarra.hide()
		som.tocar("aco")
		fuga = 1.23
		if not perdas:
			perdas = true
			_particulas(menino.position+Vector3.UP,Color("ffc347"),55,.064,true)
	if not amarra.visible:
		barco.position.z -= dt*minf(4.,(fuga-1.23)*2.)
		for saco in sacos:
			saco.position += Vector3(dt*2.9,-dt*maxf(0.,fuga-2.)*4.,0)
			if saco.position.y<-.42: saco.hide()
		if fuga>=3.65 and fuga-dt<3.65: fuga_concluida.emit()

func _physics_process(dt: float) -> void:
	if painel.menu.visible: return
	if nocaute>0.:
		nocaute -= dt
		if nocaute<=0.: reiniciar()
		return
	_voo(dt)
	if saida<=0. and not arremessos.mao and luta.arma!=&"espada": luta.empunhar(&"espada")
	defesa -= dt
	rolo -= dt
	invulneravel -= dt
	if Input.is_action_just_pressed("escudo"): defesa = .4 if a.calmo else .23
	clarao = maxf(0.,clarao-dt)
	tremor *= exp(-dt*12.)
	lento -= dt
	relogio -= dt
	mare.ambiente.background_energy_multiplier = 1.+.62*clampf(relogio*3.,0.,1.)
	mare.sol.light_color = Color("91baff").lerp(Color("71fff9"),clampf(relogio*3.,0.,1.))
	if luta.acao=="pesado" and not luta._recolhe:
		menino.corpo.rotation.y = menino.angulo_frente+TAU*smoothstep(.72,1.9,luta._t)
	if fuga<0.:
		if pausa_hit>0.: pausa_hit -= dt
		elif relogio<=0.:
			var passo := dt*(.28 if lento>0. else 1.)
			tempo += passo
			tranca -= passo
			mare.rotation.z = .032*sin(tempo*.94)
			mare.position.y = -3.65+.14*sin(tempo*1.42)
			mare.agua.set_shader_parameter("segundo",tempo)
			mare.alto.set_shader_parameter("uTime",tempo)
			neblina.set_shader_parameter("tempo",tempo)
			for i in nevoa.size():
				nevoa[i].position.y = -.54+.78*smoothstep(.0,1.45,tempo)+.13*sin(tempo+i)
				nevoa[i].position.x = 3.92*sin(i*14.)+.57*sin(i+tempo*.32)
			for f in grupo:
				if f.estado!="ausente":
					atualizar(f,passo)
					f.rastro()
			pico = maxi(pico,ocupados())
		arremessos.atualizar(dt)
		_cordas(dt)
		espacamento()
		_mico(dt)
		if menino.position.y< -1. or menino.position.x>5.28:
			quedas += 1
			menino.position = Vector3(2.42,.09,-5.)
			menino.velocity = Vector3.ZERO
			ferido(Vector3.LEFT,1)
			menino.reset_physics_interpolation()
	_fim(dt)
	_camera(dt)
	_ajuda()

func _camera(dt: float) -> void:
	foco_t -= dt
	if foco_t<=0. or not foco or not foco.solido(): foco = escolher()
	var alvo := CENTRO
	if saida>0.: alvo = menino.position+Vector3.BACK*3.
	elif cercado: alvo = isca
	elif foco: alvo = foco.position
	elif a.estado==a.PREMIO: alvo = cristal.position
	elif a.estado==a.FIM: alvo = CAIS if fuga<0. else barco.position
	elif chefe.estado=="descer": alvo = chefe.position
	var base := solo(menino.position)
	var d := base-solo(alvo)
	var k := 1.-exp(-dt*(4. if a.calmo else 6.))
	if d.length()>.48 and tempo>2.65 and fuga<0.:
		var delta := eixo.signed_angle_to(d.normalized(),Vector3.UP)
		eixo = eixo.rotated(Vector3.UP,clampf(delta*k,-dt*3.1,dt*3.1)).normalized()
	var h := maxf(0.,menino.position.y)
	var recuo := 1.-smoothstep(2.4,4.7,d.length())
	var mira_cam := base-eixo*minf(2.5,d.length()*.42)+Vector3.UP*(.99+h*.54)
	lado_camera = lerpf(lado_camera,1. if cercado or saida>0. else 0.,k)
	var pos := base+eixo.rotated(Vector3.UP,.22)*(3.42+recuo*.81+h*.47)+Vector3.UP*(2.08+h*1.33)
	pos.y += lado_camera*1.28
	if cair>=0. and cair<1.12:
		var seguir := smoothstep(0.,.26,cair)*(1.-smoothstep(.59,1.12,cair))
		mira_cam.y += 1.27*seguir
		pos += eixo*.72*seguir
	if tempo<2.65: mira_cam.y += .54*(1.-smoothstep(1.75,2.65,tempo))
	if fuga>=0.:
		pos = barco.position+Vector3(4.,5.4,5.6)
		mira_cam = menino.position+Vector3.UP*.84
	if fuga<0. and not painel.menu.visible and orbita.atualizar(menino,dt,5.25):
		pos = cam.global_position
	else:
		cam.look_at_from_position(pos,mira_cam)
	for m in [$Anteparas,$Tombadilho,$Jantar,$Saida]: m.visible = pos.z<-.12 or pos.y>4.4
	$Mastros.visible = pos.distance_to(Vector3(0,2.,-12.12))>4.5 or pos.z> -11.78
	barco.visible = pos.x<5.12 or fuga>=0.
	for ator: Node3D in sombras:
		var sombra: MeshInstance3D = sombras[ator]
		sombra.visible = ator.visible and ator.position.y<1.6 and ator.position.y>-.15 and fuga<0.
		sombra.position = solo(ator.position)+Vector3.UP*(.035 if absf(ator.position.x)<1.1 and absf(ator.position.z+8.84)<.76 else .009)
		sombra.transparency = smoothstep(.08,1.6,ator.position.y)
	for objeto in ornamentos:
		var ponto := objeto.position+Vector3.UP*.48
		objeto.visible = ponto.distance_to(Geometry3D.get_closest_point_to_segment(ponto,pos,menino.position+Vector3.UP*.78))>.94
		if objeto.position.z> -1.: objeto.visible = objeto.visible and $Anteparas.visible
	$Escadas.visible = $Anteparas.visible
	for poste in lanternas:
		poste.visible = solo(poste.position-pos).length()>2.56 and poste.position.distance_to(Geometry3D.get_closest_point_to_segment(poste.position,pos,menino.position+Vector3.UP*.86))>.55
	for cabo in [tirante,corda]:
		cabo.visible = (cabo!=tirante or cair<0.) and (saida>0. or solo(cabo.position-pos).length()>1.95)
	cam.rotation.z = .023*sin(tempo*.94)
	cam.v_offset = tremor*sin(tempo*111.+pausa_hit*94.)
	for obj in objetos:
		var meio := obj.position+Vector3.UP*.31
		var linha := Geometry3D.get_closest_point_to_segment(meio,pos,menino.position+Vector3.UP*.78)
		var fade := 0. if obj==arremessos.mao else 1.-smoothstep(.64,1.03,meio.distance_to(linha))
		for m in obj.get_meta("malhas"): m.transparency = fade
		if obj.get_meta("tipo")=="barril": obj.get_child(-1).visible = fade<.5

func _ajuda() -> void:
	recado = ""
	if saida<=0. and menino.position.distance_to(fim)<1.38 and corda.visible: recado = ("↑" if painel.comando else "T")+"  •  Balançar"
	if cair<0. and menino.position.distance_to(NO)<1.5: recado = ("X" if painel.comando else "E")+"  •  Cortar"
	for f in grupo:
		if f.estado=="aviso" and f.golpe=="barril": recado = ("LB" if painel.comando else "Q")+"  •  Rebata o barril na hora!"
		if f.estado=="aviso" and f.atras: recado = "Caju   •   Atrás de você!"
	if lento>0.: recado = "Contra-ataque!"
	if cercado: recado = "Vá buscar Caju!"
	if a.estado==a.ABERTO: recado = "Ataque o coração!" + ("" if usado else ("    Y" if painel.comando else "    H")+"  •  Relógio")
	if a.estado==a.PREMIO: recado = "Pegue o cristal"
	if a.estado==a.FIM:
		recado = "Leve Caju ao barco pela abertura na borda"
		if fuga>=0.: recado = ("X" if painel.comando else "E")+"  •  Soltar a corda" if amarra.visible else "A salvo com Caju"
	if vida==0: recado = "Respire e tente de novo"
	painel.queue_redraw()
