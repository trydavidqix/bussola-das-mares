extends "res://combat/bosses/animated_boss.gd"
## Só na visita livre. O ferrão e as fitas de ar usam a mira congelada da marca.
const PICADA := 0
const VENTO := 1
const DISCO := 1.32
const ARCO := .70
const ALCANCE := 4.65
const ESCALA := .77
var golpes := 0
var distrai := false
var fora := false
var lado := 1.
var tempo := 0.
var giro := 0.
var rumo := Vector3.BACK
var origem := Vector3.ZERO
var ponto := Vector3.ZERO
var partida := Vector3.ZERO
var pouso := Vector3.ZERO
var vento := ImmediateMesh.new()
var ar := StandardMaterial3D.new()

class Painel extends "panel.gd":
	func texto(s: String, y: float, tam: int, cor := CREME) -> void:
		if s.begins_with("No menu"): return
		super(s.replace("na pinça","na vespa"),y,tam,cor)

func ligar(cap) -> void:
	c = cap
	menino = c.j
	caju = c.m
	var ilha := menino.get_parent()
	altura = ilha.altura
	nome = "Rainha Vespa"
	centro = solo(Vector3(-128.,0.,112.))
	raio = 6.
	ilha.add_child(self)

func _montar() -> void:
	montar("res://combat/beasts/chefe-rainha-vespa.scn")
	ossos = fera.find_child("Skeleton3D",true,false)
	var camada := painel.get_parent() as CanvasLayer
	painel.free()
	painel = Painel.new()
	painel.jogo = self
	camada.add_child(painel)
	var ilha := menino.get_parent()
	if not ilha.has_node("EfeitosDeChao"):
		preload("res://effects/ground.gd").new().ligar(ilha,menino,caju)
	var pele: MeshInstance3D = fera.find_child("Pele",true,false)
	var mat: ShaderMaterial = pele.material_override
	var pintura := Shader.new()
	pintura.code = mat.shader.code.replace("void fragment() {", """
#include "res://art/shaders/lens.gdshaderinc"
void fragment() {
	if (tapa_lente((INV_VIEW_MATRIX * vec4(VERTEX,1.)).xyz,FRAGCOORD.xy)) discard;
""")
	mat.shader = pintura
	mat.set_shader_parameter("mapa",pele.mesh.get_meta("cor"))
	var fitas := MeshInstance3D.new()
	fitas.mesh = vento
	fitas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(fitas)
	ar.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ar.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ar.cull_mode = BaseMaterial3D.CULL_DISABLED
	ar.vertex_color_use_as_albedo = true

