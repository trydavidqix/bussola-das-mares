extends Node3D
## Tempo do mundo separado do tempo do jogador e da câmera.
var sol := DirectionalLight3D.new()
var ambiente := Environment.new()
var agua := ShaderMaterial.new()
var alto := ShaderMaterial.new()

func _ready() -> void:
	var mundo := WorldEnvironment.new()
	var fundo := MeshInstance3D.new()
	var tela := QuadMesh.new()
	tela.size=Vector2(2,2)
	# O mesmo eixo da lua orienta o reflexo no mar.
	alto.shader=Shader.new()
	alto.shader.code=preload("res://world/painted/starting_island/skydome.gdshader").code.replace("0.88,0.16,-0.45","-0.395,0.156,0.919").replace("unshaded;","unshaded, fog_disabled;").replace("ALBEDO=linearizar(c);","ALBEDO=linearizar(c)*.72;")
	alto.set_shader_parameter("uCloudTex",preload("res://world/painted/uCloudTex.res"))
	alto.set_shader_parameter("hora",2.)
	tela.material=alto
	fundo.mesh=tela
	fundo.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fundo.extra_cull_margin=500.
	add_child(fundo)
	ambiente.glow_enabled=true
	ambiente.glow_intensity=.45
	ambiente.glow_hdr_threshold=1.
	ambiente.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	ambiente.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	ambiente.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	ambiente.tonemap_exposure=1.055
	ambiente.fog_enabled=true
	ambiente.fog_density=.0031
	ambiente.fog_sky_affect=0.
	mundo.environment=ambiente
	add_child(mundo)
	sol.shadow_enabled=true
	sol.directional_shadow_max_distance=49.
	sol.shadow_bias=.046
	add_child(sol)
	var oceano := MeshInstance3D.new()
	var malha := PlaneMesh.new()
	malha.size=Vector2(650,650)
	malha.subdivide_depth=192
	malha.subdivide_width=192
	oceano.mesh=malha
	oceano.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	agua.shader=preload("sea.gdshader")
	for tinta in [agua,alto]:
		tinta.set_shader_parameter("uNoiseTex",preload("res://world/painted/uNoiseTex.res"))
	agua.set_shader_parameter("uDabTex",preload("res://world/painted/uDabTex.res"))
	oceano.material_override=agua
	add_child(oceano)
	sol.look_at_from_position(Vector3(18,14,-9),Vector3.ZERO,Vector3.UP)
	ambiente.ambient_light_color=Color("91b5fa")
	ambiente.fog_light_color=Color("284477")
