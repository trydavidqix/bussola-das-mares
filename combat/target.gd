extends StaticBody3D
## Boneco de palha ou barril de treino. O boneco balança; o barril parte-se e volta.
var barril := false
var _corpo := Node3D.new()
var _giro := Vector2.ZERO
var _vel := Vector2.ZERO
var _vida := 3.
var _raio := .3


static func _mat(cor: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = Color(cor); m.roughness = 1.; return m


func _peca(m: Mesh, cor: String, p: Vector3, r := Vector3.ZERO, e := Vector3.ONE) -> void:
	var o := MeshInstance3D.new(); o.mesh = m; o.material_override = _mat(cor); o.position = p; o.rotation = r; o.scale = e; _corpo.add_child(o)


func _ready() -> void:
	add_child(_corpo); add_to_group(&"alvo_de_luta"); collision_layer = 2 # a câmera passa por eles
	var f := CollisionShape3D.new(); var c := CylinderShape3D.new(); c.height = .9 if barril else 1.35; c.radius = .3 if barril else .2; f.shape = c; f.position.y = c.height*.5; add_child(f)
	if barril:
		var b: Node3D = load("res://world/kit/props/barril.glb").instantiate(); _corpo.add_child(b); return
	var poste := CylinderMesh.new(); poste.top_radius = .045; poste.bottom_radius = .055; poste.height = 1.3; _peca(poste, "7a5233", Vector3(0,.55,0))
	var vara := CylinderMesh.new(); vara.top_radius = .035; vara.bottom_radius = .035; vara.height = 1.05; _peca(vara, "8a5f3a", Vector3(0,.95,0), Vector3(0,0,PI*.5))
	var saco := SphereMesh.new(); saco.radius = .24; saco.height = .66; _peca(saco, "f0b94e", Vector3(0,.82,0))
	for y in [.66,.84,1.0]:
		var corda := TorusMesh.new(); corda.inner_radius = .185 if y != .84 else .225; corda.outer_radius = corda.inner_radius+.035; _peca(corda, "8a5b34", Vector3(0,y,0))
	var cabeca := SphereMesh.new(); cabeca.radius = .16; cabeca.height = .33; _peca(cabeca, "efc58a", Vector3(0,1.27,0))
	for x in [-.06,.06]:
		var olho := SphereMesh.new(); olho.radius = .02; olho.height = .04; _peca(olho, "3a2a22", Vector3(x,1.29,.145))
	for i in 22:
		var fio := CylinderMesh.new(); fio.top_radius = .014; fio.bottom_radius = .004; fio.height = .26; var a := TAU*i/22.; _peca(fio, "f7d06c" if i%2 else "dfa742", Vector3(cos(a)*.13,.5,sin(a)*.13), Vector3(sin(a)*-.35,0,cos(a)*.35))
	for lado in [-1.,1.]:
		for i in 7:
			var palha := CylinderMesh.new(); palha.top_radius = .004; palha.bottom_radius = .012; palha.height = .22; _peca(palha, "f7d06c", Vector3(lado*.55,.95,0)+Vector3(0,sin(i*.9),cos(i*.9))*.02, Vector3(cos(i*.9)*.35,0,lado*-PI*.5+sin(i*.9)*.35))


func apanhar(frente: Vector3, forca: float, ponto: Vector3) -> void:
	SomDaCena.tocar(("madeira_quebra" if _vida <= forca else "madeira_impacto") if barril else "pano_impacto",ponto)
	_lascas(ponto, "e8cf86" if not barril else "a4683a", 14)
	var l := global_basis.inverse()*frente
	_vel += Vector2(l.x, l.z)*forca*(2.4 if barril else 6.5)
	if not barril: return
	_vida -= forca
	if _vida > 0.: return
	_lascas(global_position+Vector3.UP*.45, "a4683a", 30); collision_layer = 0; _corpo.visible = false; remove_from_group(&"alvo_de_luta")
	for i in 9:
		var t := RigidBody3D.new(); t.collision_layer = 0; t.mass = .5; var f := CollisionShape3D.new(); f.shape = BoxShape3D.new(); f.shape.size = Vector3(.11,.62,.035); t.add_child(f)
		var o := MeshInstance3D.new(); o.mesh = BoxMesh.new(); o.mesh.size = f.shape.size; o.material_override = _mat("a8693c" if i%2 else "8f5530"); t.add_child(o); get_parent().add_child(t)
		var a := TAU*i/9.; t.global_position = global_position+Vector3(cos(a)*.24,.45,sin(a)*.24); t.rotation = Vector3(0,-a+PI*.5,0)
		t.linear_velocity = Vector3(cos(a),1.1,sin(a))*2.1+frente*2.6*forca*.6; t.angular_velocity = Vector3(sin(a*3.),cos(a*2.),sin(a))*7.
		get_tree().create_timer(4.5).timeout.connect(t.queue_free)
	await get_tree().create_timer(6.).timeout
	_vida = 3.; collision_layer = 2; _corpo.visible = true; add_to_group(&"alvo_de_luta"); _corpo.scale = Vector3.ONE*.01
	create_tween().tween_property(_corpo, "scale", Vector3.ONE, .35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _lascas(p: Vector3, cor: String, n: int) -> void:
	var c := CPUParticles3D.new(); c.one_shot = true; c.explosiveness = 1.; c.amount = n; c.lifetime = .7; c.direction = Vector3.UP; c.spread = 80.; c.initial_velocity_min = 1.2; c.initial_velocity_max = 3.6; c.gravity = Vector3(0,-9,0); c.angular_velocity_max = 500.
	var b := BoxMesh.new(); b.size = Vector3(.014,.10,.014); b.material = _mat(cor); c.mesh = b; c.particle_flag_align_y = true; get_parent().add_child(c); c.global_position = p; c.emitting = true; c.finished.connect(c.queue_free)


func _process(dt: float) -> void:
	_vel += (-_giro*95.-_vel*5.5)*dt; _giro = (_giro+_vel*dt).limit_length(.75)
	_corpo.rotation = Vector3(_giro.y, 0, -_giro.x)*(.35 if barril else 1.)
