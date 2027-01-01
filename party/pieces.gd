extends "res://world/village/workshop.gd"
## Peças comuns às duas festas. A obra que chama decide a pintura.
const Obra := preload("res://world/village/workshop.gd")
## Eixo do corredor em -Z. O lado do mar fica em -X.
const TELHA := ["9a4525","a8502e","bc5f37","8d4023","ab552e"]
const TABUA := ["ad6c42","a76039","a16039","b97044","a45a30","b1683e"]
const CANELA := "874725"
const PINHO := "cf8746"
const AZULEJO := "17676c"
const BRANCO := "ffe9be"
const TERRA := "974426"
const FOGAO := Vector3(3.16, .91, -5.57)


static func janela_mar(obra: Obra, z:float) -> void:
	obra.local(Vector3(-5.334,0,z),PI*.5)
	obra.arco(Y*2.51,.99,.796,1.87,.28,CAL,true,20)
	obra.arco(Y*2.51+Z*.074,.985,.8,.142,.34,PINHO,false,20)
	obra.arco(Y*2.51+Z*.084,.999,.81,.039,.096,MEL,false,20)
	obra.caixa(Y*.98,Vector3(2.37,.115,.448),PINHO,.024)
	for i in [-1,1]:
		obra.caixa(Vector3(1.05*i,1.754,.0),Vector3(.15,1.552,.36),PINHO,.019)
		obra.local(Vector3(1.515*i,1.799,.136),-.13*i)
		obra.caixa(O,Vector3(.767,1.575,.066),"925323",.021)
		for j in 11:
			obra.local(Vector3(0,.68-j*.136,.063),Basis(X,-.37))
			obra.caixa(O,Vector3(.676,.126,.071),"e9a23c",.009)
			obra.volta()
		for j in [-1,1]:
			obra.caixa(Vector3(j*.354,0,.055),Vector3(.076,1.614,.101),"e3972a",.009)
			obra.caixa(Vector3(0,.772*j,.048),Vector3(.745,.084,.093),"e3972a",.009)
			obra.caixa(Vector3(-i*.331,.54*j,.111),Vector3(.224,.059,.046),FERRO,.006)
		obra.volta()
	obra.volta()


static func trelica(obra: Obra, z:float) -> void:
	obra.caixa(Vector3(0,4.04,z),Vector3(10.72,.29,.238),P,.024)
	obra.caixa(Vector3(0,5.15,z),Vector3(.19,2.18,.198),ESC,.01)
	for i in [-1,1]:
		obra.caixa(Vector3(5.224*i,2.,z),Vector3(.266,4.1,.268),P,.021)
		obra.viga(Vector3(5.14*i,2.94,z),Vector3(4.29*i,3.99,z),.18,CANELA,.186,.018)
		obra.viga(Vector3(2.02*i,4.14,z),Vector3(.02*i,5.92,z),.18,P,.18,.016)
		obra.viga(Vector3(5.4*i,4.04,z),Vector3(0,6.12,z),.24,P,.217,.022)
		for h in [3.14,3.93]:
			obra.tubo(Vector3(5.22*i,h,z-.17),Vector3(5.22*i,h,z+.17),.042,FERRO,8)


static func telhado_interno(obra: Obra) -> void:
	for i in [-1,1]:
		for j in 10:
			var x:float=(j+.5)*.546
			obra.local(Vector3(i*x,6.38-.388*x,0),Basis(Z,-i*.37))
			obra.caixa(O,Vector3(.59,.066,13.91),ESC)
			for k in 38:
				var a:=Vector3(-.29,-.042,k*.366-6.78)
				var cor_t:=obra.sorte(TELHA)
				for m in 4:
					var p:=a+Vector3(0,-.085*sin(m*PI/4),cos(m*PI/4)*.183)
					var q:=a+Vector3(0,-.085*sin((m+1)*PI/4),cos((m+1)*PI/4)*.183)
					obra.face([p,q,q+X*.59,p+X*.59],cor_t,-Y)
			obra.caixa(Y*-.148,Vector3(.055,.078,13.836),CANELA)
			obra.volta()
		for k in 16:
			var z:float=-6.56+k*.875
			obra.viga(Vector3(0,6.18,z),Vector3(i*5.42,4.082,z),.115,CANELA,.116,.01)
	obra.caixa(Y*6.1,Vector3(.241,.183,13.94),ESC)


