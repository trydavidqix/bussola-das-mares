extends "challenge.gd"
## Pátio da porta. A frente da malha é +Z.
const MORDIDA := 0
const CORRIDA := 1
const CAUDA := 2
const BOCA := 3.08
const LARGURA := 1.02
const ARCO := .34
const LEQUE := 1.04
const RABO := 2.72

class Avisos extends "panel.gd":
	func texto(s: String, y: float, tam: int, cor := CREME) -> void:
		super(s.replace("na pinça","no brilho").replace("  Rolar","  Role de lado"),y,tam,cor)

# A ilha só tem efeitos na arena distante. Este piso não altera os materiais dela.
class Piso extends Node:
	func impacto_grande(p: Vector3, _r: float, _forca: float) -> void:
		SomDaCena.tocar("pedra_impacto",p,-5.)

var os: Skeleton3D
var bloco: Node3D
var piso: Piso
var golpes := 0
var distrai := false
var rumo := Vector3.FORWARD
var inicio: Vector3
var fim: Vector3
var passo := 0.
var giro := 0.
var lado := 1.
var tocou := false
var tempo := 0.
var lento := 1.

func ligar(cap) -> void:
	c = cap
	menino = c.j
	caju = c.m
	nome = "Crocodilo da Ruína"
	altura = func(_x, _z): return 6.04
	centro = solo(Vector3(-32.28,0,32.2))
	raio = 4.95
	c.ilha.add_child(self)

func _montar() -> void:
	montar("res://combat/beasts/chefe-crocodilo-ruina.scn")
	# Usar o recorte de lente do jogo só nesta instância.
	var pele: MeshInstance3D = fera.find_child("Pele",true,false)
	var pintura: ShaderMaterial = pele.material_override
	var recorte := Shader.new()
	recorte.code = pintura.shader.code.replace("void fragment() {", """
#include "res://art/shaders/lens.gdshaderinc"
void fragment() {
	if (tapa_lente((INV_VIEW_MATRIX * vec4(VERTEX,1.)).xyz,FRAGCOORD.xy)) discard;""")
	pintura.shader = recorte
	pintura.set_shader_parameter("mapa",pele.mesh.get_meta("cor"))
	os = fera.find_child("Skeleton3D",true,false)
	var camada = painel.get_parent()
	painel.free()
	painel = Avisos.new()
	painel.jogo = self
	camada.add_child(painel)
	if not c.ilha.has_node("EfeitosDeChao"):
		piso = Piso.new()
		piso.name = "EfeitosDeChao"
		c.ilha.add_child(piso)
	# Mesma pedra das ruínas, sem copiar colisores ou scripts.
	var original = c.locais.get_node("Ruina/bloco_caido51")
	var malha = original if original is MeshInstance3D else original.find_children("*","MeshInstance3D",true,false)[0]
	bloco = Node3D.new()
	add_child(bloco)
	var pedra := MeshInstance3D.new()
	pedra.mesh = malha.mesh
	pedra.material_override = malha.material_override
	bloco.add_child(pedra)
	var caixa := pedra.get_aabb()
	# De pé, com a face longa transversal à trajetória.
	var eixo := caixa.get_longest_axis_index()
	var escala := 1.94/caixa.size[eixo]
	if eixo==0: pedra.rotation.z = PI*.5
	if eixo==2: pedra.rotation.x = PI*.5
	pedra.scale = Vector3.ONE*escala
	pedra.position = -(pedra.basis*caixa.get_center())+Vector3.UP*.94
	bloco.hide()
	# Uma faixa reta, em coordenadas da mesma marca do piloto.
	var local := Shader.new()
	local.code = tinta.shader.code.replace("if (abertura > 0.) {","""
		if (abertura < 0.) {
			r = dot(rel,rumo);
			borda = max(max(-r,r-zona.z), abs(dot(rel,vec2(-rumo.y,rumo.x)))+abertura);
		} else if (abertura > 0.) {""")
	tinta.shader = local
	tinta.set_shader_parameter("limite",raio)
	c.tela.objetivo("")
	c.ultimo_objetivo = ""
	c.apontador.hide()
	c.dupla.set_process_unhandled_input(false)
	c.dupla.set_physics_process(false)
	c.guardar("porta")
	_recomecar()

