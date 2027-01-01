extends "workshop.gd"

const BASE_CORDA = Vector3(1.48,-11.,2.55)
const POUSO = Vector3(-.18,3.8,1.52)
const CORRENTES = [Vector3(-3,-8,6), Vector3(-7,-4,8),Vector3(-5,.4,6),Vector3(-2.2,3.65,4.2),POUSO]
const PESO = Vector3(2.1,0,-28.3)
const ELEVADOR = Vector3(4.5,-.31,-29.3)
const SINO = Vector3(-1.9,5.51,-33.5)
const PUNHO = Vector3(-.498,1.076,-9.6)
var corda
var vidro
var ventos = []
var portas = []
var emblema
var brilho
var ponte
var pendulos = []
var rodas = []
var pedra
var bloqueio_pedra
var fio_peso
var elevador
var sino
var pano
var hora = 0.

func montar():
	costa()
	fresta()
	salao()
	torre()

func costa():
	iniciar("Costa")
	for a in [[-34,-31,1.45],[22,-48,1.18],[-22,-73,1.84],[37,-88,2.1],[16,8,1.72],[-36,23,1.4]]:
		var v = Vector3(a[0],-33,a[1])
		peca("agulha",v,a[2],a[0])
		peca("rochedo",v+Vector3(4,0,2),a[2]*2.,a[0])
	peca("galeao",Vector3(15,-33.4,-35),.68,-.93)
	# Torres sobre os recifes, com silhuetas acima da linha do mar.
	for par in [[-24,-54,2.1],[31,-67,2.7],[-46,-16,2.45],[42,-12,1.93],[6,-91,2.25],[-57,-84,3.]]:
		var v = Vector3(par[0],-33,par[1])
		peca("torre",v,par[2])
		mastro(v+Vector3.UP*(par[2]*11.-.6),1.45)
	bando()
	# Costa sem colisão e visível de todos os espaços.
	formas.erase("Costa")
	fechar()

func mastro(p,esc):
	cabo(p,p+Vector3.UP*(4.4*esc),.074*esc,MADEIRA)
	var bandeira = flamula(p+Vector3(2.52,3.55,0)*esc,esc)
	bandeira.rotation.z = PI/2

func bando():
	# As mesmas asas dobradas e o voo circular das Falesias.
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in [-1,1]:
		for v in [Vector3(0,0,.32),Vector3(.51*s,.24,.05),Vector3(0,0,-.17),Vector3(0,0,.32),Vector3(.53*s,.22,.21),Vector3(.51*s,.24,.05),Vector3(.53*s,.22,.21),Vector3(1.19*s,.04,.45),Vector3(.51*s,.24,.05)]:
			st.add_vertex(v)
	var asa = ShaderMaterial.new()
	asa.shader = preload("res://world/painted/cliffs/data/birds.gdshader")
	st.set_material(asa)
	var ave = st.commit()
	for centro in [Vector3(-19,4,-56),Vector3(24,-3,-42),Vector3(35,-7,-7),Vector3(-34,-2,-12)]:
		for i in 4:
			var n = malha(ave,centro+Vector3(.14*i,i*.84,sin(i*3.7)*3.),.76)
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.extra_cull_margin = 26.

func flamula(p,esc=1.,pai=null):
	var base = grupo("Pendao",pai if pai else conjunto,p)
	base.scale = Vector3.ONE*esc
	cabo(Vector3(-.72,2.52,0),Vector3(.72,2.52,0),.044,OURO,base)
	var pano_mesh = PlaneMesh.new()
	pano_mesh.orientation = PlaneMesh.FACE_Z
	pano_mesh.size = Vector2(1.18,2.21)
	pano_mesh.subdivide_width = 25
	pano_mesh.subdivide_depth = 20
	var folha = malha(pano_mesh,Vector3(0,1.42,0),1.,base)
	var seda = ShaderMaterial.new()
	seda.shader = preload("fabric.gdshader")
	seda.set_shader_parameter("fibra",preload("res://world/painted/uDabTex.res"))
	seda.set_shader_parameter("fase",p.x*.73)
	folha.material_override = seda
	peca("brasao",Vector3(0,1.34,.116),.53,0.,base)
	return base