static func pote(obra: Obra, p:Vector3,s:float,c:Variant) -> void:
	obra.local(p,Basis.from_scale(Vector3.ONE*s))
	obra.torno(O,[0,.09,.028,.115,.18,.161,.236,.13,.253,.107,.267,.131,.279,.124],c,14)
	obra.tubo(Y*.28,Y*.281,.102,ESC,14)
	obra.volta()


static func garrafa(obra: Obra, p:Vector3,t:float) -> void:
	obra.local(p,Basis.from_scale(Vector3.ONE*t))
	obra.torno(O,[0,.089,.017,.1,.254,.097,.325,.043,.402,.035,.416,.046,.446,.044],obra.sorte(["317369","654131","925532","448771"]),10)
	obra.tubo(Y*.446,Y*.48,.032,PINHO)
	obra.tubo(Y*.082,Y*.204,.1,CAL,10)
	obra.volta()


static func balcao(obra: Obra, sala) -> void:
	var b:=Vector3(-1.72,0,-4.36)
	obra.caixa(b+Y*.49,Vector3(5.81,.98,.826),ESC,.03)
	for i in 24: obra.caixa(b+Vector3((i-11.5)*.237,.49,.42),Vector3(.232,.886,.042),obra.variar(P,obra.rng.randf_range(.81,1.31)),.009)
	obra.caixa(b+Y*.986,Vector3(6.08,.124,1.08),PINHO,.036)
	for h in [.086,.889]: obra.caixa(b+Vector3(0,h,.452),Vector3(5.81,.085,.062),MEL,.009)
	for i in 5: obra.caixa(b+Vector3((i-2)*1.341,.49,.463),Vector3(.096,.87,.084),CANELA,.012)
	sala.bloco(b+Y*.531,Vector3(6.06,1.06,1.058))
	for i in 5:
		var q:=b+Vector3((i-2)*1.175,0,.96)
		obra.banqueta(q,.693)
		sala.sombra(sala,q,.702,.65)
		assento_redondo(obra,sala,q,.693)
	obra.local(Vector3(-1.77,0,-6.398))
	obra.caixa(Y*1.62,Vector3(5.036,3.25,.176),ESC)
	for h in [.157,.904,1.607,2.313,3.017,3.208]:
		obra.caixa(Vector3(-1.248,h,.131),Vector3(2.58,.091,.54),MEL,.014)
		if h<3.:
			for i in 6:
				var p:=Vector3(-2.324+i*.425,h+.048,.176)
				if (i+int(h*10))%3==0: pote(obra,p,1.32,obra.sorte([TERRA,CAL2,AZULEJO]))
				elif i%3==0:
					for k in 4: obra.torno(p+k*Y*.055,[0,.136,.066,.176],BRANCO,12)
				else: garrafa(obra,p,obra.rng.randf_range(.84,1.24))
	for x in [-2.54,.0,2.54]: obra.caixa(Vector3(x,1.58,.135),Vector3(.132,3.15,.571),P,.016)
	for y in [.319,1.504,2.703]: obra.caixa(Vector3(1.26,y,.18),Vector3(2.39,.14,.654),MEL,.014)
	for x in [.642,1.869]:
		for h in [.91,2.103]:
			obra.local(Vector3(x,h,.046),Basis(X,PI*.5))
			obra.barril(O,1.326)
			obra.tubo(Y*1.29,Y*1.322,.354,CANELA,16)
			for j in 3: obra.caixa(Vector3(-.16+j*.156,1.33,0),Vector3(.017,.018,.63),P)
			obra.tubo(Vector3(0,1.31,.17),Vector3(0,1.442,.17),.054,OURO,8)
			obra.tubo(Vector3(0,1.441,.14),Vector3(0,1.441,.251),.035,OURO)
			obra.volta()
	obra.caixa(Y*3.277,Vector3(5.423,.176,.816),CANELA,.022)
	for j in 4: obra.vaso(Vector3(-2+j*.784,3.368,.16),.86,obra.sorte([TERRA,CAL2]))
	obra.cesto(Vector3(1.64,3.368,.213),.331,.289)
	obra.volta()
	sala.bloco(Vector3(-1.76,1.65,-6.17),Vector3(5.25,3.3,1.32))
	for x in [.642,1.869]:
		for h in [.91,2.103]:
			sala.bloco(Vector3(x-1.77,h,-5.265),Vector3(.98,.98,.50))
			sala.bloco(Vector3(x-1.77,h-.19,-4.962),Vector3(.108,.20,.108))
	for i in 2:
		var p:=Vector3(-4.21+i*.382,1.05,-4.43)
		if i==0: garrafa(obra,p,.94)
		else: pote(obra,p,.87,AZULEJO)
	for i in 2:
		obra.barril(Vector3(4.754,0,-4.17+i*.87),1.0-i*.117)
	sala.bloco(Vector3(4.754,.49,-3.78),Vector3(.83,.98,1.7))


