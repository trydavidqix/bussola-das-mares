extends "challenge.gd"
## Clareira a oeste do pasto. Só a visita livre usa o Vale com a dupla.
const PATADA := 0
const ARCO := .91
const ALCANCE := 1.78
const MEIA_FAIXA := .68
const ESCALA := .705
var ossos: Skeleton3D
var rugido: AudioStreamPlayer3D
var raizes: Node3D
var flores: Node3D
var dissipando := false
var golpes := 0
var distrai := false
var fora := false
var rumo := Vector3.BACK
var giro := 0.
var passo := 0.
var lado := 1.
var linha := 0.
var clipe := ""
var anterior: Array[Transform3D] = []
var mistura := 0.

class Painel extends "panel.gd":
	func texto(s: String, y: float, tam: int, cor := CREME) -> void:
		if s.begins_with("No menu"): return
		super(s.replace("na pinça","no peito"),y,tam,cor)

func ligar(cap) -> void:
	c = cap
	menino = c.j
	caju = c.m
	var vale := menino.get_parent()
	altura = vale.altura
	nome = "Urso-raiz"
	centro = solo(Vector3(-8.6,0,-26.))
	raio = 4.95
	vale.add_child(self)
	# Como na tomada do Vale, abrir só a vegetação sem colisão desta instância.
	# O plantio original, o sonho, as árvores e os animais ficam intactos.
	for lote: MultiMeshInstance3D in vale.find_children("*","MultiMeshInstance3D",false,false):
		if not (lote.name.begins_with("palm") or lote.name.begins_with("plant") or lote.name=="feto"): continue
		var mm := lote.multimesh
		for i in mm.instance_count:
			var t := mm.get_instance_transform(i)
			if (t.origin-centro).slide(Vector3.UP).length()<raio+(1.56 if lote.name.begins_with("palm") else .44) and t.basis.x.length()>.45:
				t.origin.y -= 9.
				mm.set_instance_transform(i,t)

