extends RefCounted

# A arena controla o GLB diretamente. COLOR guarda dados do rosto, não tinta.
static func criar() -> Node3D:
	var caju := preload("res://characters/mico.glb").instantiate() as Node3D
	for malha: MeshInstance3D in caju.find_children("*", "MeshInstance3D", true, false):
		var base := malha.get_active_material(0) as BaseMaterial3D
		var tinta := ShaderMaterial.new()
		tinta.shader = preload("res://characters/painting.gdshader")
		tinta.set_shader_parameter("mapa", base.albedo_texture)
		tinta.set_shader_parameter("pele", base.albedo_color)
		tinta.set_shader_parameter("macio", .29)
		tinta.set_shader_parameter("borda", .14)
		malha.material_override = tinta
	return caju
