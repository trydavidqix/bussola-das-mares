extends Node3D
const PIN = "res://world/painted/"
const CASA = PIN+"cliffs/"
const NAVIO = PIN+"ship/"
var cabana = Node3D.new()
var ferraria = Node3D.new()
var menino: Ator
var caju: Ator
var mara = preload("cartographer.gd").new()
var pai: Ator
var amuleto
var brilho
var vela
var janela
var carta
var ceu
var magia
const VISTA = preload("window.gd")

func luz(no,p,c,energia,raio):
	var o = OmniLight3D.new()
	o.position = p
	o.light_color = Color(c)
	o.light_energy = energia
	o.omni_range = raio
	no.add_child(o)
	return o

func ator(no,id,p,alvo,cor):
	var a = Ator.criar(id,cor,.65)
	no.add_child(a)
	a.de_pe(p,alvo)
	return a

func montar():
	add_child(cabana)
	add_child(ferraria)
	var tinta = ShaderMaterial.new()
	tinta.shader = preload("res://world/painted/cliffs/brush.gdshader")
	tinta.set_shader_parameter("pincel",preload("res://world/painted/uDabTex.res"))
	tinta.set_shader_parameter("pigmento",preload("res://world/painted/uNoiseTex.res"))
	var casa = MeshInstance3D.new()
	casa.mesh = load(CASA+"Mara.res")
	casa.material_override = tinta
	cabana.add_child(casa)
	for obj in [["mesa-capitao",0,0,.46,PI],["globo",-1.94,0,1.92,.1],["candelabro",-.782,.755,.32,0.],["bau-fechado",2.93,0,2.47,-.5]]:
		var item = load(NAVIO+obj[0]+".scn").instantiate()
		cabana.add_child(item)
		item.position = Vector3(obj[1],obj[2],obj[3])
		item.rotation.y = obj[4]
		if obj[0]=="mesa-capitao": item.scale.x = 1.24
	for x in [-2.85,2.85]:
		var armario = MeshInstance3D.new()
		armario.mesh = preload("207.res")
		armario.position = Vector3(x,0,-2.62)
		armario.scale = Vector3.ONE*1.25
		cabana.add_child(armario)
	ceu = VISTA.criar(cabana,Vector3(0,1.34,-5.5),Vector2(7.7,5.45),false)
	var moldura = preload("res://world/village/painter.gd").new()
	for x in [-1.77,-.95,.95,1.77]:
		moldura.caixa(Vector3(x,1.56,-3.39),Vector3(.09,3.2,.18),"764134",.014)
	for y in [.08,.72,2.38]:
		moldura.caixa(Vector3(0,y,-3.36),Vector3(3.9,.13,.24),"985632",.024)
	for i in 7:
		moldura.caixa(Vector3(.57*(i-3),.35,-3.44),Vector3(.572,.74,.12),"6a3933",.012)
	for x in [-1.66,1.66]:
		moldura.vaso(Vector3(x,.79,-3.28),.74,"426b95")
	moldura.juntar(cabana,"Janela da cartógrafa")
	carta = preload("chart.gd").criar()
	cabana.add_child(carta)
	vela = luz(cabana,Vector3(-.84,1.39,.51),"ffbd6d",1.25,3.8)
	janela = luz(cabana,Vector3(.6,2.,-2.24),"85bafa",2.,5.)
	luz(cabana,Vector3(.92,1.58,1.45),"ffe5bb",.68,3.1)
	menino = ator(cabana,"menino",Vector3(-.32,0,-.17),Vector3(.02,.8,.55),Color(.87,.55,.4))
	caju = ator(cabana,"mico",Vector3(.61,.765,.36),Vector3(-.32,1.,-.16),Color(.42,.28,.27))
	mara.position = Vector3(.19,0,-.54)
	mara.rotation.y = -.14
	cabana.add_child(mara)
	amuleto = preload("res://world/painted/dreams/pieces/catacumba/amuleto.scn").instantiate()
	cabana.add_child(amuleto)
	amuleto.rotation.x = -PI*.48
	amuleto.position = Vector3(-.44,.793,.57)
	brilho = luz(cabana,Vector3(-.44,1.02,.47),"5441ff",0.,1.12)
	magia = VISTA.faiscas(cabana,48,Vector3(-.44,.83,.47),Vector3(.076,.03,.076),.015,"6ca1ff")
	var ferr = preload("res://world/village/forge.gd").new()
	ferr.local(Vector3.ZERO)
	ferr.fornalha(ferraria)
	_chamas()
	ferr.volta()
	ferr.ferramentas(false)
	var bigorna = MeshInstance3D.new()
	bigorna.mesh = preload("209.res")
	bigorna.scale = Vector3(1.36,1.14,.988)/bigorna.mesh.get_aabb().size
	bigorna.position = Vector3(-1.852,.57,-.863) - bigorna.mesh.get_aabb().get_center()*bigorna.scale
	var ferro = bigorna.mesh.surface_get_material(0).duplicate()
	ferro.albedo_color = Color("ac9f9e")
	bigorna.material_override = ferro
	ferraria.add_child(bigorna)
	ferr.caixa(Vector3(-2,2,-3.69),Vector3(10,6,.45),"84462f")
	ferr.caixa(Vector3(-2,-.12,-1),Vector3(10,.24,7),"795040")
	for x in [-4.3,-1.5,.9]:
		ferr.caixa(Vector3(x,1.6,-3.36),Vector3(.31,3.5,.31),"572d26",.04)
	ferr.juntar(ferraria,"Oficio")
	pai = ator(ferraria,"pai",Vector3(-1.43,0,-1.56),Vector3(-1.9,1,1.5),Color(.8,.5,.34))
	luz(ferraria,Vector3(-1.22,2.09,-.42),"ffd18c",1.12,3.7)
	luz(ferraria,Vector3(-2.1,1.86,-1.81),"ff9839",1.68,2.8)

	pai.corpo.preparar_entrada()

