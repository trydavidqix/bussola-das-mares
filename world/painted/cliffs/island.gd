# Portado de Shadeland, Copyright (c) 2026 Shikhar, licenca MIT
extends "res://world/painted/island_base.gd"

const COSTA = DIR+"cliffs/"
const DADOS = COSTA+"data/"
var mico: Companheiro
var blocos: Array[MeshInstance3D] = []
var detalhe: PlaneMesh
var distante: PlaneMesh
var aerea := false
var _texturas: Dictionary = {}

func _ilha():
	chao = _material("chao")
	var imagem: Image = chao.get_shader_parameter("uHeightTex").get_image()
	imagem.convert(Image.FORMAT_RF)
	alturas = imagem.get_data().to_float32_array()
	var mapa := HeightMapShape3D.new()
	mapa.map_width = 1024
	mapa.map_depth = 1024
	mapa.map_data = alturas
	var corpo := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	forma.shape = mapa
	corpo.scale = Vector3(PASSO,1,PASSO)
	corpo.add_child(forma)
	add_child(corpo)
	# Blocos independentes para descartar o terreno fora da camera.
	detalhe = _plano(32,64,chao)
	for z in range(-240,241,32):
		for x in range(-240,241,32):
			var bloco := MeshInstance3D.new()
			bloco.mesh = detalhe
			bloco.position = Vector3(x,0,z)
			bloco.custom_aabb = AABB(Vector3(-17,-11,-17),Vector3(34,92,34))
			blocos.append(bloco)
			add_child(bloco)
	mar = _material("mar")
	var agua := MeshInstance3D.new()
	agua.name = "Mar"
	# No voo, a grade de 1/32 m precisa chegar à faixa do horizonte (3700 m).
	agua.mesh = _plano(400,400,mar)
	agua.material_override = mar
	agua.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	agua.custom_aabb = AABB(Vector3(-5000,-4,-5000),Vector3(10000,8,10000))
	add_child(agua)


func _material(nome: String) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	var arquivo: String = preload("res://art/shader_names.gd").FILES.get(nome,nome)+".gdshader"
	var origem := LOCAL if ResourceLoader.exists(LOCAL+arquivo) else DIR
	if nome in ["chao","erva","pedra"]: origem = DADOS
	mat.shader = load(origem+arquivo)
	if nome == "mar":
		var espuma := Shader.new()
		# O arco é abrigado. O mapa da arrebentação muda de direção
		# entre as duas margens e não serve para deslocar a malha aqui.
		var codigo := mat.shader.code.replace("vWorld = vec3(xz.x, y, xz.y);", """
  float abrigo = 1. - smoothstep(10.,23.,distance(xz,vec2(-194.,-5.)));
  float ondula = .021*sin(xz.x*2.1-uTime*1.6)+.012*sin(xz.y*3.1+xz.x+uTime*2.);
  vWorld = vec3(xz.x, mix(y,uWave.x+ondula,abrigo), xz.y);""")
		espuma.code = codigo.replace("// Foam: what it shades", """
  vec4 costao = textureLod(uRockTex, worldUV(p), 0.);
  float crista = bumps(p,.84,fine)*.49+bumps(p+vec2(.07*uTime,0.),.32,fine)*.51+.18*sin(shore.r*3.-uTime*1.9);
  f.cover = max(f.cover,(1.-smoothstep(1.1,7.4,costao.r))*smoothstep(.19,.59,crista)*smoothstep(.3,.8,costao.a));
  float arco = 1. - smoothstep(10.,23.,distance(p,vec2(-194.,-5.)));
  float junto = 1. - smoothstep(.7,2.4,distance(p,uFocus.xz));
  float passagem = max(arco*(1.-.26*(1.-junto)*(1.-smoothstep(.15,.83,costao.r))), (1. - smoothstep(2., 5., distance(p,vec2(76.54,-199.59))))*junto);
  f.cover *= 1. - .97 * passagem;
  f.shadow *= 1. - .92 * passagem;
  // Foam: what it shades""")
		mat.shader = espuma
	for campo in mat.shader.get_shader_uniform_list():
		var k: String = campo.name
		if k.begins_with("u") and k.ends_with("Tex"):
			if not _texturas.has(k):
				for pasta in [DADOS,LOCAL,DIR]:
					if ResourceLoader.exists(pasta+k+".res"):
						_texturas[k] = load(pasta+k+".res")
						break
			if _texturas.has(k): mat.set_shader_parameter(k, _texturas[k])
	return mat


