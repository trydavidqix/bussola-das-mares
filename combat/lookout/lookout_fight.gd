extends "res://combat/group_fight.gd"
signal fuga_concluida
const Jogo = preload("res://world/game.gd")
const Guarda = preload("res://combat/lookout/guard.gd")
const CENTRO := Vector3.ZERO
const CABO := Vector3(-3,2.4,-6.6)
const NO := Vector3(7.6,0,-2)
const CAIS := Vector3(9,0,-2)
const ELENCO := ["oficial","escudo","escudo","lanca","corneta","lanca","escudo","lanca"]
var vigia := preload("res://combat/lookout/watch.gd").new()
var mare := preload("res://combat/ship/tide.gd").new()

var arremessos := preload("res://combat/lookout/cargo.gd").new()
var objetos: Array[Node3D] = []
var cam := Camera3D.new()
var som := preload("res://combat/rocks/sound.gd").new()
var painel := preload("res://combat/lookout/panel.gd").new()
var caju: Node3D = preload("res://combat/caju.gd").criar()
var macaco: AnimationPlayer
var cristal: MeshInstance3D
var grupo: Array[Guarda] = []
var chefe: Guarda
var foco: Guarda
# O som compartilhado das Rochas consulta a origem dos impactos.
var fera: Node3D:
	get: return foco if foco and foco.visible else chefe
var eixo := Vector3.BACK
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
var concluido := false
var corda: MeshInstance3D
var verga: MeshInstance3D
var pedido := 0.
var inicio := Vector3.ZERO
var ataques := 0
var sem_aviso := 0
var quedas := 0
var aparos := 0
var pico := 0
var foco_t := 0.
var sombras := {}
var pegou := {}
var lado_camera := 0.

func solo(p: Vector3) -> Vector3:
	return Vector3(p.x,vigia.altura(p),p.z)

func _ready() -> void:
	add_child(mare)
	vigia.montar(self)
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
	SomDaCena.lugar("mar_praia")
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
	var camada := CanvasLayer.new()
	camada.layer = 10
	add_child(camada)
	camada.add_child(painel)
	painel.ligar(self)
	var oclusao := [luta.pecas[&"escudo"]]
	for f in grupo:
		if f.escudo:
			oclusao.append_array([f.ator._visual,f.escudo,f.capacete,f.arma])
	luta.preparar_materiais(self,objetos,_quebrar_telhas,null,oclusao)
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
		if not usado and alarme and a.estado<a.DERROTA:
			romper()
			relogio = 1.65
			usado = true

var clarao := 0.
func forte(p: Vector3, bomba := false) -> void:
	anel(solo(p),2. if bomba else 1.)
	if not a.calmo: clarao = .095
	_peso(.077,.16)
	_particulas(p,Color("ffb034" if bomba else "ffeb94"),105 if bomba else 42,.043,true)
	if chefe.estado!="ceder": _particulas(p,Color("765845"),44,.086,false)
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


func _quebrar_telhas(p: Vector3) -> void:
	for i in 4:
		var pintor := preload("res://world/village/painter.gd").new()
		pintor.torto = 0.
		var c: String = pintor.BARRO[i]
		var ultimo := Vector3.ZERO
		var borda := Vector3.ZERO
		for k in 8:
			var ang := .12+i*.22+k*(.22+.025*i)
			var inicio := Vector3(.146*cos(ang),.102*sin(ang)-.06,-.12)
			var fim := inicio+Vector3(0,0,.16+.027*i+.047*sin(k*3.4+i))
			if k>0:
				pintor.dupla([ultimo,inicio,fim,borda],c)
				pintor.dupla([borda,fim,fim-Vector3.UP*.021,borda-Vector3.UP*.021],"faa462")
			ultimo = inicio
			borda = fim
		var cacos := CPUParticles3D.new()
		cacos.mesh = pintor.malha()
		cacos.amount = 14
		cacos.lifetime = 1.05
		cacos.one_shot = true
		cacos.explosiveness = 1.
		cacos.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		cacos.emission_box_extents = Vector3(1.7,.06,1.22)
		cacos.direction = Vector3.UP
		cacos.spread = 83.
		cacos.gravity = Vector3.DOWN*15.
		cacos.initial_velocity_min = 1.7
		cacos.initial_velocity_max = 5.2
		cacos.angular_velocity_min = -620.
		cacos.angular_velocity_max = 620.
		cacos.scale_amount_min = .55
		cacos.position = p
		add_child(cacos)
		cacos.finished.connect(cacos.queue_free)
	var po := CPUParticles3D.new()
	var grao := SphereMesh.new()
	grao.radial_segments = 6
	grao.rings = 3
	grao.radius = .067
	grao.height = .085
	var barro := _tinta(Color("eeb684"),false)
	barro.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	barro.vertex_color_use_as_albedo = true
	grao.material = barro
	po.mesh = grao
	po.color_ramp = Gradient.new()
	po.color_ramp.colors = PackedColorArray([Color(1,1,1,.38),Color(1,1,1,0)])
	po.amount = 125
	po.lifetime = .86
	po.one_shot = true
	po.explosiveness = .92
	po.spread = 86.
	po.direction = Vector3.UP
	po.initial_velocity_max = 3.2
	po.scale_amount_min = .17
	po.gravity = Vector3(.48,-2.1,0)
	po.position = p
	add_child(po)
	po.finished.connect(po.queue_free)


