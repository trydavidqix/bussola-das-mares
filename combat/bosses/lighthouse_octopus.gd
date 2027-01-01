extends "challenge.gd"

const Perfil = preload("res://menu/campaign.gd")
const CHAVE = "quedas_farol"
const ARCO = .77
const DISCO = 1.24
const PASSO = Vector3(100.5,0,65.3)
var quedas := 0
var golpes := 0
var ossos: Skeleton3D
var rumo := Vector3.RIGHT
var ponto := Vector3.ZERO
var distancia := 0.
var tempo := 0.
var ajuda := false
var luz: OmniLight3D
var feixe: Node3D
var devagar := 1.

class Avisos extends "panel.gd":
	func texto(s: String, y: float, tam: int, cor := CREME) -> void:
		if s.contains("Defender"):
			s = "Defenda!" if jogo.a.ataque==0 else "Role!"
		super(s.replace("pinça","ponta"),y,tam,cor)

func ligar(cap, retomando := false) -> void:
	c = cap
	menino = c.vila.menino
	caju = c.vila.mico
	altura = c.ilha.altura
	nome = "Polvo do Farol"
	centro = solo(Vector3(100.5,0,62.1))
	raio = 4.35
	c.vila.add_child(self)
	if retomando:
		quedas = clampi(Perfil.carga.get(CHAVE,0),0,3)
		_posicionar()
	else:
		_gravar()

func _posicionar() -> void:
	c._poe(menino,solo(PASSO)+Vector3.UP*.05,0.)
	c._poe(caju,solo(PASSO+Vector3.RIGHT)+Vector3.UP*.05,0.)

func _gravar(fim := false) -> void:
	# A viagem já salva a porta. Só os pontos novos e pendentes levam o contador.
	if get_tree().has_meta("campanha"):
		if fim: Perfil.carga.erase(CHAVE)
		else: Perfil.carga[CHAVE] = quedas
		get_tree().get_meta("campanha").call({"passo":&"farol","trecho":"porta","hora":c.historia.relogio.atual})

func _entrar() -> void:
	if not fera:
		montar("res://combat/beasts/chefe-polvo-farol.scn")
		ossos = fera.find_child("Skeleton3D",true,false)
		painel.set_script(Avisos)
		painel.jogo = self
		luz = OmniLight3D.new()
		luz.omni_range = 6.
		luz.light_color = Color("ffe6ae")
		add_child(luz)
		feixe = c.ilha.torre.feixe_pivo
	c.dupla.ativa = false
	c._braco.peso = 0.
	c.tela.objetivo("")
	c.convite.hide()
	show()
	painel.show()
	_reiniciar()
	fera.position = centro
	reset_physics_interpolation()
	_gravar()

func _reiniciar() -> void:
	iniciar()
	golpes = 0
	ajuda = false
	devagar = 1.+.18*quedas
	a.entrar(a.ACORDAR,1.3)

func _sair(fim: bool) -> void:
	if luta.process_mode!=PROCESS_MODE_DISABLED: guardar()
	ativo = false
	feixe.rotation.x = 0.
	c.dupla.ativa = true
	c._braco.peso = .85
	c.convite.show()
	c.objetivo()
	painel.hide()
	hide()
	if fim:
		_gravar(true)
		c.polvo = null
		queue_free()


