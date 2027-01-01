extends "res://combat/bosses/animated_boss.gd"
## A sala da história só ganha uma visita na carta do epílogo.
const ESCALA := .65
const ARCO := .70
const ALCANCE := 3.25
const ONDA := 1.53
const CHAVE := "perola_dragao_forja"
var golpes := 0
var fora := false
var distrai := false
var pele: ShaderMaterial
var rumo := Vector3.BACK
var origem := Vector3.ZERO
var ponto := Vector3.ZERO
var giro := 0.
var tempo := 0.
var lado := 1.
var fogo: MeshInstance3D
var calor: OmniLight3D

class Painel extends "panel.gd":
	func texto(s: String, y: float, tam: int, cor := CREME) -> void:
		if s.begins_with("No menu"): return
		super(s.replace("na pinça","no peito"),y,tam,cor)

class Forja extends "res://world/painted/forge_prison/room.gd":
	const JOGO = preload("res://world/game.gd")
	var menino := Jogador.new()
	var mico := Companheiro.new()
	var camera := CameraOrbital.new()
	var batente := []

	func grade():
		var inicio := get_child_count()
		super()
		for obj in get_children().slice(inicio):
			if obj is Node3D and not obj is Light3D and obj!=chave:
				batente.append(obj)

	func _process(dt):
		super(dt)
		# Tal como as fachadas da vila, o batente sai da linha de visão.
		var z := camera.camera.global_position.z
		var oculta := (menino.position.z<-.38 and z>-.96) or (menino.position.z>.1 and z<.44)
		for obj in batente: obj.visible = not oculta

	func _ready():
		menino.name = "Menino"
		menino.add_child(JOGO._capsula(.24,1.2))
		menino.add_to_group(&"jogador")
		menino.nivel_agua = -10.
		menino.velocidade_andar = 2.6
		menino.velocidade_correr = 5.6
		menino.velocidade_salto = 8.2
		menino.gravidade = 22.
		menino.floor_snap_length = .22
		menino.collision_mask |= 2
		JOGO.veste(menino,"res://characters/menino.glb",Color(.87,.55,.4),.65,1.39)
		menino.position = Vector3(0,.04,1.6)
		add_child(menino)
		camera.alvo = menino
		camera.deslocamento_alvo = Vector3(0,.95,0)
		camera.distancia_base = 3.54
		camera.distancia_min = 1.8
		add_child(camera)
		camera.teletransportar()
		camera.camera.make_current()
		menino.referencia_camera = camera.camera
		mico.name = "Mico"
		mico.add_child(JOGO._capsula(.16,.6))
		mico.mascara_mundo |= 2
		mico.jogador = menino
		mico.encaixe_costas = JOGO._encaixe(menino.corpo,&"peito",Vector3(0,.63,.19))
		mico.altura_quadril = .22
		mico.gravidade = 22.
		JOGO.veste(mico,"res://characters/mico.glb",Color(.42,.28,.27),.21,.45)
		mico.position = menino.position+Vector3(.58,.04,.32)
		add_child(mico)
		mico.camera = camera.camera
		camera.braco.add_excluded_object(mico.get_rid())
		montar(camera.camera)
		porta.rotation.y = deg_to_rad(175.)
		chave.hide()
		halo.hide()
		martelo.hide()
		sombra(menino,1.05,.72)
		sombra(mico,.62,.48)
		# O capítulo original desloca os atores por roteiro. Na visita eles usam física.
		_bloco(Vector3(0,-.2,4.7),Vector3(10,.4,29))
		_bloco(Vector3(0,2.,19.),Vector3(6,4,.4))
		_bloco(Vector3(0,2.,-9.6),Vector3(10,4,.4))
		for s in [-1,1]:
			_bloco(Vector3(s*3.,2,9.5),Vector3(.4,4,19))
			_bloco(Vector3(s*5.,2,-4.8),Vector3(.4,4,9.6))
			_bloco(Vector3(s*3.,2,-.14),Vector3(3.9,4,.56),2)
			for z in [-2.4,-7.1]: _bloco(Vector3(s*4.6,2,z),Vector3(.72,4,.78))
		_bloco(Vector3(-1.1,1.7,-8.6),Vector3(2.7,3.4,2.1))
		_bloco(Vector3(-.09,.59,-6.75),Vector3(1.05,1.18,.92))
		_bloco(Vector3(-2.92,.52,-5.98),Vector3(1.57,1.04,.94))
		_bloco(Vector3(-4.23,.4,-4.18),Vector3(.9,.8,.93))
		_bloco(Vector3(1.96,.28,1.08),Vector3(.91,.56,.58),2)
		preload("res://effects/ground.gd").new().ligar(self,menino,mico)

	func _bloco(pos: Vector3, tamanho: Vector3, camada := 1):
		var corpo := StaticBody3D.new()
		var forma := CollisionShape3D.new()
		var caixa := BoxShape3D.new()
		caixa.size = tamanho
		forma.shape = caixa
		corpo.collision_layer = camada
		corpo.position = pos
		corpo.add_child(forma)
		add_child(corpo)

