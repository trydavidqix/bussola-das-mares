extends "stonework.gd"
const TORRE = Vector3(0,0,-34)
var guardas = []

func montar(no):
	raiz = no
	rng.seed = 374
	torto = 0.
	for i in range(-4,5):
		peca(301,Vector3(i*8.6,-.74,-20),1.31)
		if abs(i)>1: peca(301,Vector3(i*8.6,4.2,-26),1.33)
	peca(304,TORRE+Y*4,1.83)
	peca(301,TORRE+Z*3,2.)
	for s in [-1,1]:
		peca(302,Vector3(s*7,3,-27),1.52)
		peca(302,Vector3(s*19,.06,-19),1.43)
		peca(302,Vector3(s*11,-.57,-13),1.19)
		peca(302,Vector3(s*32,.21,-23),1.02)
		peca(305,Vector3(s*5,2.6,-12),1.24)
		peca(301,Vector3(s*6.92,-.46,-12.1),1.08)
		peca(301,Vector3(s*21,-.74,-15),1.28)
		bandeirola(Vector3(s*5.25,4.93,-9.41),1.54)
		for i in 12:
			var x = s*(23+i*1.72)
			var z = rng.randf_range(-18,-5)
			var t = rng.randf_range(1.46,4.4)
			peca(327,Vector3(x,-1.2,z),Vector3(t, t*.7, t),i*.72)
			if i%2: peca(326,Vector3(x,t*.91-.98,z),t*.97)
	alvenaria(Vector3(0,0,-12.1),7,8,2,9,6)
	peca(145,Vector3(0,-.3,-10.96),Vector3(4.4,4.65,2.))
	camada = 1
	arco(Vector3(0,3.8,-10.36),2.56,2.,.65,1.01,"c8b7a3")
	for s in [-1,1]:
		caixa(Vector3(s*2.88,1.92,-10.7),Vector3(.66,3.88,.86),"c5b7a4",.066)
		piso(Vector3(s*4.38,1.18,-8.7),3.1,3,3,2)
		caixa(Vector3(s*4.38,.22,-8.7),Vector3(3.1,1.62,3),"697581",.07)
		guardas.append(Vector3(s*4,1.18,-8.03))
		arandela(Vector3(s*2.88,2.98,-10.12))
	camada = -1
	peca(158,Vector3(0,5.51,-10.09),1.91)
	for s in [-1,1]:
		tubo(Vector3(s*4.,1.18,-7.39),Vector3(s*4.,2.61,-7.39),.104,FERRO)
		bola(Vector3(s*4.,2.61,-7.39),Vector3.ONE*.142,OURO)
	for i in 41:
		var u = (i-20)/20.
		local(Vector3(u*4.,1.16+u*u*1.26,-7.39),Basis(X,i%2*1.18))
		argola(O,.169,.049,"514344",10)
		volta()
	for i in 6:
		peca(327,Vector3(-20.2+.63*i,-.98,-2.1-.29*i),Vector3(1.94,1.8+.65*sin(i),1.44),i)
	peca(326,Vector3(-19.1,2.13,-2),1.6)
	peca(327,Vector3(-18,-1.42,.09),Vector3(1.47,.998,1.18))
	camada = 1
	caixa(Vector3(-18,-.21,.02),Vector3(2.4,1.66,1.92),"837963",.22)
	peca(327,Vector3(-18.98,-.78,-.01),.68)
	camada = -1
	for i in 5:
		peca(327,Vector3(-15.1+i*3.1,-1.37,-2.),Vector3(1.63,1.06,1.38),i*2.)
	for i in 3:
		peca(301,Vector3(-12.4+i*12.44,6.,-31.),1.84)
	juntar(no,"Porto")
