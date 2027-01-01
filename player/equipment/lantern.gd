extends Node3D

func acender(ligada:=true) -> void:
	set_process(ligada)
	_luz(1. if ligada else 0.)

func _process(_delta:float) -> void:
	var t:=Time.get_ticks_msec()*.001
	_luz(1.+.066*sin(6.7*t)+.042*sin(11.*t))

func _luz(energia:float):
	var pavio:MeshInstance3D=$Pavio
	pavio.visible=energia>0.
	pavio.material_override.emission_energy_multiplier=1.36*energia