static func cozinha(obra: Obra, sala) -> void:
	obra.local(FOGAO-Y*.91)
	obra.caixa(Vector3(0,.39,-.45),Vector3(3.59,.77,1.6),"803f2b",.025)
	obra.caixa(Vector3(.0,1.528,-.92),Vector3(3.64,1.453,.066),"723829")
	for i in 11:
		for j in 7:
			var frente:bool=j<3
			if frente and abs(i-5)<2: continue
			obra.caixa(Vector3((i-5)*.32+(j%2)*.061,.132+j*.254,.371 if frente else -.831),Vector3(.311,.244,.056),obra.sorte(["bd6340","a44f35","cf7149","a75637"]),.012)
	obra.caixa(Vector3(0,.832,-.387),Vector3(3.7,.145,1.693),FERRO,.029)
	obra.caixa(Vector3(0,.355,.392),Vector3(1.26,.656,.049),"391b22")
	obra.arco(Vector3(0,.286,.52),.584,.341,.118,.128,TERRA)
	for i in 4:
		obra.local(Vector3((i-1.5)*.261,.119+.056*sin(i),.663),Basis(Y,.21*cos(i)))
		obra.tubo(-Z*.279,Z*.047,.086,ESC,7)
		obra.tubo(Z*.046,Z*.06,.077,PINHO,7)
		obra.tubo(Z*.06,Z*.063,.046,P,7)
		obra.volta()
	obra.caixa(Vector3(0,2.46,-.726),Vector3(3.58,1.57,.14),TERRA)
	for j in 6:
		for i in 10: obra.caixa(Vector3((i-4.5)*.351+.049*(j%2),1.812+j*.255,-.627),Vector3(.342,.249,.086),obra.sorte(["ae543a","b75c3c","ce714b"]),.012)
	var a:=obra.anel(1.78,.759,2.61,.093)
	var b:=obra.anel(.58,.47,4.065,.031)
	obra.local(Vector3(0,0,-.488))
	obra.faixa(a,b,CAL)
	obra.volta()
	obra.caixa(Vector3(0,2.576,-.429),Vector3(3.814,.198,1.755),CANELA,.026)
	obra.caixa(Vector3(0,2.412,-.343),Vector3(3.615,.127,1.504),MEL,.015)
	for i in [-1,1]:
		pote(obra,Vector3(1.414*i,.906,-.425),1.92,TERRA)
		obra.torno(Vector3(1.414*i,1.436,-.425),[0,.268,.081,.121,.092,.057,.147,.045],CANELA)
		pote(obra,Vector3(1.16*i,2.687,-.03),1.45,TERRA)
	obra.tubo(Vector3(-1.37,2.23,-.52),Vector3(1.37,2.23,-.52),.035,FERRO)
	for i in 6:
		var p:=Vector3(-1.1+i*.448,2.23,-.498)
		obra.tubo(p,p-Y*.423,.021,FERRO)
		if i%2: obra.tubo(p-Y*.501,p-Y*.501+Z*.091,.156,FERRO,12,.17)
		else: obra.bola(p-Y*.44,Vector3(.064,.12,.038),MEL)
	for i in [-1,1]:
		var alho:=Vector3(1.605*i,2.319,-.419)
		obra.tubo(alho,alho-Y*.69,.013,MEL,6)
		for j in 10:
			var p:=alho+Vector3(.055*cos(j*2.4),-.196-j*.052,.045*sin(j*2.4))
			obra.tubo(p,p+Y*.128,.016,OURO,5,.008)
			obra.bola(p,Vector3(.052,.073,.052),obra.sorte([PANO,CAL2,BRANCO]),8)
	obra.volta()
	sala.bloco(FOGAO+Vector3(0,-.454,-.21),Vector3(3.68,.928,1.78))
	sala.bloco(FOGAO+Vector3(0,-.78,.7),Vector3(.98,.26,.09))
	obra.juntar(sala,"Fogao")
	for i in 7:
		var q:=FOGAO+Vector3((i-3)*.128,-.69,.548)
		var h:=.16+.256*absf(sin(i*1.658))
		obra.torno(q,[0,.065,.09,.099,h*.64,.049,h,.002], "ff6725",7)
		obra.torno(q+Z*.066,[0,.028,h*.32,.063,h*.74,.003],"ffcc3e",7)
	sala.fogo=obra.juntar(sala,"Brasa",0.,false)
	sala.fogo.material_override=sala.emissao
	sala.lume(FOGAO+Vector3(0,-.42,.84),Color("ff903e"),2.37,2.59)