func ligar(cap) -> void:
	c = cap
	menino = c.j
	caju = c.m
	altura = func(_x,_z): return 0.
	centro = Vector3(.35,0,-3.47)
	raio = 2.84
	nome = "Dragão da Forja"
	menino.get_parent().add_child(self)

var sequencia := 0

func _montar() -> void:
	montar("res://combat/beasts/chefe-dragao-forja.scn")
	ossos = fera.find_child("Skeleton3D",true,false)
	var camada := painel.get_parent() as CanvasLayer
	painel.free()
	painel = Painel.new()
	painel.jogo = self
	camada.add_child(painel)
	fera.position = centro+Vector3.FORWARD*.75
	fera.scale = Vector3.ONE*ESCALA
	# A origem do modelo fica atrás das patas. Gire e aterrisse entre elas.
	var modelo := fera
	fera = Node3D.new()
	add_child(fera)
	fera.transform = modelo.transform
	modelo.reparent(fera,false)
	modelo.transform = Transform3D(Basis.IDENTITY,Vector3.FORWARD*.81)
	menino.get_parent().sombra(fera,2.4,1.8)
	_efeitos()
	vivo = true
	reset_physics_interpolation()

func _mirar(acao: StringName) -> void:
	super(acao)
	if acao==&"rolar" and luta._rumo()==Vector3.ZERO:
		# Sem direcional, role pela corda do círculo, sem cruzar a borda.
		var d := solo(menino.position)-centro
		var dir := -d.normalized() if d.length()>.1 else -rumo
		# Preserve espaço para a câmera junto às colunas laterais.
		luta._dir = dir.rotated(Vector3.UP,lado*1.07)*.79
		menino.angulo_frente = atan2(-luta._dir.x,-luta._dir.z)

func _inicio() -> void:
	iniciar()
	sequencia = 0
	golpes = 0
	distrai = false
	lado = 1. if caju.position.x>menino.position.x else -1.
	origem = fera.position