func _ready():
	process_priority = 100
	msaa_anterior = get_viewport().msaa_3d
	mouse_anterior = Input.mouse_mode
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	_ilha()
	_detalhes()
	_vegetacao()
	_lugares()
	_configurar_costa()
	_natureza()
	montagem = preload("res://world/painted/cliffs/assembly.gd").new()
	montagem.name = "Lugares"
	add_child(montagem)
	montagem.montar()
	_passeio()
	mico.distancia_correr = 1.5
	mico.margem_camera = .45
	hora(0.)


func _configurar_costa() -> void:
	# A tela cobre o quadro em clip space, independentemente do relevo.
	RenderingServer.instance_set_ignore_culling(firmamento.get_instance(),true)
	firmamento.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	# A mais de 150 m, um metro por celula preserva a silhueta da costa.
	distante = _plano(32,32,chao)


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
	JOGO.veste(menino,"res://characters/menino.glb",Color(.87,.55,.40),.65,1.39)
	menino.position = marcas.desembarque.position+Vector3.UP*.1
	add_child(menino)
	camera = CameraOrbital.new()
	camera.alvo = menino
	camera.deslocamento_alvo = Vector3(0,.95,0)
	camera.distancia_base = 2.5
	camera.distancia_min = 1.8
	add_child(camera)
	camera._guinada = -1.92
	menino.angulo_frente = camera._guinada
	menino.corpo.rotation.y = camera._guinada
	camera.teletransportar()
	menino.referencia_camera = camera.camera
	camera.camera.environment = ar_livre
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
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

func _vegetacao():
	var mata = load(DADOS+"mata.res").instantiate()
	add_child(mata)
	for lote in mata.get_children():
		if not lote is MultiMeshInstance3D: continue
		if lote.visibility_range_begin>=25: lote.visibility_range_end=545
		lote.material_override = mata._material("copa","copa")
	var campo = load(DADOS+"erva.res").instantiate()
	for lote in campo.get_children():
		var corte = mini(80,int(lote.visibility_range_end)-10)
		var chave = "erva"+str(corte)
		corte = {20:17,54:39,80:57}[corte]
		lote.visibility_range_end = corte+9
		if not mata._materiais.has(chave):
			mata._materiais[chave] = _material("erva")
		var m: ShaderMaterial = mata._materiais[chave]
		m.set_shader_parameter("alcance",corte)
		lote.material_override = m
	mata.add_child(campo)
	var flores := MeshInstance3D.new()
	flores.mesh = load(DADOS+"flores.res")
	flores.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flores)
	copa = mata._materiais["copa"]
	# As copas usam o mesmo programa da praia com as cores desta ilha.
	var programa := Shader.new()
	programa.code = copa.shader.code.replace(DIR+"island.gdshaderinc",LOCAL+"island.gdshaderinc")
	copa.shader = programa
	folhagem.assign(mata._materiais.values())

func _lugares():
	for d in JSON.parse_string(FileAccess.get_file_as_string(COSTA+"places.json")):
		var lugar := Marker3D.new()
		lugar.name = d.name
		lugar.set_meta("id",d.id)
		lugar.position = Vector3(d.x,d.altura,d.z)
		add_child(lugar)
		marcas[d.id]=lugar


func iluminar(sol: Color, ambiente: Color, ceu: Color, hora := 0.0) -> void:
	_hora_do_ceu(hora)
	for m: ShaderMaterial in [chao,pedra,mar] + folhagem:
		m.set_shader_parameter("luz_sol",Vector3(sol.r,sol.g,sol.b))
		m.set_shader_parameter("luz_ambiente",Vector3(ambiente.r,ambiente.g,ambiente.b))
		m.set_shader_parameter("luz_ceu",Vector3(ceu.r,ceu.g,ceu.b))