func _recomecar() -> void:
	iniciar()
	golpes = 0
	lento = 1.+.18*c.quedas_ruina
	distrai = false
	bloco.hide()
	tinta.set_shader_parameter("zona",Vector4.ZERO)
	tinta.set_shader_parameter("presa",Vector3.ZERO)
	var frente := -menino.referencia_camera.global_basis.z.slide(Vector3.UP).normalized()
	fera.position = centro+(solo(menino.position)+frente*4.35-centro).limit_length(2.85)
	if fera.position.distance_to(menino.position)<2.65:
		fera.position = centro+(centro-solo(menino.position)).normalized()*2.5
	rumo = (solo(menino.position)-fera.position).normalized()
	giro = atan2(rumo.x,rumo.z)
	fera.basis = Basis(Vector3.UP,giro)*.83
	fera.reset_physics_interpolation()
	lado = 1.
	a.entrar(a.ACORDAR,1.12)
	som.tocar("pedra")

func _girar(id: String, eixo: Vector3, angulo: float) -> void:
	var i := os.find_bone(id)
	var t := os.get_bone_global_pose(i)
	t.basis = Basis(eixo,angulo)*t.basis
	os.set_bone_global_pose(i,t)

func _andar(p: Vector3) -> void:
	var avanco := p-fera.position
	var sentido := -1. if avanco.dot(fera.basis.z)<0. else 1.
	passo = fposmod(passo+sentido*avanco.length()/(1.61*.83),1.)
	fera.position = p
	pose("andar",passo)

func _buscar(dt: float, d: Vector3) -> void:
	var frente := fera.basis.z.normalized()
	if a.ataque!=CAUDA and d.length()<RABO and frente.dot(d.normalized())<-.56:
		if a.tempo<1.28*lento:
			pose("sibilar",a.tempo/(1.28*lento))
			return
		_avisar(CAUDA,-frente)
		return
	var ang := atan2(d.x,d.z)
	var curva := giro+clampf(angle_difference(giro,ang),-dt*2.9,dt*2.9)
	passo = fmod(passo+absf(curva-giro)*.42,1.)
	giro = curva
	fera.basis = Basis(Vector3.UP,giro)*.83
	var corre := golpes%2==1
	var pronto := absf(angle_difference(giro,ang))<.12
	var meta := solo(menino.position)-d.normalized()*(4.15 if corre else BOCA-.10)
	meta = centro+(meta-centro).limit_length(3.42)
	if pronto and (meta-fera.position).length()>.045:
		_andar(fera.position.move_toward(meta,dt*(1.86+.25*a.fase)))
	elif not pronto: pose("andar",passo)
	else: pose("sibilar",fmod(a.tempo*.68,1.))
	if pronto and a.tempo>(2.39-.18*a.fase)*lento and (corre or d.length()<=BOCA):
		_avisar(CORRIDA if corre else MORDIDA,d.normalized())

func _avisar(tipo: int, dir: Vector3) -> void:
	rumo = dir
	inicio = fera.position
	golpes += 1
	a.avisar(tipo,(2.25-.18*a.fase)*lento)
	tocou = false
	tinta.set_shader_parameter("rumo",Vector2(dir.x,dir.z))
	tinta.set_shader_parameter("abertura",[ARCO,-LARGURA,LEQUE][tipo])
	if tipo==CORRIDA:
		# Interseção da reta da corrida com a borda circular do pátio.
		var v := inicio-centro
		var b := v.dot(dir)
		var dist := sqrt(b*b+raio*raio-v.length_squared())-b
		fim = inicio+dir*maxf(.1,dist-1.95)
		bloco.rotation.y = atan2(dir.x,dir.z)
		bloco.position = inicio+dir*(dist+.68)
		bloco.show()
	som.tocar("pedra",.78 if tipo==CORRIDA else 1.15)

# O focinho do modelo repousa de lado. Alinhar a ponta à mira congelada,
# distribuindo o arco entre pescoço e cabeça sem deslocar os pés.
func _morder(peso: float) -> void:
	var alvo_local := os.to_local(fera.position+rumo*2.25+Vector3.UP*.94)
	var cabeca := os.find_bone("cabeca")
	var ponta := os.get_bone_global_rest(cabeca).affine_inverse()*Vector3(1.393,2.59,2.352)
	for id in ["pescoco","cabeca"]:
		var i := os.find_bone(id)
		var t := os.get_bone_global_pose(i)
		var de := os.get_bone_global_pose(cabeca)*ponta-t.origin
		var para := alvo_local-t.origin
		var eixo := de.cross(para)
		if eixo.length()>.001:
			_girar(id,eixo.normalized(),minf(.52,de.angle_to(para))*peso)

func _varrer(fatia: float, peso: float) -> void:
	var raiz := os.get_bone_global_pose(os.find_bone("cauda1")).origin
	var ponta := os.get_bone_global_pose(os.find_bone("cauda6")).origin
	var de := (ponta-raiz).slide(Vector3.UP)
	var para := (Vector3.FORWARD.rotated(Vector3.UP,fatia)*3.2-raiz).slide(Vector3.UP)
	_girar("cauda1",Vector3.UP,de.signed_angle_to(para,Vector3.UP)*peso)