func atualizar(dt: float) -> bool:
	var d := solo(menino.position)-centro
	if not fera:
		if d.length()>6.: return false
		_montar()
	if fora:
		if d.length()<=raio: return false
		fora = false
		vivo = true
		show()
		fera.show()
		a.entrar(a.MONTE)
	if ativo and d.length()>raio and a.estado!=a.DERROTA:
		guardar()
		ativo = false
		distrai = false
		fogo.hide()
		a.entrar(a.MONTE)
	if not ativo and d.length()<=raio: _inicio()
	painel.visible = ativo
	painel.queue_redraw()
	tempo += dt
	mistura = maxf(0.,mistura-dt)
	var u := relogio(dt)
	if sentado>0.:
		_animar("parado",fmod(tempo*.5,1.))
		_asas()
		if levantar(dt): _inicio()
		return true
	var dir := solo(menino.position)-solo(fera.position)
	match a.estado:
		a.MONTE:
			_planar(centro+Vector3(.34*sin(tempo*1.6),0,-.8),dir,dt)
		a.BUSCAR:
			var meta := centro+(d-dir.normalized()*2.68).limit_length(1.24)
			_planar(meta,dir,dt)
			if a.tempo>1.62-.21*a.fase and dir.length()<ALCANCE-.04 and absf(angle_difference(giro,atan2(dir.x,dir.z)))<.14:
				_avisar(0)
		a.AVISO:
			if a.ataque==0:
				_animar("rugir",.08+.76*u)
				fera.position.y = origem.y*(1.-smoothstep(.0,.56,u))
				_girar("peito",Basis(Vector3.RIGHT,.47*smoothstep(.64,1.,u)))
			else:
				var voo := clampf((u-.16)/.84,0.,1.)
				_animar("atacar2",.61*u)
				fera.position = origem.lerp(ponto,smoothstep(.22,.96,voo))
				fera.position.y += 1.16*4.*voo*(1.-voo)
				if voo>.05 and voo<.99 and dir.length()>.1:
					giro = rotate_toward(giro,atan2(dir.x,dir.z),dt*8.)
			tinta.set_shader_parameter("zona",Vector4(ponto.x,ponto.z,ALCANCE if a.ataque==0 else ONDA,u))
			if u>=1.: _golpear()
		a.GOLPE:
			if a.ataque==0:
				_animar("rugir",.84+.16*u)
				_girar("peito",Basis(Vector3.RIGHT,.47*(1.-smoothstep(.45,1.,u))))
				_chama(u)
				if u>=1.:
					fogo.hide()
					if a.fase==2 and sequencia==1:
						origem = fera.position
						a.entrar(a.BUSCAR)
					else: _avisar(1)
			else:
				_animar("atacar2",.61+.28*u)
				if u>=1.:
					a.tombar()
					acertos = 0
					distrai = true
					som.tocar("caju",1.17)
		a.TOMBO,a.ABERTO,a.ERGUER:
			var peso := smoothstep(.0,1.,u) if a.estado==a.TOMBO else 1.-smoothstep(.0,.87,u) if a.estado==a.ERGUER else 1.
			_animar("parado",fmod(tempo*.61,1.))
			_girar("coluna",Basis(Vector3.RIGHT,(.72+.055*sin(tempo*5.)-impacto)*peso))
			_girar("cabeca",Basis(Vector3.UP,lado*.54*peso))
			alvo = _osso("peito")+fera.basis.z*.43-Vector3.UP*.18
			tinta.set_shader_parameter("presa",Vector3(alvo.x,alvo.z,.98 if aberto() else 0.))
			if u>=1.:
				if a.estado==a.TOMBO: a.entrar(a.ABERTO,3.8-.22*a.fase+(1.15 if distrai else 0.))
				elif a.estado==a.ABERTO:
					distrai = false
					a.levantar()
					tinta.set_shader_parameter("presa",Vector3.ZERO)
				else:
					sequencia = 0
					lado *= -1.
					a.entrar(a.BUSCAR)
		a.DERROTA:
			_despedir(u)
			return ativo
	fera.rotation.y = giro
	_asas()
	var fria := a.estado in [a.TOMBO,a.ABERTO] or (a.estado==a.GOLPE and a.ataque==1)
	calor.position = _osso("peito")+fera.basis.z*.76
	calor.light_energy = move_toward(calor.light_energy,0. if fria else 1.7+.3*sin(tempo*7.),dt*7.)
	pele.set_shader_parameter("brasa",calor.light_energy*.5)
	pele.set_shader_parameter("peito",calor.position)
	if ativo:
		if not luta.ocupado() and menino.velocidade_plana<.1 and menino.entrada_movimento()==Vector2.ZERO:
			menino._virar_para((alvo if aberto() else fera.position)-menino.position,dt)
		if fera.position.y<.76: _afastar(menino,1.12)
		_ajudar(dt)
	return ativo

