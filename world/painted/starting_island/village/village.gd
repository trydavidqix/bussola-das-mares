extends "res://world/village/village.gd"

const KitVila = preload("res://world/kit/village_kit.gd")
const Cais = preload("res://world/village/quay.gd")
var ilha
var lotes := {}
var colisao_barco: CollisionShape3D


func _notification(what: int) -> void:
	# A Vila herda o auxiliar do quarto. Apenas o epílogo o coloca na árvore.
	if what == NOTIFICATION_PREDELETE and is_instance_valid(orbita) and not orbita.get_parent():
		orbita.free()


func _ready() -> void:
	add_child(exterior)
	if not ilha:
		ilha = get_parent()
	else:
		ilha.sozinha = false
		ilha.vila = self
		add_child(ilha)
		ilha.process_mode = Node.PROCESS_MODE_ALWAYS
		ilha.get_node("Mar").reparent(self, false)
		_luz()
		move_child(find_children("*","DirectionalLight3D",false,false)[0],0)
		var sol := find_children("*","DirectionalLight3D",false,false)[0] as DirectionalLight3D
		ilha.sol_exterior = sol
		sol.rotation_degrees = Vector3(-54,-132,0)
		sol.directional_shadow_max_distance = 57
		sol.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		var ar: Environment = find_children("*","WorldEnvironment",false,false)[0].environment
		ar.sky.sky_material.shader = preload("res://wildlife/sky/horizon.gdshader")
		ar.ambient_light_color = Color("d1dcff")
		ar.ambient_light_energy = .52
		ar.fog_depth_end = 330
	var casa := lote("home", CASA, 0, .08)
	KitVila.casa(casa,CASA)
	porta = KitVila.porta(casa,CASA)
	_base(casa,CASA+Vector3(.4,0,-3),8.2,6.1)
	_casa()
	_telhado(casa.get_node("Casa"),ALTO+3.)
	var bar := lote("tavern",Vector3(0,CAIS,0),-.46,.08,Vector2(2,1))
	KitVila.taverna(bar,Vector3(0,CAIS,0))
	_base(bar,Vector3(0,CAIS,-2.5),9.5,7.4)
	_bar()
	_telhado(bar.get_node("Taverna"),CAIS+5.6)
	var oficina := lote("smith",Vector3(11,CAIS,0),-.12,.06)
	preload("res://world/village/forge.gd").new().construir(oficina,Vector3(11,CAIS,0))
	_base(oficina,Vector3(11,CAIS,-2.6),10,6.8)
	_forja()
	_telhado(oficina.get_node("Forja"),CAIS+2.9)
	var cais := lote("dock",Vector3(-10,CAIS,5),2.40,0,Vector2(.6,-1.25))
	cais.position.y=-.06
	Cais.new().pier(cais)
	rampa(-10,2.9,4,1.35,5,CAIS)
	var acesso:=Cais.new()
	acesso.local(Vector3(-10,1.395,4.5),Basis(Vector3.RIGHT,-.26))
	acesso.piso(-1.5,1.5,-.55,.55,.49)
	acesso.juntar(cais,"Acesso")
	_pier()
	var barco = preload("res://world/village/grandpa_boat.tscn").instantiate()
	barco.position=Vector3(-5.95,.06,16.5)
	barco.rotation.y=-.135
	cais.add_child(barco)
	colisao_barco = barco.apoio()
	barco.name = "BarcoAvo"
	barco.reparent(self)
	preload("street.gd").new().montar(self)
	if not ilha.sozinha:
		var locais := ["dock","home","home","smith","tavern","dock","dock"]
		for i in PONTOS.size():
			var marca := Marker3D.new()
			marca.name = PONTOS.keys()[i]
			var q: Vector2 = PONTOS[marca.name]
			marca.position = ponto(locais[i],q.x,16.5 if marca.name == &"barco" else q.y)
			add_child(marca)
		dupla()
		ilha.menino = menino
		ilha.camera = camera
		ligar()
		load("res://story/sea.gd").instalar_ondas(self)

func converter(id:String, p:Vector3, direcao := false) -> Vector3:
	var t: Transform3D = lotes[id].transform
	return t.basis*p if direcao else t*p

func ponto(id:String, x:float, z:float, acima := 0.0) -> Vector3:
	var p := converter(id,Vector3(x,0,z))
	p.y = altura(p.x,p.z)+acima
	return p

func plano(id:String, x:float, z:float) -> Vector2:
	var p := converter(id,Vector3(x,0,z))
	return Vector2(p.x,p.z)