func atualizar(dt: float) -> bool:
	var d := (menino.position-centro).slide(Vector3.UP)
	if fora:
		if d.length()<=raio: return false
		fora = false
	if d.length()>12. and not ativo:
		if vivo:
			hide()
			painel.hide()
			vivo = false
		return false
	if not fera: _montar()
	if not vivo:
		vivo = true
		show()
		painel.show()
		fera.position = centro+Vector3.UP*.54
		giro = atan2(d.x,d.z)
		a.entrar(a.MONTE)
		reset_physics_interpolation()
	if ativo and d.length()>raio and a.estado!=a.DERROTA:
		guardar()
		ativo = false
		vento.clear_surfaces()
		a.entrar(a.MONTE)
	if not ativo and d.length()<=raio: _iniciar()
	painel.queue_redraw()
	tempo += dt
	mistura = maxf(0.,mistura-dt)
	var u := relogio(dt)
	if sentado>0.:
		_voar(centro,dt)
		if levantar(dt): _iniciar()
		return true
	match a.estado:
		a.MONTE:
			_voar(centro+Vector3(sin(tempo*1.6),0.,cos(tempo)*.75),dt)
		a.BUSCAR:
			# Sem mexer na câmera, faz a curva pelo campo de visão do menino.
			var frente := -menino.referencia_camera.global_basis.z.slide(Vector3.UP).normalized()
			var curva := lado*lerpf(-1.22,.39,smoothstep(0.,2.55-.18*a.fase,a.tempo))
			var meta := menino.position+frente.rotated(Vector3.UP,curva)*3.36
			_voar(meta,dt)
			var dir := (menino.position-fera.position).slide(Vector3.UP)
			if a.tempo>=2.6-.18*a.fase and dir.length()>=2.45 and dir.length()<3.86 and absf(angle_difference(giro,atan2(dir.x,dir.z)))<.24:
				_avisar(dir.normalized())
		a.AVISO:
			_gesto(u)
			var r := DISCO if a.ataque==PICADA else ALCANCE
			tinta.set_shader_parameter("zona",Vector4(ponto.x,ponto.z,r,u))
			if u>=1.: _golpear()
		a.GOLPE:
			_gesto(1.,u)
			if u>=1.:
				a.tombar()
				acertos = 0
				distrai = a.ataque==VENTO or vida<=4
				if distrai: som.tocar("caju",1.23)
		a.TOMBO,a.ABERTO:
			_gesto(1.,1.)
			tinta.set_shader_parameter("presa",Vector3(alvo.x,alvo.z,.96 if aberto() else 0.))
			if u>=1.:
				if a.estado==a.TOMBO:
					a.entrar(a.ABERTO,3.55-.14*a.fase+(1.25 if distrai else 0.))
				else:
					a.levantar()
					a.duracao = 1.19
					partida = fera.position
					lado *= -1.
					distrai = false
					tinta.set_shader_parameter("presa",Vector3.ZERO)
		a.ERGUER:
			_soltar(u)
			if u>=1.: a.entrar(a.BUSCAR)
		a.DERROTA:
			_partir(u)
			return ativo
	if ativo and sentado<=0.:
		if not luta.ocupado() and menino.velocidade_plana<.1 and menino.entrada_movimento()==Vector2.ZERO:
			menino._virar_para((alvo if aberto() else fera.position)-menino.position,dt)
		if a.estado in [a.TOMBO,a.ABERTO]:
			var peito := _osso("peito")
			var separacao := (menino.position-peito).slide(Vector3.UP)
			if separacao.length()<.74:
				var normal := separacao.normalized() if separacao.length()>.01 else rumo
				menino.position += normal*(.74-separacao.length())
		_ajudar(dt)
	return ativo

func _iniciar() -> void:
	iniciar()
	golpes = 0
	distrai = false
	lado = 1.


func _voar(meta: Vector3, dt: float) -> void:
	_animar("voar",fmod(tempo*1.3,1.))
	var deslocamento := (meta-fera.position).slide(Vector3.UP).limit_length(dt*(4.4+.48*a.fase))
	fera.position += deslocamento
	fera.position.y = move_toward(fera.position.y,solo(fera.position).y+.45+.21*sin(tempo*5.),dt*3.)
	var dir := menino.position-fera.position
	giro = rotate_toward(giro,atan2(dir.x,dir.z),dt*5.)
	var banco := deslocamento.dot(Vector3.RIGHT.rotated(Vector3.UP,giro))/dt
	fera.basis = Basis(Vector3.UP,giro)*Basis(Vector3.BACK,-banco*.046)*ESCALA

func _avisar(dir: Vector3) -> void:
	rumo = dir
	giro = atan2(dir.x,dir.z)
	origem = fera.position
	a.avisar(golpes%2,2.14-.15*a.fase)
	golpes += 1
	ponto = solo(menino.position-rumo*.48) if a.ataque==PICADA else solo(origem)
	tinta.set_shader_parameter("rumo",Vector2(dir.x,dir.z))
	tinta.set_shader_parameter("abertura",0. if a.ataque==PICADA else ARCO)
	som.tocar("asas",.86 if a.ataque==PICADA else 1.17)


