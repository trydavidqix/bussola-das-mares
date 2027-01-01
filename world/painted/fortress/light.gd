extends Node3D
const PIN = "res://world/painted/"
var ceu = MeshInstance3D.new()
var mar = MeshInstance3D.new()
var sol = DirectionalLight3D.new()
var ar = Environment.new()
var agua
var tempo = 0.
var lente:Camera3D
var modo = ""
var msaa

func camada(shader,indice):
	var nivel = CanvasLayer.new()
	nivel.layer = indice
	add_child(nivel)
	var tela = ColorRect.new()
	tela.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tela.set_anchors_preset(Control.PRESET_FULL_RECT)
	tela.material = ShaderMaterial.new()
	tela.material.shader = shader
	nivel.add_child(tela)
	return tela

func montar(cam):
	lente = cam
	lente.environment = ar
	msaa = get_viewport().msaa_3d
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	ar.background_mode = Environment.BG_COLOR
	ar.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ar.fog_enabled = true
	ar.fog_sky_affect = .18
	ar.ssao_enabled = true
	ar.ssao_radius = .79
	ar.ssao_intensity = 1.65
	ar.glow_enabled = true
	ar.glow_intensity = .34
	ar.glow_hdr_threshold = 1.
	add_child(sol)
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 42.
	sol.shadow_opacity = .72
	sol.shadow_bias = .04
	var papel = camada(preload("res://world/painted/wash.gdshader"),-1)
	papel.material.set_shader_parameter("uNoiseTex",preload("res://world/painted/uNoiseTex.res"))
	agua = camada(preload("underwater.gdshader"),-2)
	agua.material.set_shader_parameter("caustica",preload("res://world/painted/uCausticTex.res"))
	agua.material.set_shader_parameter("ruido",preload("res://world/painted/uNoiseTex.res"))
	ceu.mesh = QuadMesh.new()
	ceu.mesh.size = Vector2(2,2)
	ceu.material_override = ShaderMaterial.new()
	ceu.material_override.shader = preload("res://world/painted/starting_island/skydome.gdshader")
	for k in ["uCloudTex","uNoiseTex","uDabTex"]:
		ceu.material_override.set_shader_parameter(k,load(PIN+k+".res"))
	ceu.material_override.set_shader_parameter("hora",.24)
	ceu.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ceu)
	RenderingServer.instance_set_ignore_culling(ceu.get_instance(),true)
	mar.mesh = PlaneMesh.new()
	mar.mesh.size = Vector2(300,300)
	mar.mesh.subdivide_width = 256
	mar.mesh.subdivide_depth = 256
	mar.material_override = ShaderMaterial.new()
	mar.material_override.shader = preload("sea.gdshader")
	mar.material_override.set_shader_parameter("pincel",preload("res://world/painted/uDabTex.res"))
	mar.material_override.set_shader_parameter("ruido",preload("res://world/painted/uNoiseTex.res"))
	mar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mar)
	troca("porto")

func troca(nome):
	if modo==nome: return
	modo = nome
	agua.visible = nome=="canal"
	ceu.visible = nome in ["porto","ponte"]
	mar.visible = ceu.visible
	sol.visible = nome!="galeria"
	ar.background_color = Color("14708a") if agua.visible else Color("152241")
	ar.ambient_light_color = Color("d2e6ff")
	ar.ambient_light_energy = .51
	ar.fog_light_color = Color("a4c6d9")
	ar.fog_density = .0086 if nome=="porto" else .009
	sol.rotation = Vector3(-.84,-.72,0)
	sol.light_color = Color("ffe6bc")
	sol.light_energy = .87
	if nome=="canal":
		ar.ambient_light_color = Color("87ecff")
		ar.ambient_light_energy = .94
		ar.fog_density = .053
		ar.fog_light_color = Color("11778b")
		sol.light_color = Color("9cf9ff")
		sol.light_energy = .91
	elif nome=="galeria":
		ar.ambient_light_color = Color("9dbbed")
		ar.ambient_light_energy = .46
		ar.fog_density = .026
		ar.fog_light_color = Color("36527a")

func _process(dt):
	tempo += dt
	if agua.visible: agua.material.set_shader_parameter("centro",lente.position.x)
	if ceu.visible: ceu.material_override.set_shader_parameter("uTime",tempo)

func _exit_tree():
	if msaa!=null: get_viewport().msaa_3d = msaa