func altura(x:float,z:float) -> float:
	var y:float = ilha.altura(x,z)
	var pos := Vector3(x,0,z)
	for id in ["dock","home","tavern","smith"]:
		if not lotes.has(id): continue
		var t: Transform3D = lotes[id].transform
		var p := t.affine_inverse()*pos
		match id:
			"dock":
				if absf(p.x+10)<=1.45 and p.z>=4 and p.z<=19.61:
					return t.origin.y+(lerpf(1.35,CAIS,p.z-4) if p.z<5 else super.altura(p.x,p.z))
			"home":
				if absf(p.x+11.6)<4.1 and p.z>=-20.05 and p.z<=-12.54:
					return maxf(y,t.origin.y+super.altura(p.x,p.z))
			"tavern":
				if absf(p.x)<4.75 and absf(p.z+2.5)<3.7: return maxf(y,t.origin.y+CAIS)
			"smith":
				if absf(p.x-11)<5 and absf(p.z+2.6)<3.4: return maxf(y,t.origin.y+CAIS)
	var a:=Vector2(80,28)
	var b:=Vector2(87,44)
	var q:=Geometry2D.get_closest_point_to_segment(Vector2(x,z),a,b)
	if q.distance_to(Vector2(x,z))<1.6:
		return lerpf(ilha.altura(a.x,a.y),ilha.altura(b.x,b.y),a.distance_to(q)/a.distance_to(b))+.045
	return y

func lote(id:String,origem:Vector3,angulo:float,subir:float,ajuste:=Vector2.ZERO) -> Node3D:
	var p:Vector3=ilha.marcas[id].position+Vector3(ajuste.x,0,ajuste.y)
	p.y=ilha.altura(p.x,p.z)+subir
	var no:=Node3D.new()
	no.name=id
	no.rotation.y=angulo
	no.position=p-no.basis*origem
	exterior.add_child(no)
	lotes[id]=no
	solido=StaticBody3D.new() if solido.get_parent() else solido
	no.add_child(solido)
	return no

var _pontos_de_luz := {}
var _rebates: Array[OmniLight3D] = []

func _rebate(no: Node3D, ponto: Vector3) -> OmniLight3D:
	var luz:=OmniLight3D.new()
	luz.position=ponto
	luz.light_color=Color("ffdda6")
	luz.light_energy=.78
	luz.omni_attenuation=.42
	luz.omni_range=9
	no.add_child(luz)
	return luz

# Ao anoitecer, liberar os pontos de luz para os lampioes.
func luz_do_dia(h: float, fora: bool) -> void:
	if h >= 1. or not fora:
		for luz in _rebates: luz.free()
		_rebates.clear()
		return
	if _rebates.is_empty():
		for no in _pontos_de_luz:
			_rebates.append(_rebate(no,_pontos_de_luz[no]))
	for luz in _rebates: luz.light_energy = .78*(1.-smoothstep(0.,1.,h))

func _base(no:Node3D,p:Vector3,l:float,f:float):
	var ponto := p+Vector3(-1,4,f*.5+2)
	if ilha.sozinha or no.name == &"tavern": _rebate(no,ponto)
	else: _pontos_de_luz[no] = ponto
	var obra:=Cais.new()
	obra.local(p)
	obra.caixa(Vector3.DOWN*1.03,Vector3(l,2,f),"9c8271",.025)
	obra.piso(-l/2,l/2,-f/2,f/2,.55)
	obra.juntar(no,"Embasamento")
	caixa(p-Vector3.UP,Vector3(l,2,f))


# Somente a cobertura acima do teto plano. Preserva portas e passagens.
func _telhado(arte: MeshInstance3D, altura_minima: float) -> void:
	var faces := arte.mesh.get_faces()
	var cobertura := PackedVector3Array()
	for i in range(0,faces.size(),3):
		if minf(faces[i].y,minf(faces[i+1].y,faces[i+2].y)) < altura_minima: continue
		cobertura.append(faces[i])
		cobertura.append(faces[i+1])
		cobertura.append(faces[i+2])
	if cobertura.is_empty(): return
	var telhado := ConcavePolygonShape3D.new()
	telhado.set_faces(cobertura)
	var forma := CollisionShape3D.new()
	forma.shape = telhado
	solido.add_child(forma)

