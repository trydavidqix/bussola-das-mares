extends "res://combat/ship/deck.gd"
const BASE = "res://world/painted/ship/"
const ESCRIVANINHA = Vector3(0,.0064,1.05)
var relogio := Node3D.new()
var tampa := Node3D.new()
var ponteiro: MeshInstance3D
var lampadas: Array[OmniLight3D] = []
var matizes := {}
var salas := {}
var contornos := {}

# A dupla anda no plano local de cada sala, sem corpo de fisica.
func _obstaculo(obj: Node3D):
	var partes := [obj] if obj is MeshInstance3D else obj.find_children("*","MeshInstance3D",true,false)
	var pontos := PackedVector2Array()
	for parte in partes:
		var t := piso.global_transform.affine_inverse() * (parte as Node3D).global_transform
		for v in parte.mesh.get_faces():
			var p: Vector3 = t*v
			pontos.append(Vector2(p.x,p.z))
	var casco := Geometry2D.convex_hull(pontos)
	if casco.size()<4: return
	casco.resize(casco.size()-1)
	if not contornos.has(piso.name): contornos[piso.name]=[]
	contornos[piso.name].append_array(Geometry2D.offset_polygon(casco,.2))

func livre(id: String, x: float, z: float) -> bool:
	for poligono in contornos.get(id,[]):
		if Geometry2D.is_point_in_polygon(Vector2(x,z),poligono): return false
	return true
var sol: MeshInstance3D

func preparar(raiz):
	rng.seed = 2707
	torto = 0.
	for id in ["mesa","cabine","corredor","tesouro"]:
		piso = Node3D.new()
		piso.name = id
		raiz.add_child(piso)
		salas[id] = piso
		piso.hide()
		_sala(id)
		match id:
			"mesa": _refeitorio()
			"cabine": _cabine()
			"tesouro": _tesouro()

func _sala(id):
	var l := 2. if id=="corredor" else 3.8
	camada=13
	for i in 36:
		var z := -6.+i*.25
		face([Vector3(-l,0,z),Vector3(-l,0,z+.25),Vector3(l,0,z+.25),Vector3(l,0,z)],sorte(TABUAS),Y)
		for k in 4: bordas[bordas.size()-4+k]=Vector2(0. if k<2 else 1.,1. if k in [1,2] else 0.)
	juntar(piso,"Pinho").material_override=pintar(preload("res://combat/ship/planks.gdshader"))
	camada=-1
	for lado in [-1,1]:
		local(X*l*lado,PI*.5)
		_parede(-3.,6.,0.,4.8)
		volta()
		for z in [-3.,-.4,2.77]:
			caixa(Vector3((l-.12)*lado,2.,z),Vector3(.24,4.,.23),ESC,.018)
			viga(Vector3((l-.12)*lado,2.35,z),Vector3((l-.82)*lado,3.3,z),.18,VERDE)
	_parede(-l,l,3.,4.8)
	for y in [.16,2.74,2.9]:
		caixa(Vector3(0,y,2.89),Vector3(l*2,.115,.13),VERDE,.015)
		caixa(Vector3(0,y+.061,2.82),Vector3(l*2,.025,.02),OURO)
	for x in [-1.25,1.25]:
		caixa(Vector3(x,1.45,2.88),Vector3(.16,2.88,.18),ESC,.015)
		var luz := Vector3(x,1.88,2.56)
		_luz(luz,3.6,.68 if id!="corredor" else .18)
		var lamp = preload("res://combat/ship/lampiao-navio.scn").instantiate()
		piso.add_child(lamp)
		lamp.position=luz-Y*.27
		viga(luz+Y*.47,luz+Y*.47+Z*.31,.052,FERRO)
		tubo(luz+Y*.24,luz+Y*.47,.019,FERRO)
	juntar(piso,"Cavername")
	var x := 0. if id=="corredor" else -2.37
	var centro := Vector3(x,1.61,2.78)
	argola(centro,.679,.092,OURO)
	argola(centro-Z*.04,.601,.04,VERDE)
	for i in 12:
		var a := i*TAU/12
		bola(centro+Vector3(.68*cos(a),.68*sin(a),-.09),Vector3.ONE*.027,FERRO,8)
	juntar(piso,"Vigia")
	var vidro := MeshInstance3D.new()
	vidro.mesh = CylinderMesh.new()
	vidro.mesh.top_radius=.61
	vidro.mesh.bottom_radius=.61
	vidro.mesh.height=.018
	vidro.rotation.x=PI/2
	vidro.position=centro
	var tinta := ShaderMaterial.new()
	tinta.shader=preload("watch.gdshader")
	tinta.set_shader_parameter("ruido",preload("res://world/painted/uNoiseTex.res"))
	vidro.material_override=tinta
	piso.add_child(vidro)
	if id=="corredor":
		_parede(-2.,2.,-5.8,4.8)
		juntar(piso,"Fundo")
		_porta("volta",Vector3(0,0,-5.61),PI)
		sol=vidro
		_porta("ouro",Vector3(-1.89,0,.28),PI/2)
	else:
		_porta("passagem",Vector3(2.29,0,2.81),0.)
		_luz(Vector3(-2.,1.5,1.9),4.4,1.1,"ffad74")

