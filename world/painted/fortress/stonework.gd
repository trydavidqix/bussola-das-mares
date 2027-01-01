extends "res://world/village/painter.gd"
const PEDRAS = ["748598","8291a2","8b98a7","8294ac","77869c","97a2a3","8e999d"]
const LAJES = ["b2a898","a5a2a0","a39da1","b3aba4","b7aba2","a69e96"]
const MELADO = "ffc054"
var raiz:Node3D

func peca(id,p,t=1.,g=0.,pai=null):
	var o = MeshInstance3D.new()
	o.mesh = load("res://world/painted/fortress/%d.res"%id)
	if id in [302,301,304,305,327,326,152,157]:
		var tinta = o.mesh.surface_get_material(0).duplicate()
		tinta.albedo_color = Color({327:"827368",326:"96b781",152:"b4967e",157:"bcb6af"}.get(id,"b3aaa4"))
		o.material_override = tinta
	o.position = p
	o.scale = t if t is Vector3 else Vector3.ONE*t
	o.rotation.y = g
	(pai if pai else raiz).add_child(o)
	return o

func eixo_peca(id,p,t,g=0.):
	var eixo_local = Node3D.new()
	eixo_local.position = p
	eixo_local.rotation.y = g
	raiz.add_child(eixo_local)
	var o = peca(id,O,t,0.,eixo_local)
	o.position = -o.get_aabb().get_center()*t
	return eixo_local

func luz(p,cor_l,alcance,forca,pai=null):
	var l = OmniLight3D.new()
	l.position = p
	l.light_color = Color(cor_l)
	l.omni_range = alcance
	l.light_energy = forca
	(pai if pai else raiz).add_child(l)
	return l

func alvenaria(p,l,h,prof=.72,fiadas=5,colunas=7):
	# Blocos desencontrados e quinas arredondadas. Pivô no centro da base.
	camada = 1
	var a = float(h)/fiadas
	var b = float(l)/colunas
	for i in fiadas:
		var n = colunas+i%2
		var x = -l*.5
		for k in n:
			var largura = b*.5 if i%2==1 and k in [0,n-1] else b
			caixa(p+Vector3(x+largura*.5,a*(i+.5),rng.randf_range(-.022,.022)),Vector3(largura-.005,a-.006,prof),sorte(PEDRAS),minf(.046,a*.09))
			x+=largura
	camada = -1

func piso(p,l,d,nx,nz):
	camada = 4
	for i in nx:
		for k in nz:
			var c = p+Vector3(l*((i+.5)/nx-.5),-.11,d*((k+.5)/nz-.5))
			caixa(c,Vector3(float(l)/nx-.005,.22,float(d)/nz-.005),sorte(LAJES),.029)
	camada = -1

func bandeirola(p,t):
	local(p,Basis.IDENTITY.scaled(Vector3.ONE*t))
	tubo(Vector3(-.72,.1,0),Vector3(.72,.1,0),.044,OURO)
	for s in [-1,1]: bola(Vector3(s*.72,.1,0),Vector3.ONE*.083,MELADO)
	camada = 6
	dupla([Vector3(-.53,.1,0),Vector3(.53,.1,0),Vector3(.53,-1.7,.05),Vector3(0,-2.14,.11),Vector3(-.53,-1.7,.05)],"164985")
	for s in [-1,1]:
		viga(Vector3(s*.49,.08,.019),Vector3(s*.49,-1.67,.074),.036,MELADO)
		viga(Vector3(s*.49,-1.67,.074),Vector3(0,-2.08,.132),.036,MELADO)
	camada = -1
	volta()
	peca(158,p+Vector3(0,-1.29,.116)*t,.66*t)

func arandela(p,g=0.,alcance=4.8):
	peca(163,p-Y*.32,1.12,g)
	var frente = Z.rotated(Y,g)
	luz(p+frente*.42,"ffad47",alcance,1.58)
	bola(p+frente*.107,Y*.13+Vector3(.062,0,.062),"ffda73")