func fresta():
	iniciar("Fresta")
	piso(0,1.2,5.3,3.2,-11.)
	piso(0,1.05,5.8,2.45,3.8)
	caixa(Vector3(0,-17.8,-1.34),Vector3(7,29.3,2.15),PEDRA)
	for i in 7:
		peca("muralha",Vector3(0,-29+i*4.04,-1.62))
	for s in [-1,1]:
		cabo(Vector3(s*6.,-32,-3.6),Vector3(s*6.,-2.,-3.6),3.7,"aaa59d")
		peca("torre",Vector3(s*6.,-6.3,-3.6),1.35)
		mastro(Vector3(s*6.,8.21,-3.6),.83)
		for y in [-12.2,-8.09]:
			peca("janela-ogival",Vector3(s*5.91,y,.05),1.06)
		cabo(Vector3(s*2.09,-11.15,1.98),Vector3(s*2.09,-13.95,.16),.19,MADEIRA)
		cabo(Vector3(s*2.09,3.54,1.84),Vector3(s*2.09,.92,.16),.19,MADEIRA)
		for y in [-22.,-14.,-8.]:
			cabo(Vector3(s*6.,y,-3.6),Vector3(s*6.,y+.31,-3.6),3.9,MARFIM)
		alvenaria(Vector3(s*2.22,2.75,-.53),2.,6.,1.24,10,2)
		flamula(Vector3(s*2.22,4.08,.32),.94)
		peca("arandela",Vector3(s*1.67,-9.52,.47),1.4)
		luz(Vector3(s*1.67,-9.2,1.03),2.,1.5)
		caixa(Vector3(s*1.31,-9.6,.24),Vector3(.34,2.82,.33),MARFIM)
		peca("parapeito",Vector3(2.49*s,3.8,1.94))
	caixa(Vector3(0,-9.8,.11),Vector3(2.3,2.5,.19),NOITE)
	for lado in [-1,1]:
		for i in 3:
			caixa(Vector3(lado*(1.-i*.22),-9.78,.23),Vector3(.11,2.28,.16),MADEIRA)
		caixa(Vector3(lado*.87,-9.88,.34),Vector3(.64,.13,.14),OURO)
		peca("parapeito",Vector3(lado*2.39,-11.,2.55),.83)
	caixa(Vector3(0,-8.46,.17),Vector3(3.2,.35,.53),PEDRA)
	alvenaria(Vector3(0,-3.255,-.82),7.,7.05,1.6,11,6)
	for i in 6:
		caixa(Vector3(0,-3.1+i*1.31,0),Vector3(6.7,.095,.15),MARFIM)
	peca("brasao",Vector3(0,-1.,.08),2.2)
	caixa(Vector3(0,8.85,-.54),Vector3(6.6,.54,1.6),MARFIM)
	peca("campanario",Vector3(0,8.92,-2.2))
	# O vão acompanha a curva de pedra mesmo quando a folha se abre.
	for i in 32:
		var x = (i-16)*.078
		var prox = x+.078
		var a = Vector3(x,6.64+1.74*sqrt(1.-pow(absf(x)/1.248,1.38)),.046)
		var b = Vector3(prox,6.64+1.74*sqrt(1.-pow(absf(prox)/1.248,1.38)),.046)
		face(a,Vector3(x,8.65,.046),Vector3(prox,8.65,.046),b,Color(PEDRA))
		face(a,b,b+Vector3.FORWARD*.84,a+Vector3.FORWARD*.84,Color(MARFIM))
	caixa(Vector3(0,8.56,-.41),Vector3(2.6,.24,.9),PEDRA)
	vidro = grupo("Vitral",conjunto,Vector3(-1.21,3.8,.15))
	peca("janela-ogival",Vector3(1.21,0,0),1.46,0.,vidro)
	peca("roldana",Vector3(1.48,4.19,2.39),.72)
	cabo(Vector3(1.48,4.58,2.4),Vector3(1.48,4.58,0),.09,MADEIRA)
	corda = grupo("Adriça",conjunto,Vector3(1.48,4.6,2.55))
	cabo(Vector3.ZERO,Vector3.DOWN*15.65,.057,"e8b465",corda)
	for i in 25: cabo(Vector3.DOWN*(i*.62+.1),Vector3.DOWN*(i*.62+.21),.09,MADEIRA,corda)
	for i in 4:
		var aro = aros(conjunto,CORRENTES[i])
		aro.hide()
		ventos.append(aro)
	caixa(Vector3(0,6.14,-4.3),Vector3(5.7,5.2,.27),NOITE)
	caixa(Vector3(0,8.52,-2.36),Vector3(6.39,.24,4.52),NOITE)
	caixa(Vector3(0,3.54,-2.36),Vector3(6.39,.32,4.52),NOITE)
	for s in [-1,1]:
		caixa(Vector3(2.98*s,6.11,-2.32),Vector3(.32,5.,4.51),NOITE)
	cabo(Vector3(0,6.68,-3.06),Vector3(0,8.61,-3.06),.033,OURO)
	peca("lustre",Vector3(0,5.43,-3.06))
	luz(Vector3(0,5.5,-2.9),4.,2.)
	for s in [-1,1]: peca("coluna",Vector3(s*1.69,3.79,-2.),.86)
	fechar()

