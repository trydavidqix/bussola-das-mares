extends "res://world/village/painter.gd"

func montar(pai:Node3D) -> void:
	local(Vector3(-12.844,1.62,1.55),-.168)
	banca("cf462f",true)
	volta()
	local(Vector3(-9.882,1.62,.72),-.15)
	banca("dd9c39",false)
	volta()
	local(Vector3(-16.45,1.62,3.54),1.02)
	for i in [-1,1]:
		tubo(X*i,Y*2.35+X*i*1.16,.077,P)
		barril(Vector3(i*.65,0,-.372))
	rede(Vector3(-1.16,2.1,0),Vector3(1.16,2.218,0),1.108)
	cesto(Vector3(.433,0,.364),.55,.61)
	volta()
	for i in 2:
		var b:=Vector3(4.52+i*.996,1.62,.75)
		tubo(b,b+Vector3((i-.5)*.52,1.96,0),.064,MEL)
		local(b+Y*1.725)
		corda(O,.083,3)
		volta()
		cesto(b+Vector3(-.421,0,.142),.288,.388)
	rede(Vector3(4.302,3.349,.75),Vector3(5.757,3.301,.75),1.138)
	corda(Vector3(5,1.805,.804),.325,4)
	fio([Vector3(-8.66,1.48,10.772),Vector3(-8.357,1.092,10.726),Vector3(-7.933,1.042,10.566)],.027,"e0ac6b")
	juntar(pai,"Mercado",68)

func banca(c:Variant,fruta:bool) -> void:
	for i in [-1,1]:
		for j in [-1,1]:
			var p:=Vector3(i*1.35,0,j*.776)
			tubo(p,p+Y*2.563,.063,P)
			corda(p+Y*2.456,.069,2)
		tubo(Vector3(i*1.35,2.39,-.786),Vector3(i*1.35,2.39,.786),.055,MEL)
		tubo(Vector3(-1.512,2.386,i*.786),Vector3(1.512,2.386,i*.786),.046,P)
		tubo(Vector3(1.38*i,2.34,0),Vector3(1.38*i,2.916,0),.055,P)
	lampiao(Vector3(1.335 if fruta else -1.334,2.218,.769))
	for i in 12:
		var x:=(i-6)*.24
		var tecido:Variant=PANO if i%2 else c
		for lado in [-1,1]:
			var a:=Vector3(x,2.846,0)
			var b:=Vector3(x,2.415,.892*lado)
			var m:=(a+b)*.5-Y*.094
			var w:=X*.24
			dupla([a,m,m+w,a+w],tecido)
			dupla([m,b,b+w,m+w],tecido)
			dupla([b,b+w,b+w-Y*.172,b+.12*X-.234*Y,b-Y*.172],tecido)
	mesa(Vector3(0,0,.166),2.564,1.089,.729)
	for j in 3:
		# A aresta dianteira toca o tampo e uma travessa sustenta o fundo.
		var altura:=.729+.052*cos(.253)+.414*sin(.253)
		var apoio:=altura-.729-.052/cos(.253)+.3*tan(.253)
		caixa(Vector3((j-1)*.81,.729+apoio*.5,-.102),Vector3(.66,apoio,.04),P)
		local(Vector3((j-1)*.81,altura,.218),Basis(X,.253))
		caixa(O,Vector3(.791,.104,.828),P)
		for i in [-1,1]:
			caixa(Vector3(.368*i,.092,0),Vector3(.047,.174,.854),MEL)
			caixa(Vector3(0,.086,.402*i),Vector3(.737,.151,.033),MEL)
		if fruta:
			var tom:String=["e54320","ffc542","89ac2d"][j]
			var r:=.109
			var base:=.052+r*(1. if redondo else .98)
			for z in [-1,0,1]:
				for x in [-1,0,1]:
					bola(Vector3(x*.22,base,z*.22),Vector3.ONE*r,tom,10)
			for z in [-1,1]:
				for x in [-1,1]:
					bola(Vector3(x*.11,base+.146,z*.11),Vector3.ONE*r,tom,10)
		else:
			camada=5
			for u in 4:
				var escala:=.596+.014*((u+j)%3)
				# A barriga e a ponta inferior da cauda apoiam no mesmo plano.
				var f:=1. if redondo else .98
				var raio:=.06 if redondo else .16
				var ang:=-atan((.083+.091*f-.164*f)/(.44+(.417-.113)*raio))
				var h:=.052+escala*(.164*f*cos(ang)-.417*raio*sin(ang))
				local(Vector3(.171*(u-1.5),h,.026),Basis(Y,PI*(.5 if u%2 else -.5))*Basis(Z,ang))
				peixe(O,escala,"5290a1" if (u+j)%2 else "c3d4d6")
				volta()
			camada=-1
		volta()
	cesto(Vector3(-.849,0,1.026),.313,.5)
	if fruta:
		for i in 6:
			var angulo:=TAU*i/6
			bola(Vector3(-.849+.193*sin(angulo),.6,1.026+.193*cos(angulo)),Vector3.ONE*.096,"faa329",10)
		bola(Vector3(-.849,.6,1.026),Vector3.ONE*.096,"faa329",10)
	else: barril(Vector3(.657,0,1.018),.688)
