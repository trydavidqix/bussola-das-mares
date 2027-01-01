extends "res://world/village/painter.gd"
var jogo
var carro: Node3D
var rodas: Array[Node3D] = []
var grade: Node3D
var corrente: Node3D
var telhas: Node3D
var topo: CollisionShape3D
var corpo := StaticBody3D.new()
var plantas: ShaderMaterial
var pedras: ShaderMaterial
var roldana: Node3D
var colunas := {}
var ocultar: Array[Node3D] = []
var haste: Node3D
const CARRO := Vector3(6,2.4,-6)
const TELHA := Vector3(0,4.8,-10)

func altura(p: Vector3) -> float:
	if p.z<=-6.:
		if p.z< -8.5 and p.z>=-11.5:
			if absf(p.x)<=2. and not topo.disabled: return 4.8
			if p.x< -2. and p.x> -7.: return 2.4+(p.x+7.)*.48
		return 2.4
	if absf(absf(p.x)-6.)<1.32: return maxf(0.,-.4*p.z)
	return 0.

func bloco(p: Vector3,tam: Vector3,b:=Basis.IDENTITY) -> CollisionShape3D:
	var c := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = tam
	c.shape = box
	c.transform = Transform3D(b,p-b.y*tam.y*.5)
	corpo.add_child(c)
	return c