func _casa():
	for i in 2:
		var fim:=-12.79-.4*i
		var y:=ALTO+.18*i
		rampa(PORTA,2.,fim+.25,y,fim,y+.18)
		var largura:=.15 if i==0 else .41
		caixa(Vector3(PORTA,y+.04,fim-largura*.5),Vector3(2.,.28,largura))
	_mapa_do_piso()
	caixa(Vector3(-15.62,ALTO+1.6,-14.05),Vector3(1.05,3.2,.36))
	caixa(Vector3(-15.02,ALTO+1.6,-16.96),Vector3(.24,3.2,6.28))
	caixa(Vector3(-7.98,ALTO+1.6,-16.955),Vector3(.24,3.2,6.27))
	caixa(Vector3(-13.155,ALTO+1.6,-13.93),Vector3(3.97,3.2,.22))
	caixa(Vector3(-8.795,ALTO+1.6,-13.93),Vector3(1.87,3.2,.22))
	caixa(Vector3(-11.5,ALTO+1.6,-20.09),Vector3(7.28,3.2,.22))
	for z in [-13.9,-17,-19.7]: caixa(Vector3(-16,ALTO+1.7,z),Vector3(.3,3.4,.3))
	caixa(Vector3(-11.5,ALTO+3.1,-16.9),Vector3(7.23,.27,6.1))
	caixa(Vector3(PORTA,ALTO+2.72,-13.93),Vector3(1.47,.52,.21))

func _bar():
	caixa(Vector3(-4.42,CAIS+2.9,-3),Vector3(.25,5.8,6))
	caixa(Vector3(4.55,CAIS+2.9,-3),Vector3(.25,5.8,6))
	for x in [-4.25,-1.92,1.92,4.25]: caixa(Vector3(x,CAIS+1.4,0),Vector3(.46,2.8,.46))
	caixa(Vector3(0,CAIS+2.9,-5.95),Vector3(9,5.8,.2))
	caixa(Vector3(0,CAIS+4.41,-3),Vector3(8.99,2.94,6))
	caixa(Vector3(0,CAIS+2.917,.551),Vector3(9,.284,1.29))
	caixa(Vector3(0,CAIS+2.98,-3),Vector3(9,.22,6))
	caixa(Vector3(0,CAIS+.51,-1.73),Vector3(3.6,1.02,.68))
	caixa(Vector3(3.84,CAIS+.53,1.08),Vector3(1.54,1.06,1.24))
	for i in [-1,1]:
		caixa(Vector3(i*3.383,CAIS+.42,-3.1),Vector3(1.39,.84,1.18))
		caixa(Vector3(i*1.204,CAIS+.35,-.67),Vector3(.49,.70,.49))
		caixa(Vector3(i*3.174,CAIS+.265,-1.908),Vector3(.456,.53,.456))
	for x in [-3.2,0,3.2]: caixa(Vector3(x,CAIS+1.4,-5.43),Vector3(2,2.8,.81))

func _forja():
	caixa(Vector3(11,CAIS+3.012,-2),Vector3(9.4,.257,4.52))
	caixa(Vector3(11,CAIS+1.6,-4.75),Vector3(9.4,3.2,2.5))
	for x in [6.45,12.65]:
		caixa(Vector3(x,CAIS+1.6,-.1),Vector3(.42,3.2,.42))
		caixa(Vector3(x,CAIS+.31,-.1),Vector3(.753,.62,.753))
	caixa(Vector3(14.25,CAIS+1.6,-1.8),Vector3(2.9,3.2,3.6))
	caixa(Vector3(6.202,CAIS+1.7,-3.44),Vector3(1.09,3.4,1.19))
	caixa(Vector3(6.39,CAIS+1.6,-1.8),Vector3(.18,3.2,3.6))
	caixa(Vector3(9.15,CAIS+.41,-.86),Vector3(.8,.82,.72))
	caixa(Vector3(8.18,CAIS+1,-2.62),Vector3(2.55,2,1.76))
	caixa(Vector3(11.72,CAIS+.385,-1.52),Vector3(.96,.77,.96))
	caixa(Vector3(10.03,CAIS+.7,-2.72),Vector3(1.71,1.4,.86))

func _pier():
	rampa(-10,2.9,5,CAIS,6.35,DEQUE)
	caixa(Vector3(-10,DEQUE-.14,12.975),Vector3(2.90,.28,13.25))
	caixa(Vector3(-11.025,1.4,8.52),Vector3(.58,.623,.649))
	for x in [-11.36,-8.63]:
		for i in 6: caixa(Vector3(x,1.001,5.09+i*2.849),Vector3(.227,1.033,.239))

