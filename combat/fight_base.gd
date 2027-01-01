extends Node3D

var luta := preload("res://combat/rocks/movement.gd").new()

const Adversario = preload("res://combat/rocks/opponent.gd")
var a := Adversario.new()
var tremor := 0.
var pausa_hit := 0.
func _peso(t: float, intensidade: float) -> void:
	pausa_hit = t
	if not a.calmo: tremor = intensidade


func _tinta(cor: Color, luz: bool) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = cor
	mat.emission_enabled = luz
	mat.emission = cor
	return mat


func _particulas(p: Vector3, cor: Color, n: int, raio: float, luz: bool) -> void:
	var c := CPUParticles3D.new()
	var pedra := BoxMesh.new()
	pedra.size = Vector3(1.,2.8 if luz else .8,.82)*raio
	pedra.material = _tinta(cor,luz and not a.calmo)
	c.mesh = pedra
	c.amount = n
	c.one_shot = true
	c.lifetime = .56 if luz else .94
	c.explosiveness = 1.
	c.direction = Vector3.UP
	c.spread = 76.
	c.gravity = Vector3.DOWN*14.
	c.initial_velocity_min = 2.
	c.initial_velocity_max = 5. if luz else 7.4
	c.scale_amount_min = .32
	c.angular_velocity_max = 520.
	c.particle_flag_align_y = luz
	c.position = p
	add_child(c)
	c.finished.connect(c.queue_free)


func _fumaca(p: Vector3) -> void:
	var c := CPUParticles3D.new()
	var m := QuadMesh.new()
	m.size = Vector2(1.55,1.55)
	var mat := _tinta(Color("b3c2c3"),false)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var radial := GradientTexture2D.new()
	radial.fill = GradientTexture2D.FILL_RADIAL
	radial.fill_from = Vector2(.5,.5)
	radial.fill_to = Vector2(.5,1.)
	radial.gradient = Gradient.new()
	radial.gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,0)])
	mat.albedo_texture = radial
	m.material = mat
	c.mesh = m
	c.amount = 12
	c.lifetime = 1.3
	c.one_shot = true
	c.explosiveness = .9
	c.direction = Vector3.UP
	c.spread = 65.
	c.gravity = Vector3.UP
	c.initial_velocity_max = 2.4
	c.initial_velocity_min = 1.
	c.scale_amount_min = .36
	c.color_ramp = Gradient.new()
	c.color_ramp.set_color(0,Color(1,1,1,.67))
	c.color_ramp.set_color(1,Color(1,1,1,0))
	c.position = p
	add_child(c)
	c.finished.connect(c.queue_free)


func _alternar_pausa(painel: Node) -> void:
	var abrir: bool = not painel.menu.visible
	if abrir: Engine.time_scale = 1.
	SomDaCena.pausa_arena = abrir
	painel.menu.visible = abrir
	painel.modo.text = "Modo calmo   "+("ligado" if a.calmo else "desligado")
	painel.menu.reset_size()
	luta.foco_pausa(abrir)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if abrir else Input.MOUSE_MODE_CAPTURED
	for filho in get_children():
		if filho is Node3D: filho.process_mode = PROCESS_MODE_DISABLED if abrir else PROCESS_MODE_INHERIT
