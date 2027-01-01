extends Node3D
## O duto desce pelo eixo Z. A luz da manhã vem das seteiras a oeste.
const BASE = "res://world/painted/forge_prison/"
const PEDRA = ["696575","776f79","656776","8d8082","746d7a","696980","7d7a86"]
const PISO = ["897c7a","837578","948584","a08b82","77707a","8c7c78"]
const CANTARIA = ["aa9786","a69287","91858a","938582","a09895"]
const FRESTA = Vector3(3.62,0,-8.22)
const Y = Vector3.UP
const X = Vector3.RIGHT
const Z = Vector3.BACK
var p = preload("res://world/village/forge.gd").new()
var porta
var chave
var halo
var martelo
var brilho
var lampadas = []
var ceu = MeshInstance3D.new()
var sombras = {}
var tinta_sombra = StandardMaterial3D.new()

func peca(id,pos,escala=1.,giro=0.):
	var no = MeshInstance3D.new()
	no.mesh = load(BASE+id+".res")
	no.position = pos
	no.rotation.y = giro
	no.scale *= escala
	no.name = id
	add_child(no)
	return no

func luz(pos,cor,raio,energia,sombra=false):
	var l = OmniLight3D.new()
	l.position = pos
	l.light_color = Color(cor)
	l.light_energy = energia
	l.omni_range = raio
	l.omni_attenuation = .86
	l.shadow_enabled = sombra
	l.shadow_opacity = .7
	add_child(l)
	return l

func iluminar(lente):
	var ar = Environment.new()
	ar.background_mode = Environment.BG_COLOR
	ar.background_color = Color("c9f3ff")
	ar.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ar.ambient_light_color = Color("a9c2ee")
	ar.ambient_light_energy = .42
	ar.ssao_enabled = true
	ar.ssao_radius = .67
	ar.ssao_intensity = 2.
	ar.glow_enabled = true
	ar.glow_intensity = .48
	ar.glow_hdr_threshold = .95
	ar.fog_enabled = true
	ar.fog_density = .006
	ar.fog_light_color = Color("717ba1")
	lente.environment = ar
	var camada = CanvasLayer.new()
	camada.layer = -1
	add_child(camada)
	var aguada = ColorRect.new()
	aguada.mouse_filter = Control.MOUSE_FILTER_IGNORE
	aguada.set_anchors_preset(Control.PRESET_FULL_RECT)
	aguada.material = ShaderMaterial.new()
	aguada.material.shader = preload("res://world/painted/wash.gdshader")
	aguada.material.set_shader_parameter("uNoiseTex",preload("res://world/painted/uNoiseTex.res"))
	camada.add_child(aguada)
	luz(Vector3(-1.4,3.8,-3.15),"ffcf96",8.,2.51,true)
	luz(Vector3(3.42,3.1,-7.77),"86dcff",6.,2.27)
	luz(Vector3(-1.44,2.4,-7.37),"ff892e",5.5,2.52)
	luz(Vector3(.8,2.5,2.7),"ffda9d",5.3,1.16,true)
	luz(Vector3(-.6,3.2,12.6),"ffe0bb",6.,1.43)

func piso(largura,inicio,fim):
	p.camada = 1
	p.caixa(Vector3(0,-.15,(inicio+fim)*.5),Vector3(largura+.27,.24,fim-inicio+.22),"504959")
	var num = ceili((fim-inicio)/.85)
	var prof = (fim-inicio)/num
	for fila in num:
		var x = -largura*.5
		while x<largura*.5-.01:
			var w = p.rng.randf_range(.85,1.48)
			if x+w>largura*.5-.34: w = largura*.5-x
			p.caixa(Vector3(x+w*.5,-.083,inicio+(fila+.5)*prof),Vector3(w-.012,.166,prof-.012),p.sorte(PISO),.022)
			x += w

func muro(pos,largura,altura,giro=0.):
	p.local(pos,giro)
	p.camada = 1
	p.caixa(Vector3(0,altura*.5,-.12),Vector3(largura+.016,altura+.085,.19),"4a4758")
	var fileiras = maxi(1,roundi(altura/.49))
	var h = altura/fileiras
	for i in fileiras:
		var x = -largura*.5
		while x<largura*.5-.005:
			var w = p.rng.randf_range(.72,1.32)
			if x+w>largura*.5-.33: w = largura*.5-x
			p.caixa(Vector3(x+w*.5,(i+.5)*h,-.053),Vector3(w-.009,h-.009,p.rng.randf_range(.16,.23)),p.sorte(PEDRA),.032)
			x += w
	p.volta()

func arco(z,r,h):
	p.camada = 1
	for s in [-1,1]:
		var base = Vector3(s*r,0,z)
		for i in 6:
			p.caixa(base+Y*h*(i+.5)/6,Vector3(.52,h/6-.009,.51),p.sorte(CANTARIA),.04)
		for y in [.18,h-.22,h-.07]:
			p.caixa(base+Y*y,Vector3(.69,.17 if y>.2 else .36,.68),"ac9d8b",.025)
	var segmentos = 19
	for i in segmentos:
		var a = PI*(i+.5)/segmentos
		var b = Basis(Z,a)
		p.local(Vector3(0,h,z)+b.x*r,b)
		p.caixa(Vector3.ZERO,Vector3(.67 if i==9 else .48,r*PI/segmentos,.64 if i==9 else .5),p.sorte(CANTARIA),.036)
		p.volta()

