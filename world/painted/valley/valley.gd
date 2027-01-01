# Portado de Shadeland, Copyright (c) 2026 Shikhar, licenca MIT
extends "res://world/painted/island_base.gd"

var sonho := false
var clima := preload("res://world/painted/valley/weather.gd").new()

const DADOS = DIR+"valley/"
var mico: Companheiro
var _texturas := {}
var _materiais := {}
var solo = preload("res://world/painted/valley/riverbed.gd").new()
var fauna = preload("res://world/painted/valley/animals.gd").new()

func altura(x: float,z: float) -> float:
	return solo.face(x,z)

func _material(nome: String) -> ShaderMaterial:
	if _materiais.has(nome): return _materiais[nome].duplicate()
	var mat := ShaderMaterial.new()
	var arquivo: String = preload("res://art/shader_names.gd").FILES.get(nome,nome)+".gdshader"
	var origem := LOCAL if ResourceLoader.exists(LOCAL+arquivo) else DIR
	if nome in ["chao","rio"]: origem = DADOS
	if nome in ["palma","erva","copa","pedra"]:
		var fonte = load((DIR+"plants/" if nome=="copa" else LOCAL)+arquivo)
		var shader := Shader.new()
		var codigo: String=fonte.code
		if nome=="palma":
			# Cicadaceas de caule curto. Conservar a envergadura das folhas.
			codigo=codigo.replace("vGeo=giro*NORMAL;","if(uHead.y>.48){vec3 o=MODEL_MATRIX[3].xyz; vPos.y=o.y+(vPos.y-o.y)*.55; vPos.xz-=giro[0].xz*uHead.x*s*.56*clamp((vPos.y-o.y)/(.55*uHead.y*s),0.,1.);} vGeo=giro*NORMAL;")
		shader.code=codigo.replace(LOCAL+"island.gdshaderinc",DADOS+"valley.gdshaderinc").replace(DIR+"island.gdshaderinc",DADOS+"valley.gdshaderinc")
		mat.shader=shader
	else: mat.shader = load(origem+arquivo)
	for campo in mat.shader.get_shader_uniform_list():
		var k: String = campo.name
		if k.begins_with("u") and k.ends_with("Tex"):
			if not _texturas.has(k):
				for pasta in [DADOS,LOCAL,DIR,DIR+"plants/"]:
					if ResourceLoader.exists(pasta+k+".res"):
						_texturas[k] = load(pasta+k+".res")
						break
			if _texturas.has(k): mat.set_shader_parameter(k, _texturas[k])
	_materiais[nome]=mat
	return mat


func _agua_doce():
	rio = _material("rio")
	var agua := MeshInstance3D.new()
	agua.mesh = load(DADOS+"rio.res")
	agua.material_override = rio
	agua.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(agua)
	var nevoa := MeshInstance3D.new()
	var tela := QuadMesh.new()
	tela.size = Vector2(5.,3.)
	var vapor := ShaderMaterial.new()
	vapor.shader = load(DIR+"dreams/data/"+"mist.gdshader")
	vapor.set_shader_parameter("tinta",rio.get_shader_parameter("uNoiseTex"))
	tela.material = vapor
	nevoa.mesh = tela
	nevoa.position = Vector3(15,2.3,-28.65)
	nevoa.extra_cull_margin = 6.
	nevoa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(nevoa)
	var spray := MultiMeshInstance3D.new()
	var gotas := MultiMesh.new()
	gotas.transform_format = MultiMesh.TRANSFORM_3D
	var gota := QuadMesh.new()
	gota.size = Vector2(.055,.085)
	var reflexo := ShaderMaterial.new()
	reflexo.shader = load(DIR+"dreams/data/"+"drops.gdshader")
	gota.material = reflexo
	gotas.mesh = gota
	gotas.instance_count = 176
	for i in gotas.instance_count: gotas.set_instance_transform(i,Transform3D.IDENTITY)
	gotas.custom_aabb = AABB(Vector3(-6,-1,-5),Vector3(12,6,9))
	spray.multimesh = gotas
	spray.position = Vector3(15,1.84,-28.65)
	spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(spray)