func montar(j: Node3D) -> void:
	jogo = j
	rng.seed = 108
	torto = 0.
	j.add_child(corpo)
	_paisagem()
	bloco(Vector3(0,0,2),Vector3(19,2,16))
	bloco(Vector3(0,2.4,-9),Vector3(19,4,6))
	for lado in [-1,1]:
		bloco(Vector3(6*lado,1.2,-3),Vector3(2.64,.35,6.462),Basis(X,atan(.4)))
	bloco(Vector3(-4.5,3.6,-10),Vector3(5.546,.36,3),Basis(Z,atan(.48)))
	topo = bloco(TELHA,Vector3(4,2.42,3))
	# Lajes desencontradas, terra entre as pedras e trilha de grama nas bordas.
	camada = 1
	caixa(Vector3(0,-1.03,2),Vector3(19,1.98,16),"927860")
	for i in 23:
		var z := 9.65-i*.70
		var x := -9.5
		while x<9.47:
			var l := minf(9.5-x,rng.randf_range(.76,1.57))
			camada = 4
			var c := sorte(PISO)
			if absf(x+l*.5)>7.1 or z>8.6 or absf(x+3.)<1.3 and z>2.: c = sorte(["97a34c","bdba58","8d9b40"])
			caixa(Vector3(x+l*.5,-.106+rng.randf_range(-.008,.003),z),Vector3(l-.012,.204,.69),c,.027)
			x += l
	for i in 340:
		var pos := Vector3(rng.randf_range(-9.,9.),.003,rng.randf_range(-5.,9.))
		var r := rng.randf_range(.018,.075)
		bola(pos,Vector3(r,.25*r,r*.69),sorte(ROCHA),5)
	juntar(j,"Calçada")
	camada = 1
	caixa(Vector3(0,.15,-9.12),Vector3(18.86,4.,5.72),ROCHA[3])
	for i in 6:
		for k in 16:
			var x := -9.+1.2*k
			caixa(Vector3(x,2.2,-6.5-i),Vector3(1.19,.385,.99),sorte(ROCHA),.046)
			caixa(Vector3(x,.185+.37*i,-6.17),Vector3(1.194,.367,.39),sorte(ROCHA),.027)
	for i in 15:
		for superior in [false,true]:
			var h := (i+.5)*.16+rng.randf_range(-.022,.022)
			var largura := 3. if superior else 2.61
			var x := 0.
			while x<largura-.01:
				var pedra := rng.randf_range(.56,1.39)
				if largura-x-pedra<.42: pedra = largura-x
				var meio := x+pedra*.5-largura*.5
				var altura_bloco := h+rng.randf_range(-.009,.009)
				var prof := rng.randf_range(.397,.432)
				var centro := Vector3(-6.+meio,altura_bloco*.5,-.2-i*.4)
				var tam := Vector3(pedra-.007,altura_bloco,prof)
				if superior:
					centro = Vector3(-6.833+i/3.,2.4+altura_bloco*.5,-10.+meio)
					tam = Vector3(prof-.064,altura_bloco,pedra-.007)
				caixa(centro,tam,sorte(ROCHA),rng.randf_range(.016,.039))
				x += pedra
	_heras()
	for i in 20:
		caixa(Vector3(i-9.5,2.62,-11.83),Vector3(.989,.44,.51),sorte(ROCHA),.04)
		if i%2: caixa(Vector3(i-9.5,3.08,-11.83),Vector3(.85,.51,.55),sorte(ROCHA),.065)
	juntar(j,"Fortaleza")
	for x in [-8.7,-3.9,3.9,8.7]:
		for i in range(6 if absf(x)>5 else 3):
			caixa(Vector3(x,2.67+i*.54,-7.8),Vector3(.93,.53,.88),sorte(ROCHA),.06)
		for i in 2: caixa(Vector3(x,.24+i*.48,-5.7),Vector3(1.14,.47,.77),sorte(ROCHA),.04)
		colunas[juntar(j,"Torre")] = Vector3(x,3.8,-7.8)
	camada = -1
	for i in 20:
		local(Vector3(6,.06+.12*i,-.15-.3*i),Basis(X,atan(.4)))
		caixa(-Y*.083,Vector3(2.62,.16,.315),sorte([P,MEL,"b7794c"]),.012)
		for x in [-1.03,1.03]: bola(X*x,Vector3(.029,.013,.029),FERRO)
		volta()
	for x in [4.8,7.2]:
		viga(Vector3(x,-.1,0),Vector3(x,2.28,-6),.21,ESC)
		for i in 3: caixa(Vector3(x,.38*i+.34,-2*i-1),Vector3(.2,.8*i+.75,.2),P)
	juntar(j,"Rampa")
	for x in [-1.83,1.83]:
		for z in [-11.23,-8.77]:
			pilar(Vector3(x,2.35,z),2.29,.21)
			viga(Vector3(x,3.7,z),Vector3(x*.52,4.55,z),.14,P)
			colunas[juntar(j,"Pilar")] = Vector3(x,3.5,z)
	for x in [-3.,3.]:
		pilar(Vector3(x,2.36,-6.43),2.42)
		viga(Vector3(x,3.88,-6.43),Vector3(x*.67,4.68,-6.43),.14,P)
		viga(Vector3(x,4.7,-6.43),Vector3(x*.62,4.66,-8.89),.2,ESC)
		colunas[juntar(j,"Andaimes")] = Vector3(x,3.75,-6.43)
	for i in 12:
		caixa(Vector3(9.56+i*.36,-.093,-2),Vector3(.34,.18,2.44),P)
	for z in [-3.15,-.85]: viga(Vector3(9.,-.22,z),Vector3(13.8,-.22,z),.23,ESC)
	juntar(j,"Ponte")
	bloco(Vector3(11.45,0,-2),Vector3(4.,.23,2.44))
	for k in 9:
		for i in 16:
			telha(Vector3(-1.94+i*.26,-.048,-1.55+k*.345),Vector3(-1.94+i*.26,-.092,-1.16+k*.345),.142,sorte(BARRO))
	caixa(-Y*.205,Vector3(4.16,.19,3.18),P)
	telhas = juntar(j,"Cobertura")
	telhas.position = TELHA
	for x in [-8.7,8.7,-4.,4.]:
		var b := Vector3(x,3.9,-7.8)
		tubo(b,b+Y*3.1,.055,P)
		bola(b+Y*3.1,Vector3.ONE*.105,OURO)
		_bandeira(b+Vector3(.97,2.46,0))
	for x in [-8.8,8.8]:
		for z in [3.,8.]:
			pilar(Vector3(x,0,z),2.45)
			lampiao(Vector3(x,2.45,z))
	for i in 55:
		var x := rng.randf_range(-9.,9.)
		var z := rng.randf_range(-5.,9.)
		if absf(x)>7.5 or z>8.4 or absf(x+3.)<1.2 and z>2: flor(Vector3(x,0,z))
	juntar(j,"Sinais")
	_portao()
	_carro()
	argola(O,.099,.027,FERRO)
	tubo(-Y*.085,-Y*.56,.027,OURO)
	tubo(-Y*.56-X*.34,-Y*.56+X*.34,.046,P)
	for x in [-.3,.3]: bola(-Y*.56+X*x,Vector3.ONE*.065,OURO)
	roldana = juntar(j,"Roldana")
	roldana.hide()
	j.corda = j._cabo(Vector3(-3,4.8,-6.45),Vector3(-2,1.64,5),.041,"")
	j.verga = j._cabo(Vector3(-3.6,4.8,-6.43),Vector3(3.6,4.8,-6.43),.15,"")
	j._cabo(Vector3(3,4.8,-6.43),Vector3(8.7,3.6,-2.),.04,"")
	tubo(Vector3(-2,0,5),Vector3(-2,1.75,5),.086,P)
	for i in 4: argola(Vector3(-2,1.55+i*.04,5),.104,.022,OURO)
	haste = juntar(j,"Ancoragem")
	for i in 12:
		local(O,Basis(Z,i*TAU/12.))
		tubo(Y*.21,Y*(.44 if i%2 else .56),.06,OURO,5,.004)
		volta()
	bola(O,Vector3(.26,.26,.08),OURO,18)
	argola(Z*.052,.214,.026,CAL,24)
	bola(Z*.093,Vector3(.135,.135,.052),"ffdc83")
	j.cristal = juntar(j,"Sol")