func ligar():
	menino=ilha.menino
	camera=ilha.camera
	origem_quarto = converter("home",origem_quarto)
	quarto=preload("res://world/village/bedroom.tscn").instantiate()
	quarto.position=origem_quarto
	quarto.visible=false
	quarto.process_mode=Node.PROCESS_MODE_DISABLED
	add_child(quarto)
	vista_quarto=Camera3D.new()
	vista_quarto.fov=65
	vista_quarto.near=.04
	add_child(vista_quarto)
	if not ilha.sozinha:
		# O título guarda a vista antes do primeiro _process. Preparar o mesmo ambiente da rua.
		ilha._acabamento_externo()
		return
	mico=Companheiro.new()
	mico.name="Mico"
	mico.add_child(JOGO._capsula(.16,.6))
	mico.jogador=menino
	mico.encaixe_costas=JOGO._encaixe(menino.get_node("Corpo"),&"peito",Vector3(0,.63,.19))
	mico.altura_quadril=.22
	mico.velocidade_andar=2.6
	mico.velocidade_correr=6.4
	mico.velocidade_passear=1.1
	mico.distancia_lado=.9
	mico.distancia_atras=.5
	mico.velocidade_salto=7.6
	mico.gravidade=22
	JOGO.veste(mico,"res://characters/mico.glb",Color(.42,.28,.27),.21,.45)
	mico.position=menino.position+Vector3(1,.1,.4)
	add_child(mico)
	mico.camera=camera.camera
	camera.braco.add_excluded_object(mico.get_rid())
	var rotas={
		"Pai":["smith",[[10.55,-1],[10.6,.6],[8,.3]]],
		"Mae":["home",[[-14,-12],[-12,-11],[-9,-10.7]]],
		"AvoCozinheira":["tavern",[[0,-.55],[0,1],[2.5,1.8]]],
		"AvoPescador":["dock",[[-10.8,10],[-10.7,13],[-10.85,17]]]}
	for nome in rotas:
		var f:Array=load("res://world/harbour.gd").FAMILIA[nome]
		var m:=Morador.new()
		m.name=nome
		m.add_child(JOGO._capsula(f[1],f[2]))
		m.velocidade_andar=f[5]
		var rota=rotas[nome]
		for q in rota[1]:
			var p := ponto(rota[0],q[0],q[1])
			m.pontos_passeio.append(p)
		JOGO.veste(m,"res://characters/%s.glb"%f[0],f[3],f[4].x,f[4].y)
		m.position=m.pontos_passeio[0]+Vector3.UP*.1
		exterior.add_child(m)
		camera.braco.add_excluded_object(m.get_rid())

func _physics_process(_dt:float) -> void:
	if not menino: return
	if dentro:
		var p:=menino.position-origem_quarto
		if p.z < -3.68 and absf(p.x)<.85:
			if trancada: menino.position.z=origem_quarto.z-3.6
			else: mudar(false)
	else:
		var p:Vector3=lotes.home.transform.affine_inverse()*menino.position
		if menino.is_physics_processing() and absf(p.x-PORTA)<.7 and p.z < -14.25 and p.z > -15.3 and absf(p.y-ALTO-.36)<1.9:
			mudar(true)

func mudar(entrar:bool) -> void:
	dentro=entrar
	quarto.visible=entrar
	quarto.process_mode=Node.PROCESS_MODE_INHERIT if entrar else Node.PROCESS_MODE_DISABLED
	exterior.visible=not entrar
	exterior.process_mode=Node.PROCESS_MODE_DISABLED if entrar else Node.PROCESS_MODE_INHERIT
	menino.position=origem_quarto+Vector3(0,.04,-1.7) if entrar else lotes.home.transform*Vector3(PORTA,ALTO+.4,-13.53)
	menino.angulo_frente=PI
	menino.corpo.rotation.y=PI
	menino.velocity=Vector3.ZERO
	menino.reset_physics_interpolation()
	mico.position=menino.position+Vector3(.58,.1,.32)
	mico.velocity=Vector3.ZERO
	mico.reset_physics_interpolation()
	mico.camera=vista_quarto if entrar else camera.camera
	if entrar:
		_interior()
		vista_quarto.reset_physics_interpolation()
		vista_quarto.current=true
	else:
		porta.rotation.y=PI*.5
		camera._guinada=0
		camera._tempo_sem_mexer=0
		camera._inclinacao=-.16
		camera.teletransportar()
		camera.camera.current=true
	menino.referencia_camera=vista_quarto if entrar else camera.camera

func _process(dt:float) -> void:
	if not menino: return
	var perto:=menino.position.distance_to(lotes.home.transform*Vector3(PORTA,ALTO,-13.68))<2.06
	porta.rotation.y=move_toward(porta.rotation.y,PI*.5 if perto else 0.,5*dt)
	if dentro: _interior()