# Só na lembrança em primeiro plano. Conservar as brasas, a luz e o balanço da fornalha.
func _chamas():
	var fogo = ferraria.find_child("Chamas",true,false) as MeshInstance3D
	fogo.mesh = null
	fogo.material_override = null
	var lanterna := Lanterna.new()
	var malha := lanterna._criar_malha_chama(.66,1.)
	lanterna.free()
	for i in 15:
		var chama := MeshInstance3D.new()
		chama.mesh = malha
		chama.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var tinta := ShaderMaterial.new()
		tinta.shader = preload("res://sailing/flame.gdshader")
		tinta.set_shader_parameter("semente",i*1.73)
		tinta.set_shader_parameter("intensidade",.65+.13*cos(i*3.1))
		tinta.set_shader_parameter("inclinacao_x",sin(i*1.3))
		chama.material_override = tinta
		var h := .62 + .22*sin(i*2.7) - .19*absf(i-7.)/7.
		chama.scale.y = h
		chama.rotation.y = .52*sin(i*2.1+.4)
		chama.position = Vector3((i-7)*.106,h*.35-.03,.11+.14*cos(i*2.5))
		fogo.add_child(chama)

func preparar(dia):
	ceu.set_shader_parameter("dia",dia)
	magia.hide()
	mara.visible = dia
	janela.light_color = Color("fff1cb" if dia else "75abff")
	janela.light_energy = 3.8 if dia else 1.5
	vela.light_energy = .2 if dia else 1.2
	brilho.light_energy = 0.
	menino.dormir(false)
	caju.dormir(dia)
	menino.posar({&"coluna":Vector3(0,1,.13), &"bracoD":Vector3(-.11,-.84,.46), &"antebracoD":Vector3(.11,-.25,1)})
	menino.pose.cabeca = Vector3(.035 if dia else .23,0,0)
	menino.de_pe(Vector3(-.32,0,-.17),Vector3(.62 if dia else .02,.8,.55))
	if dia and menino.corpo.cara:
		menino.corpo.cara.expressao(&"rir",.35)
		menino.corpo.cara.olhar(Vector2(-.45,.19))
	caju.posar({&"coluna":Vector3(0,1,.09)})
