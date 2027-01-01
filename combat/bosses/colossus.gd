extends "challenge.gd"
## Galeria da Fortaleza. O capítulo usa atores de cena. A dupla jogável
## e o piso físico existem só entre a porta e o primeiro monte de pedras.
const JOGO = preload("res://world/game.gd")
const ESCALA := .63
const PASSADA := 1.716 * ESCALA
const FUNDO := Vector3(12,3,-4.88)
const MURRO := 0
const PISAO := 1
const ONDA := 3.12
const PUNHO := .56
var ossos: Skeleton3D
var golpes := 0
var quedas := 0
var ponto := Vector3.ZERO
var peca: MeshInstance3D
var rodas: Array[Node3D] = []
var miolo: MeshInstance3D
var t := 0.
var giro := 0.
var lento := 1.
var onda: MeshInstance3D
var origem := Vector3.ZERO
var anterior: Array[Transform3D] = []
var clipe := ""
var mistura := 0.

class Painel extends "res://combat/bosses/panel.gd":
	func texto(s: String, y: float, tam: int, cor := CREME) -> void:
		if s.begins_with("No menu"): return
		super(s.replace("pinça","engrenagem"),y,tam,cor)

func ligar(cap) -> void:
	c = cap
	c.add_child(self)
	nome = "Colosso de Engrenagem"
	centro = Vector3(12,3,-3.6)
	raio = 4.6
	altura = func(_x,_z): return 3.
	c.j.rotation.y = 0.
	c.m.rotation.y = 0.
	c.j.position = Vector3(12,3,-1.84)
	c.m.position = Vector3(10.65,3,-2.16)
	quedas = c.bagagem.get("passagem_galeria",0)
	if quedas>=4: return
	c.j.hide()
	c.m.hide()
	var piso := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = Vector3(6,.4,8)
	forma.shape = caixa
	piso.add_child(forma)
	piso.position = centro-Vector3.UP*.2
	add_child(piso)
	menino = Jogador.new()
	menino.add_child(JOGO._capsula(.24,1.2))
	menino.position = c.j.position
	menino.referencia_camera = c.lente
	menino.gravidade = 22.
	menino.velocidade_andar = 2.6
	JOGO.veste(menino,"res://characters/menino.glb",Color(.87,.55,.4),.65,1.39)
	add_child(menino)
	var itens := preload("res://player/equipment/equipment.gd").new()
	menino.add_child(itens)
	for id in [&"mochila",&"faixa"]: itens.vestir(menino.corpo,id)
	caju = Companheiro.new()
	caju.jogador = menino
	caju.altura_quadril = .22
	caju.camera = c.lente
	caju.position = c.m.position
	caju.collision_layer = 0
	JOGO.veste(caju,"res://characters/mico.glb",Color(.42,.28,.27),.21,.45)
	add_child(caju)
	preload("res://effects/ground.gd").new().ligar(self,menino,caju)
	montar("res://combat/beasts/chefe-colosso-engrenagem.scn")
	ossos = fera.find_child("Skeleton3D",true,false)
	fera.scale = Vector3.ONE*ESCALA
	fera.find_child("Pele",true,false).material_override.set_shader_parameter("rebote",.66)
	var camada := painel.get_parent() as CanvasLayer
	painel.queue_free()
	painel = Painel.new()
	painel.jogo = self
	camada.add_child(painel)
	tinta.set_shader_parameter("limite",20.)
	_mecanismo()
	_reiniciar()

func _reiniciar() -> void:
	c.bagagem.passagem_galeria = quedas
	c.salvar()
	iniciar()
	vivo = true
	lento = 1.+quedas*.22
	golpes = 0
	menino.position = Vector3(12,3,-1.84)
	menino.velocity = Vector3.ZERO
	fera.position = FUNDO
	peca.hide()
	miolo.hide()
	a.entrar(a.BUSCAR,1.35*lento)