func atualizar(dt: float) -> bool:
	var d := (menino.position-centro).slide(Vector3.UP)
	if not ativo:
		if c.historia.get_parent().get("carta") and c.historia.get_parent().carta.aberta: return true
		if c.dupla._voando: return true
		var porta: Vector3 = c._marca(c.ilha,"porta")
		if c._longe(c._quem().global_position,porta)<2.1 and absf(c._quem().global_position.y-porta.y)<1.9:
			_posicionar()
		elif d.length()>raio or absf(menino.position.y-centro.y)>1.:
			return false
		elif not menino.is_on_floor(): return false
		_entrar()
	if luta.acao==&"tombo" and d.length()>raio-.38:
		menino.position -= d-d.limit_length(raio-.38)
	if sentado<=0. and a.estado!=a.DERROTA and (menino.position-centro).slide(Vector3.UP).length()>raio+.15:
		_sair(false)
		return false
	c.tela.objetivo("")
	tempo += dt
	painel.queue_redraw()
	var u := relogio(dt)
	if sentado>0.:
		_nadar()
		if levantar(dt):
			if quedas>=4: a.entrar(a.DERROTA,2.4)
			else: _reiniciar()
		return true
	match a.estado:
		a.ACORDAR,a.BUSCAR:
			_buscar(dt,u)
		a.AVISO:
			_gesto(u,0.)
			tinta.set_shader_parameter("zona",Vector4(ponto.x,ponto.z,distancia if a.ataque==0 else DISCO,u))
			if u>=1.: _golpear()
		a.GOLPE:
			_gesto(1.,u)
			if u>=1.:
				a.tombar()
				acertos = 0
				ajuda = golpes%2==0 or vida<=4
				if ajuda: som.tocar("caju")
		a.TOMBO,a.ABERTO:
			_gesto(1.,1.)
			if a.estado==a.TOMBO:
				if u>=1.: a.entrar(a.ABERTO,(4.6 if ajuda else 3.25)+.35*quedas)
			else:
				tinta.set_shader_parameter("presa",Vector3(alvo.x,alvo.z,1. if aberto() else 0.))
				if u>=1.:
					tinta.set_shader_parameter("presa",Vector3.ZERO)
					a.levantar()
		a.ERGUER:
			_gesto(1.,1.,u)
			if u>=1.: a.entrar(a.BUSCAR)
		a.DERROTA:
			_despedir(u)
			return true
	var longe := (menino.position-fera.position).slide(Vector3.UP)
	if longe.length()<2.12 and a.estado!=a.ACORDAR:
		menino.position += (rumo if longe.is_zero_approx() else longe.normalized())*(2.12-longe.length())
	if not luta.ocupado() and menino.velocidade_plana<.1:
		menino._virar_para((alvo if aberto() else fera.position)-menino.position,dt)
	_ajudar(dt,u)
	return true

func _nadar() -> void:
	for i in range(1,4): ossos.reset_bone_pose(ossos.find_bone("t0_"+str(i)))
	pose("nadar",fmod(tempo*.58,1.))
	fera.position.y = centro.y+.045+.11*sin(tempo*4.)

func _buscar(dt: float,u: float) -> void:
	var de := (menino.position-fera.position).slide(Vector3.UP)
	var vista := menino.referencia_camera.global_basis.z.slide(Vector3.UP).normalized()
	var lado := .46*sin(2.4*a.tempo)*(1. if golpes%2==0 else -1.)
	var destino := menino.position-vista.rotated(Vector3.UP,lado)*3.42
	destino = centro+(destino-centro).slide(Vector3.UP).limit_length(2.55)
	if (destino-menino.position).slide(Vector3.UP).length()<2.85:
		destino = menino.position-(menino.position-centro).slide(Vector3.UP).normalized()*3.18
	var avanco := (destino-fera.position).slide(Vector3.UP).limit_length(dt*2.9/devagar)
	if (de-avanco).length()>2.55 or de.dot(avanco)<0.: fera.position += avanco
	else: fera.position += de.cross(Vector3.UP).normalized()*dt*2.7
	_nadar()
	de = (menino.position-fera.position).slide(Vector3.UP)
	fera.rotation.y = atan2(de.x,de.z)
	fera.scale = Vector3.ONE*.69
	if a.estado==a.ACORDAR:
		fera.scale *= smoothstep(0.,.75,u)
		if u>=1.: a.entrar(a.BUSCAR)
	elif a.tempo>(2.65-.22*a.fase)*devagar and de.length()<=3.95:
		rumo = de.normalized()
		distancia = de.length()+.22
		a.avisar(golpes%2,(2.25-.18*a.fase)*devagar)
		golpes += 1
		ponto = solo(fera.position if a.ataque==0 else menino.position)
		tinta.set_shader_parameter("rumo",Vector2(rumo.x,rumo.z))
		tinta.set_shader_parameter("abertura",ARCO if a.ataque==0 else 0.)
		som.tocar("roupa",.78 if a.ataque==0 else 1.25)

