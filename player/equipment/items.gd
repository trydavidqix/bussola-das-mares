extends "res://world/village/painter.gd"
## As peças de cenário e os acessórios usam as mesmas malhas em metros.
const COURO := "7b3821"
const BORDA := "4c2822"
const LONA := "c87a3d"
const LINHO := "efbd74"
const CORDAO := "ebba69"
const MARINHO := "133b72"
const AZUL := "1372ba"
const LUZ := "65ccdd"
const LATAO := "e7a545"
const OURO_CLARO := "ffdd86"
const NO := Vector3(0,.132,-.198)
const IDS := [&"mochila",&"faixa",&"lanterna",&"corda",&"luneta",&"comida"]

func tipo(c:String) -> int:
	if c in [LONA,LINHO,MARINHO,AZUL,LUZ,CORDAO,COURO,BORDA]: return 6
	if c in [OURO_CLARO,"925427","3c8590","297798"]: return 5
	return super.tipo(c)

func peca(id:StringName) -> Node3D:
	return montar(id,false)

func montar(id:StringName,vestida:bool) -> Node3D:
	if id not in IDS: return null
	var raiz:=Node3D.new()
	raiz.name=String(id).capitalize()
	match id:
		&"mochila":
			_mochila(vestida)
			juntar(raiz,"Bornal")
			if vestida:
				var luz:=peca(&"lanterna")
				luz.scale=Vector3.ONE*.351
				luz.position=Vector3(-.085,.024,.11)
				raiz.add_child(luz)
				luz.hide()
				luz.acender(false)
		&"faixa": _bandana(raiz,vestida)
		&"corda":
			local(Vector3(0,.124,0),Basis(X,-.26))
			_rolo(.105)
			volta()
			juntar(raiz,"Cabo")
		&"lanterna": _lanterna(raiz)
		&"luneta":
			_luneta()
			juntar(raiz,"Oculo")
		&"comida":
			_merenda()
			juntar(raiz,"Merenda")
	# Encosta o ponto inferior real no apoio, inclusive nas pontas do pano.
	var minimo:=INF
	for parte:MeshInstance3D in raiz.find_children("*","MeshInstance3D",true,false):
		var trans:=parte.transform
		var acima:=parte.get_parent()
		while acima!=raiz:
			trans=acima.transform*trans
			acima=acima.get_parent()
		for p:Vector3 in parte.mesh.surface_get_arrays(0)[0]:
			minimo=minf(minimo,(trans*p).y)
	for filho in raiz.get_children():
		filho.position.y-=minimo
		if id==&"faixa" and not vestida:filho.position.z+=.106
	raiz.set_meta("base",minimo)
	return raiz

# Cabo de sisal em três voltas com coseduras, amarrações e chicote.
func _rolo(r:float):
	var fio_r:=r*.098
	for volta_i in 3:
		var raio:=r*(1.-volta_i*.188)
		var ultimo:=Vector3.ZERO
		for i in 33:
			var a:=i*TAU/32.
			var p:=Vector3(cos(a)*raio,sin(a)*raio,sin(a*3+volta_i)*.28*fio_r)
			if i: tubo(ultimo,p,fio_r,CORDAO if i%2 else "c98749",6)
			ultimo=p
	for j in [0.,PI*.61,PI*1.41]:
		local(O,Basis(Z,j))
		caixa(X*r*.81,Vector3(.595,.184,.259)*r,COURO,.03*r)
		caixa(X*r*.81+Z*r*.133,Vector3(.524,.062,.032)*r,LINHO)
		volta()
	fio([Vector3(.64,0,0)*r,Vector3(.47,-.74,.17)*r,Vector3(.63,-1.08,.24)*r],fio_r,CORDAO,7)
	bola(Vector3(.63,-1.08,.24)*r,Vector3.ONE*.134*r,COURO)