func _refeitorio():
	var p := Vector3(0,0,.57)
	_modelo("mesa",p,PI/2)
	_toalha(p)
	for a in [[-.03,-1.16,.06],[.10,1.12,3.03],[.74,-.16,-1.46],[-.75,.47,1.89]]:
		_modelo("cadeira",p+Vector3(a[0],0,a[1]),a[2])
	var alto := p+Y*.726
	_porcelana(alto-X*.01)
	_modelo("travessa",alto-X*.01+Y*.006,-.36)
	_modelo("candelabro",alto+Vector3(.19,0,-.48),.1)
	_luz(alto+Y*.56,3.95,1.07)
	for a in [[-.22,-.285],[.044,.305],[.288,.085]]:
		_modelo("chalice",alto+Vector3(a[0],0,a[1]))
	for a in [[-.1,-.53],[.184,.51],[-.183,.447]]:
		var q = alto+Vector3(a[0],0,a[1])
		torno(q,[0.,.09,.016,.126,.021,.12,.012,.097], "f9e3be",32)
		for i in 3:
			bola(q+Vector3(.045*cos(i*2.),.044,.045*sin(i*2.)),Vector3(.045,.033,.039),["c34923","ec9c34","96af45"][i],10)
	juntar(piso,"Jantar")
	_modelo("barril-navio",Vector3(-2.87,0,1.64),.8)
	vaso(Vector3(3.21,0,.31),.82,"38777d")
	_obstaculo(juntar(piso,"Louca"))

func _cabine():
	_modelo("mesa-capitao",ESCRIVANINHA)
	_modelo("cadeira-capitao",Vector3(-.1,.006,1.83),PI-.24)
	_modelo("globo",ESCRIVANINHA+Vector3(.52,.73373,.14),.75)
	_modelo("candelabro",ESCRIVANINHA+Vector3(-.58,.73303,.2),-.4)
	_luz(ESCRIVANINHA+Vector3(-.53,1.34,.04),4.1,.84)
	_tapete_da_cabine()
	_carta()
	_arquivo()
	_relogio()

func _tesouro():
	_modelo("bau-aberto",Vector3(0,0,.65),PI)
	_modelo("bau-fechado",Vector3(-1.83,0,1.91),2.71)
	_modelo("monte-ouro",Vector3(-.93,0,.44),.31)
	_modelo("monte-ouro",Vector3(1.,0,1.08),-.76,true,.73)
	_luz(Vector3(0,1.,.52),3.7,1.38,"ffbd5c")
	for i in 65:
		var a := i*2.4
		var r := .5+.48*sin(i*37.)
		var q := Vector3(r*cos(a)-.45,.006,r*sin(a)+.38)
		tubo(q,q+Y*.008,.038,OURO,10)
	juntar(piso,"Dobrões")