func salao():
	iniciar("Salao")
	piso(0,-7.6,14.,18.)
	tapete(-7.3,16.,3.45,"a53142")
	alvenaria(Vector3(0,0,-16.3),14.,8.,.45,13,12)
	galerias()
	alvenaria(Vector3(0,0,1.12),14.,3.8,.35,6,12,PI)
	for lado in [-1,1]:
		alvenaria(Vector3(lado*4.14,3.8,1.12),5.72,4.2,.35,7,5,PI)
	caixa(Vector3(0,7.88,1.12),Vector3(2.6,.25,.35),NOITE)
	# Limites internos mantêm a câmera do lado de dentro do salão.
	# A tribuna também serve de impulso para o salto duplo.
	colisao(Vector3(0,1.75,-10.87),Vector3(14.,4.5,.36))
	colisao(Vector3(0,1.,-2.03),Vector3(14.,3.,.5))
	for s in [-1,1]:
		colisao(Vector3(s*4.23,1.,-7.),Vector3(.36,3.,10.))
		alvenaria(Vector3(s*7.,0,-4.04),10.5,8.,.52,13,9,PI/2)
		alvenaria(Vector3(s*7.,0,-14.53),4.62,8.,.52,13,4,PI/2)
		caixa(Vector3(s*7.,6.1,-10.65),Vector3(.52,4.2,4.3),PEDRA)
		for y in [.3,1.1,6.65,7.6]:
			for par in [[-4.1,10.05],[-14.43,4.27]]:
				caixa(Vector3(s*6.66,y,par[0]),Vector3(.32,.23,par[1]),NOITE)
				caixa(Vector3(s*6.48,y+.11,par[0]),Vector3(.09,.055,par[1]),OURO)
			caixa(Vector3(0,y,-16.),Vector3(14.,.24,.25),MARFIM)
		for z in [-2.7,-7.5,-14.22]:
			peca("coluna",Vector3(s*5.6,0,z),1.35)
			peca("arandela",Vector3(s*4.94,1.86,z),1.28,-s*PI/2)
			luz(Vector3(s*4.48,2.26,z),3.7,1.55)
		for x in [2.4,4.82]:
			peca("janela-ogival",Vector3(s*x,1.35,-15.8),1.45)
		flamula(Vector3(s*3.65,2.46,-15.2),1.22)
		peca("brasao",Vector3(s*4.2,4.63,.67),1.42,PI)
		caixa(Vector3(s*1.37,5.74,.61),Vector3(.29,4.12,.47),MARFIM)
		# As folhas iguais recuam para os dois lados da passagem.
		var folha = grupo("Folha",conjunto,Vector3(-6.77,0,-10.75+1.01*s))
		peca("portas",Vector3.ZERO,1.1,PI/2,folha).scale.x = .635
		portas.append(folha)
	for s in [-1,1]:
		flamula(Vector3(s*3.08,.56,.47),1.48).rotation.y = PI
		peca("arandela",Vector3(s*1.54,1.66,.58),1.4,PI)
		luz(Vector3(s*1.54,2.,-.05),4.,1.71)
		peca("coluna",Vector3(s*4.88,0,.2),1.45)
	caixa(Vector3(0,3.72,.69),Vector3(3.18,.22,.73),MARFIM)
	luz(Vector3(.5,2.4,-5.27),4.6,.91,"ffdfa9")
	for s in [-1,1]:
		peca("janela-ogival",Vector3(1.42*s,3.8,.65),1.2,s*1.35)
	for k in 3:
		caixa(Vector3(0,.086+k*.18,-14.56-k*.3),Vector3(4.16-k*.45,.18,3.4-k*.6),[PEDRA,MARFIM,AZUL][k])
	caixa(Vector3(8.7,-.2,-10.65),Vector3(4.,.39,4.5),PEDRA)
	for s in [-1,1]:
		caixa(Vector3(s*10.1,2.5,-10.7),Vector3(.34,5.25,4.75),NOITE)
		peca("janela-ogival",Vector3(s*9.89,.48,-10.71),1.34,-s*PI/2)
		for z in [-8.39,-12.89]:
			caixa(Vector3(s*8.46,2.45,z),Vector3(3.44,5.1,.29),PEDRA)
		for z in [-9.16,-12.27]:
			peca("coluna",Vector3(s*9.83,0,z),.88)
		luz(Vector3(s*7.4,2.26,-10.7),4.,1.24,"ffeac2")
	peca("poltrona",Vector3(0,.54,-14.73),1.38)
	peca("brasao",Vector3(0,3.48,-15.63),1.58)
	peca("lustre",Vector3(0,5.23,-9.3),1.25)
	cabo(Vector3(0,7.4,-9.3),Vector3(0,10,-9.3))
	peca("tribuna",Vector3(0,0,-9.6),.686)
	colisao(Vector3(0,.5,-9.6),Vector3(1.79,1.,.94))
	caixa(Vector3(0,.84,-9.6),Vector3(1.85,.1,.97),OURO)
	caixa(Vector3(0,.89,-9.6),Vector3(1.82,.07,.94),MADEIRA)
	var veludo = malha(SphereMesh.new(),Vector3(0,.933,-9.6))
	veludo.scale = Vector3(1.83,.078,1.02)
	veludo.material_override = cor_solida("8e2033")
	var espada = peca("espada",Vector3(.65,1.035,-9.6),1.07)
	espada.basis = Basis(Vector3.FORWARD,Vector3.LEFT,Vector3.UP).scaled(Vector3.ONE*1.07)
	var dono = conjunto.create_shape_owner(espada)
	conjunto.shape_owner_set_transform(dono, espada.transform)
	conjunto.shape_owner_add_shape(dono, espada.mesh.create_trimesh_shape())
	medalhao()
	luz(Vector3(1.7,2.76,-9.6),4.5,.87,"ffcf99")
	brilho = luz(PUNHO+Vector3.UP*.48,1.45,.24)
	luz(Vector3(0,4,-9),9.,1.16,"ffe5bc")
	caixa(Vector3(-8.63,-.18,-10.7),Vector3(4.8,.35,4.2),PEDRA)
	fechar()