func _elenco() -> void:
	for par in ELENCO:
		var f := Guarda.new()
		add_child(f)
		f.slot = grupo.size()
		f.criar(par+str(f.slot),par,luta.esq)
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
	var tinta := vigia.pintar(preload("res://combat/ship/rope.gdshader"))
	tinta.set_shader_parameter("madeira",r>.07)
	tinta.set_shader_parameter("lenco",p==NO)
	m.material_override = tinta
	tubo.rings = 136 if r<.07 else 1
	add_child(m)
	_esticar(m,p,q)
	return m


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
	menino.position = Vector3(0,.04,8)
	menino.angulo_frente = 0.
	caju.position = menino.position+Vector3.RIGHT
	vida = 10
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
	eixo = Vector3.BACK
	foco = null
	concluido = false
	pedido = 0.
	tranca = 2.85
	cristal.hide()
	_inicio()
	for filho in get_children():
		if filho is CPUParticles3D: filho.queue_free()
	_camera(1.)
	reset_physics_interpolation()

func escolher() -> Guarda:
	var dir := luta._rumo()
	if a.calmo and dir==Vector3.ZERO and chefe.estado=="aberto": return chefe
	var melhor := INF
	var alvo: Guarda
	for f in grupo:
		if not f.solido(): continue
		var d := (f.position-menino.position).slide(Vector3.UP)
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
			var d := (menino.position-f.position).slide(Vector3.UP).normalized()
			luta._dir = d.rotated(Vector3.UP,2.52 if a.calmo else 1.15)
			menino.angulo_frente = atan2(-luta._dir.x,-luta._dir.z)
		return
	if a.calmo and nome in ["corte1","corte2","corte3"] and luta._rumo()==Vector3.ZERO:
		var meta := (cristal.position if a.estado==a.PREMIO else (f.position if f else menino.position))
		if (meta-menino.position).slide(Vector3.UP).length()>1.86 or a.estado==a.PREMIO:
			luta._dir = (meta-menino.position).slide(Vector3.UP).normalized()
			menino.angulo_frente = atan2(-luta._dir.x,-luta._dir.z)
			return
	if nome=="queda": menino.velocity.y = -maxf(2.,menino.position.y/.4)
	if not f: return
	if nome in ["arremesso","corte1","corte2","corte3","pesado","queda","estocada","aparar","tombo"]:
		var d := (f.position-menino.position).slide(Vector3.UP)
		if d.length()<6. or nome=="arremesso":
			luta._dir = d.normalized()
			menino.angulo_frente = atan2(-d.x,-d.z)
			foco = f
			foco_t = .45

func ocupados() -> int:
	var total := 0
	for f in grupo:
		if f.estado=="aviso": total += 1
	return total


func separar(p: Vector3, q: Vector3, raio: float) -> Vector3:
	var d := (p-q).slide(Vector3.UP)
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
	mare.sol.light_color = Color("ffe1af").lerp(Color("71fff9"),clampf(relogio*3.,0.,1.))
	if luta.acao=="pesado" and not luta._recolhe:
		menino.corpo.rotation.y = menino.angulo_frente+TAU*smoothstep(.72,1.9,luta._t)
	if pausa_hit>0.: pausa_hit -= dt
	elif relogio<=0.:
		var passo := dt*(.28 if lento>0. else 1.)
		tempo += passo
		tranca -= passo
		mare.agua.set_shader_parameter("segundo",tempo)
		mare.alto.set_shader_parameter("uTime",tempo)
		_direcao(passo)
		for f in grupo:
			if f.estado!="ausente":
				atualizar(f,passo)
				f.rastro()
		pico = maxi(pico,ocupados())
	arremessos.atualizar(dt)
	_cordas(dt)
	espacamento()
	_mico(dt)
	if menino.position.y< -2.2:
		quedas += 1
		menino.position = Vector3(0,.09,4.)
		menino.velocity = Vector3.ZERO
		ferido(Vector3.LEFT,1)
		menino.reset_physics_interpolation()
	_fim(dt)
	_camera(dt)
	_ajuda()

func _oclusao(olho: Vector3, centro: Vector3, raio: float) -> float:
	var frente := (olho-menino.position).slide(Vector3.UP).normalized()
	var mergulho := luta.acao==&"queda"
	var margem := .94 if mergulho else .33
	var peso := 0.
	for alvo: Vector3 in [menino.position+Vector3.UP*.3,menino.position+Vector3.UP*.85,cabeca_visivel]:
		var antes := frente.dot(centro-alvo)
		var d := centro.distance_to(Geometry3D.get_closest_point_to_segment(centro,olho,alvo))
		if mergulho: d = (centro-alvo).slide(Vector3.UP).length()
		peso = maxf(peso,smoothstep(-margem-.38,-margem,antes)*(1.-smoothstep(raio,raio+.26,d)))
	return .97*peso

var cabeca_visivel: Vector3