func arandela(pos,giro):
	var frente = Z.rotated(Y,giro)
	peca("arandela",pos+frente*.135,1.37,giro)
	lampadas.append(luz(pos+Y*.23+frente*.47,"ffb150",3.7,1.9))

func corredor():
	piso(6.,0.,19.)
	muro(Vector3(3,0,9.5),19,6,-PI/2)
	muro(Vector3(0,0,19),6,6,PI)
	muro(Vector3(-3,0,9.5),19,6,PI/2)
	p.caixa(Vector3(0,5.91,9.5),Vector3(6,.25,19),"494858")
	for z in [3.7,8.5,13.3,18.1]:
		arco(z,2.67,2.82)
		arandela(Vector3(2.31,1.63,z),-PI/2)
		if z<17.:
			var pos = Vector3(-2.87,1.04,z+2.34)
			peca("janela",pos,1.23,PI/2)
			var sol = placaluz(pos+Vector3(.06,1.03,0),Vector3(.07,1.8,1.34),"b9eaff")
			for k in [-1,0,1]:
				p.caixa(sol.position+Vector3(.1,0,.32*k),Vector3(.08,1.65,.058),"3e3a49")
			luz(pos+Vector3(.58,.98,0),"7ad5ff",5.,3.55)
			peca("brasao",Vector3(2.85,1.38,z+2.3),1.,-PI/2)
	p.juntar(self,"Galeria")

func placaluz(pos,tam,cor):
	var placa = MeshInstance3D.new()
	placa.mesh = BoxMesh.new()
	placa.mesh.size = tam
	placa.material_override = StandardMaterial3D.new()
	placa.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	placa.material_override.albedo_color = Color(cor)
	placa.material_override.emission_enabled = true
	placa.material_override.emission = Color(cor)
	placa.material_override.emission_energy_multiplier = 1.4
	placa.position = pos
	add_child(placa)
	return placa

func grade():
	for lado in [-1,1]:
		muro(Vector3(3.12*lado,0,.06),3.76,6)
		muro(Vector3(3.12*lado,0,-.34),3.76,6,PI)
		muro(Vector3(.97*lado,2.48,.06),.68,1.6)
		muro(Vector3(.97*lado,2.48,-.34),.68,1.6,PI)
	muro(Vector3(0,4,.06),2.6,2.)
	muro(Vector3(0,4,-.34),2.6,2.,PI)
	porta = Node3D.new()
	porta.name = "Dobradica"
	porta.position = Vector3(-1.22,0,-.335)
	add_child(porta)
	peca("porta-cela",Vector3.ZERO,1.21).reparent(porta)
	peca("janela",Vector3(0,2.47,-.15),.95)
	p.caixa(Vector3(0,2.53,-.13),Vector3(2.92,.17,.89),"b09276",.034)
	p.caixa(Vector3(0,2.68,-.08),Vector3(1.03,.22,.93),"918076",.025)
	p.camada = -1
	p.caixa(Vector3(1.13,2.69,-.61),Vector3(3.45,.19,.59),"925633",.035)
	for x in [1.49,2.39]:
		p.viga(Vector3(x,2.61,-.8),Vector3(x,2.06,-.34),.14,"703821")
	p.juntar(self,"Batente")
	for i in 6:
		p.caixa(Vector3(-.96,.28+.37*i,.385),Vector3(.49,.095,.15),"d3a65b",.025)
	p.juntar(self,"Degraus").reparent(porta)
	peca("gancho",Vector3(2.48,3.06,-.474),2.65,PI)
	chave = peca("chave",Vector3(2.48,2.847,-.565),2.96,PI)
	halo = luz(Vector3(2.48,3.12,-.93),"ffcf42",1.3,1.6)
	arandela(Vector3(-2.02,1.66,.08),0.)
	peca("brasao",Vector3(2.09,2.44,.17),.82)
	p.caixa(Vector3(1.96,.37,1.08),Vector3(.85,.14,.52),"8e572f",.055)
	for x in [-.3,.3]:
		for z in [-.2,.2]:
			p.caixa(Vector3(1.96+x,.17,1.08+z),Vector3(.12,.34,.12),"653726",.022)
	p.juntar(self,"Banco")

# Mesmo fogo da lanterna usado na lembrança da oficina do capítulo 11.
func _chamas():
	var fogo = find_child("Chamas",true,false) as MeshInstance3D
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

