extends "stonework.gd"
const PE = Vector3(1.78,3.,.81)
const ALTURA = 5.84
const TRAVA = Vector3(12.54,6.47,-.57)
var rodas = []
var tabuleiro = Node3D.new()
var escada
var portao
var trava
var luz_trava
var luz_relogio
var altura = 0.
var aberta = false

func montar(no):
	raiz = no
	rng.seed = 611
	torto = 0
	raiz.add_child(tabuleiro)
	tabuleiro.position = Vector3(3,3,0)
	peca(152,Vector3(3,-1.23,0),1.,PI*.5,tabuleiro)
	for x in [0.,12.]:
		alvenaria(Vector3(x,-1,0),6.,3.8,4.52,6,6)
		piso(Vector3(x,3,0),6,4.86,6,5)
		for y in [.29,2.52]:
			caixa(Vector3(x,y,0),Vector3(6.14,.28,4.78),"97887d",.05)
		for i in 3:
			peca(327,Vector3(x-2+2*i,-1.61,2.41),Vector3(1.24,1.,1.16),i)
	peca(301,Vector3(0,1.36,-5.3),1.37)
	peca(302,Vector3(-4,-.14,-5.),1.15)
	peca(302,Vector3(19,0,-7.3),1.3)
	peca(326,Vector3(-2.04,2.9,-1.26),1.18)
	for i in 6:
		peca(301,Vector3(-12.+i*8.46,-.57,-13.6),1.31)
	for x in [-10,5.75,22]:
		peca(302,Vector3(x,0,-17.87),1.4)
	for i in 5:
		peca(327,Vector3(-17+2.86*i,-1.39,-5.51),Vector3(1.7,1.74,2.31),i)
	peca(326,Vector3(-12.13,1.5,-5.11),2.2)
	# Poço da roda e trilho da comporta
	piso(Vector3(-9,.61,2.86),18.62,1.08,17,1)
	for x in range(-18,1,2):
		tubo(Vector3(x,-.3,2.86),Vector3(x,.43,2.86),.18,P)
	escada = peca(204,Vector3(0,.61,2.68),Vector3(.89,.814,.95))
	peca(189,Vector3(-.69,2.71,2.47),.74)
	for x in [-.42,.42]:
		tubo(Vector3(x,2.38,2.63),Vector3(x,3.27,2.63),.047,OURO)
		tubo(Vector3(x,3.27,2.63),Vector3(x,3.04,1.69),.047,OURO)
	# A galeria fica na muralha do outro lado do fosso.
	for s in [-1,1]:
		alvenaria(Vector3(12+s*2.35,2.87,-2.61),2.52,6.58,1.31,9,3)
		bandeirola(Vector3(12+s*2.13,7.36,-1.81),1.19)
		arandela(Vector3(12+s*1.52,4.67,-1.69))
	alvenaria(Vector3(12,5.64,-2.67),2.3,3.81,1.36,5,2)
	camada = 1
	caixa(Vector3(12,4.39,-4.2),Vector3(2.4,2.91,.2),"18233c")
	for s in [-1,1]:
		caixa(Vector3(12+s*1.17,4.39,-3.13),Vector3(.24,2.91,2.2),"525976")
	camada = -1
	piso(Vector3(12,3.,-3.32),2.24,1.8,2,2)
	luz(Vector3(12,4.13,-3.18),"ffb04e",2.69,1.31)
	portao = peca(155,Vector3(12,2.92,-2.05),Vector3(1.56,1.27,1.))
	peca(154,Vector3(0,1.15,.652),1.86,0.,portao)
	# Passarela alta, apoiada nos mesmos mancais do tabuleiro.
	for x in [1.78,10.36]:
		for z in [-.21,.38]:
			caixa(Vector3(x,4.41,z),Vector3(.22,2.82,.22),"70401f",.017)
			for y in [3.19,3.32,5.45,5.62]:
				caixa(Vector3(x,y,z),Vector3(.26,.084,.26),OURO,.018)
		for s in [-1,1]:
			viga(Vector3(x,4.98,0),Vector3(x+.71*s,5.73,0),.142,"95532f",.13,.016)
	peca(204,Vector3(PE.x,3.,.549),Vector3(.62,.95,.75))
	for x in [2.,10.93]:
		var l = 2. if x<4 else 3.86
		caixa(Vector3(x,ALTURA-.125,.08),Vector3(l,.25,.85),"ac632d",.032)
		caixa(Vector3(x,ALTURA-.072,.51),Vector3(l,.061,.045),MELADO)
	juntar(no,"Mecanismos")
	caixa(Vector3(3,ALTURA-3.13,.08),Vector3(6,.26,.85),"af672c",.024)
	caixa(Vector3(3,ALTURA-3.07,.51),Vector3(6,.061,.046),MELADO)
	for i in 13:
		caixa(Vector3(i*.48+.11,ALTURA-3.026,.08),Vector3(.062,.065,.89),"facc74",.01)
	juntar(tabuleiro,"Viga")
	# Rodas gêmeas no canal de fuga. O pinhão gira no sentido oposto.
	for x in [4.52,7.53]:
		tubo(Vector3(x,1.02,-2.38),Vector3(x,1.02,2.87),.22,P,12)
		for z in [2.26,-2.26]:
			viga(Vector3(3 if x<6 else 9,1.72,z),Vector3(x,1.03,z),.34,MEL,.17)
		var r = eixo_peca(149,Vector3(x,1.02,2.67),.717)
		rodas.append(r)
		rodas.append(eixo_peca(150,Vector3(x,1.02,3.21),.68))
		rodas.append(eixo_peca(151,Vector3(x+.86,1.02,3.26),1.34))
	for x in [2.84,9.22]:
		rodas.append(eixo_peca(150,Vector3(x,2.02,2.49),.93))
		luz(Vector3(x,2.02,3.53),"febb58",3.41,1.86)
	trava = eixo_peca(150,TRAVA,.61)
	tubo(O,Z*.31,.094,OURO)
	tubo(Z*.31,Z*.31+Y*.47,.056,MELADO)
	bola(Z*.31+Y*.47,Vector3.ONE*.121,"f94219")
	juntar(trava,"Manivela")
	luz_trava = luz(TRAVA+Z*.91,"ffab21",2.4,1.29)
	luz_relogio = luz(Vector3(6,5.77,1.1),"5bdeff",9.,0.)
	atualizar(0.,0.)

func atualizar(t,gelado):
	altura = 0. if aberta else maxf(0.,sin(t*1.36))*.29
	tabuleiro.rotation.z = altura
	for i in rodas.size():
		var sentido = -1. if i%3==2 else 1.
		rodas[i].rotation.z = t*sentido*(1.72 if i%3==2 else .59)
	luz_relogio.light_energy = 2.7 if gelado>0 else 0.
	luz_trava.light_color = Color("7fffaa") if aberta else Color("ffae24")

func baixar(u):
	escada.position.y = lerpf(3.,.61,u)
	escada.scale.y = maxf(.001,.814*u)