# Curvas de sky/time_of_day.gd para o passeio independente do Porto.
func hora(h: float):
	h = clampf(h,0.,2.)
	montagem.hora(h)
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
	menino.get_node("Corpo").material.set_shader_parameter("rebote",noite)

func _process(dt):
	super(dt)
	if not menino: return
	copa.set_shader_parameter("uFocus",chao.get_shader_parameter("uFocus"))
	# Manter a tela do céu à frente da câmera, inclusive olhando para leste.
	var vista := get_viewport().get_camera_3d()
	if vista:
		var alto := vista.global_position.y > (140. if aerea else 150.)
		if aerea != alto:
			aerea = alto
			for bloco in blocos:
				bloco.mesh = distante if alto else detalhe
		firmamento.global_transform = vista.global_transform.translated_local(Vector3(0,0,-8))


func _unhandled_input(event: InputEvent):
	if has_meta("capitulo10"): return
	super(event)
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_P: abrir_portao(not aberto)
		if event.keycode == KEY_T: usar_corda()
		if event.keycode in [KEY_1,KEY_2,KEY_3]:
			hora(float(event.keycode-KEY_1))

var aneis: Node3D
var montagem: Node3D
var aberto := false
var _rocha := SurfaceTool.new()

func _natureza():
	aneis = Node3D.new()
	_rocha.begin(Mesh.PRIMITIVE_TRIANGLES)
	_rocha.set_smooth_group(-1)
	for par in [[Vector2(-195,-15),Vector2(-193,6),21.],[Vector2(215,-57),Vector2(210,-33),36.]]:
		_abobada(par[0],par[1],par[2],6.1)
	_abobada(Vector2(-169,76),Vector2(-169,98),10.2,12.4)
	_fechar("Abobadas",StaticBody3D.new())
	var eixo := Curve2D.new()
	for d in JSON.parse_string(FileAccess.get_file_as_string(COSTA+"places.json")):
		if d.id=="escadaria":
			for q in d.eixo_xz: eixo.add_point(Vector2(q[0],q[1]))
	_escada(eixo)
	_vento()

func _quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3):
	for v in [a,b,c,a,c,d]: _rocha.add_vertex(v)

func _fechar(rotulo:String,corpo:StaticBody3D):
	_rocha.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = _rocha.commit()
	mi.material_override = pedra
	mi.name = rotulo
	add_child(mi)
	if corpo:
		# Faces duplas para o intradorso e a superficie externa.
		var colisao := CollisionShape3D.new()
		var forma := mi.mesh.create_trimesh_shape()
		forma.backface_collision = true
		colisao.shape = forma
		corpo.add_child(colisao)
		mi.add_child(corpo)
	_rocha.clear()
	_rocha.begin(Mesh.PRIMITIVE_TRIANGLES)
	_rocha.set_smooth_group(-1)

func _abobada(a:Vector2,b:Vector2,h:float,raio:float):
	var transversal := (b-a).normalized().orthogonal()
	var anterior := PackedVector3Array()
	for i in 15:
		var t := i/14.
		var u := 2.*t-1.
		var centro := a.lerp(b,t)+transversal*(.49*sin(i*1.17))
		var base := h*(.115+.53*sqrt(1.-u*u))+.39*sin(i*2.7)
		var topo := h*(1.09-.13*t+.048*sin(i*.94))+.32*cos(i*3.)
		var secao := PackedVector3Array()
		for q:Vector2 in [Vector2(-.76,0),Vector2(.71,0),Vector2(1,.26),Vector2(.92,.79),Vector2(.61,1),Vector2(-.57,1),Vector2(-.95,.83),Vector2(-1,.22)]:
			var ponto := centro+transversal*(q.x*raio*(.96+.06*cos(i*.91+q.y*2.)))
			secao.append(Vector3(ponto.x,lerpf(base,topo,q.y),ponto.y))
		for j in 8:
			var k := (j+1)%8
			if i: _quad(anterior[j],anterior[k],secao[k],secao[j])
			if i==0 or i==14:
				var meio := Vector3(centro.x,(base+topo)*.5,centro.y)
				for v in [meio,secao[j],secao[k]]: _rocha.add_vertex(v)
		anterior=secao