func _rodar(id: String, rotacao: Basis) -> void:
	var i := ossos.find_bone(id)
	var t := ossos.get_bone_global_pose(i)
	t.basis = rotacao*t.basis
	ossos.set_bone_global_pose(i,t)

func ponta() -> Vector3:
	return _osso("ferrao3")

func _gesto(u: float, preso := 0.) -> void:
	var arma := smoothstep(0.,.62,u)
	var desce := smoothstep(.76,1.,u)
	var agito := sin(tempo*8.)
	var peso := smoothstep(.0,1.,preso)
	fera.basis = Basis(Vector3.UP,giro)*ESCALA
	if a.ataque==PICADA:
		_animar("atacar2",.41*arma+.20*desce+(.022*agito+.03)*peso)
		fera.position = origem+Vector3.UP*(.60*arma+.11*agito)-rumo*.36*arma
		# No clipe o ferrão aponta para cima. Dobre as duas juntas
		# no mergulho e use a ponta como pivô enquanto se debate.
		_rodar("ferrao1",Basis(Vector3.RIGHT,.42*desce+.60*peso))
		_rodar("ferrao2",Basis(Vector3.RIGHT,.56*desce+.76*peso))
		fera.basis *= Basis(Vector3.BACK,.13*agito*peso)
		var fixo := ponto+Vector3.UP*lerpf(.84,.055,peso)
		fera.position += (fixo-ponta())*desce
		alvo = ponto+Vector3.UP*.52-rumo*.32
	else:
		_animar("zumbir",fmod(tempo*.72,1.))
		var chama := smoothstep(0.,.45,a.tempo) if a.estado==a.TOMBO else 1.
		var volta := lado*(.14*sin(tempo*4.)+.48*float(distrai)*chama)
		fera.basis = Basis(Vector3.UP,giro+volta)*Basis(Vector3.RIGHT,.32*desce-.23*arma+.09*agito)*ESCALA
		fera.position = origem+Vector3.UP*(.28*arma+.14*agito)
		# Depois do contato, acompanhe o deslocamento lateral da rolagem.
		# A abertura fica ao alcance mesmo junto ao limite do desafio.
		if a.estado==a.GOLPE:
			var direita := menino.referencia_camera.global_basis.x.slide(Vector3.UP).normalized()
			var base := ponto+rumo*.94
			var ajuste := clampf((menino.position-base).dot(direita),-1.42,1.42)
			var destino := base+direita*ajuste
			pouso = centro+(destino-centro).slide(Vector3.UP).limit_length(raio-.95)
		fera.position = fera.position.lerp(pouso+Vector3.UP*(.14+.09*agito),peso)
		alvo = fera.position+rumo*.33+Vector3.UP*.89
		_rajada(.66*smoothstep(.71,1.,u)+.34*preso)
	var batida := sin(tempo*(27. if a.ataque==VENTO else 19.))*(.49 if a.ataque==VENTO else .28)
	for asa in ["asaE","asaD","asaBE","asaBD"]:
		_rodar(asa,Basis(Vector3.BACK,batida if asa.ends_with("E") else -batida))
	if preso>0.:
		_rodar("cabeca",Basis(Vector3.UP,lado*(.23*agito+.32*float(distrai)))*Basis(Vector3.RIGHT,-impacto*1.6))

func _soltar(u: float) -> void:
	_animar("voar",fmod(tempo*1.3,1.))
	var deslocar := -rumo*1.6+Vector3.RIGHT.rotated(Vector3.UP,giro)*lado*1.45
	fera.position = partida.lerp(solo(partida+deslocar)+Vector3.UP*.45,smoothstep(0.,1.,u))+Vector3.UP*.57*sin(PI*u)
	fera.basis = Basis(Vector3.UP,giro)*Basis(Vector3.BACK,-lado*.25*sin(PI*u))*ESCALA