func _modelo(nome: String, p: Vector3, giro := 0., contato := true, escala := 1., pai: Node3D = null) -> Node3D:
	var path := BASE+nome+".scn"
	if nome in ["mesa","cadeira","cama"]: path="res://world/village/furniture/"+nome+".glb"
	var obj := (load(path) as PackedScene).instantiate() as Node3D
	obj.name=nome.capitalize()
	obj.transform=Transform3D(Basis(Y,giro).scaled(Vector3.ONE*escala),p)
	var destino := pai if pai else piso
	destino.add_child(obj,true)
	for m: MeshInstance3D in obj.find_children("*","MeshInstance3D",true,false):
		if nome in ["leme","sino","cadeira-capitao","barril-navio","bau-fechado","ancora","canhao","globo","travessa"]:
			if not matizes.has(nome):
				var tinta := m.get_active_material(0).duplicate() as StandardMaterial3D
				tinta.albedo_color=Color("85838a") if nome=="ancora" else Color("b19786")
				if nome=="canhao": tinta.albedo_color=Color("947e6a")
				if nome=="globo": tinta.albedo_color=Color("c4bcb2")
				if nome=="travessa": tinta.albedo_color=Color("e1d7cb")
				tinta.roughness=1.
				matizes[nome]=tinta
			m.material_override=matizes[nome]
	if nome in ["barril-navio","bau-fechado"]: _obstaculo(obj)
	return obj

func _luz(p: Vector3, alcance: float, energia: float, cor_luz := "ffb35f") -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position=p
	l.omni_range=alcance
	l.light_energy=energia
	l.light_color=Color(cor_luz)
	l.omni_attenuation=1.1
	lampadas.append(l)
	piso.add_child(l)
	return l

func _toalha(p: Vector3) -> void:
	# O pano cai abaixo da travessa. A bainha ondulada acompanha as dobras.
	camada=6
	local(p)
	var cantos := [Vector3(-.368,.726,-.733),Vector3(.368,.726,-.733),Vector3(.368,.726,.733),Vector3(-.368,.726,.733)]
	face(cantos,"256066",Y)
	var faixas := [0.,.77,.8,.86,.93,.97,1.]
	var cores_pano := ["256066","e7c980","256066","e7c980","256066","dba759"]
	for j in 4:
		var anterior: Array[Vector3]=[]
		var n := 96 if j%2==0 else 192
		for i in range(n+1):
			var t := float(i)/n
			var a: Vector3=cantos[j].lerp(cantos[(j+1)%4],t)
			var vinco := sin(PI*t)*sin(PI*t*n*.1475+j)
			var caida := .359+.011*vinco+.032*cos(t*TAU)
			var fila: Array[Vector3]=[]
			for k: float in faixas:
				var abrir := Vector3(a.x,0,a.z*.5)*(.111+.045*vinco)
				fila.append(a+k*(abrir-Y*caida))
			if i>0:
				for f in cores_pano.size():
					dupla([anterior[f],fila[f],fila[f+1],anterior[f+1]],cores_pano[f])
			anterior=fila
	volta()
	camada=-1
	juntar(piso,"Toalha")

func _porcelana(p: Vector3) -> void:
	local(p,-.36)
	camada=0
	var perfil := [Vector2(0,0),Vector2(.86,0),Vector2(1.,.012),Vector2(1.,.016),Vector2(.98,.017),Vector2(.965,.014),Vector2(.953,.006),Vector2(0,.006)]
	var tons := ["8e8170","b3a68e","385766","ca9444","214855","e4d7b8","cebea0"]
	for i in 80:
		var a := Vector3(.272*cos(TAU*i/80.),0,.19*sin(TAU*i/80.))
		var b := Vector3(.272*cos(TAU*(i+1)/80.),0,.19*sin(TAU*(i+1)/80.))
		for k in tons.size():
			var u: Vector2=perfil[k]
			var v2: Vector2=perfil[k+1]
			var pontos := [a*u.x+Y*u.y,b*u.x+Y*u.y,b*v2.x+Y*v2.y,a*v2.x+Y*v2.y]
			if u.x==0.: pontos.remove_at(0)
			if v2.x==0.: pontos.pop_back()
			face(pontos,tons[k],a*(v2.y-u.y)+Y*(u.x-v2.x))
	volta()
	camada=-1
	juntar(piso,"Porcelana")
	


