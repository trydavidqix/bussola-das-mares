extends "challenge.gd"
## A pequena enseada entre a gruta e o acampamento, na visita após os créditos.
const JATO := 0
const LARGURA := .63
const ONDA := 1.48
const ESCALA := .57
const IMERSAO := 1.28
var ossos: Skeleton3D
var cabeca: int
var golpes := 0
var distrai := false
var fora := false
var tempo := 0.
var origem := Vector3.ZERO
var corpo := Vector3.BACK
var rumo := Vector3.BACK
var ponto := Vector3.ZERO
var boca := Vector3.ZERO
var faixa := Vector3.ZERO
var comprimento := 0.
var lado := 1.
var agua: MeshInstance3D
var recolhe := false
var nivel := 1.52
var aneis: Array[int] = []

class Painel extends "panel.gd":
	func texto(s: String, y: float, tam: int, cor := CREME) -> void:
		if s.begins_with("No menu"): return
		if s.contains("Defender"): s = "Defenda!" if jogo.a.ataque==0 else "Role!"
		super(s.replace("na pinça","na cabeça"),y,tam,cor)

func ligar(cap) -> void:
	c = cap
	menino = c.j
	caju = c.m
	var praia := menino.get_parent()
	altura = praia.altura
	nome = "Serpente do Mar"
	centro = solo(Vector3(13.95,0,-104.78))
	raio = 3.74
	praia.add_child(self)

func _montar() -> void:
	montar("res://combat/beasts/chefe-serpente-do-mar.scn")
	ossos = fera.find_child("Skeleton3D",true,false)
	cabeca = ossos.find_bone("cabeca")
	for i in 14: aneis.append(ossos.find_bone("anel"+str(i)))
	for i in 6: aneis.append(ossos.find_bone("cauda"+str(i)))
	var camada: CanvasLayer = painel.get_parent()
	painel.free()
	painel = Painel.new()
	painel.jogo = self
	camada.add_child(painel)
	if not get_parent().has_node("EfeitosDeChao"):
		preload("res://effects/ground.gd").new().ligar(get_parent(),menino,caju)
	var pele: ShaderMaterial = fera.find_child("Pele",true,false).material_override
	var pintura := Shader.new()
	pintura.code = pele.shader.code.replace("void fragment() {", """
#include "res://art/shaders/lens.gdshaderinc"
void fragment() {
	if (tapa_lente((INV_VIEW_MATRIX * vec4(VERTEX,1.)).xyz,FRAGCOORD.xy)) discard;
""")
	var mapa = pele.get_shader_parameter("mapa")
	pele.shader = pintura
	pele.set_shader_parameter("mapa",mapa)
	# Meia largura negativa seleciona uma faixa reta, limitada nas duas pontas.
	var marca := Shader.new()
	marca.code = tinta.shader.code.replace("float pulso =", """
		if (abertura < 0.) {
			r = dot(rel,rumo);
			borda = max(max(-r,r-zona.z),abs(dot(rel,vec2(-rumo.y,rumo.x)))+abertura);
		}
		float pulso =""")
	# O lado oeste da borda fica na água rasa. A tinta acompanha a superfície
	# e fica acima das pequenas diferenças entre a areia e a malha física.
	marca.code = marca.code.replace("void vertex() {", """
void vertex() {
	VERTEX.y = max(VERTEX.y + .038, .12 - MODEL_MATRIX[3].y);""")
	tinta.shader = marca
	tinta.set_shader_parameter("limite",raio)
	agua = MeshInstance3D.new()
	var tubo := CylinderMesh.new()
	tubo.top_radius = .12
	tubo.bottom_radius = .185
	tubo.height = 1.
	tubo.radial_segments = 16
	tubo.rings = 24
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = """
shader_type spatial;
render_mode unshaded, shadows_disabled;
void vertex() {
	float t = .5 - VERTEX.y;
	float peso = sin(3.14159*t);
	float onda = 22.*t - 28.*TIME;
	VERTEX.xz *= 1. + peso*(.18*sin(onda) + .09*sin(onda*1.7));
	VERTEX.xz += peso*vec2(.045*cos(onda*.6),.04*sin(onda));
}
void fragment() {
	float onda = sin(29.*UV.y-31.*TIME+2.*sin(UV.x*31.4+TIME*4.)+sin(UV.x*50.+UV.y*35.));
	float espuma = smoothstep(.62,1.,onda)+pow(1.-abs(dot(NORMAL,VIEW)),2.);
	ALBEDO = mix(vec3(.015,.51,.96),vec3(.81,1.,1.),min(espuma,1.));
	ALPHA = .81;
}"""
	tubo.material = mat
	agua.mesh = tubo
	agua.hide()
	add_child(agua)