func _mochila(vestida:bool):
	# Corpo costurado, ombreiras e almofada de encosto.
	var a:=anel(.081,.042,.006,.02)
	face(a,BORDA,-Y)
	for nivel in [[.096,.050,.024,COURO],[.098,.051,.056,COURO],[.097,.054,.155,LONA],[.094,.05,.198,LONA],[.068,.035,.223,LINHO]]:
		var b:=anel(nivel[0],nivel[1],nivel[2],.021)
		faixa(a,b,nivel[3])
		a=b
	face(a,LONA,Y)
	caixa(Vector3(0,.207,.009),Vector3(.202,.049,.118),COURO,.02)
	caixa(Vector3(0,.172,.061),Vector3(.19,.084,.022),"97502d",.008)
	for lado in [-1,1]:
		var x:float=.061*lado
		caixa(Vector3(x,.111,.066),Vector3(.023,.187,.017),BORDA,.006)
		caixa(Vector3(x,.149,.078),Vector3(.029,.024,.006),LATAO,.002)
		caixa(Vector3(x,.151,.082),Vector3(.018,.012,.003),COURO,.001)
		tubo(Vector3(x,.159,.079),Vector3(x,.143,.085),.002,OURO_CLARO)
		for y in [.042,.116,.193]:
			tubo(Vector3(x,y,.072),Vector3(x,y,.077),.004,LATAO,8)
		for j in 8:
			caixa(Vector3(lado*(.008+j*.01),.136,.072),Vector3(.006,.002,.001),LINHO)
		var presilha:=[Vector3(x,.198,-.036),Vector3(x,.24,-.047),Vector3(x*.86,.26,-.055),Vector3(x*.61,.27,-.057)]
		for j in 3: viga(presilha[j],presilha[j+1],.022,COURO,.009,.002)
		if vestida:
			# As presilhas voltam sob o lenço e o enchimento acompanha as costas.
			viga(presilha[3], Vector3(x,.26,-.116), .021, COURO, .012, .002)
			var contorno := [Vector3(x*.58,.017,-.046), Vector3(x*.58,.051,-.055), Vector3(x*.58,.121,-.063), Vector3(x*.58,.188,-.067)]
			for j in 3:
				var trecho:Vector3 = contorno[j+1]-contorno[j]
				local((contorno[j]+contorno[j+1])*.5,Basis(X,atan2(trecho.z,trecho.y)))
				caixa(O,Vector3(.057,trecho.length()+.01,.049),BORDA,.006)
				volta()
		else:
			caixa(Vector3(.038*lado,.159,-.063),Vector3(.05,.088,.023),BORDA,.008)
		var pin:=Vector3(.038*lado,.267,-.057)
		tubo(pin-Z*.005,pin+Z*.01,.011,LATAO,8)
		tubo(pin+Z*.009,pin+Z*.012,.006,OURO_CLARO,8)
		tubo(pin+Z*.003,Vector3(0,.274,-.054),.008,COURO)
		caixa(Vector3(.097*lado,.095,.006),Vector3(.012,.086,.07),COURO,.005)
		caixa(Vector3(.098*lado,.128,.006),Vector3(.014,.019,.082),LINHO,.006)
		tubo(Vector3(.1*lado,.112,.006),Vector3(.107*lado,.112,.006),.006,LATAO,8)
	caixa(Vector3(0,.072,.062),Vector3(.093,.071,.036),LONA,.012)
	caixa(Vector3(0,.097,.083),Vector3(.095,.026,.008),COURO,.003)
	tubo(Vector3(0,.089,.084),Vector3(0,.089,.091),.006,OURO_CLARO,10)
	# Rosácea esmaltada com a agulha da bússola.
	var emblema:=Vector3(0,.166,.074)
	tubo(emblema,emblema+Z*.005,.025,LATAO,12)
	tubo(emblema+Z*.005,emblema+Z*.008,.02,MARINHO,12)
	for l in [-1,1]:
		var p:=emblema+Z*.009
		face([p-X*.008,p+Y*.018*l+X*.006*l,p+X*.008],OURO_CLARO if l>0 else LUZ,Z)
	local(Vector3(.076,.097,.094))
	_rolo(.049)
	volta()
	tubo(Vector3(-.083,.134,.069),Vector3(-.083,.134,.114),.005,LATAO)
	argola(Vector3(-.083,.134,.108),.014,.003,LATAO,10)

func _lanterna(raiz:Node3D):
	torno(O,[0,.064,.013,.082,.035,.082,.054,.066,.071,.067],BORDA,12)
	torno(Y*.052,[0,.074,.012,.081,.019,.08],LATAO,12)
	torno(Y*.054,[0,.059,.025,.054,.04,.027],FERRO,12)
	for i in 6:
		local(O,TAU*i/6.)
		tubo(Vector3(.076,.046,0),Vector3(.071,.192,0),.006,FERRO,6)
		volta()
	torno(Y*.17,[0,.071,.015,.092,.032,.072,.054,.032,.072,.03],FERRO,12)
	torno(Y*.182,[0,.093,.007,.093],LATAO,12)
	torno(Y*.232,[0,.033,.016,.038],LATAO,10)
	argola(Y*.269,.046,.006,LATAO,16)
	juntar(raiz,"Armação")
	torno(Y*.068,[0,.059,.018,.071,.061,.066,.104,.051],"ffae32",12)
	torno(Z*.062+Y*.079,[0,.009,.032,.024,.062,.011,.078,.002],"fff494",7)
	var lume:=juntar(raiz,"Pavio",0.,false)
	var vidro:=StandardMaterial3D.new()
	vidro.vertex_color_use_as_albedo=true
	vidro.emission_enabled=true
	vidro.emission=Color("ff9424")
	lume.material_override=vidro
	raiz.set_script(preload("lantern.gd"))
	raiz.call("acender",true)