func _montar() -> void:
	montar("res://combat/beasts/chefe-urso-raiz.scn")
	ossos = fera.find_child("Skeleton3D",true,false)
	var camada := painel.get_parent() as CanvasLayer
	painel.free()
	painel = Painel.new()
	painel.jogo = self
	camada.add_child(painel)
	var vale := menino.get_parent()
	if not vale.has_node("EfeitosDeChao"):
		preload("res://effects/ground.gd").new().ligar(vale,menino,caju)
	rugido = preload("res://world/painted/valley/call.gd").new()
	fera.add_child(rugido)
	rugido.position = Vector3(0,2.55,.65)
	rugido.pitch_scale = .81
	# Recorte da câmera do jogo só na pele desta instância.
	var malha: MeshInstance3D = fera.find_child("Pele",true,false)
	var pele: ShaderMaterial = malha.material_override
	var pintura := Shader.new()
	pintura.code = pele.shader.code.replace("void fragment() {", """
#include "res://art/shaders/lens.gdshaderinc"
void fragment() {
	if (tapa_lente((INV_VIEW_MATRIX * vec4(VERTEX,1.)).xyz,FRAGCOORD.xy)) discard;
""")
	pele.shader = pintura
	pele.set_shader_parameter("mapa",malha.mesh.get_meta("cor"))
	# Abertura negativa desenha a faixa com a mesma meia largura do contato.
	var marca := Shader.new()
	marca.code = tinta.shader.code.replace("float pulso =", """
		if (abertura < 0.) {
			r = dot(rel,rumo);
			borda = max(max(-r,r-zona.z),abs(dot(rel,vec2(-rumo.y,rumo.x)))+abertura);
		}
		float pulso =""")
	tinta.shader = marca
	tinta.set_shader_parameter("limite",raio)
	raizes = Node3D.new()
	flores = Node3D.new()
	add_child(raizes)
	add_child(flores)
	_brotos()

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
		fera.position = centro
		giro = atan2(d.x,d.z)
		flores.hide()
		a.entrar(a.MONTE)
		_apoiar()
		reset_physics_interpolation()
	if ativo and d.length()>raio and a.estado!=a.DERROTA:
		guardar()
		ativo = false
		raizes.hide()
		rugido.stop()
		a.entrar(a.MONTE)
	if not ativo and d.length()<=raio: _iniciar()
	painel.queue_redraw()
	var u := relogio(dt)
	mistura = maxf(0.,mistura-dt)
	if sentado>0.:
		_animar("parado",fmod(a.tempo*.46,1.))
		if levantar(dt): _iniciar()
		return true
	var dir := (menino.position-fera.position).slide(Vector3.UP)
	match a.estado:
		a.MONTE,a.BUSCAR:
			var frente := atan2(dir.x,dir.z)
			var patada := golpes%2==0
			var distancia := 1.63 if patada else 3.18
			var meta := centro+(d-dir.normalized()*distancia).limit_length(raio-1.6) if ativo else centro
			_andar(meta,frente,dt)
			if ativo and a.tempo>2.35-.18*a.fase and absf(angle_difference(giro,frente))<.09:
				if not patada or dir.length()<1.76: _avisar(dir.normalized())
		a.AVISO:
			_gesto(u)
			if a.calmo: _girar("cabeca",Basis(Vector3.UP,.085*sin(a.tempo*6.)*sin(PI*u)))
			tinta.set_shader_parameter("zona",Vector4(fera.position.x,fera.position.z,linha,u))
			if u>=1.: _golpear()
		a.GOLPE:
			_gesto(1.,u)
			if u>=1.:
				raizes.hide()
				a.tombar()
				acertos = 0
				distrai = golpes%2==0 or vida<=4
				if distrai: som.tocar("caju",1.17)
				rugido.volume_db = -15. if a.calmo else -9.
				rugido.play()
		a.TOMBO,a.ABERTO:
			var subindo := a.estado==a.TOMBO
			var t := a.tempo if subindo else .53+a.tempo
			var peso := smoothstep(0.,.53,t)
			_animar("rosnar",.33*peso+.39*minf(1.,t/4.7))
			_girar("coluna",Basis(Vector3.RIGHT,(-.11+.085*sin(4.6*t)-impacto)*peso))
			_girar("cabeca",Basis(Vector3.UP,peso*(.12*sin(3.*t)+(lado*.46 if distrai else 0.))))
			for sinal in [-1,1]:
				_girar("ombroE" if sinal==1 else "ombroD",Basis(Vector3.BACK,sinal*peso*(.54+.15*sin(t*3.6))))
			alvo = ossos.to_global(_osso("peito")+Vector3(0,-.29,.78))
			tinta.set_shader_parameter("presa",Vector3(alvo.x,alvo.z,.96 if aberto() else 0.))
			if u>=1.:
				if subindo: a.entrar(a.ABERTO,3.95-.17*a.fase+(1.32 if distrai else 0.))
				else:
					a.levantar()
					a.duracao = 1.48-.12*a.fase
					distrai = false
					tinta.set_shader_parameter("presa",Vector3.ZERO)
		a.ERGUER:
			_animar("rosnar",.72+.28*u)
			if u>=1.: a.entrar(a.BUSCAR)
		a.DERROTA:
			_dormir(u)
			return ativo
	if ativo:
		_afastar(menino,1.23)
		if not luta.ocupado() and menino.velocidade_plana<.1 and menino.entrada_movimento()==Vector2.ZERO:
			menino._virar_para((alvo if aberto() else fera.position)-menino.position,dt)
		_ajudar(dt)
	return ativo

func _iniciar() -> void:
	iniciar()
	golpes = 0
	distrai = false
	lado = 1. if (caju.position-fera.position).dot(fera.basis.x)>0. else -1.

func _apoiar() -> void:
	var eixo := Vector3.RIGHT.rotated(Vector3.UP,giro)*.96*ESCALA
	var p := fera.position+Vector3.FORWARD.rotated(Vector3.UP,giro)*.64*ESCALA
	var esq := solo(p+eixo)
	var dir := solo(p-eixo)
	fera.position.y = (esq.y+dir.y)*.5-.012
	fera.basis = Basis(Vector3.UP,giro)*Basis(Vector3.BACK,atan2(esq.y-dir.y,2.*eixo.length()))*ESCALA

func _andar(meta: Vector3, frente: float, dt: float) -> void:
	var antes := giro
	giro = rotate_toward(giro,frente,dt*2.7)
	var d := (meta-fera.position).slide(Vector3.UP)
	var avanco := d.limit_length(dt*(1.42+.18*a.fase)) if d.length()>.045 else Vector3.ZERO
	fera.position += avanco
	_apoiar()
	var curso := avanco.length()+absf(angle_difference(antes,giro))*.72
	if curso<.001:
		_animar("parado",fmod(a.tempo*.4,1.))
		return
	# No clipe andar a sola recua 1,42 m por ciclo durante o apoio.
	var sinal := -1. if avanco.dot(fera.basis.z)<0. else 1.
	passo = fposmod(passo+sinal*curso/(1.42*ESCALA),1.)
	_animar("andar",passo)

func _animar(id: String, u: float) -> void:
	if clipe!=id:
		anterior.clear()
		for i in ossos.get_bone_count(): anterior.append(ossos.get_bone_pose(i))
		mistura = .17 if clipe!="" else 0.
		clipe = id
	ossos.reset_bone_poses()
	pose(id,u)
	if mistura>0.:
		for i in anterior.size():
			ossos.set_bone_pose(i,ossos.get_bone_pose(i).interpolate_with(anterior[i],smoothstep(0.,.17,mistura)))