func _camera(dt: float) -> void:
	foco_t -= dt
	if foco_t<=0. or not foco or not foco.solido(): foco = escolher()
	var alvo := CENTRO
	if saida>0.: alvo = menino.position+Vector3.BACK*3.
	elif chefe.estado in ["subir","ceder","fugir","descer"]: alvo = chefe.position
	elif foco: alvo = foco.position
	elif a.estado==a.PREMIO: alvo = cristal.position
	elif a.estado==a.FIM: alvo = CAIS
	var base := solo(menino.position)
	var d := (base-alvo).slide(Vector3.UP)
	var k := 1.-exp(-dt*(4. if a.calmo else 6.))
	if d.length()>.48 and (alarme or silenciosos>0):
		var delta := eixo.signed_angle_to(d.normalized(),Vector3.UP)
		eixo = eixo.rotated(Vector3.UP,clampf(delta*k,-dt*3.1,dt*3.1)).normalized()
	var h := maxf(0.,menino.position.y-base.y)
	var recuo := 1.-smoothstep(2.4,4.7,d.length())
	var mira_cam := base-eixo*minf(2.5,d.length()*.42)+Vector3.UP*(1.09+h*.54+clampf((alvo.y-base.y)*.45,-1.,2.))
	lado_camera = lerpf(lado_camera,1. if concluido or saida>0. else 0.,k)
	var pos := base+eixo.rotated(Vector3.UP,.22)*(3.42+recuo*.81+h*.47)+Vector3.UP*(2.08+h*1.33)
	pos.y += lado_camera*1.28
	pos += (pos-mira_cam).normalized()*.86
	if tempo<2.65: mira_cam.y += .54*(1.-smoothstep(1.75,2.65,tempo))
	# O enquadramento acompanha a descida, o alvo da carroça e a telha.
	if saida>0.:
		var ponto := menino.position
		pos = ponto+Vector3(3.55,2.1,-2.14)
		mira_cam = ponto+Vector3(-.25,.78,.85)
	elif carro>=0. and carro<1.98 and menino.position.distance_to(vigia.CARRO)<3.:
		var centro := vigia.carro.position
		var u := smoothstep(.0,.32,carro)*(1.-smoothstep(1.72,1.98,carro))
		pos = pos.lerp(centro+Vector3(-.79,4.91,-4.55),u)
		mira_cam = mira_cam.lerp(centro+Vector3(0,.61,.8),u)
	elif chefe.estado in ["subir","ceder"]:
		var u := smoothstep(.0,.9,chefe.t) if chefe.estado=="subir" else 1.
		pos = pos.lerp(Vector3(3.35,6.43,-5.37),u)
		mira_cam = mira_cam.lerp(chefe.position+Vector3.UP*.81,u)
	elif chefe.estado=="fugir" and chefe.position.x<10.4:
		var u := smoothstep(.0,.67,chefe.t)
		pos = Vector3(3.35,6.43,-5.37).lerp(chefe.position+Vector3(-3.41,3.38,4.).lerp(Vector3(-3.71,2.51,.64),smoothstep(5.5,8.35,chefe.position.x)),u)
		mira_cam = chefe.position+Vector3.UP*.86
	# Durante a descida, manter o menino e os avisos no quadro com o oficial.
	if chefe.estado=="descer" and saida<=0.:
		var alto := smoothstep(.5,4.8,chefe.position.y-base.y)
		pos += eixo.rotated(Vector3.UP,.22)*2.65*alto
		mira_cam.y -= .35*alto
	var jogavel := saida<=0. and (carro<0. or carro>=1.98) and chefe.estado not in ["subir","ceder","fugir"]
	if jogavel and not painel.menu.visible and orbita.atualizar(menino,dt,5.25):
		pos = cam.position
		mira_cam = menino.position+Vector3.UP*.83
		vigia.enquadrar(pos,mira_cam)
	else:
		pos = vigia.enquadrar(pos,mira_cam)
		if jogavel:
			# Ao cair da borda, o piso da arena deixa de ser a referência.
			# Reservar a margem inferior do quadro para os pés sem virar o rumo.
			var frente := (mira_cam-pos).slide(Vector3.UP)
			var fundo := maxf(.1,frente.normalized().dot(menino.position-pos))
			var queda := atan2(pos.y-menino.position.y,fundo)-deg_to_rad(cam.fov*.43)
			mira_cam.y = minf(mira_cam.y,pos.y-frente.length()*tan(queda))
		cam.look_at_from_position(pos,mira_cam)
	var visada := Geometry3D.get_closest_point_to_segment(Vector3(0,4.8,-6.43),pos,mira_cam)
	verga.visible = solta<1.33 and not (absf(visada.x)<3.66 and absf(visada.y-4.8)<.56 and absf(visada.z+6.43)<.6)
	if chefe.estado in ["ceder","subir","fugir"] or saida>0.: verga.visible = false
	for ator: Node3D in sombras:
		var sombra: MeshInstance3D = sombras[ator]
		sombra.visible = ator.visible and ator.position.y-solo(ator.position).y<1.6 and ator.position.y>-.15
		sombra.position = solo(ator.position)+Vector3.UP*(.035 if absf(ator.position.x)<1.1 and absf(ator.position.z+8.84)<.76 else .009)
		sombra.transparency = smoothstep(.08,1.6,ator.position.y-solo(ator.position).y)
	vigia.vento(cam,tempo)
	cabeca_visivel = luta.esq.to_global(luta.esq.get_bone_global_pose(luta.esq.find_bone("Head")).origin)
	# Ao girar no mergulho, o proprio braco cruza a linha da camera.
	var defesa_visual := luta.pecas[&"escudo"] as MeshInstance3D
	var centro_escudo := defesa_visual.to_global(defesa_visual.mesh.get_aabb().get_center())
	var linha_rosto := Geometry3D.get_closest_point_to_segment(centro_escudo,pos,cabeca_visivel)
	defesa_visual.transparency = .91*(1.-smoothstep(.26,.46,centro_escudo.distance_to(linha_rosto))) if luta.acao==&"queda" else 0.
	for f in grupo:
		if not f.visible or not f.escudo: continue
		var corpo := _oclusao(pos,f.position+Vector3.UP*1.04,.53)
		var broquel := _oclusao(pos,f.escudo.global_position,.74)
		f.ator._visual.transparency = corpo
		(f.escudo as MeshInstance3D).transparency = broquel
		(f.capacete as MeshInstance3D).transparency = corpo
		f.arma.transparency = corpo
	cam.v_offset = tremor*sin(tempo*111.+pausa_hit*94.)
	for obj in objetos:
		var meio := obj.position+Vector3.UP*.31
		var linha := Geometry3D.get_closest_point_to_segment(meio,pos,menino.position+Vector3.UP*.78)
		var fade := 0. if obj==arremessos.mao else 1.-smoothstep(.64,1.03,meio.distance_to(linha))
		for m in obj.get_meta("malhas"): m.transparency = fade
		if obj.get_meta("tipo")=="barril": obj.get_child(-1).visible = fade<.5