func torre():
	iniciar("Torre")
	piso(0,1.,6.,2.)
	piso(0,8.,6.,2.,-2.)
	caixa(Vector3(0,-17.45,4.45),Vector3(5.74,30.,8.83),PEDRA)
	caixa(Vector3(0,-1.51,1.04),Vector3(5.8,2.1,2.02),PEDRA)
	caixa(Vector3(0,-16.5,-19.5),Vector3(5.95,32.,10.82),PEDRA)
	for h in [-2.54,-5.27,-8.,-10.73,-13.46]:
		caixa(Vector3(0,h,4.47),Vector3(5.95,.19,9.),MARFIM)
		caixa(Vector3(0,h,-19.5),Vector3(6.24,.19,11.),MARFIM)
	for i in 16:
		var y = -2.+(i+1)*.125
		var z = 6.844-i*.3125
		talha.piso(Vector3(0,y-.012,z),5.9,.321,5+(i%2),1)
		caixa(Vector3(0,y-.132,z),Vector3(5.85,.13,.312),NOITE)
		for lado in [-1,1]:
			caixa(Vector3(2.25*lado,y-.003,z),Vector3(.16,.024,.319),OURO)
		caixa(Vector3(0,(y-2.85)*.5,6.844-i*.3125),Vector3(5.68,2.52+y,.314),PEDRA)
	# A rampa acompanha a borda superior dos degraus, inclusive a faixa dourada.
	colisao(Vector3(0,-1.13,4.5),Vector3(6,.4,5.4),atan(.4))
	colisao(Vector3(0,0,9.12),Vector3(6,4,.28))
	colisao(Vector3(0,1.,-.12),Vector3(6,3,.25))
	ponte = grupo("Tabuleiro",conjunto)
	# A articulação permanece no grupo, na margem da escada.
	var tablado = malha(preload("res://world/painted/fortress/152.res"),Vector3.ZERO,1.,ponte)
	var caixa_local = tablado.mesh.get_aabb()
	tablado.scale = Vector3(3.21,.2,13.98)/caixa_local.size
	tablado.position = Vector3(0,-.12,-7) - caixa_local.get_center()*tablado.scale
	var madeira = tablado.mesh.surface_get_material(0).duplicate()
	madeira.albedo_color = Color("d9c2b7")
	tablado.material_override = madeira
	# Fundo escuro por baixo das juntas das tábuas.
	barra(ponte,Vector3(0,-.188,-7),Vector3(2.86,.032,13.6),"55352a")
	for s in [-1,1]:
		peca("torre",Vector3(12.*s,-17.,-19),1.5)
		cabo(Vector3(12.*s,-32.,-19),Vector3(12.*s,-15.,-19),4.75,PEDRA)
		colisao(Vector3(2.93*s,0,4.5),Vector3(.28,6,9.))
		cabo(Vector3(s*2.79,1.,2),Vector3(s*2.79,-1.,7),.12)
		for k in 6:
			peca("parapeito",Vector3(s*2.79,-.4*k,2+k),.88)
		for z in [0,-14]:
			cabo(Vector3(1.59*s,-.4,z),Vector3(1.59*s,1.62,z),.14,MADEIRA)
			cabo(Vector3(1.59*s,1.25,z),Vector3(1.59*s,1.52,z),.18,OURO)
		cabo(Vector3(1.59*s,1.3,0),Vector3(1.59*s,1.3,-14),.078,"eeb66d")
		for i in 3:
			var z = -3.4-i*3.65
			cabo(Vector3(s*2.7,-.19,z),Vector3(s*2.7,4.95,z),.16,MADEIRA)
			if s==1:
				cabo(Vector3(-2.96,4.73,z),Vector3(2.96,4.73,z),.18,MADEIRA)
				var pendulo = grupo("Balancim",conjunto,Vector3(0,4.58,z))
				peca("pendulo",Vector3(0,-3.74,0),2.08,0,pendulo)
				pendulos.append(pendulo)
				for k in [-1,1]:
					var eixo = grupo("Eixo",conjunto,Vector3(k*1.6,4.65,z+.26))
					peca("engrenagem",Vector3(0,-.89,0),1.,0,eixo)
					rodas.append(eixo)
				peca("pinhao",Vector3(0,3.97,z+.26),3.15)
		parapeito(3.1*s,-14,-25)
		parapeito(6.3*s,-25,-38)
		for z in [-14.45,-23.7,-36.7]:
			var x = (2.92 if z>-25 else 5.84)*s
			cabo(Vector3(x,0,z),Vector3(x,2.92,z),.05,OURO)
			flamula(Vector3(x,.22,z+.08),1.02)
		if s==1:
			for i in 3:
				var z = -15.75-i*4.18
				peca("muralha",Vector3(0,-5.27,z),1.17)
		peca("coluna",Vector3(s*4.7,0,-34.9),1.4)
		caixa(Vector3(4.7*s,7.6,-34.9),Vector3(.64,2.,.64),MADEIRA)
		caixa(Vector3(s*3.,-15.,-32),Vector3(6.4,29.,13.),PEDRA)
		peca("campanario",Vector3(s*12.,-25.,-60.),1.81)
	for s in [-1,1]:
		cabo(Vector3(s*2.7,-.18,.42),Vector3(s*2.7,-.18,-14.6),.176,MADEIRA)
		for z in [-3.4,-7.05,-10.7]:
			for passo in [-1,1]:
				cabo(Vector3(s*2.7,1.01,z),Vector3(s*2.7,-.18,z+passo*1.17),.077,OURO)
		cabo(Vector3(s*2.7,4.73,-.42),Vector3(s*2.7,4.73,-13.6),.14,MADEIRA)
		for z in [-.42,-13.6]:
			cabo(Vector3(s*2.7,-.52,z),Vector3(s*2.7,4.92,z),.16,MADEIRA)
			cabo(Vector3(s*2.7,3.2,z),Vector3(s*2.7,4.7,z+(-1.5 if z> -1 else 1.5)),.09,OURO)
	piso(0,-19.5,6.25,11.)
	piso(0,-31.5,13.,13.)
	tapete(-20.27,8.8,2.5,AZUL)
	colisao(Vector3(0,1.,-13.84),Vector3(6.,4.,.25))
	colisao(Vector3(0,1.,-37.7),Vector3(13.,4.,.32))
	for lado in [-1,1]: colisao(Vector3(lado*4.85,1.,-25),Vector3(3.6,3.,.33))
	caixa(Vector3(0,7.25,-34.9),Vector3(11.62,.63,.87),MADEIRA)
	caixa(Vector3(0,7.56,-34.9),Vector3(11.91,.115,1.04),OURO)
	peca("mostrador",Vector3(1.15,4.95,-35.13),1.11)
	caixa(Vector3(4.5,.008,-29.3),Vector3(2.53,.014,2.34),NOITE)
	sino = preload("res://combat/ship/sino.scn").instantiate()
	conjunto.add_child(sino)
	sino.position = SINO-Vector3.UP*2.29
	sino.scale = Vector3.ONE*3.4
	for x in [-2.64,-1.16]:
		cabo(Vector3(x,5.44,-33.5),Vector3(x,7.47,-34.95),.106,MADEIRA)
	cabo(Vector3(-2.95,.01,-33.52),Vector3(-2.95,6.3,-34.1),.05)
	pano = grupo("Bandeira",conjunto,Vector3(3.28,.05,-36.1))
	flamula(Vector3(0,.15,.13),1.6,pano)
	# Travessa suspensa na viga do campanário, acima do pano.
	for x in [-.89,.89]:
		cabo(Vector3(x,4.18,.13),Vector3(x,7.23,1.2),.052,MADEIRA,pano)
	peca("estandarte",Vector3(5.55,.14,-30.37),.92)
	peca("roldana",Vector3(3.4,4.12,-29),1.33)
	fio_peso = cabo(Vector3(2.1,1.68,-28.3),Vector3(2.1,4.78,-28.3))
	cabo(Vector3(2.1,4.78,-28.3),Vector3(4.5,4.78,-29.3))
	cabo(Vector3(4.5,1.2,-29.3),Vector3(4.5,4.78,-29.3))
	suporte()
	pedra = peca("granito",PESO,1.14)
	bloqueio_pedra = CollisionShape3D.new()
	bloqueio_pedra.shape = pedra.mesh.create_trimesh_shape()
	bloqueio_pedra.transform = pedra.transform
	conjunto.add_child(bloqueio_pedra)
	elevador = peca("elevador",ELEVADOR,1.17)
	luz(PESO+Vector3(0,2.2,.44),3.5,1.5)
	colisao(ELEVADOR+Vector3.UP,Vector3(2.48,3.,2.))
	colisao(Vector3(0,1.7,-35.32),Vector3(13.,4.18,.32))
	fechar()

