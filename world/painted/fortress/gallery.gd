extends "stonework.gd"
# As passagens úteis ficam do lado oposto às pedras caídas.
const MONTES = [[-7.5,-1],[-12.,1],[-17.,-1]]
const PAREDE = -26.
var vedacao = Node3D.new()
var fragmentos = []
var boca_duto
var fulgor
var poeira
var faixas = []

static func chao(z):
	return 3.-clampf((-z-27.)*.22,0.,2.2)

func montar(no):
	raiz = no
	rng.seed = 376
	torto = 0.
	raiz.add_child(vedacao)
	vedacao.position = Vector3(12,3,PAREDE)
	for s in [-1,1]:
		local(Vector3(12+s*3.48,2.68,-13.5),-s*PI/2.)
		alvenaria(O,29.,6.,.84,9,23)
		for y in [.32,.58,4.7]:
			caixa(Vector3(0,y,.48),Vector3(29,.21,.23),"665764",.039)
		volta()
		for i in 4:
			var z = -4.6-5.8*i
			var x = 12+s*2.78
			peca(170,Vector3(x,3.68,z),.87,-s*PI/2.)
			luz(Vector3(x-s*.56,5.33,z),"66ccff",4.,2.67)
			arandela(Vector3(x,4.84,z-2.13),-s*PI/2.,5.)
	peca(158,Vector3(12,6.16,-25.39),.74)
	for z in [0.,-7.5,-13.3,-19.1,-25.38]:
		for s in [-1,1]:
			var x = 12+s*2.79
			alvenaria(Vector3(x,2.85,z),.76,3.4,.91,6,1)
			for y in [3.2,5.94,6.16]:
				caixa(Vector3(x,y,z),Vector3(1.04,.23,1.17),"958578",.044)
		arco(Vector3(12,6.24,z+.4),2.47,1.48,.57,.84,"998a78")
	for i in 9:
		piso(Vector3(12,3.,-i*3.-1.5),6.4,3.,6,3)
	caixa(Vector3(12,8.1,-14),Vector3(7,.5,30),"514960")
	for q in MONTES:
		var s = q[1]
		var x = 12+s*1.92
		peca(157,Vector3(x,2.87,q[0]-.24),1.64,.52*s)
		for k in 6:
			local(Vector3(x+(.65-k*.38)*s,3.12+rng.randf_range(0,.23),q[0]+rng.randf_range(0,.69)),Basis.from_euler(Vector3(.23*k,.78*k,.1*k)))
			camada = 1
			caixa(O,Vector3(.83,.82,1.),sorte(PEDRAS),.091)
			volta()
		camada = -1
	# Uma luz dourada vaza apenas pelas rachaduras.
	for s in [-1,1]:
		alvenaria(Vector3(12+s*2.37,2.9,-26.23),1.8,4.,1.,7,2)
		arandela(Vector3(12+s*1.81,4.43,-25.37))
		peca(157,Vector3(12+s*2.37,3.03,-25.68),.84)
		peca(145,Vector3(12+s*2.37,3.13,-25.61),.81)
	alvenaria(Vector3(12,5.66,-26.1),3.,1.47,.78,3,3)
	boca_duto = peca(157,Vector3(12,2.5,-26.58),2.82)
	# Subsolo em rampa, arcos sucessivos com luz rasante.
	camada = 4
	for i in 46:
		var z = -27.14-i*.28
		caixa(Vector3(12,chao(z)-.14,z),Vector3(3.92,.28,.284),sorte(LAJES),.025)
	camada = 1
	for s in [-1,1]:
		local(Vector3(12+s*2,-1.,-34.),-s*PI/2.)
		alvenaria(O,14.6,7.8,.47,13,12)
		volta()
		for i in 5:
			var z = -28.42-i*2.58
			alvenaria(Vector3(12+s*1.73,chao(z)-.3,z),.36,3.9,.51,7,1)
			if i%2==0: arandela(Vector3(12+s*1.56,chao(z)+1.62,z),-s*PI/2,4.6)
			if s>0: arco(Vector3(12,chao(z)+2.17,z+.24),1.58,.98,.44,.49,"977f74")
	camada = 1
	caixa(Vector3(12,5.9,-34.),Vector3(4.,.44,16.),"273048")
	for s in [-1,1]:
		alvenaria(Vector3(12+s*1.41,.2,-41.26),1.33,4.,1.,7,2)
	alvenaria(Vector3(12,3.11,-41.26),1.66,1.21,1.,2,2)
	piso(Vector3(12,.8,-42.34),4.,5.72,4,6)
	alvenaria(Vector3(12,0,-45.14),4.,4.,.42,7,5)
	peca(158,Vector3(12,1.44,-44.68),.98)
	luz(Vector3(12,1.91,-43.27),"ff942b",5.,4.1)
	luz(Vector3(12,1.75,-39.),"ff8934",5.,3.4)
	juntar(no,"Abóbadas")
	# Juntas irregulares trianguladas, deslocadas individualmente no impacto.
	var cantos = [Vector2(-1.48,.01),Vector2(-.42,.01),Vector2(.16,.01),Vector2(1.48,.01),Vector2(1.48,.99),Vector2(1.48,1.97),Vector2(1.48,2.79),Vector2(.83,2.79),Vector2(-.51,2.79),Vector2(-1.48,2.79),Vector2(-1.48,1.82),Vector2(-1.48,.77)]
	var miolo = Vector2(.01,1.02)
	for i in cantos.size():
		var a = cantos[i]
		var b = cantos[(i+1)%cantos.size()]
		var e = (a+miolo)*.5+Vector2(.17*sin(i*3.6),.2*cos(i*4.8))
		var f = (b+miolo)*.5+Vector2(.17*sin(((i+1)%12)*3.6),.2*cos(((i+1)%12)*4.8))
		pedaco([a,b,f,e],i)
		pedaco([e,f,miolo],i+12)
	fulgor = luz(Vector3(12,4.1,-24.68),"ffc45f",4.41,1.18)
	poeira = luz(Vector3(12,4.22,-26.5),"ffcf66",5.,0.)

func pedaco(pontos,i):
	var escala = .975
	var c = Vector3.ZERO
	for p in pontos: c += Vector3(p.x,p.y,0)/pontos.size()
	var topo = []
	var base = []
	for p in pontos:
		var vtx = (Vector3(p.x,p.y,0)-c)*escala
		topo.append(vtx)
		base.push_front(vtx-Z*.28)
	camada = 1
	face(topo,sorte(["847275","9b8480","937c70","ad9380","8c8590"]),Z)
	face(base,"81635b",-Z)
	for k in topo.size():
		var a = topo[k]
		var b = topo[(k+1)%topo.size()]
		face([a,b,b-Z*.28,a-Z*.28],"4d3030",(a+b)*.5)
	camada = -1
	var f = juntar(vedacao,"Lasca"+str(i))
	f.position = c+Z*rng.randf_range(.15,.24)
	fragmentos.append([f,f.position])

func quebrar(u):
	poeira.light_energy = 2.36*sin(PI*u)
	fulgor.light_energy = (1.-u)*1.18
	for q in fragmentos:
		var d = q[1]-Y
		q[0].position = q[1]+u*Vector3(d.x*1.42,2.+d.y*.76,-2.-d.length())-Y*6.2*u*u
		q[0].rotation = Vector3(d.x*u*3.,u*4.,d.y*u)
		q[0].scale = Vector3.ONE*maxf(.001,1.-u*u)
	vedacao.visible = u<1.
	boca_duto.visible = u<1.
