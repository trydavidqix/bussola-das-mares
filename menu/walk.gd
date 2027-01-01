class_name Passeio
extends Control
## Planos lentos da vila atras do titulo. Duas telas dividem o mesmo mundo: so a da vez desenha, a outra guarda a
## ultima imagem para a passagem de um plano ao outro, sem desenhar a vila duas vezes.
const DURA := 11.0
const PASSA := 1.7
## Cada plano: onde comeca, onde acaba, para onde olha no inicio e no fim, abertura
const PLANOS := [
	[Vector3(-11.3, 3.1, 13.0), Vector3(-10.7, 2.7, 14.6), Vector3(-9.8, 2.1, 20.5), Vector3(-9.8, 2.05, 20.5), 40.0],
	[Vector3(-1.5, 9.4, 45.0), Vector3(-4.5, 8.2, 41.0), Vector3(-2.0, 7.2, -4.0), Vector3(-2.0, 7.0, -4.0), 36.0],
	[Vector3(-6.9, 1.1, 24.9), Vector3(-8.4, 1.0, 24.4), Vector3(-9.4, 2.7, 15.0), Vector3(-9.6, 2.7, 15.0), 40.0],
	[Vector3(-5, 4.6, 10), Vector3(-3.3, 4.2, 9.2), Vector3(.4, 3.8, 0), Vector3(.1, 3.7, 0), 52.0],
	[Vector3(-17, 3.6, 11.5), Vector3(-16, 3.3, 12.5), Vector3(-10, 2.8, 18.5), Vector3(-10, 2.65, 18.5), 39.0],
]
var vila: Node3D
var telas: Array[SubViewport] = []
var cameras: Array[Camera3D] = []
var quadros: Array[TextureRect] = []
var _vez := 0
var _plano := 0
var _t := 0.0


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in 2:
		var v := SubViewport.new(); v.render_target_update_mode = SubViewport.UPDATE_DISABLED; v.handle_input_locally = false; v.gui_disable_input = true; v.add_to_group(&"tela_do_jogo"); add_child(v); telas.append(v)
		var c := Camera3D.new(); c.far = 1500.0; c.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; v.add_child(c); cameras.append(c); c.current = true
		var q := TextureRect.new(); q.set_anchors_preset(Control.PRESET_FULL_RECT); q.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; q.stretch_mode = TextureRect.STRETCH_SCALE; q.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(q); quadros.append(q)


func _ready() -> void:
	for i in 2:
		for p: String in ["positional_shadow_atlas_size", "use_debanding", "mesh_lod_threshold", "texture_mipmap_bias", "anisotropic_filtering_level"]: telas[i].set(p, get_tree().root.get(p))
		quadros[i].texture = telas[i].get_texture()
	get_tree().root.size_changed.connect(_mede); _mede(); _poe(); quadros[1].modulate.a = 0.0; telas[0].render_target_update_mode = SubViewport.UPDATE_ALWAYS


func _mede() -> void:
	for v: SubViewport in telas: v.size = get_tree().root.size.max(Vector2i(16, 16))


func _process(dt: float) -> void:
	_t += dt
	if _t >= DURA:
		_t = 0.0; _plano = (_plano + 1) % PLANOS.size(); telas[_vez].render_target_update_mode = SubViewport.UPDATE_DISABLED; _vez = 1 - _vez
		telas[_vez].render_target_update_mode = SubViewport.UPDATE_ALWAYS; quadros[_vez].move_to_front(); quadros[_vez].modulate.a = 0.0; create_tween().tween_property(quadros[_vez], "modulate:a", 1.0, PASSA).set_trans(Tween.TRANS_SINE)
	_poe()


func _poe() -> void:
	var p: Array = PLANOS[_plano].duplicate()
	if is_instance_valid(vila):
		var id := "tavern" if _plano in [1,3] else "dock"
		for i in 4: p[i] = vila.converter(id,p[i])
		if _plano == 1:
			p[0] = Vector3(82,17,60)
			p[1] = Vector3(87,15,59)
			p[2] = Vector3(105,4,43)
			p[3] = Vector3(105,4,43)
	var k := _t / DURA; var c := cameras[_vez]; c.fov = p[4]; c.look_at_from_position((p[0] as Vector3).lerp(p[1], k), (p[2] as Vector3).lerp(p[3], k))
	if is_instance_valid(vila):
		var guia: Camera3D = vila.camera.camera
		guia.global_transform = c.global_transform
		guia.fov = c.fov
		guia.far = c.far
		vila.ilha.distancia_foto = c.global_position.distance_to(p[2])