func suporte():
	caixa(Vector3(3.42,4.54,-29.46),Vector3(4.17,.29,.27),MADEIRA)
	for x in [1.71,5.37]:
		var centro = Vector3(x,2.29,-29.46)
		var tamanho = Vector3(.23,4.58,.27)
		caixa(centro,tamanho,MADEIRA)
		colisao(centro,tamanho)

func mecanismos(dt):
	hora += dt
	for i in pendulos.size(): pendulos[i].rotation.z = .69*sin(hora*2.4+i*PI*.58)
	for i in rodas.size(): rodas[i].rotation.z = hora*(1 if i%2 else -1)

func galerias():
	# Forro independente para deixar passar a luz alta entre as vigas.
	var forro = barra(conjunto,Vector3(0,8.15,-7.55),Vector3(14.4,.32,17.7),"19213d")
	forro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for z in [-14.22,-10.7,-7.5,-2.7,.2]:
		caixa(Vector3(0,7.56,z),Vector3(14.,.61,.48),MADEIRA)
		caixa(Vector3(0,7.23,z),Vector3(14.,.08,.54),OURO)
	for s in [-1,1]:
		caixa(Vector3(5.6*s,6.99,-7.6),Vector3(1.37,.64,17.4),NOITE)
		caixa(Vector3(5.6*s,6.69,-7.6),Vector3(1.44,.09,17.4),OURO)
		for z in [-5.1,-12.97]:
			flamula(Vector3(s*5.61,3.04,z),1.18).rotation.y = -s*1.14
		# Galeria lateral e bancada de testemunhas, fora das colisoes.
		for fila in [0,1]:
			var x = (4.39 if fila==0 else 3.42)*s
			var z = -5.08 if fila==0 else -13.1
			var giro = PI/2 if fila==0 else 0.
			var frente = Vector3(-s,0,0) if fila==0 else Vector3.BACK
			var banco = Vector3(x,0,z)
			var l = 3.18 if fila==0 else 2.45
			caixa(banco+Vector3.UP*.43,Vector3(l,.86,.27),MADEIRA,giro)
			caixa(banco+Vector3.UP*.92,Vector3(l+.08,.14,.56),NOITE,giro)
			for y in [.12,.83,.98]:
				caixa(banco+Vector3.UP*y,Vector3(l+.1,.036,.59),OURO,giro)
			for i in 3:
				var pos = banco+Vector3.RIGHT.rotated(Vector3.UP,giro)*((i-1)*l/3.)
				caixa(pos+frente*.15+Vector3.UP*.48,Vector3(l/3.-.08,.57,.07),NOITE,giro)
				caixa(pos+frente*.2+Vector3.UP*.48,Vector3(.1,.18,.04),OURO,giro)
				var nomes = ["moradora","marujo","aprendiz"] if s>0 else ["redeiro","feirante","mestre"]
				if fila==1: nomes = ["aprendiz","juiza","redeiro"] if s>0 else ["marujo","moradora","feirante"]
				espectador(nomes[i],pos-frente*.58)
		luz(Vector3(s*3.1,2.7,-14.6),4.3,.96,"ffa553")
		luz(Vector3(s*4.8,2.4,-5.2),3.7,.76,"ffb670")
	caixa(Vector3(0,3.7,-15.86),Vector3(2.42,6.4,.15),AZUL)
	for lado in [-1,1]:
		caixa(Vector3(lado*1.09,3.7,-15.76),Vector3(.055,6.4,.05),OURO)