func atualizar(dt: float) -> bool:
	if not ativo: return false
	t += dt
	var u := relogio(dt)
	painel.queue_redraw()
	# Suavize a transição da passada ao pé plantado.
	var proximo := "parado"
	if sentado<=0.:
		if a.estado==a.BUSCAR or (a.estado==a.ERGUER and u>=.48): proximo = "andar"
		elif a.estado in [a.AVISO,a.GOLPE]: proximo = "atacar" if a.ataque==MURRO else "atacar2"
	if clipe!=proximo:
		anterior.clear()
		if clipe!="":
			for i in ossos.get_bone_count(): anterior.append(ossos.get_bone_pose(i))
		mistura = .16
		clipe = proximo
	ossos.reset_bone_poses()
	var abrir := 0.
	if sentado>0.:
		pose("parado",fmod(t*.55,1.))
		if levantar(dt):
			if quedas>=4: a.entrar(a.DERROTA,2.)
			else: _reiniciar()
	elif a.estado==a.BUSCAR:
		fera.position = FUNDO+Vector3.BACK*PASSADA*u
		pose("andar",u)
		if u>=1.: _aviso(MURRO)
	elif a.estado==a.AVISO:
		_gesto(u)
		var r := PUNHO if a.ataque==MURRO else ONDA
		tinta.set_shader_parameter("zona",Vector4(ponto.x,ponto.z,r,u))
		if u>=1.:
			tinta.set_shader_parameter("zona",Vector4.ZERO)
			a.golpear()
			var murro := a.ataque==MURRO
			som.tocar("martelo" if murro else "queda",.86)
			luta.chao.impacto_grande(ponto,.66 if murro else 2.2,.82)
			receber((menino.position-ponto).slide(Vector3.UP).length()<=r,murro)
			if sentado>0.:
				quedas += 1
				c.bagagem.passagem_galeria = quedas
				c.salvar()
	elif a.estado==a.GOLPE:
		_gesto(1.,u)
		if u>=1.:
			if a.ataque==MURRO: _aviso(PISAO)
			else:
				a.tombar()
				a.duracao = 1.12
				acertos = 0
				som.tocar("caju")
	elif a.estado in [a.TOMBO,a.ABERTO]:
		var preso := a.estado==a.ABERTO
		abrir = 1. if preso else smoothstep(.71,1.,u)
		_travar(1. if preso else smoothstep(0.,.78,u))
		if u>=1.:
			if preso:
				a.levantar()
				a.duracao = 1.9*lento
			else:
				som.tocar("ferrolho")
				a.entrar(a.ABERTO,4.2-.2*a.fase+quedas*.4)
	elif a.estado==a.ERGUER:
		abrir = 1.-smoothstep(0.,.25,u)
		if u<.48: _travar(1.-smoothstep(0.,.48,u))
		else:
			var volta := (1.-u)/.52
			fera.position = FUNDO+Vector3.BACK*PASSADA*volta
			pose("andar",volta)
		if u>=1.: a.entrar(a.BUSCAR,(1.35-.13*a.fase)*lento)
	elif a.estado==a.DERROTA:
		if luta.process_mode!=PROCESS_MODE_DISABLED:
			guardar()
			som.tocar("mico_feliz")
			caju.set_physics_process(false)
			c.bagagem.passagem_galeria = 4
			c.salvar()
		_travar(1.-smoothstep(0.,.34,u))
		despedida(inverse_lerp(.12,.64,u),fera.position+Vector3.UP*1.35,Vector2(5.1,5.3))
		if u>.32 and fera.visible:
			luta.chao.impacto_grande(fera.position,2.,1.)
			fera.hide()
		if u>=.64:
			ativo = false
			c.j.show()
			c.m.show()
			c.j.rotation.y = menino.angulo_frente
			c.m.rotation.y = caju.angulo_frente
			c.anim(c.j,&"parado")
			c.anim(c.m,&"parado")
			c.rota.clear()
			hide()
			painel.hide()
			return false
	if mistura>0.:
		mistura -= dt
		for i in anterior.size():
			ossos.set_bone_pose(i,ossos.get_bone_pose(i).interpolate_with(anterior[i],smoothstep(0.,.16,mistura)))
	_limitar()
	_ajudar(dt,abrir)
	return true

func _limitar() -> void:
	menino.position.x = clampf(menino.position.x,10.22,13.78)
	menino.position.z = clampf(menino.position.z,fera.position.z+1.18,-1.56)
	c.j.position = solo(menino.position)