func _carta() -> void:
	var centro := ESCRIVANINHA+Vector3(-.20,.7431,-.086)
	local(centro,-.07)
	camada=0
	caixa(-Y*.001,Vector3(.66,.004,.42),"d6ab72",.001)
	# Espiral para dentro com a mesma espessura na boca e no miolo.
	for lado: float in [-1.,1.]:
		var anterior := Vector3.ZERO
		var interno := Vector3.ZERO
		for i in 145:
			var u := TAU*i/64.
			var raio := .022-.007*u/TAU
			var radial := Vector3(lado*sin(u),-cos(u),0)
			var a := Vector3(.33*lado,.019,0)+radial*raio
			var b := a-radial*.004
			var d := Z*.21
			if i:
				face([anterior-d,a-d,a+d,anterior+d],"d6ab72",radial)
				face([interno-d,b-d,b+d,interno+d],"b68650",-radial)
				for ponta: float in [-1.,1.]:
					var dz: Vector3=d*ponta
					face([anterior+dz,a+dz,b+dz,interno+dz],"a57341",dz)
			anterior=a
			interno=b
		face([anterior-Z*.21,interno-Z*.21,interno+Z*.21,anterior+Z*.21],"8a562f",X*lado)
	volta()
	camada=-1
	var papel := juntar(piso,"Carta")
	var plano := PlaneMesh.new()
	plano.size=Vector2(.66,.42)
	var tinta := StandardMaterial3D.new()
	tinta.albedo_texture=preload("res://world/painted/ship/carta.res")
	tinta.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	plano.material=tinta
	var desenho := MeshInstance3D.new()
	desenho.name="RotaDaCarta"
	desenho.mesh=plano
	desenho.position=centro+Y*.00115
	desenho.rotation.y=PI-.07
	papel.add_child(desenho)


func _tapete_da_cabine() -> void:
	local(Vector3(-.13,.006,1.05),-.097)
	camada=6
	var lista := [.0,.28,.33,.768,.813,.889,.91,.962,1.]
	var cor_faixa := ["24455c","cd9a62","285369","cda567","843c33","cc9451","2b546b","1a394f"]
	for j in 80:
		var a := j*TAU/80.
		var b := (j+1)*TAU/80.
		var u := Vector3(1.55*cos(a),0,1.34*sin(a))
		var w := Vector3(1.55*cos(b),0,1.34*sin(b))
		face([O,u*lista[1],w*lista[1]],cor_faixa[0],Y)
		for i in range(1,cor_faixa.size()):
			face([u*lista[i],w*lista[i],w*lista[i+1],u*lista[i+1]],cor_faixa[i],Y)
		if j%2==0:
			face([u*.817+Y*.0004,w*.817+Y*.0004,(u+w)*.443+Y*.0004],"f3c677",Y)
			face([u*.715+Y*.0004,w*.715+Y*.0004,(u+w)*.314+Y*.0004],"c19057",Y)
	volta()
	camada=-1
	juntar(piso,"TapeteDeBordo")

func _arquivo() -> void:
	# Almanaques inclinados, prisioneiros por uma haste de latão.
	local(Vector3(-3.54,0,1.2),PI*.5)
	for s: float in [-1.,1.]:
		caixa(Vector3(.63*s,1.05,0),Vector3(.067,2.1,.33),ESC,.018)
	for j in 4:
		var h := .51+j*.438
		caixa(Y*h,Vector3(1.33,.054,.343),P,.012)
		tubo(Vector3(-.64,h+.164,.167),Vector3(.64,h+.164,.167),.012,OURO)
		var x := -.573
		while x<.5:
			var l := rng.randf_range(.046,.098)
			var altura := rng.randf_range(.239,.37)
			var livro := Vector3(x+l*.5,h+.027+altura*.5,.014)
			caixa(livro,Vector3(l-.004,altura,.248),sorte(["42626a","743535","26585a","b87934","244869","713f47"]),.008)
			caixa(livro+Z*.126+Y*.066,Vector3(l*.8,.023,.004),OURO)
			x+=l
	caixa(Y*.262,Vector3(1.266,.52,.33),P,.024)
	volta()
	juntar(piso,"Almanaques")