func atualizar(dt: float) -> bool:
	var d := (menino.position-centro).slide(Vector3.UP)
	if fora:
		if d.length()<=raio: return false
		fora = false
	if not ativo and (d.length()>7.6 or menino.position.z> -100.6 or menino.position.x>18.6 or menino.position.x<7.6):
		if vivo:
			hide()
			painel.hide()
			vivo = false
		return false
	if not fera: _montar()
	tempo += dt
	if not vivo:
		vivo = true
		show()
		painel.hide()
		origem = centro+Vector3.FORWARD*2.
		rumo = (menino.position-origem).slide(Vector3.UP).normalized()
		corpo = rumo
		a.entrar(a.ACORDAR,1.35)
		_animar(0.,0.,4.)
		reset_physics_interpolation()
	if ativo and d.length()>raio and a.estado!=a.DERROTA:
		guardar()
		ativo = false
		agua.hide()
		painel.hide()
		distrai = false
		a.entrar(a.MONTE)
	if not ativo and d.length()<=raio: _iniciar()
	painel.queue_redraw()
	var u := relogio(dt)
	if sentado>0.:
		_animar(0.,0.,4.*smoothstep(.0,.9,2.-sentado))
		if levantar(dt): _iniciar()
		return true
	match a.estado:
		a.ACORDAR,a.MONTE:
			_animar(0.,0.,4.*(1.-smoothstep(.0,.95,u)) if a.estado==a.ACORDAR else 0.)
		a.BUSCAR:
			var olhar := (menino.position-origem).slide(Vector3.UP)
			if olhar.length()>.1: rumo = olhar.normalized()
			_animar(0.,0.,4.*(1.-smoothstep(.0,.75,u)))
			if u>=1.: _avisar()
		a.AVISO:
			var jato := a.ataque==JATO
			var ergue := smoothstep(.0,.45,u)*(1.-smoothstep(.74,.97,u))
			_animar(smoothstep(.78,1.,u)*(0.42 if jato else 1.),ergue)
			var p := faixa if jato else ponto
			tinta.set_shader_parameter("zona",Vector4(p.x,p.z,comprimento if jato else ONDA,u))
			if jato and u<1. and a.duracao-a.tempo<.14:
				_jorrar(0.,smoothstep(.0,.14,.14-a.duracao+a.tempo))
			if u>=1.: _golpear()
		a.GOLPE:
			var jato := a.ataque==JATO
			_animar(.42 if jato else 1.)
			if jato: _jorrar(u)
			if u>=1.:
				agua.hide()
				a.tombar()
				a.duracao = .83
				acertos = 0
				distrai = golpes%2==0 or vida<=4
				if distrai: som.tocar("caju",1.17)
		a.TOMBO,a.ABERTO:
			var baixa := lerpf(.42,1.,smoothstep(.0,.9,u)) if a.estado==a.TOMBO and a.ataque==JATO else 1.
			_animar(baixa)
			tinta.set_shader_parameter("presa",Vector3(alvo.x,alvo.z,.98 if aberto() else 0.))
			if u>=1.:
				if a.estado==a.TOMBO:
					a.entrar(a.ABERTO,4.35-.18*a.fase+(1.25 if distrai else 0.))
				else:
					a.levantar()
					a.duracao = 1.64
					distrai = false
					tinta.set_shader_parameter("presa",Vector3.ZERO)
		a.ERGUER:
			_animar(0. if golpes==0 else 1.-smoothstep(.0,.5,u),0.,4.*smoothstep(.39,.91,u))
			if u>=1.: _emergir()
		a.DERROTA:
			_despedir(u)
			return ativo
	if ativo:
		if not luta.ocupado() and menino.velocidade_plana<.1 and menino.entrada_movimento()==Vector2.ZERO:
			menino._virar_para((alvo if aberto() else boca)-menino.position,dt)
		_ajudar(dt)
	return ativo

