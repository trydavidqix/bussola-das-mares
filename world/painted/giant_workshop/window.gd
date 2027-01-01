extends RefCounted

static func criar(pai,p,t,sonho):
	var mi = MeshInstance3D.new()
	mi.mesh = QuadMesh.new()
	mi.mesh.size = t
	mi.position = p
	var mat = ShaderMaterial.new()
	mat.shader = preload("horizon.gdshader")
	mat.set_shader_parameter("tinta",preload("res://world/painted/uDabTex.res"))
	mat.set_shader_parameter("ruido",preload("res://world/painted/uNoiseTex.res"))
	mat.set_shader_parameter("sonho",sonho)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(mi)
	return mat

static func faiscas(pai,num,centro,caixa,tam,cor):
	var po = CPUParticles3D.new()
	var tinta = ShaderMaterial.new()
	tinta.shader = preload("spark.gdshader")
	tinta.set_shader_parameter("cor",Color(cor))
	tinta.set_shader_parameter("perto",1.85 if tam>.03 else .09)
	var curva = Curve.new()
	curva.add_point(Vector2(0,0))
	curva.add_point(Vector2(.25,1))
	curva.add_point(Vector2(.7,.74))
	curva.add_point(Vector2(1,0))
	po.scale_amount_curve = curva
	po.mesh = QuadMesh.new()
	po.mesh.size = Vector2(tam,tam)*1.6
	po.mesh.material = tinta
	po.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	po.position = centro
	po.local_coords = true
	po.amount = num
	po.lifetime = 3.2
	po.preprocess = 2.
	po.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	po.emission_box_extents = caixa
	po.gravity = Vector3.ZERO
	po.direction = Vector3.UP
	po.spread = 32.
	po.initial_velocity_min = tam*6.
	po.initial_velocity_max = tam*14.
	po.scale_amount_min = .32
	po.scale_amount_max = 1.26
	pai.add_child(po)
	return po
