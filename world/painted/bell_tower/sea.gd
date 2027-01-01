# Céu, mar e acabamento de Shadeland, Copyright (c) 2026 Shikhar, licença MIT.
extends "res://world/painted/beach.gd"
var fundo: MeshInstance3D
var sol: DirectionalLight3D
var ambiente: Environment

func _ready():
	sozinha = false
	process_priority = 100
	msaa_anterior = get_viewport().msaa_3d
	mouse_anterior = Input.mouse_mode
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	distancia_foto = 15.
	_luz()
	sol = find_children("*","DirectionalLight3D",false,false)[0]
	ambiente = find_children("*","WorldEnvironment",false,false)[0].environment
	sol.light_color = Color("ffd099")
	sol.shadow_opacity = .84
	sol.shadow_bias = .035
	sol.directional_shadow_max_distance = 46.
	ambiente.ambient_light_color = Color("c2d4ff")
	ambiente.ssao_enabled = true
	ambiente.ssao_radius = .79
	ambiente.ssao_intensity = 1.65
	ambiente.glow_enabled = true
	ambiente.glow_intensity = .32
	ambiente.fog_enabled = true
	ambiente.fog_light_color = Color("e6ad94")
	ambiente.fog_sky_affect = .13
	mar = ShaderMaterial.new()
	mar.shader = preload("waves.gdshader")
	mar.set_shader_parameter("pincel",preload("res://world/painted/uDabTex.res"))
	mar.set_shader_parameter("ruido",preload("res://world/painted/uNoiseTex.res"))
	var agua = MeshInstance3D.new()
	agua.mesh = _plano(300,257,mar)
	agua.position = Vector3(0,-32,-20)
	agua.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(agua)
	nuvens = _material("inicial/firmamento")
	fundo = MeshInstance3D.new()
	fundo.mesh = QuadMesh.new()
	fundo.mesh.size = Vector2(2,2)
	fundo.material_override = nuvens
	fundo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(fundo)
	RenderingServer.instance_set_ignore_culling(fundo.get_instance(),true)
	fundo.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var camada = CanvasLayer.new()
	var folha = ColorRect.new()
	folha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	folha.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	folha.material = _material("aguada")
	camada.layer = -1
	camada.add_child(folha)
	add_child(camada)

func _process(dt):
	tempo += dt
	nuvens.set_shader_parameter("uTime",tempo)
	var cam = get_viewport().get_camera_3d()
	if cam: fundo.global_transform = cam.global_transform.translated_local(Vector3(0,0,-8))