func _aviso(tipo: int) -> void:
	golpes += 1
	a.avisar(tipo,(1.93-.16*a.fase)*lento)
	if tipo==MURRO:
		ponto = solo(fera.position+(menino.position-fera.position).slide(Vector3.UP).limit_length(2.04))
	else:
		ponto = fera.position+Vector3(.56,0,.24)*ESCALA
	tinta.set_shader_parameter("abertura",0.)
	tinta.set_shader_parameter("rumo",Vector2.DOWN)
	som.tocar("corrente",1.14 if tipo==MURRO else .82)

func _osso(n: String) -> Vector3:
	return ossos.to_global(ossos.get_bone_global_pose(ossos.find_bone(n)).origin)

func _girar(n: String, rot: Basis) -> void:
	var i := ossos.find_bone(n)
	var p := ossos.get_bone_global_pose(i)
	p.basis = rot*p.basis
	ossos.set_bone_global_pose(i,p)

func _gesto(u: float, recuperar := 0.) -> void:
	var peso := smoothstep(.72,1. if a.ataque==MURRO else .94,u)*(1.-recuperar)
	var arma := .39*u+.23*smoothstep(.78,1.,u)+.38*recuperar
	if a.ataque==MURRO:
		pose("atacar",arma)
		var meta := ponto+Vector3.UP*.91
		var dir := meta-fera.position
		_girar("cintura",Basis(Vector3.UP,atan2(dir.x,dir.z)*peso)*Basis(Vector3.RIGHT,.82*peso))
		var i := ossos.find_bone("cintura")
		var tronco := ossos.get_bone_global_pose(i)
		tronco.origin += dir.slide(Vector3.UP).normalized()*.32*peso
		ossos.set_bone_global_pose(i,tronco)
		for k in 4:
			for junta in ["palmaD","antebracoD","ombroD"]:
				var p := _osso(junta)
				var q := Quaternion((_osso("dedosD")-p).normalized(),(meta-p).normalized())
				_girar(junta,Basis(Quaternion.IDENTITY.slerp(q,peso*.82)))
	else:
		pose("atacar2",arma)
		var sobe := smoothstep(0.,.75,u)-smoothstep(.76,.94,u)
		_girar("coxaE",Basis(Vector3.RIGHT,-1.16*sobe-.27*peso))
		_girar("canelaE",Basis(Vector3.RIGHT,1.05*sobe))
		_girar("peE",Basis(Vector3.RIGHT,.11*sobe+.27*peso))

func _travar(k: float) -> void:
	pose("parado",fmod(t*.54,1.))
	_girar("cintura",Basis(Vector3.RIGHT,k*(-.22+.07*sin(t*6.)+impacto))*Basis(Vector3.UP,PI*k))
	_girar("peito",Basis(Vector3.RIGHT,k*(.37+.12*sin(5.*t))))

func _metal(r: float, cor: Color) -> MeshInstance3D:
	var no := MeshInstance3D.new()
	var cilindro := CylinderMesh.new()
	cilindro.top_radius = r
	cilindro.bottom_radius = r
	cilindro.height = .12
	cilindro.radial_segments = 12
	var mat := StandardMaterial3D.new()
	mat.albedo_color = cor
	mat.metallic = .18
	mat.emission_enabled = true
	mat.emission = cor*.24
	mat.roughness = .42
	cilindro.material = mat
	no.mesh = cilindro
	no.rotation.x = PI*.5
	return no