func _planar(meta: Vector3, dir: Vector3, dt: float) -> void:
	_animar("parado",fmod(tempo*.47,1.))
	giro = rotate_toward(giro,atan2(dir.x,dir.z),dt*3.6)
	var y := move_toward(fera.position.y,.36+.14*sin(tempo*5.),dt*2.)
	if y>.14: fera.position = solo(fera.position).move_toward(meta,dt*2.35)
	fera.position.y = y

func _avisar(tipo: int) -> void:
	golpes += 1
	origem = fera.position
	var d := solo(menino.position)-centro
	if tipo==0:
		sequencia += 1
		rumo = Vector3.BACK.rotated(Vector3.UP,giro)
		ponto = solo(origem)
		som.tocar("sopro",.72)
	else:
		ponto = centro+(d-rumo*.91).limit_length(1.5)
		som.tocar("asas",.73)
	a.avisar(tipo,(2.05 if tipo==0 else 2.26)-.21*a.fase)
	tinta.set_shader_parameter("abertura",ARCO if tipo==0 else 0.)
	tinta.set_shader_parameter("rumo",Vector2(rumo.x,rumo.z))

func _golpear() -> void:
	var d := solo(menino.position)-ponto
	var sopro := a.ataque==0
	var dentro := d.length()<=ALCANCE and d.normalized().dot(rumo)>=cos(ARCO) if sopro else d.length()<=ONDA
	tinta.set_shader_parameter("zona",Vector4.ZERO)
	a.golpear()
	if sopro:
		a.duracao = .61
		_chama(0.)
		som.tocar("acender_fogo",.78)
	else:
		luta.chao.impacto_grande(ponto,ONDA,.82)
		som.tocar("queda",.77)
		for i in 8: faiscas(ponto+Vector3.BACK.rotated(Vector3.UP,TAU*i/8.)*ONDA,Color("ffb64a"))
	receber(dentro,sopro)
	# Só um passo voluntário encerra a luta. O recuo cabe na folga até a borda.
	if luta.acao==&"tombo":
		var folga := raio-(solo(menino.position)-centro).length()
		luta._dir = luta._dir.limit_length(clampf((folga-.12)/1.6,0.,.09))
	if sentado>0.: fogo.hide()

func _afastar(b: CharacterBody3D, r: float) -> void:
	var d := solo(b.position)-solo(fera.position)
	if d.length()<r: b.position += (d.normalized() if d.length()>.01 else rumo)*(r-d.length())

func _ajudar(dt: float) -> void:
	var lateral := fera.basis.x.normalized()*lado
	var meta := solo(fera.position)+lateral*1.63+fera.basis.z*(.5 if distrai else 2.1)
	var p := solo(caju.position)
	caju.position = p.move_toward(centro+(meta-centro).limit_length(2.64),dt*4.8)
	_afastar(caju,1.15)
	if caju.position.distance_to(menino.position)<.72: caju.position += lateral*dt*4.8
	var v := (caju.position-p)/dt
	var salto := .66*sin(PI*minf(1.,a.tempo/.53)) if distrai and a.estado==a.TOMBO else 0.
	caju.position.y = salto
	caju.velocidade_plana = v.length()
	caju._virar_para(v if v.length()>.1 else fera.position-p,dt)
	caju.corpo.rotation.y = caju.angulo_frente
	caju.olhar_para = fera.position+Vector3.UP*1.35
	caju._definir_estado(Companheiro.Estado.PULANDO if salto>.01 else Companheiro.Estado.CORRENDO if v.length()>.1 else Companheiro.Estado.PARADO)


func _girar(id: String, rot: Basis) -> void:
	var i := ossos.find_bone(id)
	var t := ossos.get_bone_global_pose(i)
	t.basis = rot*t.basis
	ossos.set_bone_global_pose(i,t)

func _asas() -> void:
	var amplitude := .45 if fera.position.y>.1 else .13
	var arco := amplitude*sin(tempo*7.)
	_girar("asaD",Basis(Vector3.UP,arco))
	_girar("asaE",Basis(Vector3.UP,-arco))