func _iniciar() -> void:
	iniciar()
	painel.show()
	golpes = 0
	distrai = false
	recolhe = false
	a.entrar(a.ERGUER,.72)
	a.tempo = .31

func _emergir() -> void:
	# Mude de margem apenas debaixo da areia. A câmera continua nas mãos do jogador.
	lado = -lado
	var dir := menino.referencia_camera.global_basis.z.slide(Vector3.UP).normalized()
	var referencia := menino.position
	if golpes==0:
		referencia += menino.velocity.slide(Vector3.UP).limit_length(2.6)*.57
	var melhor := -INF
	for i in 24:
		var r := Vector3.BACK.rotated(Vector3.UP,i*TAU/24.)
		var p := referencia-r*3.48
		var nota := r.dot(dir.rotated(Vector3.UP,lado*.38))*3.6
		nota -= maxf(0.,(p-centro).slide(Vector3.UP).length()-3.25)*1.3
		nota -= maxf(0.,p.z+102.45)*2.+maxf(0.,p.x-17.35)*2.
		nota += minf(2.5,p.distance_to(origem))*.59
		if nota>melhor:
			melhor = nota
			rumo = r
	corpo = rumo
	origem = solo(referencia-rumo*3.48)
	a.entrar(a.BUSCAR,2.14-.14*a.fase)
	_animar(0.,0.,4.)
	fera.reset_physics_interpolation()
	SomDaCena.tocar("espuma_proa",origem,-6.)

func _avisar() -> void:
	var d := (menino.position-origem).slide(Vector3.UP)
	if d.length()>.1: rumo = d.normalized()
	a.avisar(golpes%2,2.24-.17*a.fase)
	golpes += 1
	ponto = solo(origem+rumo*clampf(d.length(),2.15,4.1))
	faixa = origem+rumo*minf(1.6,d.length()*.75)
	var v := (centro-faixa).slide(Vector3.UP)
	var t := v.dot(rumo)
	comprimento = maxf(.1,t+sqrt(maxf(.0,raio*raio-v.length_squared()+t*t)))
	tinta.set_shader_parameter("abertura",-LARGURA if a.ataque==JATO else 0.)
	tinta.set_shader_parameter("rumo",Vector2(rumo.x,rumo.z))
	som.tocar("espuma_proa",.78)

func _na_faixa(v: Vector3) -> bool:
	return v.dot(rumo)>=0. and v.dot(rumo)<=comprimento and absf(v.dot(rumo.cross(Vector3.UP)))<=LARGURA

func _golpear() -> void:
	var jato := a.ataque==JATO
	var v := (menino.position-faixa).slide(Vector3.UP)
	var dentro := (menino.position-ponto).slide(Vector3.UP).length()<=ONDA
	if jato:
		dentro = _na_faixa(v)
		_jorrar(0.)
	else:
		luta.chao.impacto_grande(ponto,ONDA,.77)
	a.golpear()
	tinta.set_shader_parameter("zona",Vector4.ZERO)
	SomDaCena.tocar("onda_conves",ponto,-4.)
	receber(dentro,jato)

