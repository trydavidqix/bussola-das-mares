extends Node3D
const BASE = "res://world/painted/bell_tower/pieces/"
const PEDRA = "808ca2"
const MARFIM = "c1b19b"
const OURO = "e7a545"
const AZUL = "20558a"
const NOITE = "223750"
const MADEIRA = "73412c"
# Construção e pigmentos compartilhados com a Fortaleza. Um lote por espaço.
var talha = preload("res://world/painted/fortress/stonework.gd").new()
const VELADURA = {
	"torre":"a1958b", "campanario":"afa09b", "muralha":"988d8b",
	"parapeito":"baa697", "coluna":"b7a89d", "granito":"c2b5a3",
	"rochedo":"907972", "agulha":"979088", "janela-ogival":"d6c6b7",
	"portas":"cbaba2", "espada":"bce3f8", "brasao":"e6c699"
}
var tintas = {}
var conjunto: StaticBody3D
var formas = {}
var recursos = {}
var rng = RandomNumberGenerator.new()

func _init():
	rng.seed = 140
	talha.torto = 0.
	talha.rng.seed = 1409

func grupo(nome,pai,onde=Vector3.ZERO):
	var n = Node3D.new()
	n.name = nome
	pai.add_child(n)
	n.position = onde
	return n

func iniciar(nome):
	conjunto = StaticBody3D.new()
	conjunto.name = nome
	add_child(conjunto)
	formas[nome] = conjunto
	talha.raiz = conjunto

func fechar():
	if not talha.v.is_empty(): talha.juntar(conjunto,"Cantaria")

func ativo(nome):
	for k in formas:
		formas[k].visible = k==nome
		formas[k].collision_layer = 1 if k==nome else 0
		formas[k].collision_mask = 1 if k==nome else 0

func colisao(p,tam,giro=0.):
	var c = CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	c.shape.size = tam
	c.position = p
	c.rotation.x = giro
	conjunto.add_child(c)
	return c

func face(a,b,c,d,cor):
	talha.camada = 1
	talha.dupla([a,b,c,d],cor)
	talha.camada = -1

func caixa(p,tam,hex,giro=0.,pigmento=-1):
	talha.local(p,giro)
	if pigmento >= 0: talha.camada = pigmento
	elif hex in [MARFIM, PEDRA, NOITE]: talha.camada = 1
	elif hex in [AZUL,"a53142"]: talha.camada = 6
	var fino = tam[tam.min_axis_index()]
	talha.caixa(Vector3.ZERO,tam,hex,minf(.035,fino*.13) if fino>.04 else 0.)
	talha.volta()
	talha.camada = -1

func alvenaria(p,larg,alt,esp,linhas,colunas,giro=0.):
	talha.local(p,giro)
	talha.alvenaria(Vector3.ZERO,larg,alt,esp,linhas,colunas)
	talha.volta()

func malha(mesh,p,esc=1.,pai=null):
	var n = MeshInstance3D.new()
	n.mesh = mesh
	(pai if pai else conjunto).add_child(n)
	n.position = p
	n.scale = Vector3.ONE*esc
	return n

func peca(id,p,esc=1.,giro=0.,pai=null):
	if not recursos.has(id): recursos[id] = load(BASE+id+".res")
	var n = malha(recursos[id],p,esc,pai)
	if id in VELADURA:
		if not tintas.has(id):
			var m = n.mesh.surface_get_material(0).duplicate()
			m.albedo_color = Color(VELADURA[id])
			m.roughness = .91
			tintas[id] = m
		n.material_override = tintas[id]
	n.rotation.y = giro
	return n

func cor_solida(hex):
	var m = StandardMaterial3D.new()
	m.albedo_color = Color(hex)
	m.roughness = .86
	return m

func barra(pai,p,tam,hex):
	var n = malha(BoxMesh.new(),p,1.,pai)
	n.mesh.size = tam
	n.material_override = cor_solida(hex)
	return n