func _passeio() -> void:
	_luz()
	sol_exterior = find_children("*","DirectionalLight3D",false,false)[0]
	menino = Jogador.new()
	menino.name = "Menino"
	menino.add_child(JOGO._capsula(.24,1.2))
	menino.add_to_group(&"jogador")
	menino.nivel_agua = 0.
	menino.profundidade_nado = .72
	menino.altura_peito = .8
	menino.velocidade_andar = 2.6
	menino.velocidade_correr = 5.6
	menino.velocidade_planar_horizontal = 6.
	menino.velocidade_salto = 8.2
	menino.gravidade = 22.
	menino.floor_snap_length = .22
	menino.collision_mask |= 2
	if not sonho: JOGO.veste(menino,"res://characters/menino.glb",Color(.87,.55,.40),.65,1.39)
	menino.position = marcas.inicio.position+Vector3.UP*.1
	add_child(menino)
	camera = CameraOrbital.new()
	camera.alvo = menino
	camera.deslocamento_alvo = Vector3(0,.95,0)
	camera.distancia_base = 2.5
	camera.distancia_min = 1.8
	if sonho:
		camera.distancia_base = 3.48
		camera.distancia_extra_correr = .47
		camera.distancia_min = 2.1
		camera.distancia_max = 5.4
		camera.deslocamento_alvo = Vector3(0,.84,0)
		camera.inclinacao_padrao_graus = -21.
		camera.atraso_alinhar = 5.4
	add_child(camera)
	camera._guinada = 0.
	menino.angulo_frente = camera._guinada
	menino.corpo.rotation.y = camera._guinada
	camera.teletransportar()
	menino.referencia_camera = camera.camera
	camera.camera.environment = ar_livre
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if sonho:
		menino.referencia_camera = camera
		menino.atraso_planar = 9999.
		menino.velocidade_andar = 1.48
		menino.velocidade_correr = 3.19
		menino.velocidade_salto = 5.2
		menino.profundidade_nado = .55
		menino.altura_peito = .54
		menino.altura_degrau = .23
		camera.camera.fov = 62.
		return
	mico=Companheiro.new()
	mico.name="Mico"
	mico.add_child(JOGO._capsula(.16,.6))
	mico.jogador=menino
	mico.encaixe_costas=JOGO._encaixe(menino.get_node("Corpo"),&"peito",Vector3(0,.63,.19))
	mico.altura_quadril=.22
	mico.velocidade_andar=2.6
	mico.velocidade_correr=6.4
	mico.velocidade_passear=1.1
	mico.distancia_lado=.9
	mico.distancia_atras=.5
	mico.velocidade_salto=7.6
	mico.gravidade=22
	JOGO.veste(mico,"res://characters/mico.glb",Color(.42,.28,.27),.21,.45)
	mico.position=menino.position+Vector3(.58,.1,.32)
	add_child(mico)
	mico.camera=camera.camera
	camera.braco.add_excluded_object(mico.get_rid())


# Curvas de sky/time_of_day.gd para o passeio independente do Porto.
func hora(h: float):
	h = clampf(h,0.,2.)

	var tarde := smoothstep(0.,1.,h)
	var noite := smoothstep(1.,2.,h)
	iluminar(Color.WHITE.lerp(Color("ffce99"),tarde).lerp(Color("586fbb"),noite),
		Color.WHITE.lerp(Color("deabb0"),tarde).lerp(Color("597ac3"),noite),
		Color.WHITE.lerp(Color("ffc18c"),tarde).lerp(Color("415e97"),noite),h)
	sol_exterior.basis = Basis.from_euler(Vector3(-54,-132,0)*PI/180.).slerp(Basis.from_euler(Vector3(-.24,3.02,0)),tarde).slerp(Basis.from_euler(Vector3(-.42,-3.097,0)),noite)
	sol_exterior.light_color = Color("fff3dc").lerp(Color("ffc58d"),tarde).lerp(Color("91baff"),noite)
	sol_exterior.light_energy = lerpf(lerpf(.92,1.02,tarde),.42,noite)
	sol_exterior.shadow_opacity = 1.-smoothstep(1.46,2.,h)
	sol_exterior.shadow_enabled = h<2.
	if not sonho: menino.get_node("Corpo").material.set_shader_parameter("rebote",noite)

func _process(dt):
	super(dt)
	if not menino: return

	for param in ["uTime","uCamPos","uCamFwd","uFocus","uScreen"]:
		rio.set_shader_parameter(param,chao.get_shader_parameter(param))
	# Manter a tela do céu à frente da câmera, inclusive olhando para leste.
	var vista := get_viewport().get_camera_3d()
	if vista:
		ar_livre.fog_density=(.0026+.021*clima.temporal)*(1.-smoothstep(26.,50.,vista.global_position.y))
		firmamento.global_transform = vista.global_transform.translated_local(Vector3(0,0,-8))
	for mat in folhagem:
		for chave in ["uTime","uCamPos","uCamFwd","uFocus","uScreen"]:
			mat.set_shader_parameter(chave,chao.get_shader_parameter(chave))