func _jorrar(u: float, avanco := 1.) -> void:
	var fim := solo(faixa+rumo*comprimento)+Vector3.UP*.15
	if luta.acao==&"aparar" or (luta.guarda>.1 and not luta.ocupado()):
		var escudo: MeshInstance3D = luta.pecas[&"escudo"]
		var v := (menino.position-faixa).slide(Vector3.UP)
		if _na_faixa(v):
			fim = escudo.to_global(escudo.get_aabb().get_center()) if a.estado==a.AVISO else menino.position+Vector3.UP*.85-rumo*.39
	fim = boca.lerp(fim,maxf(avanco,.01))
	var d := boca-fim
	var r := 1.-smoothstep(.0,.44,u)*.99
	if u>.44:
		agua.hide()
		return
	agua.transform = Transform3D(Basis(Quaternion(Vector3.UP,d.normalized()))*Basis.from_scale(Vector3(r,d.length(),r)),(fim+boca)*.5)
	if not agua.visible:
		agua.show()
		agua.reset_physics_interpolation()
		if avanco>=1. and u==0.: faiscas(fim,Color("98efff"))


# A curva parte do peito. Distribuir a inclinação pelas vértebras mantém
# as voltas da cauda plantadas mesmo quando o focinho encosta na praia.
const COLUNA := ["peito","pescoco1","pescoco2","pescoco3","nuca","cabeca"]
func _animar(baixo: float, alto := 0., fundo := 0.) -> void:
	var onda := sin(tempo*3.1)
	fera.basis = Basis(Vector3.UP,atan2(corpo.x,corpo.z))*ESCALA
	fera.position = origem-Vector3.UP*(IMERSAO+fundo)
	if a.estado==a.AVISO:
		pose("rugir" if a.ataque==JATO else "atacar",.68*minf(1.,a.tempo/a.duracao))
	else:
		pose("parado",fmod(tempo*.33,1.))
	_assentar_cauda()
	var raiz := ossos.find_bone("peito")
	var mira := Basis(Vector3.UP,corpo.signed_angle_to(rumo,Vector3.UP))
	var base := mira.inverse()*ossos.get_bone_global_pose(raiz).origin
	# Limite a altura do gesto pela linha de visão, sem mover a câmera.
	var camera := get_viewport().get_camera_3d()
	var teto := menino.position.y+2.03
	if camera:
		var frente := origem+rumo*.84
		var profundidade := (camera.global_position-frente).dot(camera.global_basis.z)
		var tela := get_viewport().get_visible_rect().size
		var limite := camera.project_position(tela*Vector2(.5,.31),maxf(.1,profundidade))
		teto = clampf(limite.y,menino.position.y+1.28,teto)
	nivel = lerpf(nivel,teto,.12)
	var y := (nivel-origem.y+IMERSAO)/ESCALA
	var ereta := Vector3(.31*onda,y-.36+.14*cos(tempo*3.1)+alto*.35,1.43)
	if a.ataque==JATO: ereta.z += .62*alto
	else: ereta.z -= .77*alto
	var pouso := ponto
	if a.ataque==JATO and baixo>0.:
		pouso = solo(ponto-rumo*minf(1.13,ponto.distance_to(origem)*.28))
	var deitada := Vector3(.05*onda,(pouso.y-origem.y+IMERSAO+.506+impacto*.77)/ESCALA-.04*onda,(pouso-origem).dot(rumo)/ESCALA-.53)
	var fim := ereta.lerp(deitada,baixo)
	for k in COLUNA.size()-1:
		var i := ossos.find_bone(COLUNA[k])
		var j := ossos.find_bone(COLUNA[k+1])
		var osso := ossos.get_bone_global_rest(i)
		var anterior := ossos.get_bone_global_rest(j).origin-osso.origin
		var t := (k+1.)/5.
		var p := base.lerp(fim,t)
		p.z -= sin(PI*t)*(.85+.17*onda)*(1.-baixo)
		p.y += sin(PI*t)*1.56*baixo
		p.x += sin(PI*t)*.23*sin(tempo*3.+t*3.)
		p = mira*p
		osso.origin = ossos.get_bone_global_pose(i).origin
		osso.basis = Basis(Quaternion(anterior.normalized(),(p-osso.origin).normalized()))*osso.basis
		ossos.set_bone_global_pose(i,osso)
		var proximo := ossos.get_bone_global_pose(j)
		proximo.origin = p
		ossos.set_bone_global_pose(j,proximo)
	var rosto := ossos.get_bone_global_rest(cabeca)
	fim = mira*fim
	rosto.origin = fim
	var vira := lado*.21 if distrai else 0.
	var rot := mira*Basis(Vector3.UP,vira+.105*onda)*Basis(Vector3.RIGHT,-.18+.06*onda-(.16 if a.ataque==JATO else .38)*alto-impacto)
	rosto.basis = rot*rosto.basis
	ossos.set_bone_global_pose(cabeca,rosto)
	boca = ossos.to_global(fim+rot*Vector3(.1,-.53,1.1))
	alvo = ossos.to_global(fim+rot*Vector3(.07,-.24,.57))
	if ativo and fundo<.62 and sentado<=0. and a.estado!=a.DERROTA:
		_separar(menino,origem,.82)
		if baixo>.82 and a.estado!=a.AVISO: _separar(menino,alvo,.92)

