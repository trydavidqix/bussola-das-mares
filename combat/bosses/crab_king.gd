extends "challenge.gd"
## Praia das Conchas, fora da rota do cais. +Z é a frente do modelo.
const VARRIDA := 0
const ARCO := .94
const ALCANCE := 2.67
const ONDA := 1.86
const ESCALA := .84
var ossos: Skeleton3D
var rumo := Vector3.BACK
var ponto := Vector3.ZERO
var giro := 0.
var passo := 0.
var balanco := 0.
var golpes := 0
var distrai := false
var lado := 1.
var fora := false

func ligar(cap) -> void:
	c = cap
	menino = c.j
	caju = c.m
	altura = c.vila.ilha.altura
	nome = "Rei Caranguejo"
	centro = solo(Vector3(23.,0.,-87.5))
	raio = 6.
	c.vila.add_child(self)

func atualizar(dt: float) -> bool:
	var d := (menino.position-centro).slide(Vector3.UP)
	if d.length()>12. and not ativo:
		if vivo:
			hide()
			painel.hide()
			vivo = false
		fora = false
		return false
	if not fera:
		montar("res://combat/beasts/chefe-rei-caranguejo.scn")
		ossos = fera.find_child("Skeleton3D",true,false)
	if fora:
		if d.length()<=raio: return false
		fora = false
	if not vivo:
		vivo = true
		show()
		painel.show()
		fera.position = centro
		giro = atan2(d.x,d.z)
		a.entrar(a.ACORDAR,1.52)
		som.tocar("caranguejo")
		_assentar(5.)
		reset_physics_interpolation()
	if ativo and d.length()>raio and a.estado!=a.DERROTA:
		guardar()
		ativo = false
		a.entrar(a.MONTE)
	if d.length()<=raio and not ativo and a.estado!=a.ACORDAR:
		_recomecar()
	c.guia.hide()
	c.tela.objetivo("")
	painel.queue_redraw()
	var u := relogio(dt)
	balanco = fmod(balanco+dt*6.,TAU)
	# Face e navio não têm chaves em todos os clipes. Tire o ajuste do
	# quadro anterior antes de amostrar a próxima pose.
	for osso in ["face","navio","torax"]:
		ossos.reset_bone_pose(ossos.find_bone(osso))
	if sentado>0.:
		pose("parado",fmod(a.tempo*.49,1.))
		if levantar(dt): _recomecar()
		return true
	var dir := (menino.position-fera.position).slide(Vector3.UP)
	match a.estado:
		a.ACORDAR:
			pose("estalar",u*.74)
			_assentar(4.55*(1.-smoothstep(.0,.79,u)))
			if u>=1.: a.entrar(a.MONTE)
		a.MONTE:
			_andar(centro,dt)
			giro = rotate_toward(giro,atan2(dir.x,dir.z),dt*2.)
			_assentar()
		a.BUSCAR:
			giro = rotate_toward(giro,atan2(dir.x,dir.z),dt*3.)
			var alvo_passo := centro+(d-dir.normalized()*2.49).limit_length(raio-2.52)
			_andar(alvo_passo,dt)
			_assentar()
			if dir.length()<=2.62 and a.tempo>2.-.19*a.fase and absf(angle_difference(giro,atan2(dir.x,dir.z)))<.15:
				_avisar(dir.normalized())
		a.AVISO:
			_gesto(u)
			_marca(u)
			if u>=1.: _golpear()
		a.GOLPE:
			_gesto(1.,u)
			if u>=1.:
				a.tombar()
				acertos = 0
				distrai = golpes%2==0 or vida<=4
				if distrai: som.tocar("caju",1.23)
		a.TOMBO,a.ABERTO:
			_gesto(1.,1.)
			if distrai:
				var peso := smoothstep(0.,.45,a.tempo) if a.estado==a.TOMBO else 1.-smoothstep(.76,1.,u)
				var angulo := lado*.54*peso
				_girar("face",Basis(Vector3.UP,angulo))
			tinta.set_shader_parameter("presa",Vector3(alvo.x,alvo.z,.96 if aberto() else 0.))
			if u>=1.:
				if a.estado==a.TOMBO: a.entrar(a.ABERTO,3.8-.18*a.fase+(1.35 if distrai else 0.))
				else:
					a.levantar()
					a.duracao = 1.57-.12*a.fase
					distrai = false
					tinta.set_shader_parameter("presa",Vector3.ZERO)
		a.ERGUER:
			_soltar(u)
			if u>=1.: a.entrar(a.BUSCAR)
		a.DERROTA:
			_venia(u,dt)
			return ativo
	if ativo:
		_girar("navio",Basis(Vector3.RIGHT,.05*sin(balanco)-impacto*.55))
		if not luta.ocupado() and menino.velocidade_plana<.1 and menino.entrada_movimento()==Vector2.ZERO:
			menino._virar_para((alvo if aberto() else fera.position)-menino.position,dt)
		_afastar(menino,2.38)
		_ajudar(dt)
	return true