func cabo(a,b,r=.04,hex="b37a42",pai=null):
	var n = malha(CylinderMesh.new(),(a+b)*.5,1.,pai)
	n.mesh.radial_segments = 10
	n.mesh.top_radius = r
	n.mesh.bottom_radius = r
	n.mesh.height = a.distance_to(b)
	n.quaternion = Quaternion(Vector3.UP,a.direction_to(b))
	n.material_override = cor_solida(hex)
	return n

func luz(p,raio,energia,cor="ffcb7a",pai=null):
	var l = OmniLight3D.new()
	(pai if pai else conjunto).add_child(l)
	l.position = p
	l.light_color = Color(cor)
	l.light_energy = energia
	l.omni_range = raio
	return l

func piso(x,centro,larg,comp,y=0.):
	var p = Vector3(x,y-.31,centro)
	var dim = Vector3(larg,.52,comp)
	colisao(p+Vector3.UP*.05,dim)
	caixa(p,dim,NOITE)
	talha.piso(Vector3(x,y,centro),larg,comp,ceili(larg/1.25),ceili(comp/1.07))
	for lado in [-1,1]:
		caixa(p+Vector3(lado*(larg*.5-.09),-.05,0),Vector3(.32,.23,comp+.1),MARFIM)

func tapete(z,comprimento,largura,cor):
	var vinho = cor=="a53142"
	var fita = "531f3a" if vinho else "142d59"
	var fio = "f1b666"
	caixa(Vector3(0,.01,z),Vector3(largura,.018,comprimento),"98253c" if vinho else "164679",0.,6)
	var n = roundi(comprimento/.54)
	for lado in [-1,1]:
		var x = lado*(largura*.5-.154)
		caixa(Vector3(x,.02,z),Vector3(.253,.005,comprimento),fita,0.,6)
		for recuo in [-.116,-.081,.081,.116]:
			caixa(Vector3(x+recuo,.024,z),Vector3(.016,.004,comprimento),fio,0.,6)
		for i in n:
			var centro = Vector3(x,.027,z+comprimento*((i+.5)/n-.5))
			caixa(centro,Vector3(.146,.004,.146),fio,PI/4,6)
			caixa(centro+Vector3.UP*.004,Vector3(.082,.004,.082),fita,PI/4,6)
			for s in [-1,1]:
				caixa(centro+Vector3(0,0,s*.175),Vector3(.037,.004,.037),fio,PI/4,6)
		for i in 45:
			caixa(Vector3(largura*((i+.5)/45.-.5),.008,z+lado*(comprimento*.5+.042)),Vector3(.028,.014,.1),fio,0.,6)

func parapeito(x,z1,z2):
	var z = (z1+z2)*.5
	var comp = absf(z2-z1)
	colisao(Vector3(x,1.3,z),Vector3(.34,3.,comp))
	alvenaria(Vector3(x,0,z),comp,.52,.35,2,ceili(comp/.89),PI/2)
	caixa(Vector3(x,.5,z),Vector3(.39,.075,comp),NOITE)
	caixa(Vector3(x,.59,z),Vector3(.45,.12,comp),MARFIM)
	var n = ceili(comp/3.)
	for k in n+1: peca("parapeito",Vector3(x,0,lerpf(z1,z2,float(k)/n)),.89)

func aros(pai,p):
	var aro = grupo("Corrente",pai,p)
	var t = TorusMesh.new()
	t.inner_radius = 1.04
	t.outer_radius = 1.105
	var n = malha(t,Vector3.ZERO,1.,aro)
	n.rotation.x = PI/2
	var mat = cor_solida("ffda75")
	mat.emission_enabled = true
	mat.emission = Color("fdb84a")
	mat.emission_energy_multiplier = .7
	n.material_override = mat
	for i in 12:
		var a = i*PI/6
		var b = barra(aro,Vector3(cos(a),sin(a),0)*1.21,Vector3(.12,.12,.08),"fff7cb")
		b.rotation.z = PI/4+a
	return aro