func _aviso(u: float) -> void:
	var r := BOCA
	match a.ataque:
		MORDIDA:
			pose("atacar",.6*u)
			_girar("coluna",Vector3.RIGHT,.29*smoothstep(.72,1.,u))
			_girar("queixo",Vector3.RIGHT,.42*sin(PI*u))
			_morder(smoothstep(.57,.98,u))
		CORRIDA:
			r = inicio.distance_to(fim)+1.95
			bloco.position.y = centro.y-2.1*(1.-smoothstep(0.,.32,u))
			pose("sibilar",u)
			_girar("coluna",Vector3.RIGHT,.32*u)
		CAUDA:
			r = RABO
			pose("atacar2",.61*u)
			_varrer(lerpf(-LEQUE,LEQUE,smoothstep(.81,1.,u)),smoothstep(.0,.45,u))
	tinta.set_shader_parameter("zona",Vector4(inicio.x,inicio.z,r,u))
	if u<1.: return
	a.golpear()
	if a.ataque==CORRIDA:
		som.tocar("arrancada",.86)
		a.duracao = inicio.distance_to(fim)*lento/(5.2+.45*a.fase)
	else:
		var d := solo(menino.position)-inicio
		var arco := ARCO if a.ataque==MORDIDA else LEQUE
		tinta.set_shader_parameter("zona",Vector4.ZERO)
		som.tocar("queda")
		receber(d.length()<=r and d.normalized().dot(rumo)>=cos(arco),a.ataque==MORDIDA)

func _golpe(u: float) -> void:
	if a.ataque==CORRIDA:
		var anterior := inicio.distance_to(fera.position)
		_andar(inicio.lerp(fim,u))
		_girar("coluna",Vector3.RIGHT,.33)
		_morder(.78+.22*u)
		var d := solo(menino.position)-inicio
		var z := d.dot(rumo)
		var ponta := inicio.distance_to(fera.position)+1.95
		tinta.set_shader_parameter("zona",Vector4(inicio.x,inicio.z,inicio.distance_to(fim)+1.95,u))
		if not tocou and z>=anterior and z<=ponta and absf(d.dot(fera.basis.x.normalized()))<=LARGURA:
			tocou = true
			receber(true,false)
		if u>=1.:
			tinta.set_shader_parameter("zona",Vector4.ZERO)
			luta.chao.impacto_grande(bloco.position,1.2,1.)
			faiscas(bloco.position+Vector3.UP*.72,Color("ffe096"))
	elif a.ataque==CAUDA:
		pose("atacar2",.61+.39*u)
		_varrer(LEQUE,1.-u)
	else:
		pose("atacar",.6+.4*u)
		_girar("coluna",Vector3.RIGHT,.29*(1.-u))
		_morder(1.-smoothstep(.0,.68,u))
	if u>=1.:
		a.tombar()
		acertos = 0
		distrai = a.ataque==CORRIDA or vida<=4
		if distrai: som.tocar("caju",1.14)

func _tonto(u: float) -> void:
	var t := a.tempo
	pose("dano",.5-.48*cos(t*4.6))
	_girar("coluna",Vector3.RIGHT,.24+.09*sin(tempo*4.)-impacto)
	_girar("pescoco",Vector3.UP,.33*sin(tempo*5.))
	var dir := (solo(menino.position)-fera.position).normalized()
	# Recolhe a cauda do lado oposto ao menino durante a abertura.
	if dir.dot(fera.basis.z)<-.1:
		_varrer(1.12 if dir.dot(fera.basis.x)>0. else -1.12,1.)
	alvo = fera.position+dir*.97+Vector3.UP*.8
	tinta.set_shader_parameter("presa",Vector3(alvo.x,alvo.z,.98 if aberto() else 0.))
	if u<1.: return
	if a.estado==a.TOMBO: a.entrar(a.ABERTO,3.8-.16*a.fase+(1.45 if distrai else 0.))
	else:
		a.levantar()
		a.duracao = 1.34*lento
		distrai = false
		tinta.set_shader_parameter("presa",Vector3.ZERO)

func _limitar(b: CharacterBody3D, r: float) -> void:
	var p := solo(b.position)
	var d := p-fera.position
	var dir := d.normalized() if d.length()>.001 else rumo
	if d.length()<r:
		if a.estado==a.GOLPE and a.ataque==CORRIDA:
			var x := fera.basis.x.normalized()
			var sinal := 1. if d.dot(x)>=0. else -1.
			dir = (dir+x*sinal*.38).normalized()
		p = fera.position+dir*r
	p = centro+(p-centro).limit_length(raio-.12)
	b.position = Vector3(p.x,b.position.y,p.z)

