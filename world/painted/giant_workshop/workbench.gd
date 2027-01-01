extends "res://world/village/painter.gd"
const PISTA = preload("circuit.gd")
const CAPAS = ["275f79","b34438","296e67","6c416e","227e92","ac492e"]
const OURO_VELHO = "e9ad54"
const CORES = ["ca5043","e2a537","2a9c85","307fb6","8a5097"]
var raiz: Node3D

func peca(id,p,t,g=0.):
	var o = MeshInstance3D.new()
	o.mesh = load("res://world/painted/giant_workshop/"+str(id)+".res")
	o.position = p
	o.scale = Vector3.ONE*t
	o.rotation.y = g
	raiz.add_child(o)
	return o

var encadernacao: ShaderMaterial

func livro(x,topo,s,l,h,d,k,g=0.):
	var volume = peca(168,Vector3(x,topo-h*.5,-s),1.,g)
	var caixa_local = volume.mesh.get_aabb()
	volume.scale = Vector3(l,h,d)/caixa_local.size
	volume.position -= volume.basis*caixa_local.get_center()
	if not encadernacao:
		encadernacao = ShaderMaterial.new()
		encadernacao.shader = preload("covers.gdshader")
		encadernacao.set_shader_parameter("atlas",volume.mesh.surface_get_material(0).albedo_texture)
	volume.material_override = encadernacao
	volume.set_instance_shader_parameter("capa",Color(CAPAS[k%CAPAS.size()]))

# As duas pilhas que sustentam o carrinho precisam de capas planas para acompanhar a pista.
func livro_de_piso(x,topo,s,l,h,d,k,g=0.):
	local(Vector3(x,topo,-s),g)
	var tinta = CAPAS[k%CAPAS.size()]
	var aba = minf(.14,h*.12)
	for y in [-h+aba*.5,-aba*.5]:
		caixa(Y*y,Vector3(l,aba,d),tinta,.035)
	camada = 0
	caixa(-Y*h*.5,Vector3(l-.29,h-aba*2,d-.29),"f2d4a0",.05)
	for i in 6:
		caixa(Vector3(.05,-h*(.2+i*.11),d*.5-.14),Vector3(l-.38,.012,.014),"bf8960")
	camada = -1
	caixa(Vector3(.11-l*.5,-h*.5,0),Vector3(.34,h,d),tinta,.08)
	for sinal in [-1,1]:
		for z in [.33,.53]:
			caixa(Vector3(.11-l*.5,-h*.5,sinal*(d*.5-z)),Vector3(.365,h+.02,.075),OURO_VELHO)
		caixa(Vector3(sinal*(l*.5-.32),.004,0),Vector3(.042,.012,d-.65),OURO_VELHO)
		caixa(Vector3(0,.004,sinal*(d*.5-.32)),Vector3(l-.61,.012,.042),OURO_VELHO)
	volta()

func regua(r):
	var centro = Vector3(-2.6,(r[2]+r[3])*.5,-(r[1]+r[0])*.5)
	var d = Vector2(r[1]-r[0],r[3]-r[2]).length()
	local(centro,Basis(X,atan2(r[3]-r[2],r[1]-r[0])))
	caixa(-Y*.145,Vector3(4.4,.29,d),"efb762",.056)
	for lado in [-1,1]:
		caixa(X*2.15*lado,Vector3(.068,.036,d),"ba7038")
		for i in 75:
			var grande = i%5==0
			var tam = .64 if grande else .31
			var z = d*(.485-i/76.)
			caixa(Vector3(lado*(2.12-tam*.5),.008,z),Vector3(tam,.024,.062 if grande else .032),"513337")
			if grande and lado==1:
				var num = Label3D.new()
				num.text = str(int(i/5)+1)
				num.pixel_size = .006
				num.font_size = 58
				num.outline_size = 0
				num.modulate = Color("492a26")
				num.transform = origem*Transform3D(Basis(X,-PI/2),Vector3(1.17,.029,z))
				raiz.add_child(num)
	for i in [3.,7.,11.]:
		seta(Vector3(0,.02,d*.5-i),0.,"126290")
	volta()

func seta(p,g=0.,tinta="ffcf64"):
	local(p,g)
	for lado in [-1,1]:
		var a = Vector3(0,0,-.26)
		var b = Vector3(.52*lado,0,.24)
		viga(a,b,.12,tinta,.055)
	volta()