func _numero_romano(texto: String) -> void:
	# O norte no alto do mostrador é +Z. Visto de cima, a direita é -X.
	var tamanho := 0.
	for c in texto: tamanho+=.00228 if c=="I" else .00475
	var x := tamanho*.5
	for c in texto:
		var w := .00228 if c=="I" else .00475
		var p := Vector3(x-w*.5,.01182,.03148)
		if c=="I":
			tubo(p-Z*.00357,p+Z*.00357,.00061,BREU_RELOGIO,6)
		else:
			tubo(p+X*.00186+Z*.00357,p-Z*.00357-X*(.00186 if c=="X" else 0.),.00056,BREU_RELOGIO,6)
			tubo(p-X*.00186+Z*.00357,p-Z*.00357+X*(.00186 if c=="X" else 0.),.00056,BREU_RELOGIO,6)
		x-=w


func _cristal() -> void:
	var vidro := StandardMaterial3D.new()
	vidro.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	vidro.albedo_color=Color(.68,.87,.96,.073)
	vidro.roughness=.21
	vidro.metallic_specular=.36
	var lente := SphereMesh.new()
	lente.radius=.039
	lente.height=.0056
	lente.is_hemisphere=true
	lente.radial_segments=48
	lente.rings=8
	lente.material=vidro
	var cristal := MeshInstance3D.new()
	cristal.mesh=lente
	cristal.name="Vidro"
	cristal.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cristal.position=Y*.014
	relogio.add_child(cristal)


func _relogio() -> void:
	relogio.position=ESCRIVANINHA+Vector3(.364,.73988,-.21)
	piso.add_child(relogio)
	torno(O,[-.008,.034,-.005,.041,-.003,.044,-.001,.046,0.,.044,.004,.044,.005,.046,.007,.044,.009,.041],"b67634",96)
	tubo(Y*.009,Y*.011,.04,"ebcb91",48)
	tubo(Y*.0111,Y*.0114,.038,"f5e6bd",48)
	tubo(Y*.0115,Y*.0118,.026,"dfbf80",48)
	tubo(Y*.0119,Y*.0121,.025,"f1e0b5",48)
	tubo(Y*.012,Y*.016,.0031,"764327",16)
	for i in 60:
		if i%5==0: continue
		local(O,TAU*i/60.)
		tubo(Vector3(0,.0117,.035),Vector3(0,.0117,.037),.00044,"704134",5)
		volta()
	# As duas orelhas ficam na caixa e o pino central gira com a tampa.
	for sinal: float in [-1.,1.]:
		var q := Vector3(0,.013,.042)
		tubo(q+X*(.008*sinal),q+X*(.016*sinal),.0058,"9b652e",12)
		tubo(q+X*(.011*sinal),q+X*(.011*sinal)-Y*.011,.0046,OURO,10)
	for i in 12:
		local(O,TAU*i/12)
		if i%3==0:
			_numero_romano(["XII","IX","VI","III"][i/3])
		else:
			tubo(Vector3(0,.01196,.028),Vector3(0,.01196,.035),.00107,ANIL,7,.00076)
		tubo(Vector3(0,.0119,.03677),Vector3(0,.0124,.03677),.00084,BREU_RELOGIO,7)
		volta()
	tubo(Y*.013,Vector3(.016,.013,.012),.002,ANIL)
	juntar(relogio,"Mostrador")
	tubo(Y*.014,Vector3(-.004,.014,-.029),.00135,BREU_RELOGIO)
	ponteiro=juntar(relogio,"Minutos")
	_cristal()
	tampa.position=Z*.042+Y*.014
	relogio.add_child(tampa)
	var tampa_glb := _modelo("relogio-tempo",Vector3(0,.01765,.005),0.,false,1.,tampa)
	tampa_glb.rotation.x=-PI/2
	tampa_glb.scale.z=.46
	tubo(-X*.009,X*.009,.0056,OURO,12)
	caixa(Vector3(0,.0078,-.007),Vector3(.014,.0106,.018),OURO,.002)
	juntar(tampa,"Dobradica")
	_luz(relogio.position+Y*.144,1.,.135)

const BREU_RELOGIO := "633426"

