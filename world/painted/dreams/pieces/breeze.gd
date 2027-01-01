extends Node3D
var materiais := []
func _ready():
	for lote in get_children():
		var mat = lote.material_override
		if mat not in materiais: materiais.append(mat)
		if mat.get_shader_parameter("uHead")!=null:
			var im=Image.create(4,4,false,Image.FORMAT_RGBAF)
			im.fill(Color(global_position.y,0,0))
			mat.set_shader_parameter("uHeightTex",ImageTexture.create_from_image(im))
func _process(_dt):
	var cam = get_viewport().get_camera_3d()
	if not cam: return
	var t = cam.get_global_transform_interpolated()
	var f = -t.basis.z
	for m in materiais:
		m.set_shader_parameter("uCamPos",Vector4(t.origin.x,t.origin.y,t.origin.z,0))
		m.set_shader_parameter("uCamFwd",Vector4(f.x,f.y,f.z,tan(deg_to_rad(cam.fov*.5))))
		m.set_shader_parameter("uTime",Time.get_ticks_msec()*.001)