func _bloco(c:Vector3,r:Vector3,angulo:float,desgaste:float):
	var borda := PackedVector3Array()
	for q:Vector2 in [Vector2(-.91,-1),Vector2(.92,-1),Vector2(1,-.82),Vector2(1,.81),Vector2(.89,1),Vector2(-.93,1),Vector2(-1,.85),Vector2(-1,-.78)]:
		var y := r.y+desgaste*sin(c.x*2.+c.z+q.x*1.7+q.y)
		borda.append(c+Vector3(q.x*r.x,y,q.y*r.z).rotated(Vector3.UP,angulo))
	for i in 8:
		var a := borda[i]
		var b := borda[(i+1)%8]
		var baixo := Vector3.DOWN*r.y*2.
		_quad(a,b,b+baixo,a+baixo)
		for v in [c+Vector3.UP*r.y,a,b,c-Vector3.UP*r.y,b+baixo,a+baixo]: _rocha.add_vertex(v)

func _escada(eixo:Curve2D):
	# A rampa do mapa e o piso fisico continuo entre os espelhos.
	var fim := eixo.get_baked_length()-10.
	var passos := ceili((fim-23.)/.51)
	for i in passos:
		var a := eixo.sample_baked(lerpf(23.,fim,i/float(passos)))
		var b := eixo.sample_baked(lerpf(23.,fim,(i+1.)/passos))
		var c := (a+b)*.5
		var angulo := -(b-a).angle()
		_bloco(Vector3(c.x,altura(a.x,a.y)-.23,c.y),Vector3(.279,.26,1.43+.05*sin(i*2.)),angulo,.016)
	_fechar("Degraus",null)
	# Apoio contínuo pelas quinas de descida dos mesmos degraus, sem espelhos verticais.
	var apoio := PackedVector3Array()
	var anterior := PackedVector3Array()
	var passo := (fim-23.)/passos
	for i in range(-1,passos+2):
		var s := 23.+passo*i+.03
		var a := eixo.sample_baked(s)
		var lado := (eixo.sample_baked(s+.2)-eixo.sample_baked(s-.2)).normalized().orthogonal()
		var borda := Vector3(lado.x,0,lado.y)*1.44
		var centro := Vector3(a.x,altura(a.x,a.y),a.y)
		if i>=0 and i<=passos:
			var origem := eixo.sample_baked(23.+passo*maxi(0,i-1))
			centro.y = altura(origem.x,origem.y)+.03
		var perfil := PackedVector3Array([centro-borda,centro+borda])
		if not anterior.is_empty():
			apoio.append_array([anterior[0],anterior[1],perfil[1],anterior[0],perfil[1],perfil[0]])
		anterior=perfil
	var n := ceili((fim-23.)/1.26)
	for i in n+1:
		var s := lerpf(23.,fim,i/float(n))
		var a := eixo.sample_baked(s)
		var lado := (eixo.sample_baked(s+.2)-eixo.sample_baked(s-.2)).normalized().orthogonal()
		var transversal := Vector3(lado.x,0,lado.y)
		var centro := Vector3(a.x,altura(a.x,a.y)+.135*smoothstep(23.,24.,s)*smoothstep(-fim,1.-fim,-s),a.y)
		var perfil := PackedVector3Array([centro-transversal*1.35,centro+transversal*1.35])
		var alto := .91+.09*sin(i*.78)+.054*cos(i*2.7)
		var desvio := .055*sin(i*1.5)
		for q:Vector2 in [Vector2(1.3,-.74),Vector2(1.32,.52),Vector2(1.46,alto),Vector2(1.84,alto+.045*sin(i)),Vector2(2.07,.6),Vector2(2.18,-.78)]:
			perfil.append(centro+transversal*(q.x+desvio)+Vector3.UP*q.y)
		if i:
			for j in range(2,8):
				var k := 2+(j-1)%6
				_quad(anterior[j],anterior[k],perfil[k],perfil[j])
		if i==0 or i==n:
			for j in range(3,7):
				for v in [perfil[2],perfil[j],perfil[j+1]]: _rocha.add_vertex(v)
		anterior=perfil
	var corpo := StaticBody3D.new()
	var forma := ConcavePolygonShape3D.new()
	forma.backface_collision = true
	forma.set_faces(apoio)
	var piso := CollisionShape3D.new()
	piso.shape = forma
	corpo.add_child(piso)
	_fechar("Corrimao",corpo)