var alarme := false
var silenciosos := 0
var parede := 0.
var carro := -1.
var solta := -1.
var ajuda_caju := 0.
var alvo_caju: Guarda
var reforcos := 0
var soltou := {}
var finais := 0
var abriu := false

func _inicio() -> void:
	alarme = false
	silenciosos = 0
	reforcos = 0
	parede = 0.
	carro = -1.
	solta = -1.
	abriu = false
	for item in soltou.values(): item.queue_free()
	soltou.clear()
	ajuda_caju = 0.
	alvo_caju = null
	orbita.zerar()
	tranca = 0.
	pegou.clear()
	vigia.roldana.hide()
	vigia.carro.position = vigia.CARRO
	vigia.carro.rotation.x = 0.
	vigia.carro.show()
	vigia.corrente.show()
	vigia.grade.position.y = 0.
	vigia.telhas.position = vigia.TELHA
	vigia.telhas.rotation = Vector3.ZERO
	vigia.telhas.show()
	vigia.topo.disabled = false
	corda.show()
	verga.show()
	verga.position.y = 4.8
	for f in grupo:
		f.entrar("ausente")
		f.arma.visible = f.tipo in ["oficial","escudo"]
		f.vez = 0
		f.combo = 0
		f.espera = 0.
		f.cego = 0.
		f.ator.rotation = Vector3.ZERO
		f.ator.position = Vector3.ZERO
		f.sinal(0.)
		if f.capacete.get_parent()==self:
			f.capacete.reparent(f.ator.esqueleto.get_node("CabecaElmo"),false)
			f.capacete.transform = Transform3D(Basis.IDENTITY,f.base)
		f.capacete.get_parent().name = "CabecaElmo"
		f.capacete.show()
	chefe.position = vigia.TELHA
	chefe.entrar("vigia")
	chefe.pose("parado",0.,.01)
	for i in [1,2]:
		var f := grupo[i]
		f.entrar("ronda")
		f.vida = 2
		f.position = Vector3((i*2-3)*1.62,0,3.8)
		f.rotation.y = PI

func _chamar(f: Guarda,p: Vector3) -> void:
	f.vida = 2 if f.tipo!="corneta" else 1
	f.position = solo(p)
	f.entrar("livre")
	f.espera = .45
	f.rotation.y = 0.
	f.reset_physics_interpolation()

func alerta() -> void:
	if alarme: return
	alarme = true
	tranca = .74
	for i in [1,2]:
		if grupo[i].estado=="ronda": grupo[i].entrar("livre")
	_chamar(grupo[3],Vector3(-2,0,-2))
	_chamar(grupo[4],Vector3(2,0,-4))
	if silenciosos>0: _chamar(grupo[6],Vector3(1,0,-1))
	parede = 4.4
	som.tocar("aco")

func vivos() -> int:
	var n := 0
	for f in grupo:
		if f!=chefe and f.solido(): n += 1
	return n

func romper() -> void:
	if parede<=0.: return
	parede = 0.
	for f in grupo:
		if f.tipo=="escudo" and f.solido():
			f.entrar("tonto",1.58)
			anel(f.position,1.3)

func _espada(p: Vector3, frente: Vector3, alcance: float, forca: float) -> void:
	if vida<=0 or luta.acao=="aparar": return
	var ar := luta.acao=="queda"
	if ar: romper()
	for f in grupo:
		if not f.solido(): continue
		var d := f.position-p
		if absf(d.y)>1.94 or d.slide(Vector3.UP).length()>alcance+(.97 if ar else .58): continue
		if forca<1.8 and d.normalized().dot(frente)<.09: continue
		if f.estado=="ronda" and (ar or menino.agachado or Input.is_action_pressed("agachar") or absf(p.x+3.)<1.25):
			silenciosos += 1
			atingir(f,4,false,true)
			if silenciosos==2: alerta()
		else:
			alerta()
			atingir(f,3 if ar or d.y<-.6 else (2 if forca>=1.55 else 1),forca>=1.8,lento>0. or ar)
		luta.pesar(pausa_hit)
	if ar: forte(p)

func abrir() -> void:
	if a.estado in [a.ABERTO,a.ERGUER] or a.estado>=a.DERROTA: return
	a.tombar()
	a.entrar(a.ABERTO,3.8)
	chefe.entrar("aberto",3.8)
	som.tocar("aco")
	anel(chefe.position,1.54)