func _osso(id: String) -> Vector3:
	return ossos.get_bone_global_pose(ossos.find_bone(id)).origin

func _girar(id: String, rot: Basis) -> void:
	var i := ossos.find_bone(id)
	var t := ossos.get_bone_global_pose(i)
	t.basis = rot*t.basis
	ossos.set_bone_global_pose(i,t)

func _avisar(dir: Vector3) -> void:
	rumo = dir
	giro = atan2(dir.x,dir.z)
	_apoiar()
	a.avisar(golpes%2,2.22-.16*a.fase)
	golpes += 1
	var pata := a.ataque==PATADA
	var ate_centro := (centro-fera.position).slide(Vector3.UP)
	var lateral := ate_centro.cross(dir).y
	linha = ALCANCE if pata else minf(5.2,ate_centro.dot(dir)+sqrt(raio*raio-lateral*lateral))
	tinta.set_shader_parameter("rumo",Vector2(dir.x,dir.z))
	tinta.set_shader_parameter("abertura",ARCO if pata else -MEIA_FAIXA)
	som.tocar("folhas" if pata else "madeira_quebra",.82)
	if not pata:
		for i in raizes.get_child_count():
			var raiz := raizes.get_child(i) as Node3D
			raiz.position = solo(fera.position+dir*linha*(i+.5)/raizes.get_child_count())
			raiz.rotation.y = giro+PI*(i%2)

func _gesto(u: float, volta := 0.) -> void:
	var pata := a.ataque==PATADA
	var ataque := smoothstep(.8,1.,u)
	var peso := ataque*(1.-smoothstep(.0,1.,volta))
	_animar("atacar" if pata else "atacar2",.42*smoothstep(0.,.77,u)+.19*ataque+.22*volta)
	_girar("coluna",Basis(Vector3.RIGHT,(.34 if pata else .58)*peso))
	if pata:
		var ombro := ossos.find_bone("ombroE")
		var t := ossos.get_bone_global_pose(ombro)
		t.origin += Vector3(-.17,0,.46)*peso
		ossos.set_bone_global_pose(ombro,t)
		var fim := Vector3(.94*(1.-ataque)-1.2*volta,1.06,1.99)
		for junta in ["ombroE","bracoE"]:
			var v := _osso("garraE")-_osso(junta)
			var q := fim-_osso(junta)
			_girar(junta,Basis(v.cross(q).normalized(),minf(1.24,v.angle_to(q))*ataque*(1.-smoothstep(.52,1.,volta))))
	elif u>=1.:
		raizes.show()
		for i in raizes.get_child_count():
			var raiz := raizes.get_child(i) as Node3D
			raiz.scale.y = .01+(.72+.24*sin(i*3.4))*(.62+.38*sin(PI*volta))*(1.-smoothstep(.56,1.,volta))

func _golpear() -> void:
	var pata := a.ataque==PATADA
	var d := (menino.position-fera.position).slide(Vector3.UP)
	var dentro := d.length()<=linha and d.normalized().dot(rumo)>=cos(ARCO)
	if not pata:
		dentro = d.dot(rumo)>=0. and d.dot(rumo)<=linha and absf(d.cross(rumo).y)<=MEIA_FAIXA
	a.golpear()
	tinta.set_shader_parameter("zona",Vector4.ZERO)
	som.tocar("queda" if pata else "madeira_impacto",.85)
	luta.chao.impacto_grande(solo(fera.position+rumo*1.53),1.1,.75)
	receber(dentro and menino.position.y-solo(menino.position).y<1.28,pata)
	if sentado>0.: raizes.hide()

func _afastar(b: CharacterBody3D, r: float) -> void:
	var d := (b.position-fera.position).slide(Vector3.UP)
	if d.length()>=r: return
	var p := fera.position+(d.normalized() if d.length()>.01 else rumo)*r
	p.y = maxf(b.position.y,solo(p).y)
	b.position = p

func _ajudar(dt: float) -> void:
	var lateral := fera.basis.x.normalized()*lado
	var meta := fera.position+lateral*2.03+fera.basis.z.normalized()*(.46 if distrai else 1.96)
	var p := caju.position
	caju.position = p.move_toward(solo(meta),dt*4.8)
	_afastar(caju,1.79)
	if caju.position.distance_to(menino.position)<.86: caju.position += lateral*dt*4.8
	var v := (caju.position-p).slide(Vector3.UP)/dt
	var salto := .66*sin(PI*minf(1.,a.tempo/.53)) if distrai and a.estado==a.TOMBO else 0.
	caju.position.y = solo(caju.position).y+salto
	caju.velocidade_plana = v.length()
	caju._virar_para(v if v.length()>.1 else fera.position-p,dt)
	caju.corpo.rotation.y = caju.angulo_frente
	caju.olhar_para = fera.position+Vector3.UP*1.85
	caju._definir_estado(Companheiro.Estado.PULANDO if salto>.01 else Companheiro.Estado.CORRENDO if v.length()>.1 else Companheiro.Estado.PARADO)