func _vento():
	aneis.name = "AneisDeVento"
	add_child(aneis)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for faixa in 4:
		for i in 56:
			for q:Vector2 in [Vector2(0,-1),Vector2(0,1),Vector2(1,1),Vector2(0,-1),Vector2(1,1),Vector2(1,-1)]:
				var t := (i+q.x)/56.
				var a := faixa*1.57+t*2.85
				var r := 5.2+.49*sin(a*2.+faixa)+q.y*.123*sin(t*PI)
				st.set_color(Color(1.,.98,.83,.68*sin(t*PI)))
				st.add_vertex(Vector3(cos(a)*r,sin(a)*r,1.8*t-.9))
	for i in 28:
		var a := i*2.4
		var c := Vector3(cos(a),sin(a),0)*(5.+.87*sin(i*.74))+Vector3.BACK*sin(i*3.)*1.6
		var u := Vector3(-sin(a),cos(a),.3)*.26
		var v := Vector3(cos(a),sin(a),.21)*.102
		st.set_color(Color(.76,.92,.35,.92))
		for p in [c-u,c+v,c+u,c-u,c+u,c-v]: st.add_vertex(p)
	var m := ShaderMaterial.new()
	m.shader = load(DADOS+"wind.gdshader")
	st.set_material(m)
	var fita := st.commit()
	for i in range(1,11):
		var anel := MeshInstance3D.new()
		anel.name = "Anel"+str(i)
		anel.mesh = fita
		anel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		aneis.add_child(anel)
		anel.position = marcas["anel-"+str(i)].position
		var proximo:Vector3 = marcas["anel-"+str(i+1) if i<10 else "plato"].position
		var anterior:Vector3 = marcas["anel-"+str(i-1) if i>1 else "gaviao"].position
		anel.basis = Basis.looking_at(proximo-anterior)
		anel.rotate_object_local(Vector3.BACK,i*.84)
	var aves := Node3D.new()
	aves.name = "Gaivotas"
	add_child(aves)
	st.clear()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in [-1,1]:
		for v in [Vector3(0,0,.32),Vector3(.51*s,.24,.05),Vector3(0,0,-.17),Vector3(0,0,.32),Vector3(.53*s,.22,.21),Vector3(.51*s,.24,.05),Vector3(.53*s,.22,.21),Vector3(1.19*s,.04,.45),Vector3(.51*s,.24,.05)]: st.add_vertex(v)
	var asa := ShaderMaterial.new()
	asa.shader = load(DADOS+"birds.gdshader")
	st.set_material(asa)
	var ave := st.commit()
	for i in 33:
		var gaivota := MeshInstance3D.new()
		gaivota.mesh = ave
		gaivota.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gaivota.extra_cull_margin = 26.
		aves.add_child(gaivota)
		gaivota.position = [Vector3(-202,45,-90),Vector3(206,66,-52),Vector3(-184,35,26),Vector3(52,88,-211),Vector3(115,49,188)][i%5]+Vector3(8*cos(i*7.),i%7*1.41,7*sin(i*4.))


func abrir_portao(abrir := true):
	if not abrir and menino.position.distance_to(Vector3(-48,35,-133)) < 3.: return
	aberto = abrir
	montagem.abrir_portao(abrir)

func usar_corda() -> bool:
	if not menino.is_on_floor() or not menino._trajeto.is_empty(): return false
	var baixo := Vector3(35,68.08,-27.91)
	var topo := Vector3(35,76.32,-27.91)
	var alto := Vector3(35,76.08,-23.7)
	var subir := menino.position.distance_to(baixo) < 1.7
	if not subir and menino.position.distance_to(alto) > 1.6: return false
	# Usa o deslocamento e a pose de escalada do proprio Jogador.
	menino._normal_parede = Vector3.FORWARD
	menino._trajeto.assign([baixo,topo,alto] if subir else [alto,topo,baixo])
	menino._definir_estado(Jogador.Estado.ESCALANDO)
	return true