func _mecanismo() -> void:
	onda = MeshInstance3D.new()
	var aro := TorusMesh.new()
	aro.inner_radius = .945
	aro.outer_radius = 1.
	var luz := StandardMaterial3D.new()
	luz.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	luz.albedo_color = Color("ffcd67")
	aro.material = luz
	onda.mesh = aro
	onda.hide()
	add_child(onda)
	for lado in [-1,1]:
		var roda := Node3D.new()
		fera.add_child(roda)
		rodas.append(roda)
		var disco := _metal(.32,Color("d98934"))
		roda.add_child(disco)
		for i in 8:
			var dente := MeshInstance3D.new()
			var b := BoxMesh.new()
			b.size = Vector3(.14,.16,.11)
			b.material = disco.mesh.material
			dente.mesh = b
			dente.rotation.z = i*PI/4.
			dente.position = dente.basis.y*.33
			roda.add_child(dente)
		var eixo := _metal(.16,Color("503126"))
		eixo.position.z = .065
		roda.add_child(eixo)
		var parafuso := _metal(.086,Color("ffce72"))
		parafuso.position.z = .10
		roda.add_child(parafuso)
	peca = _metal(.13,Color("ffcc55"))
	add_child(peca)
	miolo = _metal(.32,Color("58ffda"))
	miolo.mesh.material.emission_enabled = true
	miolo.mesh.material.emission = Color("2ab69d")
	var tampa := _metal(.19,Color("145858"))
	tampa.rotation.x = 0.
	tampa.position.y = -.045
	miolo.add_child(tampa)
	var centro_luz := _metal(.12,Color("91ffef"))
	centro_luz.rotation.x = 0.
	centro_luz.position.y = -.08
	miolo.add_child(centro_luz)
	fera.add_child(miolo)

func _ajudar(dt: float, abrir: float) -> void:
	var p := caju.position
	var frente := (a.tempo/a.duracao-.94)/.06*.52 if a.estado==a.AVISO else .52+a.tempo*2.
	onda.visible = a.estado in [a.AVISO,a.GOLPE] and a.ataque==PISAO and frente>0. and frente<1.
	if onda.visible:
		onda.position = ponto+Vector3.UP*.075
		var r := ONDA*lerpf(.08,1.,frente)
		onda.scale = Vector3(r,1.,r)
	var joga := a.estado==a.TOMBO and sentado<=0.
	var salto := sin(PI*clampf((a.tempo-.1)/.7,0.,1.)) if joga else 0.
	var lado := 1. if caju.position.x>=12. else -1.
	if absf(menino.position.x-12.)>.96: lado = -signf(menino.position.x-12.)
	if a.estado==a.AVISO and a.ataque==PISAO and absf(menino.position.x-12.)<.6: lado = 1.
	var meta := Vector3(12.+lado*1.86,3.,fera.position.z+.69)
	caju.position = solo(p).move_toward(meta,dt*4.3)+Vector3.UP*.79*salto
	var v := (caju.position-p).slide(Vector3.UP)/dt
	caju.velocidade_plana = v.length()
	caju._virar_para(v if v.length()>.1 else fera.position-p,dt)
	caju.corpo.rotation.y = caju.angulo_frente
	caju.olhar_para = fera.position+Vector3.UP*1.5
	caju._definir_estado(Companheiro.Estado.PULANDO if salto>.01 else Companheiro.Estado.CORRENDO if v.length()>.1 else Companheiro.Estado.PARADO)
	if not luta.ocupado() and menino.velocidade_plana<.1:
		menino._virar_para((alvo if aberto() else fera.position)-menino.position,dt)
	var eixo := ossos.get_bone_global_pose(ossos.find_bone("cintura"))
	var base := eixo.basis*ossos.get_bone_global_rest(ossos.find_bone("cintura")).basis.inverse()
	var costas := eixo.origin+base*Vector3(0,-.08,-.69)
	giro += dt*(1.-abrir)*2.5
	for i in 2:
		var s := 2*i-1
		rodas[i].basis = base*Basis(Vector3.UP,PI)*Basis(Vector3.BACK,s*giro+i*.39)
		rodas[i].position = costas+base.x*s*(.37+.39*abrir)
	miolo.visible = abrir>.05
	miolo.basis = base*Basis(Vector3.RIGHT,PI*.5)*maxf(.01,abrir)
	miolo.position = costas-base.z*.27*abrir
	alvo = miolo.global_position
	tinta.set_shader_parameter("presa",Vector3(alvo.x,alvo.z,.96 if aberto() else 0.))
	if joga and a.tempo<=.35: origem = caju.position+Vector3.UP*.44
	peca.visible = joga and a.tempo>.34 and a.tempo<.9
	if peca.visible:
		var f := (a.tempo-.34)/.56
		peca.position = origem.lerp(alvo,f)+Vector3.UP*sin(f*PI)*.78
		peca.rotation.y = f*TAU
		if a.tempo+dt>=.9: faiscas(alvo,Color("ffdb54"))
	c.m.position = solo(caju.position)