func _ready():
	process_priority=100
	msaa_anterior=get_viewport().msaa_3d
	mouse_anterior=Input.mouse_mode
	get_viewport().msaa_3d=Viewport.MSAA_DISABLED
	var base=load(DADOS+"relevo.res").instantiate()
	solo.leste=base.get_meta("x")
	solo.sul=base.get_meta("z")
	solo.cotas=base.get_meta("y")
	add_child(base)
	# Vale fechado. Sem ondas de arrebentacao nem sombras da vila na margem.
	for k in ["uRunTex","uObjTex","uShoreTex","uRockTex"]:
		var mapa:=Image.create(2,2,false,Image.FORMAT_RGBAH)
		mapa.fill(Color(-10.,0.,0.,.66) if k=="uShoreTex" else Color(0,0,0,0))
		_texturas[k]=ImageTexture.create_from_image(mapa)
	chao=_material("chao")
	base.get_node("Margens").material_override=chao
	mar=_material("mar")
	_detalhes()
	if not sonho: RenderingServer.instance_set_ignore_culling(firmamento.get_instance(),true)
	firmamento.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	_agua_doce()
	_serra()
	var casca=_tinta('casca')
	for t in base.get_children():
		if t.name.begins_with('Tronco'):t.material_override=casca
	var pontos = {"inicio":Vector2(0,24.9),"poca":Vector2(0,23),"fetos":Vector2(0,18),"plato":Vector2(-.5,13),"lama":Vector2(-2,6),"troncos":Vector2.ZERO,"pasto":Vector2(3.8,-11),"chuva":Vector2(5,-16),"clareira":Vector2(6,-22.958),"mae":Vector2(6,-27),"queda":Vector2(15,-26.8)}
	for k in pontos:
		var m:=Marker3D.new()
		m.name=k
		m.position=solo.ponto(pontos[k])
		add_child(m)
		marcas[k]=m
	_passeio()
	fauna.montar(self,menino,solo)
	preload("res://world/painted/valley/forest.gd").new().montar(self)
	_margem()
	if sonho:
		fauna.filhote(menino)
		clima.montar(self)
		chao.set_shader_parameter("apagou",0.)
	hora(.39)
	ar_livre.fog_enabled=true
	ar_livre.fog_light_color=Color("ffefcb")
	ar_livre.fog_density=.0026
	ar_livre.fog_sky_affect=.1
	if sonho and DisplayServer.get_name() != "headless":
		# Preparar o brilho da chuva no primeiro desenho, ainda com intensidade zero.
		await RenderingServer.frame_pre_draw
		var brilho := ar_livre.glow_enabled
		ar_livre.glow_enabled = true
		await RenderingServer.frame_post_draw
		ar_livre.glow_enabled = brilho

func _physics_process(dt):
	if not menino:return
	fauna.atualizar(menino.position,dt)

func _serra():
	var s:=SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 17:
		var cone:=j==0
		var ang:=j*TAU/16.
		var centro:=Vector3(-10,0,-74) if cone else Vector3(69*cos(ang),0,67*sin(ang))
		var h:=37. if cone else 18.+8.*sin(j*3.48)
		var largura:=37. if cone else 30.
		var inicio:=j*21*81
		for k in 21:
			var u:=k/20.
			for i in 81:
				var a:=i*TAU/80.
				var r:=largura*(.158+.95*pow(1.-u,1.48))
				var crista:=sin(7.*a+j)+.64*cos(13.*a+u*3.)+.43*sin(19.*a-u*4.)
				r*=1.+.117*crista
				var y:=lerpf(-6.,h,u)+crista*(.17 if cone else 1.65)
				s.add_vertex(centro+Vector3(r*cos(a),y,r*sin(a)))
				if i>0 and k>0:
					var f:=inicio+k*81+i
					for b in [f-82,f-81,f,f,f-1,f-82]:s.add_index(b)
	var montes:=MeshInstance3D.new()
	montes.mesh=s.commit()
	montes.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	montes.material_override=_tinta("serra")
	add_child(montes)

func _tinta(nome: String):
	var m:=ShaderMaterial.new()
	m.shader=load(DADOS+preload("res://art/shader_names.gd").FILES.get(nome,nome)+".gdshader")
	m.set_shader_parameter("tinta",chao.get_shader_parameter("uDabTex"))
	return m


func _margem() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 210
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 78:
		var a := rng.randf_range(0,TAU)
		var d := Vector2(cos(a)/.71,sin(a)/.92)
		var q := Vector2(0,23)+d*rng.randf_range(.86,1.18)
		var p := Vector3(q.x,altura(q.x,q.y),q.y)
		if i<52:
			var pedra_local := SphereMesh.new()
			pedra_local.radial_segments=7
			pedra_local.rings=3
			var r := rng.randf_range(.038,.19)
			var m := MeshInstance3D.new()
			m.mesh=pedra_local
			m.position=p
			m.scale=Vector3(r,.37*r,r*.68)
			m.rotation.y=a
			var mat := StandardMaterial3D.new()
			mat.albedo_color=Color("694938").lerp(Color("cba879"),rng.randf())
			m.material_override=mat
			add_child(m)
		elif p.y>1.18 and absf(p.x)>.54:
			for k in 11:
				var b := Vector3.RIGHT.rotated(Vector3.UP,rng.randf_range(0,TAU))
				var raiz := p+b*rng.randf_range(.01,.08)-Vector3.UP*.016
				var l := b.cross(Vector3.UP)*.013
				for vertice: Vector3 in [raiz-l,raiz+l,raiz+b*.076+Vector3.UP*rng.randf_range(.09,.25)]:
					s.set_color(Color("65762a") if vertice.y<p.y else Color("c6d458"))
					s.add_vertex(vertice)
	s.generate_normals()
	var capim := MeshInstance3D.new()
	capim.mesh=s.commit()
	var verde := StandardMaterial3D.new()
	verde.vertex_color_use_as_albedo=true
	verde.cull_mode=BaseMaterial3D.CULL_DISABLED
	capim.material_override=verde
	add_child(capim)