func _ajudar(dt: float) -> void:
	if c.segura: return
	var eixo := fera.basis.x.normalized()
	var p := caju.position
	var lateral := (menino.position-fera.position).dot(eixo)
	if absf(lateral)>.42: lado = -signf(lateral)
	var meta := fera.position+eixo*lado*2.3+fera.basis.z*(.5 if distrai else 1.8)
	caju.position = p.move_toward(meta,dt*4.6)
	_limitar(caju,1.68)
	if caju.position.distance_to(menino.position)<.86:
		caju.position += eixo*lado*dt*4.6
	var v := (caju.position-p).slide(Vector3.UP)/dt
	var salto := .68*sin(PI*a.tempo/.53) if distrai and a.estado==a.TOMBO else 0.
	caju.position.y = centro.y+salto
	caju.velocidade_plana = v.length()
	caju._virar_para(v if v.length()>.1 else fera.position-p,dt)
	caju.corpo.rotation.y = caju.angulo_frente
	caju.olhar_para = fera.position+Vector3.UP*1.35
	caju._definir_estado(Companheiro.Estado.PULANDO if salto>.01 else Companheiro.Estado.CORRENDO if v.length()>.1 else Companheiro.Estado.PARADO)

func _sair(u: float) -> bool:
	if luta.process_mode!=PROCESS_MODE_DISABLED:
		guardar()
		som.tocar("mico_feliz")
		bloco.hide()
		a.duracao = 1.88
		if c.segura: caju.set_physics_process(false)
	pose("derrota",u*.29)
	_girar("pescoco",Vector3.RIGHT,.15*sin(PI*u))
	despedida(inverse_lerp(.39,1.,u),fera.position+Vector3.UP*.92,Vector2(6.6,4.4))
	fera.scale = Vector3.ONE*.83*maxf(.001,1.-smoothstep(.48,.91,u))
	if u<1.: return true
	ativo = false
	c.dupla.set_process_unhandled_input(true)
	c.dupla.set_physics_process(true)
	c.quedas_ruina = -1
	c.guardar("porta")
	luta.queue_free()
	if piso: piso.queue_free()
	queue_free()
	return false

func atualizar(dt: float) -> bool:
	if not ativo:
		if c.dupla.atual()!=&"menino" or not c.entrada_trilha: return false
		if solo(menino.position).distance_to(centro)>raio-.15 and not c._nos_discos(): return false
		_montar()
	painel.queue_redraw()
	tempo += dt
	os.reset_bone_poses()
	if sentado>0.:
		tinta.set_shader_parameter("zona",Vector4.ZERO)
		pose("sibilar",1.-sentado*.5)
		if levantar(dt):
			c.quedas_ruina += 1
			if c.quedas_ruina>=4: a.entrar(a.DERROTA)
			else:
				c.guardar("porta")
				_recomecar()
		return true
	var u := relogio(dt)

	var d := solo(menino.position)-fera.position
	match a.estado:
		a.ACORDAR:
			pose("sibilar",u)
			if u>=1.: a.entrar(a.BUSCAR)
		a.BUSCAR: _buscar(dt/lento,d)
		a.AVISO: _aviso(u)
		a.GOLPE: _golpe(u)
		a.TOMBO,a.ABERTO: _tonto(u)
		a.ERGUER:
			pose("sibilar",u)
			_girar("pescoco",Vector3.UP,.085*sin(TAU*u))
			bloco.position.y = centro.y-2.1*u
			if u>=1.:
				bloco.hide()
				a.entrar(a.BUSCAR)
		a.DERROTA: return _sair(u)
	if sentado<=0.:
		var r := 2.18
		if a.ataque==MORDIDA and a.estado in [a.AVISO,a.GOLPE]:
			# Deixar a borda do escudo entre o focinho e a cabeça do menino.
			var frente := rumo.dot(d.normalized())
			r += .74*smoothstep(.72,.93,frente)*smoothstep(.0,.54,a.tempo if a.estado==a.AVISO else 1.)
		elif a.estado==a.GOLPE and a.ataque==CORRIDA: r = 1.52
		elif a.estado in [a.TOMBO,a.ABERTO]: r = 1.62
		elif a.estado==a.ERGUER: r = lerpf(1.62,2.18,smoothstep(.0,.6,u))
		_limitar(menino,r)
		if not luta.ocupado() and menino.velocidade_plana<.1:
			menino._virar_para(fera.position-menino.position,dt)
		_ajudar(dt)
	return true

# Mesmo efeito suave da arena das Rochas, na cor da luz da porta.