func espectador(id,p):
	var a
	if id=="juiza":
		a = Ator.new()
		a.corpo = preload("res://characters/final/actor.gd").new()
		a.corpo.preparar(id)
		a.add_child(a.corpo)
	else:
		a = Ator.criar(id,Color("d69374"),.7)
		a.corpo.forcar = 2
	conjunto.add_child(a)
	a.de_pe(p,PUNHO)
	a.toca(&"parado",.79+.18*sin(p.x*3.+p.z))

func medalhao():
	# O encaixe e o sol usam o mesmo centro e raio local.
	var base = PUNHO+Vector3.UP*.014
	cabo(PUNHO-Vector3.UP*.06,base,.121,"905327")
	cabo(base,base+Vector3.UP*.006,.117,"f3b354")
	cabo(base+Vector3.UP*.006,base+Vector3.UP*.009,.104,"191328")
	emblema = grupo("Prova",conjunto,base)
	cabo(Vector3.UP*.009,Vector3.UP*.016,.099,"103055",emblema).mesh.radial_segments = 48
	cabo(Vector3.UP*.016,Vector3.UP*.019,.092,"e8a139",emblema).mesh.radial_segments = 48
	cabo(Vector3.UP*.019,Vector3.UP*.021,.087,"122748",emblema).mesh.radial_segments = 48
	for i in 16:
		var ponta = .079 if i%2==0 else .062
		var b = Basis(Vector3.UP,i*TAU/16.)
		var raio = CylinderMesh.new()
		raio.radial_segments = 4
		raio.top_radius = .001
		raio.bottom_radius = .014
		raio.height = ponta-.03
		var r = malha(raio,b*Vector3(0,.022,(ponta+.03)*.5),1.,emblema)
		r.basis = b*Basis(Vector3.RIGHT,PI/2)
		r.scale.z = .29
		r.material_override = cor_solida("ffbc39")
	var sol = malha(SphereMesh.new(),Vector3.UP*.024,1.,emblema)
	sol.scale = Vector3(.076,.021,.076)
	sol.material_override = cor_solida("ffbd39")