func atingir(f: Guarda,dano: int,pesado: bool,rompe: bool) -> void:
	if not f.solido(): return
	var dir := (f.position-menino.position).slide(Vector3.UP).normalized()
	var p := f.position+Vector3.UP
	var costas := f.basis.z.dot(dir)>.08
	var trava := f.tipo=="escudo" and not (rompe or pesado or costas or f.estado in ["recuo","tonto"] or f.cego>0.)
	if f==chefe:
		if f.estado=="aberto":
			if a.ferir(dano) and a.vida==0:
				f.entrar("subir",1.64)
				f.origem = f.position
				relogio = 0.
				for g in grupo:
					if g!=f and g.solido(): tombar(g,dir)
		elif f.estado in ["ordem","levantar"]: return
		elif rompe or costas or f.estado=="recuo" or (a.calmo and pesado): abrir()
		else:
			trava = true
			if f.estado=="livre" and ocupados()<(1 if a.calmo else 2): avisar(f,"resposta")
	elif not trava:
		f.vida -= dano
		if f.vida<=0: tombar(f,dir)
		else:
			f.entrar("tonto",1.1 if pesado else .39)
			f.espera = .53
	elif a.calmo:
		f.combo += 1
		if f.combo>=2:
			f.entrar("tonto",1.8)
			f.combo = 0
	_peso(.077 if pesado else .052,.115 if pesado else .048)
	som.tocar("aco" if trava else "pedra",randf_range(.9,1.12))
	_particulas(p,Color("ffd05b" if trava else "fff4c2"),26,.035,true)
	if pesado: forte(p)

func tombar(f: Guarda,dir: Vector3) -> void:
	f.entrar("derrota",1.94)
	f.rumo = dir
	f.origem = f.position
	f.alvo = f.position+dir*1.65
	if f.capacete.get_parent()!=self: f.capacete.reparent(self)
	f.rebate = f.capacete.position
	f.vida = 0

func avisar(f: Guarda,golpe: String) -> void:
	var dur := .93
	f.clip = "Sword_Regular_A"
	f.corte = .17
	match golpe:
		"lanca":
			dur = 1.16
			f.clip = "Sword_Dash"
			f.corte = .24
		"corneta":
			dur = 3.4
			f.clip = "Sword_Block"
		"finta":
			dur = 1.43
			f.clip = "Sword_Regular_B"
			f.corte = .24
		"resposta": dur = .64
		"oficial": dur = .78
	f.golpe = golpe
	f.entrar("aviso",dur*(2. if a.calmo else 1.))
	f.origem = f.position
	f.alvo = menino.position
	f.rumo = (f.alvo-f.position).slide(Vector3.UP).normalized()
	f.rotation.y = atan2(f.rumo.x,f.rumo.z)
	f.marca.show()
	var r := 1.8 if golpe=="lanca" else 1.12
	f.marca.position = solo(f.position+f.rumo*(0. if golpe=="corneta" else r))+Vector3.UP*.096
	f.marca.basis = f.basis.scaled_local(Vector3(.73 if golpe=="lanca" else r,1,r))
	f.atras = (f.position-menino.position).dot(eixo)>0.
	som.tocar("caju" if f.atras else "aco",1.12,-9.)
	tranca = .48

func acertar(f: Guarda) -> void:
	if f.aviso<.36: return
	if not f.marca.visible or not painel.visible:
		sem_aviso += 1
		return
	ataques += 1
	if f.golpe=="corneta":
		if vivos()<5:
			for g in grupo.slice(5):
				if g.estado=="ausente":
					_chamar(g,Vector3(7,0,-2))
					reforcos += 1
					break
		anel(f.position,2.)
		f.vez += 1
		f.entrar("livre")
		f.espera = 3.
		return
	var d := menino.position-f.position
	var ponta := f.golpe=="lanca"
	var dentro := d.slide(Vector3.UP).length()<(3.7 if ponta else 2.45) and absf(d.y)<1.4 and d.dot(f.rumo)>-.1
	if ponta: dentro = dentro and absf(d.dot(f.basis.x))<.87 and d.length()>.78
	som.tocar("aco",1.2)
	f.entrar("recuo",1.48 if f==chefe else .97)
	f.espera = 1.68
	if not dentro or saida>0.: return
	if defesa>0.:
		aparos += 1
		som.tocar("aparar")
		luta.comecar(&"aparar")
		if f==chefe: abrir()
		else: atingir(f,2,true,true)
	elif rolo>0.:
		if rolo>.22: lento = .72
	elif invulneravel<=0.:
		if luta.guarda>.55 and not luta.ocupado(): som.tocar("aco",.68)
		else: ferido(f.rumo,1 if a.calmo else 2)

func _andar(f: Guarda,alvo: Vector3,vel: float,dt: float) -> void:
	var d := (alvo-f.position).slide(Vector3.UP)
	if d.length()<.11:
		f.pose("parado",fmod(f.t,2.),dt)
		return
	f.rotation.y = rotate_toward(f.rotation.y,atan2(d.x,d.z),dt*6.7)
	f.position += d.normalized()*minf(vel*dt,d.length())
	f.passo += dt*vel
	var nome := "andar" if vel<3. else "correr"
	f.pose(nome,fmod(f.passo/(1.06 if vel<3. else 2.2),1.)*f.ap.get_animation(nome).length,dt)