func _recomecar() -> void:
	iniciar()
	golpes = 0
	distrai = false
	lado = 1. if (caju.position-fera.position).dot(fera.basis.x)>0. else -1.

func _assentar(afundar := 0.) -> void:
	var p := solo(fera.position)
	var dx := solo(p+Vector3.RIGHT).y-solo(p+Vector3.LEFT).y
	var dz := solo(p+Vector3.BACK).y-solo(p+Vector3.FORWARD).y
	var cima := Vector3(-dx,2.,-dz).normalized()
	fera.basis = Basis(Quaternion(Vector3.UP,cima))*Basis(Vector3.UP,giro)*ESCALA
	fera.position = p-Vector3.UP*(.022+afundar)

func _andar(destino: Vector3, dt: float) -> void:
	var d := (destino-fera.position).slide(Vector3.UP)
	if d.length()<.05:
		pose("parado",fmod(a.tempo/5.5,1.))
		return
	var avanco := d.limit_length(dt*(1.34+.16*a.fase))
	fera.position += avanco
	var sentido := -1. if avanco.dot(fera.basis.z)<0. else 1.
	passo = fposmod(passo+sentido*avanco.length()/.82,1.)
	pose("andar",passo)

func _avisar(dir: Vector3) -> void:
	rumo = dir
	giro = atan2(dir.x,dir.z)
	_assentar()
	a.avisar(golpes%2,2.15-.17*a.fase)
	golpes += 1
	ponto = fera.position if a.ataque==VARRIDA else solo(fera.position+rumo*2.08)
	tinta.set_shader_parameter("rumo",Vector2(dir.x,dir.z))
	tinta.set_shader_parameter("abertura",ARCO if a.ataque==VARRIDA else 0.)
	som.tocar("caranguejo",.87 if a.ataque==VARRIDA else .65)

func _marca(u: float) -> void:
	tinta.set_shader_parameter("zona",Vector4(ponto.x,ponto.z,ALCANCE if a.ataque==VARRIDA else ONDA,u))

func _girar(osso: String, rotacao: Basis) -> void:
	var i := ossos.find_bone(osso)
	var t := ossos.get_bone_global_pose(i)
	t.basis = rotacao*t.basis
	ossos.set_bone_global_pose(i,t)

func _gesto(u: float, preso := 0.) -> void:
	# A varrida desce de lado. Na pancada, as duas pinças tocam o chão juntas.
	var varre := a.ataque==VARRIDA
	var arma := smoothstep(.0,.57,u)
	var desce := smoothstep(.79,1.,u)
	pose("atacar" if varre else "atacar2",.39*arma+(.16 if varre else .23)*desce+(.07*preso if varre else 0.))
	if varre:
		# Projete o peito no fim da varrida, mantendo as patas plantadas.
		var i := ossos.find_bone("torax")
		var peito := ossos.get_bone_global_pose(i)
		peito.origin.z += .38*smoothstep(.86,1.,u)*(1.-smoothstep(.0,.75,preso))
		ossos.set_bone_global_pose(i,peito)
		_girar("bracoE",Basis(Vector3.UP,.51*arma-1.28*desce-.16*preso))
		_girar("bracoE",Basis(Vector3.RIGHT,.29*preso))
	else:
		_baixar(smoothstep(.88,1.,u))
	var garra := ossos.get_bone_global_pose(ossos.find_bone("pincaE")).origin
	alvo = ossos.to_global(garra+Vector3(0.,0.,.26))