func _heras() -> void:
	for centro in [-8.2,-4.1,-2.8,1.38,4.14,7.8]:
		for i in 18:
			var p := Vector3(centro+rng.randf_range(-.86,.86),rng.randf_range(.08,2.14),-5.967)
			bola(p,Vector3(rng.randf_range(.055,.32),rng.randf_range(.026,.087),.014),sorte(["796b58","837558","948364"]),6)
		for i in 7:
			var p := Vector3(centro+rng.randf_range(-.68,.68),2.42,-5.944)
			for k in rng.randi_range(3,19):
				var q := p+Vector3(rng.randf_range(-.062,.062),-.105,0)
				tubo(p,q,.009,"62622b",4)
				for lado in [-1,1]:
					var l := rng.randf_range(.048,.119)
					var ponta := q+Vector3(l*lado,-1.37*l,.036)
					var meio := (q+ponta)*.5+Z*.022
					var c := sorte(["5d792f","819638","a2ad48","3f682e"])
					dupla([q,q+Vector3(l*lado,-.21*l,.014),ponta,meio],c)
					dupla([q,meio,ponta,q+Vector3(-.18*l*lado,-.76*l,.014)],c)
				p = q

func _portao() -> void:
	for z in [-3.88,-.12]:
		for i in 8: caixa(Vector3(8.92,.26+i*.52,z),Vector3(.96,.51,1.02),sorte(ROCHA),.055)
		bloco(Vector3(8.92,4.16,z),Vector3(.95,4.16,1.))
		lampiao(Vector3(8.92,4.16,z))
	caixa(Vector3(8.92,3.69,-2),Vector3(.93,.43,3.3),ROCHA[1],.047)
	juntar(jogo,"Arco")
	for i in 11:
		var z := -3.32+i*.264
		caixa(Vector3(8.95,1.8,z),Vector3(.097,3.55,.085),FERRO,.012)
		tubo(Vector3(8.95,.28,z),Vector3(8.95,-.04,z),.104,FERRO,6,.007)
	for h in [.48,1.84,3.25]:
		caixa(Vector3(8.89,h,-2),Vector3(.135,.14,3.36),FERRO)
		for i in 6: bola(Vector3(8.81,h,-3.32+i*.528),Vector3.ONE*.041,OURO)
	grade = juntar(jogo,"Grade")
	grade.create_trimesh_collision()
	for i in 23:
		local(Vector3(8.63,.98+.0038*(i-11)**2,-3.54+i*.14),PI*.5 if i%2 else .86)
		argola(O,.099,.022,"605764")
		volta()
	caixa(Vector3(8.55,.88,-2),Vector3(.24,.34,.33),OURO,.05)
	corrente = juntar(jogo,"Tranca")