# As espiras traseiras acompanham o desnível do chão. A ponta mergulha
# antes da área de ataque, deixando a frente livre para chegar à cabeça.
func _assentar_cauda() -> void:
	for k in aneis.size():
		var i := aneis[k]
		var osso := ossos.get_bone_global_rest(i)
		var p := origem+fera.basis*osso.origin
		var mergulho := smoothstep(7.,11.,k)
		var h := solo(p).y-origem.y+.03+.045*sin(tempo*3.6-k*.76)-mergulho*.78
		osso.origin.y = (IMERSAO+h)/ESCALA
		ossos.set_bone_global_pose(i,osso)

func _separar(b: CharacterBody3D, p: Vector3, r: float) -> void:
	var d := (b.position-p).slide(Vector3.UP)
	if d.length()>=r: return
	var dir := d.normalized() if d.length()>.02 else rumo
	var proximo := p+dir*r
	if (proximo-centro).slide(Vector3.UP).length()>raio:
		proximo = p+(centro-p).slide(Vector3.UP).normalized()*r
	proximo.y = maxf(b.position.y,solo(proximo).y)
	b.position = proximo

func _ajudar(dt: float) -> void:
	var lateral := fera.basis.x.normalized()*lado
	var meta := origem+lateral*1.77+rumo*(2.47 if distrai else 1.33)
	meta = centro+(meta-centro).slide(Vector3.UP).limit_length(raio-.3)
	var p := caju.position
	caju.position = p.move_toward(solo(meta),dt*4.8)
	_separar(caju,menino.position,.74)
	_separar(caju,origem,1.1)
	if a.estado in [a.ABERTO,a.TOMBO]: _separar(caju,alvo,1.)
	var v := (caju.position-p).slide(Vector3.UP)/dt
	var salto := .66*sin(PI*minf(1.,a.tempo/.62)) if distrai and a.estado==a.TOMBO else 0.
	caju.position.y = solo(caju.position).y+salto
	caju.velocidade_plana = v.length()
	caju._virar_para(v if v.length()>.1 else boca-p,dt)
	caju.corpo.rotation.y = caju.angulo_frente
	caju.olhar_para = alvo
	caju._definir_estado(Companheiro.Estado.PULANDO if salto>.01 else Companheiro.Estado.CORRENDO if v.length()>.1 else Companheiro.Estado.PARADO)

func _despedir(u: float) -> void:
	if luta.process_mode!=PROCESS_MODE_DISABLED:
		perola("perola_serpente_do_mar")
		som.tocar("mico_feliz")
	var cansaco := 1.-smoothstep(.0,.37,u)+.43*smoothstep(.37,.54,u)
	_animar(cansaco,0.,4.*smoothstep(.56,.91,u))
	despedida(inverse_lerp(.36,1.,u),origem.lerp(boca,.48),Vector2(7.6,5.1),Color("84dcff"))
	if not recolhe and u>.58:
		recolhe = true
		SomDaCena.tocar("espuma_proa",origem,-4.)
	if u>=1.:
		ativo = false
		vivo = false
		fora = true
		hide()
		painel.hide()
		a.entrar(a.FIM)
