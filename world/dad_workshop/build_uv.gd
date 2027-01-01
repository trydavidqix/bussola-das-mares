extends "res://world/village/workshop.gd"

var uv1 := PackedVector2Array()
var uv2 := PackedVector2Array()

func _canais_extras(a: Array) -> void:
	if v.size() > 0 and uv1.size() == v.size():
		a[Mesh.ARRAY_TEX_UV] = uv1.duplicate()
	if v.size() > 0 and uv2.size() == v.size():
		a[Mesh.ARRAY_TEX_UV2] = uv2.duplicate()
	uv1.clear()
	uv2.clear()