func ponte(q):
	var d = q[1]-q[0]
	local(Vector3(q[2],4,-q[0]))
	for i in 5:
		var c = CORES[i]
		var a = X*((i-2)*.79)-Y*.366
		tubo(a-Z*.12,a-Z*d,.452,c,6)
		tubo(a,a-Z*.13,.451,"f8d087",6)
		tubo(a+Z*.85,a,.045,c,6,.45)
		tubo(a+Z*.61,a,.17,"f0bf89",6,.45)
		for j in [.55,.72]:
			tubo(a-Z*(d-j),a-Z*(d-j-.065),.462,"ffe099",6)
	camada = 5
	caixa(Vector3(0,.095,.8-d),Vector3(3.93,.032,.42),"ffb22e",.015)
	camada = -1
	for i in [1.32,1.98]: seta(Vector3(0,.113,i-d),0.,"fff1a4")
	volta()

func montar(no):
	raiz = no
	torto = 0
	rng.seed = 111
	# Pranchas e travessas da mesa. A pista sobe sobre livros até a estante.
	for i in 16:
		caixa(Vector3((i-7.5)*3.,-.88,-43),Vector3(2.99,1.76,111),["bb7040","c37947","c7844b","ce8752"][i%4],.036)
	caixa(Vector3(0,-24,-45),Vector3(120,1,190),"7a4042")
	for lado in [-1,1]:
		caixa(Vector3(29*lado,24,-46),Vector3(1,96,162),"536488")
		for i in 9:
			caixa(Vector3(28*lado,24,-i*16),Vector3(1.5,96,.75),"985039")
		caixa(Vector3(lado*11,6,-117),Vector3(.8,35,16),"925139",.06)
	for z in [-125.,13.]:
		preload("window.gd").criar(raiz,Vector3(0,24,z),Vector2(60,96),true)
		var plano = z+(.6 if z<0 else -.6)
		for x in [-24,-17,-11,-7,7,11,18,24]:
			caixa(Vector3(x,24,plano),Vector3(.49,96,.65),"784b48",.08)
		for y in [22,44]:
			caixa(Vector3(0,y,plano),Vector3(58,.83,.72),"784b48",.09)
			caixa(Vector3(0,y-.48,plano),Vector3(58,.15,.78),"d79550",.035)
	for h in [-10.,-.8,8.15,21.]:
		caixa(Vector3(0,h,-117),Vector3(23,1.1,16), "bf7746",.09)
		caixa(Vector3(0,h,-109),Vector3(23,.32,.13),"eaab56",.04)
	for x in [-9,9]:
		for i in 5:
			livro(x,10+i*1.35,117,3.8,1.35,11,i,x*.004*i)
	for i in 4:
		livro_de_piso(0,1+i,40.5,13.4,1,23,i, (.018-i*.007) if i<3 else 0.)
		livro_de_piso(0,1+i,85.7,13.4,1,16.6,i+1)
	for lado in [-1,1]:
		var limite = lado*6.7
		var canto = 1.7+lado*1.65
		for i in 3:
			livro((limite+canto)*.5,4+(i+1)*.86,41,absf(limite-canto),.86,6.1,i+lado+1)
	for i in 3:
		livro(0,7.88+i*1.3,41,13.6,1.30,6.1,4+i,.018*i)
	for r in PISTA.RAMPAS: regua(r)
	for q in PISTA.PONTES: ponte(q)
	for a in [Vector3(-1,.03,-3),Vector3(-2.6,.03,-12),Vector3(-1,4.04,-32),Vector3(1.7,4.04,-36),Vector3(1.7,4.04,-41),Vector3(1.7,4.04,-50),Vector3(-1,4.04,-82),Vector3(-2.6,4.04,-92),Vector3(-1,8.74,-112)]:
		seta(a, -.62 if a.z in [-32.,-112.] else (.46 if a.x==-1 else 0.))
	for q in [[340,-13,15,7,.68],[142,13,16,42,-.75],[144,8,2,64,.1],[331,-9,4,4,.2],[144,-11,-4,40,.1],[339,1,-6,2.,-.3],[140,12,-3,44,.3],[140,14,39,57,.2],[207,-19,53,16,1.44],[141,-13,41,95,.65],[144,11,65,112,0],[331,8,56,6,-.26],[339,-11,75,3,.4],[207,19,87,16,-1.7],[142,-15,96,51,.1],[340,13,94,6,-.8]]:
		peca(q[0],Vector3(q[1],0,-q[2]),q[3],q[4])
	for lado in [-1,1]:
		for i in 7:
			livro(14*lado,(i+1)*1.5,30 if lado<0 else 76,11,1.5,12,i,.06*sin(i))
	juntar(raiz,"Mesa")