func _parte(pai: Node3D, forma: PrimitiveMesh, p: Vector3, cor: Color) -> MeshInstance3D:
	var no := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = cor
	no.mesh = forma
	no.material_override = mat
	no.position = p
	pai.add_child(no)
	return no

# Trança com uma ponta curva, estreita na saída da terra.
func _raiz() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ramo in 2:
		var anterior_anel: Array[Vector3] = []
		for j in 13:
			var u := j/12.
			var eixo := Vector3(-.24+.52*u*u-.13*sin(PI*u),1.16*u-.09,.06*sin(TAU*u))
			if ramo==1: eixo = Vector3(-.24-.31*u,.31+.45*u,.08*u)
			var r := (.195 if ramo==0 else .094)*(1.-.98*u)
			var anel: Array[Vector3] = []
			for k in 9:
				var ang := TAU*k/8.
				anel.append(eixo+Vector3(cos(ang),0,sin(ang))*r)
				if j==0 or k==0: continue
				st.set_color(Color("623c2b").lerp(Color("cb9657"),.58*u+.18*(k%2)))
				for v in [anterior_anel[k-1],anterior_anel[k],anel[k],anel[k],anel[k-1],anterior_anel[k-1]]:
					st.add_vertex(v)
			anterior_anel = anel
	st.generate_normals()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(mat)
	return st.commit()

func _brotos() -> void:
	raizes.hide()
	flores.hide()
	var madeira := _raiz()
	for i in 11:
		var raiz := Node3D.new()
		raizes.add_child(raiz)
		var galho := MeshInstance3D.new()
		galho.mesh = madeira
		raiz.add_child(galho)
		var folha := _parte(raiz,SphereMesh.new(),Vector3(-.49,.72,0),Color("85b944"))
		folha.scale = Vector3(.36,.14,.12)
		folha.rotation.z = -.63
	for i in 25:
		var flor := Node3D.new()
		flores.add_child(flor)
		var talo := CylinderMesh.new()
		talo.height = .29
		talo.top_radius = .018
		talo.bottom_radius = .026
		_parte(flor,talo,Vector3.UP*.14,Color("65a23e"))
		var bola := SphereMesh.new()
		bola.radial_segments = 8
		bola.rings = 4
		_parte(flor,bola,Vector3.UP*.32,Color("ffb41d")).scale = Vector3(.16,.07,.16)
		for k in 5:
			var ang := k*TAU/5.
			var petala := _parte(flor,bola,Vector3(.108,.32,0).rotated(Vector3.UP,ang),Color("fff1cb") if i%2 else Color("ff9093"))
			petala.scale = Vector3(.22,.038,.144)
			petala.rotation = Vector3(0,ang,.4)

func _dormir(u: float) -> void:
	if luta.process_mode!=PROCESS_MODE_DISABLED:
		perola("perola_urso_raiz")
		som.tocar("flor")
		flores.show()
		for i in flores.get_child_count():
			var flor := flores.get_child(i) as Node3D
			flor.position = solo(fera.position+Vector3.RIGHT.rotated(Vector3.UP,2.4*i)*(.6+1.35*fmod(i*.31,1.)))
	_animar("derrota",.79*smoothstep(.0,.54,u))
	_girar("cabeca",Basis(Vector3.RIGHT,.38*smoothstep(.16,.51,u)+.05*sin(25.*u)))
	_girar("coluna",Basis(Vector3.RIGHT,.22*smoothstep(.12,.5,u)+.035*sin(26.*u)))
	if u<.87: _afastar(menino,1.28)
	for i in flores.get_child_count():
		var flor := flores.get_child(i) as Node3D
		flor.scale = Vector3.ONE*(.001+smoothstep(.26,.5,u-i*.012)*(1.-smoothstep(.89,1.,u)))
	despedida(inverse_lerp(.64,1.,u),fera.position+Vector3.UP,Vector2(4.7,4.1))
	if u>.67 and not dissipando:
		dissipando = true
		som.tocar("petalas")
	if u>=1.:
		dissipando = false
		ativo = false
		vivo = false
		fora = true
		hide()
		painel.hide()
		a.entrar(a.FIM)
