extends RefCounted
var espelho: SubViewport
var reflexo: Camera3D
var gotas: GPUParticles3D
var material := ShaderMaterial.new()
const POCA := Vector3(0,1.18,23)
var temporal := .0
var chuva_som: AudioStreamPlayer
var trovao: AudioStreamPlayer

func montar(v: Node3D) -> void:
	espelho = SubViewport.new()
	reflexo = Camera3D.new()
	gotas = GPUParticles3D.new()
	chuva_som = AudioStreamPlayer.new()
	trovao = AudioStreamPlayer.new()
	_agua(v)
	_chuvisco(v)
	chuva_som.bus = &"Efeitos"
	trovao.bus = &"Efeitos"
	chuva_som.stream = preload("res://sounds/chuva_loop.ogg")
	trovao.stream = preload("res://sounds/trovao_1.wav")
	trovao.volume_db = -22.
	v.add_child(chuva_som)
	v.add_child(trovao)

func chuva(f: float,v: Node3D) -> void:
	gotas.position = v.menino.position+Vector3.UP*5.7
	if absf(f-temporal)<.00001: return
	temporal = f
	v.hora(lerpf(.39,.64,f))
	v.iluminar(Color.WHITE.lerp(Color("99aaca"),f),Color.WHITE.lerp(Color("97aac6"),f),Color.WHITE.lerp(Color("95a7ce"),f),.39+.25*f)
	v.sol_exterior.light_color = Color("ffe6be").lerp(Color("becdeb"),f)
	v.ar_livre.ambient_light_color = Color("d1dcff")
	v.ar_livre.fog_light_color = Color("ffefcb").lerp(Color("879bc2"),f)
	if not chuva_som.playing: chuva_som.play()
	chuva_som.volume_db = linear_to_db(.32*f)
	if f>=1.: trovao.play()
	gotas.amount_ratio = f
	gotas.emitting = f>.01

func _chuvisco(v: Node3D) -> void:
	var mat := ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents = Vector3(10,4,10)
	mat.direction = Vector3(-.22,-1,.0)
	mat.spread = 4.
	mat.initial_velocity_min = 10.
	mat.initial_velocity_max = 13.
	mat.gravity = Vector3(-2,-6,0)
	mat.particle_flag_align_y = true
	var gota := QuadMesh.new()
	gota.size = Vector2(.011,.29)
	var luz := StandardMaterial3D.new()
	luz.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	luz.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	luz.albedo_color = Color(.76,.87,1.,.43)
	luz.cull_mode = BaseMaterial3D.CULL_DISABLED
	luz.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	luz.distance_fade_min_distance = .94
	luz.distance_fade_max_distance = 1.98
	gota.material = luz
	gotas.emitting = false
	gotas.process_material = mat
	gotas.amount = 8900
	gotas.lifetime = .91
	gotas.draw_pass_1 = gota
	gotas.visibility_aabb = AABB(Vector3(-16,-18,-16),Vector3(32,26,32))
	gotas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	v.add_child(gotas)

func _agua(v: Node3D) -> void:
	espelho.size = Vector2i(800,640)
	espelho.transparent_bg = true
	espelho.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	v.add_child(espelho)
	reflexo.environment = Environment.new()
	reflexo.environment.background_mode = Environment.BG_COLOR
	reflexo.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	reflexo.environment.ambient_light_color = Color("ebf6ff")
	reflexo.environment.ambient_light_energy = .66
	reflexo.cull_mask = 2
	reflexo.fov = 37.
	reflexo.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	reflexo.near = .04
	espelho.add_child(reflexo)
	reflexo.make_current()
	material = v.rio
	material.set_shader_parameter("imagem",espelho.get_texture())

func refletir(j: Jogador,cam: Camera3D,descoberta := true) -> void:
	var d := (POCA-j.position)*Vector3(1,0,1)
	var distancia := d.length()
	if distancia>=5.2 or cam.is_position_behind(POCA):
		fechar_espelho()
		return
	espelho.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	material.set_shader_parameter("revelar",1.-smoothstep(3.2,5.2,distancia))
	material.set_shader_parameter("descoberta",descoberta)
	if not descoberta:
		# A lente abaixo da superfície devolve o ponto de vista da orbital.
		var t := cam.global_transform
		t.origin.y = 2.*POCA.y-t.origin.y
		t.basis.x.y *= -1.
		t.basis.z.y *= -1.
		t.basis.y = t.basis.z.cross(t.basis.x)
		reflexo.global_transform = t
		reflexo.fov = cam.fov
		var formato := cam.get_viewport().get_visible_rect().size.aspect()
		espelho.size = Vector2i(roundi(448.*formato),448)
		return
	# Durante a descoberta o filhote se vê de frente. Medir a poça
	# já projetada para o olhar não achatar quando ele se abaixa.
	var frente := d.normalized() if distancia>.01 else Vector3.FORWARD
	var eixo := (POCA-cam.global_position)*Vector3(1,0,1)
	var passo := eixo.normalized()*minf(.73,eixo.length()*.72)
	var a := cam.unproject_position(POCA-passo)
	var b := cam.unproject_position(POCA+passo)
	var tela := cam.get_viewport().get_visible_rect().size
	var largura := cam.unproject_position(POCA+cam.global_basis.x*.96).distance_to(cam.unproject_position(POCA-cam.global_basis.x*.96))
	var altura := clampf(a.distance_to(b)*1.17,1.,minf(largura*.8,.92*tela.y))
	material.set_shader_parameter("centro",a.lerp(b,.55)/tela)
	material.set_shader_parameter("escala",tela/Vector2(-1.25*altura,altura))
	reflexo.global_position = j.position+frente*2.28+Vector3.UP*.79
	reflexo.look_at(j.position+frente*.47+Vector3.UP*.627)

func fechar_espelho() -> void:
	if espelho.render_target_update_mode==SubViewport.UPDATE_DISABLED: return
	espelho.render_target_update_mode = SubViewport.UPDATE_DISABLED
	material.set_shader_parameter("revelar",.0)
