extends "res://combat/bosses/challenge.gd"

var ossos: Skeleton3D
var clipe := ""
var anterior: Array[Transform3D] = []
var mistura := 0.
func _animar(id: String, u: float) -> void:
	if clipe!=id:
		anterior.clear()
		for i in ossos.get_bone_count(): anterior.append(ossos.get_bone_pose(i))
		mistura = .16 if clipe!="" else 0.
		clipe = id
	ossos.reset_bone_poses()
	pose(id,u)
	if mistura>0.:
		for i in anterior.size():
			ossos.set_bone_pose(i,ossos.get_bone_pose(i).interpolate_with(anterior[i],smoothstep(0.,.16,mistura)))


func _osso(id: String) -> Vector3:
	return ossos.to_global(ossos.get_bone_global_pose(ossos.find_bone(id)).origin)