func oficina():
	piso(10.,-9.6,0.)
	muro(Vector3(-5,0,-4.8),9.6,6.6,PI/2)
	muro(Vector3(5,0,-4.8),9.6,6.6,-PI/2)
	muro(Vector3(-1.25,0,-9.6),7.5,6.6)
	muro(Vector3(4.87,0,-9.6),.26,6.6)
	muro(Vector3(3.65,3.5,-9.6),2.31,3.1)
	p.caixa(Vector3(0,6.49,-4.8),Vector3(10,.27,9.6),"575466")
	p.caixa(Vector3(3.6,.24,-9.6),Vector3(2.26,.48,.65),"ae9277",.06)
	p.local(X*3.62)
	arco(-9.57,1.16,2.36)
	p.volta()
	for x in [-4.6,4.6]:
		for z in [-2.4,-7.1]:
			arandela(Vector3(x-signf(x)*.32,2.77 if z< -6 else 1.9,z),-signf(x)*PI/2)
			p.caixa(Vector3(x,2.99,z),Vector3(.61,6,.72),"85797c",.067)
	p.juntar(self,"Masmorra")
	p.camada = -1
	var origem = Vector3(1.77,0,-5.887)
	p.local(origem)
	p.fornalha(self)
	_chamas()
	p.ferramentas(true,Vector3(-6.,.39,1.71),-.55)
	p.juntar(self,"OficioDoPai")
	p.volta()
	p.caixa(Vector3(-1.05,4.98,-8.61),Vector3(1.13,3.18,1.),"8f6755",.052)
	p.caixa(Vector3(.8,2.15,-9.33),Vector3(2.38,.29,.37),"7c4328",.035)
	p.caixa(Vector3(-2.92,.72,-5.98),Vector3(1.48,.15,.82),"945933",.033)
	for dx in [-.55,.55]:
		for dz in [-.29,.29]:
			p.caixa(Vector3(-2.92+dx,.336,-5.98+dz),Vector3(.139,.677,.139),"653723",.02)
	p.juntar(self,"Bancada")
	peca("caixa-ferramentas",Vector3(-3.29,.795,-5.99),1.25,.25)
	martelo = Node3D.new()
	martelo.name = "Martelo"
	add_child(martelo)
	var malho = MeshInstance3D.new()
	malho.mesh = preload("117.res")
	# Eixo do cabo em +Z. Conservar a pega na origem e o alcance da batida.
	var giro = Basis(Vector3.RIGHT,PI/2)*Basis(Vector3.BACK,-.64)
	malho.transform = Transform3D(giro,Vector3(-.144,0,.001)).scaled(Vector3(.513,.846,.85))
	martelo.add_child(malho)
	brilho = luz(Vector3(-.05,1.35,-6.69),"ff9930",1.7,.0)
	# O céu pintado das ilhas e o mesmo mar visto da fortaleza do capítulo 12.
	ceu.mesh = QuadMesh.new()
	ceu.mesh.size = Vector2(2,2)
	ceu.material_override = ShaderMaterial.new()
	ceu.material_override.shader = preload("res://world/painted/starting_island/skydome.gdshader")
	for k in ["uCloudTex","uNoiseTex","uDabTex"]:
		ceu.material_override.set_shader_parameter(k,load("res://world/painted/"+k+".res"))
	ceu.material_override.set_shader_parameter("hora",.16)
	ceu.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ceu)
	RenderingServer.instance_set_ignore_culling(ceu.get_instance(),true)
	var mar = MeshInstance3D.new()
	mar.mesh = PlaneMesh.new()
	mar.mesh.size = Vector2(300,300)
	mar.position = Vector3(0,-4,0)
	mar.mesh.subdivide_width = 112
	mar.mesh.subdivide_depth = 112
	mar.material_override = ShaderMaterial.new()
	mar.material_override.shader = preload("res://world/painted/fortress/sea.gdshader")
	mar.material_override.set_shader_parameter("pincel",preload("res://world/painted/uDabTex.res"))
	mar.material_override.set_shader_parameter("ruido",preload("res://world/painted/uNoiseTex.res"))
	mar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mar)

func sombra(ator,largura,prof):
	if not tinta_sombra.albedo_texture:
		var tex = GradientTexture2D.new()
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(.5,.5)
		tex.fill_to = Vector2(.5,0.)
		tex.gradient = Gradient.new()
		tex.gradient.colors = PackedColorArray([Color(.065,.037,.087,.58),Color(.08,.05,.11,0)])
		tinta_sombra.albedo_texture = tex
		tinta_sombra.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		tinta_sombra.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mancha = MeshInstance3D.new()
	mancha.mesh = PlaneMesh.new()
	mancha.mesh.size = Vector2(largura,prof)
	mancha.material_override = tinta_sombra
	mancha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mancha)
	sombras[ator] = mancha

func montar(lente):
	p.rng.seed = 1313
	iluminar(lente)
	corredor()
	grade()
	oficina()

func _process(_dt):
	var t = Time.get_ticks_msec()*.002
	ceu.material_override.set_shader_parameter("uTime",t*.5)
	for a in sombras:
		var y = 2.788 if a.position.y>2.76 and a.position.z<-.4 else 0.
		sombras[a].visible = a.visible and absf(a.position.y-y)<.15
		sombras[a].position = Vector3(a.position.x,y+.006,a.position.z)
	for i in lampadas.size():
		lampadas[i].light_energy = 1.85+.09*sin(i+t)+.06*cos(3*t+i)
	halo.light_energy = 1.01+.32*sin(2*t)
