extends "res://world/painted/beach.gd"
## Referência local de altura e pressão exigida pela arena. A colisão e o
## desenho continuam sendo os do desfiladeiro, em coordenadas da ilha.
func _ready():
	alturas.resize(1024*1024)
	alturas.fill(.78)
	mar = chao.duplicate()
	var luz := DirectionalLight3D.new()
	luz.hide()
	add_child(luz)
	var base := MeshInstance3D.new()
	base.mesh = _plano(16,16,chao)
	base.position = Vector3(-12,0,47)
	add_child(base)
	hide()
	set_process(false)

func _exit_tree():
	pass