func _efeitos() -> void:
	var malha: MeshInstance3D = fera.find_child("Pele",true,false)
	pele = malha.material_override
	var pintura := Shader.new()
	pintura.code = pele.shader.code.replace("void fragment() {", """
#include "res://art/shaders/lens.gdshaderinc"
uniform float brasa;
uniform vec3 peito;
void fragment() {
	vec3 pos = (INV_VIEW_MATRIX * vec4(VERTEX,1.)).xyz;
	if (tapa_lente(pos,FRAGCOORD.xy)) discard;
""").replace("ROUGHNESS=1.0;", """
	float nucleo = 1.-smoothstep(.18,.57,distance(pos,peito));
	ALBEDO *= 1.-.84*nucleo*(1.-brasa);
	EMISSION *= 1.-nucleo;
	EMISSION += vec3(1.,.32,.035)*nucleo*brasa*1.6;
	ROUGHNESS=1.;
""")
	pele.shader = pintura
	pele.set_shader_parameter("mapa",malha.mesh.get_meta("cor"))
	pele.set_shader_parameter("rebote",.62)
	calor = OmniLight3D.new()
	calor.light_color = Color("ff842c")
	calor.omni_range = 1.65
	add_child(calor)
	# Um leque contínuo do queixo até o mesmo arco que delimita o dano.
	fogo = MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.subdivide_width = 48
	plano.subdivide_depth = 20
	fogo.mesh = plano
	fogo.extra_cull_margin = 5.
	fogo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = """
shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,shadows_disabled;
uniform vec3 boca;
uniform float arco;
uniform float alcance;
uniform float fase;
void vertex(){
	float a = (UV.x*2.-1.)*arco;
	float t = UV.y;
	vec3 borda = vec3(sin(a)*alcance,.056,cos(a)*alcance);
	VERTEX = mix(boca,borda,t);
	VERTEX.y += t*(1.-t)*(.43*sin(35.*a+fase*27.)-.73);
}
void fragment(){
	float t = UV.y;
	float raio = UV.x*2.-1.;
	float ondas = sin(raio*46.+sin(t*12.-fase*31.)*1.7)+sin(raio*79.-t*6.+fase*18.);
	float calor = clamp(.72-.62*t+.14*ondas+.12*sin(24.*t-fase*43.),0.,1.);
	ALBEDO = mix(vec3(1.52,.052,.006),vec3(1.82,.94,.18),calor);
	ALPHA = (.27+.27*calor)*(1.-smoothstep(.42,1.,fase))*(1.-smoothstep(.92,1.,abs(raio)));
}
"""
	mat.set_shader_parameter("arco",ARCO)
	mat.set_shader_parameter("alcance",ALCANCE)
	fogo.material_override = mat
	fogo.hide()
	add_child(fogo)

func _chama(u: float) -> void:
	fogo.show()
	fogo.position = ponto
	fogo.rotation.y = giro
	var mat := fogo.material_override as ShaderMaterial
	mat.set_shader_parameter("boca",fogo.to_local(_osso("queixo")+rumo*.18))
	mat.set_shader_parameter("fase",u)

func _despedir(u: float) -> void:
	if luta.process_mode!=PROCESS_MODE_DISABLED:
		perola(CHAVE)
		som.tocar("mico_feliz")
		tinta.set_shader_parameter("limite",-1.)
	_animar("derrota",.34*smoothstep(.0,.68,u))
	_asas()
	if u<.61: _afastar(menino,1.12)
	var luz := smoothstep(.44,.74,u)
	calor.light_energy = (2. if a.calmo else 4.)*sin(PI*luz)
	despedida(inverse_lerp(.4,1.,u),fera.position+Vector3.UP*1.35,Vector2(7.2,5.6))
	if u>=1.:
		ativo = false
		vivo = false
		fora = true
		hide()
		fera.hide()
		painel.hide()
		tinta.set_shader_parameter("limite",raio)
		a.entrar(a.FIM)
