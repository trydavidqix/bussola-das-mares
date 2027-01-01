extends Node3D
const PISTA = preload("circuit.gd")
const BANCADA = preload("workbench.gd")
var carro = Node3D.new()
var chave = Node3D.new()
var luz = OmniLight3D.new()
var maos = []
var contato
var bandeira
var piloto
var volante
var rodas = []
const VISTA = preload("window.gd")
var giro = 0.

func sombra(rodas):
	var mi = MeshInstance3D.new()
	mi.mesh = PlaneMesh.new()
	mi.mesh.size = Vector2(1.46,1.86) if rodas else Vector2(8,7)
	var mat = ShaderMaterial.new()
	mat.shader = preload("shadow.gdshader")
	mat.set_shader_parameter("rodas",rodas)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi

func montar():
	var banco = BANCADA.new()
	banco.montar(self)
	for i in 2: maos.append(sombra(false))
	contato = sombra(true)
	add_child(chave)
	banco.raiz = chave
	var ouro = banco.peca(137,Vector3.DOWN*1.52,24)
	var mat = ouro.mesh.surface_get_material(0).duplicate()
	mat.emission_enabled = true
	mat.emission = Color("ffad21")
	mat.emission_energy_multiplier = .16
	mat.emission_texture = mat.albedo_texture
	ouro.material_override = mat
	chave.add_child(luz)
	luz.position = Vector3(0,-.8,-1.)
	luz.light_color = Color("ffcf5c")
	luz.light_energy = 1.15
	VISTA.faiscas(chave,70,Vector3(0,-1.62,0),Vector3(1.,.15,.85),.129,"ffce57")
	VISTA.faiscas(self,440,Vector3(0,3,-58),Vector3(9,8,66),.038,"ffe498")
	luz.omni_range = 6.
	add_child(carro)
	banco.raiz = carro
	banco.peca(136,Vector3.ZERO,7.,PI)
	piloto = Ator.criar("menino",Color(.87,.55,.4),.65)
	carro.add_child(piloto)
	piloto.scale = Vector3.ONE*.79
	piloto.position = Vector3(0,.31,.32)
	piloto.posar({&"coxaE":Vector3(.22,-.12,1),&"coxaD":Vector3(-.22,-.12,1),
		&"canelaE":Vector3(.1,-.8,.7),&"canelaD":Vector3(-.1,-.8,.7),
		&"bracoE":Vector3(.24,-.7,.74),&"bracoD":Vector3(-.24,-.7,.74),
		&"antebracoE":Vector3(-.34,.4,1),&"antebracoD":Vector3(.34,.4,1)})
	banco.tubo(Vector3(0,.64,-.065),Vector3(0,.964,.079),.027,"75442e")
	banco.juntar(carro,"Coluna do volante")
	banco.argola(Vector3.ZERO,.137,.018,"763428",24)
	for i in 3:
		banco.tubo(Vector3.ZERO,Vector3(.13,0,0).rotated(Vector3.BACK,i*TAU/3.),.011,"efaf5c")
	banco.bola(Vector3.ZERO,Vector3.ONE*.043,"bb401b")
	volante = banco.juntar(carro,"Volante")
	volante.position = Vector3(0,.964,.079)
	volante.rotation.x = -.35
	for lado in [-1,1]:
		for z in [-.546,.503]:
			banco.tubo(Vector3.ZERO,Vector3(.02*lado,0,0),.097,"d37732",14)
			banco.bola(Vector3(.032*lado,0,0),Vector3(.022,.058,.058),"ffc863")
			for i in 4:
				banco.tubo(Vector3(.017*lado,0,0),Vector3(.017*lado,.112,0).rotated(Vector3.RIGHT,i*PI*.5),.01,"ffd18d")
			var roda = banco.juntar(carro,"Calota")
			roda.position = Vector3(.492*lado,.249,z)
			rodas.append(roda)
	banco.tubo(Vector3(.29,.31,.59),Vector3(.34,1.61,.62),.025,"683125")
	banco.bola(Vector3(.34,1.61,.62),Vector3.ONE*.054,"ffb131")
	banco.juntar(carro,"Mastro")
	banco.camada = 6
	banco.face([Vector3.ZERO,Vector3(.68,0,.16),Vector3(.53,-.13,.14),Vector3(.73,-.29,.19),Vector3(0,-.31,0)],"128aff",Vector3.BACK)
	banco.face([Vector3(0,-.31,0),Vector3(.73,-.29,.19),Vector3(.53,-.13,.14),Vector3(.68,0,.16),Vector3.ZERO],"1378d9",Vector3.FORWARD)
	bandeira = banco.juntar(carro,"FaixaAzul")
	bandeira.position = Vector3(.34,1.55,.62)
	for p in [Vector3(1.7,5.67,-40),Vector3(-2,6,-74),Vector3(-3,4,-12)]:
		var l = OmniLight3D.new()
		l.position = p
		l.light_color = Color("ffd692")
		l.omni_range = 8.
		l.light_energy = 1.8
		add_child(l)

func atualizar(p,dt):
	var t = p.tempo
	var piso = PISTA.altura(p.s)
	var ang = atan((PISTA.altura(p.s+.62)-PISTA.altura(p.s-.62))/1.24)
	var direcao = -atan2(p.lado,maxf(3.,absf(p.v)))
	giro = lerp_angle(giro,direcao,1.-exp(-dt*11.))
	carro.position = Vector3(p.x,piso+p.ar+.016,-p.s)
	carro.rotation = Vector3(ang+p.vy*.031,giro,-.029*p.lado)
	carro.visible = p.ar> -1.2
	contato.visible = PISTA.apoio(p.x,p.s) and p.ar>=0
	contato.position = Vector3(p.x,piso+.055,-p.s)
	contato.rotation.x = ang
	volante.rotation.z = -.1*p.lado
	for roda in rodas: roda.rotation.x = -p.rodou
	bandeira.rotation.y = -.4-.05*p.v+.16*sin(t*9.)
	bandeira.rotation.z = .085*sin(t*7.)
	for i in 2:
		maos[i].position = Vector3(p.mao(i),.064+4*i,-PISTA.MAOS[i])
	chave.position = Vector3(2,10.81+.16*sin(t*2.7),-117.6)
	chave.rotation = Vector3(.05,.5*sin(t*1.9),-.31)