func _gesto(u: float, prender: float, soltar := 0.) -> void:
	# A corrente leva o corpo. Só a ponta do braço dianteiro fica ancorada.
	var armar := smoothstep(0.,.63,u)
	var bater := smoothstep(.78,1.,u)
	var peso := armar*(1.-smoothstep(.06,.98,soltar))
	for i in range(1,4): ossos.reset_bone_pose(ossos.find_bone("t0_"+str(i)))
	pose("atacar",.36*armar+.24*bater+.4*soltar)
	fera.position.y = centro.y+.055+.105*sin(tempo*4.)+.19*impacto
	fera.rotation.z = .065*sin(tempo*3.1)
	var angulo := (ARCO*(1.-bater)-.29*prender-.43*sin(PI*prender)) if a.ataque==0 else 0.
	var alto := (.23 if a.ataque==0 else 3.12)*(1.-bater)
	var alcance := distancia-.22-(.42 if a.ataque==0 else 0.)-.69*prender
	if a.ataque==1: alcance -= 1.4*(1.-bater)
	var base := solo(fera.position)
	# As ventosas ficam acima da origem do ?ltimo osso no clipe de ataque.
	var fim := solo(base+rumo.rotated(Vector3.UP,angulo)*alcance)
	var contato := lerpf(.13,-.134,prender) if a.ataque==0 else -.134
	fim.y += alto+lerpf(.40,contato,bater)
	var raiz := ossos.to_global(ossos.get_bone_global_pose(ossos.find_bone("t0_0")).origin)
	var curva := Vector3.UP*(.58*(1.-bater)-.14*bater)+fera.basis.x*(1.-bater)*(.82 if a.ataque==1 else 0.)
	for i in range(1,4):
		var id := ossos.find_bone("t0_"+str(i))
		var t := ossos.get_bone_global_pose(id)
		var k := i/3.
		var p := raiz.lerp(fim,k)+curva*sin(k*PI)
		t.origin = t.origin.lerp(ossos.to_local(p),peso)
		ossos.set_bone_global_pose(id,t)
		if i==3: alvo = ossos.to_global(t.origin)+Vector3.UP*.28

func _golpear() -> void:
	var d := (menino.position-ponto).slide(Vector3.UP)
	var varre := a.ataque==0
	var dentro := d.length()<=DISCO
	if varre: dentro = d.length()<=distancia and d.normalized().dot(rumo)>=cos(ARCO)
	a.golpear()
	tinta.set_shader_parameter("zona",Vector4.ZERO)
	luta.chao.impacto_grande(solo(alvo),1. if varre else DISCO,.8)
	som.tocar("queda",1.17 if varre else .74)
	receber(dentro,varre)
	if sentado>0.:
		quedas += 1
		if quedas<4: _gravar()

func _ajudar(dt: float,u: float) -> void:
	var vira := ajuda and a.estado in [a.TOMBO,a.ABERTO]
	var peso := (smoothstep(0.,1.,u) if a.estado==a.TOMBO else 1.-smoothstep(.78,1.,u)) if vira else 0.
	var lateral := fera.basis.x.normalized()
	var meta := fera.position+lateral*2.27+fera.basis.z*2.15
	meta = centro+(meta-centro).slide(Vector3.UP).limit_length(3.35)
	var de := caju.position
	caju.position = de.move_toward(solo(meta),dt*4.4)
	var v := (caju.position-de).slide(Vector3.UP)/dt
	var salto := .68*sin(PI*u) if vira and a.estado==a.TOMBO else 0.
	caju.position.y = solo(caju.position).y+salto
	caju.velocidade_plana = v.length()
	caju._virar_para(v if v.length()>.1 else feixe.global_position-de,dt)
	caju.corpo.rotation.y = caju.angulo_frente
	caju.olhar_para = feixe.global_position if vira else fera.position+Vector3.UP*1.4
	caju._definir_estado(Companheiro.Estado.PULANDO if salto>.01 else Companheiro.Estado.CORRENDO if v.length()>.1 else Companheiro.Estado.PARADO)
	var p := fera.position+Vector3.UP*1.7
	if vira:
		var local: Vector3 = feixe.get_parent().to_local(p)-feixe.position
		c.ilha.torre.definir_angulo_feixe(lerp_angle(feixe.rotation.y,atan2(-local.x,-local.z),peso))
		feixe.rotation.x = (asin(local.normalized().y)+.087)*peso
	else: feixe.rotation.x = 0.
	luz.position = p+fera.basis.z*2.8+Vector3.UP
	luz.light_energy = 1.22+3.1*peso

func _despedir(u: float) -> void:
	if luta.process_mode!=PROCESS_MODE_DISABLED:
		guardar()
		som.tocar("mico_feliz")
		feixe.rotation.x = 0.
	pose("derrota",u*.73)
	fera.position.y = centro.y+.22+.62*sin(PI*u)
	fera.scale = Vector3.ONE*maxf(.001,.69*(1.-smoothstep(.48,.88,u)))
	despedida(inverse_lerp(.44,1.,u),fera.position+Vector3.UP*.88,Vector2(6.,4.7),Color("95cfff"))
	if u>=1.: _sair(true)