func _baixar(peso: float) -> void:
	for braco in ["bracoD","bracoE"]: _girar(braco,Basis(Vector3.RIGHT,.43*peso))

func _soltar(u: float) -> void:
	var preso := 1.-smoothstep(.0,.54,u)
	pose("atacar" if a.ataque==VARRIDA else "atacar2",lerpf(.62,1.,smoothstep(.25,1.,u)))
	if a.ataque==VARRIDA:
		_girar("bracoE",Basis(Vector3.UP,-.93*preso))
		_girar("bracoE",Basis(Vector3.RIGHT,.29*preso))
	else: _baixar(preso)

func _golpear() -> void:
	var varre := a.ataque==VARRIDA
	var d := (menino.position-ponto).slide(Vector3.UP)
	var dentro := d.length()<=ONDA
	if varre: dentro = d.length()<=ALCANCE and d.normalized().dot(rumo)>=cos(ARCO)
	a.golpear()
	tinta.set_shader_parameter("zona",Vector4.ZERO)
	var areia := solo(alvo) if varre else ponto
	luta.chao.impacto_grande(areia,1.05 if varre else 1.65,.83)
	som.tocar("queda",1.12 if varre else .79)
	SomDaCena.tocar("travar_areia",areia,-4.)
	receber(dentro and menino.position.y-solo(menino.position).y<1.28,varre)

func _afastar(b: CharacterBody3D, r: float) -> void:
	var delta := (b.position-fera.position).slide(Vector3.UP)
	if delta.length()>=r: return
	var dir := delta.normalized() if delta.length()>.01 else rumo
	var p := fera.position+dir*r
	p.y = maxf(b.position.y,solo(p).y)
	b.position = p

func _ajudar(dt: float) -> void:
	# O próprio Caju contorna o casco e chama a atenção. O rei demora a se soltar.
	var lateral := fera.basis.x.normalized()*lado
	var meta := fera.position+lateral*2.85+fera.basis.z*(.45 if distrai else 2.7)
	var p := caju.position
	caju.position = p.move_toward(solo(meta),dt*4.8)
	_afastar(caju,2.42)
	if caju.position.distance_to(menino.position)<.86: caju.position += lateral*dt*4.8
	var v := (caju.position-p).slide(Vector3.UP)/dt
	var salto := .66*sin(PI*minf(1.,a.tempo/.53)) if distrai and a.estado==a.TOMBO else 0.
	caju.position.y = solo(caju.position).y+salto
	caju.velocidade_plana = v.length()
	caju._virar_para(v if v.length()>.1 else fera.position-p,dt)
	caju.corpo.rotation.y = caju.angulo_frente
	caju.olhar_para = fera.position+Vector3.UP*1.35
	caju._definir_estado(Companheiro.Estado.PULANDO if salto>.01 else Companheiro.Estado.CORRENDO if v.length()>.1 else Companheiro.Estado.PARADO)

func _venia(u: float, dt: float) -> void:
	if luta.process_mode!=PROCESS_MODE_DISABLED:
		perola("perola_rei_caranguejo")
		som.tocar("mico_feliz")
	if u<.88:
		_afastar(menino,2.38)
		if menino.velocidade_plana<.1: menino._virar_para(fera.position-menino.position,dt)
	var curva := smoothstep(.14,.43,u)*(1.-smoothstep(.52,.72,u))
	pose("derrota",.38*curva)
	_girar("torax",Basis(Vector3.RIGHT,.34*curva))
	for braco in ["bracoD","bracoE"]: _girar(braco,Basis(Vector3.RIGHT,-.31*curva))
	_girar("navio",Basis(Vector3.RIGHT,.25*curva+.05*sin(balanco)))
	_assentar(4.55*smoothstep(.68,1.,u))
	despedida(inverse_lerp(.69,1.,u),solo(fera.position)+Vector3.UP*1.35,Vector2(6.4,6.1))
	if u>=1.:
		ativo = false
		vivo = false
		fora = true
		hide()
		painel.hide()
		a.entrar(a.FIM)