func buscar(f: Guarda,dt: float) -> void:
	var p := menino.position
	var d := p-f.position
	var livre := ocupados()<(1 if a.calmo else 2) and tranca<=0. and f.espera<=0.
	var corneta := f.tipo=="corneta" and f.vez<1 and not a.calmo
	var junto := f.tipo=="escudo" and parede>0. and d.length()>1.95
	if livre and (corneta or d.length()<(3.48 if f.tipo=="lanca" else 1.91) and absf(d.y)<1.):
		if f==chefe:
			avisar(f,"finta" if f.vez%2==0 else "oficial")
			f.vez += 1
		else: avisar(f,"escudo" if f.tipo=="corneta" and not corneta else f.tipo)
		return
	if corneta: p = Vector3(1,0,-4.)
	elif junto: p += Vector3.RIGHT*(.59 if f.slot%2 else -.59)
	elif not livre: p += Vector3.RIGHT.rotated(Vector3.UP,f.slot*1.58+tempo*.49)*2.29
	if f.position.z> -6. and p.z< -6. and absf(f.position.x)<4.8:
		p = Vector3(6 if f.position.x>0 else -6,0,.4)
	elif f.position.z> -6. and p.z< -6.: p.x = 6 if f.position.x>0 else -6
	if p.z< -8.5 and p.y>=4. and f.position.y<4.5:
		if f.position.z< -6. and f.position.z> -8.5: p = Vector3(-7.3,2.4,-9.6)
		elif f.position.z< -8.5: p.z = -10
	_andar(f,p,3.44 if f==chefe else (1.66 if junto or not livre else 2.31),dt)
	if junto: f.rotation.y = atan2(d.x,d.z)

func _direcao(dt: float) -> void:
	parede -= dt
	if not alarme: return
	if chefe.estado=="vigia" and vivos()<=1:
		chefe.entrar("descer",1.24)
		chefe.origem = chefe.position
		chefe.alvo = solo(menino.position.move_toward(Vector3.ZERO,3.5))
		a.entrar(a.ACORDAR)
		foco = chefe
	if chefe.estado=="vigia" and parede< -6. and vivos()>=3: parede = 3.4

