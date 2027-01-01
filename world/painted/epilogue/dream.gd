extends Node3D
# Vinheta jogável opcional do sono no acampamento. O robô é uma peça do
# catálogo. A montagem e seus controles ficam isolados da viagem e do save.
const Obra = preload("res://world/village/workshop.gd")
const RODA = preload("res://world/painted/fortress/150.res")
const ROBO = preload("334.res")
const POS = [Vector3(.32,1.97,.05),Vector3(1.72,.97,.05),Vector3(2.48,2.4,.05)]
const ESC = [.95,1.01,.87]
const PASSO = PI/4.
var atual = 0
var giros = [-2,3,-3]
var rodinhas = []
var ponteiros = []
var etapa = 0.
var tempo = 0.
var altura = -.12
var pronto = false
var robo = MeshInstance3D.new()
var luz = ShaderMaterial.new()
var cam = Camera3D.new()
var azul = StandardMaterial3D.new()
var ouro = StandardMaterial3D.new()
var foco = StandardMaterial3D.new()
var estrelas = Node3D.new()

func montar(ilha):
	position = Vector3(-247,1.,88.)
	rotation.y = PI*.5
	ilha.add_child(self)
	cam.fov = 29.
	add_child(cam)
	cam.environment = ilha.ar_livre
	cam.make_current()
	cam.look_at_from_position(to_global(Vector3(0,2.32,8.52)),to_global(Vector3(0,1.72,0)))
	robo.mesh = ROBO
	luz.shader = preload("dream_light.gdshader")
	luz.set_shader_parameter("pintura",ROBO.surface_get_material(0).albedo_texture)
	robo.material_override = luz
	robo.position = Vector3(-1.91,.29,0.)
	robo.rotation.y = .24
	add_child(robo)
	for dupla in [[azul,"54e5ff"],[ouro,"ffb43c"],[foco,"fff3bc"]]:
		var mat = dupla[0]
		mat.albedo_color = Color(dupla[1])
		mat.emission_enabled = true
		mat.emission = mat.albedo_color
		mat.emission_energy_multiplier = 1.3
	var base = Obra.new()
	base.torno(robo.position-Vector3.UP*.43,[0,.77,.1,1.13,.14,1.18,.19,1.06,.34,1.06,.36,1.18,.41,1.13,.43,1.05],"ab672d",64)
	base.torno(robo.position-Vector3.UP*.27,[0,1.075,.18,1.076],"144c65",64)
	for i in 30:
		var a = TAU*i/30.
		base.bola(robo.position+Vector3(1.08*sin(a),-.17,1.08*cos(a)),Vector3.ONE*.037,"ffdb87",7)
	base.juntar(self,"Pedestal")
	for i in 3: montar_roda(i)
	for p in [Vector3(-3.2,3.8,3.5),Vector3(2.,2.8,2.6)]:
		var farol = OmniLight3D.new()
		farol.position = p
		farol.light_color = Color("ffe9c1") if p.x<0 else Color("acd9ff")
		farol.light_energy = 5.
		farol.omni_range = 6.7
		add_child(farol)
	add_child(estrelas)
	for i in 53:
		var ponto = Vector3(sin(53.*i)*6.,.6+fmod(i*2.731,5.),-2.2-fmod(i*3.19,3.))
		bolinha(estrelas,ponto,.008+.005*(i%3),ouro if i%4==0 else azul)
	iluminar()

func bolinha(pai,p,raio,mat):
	var m = MeshInstance3D.new()
	m.mesh = SphereMesh.new()
	m.mesh.radius = raio
	m.mesh.height = raio*2.
	m.mesh.radial_segments = 8
	m.mesh.rings = 4
	m.material_override = mat
	m.position = p
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(m)
	return m

func montar_roda(i):
	var r = Node3D.new()
	r.position = POS[i]
	r.rotation.z = giros[i]*PASSO
	r.scale = Vector3.ONE*ESC[i]
	add_child(r)
	var malha = MeshInstance3D.new()
	malha.mesh = RODA
	malha.position.y = -.9
	r.add_child(malha)
	var estrela = Obra.new()
	for k in 4:
		var a = Vector3.RIGHT.rotated(Vector3.BACK,k*PI*.5)
		var lado = Vector3.UP.rotated(Vector3.BACK,k*PI*.5)
		var p = Vector3(0,.61,.32)
		var cima = p+a*(.23 if k%2==1 else .145)
		estrela.face([p+lado*.07,cima,p-lado*.07], "ffffff",Vector3.BACK)
	estrela.tubo(Vector3(0,.08,.29),Vector3(0,.52,.29),.023,"ffcc36",6)
	var brilho = estrela.juntar(r,"Estrela")
	var seta = Obra.new()
	seta.face([Vector3(-.119,1.14,.28),Vector3(.119,1.14,.28),Vector3(0,.92,.28)],"fff0b3",Vector3.BACK)
	var guia = seta.juntar(self,"Marca")
	guia.position = r.position
	guia.scale = r.scale
	rodinhas.append(r)
	ponteiros.append([brilho,guia,bolinha(r,Vector3(0,0,.26),.125,ouro)])

func iluminar():
	for i in 3:
		for m in ponteiros[i]: m.material_override = azul if i<atual else (foco if i==atual else ouro)
		ponteiros[i][1].visible = i==atual
		ponteiros[i][0].visible = i<=atual
		ponteiros[i][2].visible = i<=atual

# Retorna true ao despertar, inclusive se o jogador quiser sair mais cedo.
func jogar(c,agir,dt):
	tempo += dt
	etapa += dt
	estrelas.position.y = .17*sin(tempo*.72)
	robo.rotation.y = .27+.105*sin(tempo*1.36)
	altura = move_toward(altura,-.12+atual*1.08,dt*1.68)
	luz.set_shader_parameter("altura",altura)
	luz.set_shader_parameter("pulso",tempo*2.1)
	foco.emission_energy_multiplier = 2.2+.63*sin(tempo*4.)
	if pronto:
		var k = sin(PI*smoothstep(.38,1.41,etapa))
		robo.position.y = .29+.18*k
		robo.rotation.z = -.095*k
		for i in 3: rodinhas[i].rotate_z(dt*(1. if i==1 else -1.)*.67)
		return etapa>2.42
	if Input.is_action_just_pressed("ep_carta"): return true
	var volta = int(Input.is_action_just_pressed("mover_esquerda"))-int(Input.is_action_just_pressed("mover_direita"))
	if volta:
		giros[atual] += volta
		c.SOM.tocar("foco")
	var angulo = giros[atual]*PASSO
	var r = rodinhas[atual]
	r.rotation.z = rotate_toward(r.rotation.z,angulo,dt*9.4)
	var alinhado = giros[atual]%8==0 and absf(angle_difference(r.rotation.z,angulo))<.03
	var acao = c.chave()+"   Encaixar a engrenagem" if alinhado else ("Direcional" if c.pad else "A / D")+"   Leve a estrela até a seta"
	c.tela.objetivo(acao+"    ·    %d / 3" % (atual+1))
	c.tela.pular.text = ("LB" if c.pad else "Q")+"   Acordar"
	if agir and alinhado:
		c.SOM.tocar("chave")
		etapa = 0.
		atual+=1
		iluminar()
		if atual==3:
			c.tela.objetivo("")
			c.tela.pular.text = ""
			pronto = true
			c.SOM.tocar("medalhao")
	return false