func _golpear() -> void:
	var d := (menino.position-ponto).slide(Vector3.UP)
	var picada := a.ataque==PICADA
	var dentro := d.length()<=DISCO
	if not picada:
		dentro = d.length()<=ALCANCE and d.dot(rumo)>=d.length()*cos(ARCO)
	a.golpear()
	tinta.set_shader_parameter("zona",Vector4.ZERO)
	receber(dentro,picada)
	if picada:
		som.tocar("queda",1.24)
		luta.chao.impacto_grande(ponto,.91,.7)
	else: som.tocar("roupa" if a.calmo else "rajada")
	if sentado>0.: vento.clear_surfaces()

func _rajada(t: float) -> void:
	vento.clear_surfaces()
	if t<=.045 or t>=1.: return
	# Três cristas afiladas percorrem o mesmo setor até o contato.
	vento.surface_begin(Mesh.PRIMITIVE_TRIANGLES,ar)
	for k in 3:
		var r := ALCANCE*smoothstep(0.,.66,t)-.34*k
		if r<=.05: continue
		var anterior_baixo := Vector3.ZERO
		var anterior_alto := Vector3.ZERO
		for i in 25:
			var f := i/24.
			var dir := rumo.rotated(Vector3.UP,ARCO*(f*2.-1.))
			var h := .23+k*.24+.15*sin(TAU*f+k+tempo*7.)
			var baixo := solo(ponto+dir*r)+Vector3.UP*h
			var alto := baixo+(Vector3.UP-dir)*(.077*sin(PI*f))
			vento.surface_set_color(Color(1.,.96,.68,(1.-smoothstep(.66,1.,t))*.82))
			if i>0:
				for v in [anterior_baixo,anterior_alto,alto,anterior_baixo,alto,baixo]:
					vento.surface_add_vertex(v)
			anterior_baixo = baixo
			anterior_alto = alto
	vento.surface_end()

func _ajudar(dt: float) -> void:
	var lateral := Vector3.RIGHT.rotated(Vector3.UP,giro)*lado
	var meta := fera.position+lateral*1.93+Vector3.BACK.rotated(Vector3.UP,giro)*(.28 if distrai else 1.1)
	if meta.distance_to(menino.position)<1.25: meta -= rumo*1.52
	var p := caju.position
	caju.position = p.move_toward(solo(meta),dt*4.8)
	var v := (caju.position-p).slide(Vector3.UP)/dt
	var salto := .72*sin(PI*minf(1.,a.tempo/.53)) if distrai and a.estado==a.TOMBO else 0.
	caju.position.y = solo(caju.position).y+salto
	caju.velocidade_plana = v.length()
	caju._virar_para(v if v.length()>.1 else fera.position-p,dt)
	caju.corpo.rotation.y = caju.angulo_frente
	caju.olhar_para = fera.position+Vector3.UP*1.25
	caju._definir_estado(Companheiro.Estado.PULANDO if salto>.01 else Companheiro.Estado.CORRENDO if v.length()>.1 else Companheiro.Estado.PARADO)

func _partir(u: float) -> void:
	if luta.process_mode!=PROCESS_MODE_DISABLED:
		partida = fera.position
		perola("perola_rainha_vespa")
		som.tocar("mico_feliz")
	if u<.27:
		_animar("dano",u*3.6)
	else:
		_animar("voar",fmod(tempo*1.3,1.))
	var volta := smoothstep(.27,.53,u)
	var voo := smoothstep(.39,1.,u)
	fera.basis = Basis(Vector3.UP,giro+lado*PI*volta)*Basis(Vector3.RIGHT,.16*sin(tempo*6.))*ESCALA
	fera.position = partida-rumo*voo*23.+Vector3.UP*(.14*sin(tempo*5.)+.6*volta+voo*15.)
	despedida(inverse_lerp(.29,1.,u),fera.position+Vector3.UP*1.42,Vector2(5.4,4.9))
	if u>=1.:
		ativo = false
		vivo = false
		fora = true
		hide()
		painel.hide()
		a.entrar(a.FIM)