func _luneta():
	# Berço com o visor levantado, para ler o tubo de latão de baixo.
	caixa(Vector3(.01,.012,0),Vector3(.30,.024,.115),COURO,.009)
	for i in [-1,1]:
		var h:=.069 if i<0 else .144
		caixa(Vector3(.106*i,h*.5,0),Vector3(.029,h,.089),BORDA,.006)
		caixa(Vector3(.106*i,h,0),Vector3(.036,.024,.105),LATAO,.004)
		tubo(Vector3(.106*i,h-.019,.033),Vector3(.106*i,h-.019,.053),.009,LATAO)
	local(Vector3(-.182,.083,0),Basis(Z,-1.23))
	torno(O,[0,.04,.019,.042,.027,.035,.133,.035,.148,.029,.257,.029,.26,.048,.367,.048,.368,.057,.414,.057],LATAO,16)
	torno(Y*.03,[0,.036,.088,.036],BORDA,16)
	for i in 6: torno(Y*(.04+i*.013),[0,.038,.007,.038],COURO,12)
	for h in [.146,.245,.339,.368,.395]:
		var r:=.032 if h<.26 else (.05 if h<.36 else .06)
		torno(Y*h,[0,r,.009,r],OURO_CLARO,16)
	torno(Y*.414,[0,.047,.004,.046],MARINHO,16)
	torno(Y*.418,[0,.04,.003,.04],"297798",16)
	bola(Vector3(.017,.42,.012),Vector3(.01,.002,.006),LUZ)
	volta()

func _merenda():
	torno(O,[0,.112,.02,.128,.142,.169,.154,.172],COURO,16)
	for i in 7:
		var r:=.124+.0064*i
		torno(Y*(.014+.019*i),[0,r,.01,r+.008,.016,r+.007],CORDAO if i%2==0 else LONA,18)
	for i in 18:
		var a:=i*TAU/18.
		var dir:=Vector3(sin(a),0,cos(a))
		tubo(dir*.123+Y*.014,dir*.172+Y*.158,.005,MEL,6)
	var caminho:=[]
	for i in 21:
		var a:=i*PI/20
		caminho.append(Vector3(.17*cos(a),.134+.189*sin(a),.014))
	fio(caminho,.011,COURO,7)
	local(Vector3(-.084,.2,-.038),Basis(Z,.45))
	bola(O,Vector3(.055,.127,.053),"df8134",12)
	for i in 3:
		var q:=Vector3(0,i*.04,.047-i*i*.002)
		tubo(q+Vector3(-.028,-.012,0),q+Vector3(.027,.011,0),.007,"fff0a5",7)
	volta()
	local(Vector3(.053,.21,-.064),Basis(Z,-.32))
	bola(O,Vector3(.063,.078,.035),"297798",12)
	torno(Y*.054,[0,.033,.035,.017,.05,.02],LATAO,10)
	torno(Y*.102,[0,.013,.016,.013],MEL)
	volta()
	caixa(Vector3(-.044,.17,.078),Vector3(.118,.074,.069),"ffb923",.011)
	for p in [Vector3(-.061,.188,.113),Vector3(-.008,.169,.113)]:
		bola(p,Vector3(.01,.01,.004),MEL)
	var fruta:=Vector3(.073,.19,.076)
	bola(fruta,Vector3(.052,.054,.051),"d83922",12)
	tubo(fruta+Y*.043,fruta+Y*.067+X*.008,.004,ESC)
	bola(fruta+Y*.054+X*.023,Vector3(.023,.009,.012),"74ad36")


