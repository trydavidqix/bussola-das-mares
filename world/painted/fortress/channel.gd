extends "stonework.gd"
# x, cota inferior da grade. A maré deixou uma crista de pedra entre as passagens.
const GRADES = [[-13.,-4.1],[-8.,-3.54],[-3.65,-4.58]]
const RECIFES = [[-10.54,-2.88],[-5.91,-3.46]]
const PIVO = Vector3(-1.22,-2.77,-.32)
var haste
var bolhas = []
var brilho

func montar(no):
	raiz = no
	rng.seed = 401
	torto = 0
	alvenaria(Vector3(-8,-7.2,-4.8),32,12.,1,14,21)
	piso(Vector3(-8,-6.58,0),32,12,17,5)
	for x in [-18,-13,-8,-3.65,2.]:
		alvenaria(Vector3(x,-6.68,-3.78),1.4,8.,1.,9,1)
		for y in [-5.64,-1.34]:
			caixa(Vector3(x,y,-3.72),Vector3(1.72,.31,1.36),"5c828c",.06)
	for x in [-15.6,-10.46,-5.78,-.9]:
		peca(157,Vector3(x,-4.75,-4.1),1.91)
		peca(145,Vector3(x,-4.55,-4.),1.81)
		luz(Vector3(x,-1.09,-2.61),"43fbef",5.,.97)
	for q in GRADES:
		var x = q[0]
		var y = q[1]
		var giro = -1.30
		peca(145,Vector3(x,y,0),Vector3(3.51,(1.-y)/1.1,2.),giro)
		local(Vector3(x,y,0),giro)
		for a in [-1]:
			caixa(Vector3(a*2.13,2.51,0),Vector3(.5,5.3,.51),"604a3d",.072)
			for h in [.04,.21,1.81,3.46]:
				caixa(Vector3(a*2.13,h,0),Vector3(.58,.095,.59),OURO,.024)
		caixa(Vector3(0,.01,0),Vector3(4,.124,.24),"cd732f",.026)
		volta()
	for q in RECIFES:
		var h = q[1]+6.72
		peca(327,Vector3(q[0],-6.72,0),Vector3(.83,h/2.,1.85))
		peca(327,Vector3(q[0]-.36,-6.72,-1.58),Vector3(.86,h/2.5,1.03))
	for i in 52:
		var x = rng.randf_range(-20,3)
		var z = rng.randf_range(-3.9,-1.57) if i%3 else rng.randf_range(1.52,2.36)
		var p = Vector3(x,-6.58,z)
		bola(p,Vector3(.61,.26,.56)*rng.randf_range(.34,1.51),sorte(["50777b","305764","c1996d"]))
		for k in 4:
			var d = Vector3(rng.randf_range(-.44,.44),rng.randf_range(.28,1.1),.05)
			var b = p+d*.54+X*.09
			dupla([p-X*.03,b-X*.1,p+d,b+X*.07,p+X*.04],sorte(["36826a","4db392","7ac86d","d97853"]))
	camada = 5
	for i in 5:
		argola(PIVO-Z*.08,.38+i*.066,.048,OURO)
	tubo(PIVO-Z*3.86,PIVO,.35,"3b4658",18)
	bola(PIVO+Z*.09,Vector3.ONE*.209,"f9bd50")
	juntar(no,"Canal")
	tubo(O,Y*.96,.082,"dd8729",10)
	tubo(Y*.83-Z*.03,Y*.83+Z*.36,.142,"f55b24",12)
	bola(Y*.83+Z*.36,Vector3.ONE*.15,"ffda56")
	haste = juntar(no,"Alavanca")
	haste.position = PIVO+Z*.16
	haste.rotation.z = .87
	brilho = luz(PIVO+Vector3(-.42,.61,.8),"ffbc3d",2.8,1.38)
	for i in 54:
		var r = rng.randf_range(.012,.061)
		argola(O,r,.005,"8ce8de",9)
		var b = juntar(no,"Bolha"+str(i),0.,false)
		b.position = Vector3(rng.randf_range(-19.,1.),rng.randf_range(-6.,0.),rng.randf_range(-1.8,1.46))
		bolhas.append(b)

func atualizar(dt,t):
	for b in bolhas:
		b.position.y = wrapf(b.position.y+dt*.54,-6.47,0.)
		b.position.x += .09*dt*sin(t*2.1+b.position.y)