func atualizar(f: Guarda,dt: float) -> void:
	f.t += dt
	f.espera -= dt
	f.cego -= dt
	var u := clampf(f.t/f.duracao,0.,1.)
	f.sinal(u if f.estado=="aviso" else 0.)
	match f.estado:
		"vigia": f.pose("parado",fmod(f.t,2.),dt)
		"ronda":
			var d := menino.position-f.position
			var mato := absf(menino.position.x+3.)<1.27 and menino.position.z>2.
			if not mato and d.y<1.5 and d.length()<4.9 and d.dot(f.basis.z)>.4 or d.length()<2.62 and not (menino.agachado or mato or Input.is_action_pressed("agachar") or d.y>.5 or luta.acao=="queda"):
				alerta()
			else:
				f.position.z = 3.15+.65*cos(f.t*.74)
				f.pose("andar",fmod(f.t*.51,1.),dt)
		"livre": buscar(f,dt)
		"aviso":
			if f.golpe=="corneta" and int(f.t*2.)!=int((f.t-dt)*2.):
				anel(f.position,1.42)
			if f.golpe=="finta" and u<.48:
				f.pose("duelo/Sword_Regular_C",.37*sin(PI*u/.48),dt)
			else:
				var v := (u-.48)/.52 if f.golpe=="finta" else u
				f.pose("duelo/"+f.clip,f.corte*(.48*v+.52*smoothstep(.72,1.,v)),dt)
			if painel.visible and f.marca.visible and painel.get_viewport_rect().has_point(painel.indicado(f.position+Vector3.UP*2.15)): f.aviso += dt
			if u>=1.: acertar(f)
		"recuo":
			f.pose("duelo/"+f.clip,f.corte+f.t,dt)
			if u>=1.: f.entrar("livre")
		"tonto":
			f.pose("duelo/Hit_Chest",minf(f.t,.36),dt)
			if u>=1.: f.entrar("livre")
		"derrota":
			var v := minf(1.,f.t/.59)
			f.capacete.position = f.rebate.lerp(solo(f.alvo+f.rumo*.64)+Vector3.UP*.17,v)+Vector3.UP*3.9*v*(1.-v)
			f.capacete.rotation.x = v*9.
			f.pose("duelo/Hit_Knockback",minf(f.t,.62),dt)
			f.position = f.origem.lerp(solo(f.alvo),v)+Vector3.UP*3.4*v*(1.-v)
			f.ator.rotation.x = -1.43*smoothstep(.18,.61,f.t)*(1.-smoothstep(.59,.96,u))
			if v>=1. and not f.contato:
				f.contato = true
				som.tocar("queda",.88)
				anel(f.position,.93)
				_particulas(f.position,Color("af7944"),19,.062,false)
				_peso(.04,.065)
				if fora(f.alvo):
					f.entrar("borda",1.12)
					f.alvo = Vector3(clampf(f.position.x,-9.22,9.22),0,clampf(f.position.z,-11.72,9.7))
					f.ator.rotation.x = 0.
			elif u>=1.:
				f.ator.rotation.x = 0.
				f.entrar("sentar",.83)
				var item: MeshInstance3D = f.haste if f.haste else (f.sopro if f.sopro else f.arma)
				var largou := MeshInstance3D.new()
				largou.mesh = item.mesh
				largou.material_override = item.material_override
				add_child(largou)
				largou.position = f.position+f.basis.x*(-.51)+Vector3.UP*.085
				largou.rotation = Vector3(PI*.5 if not f.sopro else 0.,f.rotation.y,0.)
				soltou[f] = largou
		"borda":
			f.position = solo(f.alvo)+Vector3.UP*lerpf(-1.04,.0,smoothstep(.29,.98,u))
			f.pose("acenar",u,dt)
			if u>=1.: f.entrar("fugir")
		"sentar":
			f.pose("sentar",u*f.ap.get_animation("sentar").length,dt)
			f.arma.hide()
			if u>=1.: f.entrar("sentado")
		"sentado": f.pose("sentado",fmod(f.t,2.),dt)
		"descer","subir":
			var subir := f.estado=="subir"
			var fim_voo := vigia.TELHA if subir else f.alvo
			f.position = f.origem.lerp(fim_voo,u)+Vector3.UP*8.6*u*(1.-u)
			f.pose("duelo/Sword_Dash",u*.74,dt)
			if u>=1.:
				forte(f.position)
				if subir: f.entrar("ceder",1.4)
				else:
					f.entrar("livre")
					a.entrar(a.BUSCAR)
		"aberto":
			f.pose("duelo/Hit_Chest",minf(.31,f.t),dt)
			if a.vida==a.minimo or u>=1.:
				var avancou := a.vida==a.minimo
				a.levantar()
				f.entrar("ordem" if avancou else "levantar",1.1)
				if avancou:
					for g in grupo:
						if g.estado=="sentado":
							if soltou.has(g):
								soltou[g].queue_free()
								soltou.erase(g)
							g.vida = 1
							g.arma.visible = g.tipo=="escudo"
							g.entrar("levantar",1.32)
							break
		"levantar","ordem":
			f.pose("duelo/Sword_Heavy_Combo" if f==chefe else "sentar",2.3+.16*u if f==chefe else (1.-u)*.88,dt)
			if u>=1.:
				f.entrar("livre")
				if f==chefe: a.entrar(a.BUSCAR)
		"ceder":
			f.pose("acenar",u,dt)
			var v := smoothstep(.3,.79,u)
			vigia.telhas.rotation.z = .61*v
			vigia.telhas.position.y = 4.8-v*2.9
			f.position.y = 4.8-v*2.4
			if u>.34 and not vigia.topo.disabled:
				solta = maxf(solta,0.)
				vigia.topo.disabled = true
				SomDaCena.tocar("madeira_quebra",f.position)
				_quebrar_telhas(f.position)
			if u>.76 and not cristal.visible:
				vigia.telhas.hide()
				forte(f.position)
				cristal.show()
				cristal.position = Vector3(0,3.2,-9.)
			if u>=1.:
				f.entrar("fugir")
				solta = maxf(solta,0.)
				a.entrar(a.PREMIO)
		"fugir":
			var destino := CAIS+Vector3.RIGHT*4.1 if f.position.distance_to(CAIS)<.31 or f.position.x>8.93 else CAIS
			if f==chefe:
				if f.position.x<3.36 and f.position.z<.3: destino = Vector3(3.42,0,.62)
				elif f.position.x<7.68: destino = Vector3(7.86,0,.58)
			if f!=chefe and not abriu and f.position.distance_to(CAIS)<1.6:
				f.entrar("sentar",.83)
				return
			_andar(f,destino,5.,dt)
			if f.position.x>12.75: f.entrar("ausente")
	if f.estado in ["livre","aviso","recuo","tonto","fugir","ronda"]:
		if f.estado!="fugir":
			f.position.x = clampf(f.position.x,-9.15,9.15)
			f.position.z = clampf(f.position.z,-11.6,9.48)
		f.position.y = move_toward(f.position.y,vigia.altura(f.position),dt*6.)

func fora(p: Vector3) -> bool:
	return absf(p.x)>9.5 or p.z>10. or p.z< -12.

func _mico(dt: float) -> void:
	var p := solo(menino.position+eixo.cross(Vector3.UP)*.96+eixo*.36)
	var acao := "correr" if p.distance_to(caju.position)>.35 else "parado"
	var olha := chefe.position
	ajuda_caju -= dt
	if ajuda_caju<=0. and alarme:
		for f in grupo:
			if f.tipo=="escudo" and f.solido() and f.capacete.get_parent()!=self and parede<=0.:
				alvo_caju = f
				ajuda_caju = 7.
				break
	if alvo_caju and alvo_caju.solido() and ajuda_caju>5.93:
		p = alvo_caju.position+Vector3.UP*1.45-Vector3.BACK*.25
		acao = "acenar"
		if ajuda_caju<6.36 and alvo_caju.cego<=0.:
			alvo_caju.cego = 1.58
			alvo_caju.entrar("tonto",1.58)
			som.tocar("caju")
	for f in grupo:
		if f.estado=="aviso" and f.atras:
			olha = f.position
			acao = "acenar"
			break
	if solta>=0. and solta<2.2:
		p = Vector3(3,5.,-6.43) if solta<.88 else Vector3(8.42,1.17,-2)
		acao = "acenar"
	caju.position = caju.position.lerp(p,1.-exp(-dt*7.))
	caju.rotation.y = atan2(olha.x-caju.position.x,olha.z-caju.position.z)
	if macaco.current_animation!=acao: macaco.play(acao,.1)