static func assento_redondo(obra: Obra, grupo:Node3D,p:Vector3,h:float) -> void:
	var corpo:=StaticBody3D.new()
	var forma:=CollisionShape3D.new()
	var cilindro:=CylinderShape3D.new()
	cilindro.height=h
	cilindro.radius=.267
	forma.shape=cilindro
	corpo.add_child(forma)
	corpo.position=p+Y*(h*.5)
	grupo.add_child(corpo)


static func mesas(obra: Obra, sala) -> void:
	for i in [-1,1]:
		for j in [-1,1]:
			var p:=Vector3(3.44*i,0,.52+2.1*j)
			obra.mesa(p,2.37,1.034,.815)
			sala.bloco(p+Y*.406,Vector3(2.39,.818,1.063),sala.dia)
			for lado in [-1,1]:
				var banco:Vector3=p+Z*.856*lado
				obra.caixa(banco+Y*.404,Vector3(1.945,.099,.445),PINHO,.016)
				for k in [-1,1]:
					obra.caixa(banco+Vector3(k*.748,.182,0),Vector3(.167,.37,.352),P,.018)
				sala.bloco(banco+Y*.24,Vector3(1.94,.48,.447),sala.dia)
			var assento:Vector3=p-X*i*1.56
			obra.banqueta(assento,.467)
			sala.sombra(sala.dia,assento,.694,.665)
			assento_redondo(obra,sala.dia,assento,.467)
			pote(obra,p+Vector3(.81*i,.815,.117),.72,AZULEJO)
	obra.juntar(sala.dia,"Conjuntos")


static func exterior(obra: Obra, sala) -> void:
	for z in [-6.,-3.,0.,3.]:
		var p:=Vector3(-14.,-1.53,z-4.28)
		obra.tubo(p-Y*2.,p+Y*.54,.131,P,8)
		obra.corda(p+Y*.39,.138,3)
	for i in 32: obra.caixa(Vector3(-14,-1.62,-10.475+.299*i),Vector3(1.68,.168,.298),MEL,.017)
	for i in 9:
		var p:=Vector3(-48.-sin(i)*10.,-3.63,-41.+i*8.)
		obra.bola(p,Vector3(9.,2.29+1.06*cos(i*2.),9.),"6b9b9c",10)
		obra.bola(p+Y*1.13,Vector3(8.81,2.24+1.07*cos(i*2.),9.),"669051",10)
	obra.juntar(sala,"Ancoradouro",0.,false)
	var barco:=preload("res://world/village/grandpa_boat.tscn").instantiate()
	barco.simples=true
	barco.position=Vector3(-20,-2.3,-10.3)
	barco.rotation.y=1.27
	barco.scale=Vector3.ONE*.99
	sala.add_child(barco)
	var palmas:Array[Transform3D]=[]
	for p in [Vector3(-9.61,-1.42,3.63),Vector3(-9.36,-1.48,-4.12),Vector3(-10.12,-1.42,-2.36)]:
		palmas.append(Transform3D(Basis(Y,1.3).scaled(Vector3.ONE*.796),p))
		obra.bola(p-Y*.901,Vector3(2.42,1.19,3.91),"e7ad59",12)
	obra.juntar(sala,"Areia",0.,false)
	var praia:=preload("res://world/beach.gd").new()
	obra.lote(sala,"Palmas",praia._palmeira(),palmas,45.,false)
	praia.free()
