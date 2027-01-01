@abstract
extends Node3D

@abstract func _garantir_construido() -> void


func _ready() -> void:
	_garantir_construido()


func _adicionar_colisao(mesh_inst: MeshInstance3D) -> void:
	if mesh_inst == null or mesh_inst.mesh == null:
		return
	var corpo := StaticBody3D.new()
	corpo.name = mesh_inst.name + "Col"
	corpo.collision_layer = 1
	corpo.collision_mask = 0
	var forma := CollisionShape3D.new()
	forma.shape = mesh_inst.mesh.create_trimesh_shape()
	corpo.add_child(forma)
	mesh_inst.add_child(corpo)