func perto(p: Vector3) -> bool:
	return menino.position.distance_to(p)<2.05

func _cordas(dt: float) -> void:
	pedido -= dt
	if pedido>0. and saida<=0.:
		if perto(CABO) and corda.visible:
			inicio = menino.position
			saida = 1.3
			pedido = 0.
			luta.largar()
			menino.set_physics_process(false)
			luta.an.set_process(false)
			luta.an.set_physics_process(false)
			luta.empunhar(&"maos")
			luta.ap.play("planar",.06)
		elif carro<0. and perto(vigia.CARRO):
			carro = 0.
			pedido = 0.
		elif solta<0. and (perto(NO) or perto(Vector3(3,2.4,-6.5))):
			solta = 0.
			pedido = 0.
	if saida>0.:
		saida = maxf(0.,saida-dt)
		var u := 1.-saida/1.3
		var eixo_cabo := Vector3(-3,4.8,-6.45).lerp(Vector3(-2,1.64,5),.04+.79*u)
		eixo_cabo.x += .205*(1.-pow(2.*u-1.,2.))
		vigia.roldana.show()
		vigia.roldana.position = eixo_cabo
		var s := luta.esq
		var e := s.get_bone_global_pose(OssosBussola.id(s,"maoE"))*OssosBussola.palma(s,"E",.05,.041)
		var d := s.get_bone_global_pose(OssosBussola.id(s,"maoD"))*OssosBussola.palma(s,"D",.05,.041)
		var pega := s.to_global((e+d)*.5)-menino.position
		menino.position = inicio.lerp(eixo_cabo-Vector3.UP*.56-pega,smoothstep(0.,.09,u))
		menino.angulo_frente = PI
		menino.corpo.rotation.y = PI
		menino.velocity = Vector3.ZERO
		if saida<=0.:
			vigia.roldana.hide()
			luta.largar()
			luta.empunhar(&"espada")
			luta.comecar(&"queda",Vector3.BACK)
			romper()
	if carro>=0. and vigia.carro.visible:
		carro += dt
		var z := -6.+carro*carro*4.
		vigia.carro.position = solo(Vector3(6,0,z))
		vigia.carro.rotation.x = atan(.4) if z<0. else 0.
		for roda in vigia.rodas: roda.rotate_object_local(Vector3.BACK,dt*carro*16.)
		for f in grupo:
			if f.solido() and f.position.distance_to(vigia.carro.position)<1.6 and not pegou.has(f):
				alerta()
				pegou[f] = true
				atingir(f,4,true,true)
		if z>9.:
			forte(vigia.carro.position)
			vigia.carro.hide()
			SomDaCena.tocar("madeira_quebra",vigia.carro.position)
	if solta>=0.:
		solta += dt
		if solta>.84 and solta<1.5 and verga.position.y>2.57:
			corda.hide()
			verga.position.y = maxf(2.56,4.8-9.*(solta-.84)**2)
			if verga.position.y<=2.57:
				for f in grupo:
					if f.solido() and absf(f.position.z+6.43)<1.58 and absf(f.position.x)<4.: atingir(f,4,true,true)
				forte(verga.position)
				verga.hide()
		if solta>1.6 and not abriu:
			abriu = true
			vigia.corrente.hide()
			som.tocar("corrente")
		vigia.grade.position.y = 3.56*smoothstep(1.6,2.25,solta)
	if not abriu and menino.position.x>8.53 and absf(menino.position.z+2)<1.46 and menino.position.y<3.4: menino.position.x = 8.53

func _fim(dt: float) -> void:
	if a.estado==a.PREMIO:
		cristal.rotate_y(dt*2.7)
		var destino := Vector3(0,0,-4.5)
		cristal.position = cristal.position.move_toward(destino+Vector3.UP*.86,dt*3.8)
		if menino.position.distance_to(cristal.position)<1.65:
			cristal.hide()
			som.tocar("caju",1.5)
			_particulas(cristal.position,Color("ffcc47"),44,.062,true)
			a.entrar(a.FIM)
	if a.estado==a.FIM and chefe.estado=="ausente" and not concluido:
		concluido = true
		finais += 1
		fuga_concluida.emit()

func _ajuda() -> void:
	recado = ""
	var t := "↑" if painel.comando else "T"
	if not alarme and tempo<3.5 and painel.comando: recado = "LT  •  Agachar     X  •  Agir     Start  •  Menu"
	if not alarme and tempo<3.5 and not painel.comando: recado = "X  •  Agachar     E  •  Agir     "+("M  •  Modo calmo" if tentativas<2 else "Esc  •  Menu")
	if saida<=0. and perto(CABO) and corda.visible: recado = t+"  •  Tirolesa"
	if carro<0. and perto(vigia.CARRO): recado = t+"  •  Soltar carroça"
	if a.estado<a.DERROTA and solta<0. and (perto(NO) or perto(Vector3(3,2.4,-6.5))): recado = t+"  •  Caju, solte a corrente!"
	if a.estado==a.PREMIO and chefe.estado=="ausente" and menino.position.distance_to(cristal.position)<3.: recado = "Pegue o Emblema do Sol"
	if a.estado==a.FIM and not concluido: recado = "Emblema do Sol"
	if vida==0: recado = "Respire e tente de novo"
	painel.queue_redraw()