# Raios em mm ao redor da testa e da nuca, medidos nas mechas do modelo aprovado.
const RAIO := [139,139,135,130,129,131,136,138,140,142,143,143,142,141,144,148,153,154,153,151,149,146,144,144,145,148,148,146,143,143,148,158,166,166,160,151,146,142,139,138,139,141,141,140,139,139,139,139]
# Suporte do tecido tensionado em torno das mechas, medido no GLB em mm.
const TESTA := [
	135.2, 135.3, 134.4, 133.0, 131.8, 130.6, 129.7, 128.8, 128.2, 127.6, 127.2, 126.8,
	126.7, 126.5, 126.7, 126.8, 127.2, 127.6, 128.2, 128.9, 129.7, 130.4, 130.8, 131.1,
	131.5, 131.9, 132.2, 132.6, 132.9, 133.3, 133.6, 133.9, 134.1, 134.1, 134.1, 134.1,
	134.2, 134.5, 134.8, 135.4, 136.1, 136.9, 137.9, 138.9, 140.1, 141.3, 142.6, 144.0,
	145.6, 147.2, 148.0, 147.7, 147.4, 146.9, 146.4, 145.8, 145.2, 144.4, 143.4, 142.5,
	141.6, 141.0, 140.4, 139.9, 139.5, 139.3, 139.2, 139.2, 139.4, 139.6, 140.0, 140.6,
	141.2, 142.0, 142.8, 143.2, 143.2, 142.9, 142.3, 141.9, 141.6, 141.4, 141.4, 141.6,
	141.9, 142.3, 143.0, 143.7, 144.7, 145.8, 147.1, 148.5, 150.1, 151.9, 153.8, 155.9,
	158.2, 160.4, 159.9, 156.4, 153.1, 150.1, 147.3, 144.8, 142.4, 140.3, 138.5, 136.8,
	135.3, 134.1, 133.0, 132.1, 131.4, 130.7, 130.4, 130.2, 130.0, 130.2, 130.5, 130.9,
	131.5, 132.3, 133.2, 134.3, 134.8, 134.8, 134.8, 134.8, 134.7, 134.6, 134.4, 134.3,
	134.1, 133.9, 133.7, 133.6, 133.4, 133.4, 133.5, 133.6, 133.8, 134.1, 134.4, 134.8,
]
func _bandana(raiz:Node3D,vestida:bool):
	var a:=[]
	var dentro:Array=[]
	var contorno := TESTA if vestida else RAIO
	for nivel in [[-.017,.0,BORDA],[-.016,.005,MARINHO],[-.013,.007,LUZ],[-.01,.006,AZUL],[.003,.009,AZUL],[.012,.006,"18559b"],[.016,.005,AZUL],[.017,.0,MARINHO]]:
		var b:=[]
		for i in contorno.size():
			var ang:=TAU*i/contorno.size()
			var raio:float=contorno[i]*.001+nivel[1]*(.52 if vestida else 1.)
			if vestida and nivel[1]==0.0:
				# A bainha vira para dentro, sob o cabelo.
				raio=minf(raio, .092 if cos(ang)>.4 else .108)
			var y:float=.144+.013*cos(ang)+sin(ang*3)*.0015 if vestida else .132+.002*cos(2*ang)
			b.append(Vector3(sin(ang)*raio,y+nivel[0]*(1. if vestida else 1.36),-.036+cos(ang)*raio))
		if a.size(): faixa(a,b,nivel[2])
		if a.is_empty(): dentro=b
		a=b
	for i in contorno.size():
		var j:=(i+1)%contorno.size()
		face([dentro[i],dentro[j],a[j],a[i]],MARINHO,Vector3(-a[i].x,0.,-.036-a[i].z))
	bola(NO,Vector3(.034,.024,.021),MARINHO,10)
	caixa(NO-Z*.013,Vector3(.033,.043,.027),AZUL,.009)
	juntar(raiz,"Faixa")
	for lado in [-1,1]:
		var anterior:=[]
		for i in 8:
			var t:=float(i)/7
			var meio:=Vector3(lado*(.013+.059*t),-t*(.107 if lado==1 else .126),-.01-.043*t-.009*sin(t*PI))
			if not vestida:
				meio=Vector3(lado*(.012+t*.079),-.022*smoothstep(0.,.33,t)+.002*sin(6.3*t),-.007-t*(.087 if lado==1 else .110))
			var largura:=Vector3(.016,.006*lado,.004*sin(6.*t))*(1.-t*.21)
			if not vestida: largura=Vector3(.017,.0008,.011*lado)
			var atual:=[meio-largura,meio-largura*.74,meio+largura]
			if i:
				for j in 2:
					dupla([anterior[j],anterior[j+1],atual[j+1],atual[j]],LUZ if j==0 else (AZUL if lado==1 else "195b9d"))
			anterior=atual
		var ponta:=juntar(raiz,"PontaD" if lado==1 else "PontaE")
		ponta.position=NO