func _carro() -> void:
	for i in 6:
		caixa(Vector3(i*.21-.525,.52,0),Vector3(.201,.12,1.82),P)
	for s in [-1,1]:
		for i in 3: caixa(Vector3(.61*s,.68+i*.185,0),Vector3(.09,.17,1.87),MEL,.017)
		for z in [-.79,.79]: caixa(Vector3(.674*s,.77,z),Vector3(.075,.79,.092),FERRO)
		viga(Vector3(.42*s,.42,-.75),Vector3(.42*s,.58,1.7),.106,ESC)
	for z in [-.44,.44]: barril(Vector3(0,.58,z),.81)
	carro = juntar(jogo,"Carroça")
	var casco := StaticBody3D.new()
	carro.add_child(casco)
	casco.shape_owner_add_shape(casco.create_shape_owner(casco), (carro as MeshInstance3D).mesh.create_trimesh_shape())
	# A quebra esconde o carro. Na nova tentativa o mesmo corpo volta a bloquear.
	carro.visibility_changed.connect(func(): casco.collision_layer = 1 if carro.visible else 0)
	for s in [-1,1]:
		argola(O,.415,.066,ESC,24)
		argola(O,.473,.019,FERRO,24)
		for i in 10: tubo(O,Y.rotated(Z,i*TAU/10.)*.414,.029,MEL)
		tubo(-Z*.116,Z*.116,.11,OURO)
		var roda := juntar(carro,"Roda")
		roda.position = Vector3(s*.758,.49,0)
		roda.rotation.y = PI*.5
		rodas.append(roda)

func _bandeira(p: Vector3) -> void:
	var pano := PlaneMesh.new()
	pano.orientation = PlaneMesh.FACE_Z
	pano.size = Vector2(1.96,1.04)
	pano.subdivide_width = 28
	pano.subdivide_depth = 8
	var m := MeshInstance3D.new()
	m.mesh = pano
	var tinta := ShaderMaterial.new()
	tinta.shader = preload("wind.gdshader")
	m.material_override = tinta
	jogo.add_child(m)
	ocultar.append(m)
	m.position = p

func _paisagem() -> void:
	var mare = jogo.mare
	mare.position.y = -14.
	mare.agua.shader = preload("ocean.gdshader")
	mare.alto.set_shader_parameter("hora",.86)
	mare.sol.look_at_from_position(Vector3(-18,17,-12),O)
	mare.sol.light_energy = 1.07
	mare.ambiente.ambient_light_color = Color("ffe1da")
	mare.ambiente.ambient_light_energy = .64
	mare.ambiente.fog_light_color = Color("f6ceaf")
	mare.ambiente.fog_density = .002
	mare.ambiente.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	mare.ambiente.tonemap_exposure = 1.
	var ilha := preload("res://world/painted/starting_island/island.gd").new()
	var ceu := Shader.new()
	ceu.code = preload("res://world/painted/starting_island/skydome.gdshader").code.replace("unshaded;","unshaded, fog_disabled;").replace("ALBEDO=linearizar(c);","ALBEDO=mix(vec3(.84,.515,.342)+vec3(.16,.069,.021)*pow(max(0.,dot(dir,normalize(vec3(.88,0.,-.45)))),18.),linearizar(c),smoothstep(.0,.115,dir.y));")
	mare.alto.shader = ceu
	mare.alto.set_shader_parameter("uCloudTex",preload("res://world/painted/uCloudTex.res"))
	mare.alto.set_shader_parameter("uNoiseTex",preload("res://world/painted/uNoiseTex.res"))
	mare.alto.set_shader_parameter("hora",.89)
	plantas = ilha._material("erva")
	plantas.set_shader_parameter("alcance",42.)
	pedras = ilha._material("pedra")
	ilha.free()
	var rochas := []
	for i in 90:
		var a := i*TAU/90.
		var r := Vector3(cos(a),0,sin(a))
		var b := r*9.3/maxf(absf(r.x),absf(r.z))-Z
		rochas.append([b-Y*6.6,Vector3(4.,19.,4.),a])
	_arquipelago()
	for i in 165:
		var p := Vector3(rng.randf_range(-9.,9.),0,rng.randf_range(-5.,9.6))
		if absf(p.x)>7.9 or p.z>9. or p.z< -4.8 and absf(p.x)<4.:
			rochas.append([p,Vector3.ONE*rng.randf_range(.48,1.6),float(i)])
	for i in 8:
		var b := Vector3(19,0,-2)
		rochas.append([b+Vector3(sin(i)*3.,-4.1,cos(i)*4.),Vector3(10.,13.,9.),float(i)])
	_lote_natural(rochas,false)
	var ervas := []
	for i in 6800:
		var p := Vector3(rng.randf_range(-9.45,9.45),0,rng.randf_range(-5.9,9.9))
		var alta := absf(p.x+3.)<1.24 and p.z>2. and p.z<7.6
		if not alta and absf(p.x)<7.21 and p.z<8.63 and (p.z> -5.14 or absf(p.x)>4.): continue
		ervas.append([p,Vector3.ONE,rng.randf_range(.81,1.36) if alta else rng.randf_range(.12,.58)])
	_lote_natural(ervas,true)

func _arquipelago() -> void:
	var fonte := preload("res://world/painted/starting_island/rochas.res").instantiate()
	var lotes := [[],[],[],[],[],[],[]]
	var costa := RandomNumberGenerator.new()
	costa.seed = 391
	for i in 15:
		var az := TAU*(i+.22*sin(4.*i))/15.
		var eixo := Vector3(cos(az),0,sin(az))
		var centro := eixo*costa.randf_range(69.,151.)-Y*14.
		var alto := costa.randf_range(7.,23.)
		var raio := costa.randf_range(7.,19.)
		for k in 38:
			var u := costa.randf_range(-1.,1.)
			var v := costa.randf_range(-.53,.53)
			var h := alto*maxf(.08,1.-u*u-absf(v))*(.79+.2*sin(7.*u+i)+.09*cos(18.*u))
			var ponto := centro+raio*(eixo*v+eixo.cross(Y)*u)
			var escala := Vector3(raio*costa.randf_range(.17,.36),h*.87,raio*.29)
			var giro := Basis(Y,az+costa.randf_range(-.7,.7))
			var tom := Color(.56,.425,.354,.5).lerp(Color(.32,.33,.41,.4),costa.randf())
			lotes[k%6].append([Transform3D(giro.scaled_local(escala),ponto),tom])
			if k%3==0:
				lotes[6].append([Transform3D(giro.scaled_local(escala*Vector3(1.28,.32,1.26)),ponto+Y*h*.68),Color(.43,.535,.247,.5)])
	for i in lotes.size():
		var o := MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.mesh = fonte.get_child(i).multimesh.mesh
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.instance_count = lotes[i].size()
		for k in mm.instance_count:
			mm.set_instance_transform(k,lotes[i][k][0])
			mm.set_instance_custom_data(k,lotes[i][k][1])
		o.multimesh = mm
		o.material_override = pedras
		o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		jogo.add_child(o)
	fonte.free()

func _lote_natural(lista: Array,erva: bool) -> void:
	var fonte: Node3D = load("res://world/painted/"+("plants/erva" if erva else "rochas")+".res").instantiate()
	var mm := MultiMesh.new()
	mm.mesh = fonte.get_child(0).multimesh.mesh
	fonte.free()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.instance_count = lista.size()
	for i in lista.size():
		var d: Array = lista[i]
		mm.set_instance_transform(i,Transform3D(Basis(Y,0. if erva else d[2]).scaled_local(d[1]),d[0]))
		mm.set_instance_custom_data(i,Color(-d[2],rng.randf(),0.,0.) if erva else Color(.44+sin(i)*.08,.367,.33+rng.randf()*.12,rng.randf()))
		if d.size()>3: mm.set_instance_custom_data(i,Color(.33,.51,.23,.55))
	var o := MultiMeshInstance3D.new()
	o.multimesh = mm
	o.material_override = plantas if erva else pedras
	jogo.add_child(o)

func vento(cam: Camera3D,t: float) -> void:
	var f := -cam.basis.z
	var p := cam.position
	for m in [plantas,pedras]:
		m.set_shader_parameter("uCamPos",Vector4(p.x,p.y,p.z,0))
		m.set_shader_parameter("uCamFwd",Vector4(f.x,f.y,f.z,.5))
		m.set_shader_parameter("uTime",t)

func enquadrar(pos: Vector3,alvo: Vector3) -> Vector3:
	for m in colunas:
		var b: Vector3 = colunas[m]
		var q := Geometry3D.get_closest_point_to_segment(b,pos,alvo)
		m.visible = absf(q.y-b.y)>1.94 or (q-b).slide(Y).length()>(.96 if m.name.begins_with("Torre") else .58)
	for m in ocultar:
		m.visible = m.position.distance_to(Geometry3D.get_closest_point_to_segment(m.position,pos,alvo))>1.5
	for i in range(1,13):
		var p := alvo.lerp(pos,i/12.)
		if p.y<altura(p)+.42: pos.y = minf(pos.y+(altura(p)+.42-p.y)*12./i,7.8)
	haste.visible = pos.distance_to(Vector3(-2,1,5))>1.92
	return pos
