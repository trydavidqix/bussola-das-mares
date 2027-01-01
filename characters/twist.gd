extends SkeletonModifier3D
## O rodar da mão espalha-se pelo antebraço, como num braço de verdade. Sem isto o pulso estrangula.
## A mão fica exatamente onde o movimento a pôs.
const PARTE := .55
var _bracos: Array[Vector2i] = []

func _ready() -> void:
	var s := get_skeleton()
	for l in ["E","D"]:
		_bracos.append(Vector2i(OssosBussola.id(s,"antebraco"+l),OssosBussola.id(s,"mao"+l)))

func _process_modification_with_delta(_dt: float) -> void:
	var s := get_skeleton()
	for b in _bracos:
		var mao := s.get_bone_pose_rotation(b.y)
		var eixo := s.get_bone_rest(b.y).origin.normalized()
		var d := (mao*s.get_bone_rest(b.y).basis.get_rotation_quaternion().inverse()).normalized()
		if d.w<0.: d=-d
		var giro := 2.*atan2(Vector3(d.x,d.y,d.z).dot(eixo),d.w)
		var q := Quaternion(eixo,wrapf(giro,-PI,PI)*PARTE)
		s.set_bone_pose_rotation(b.x,s.get_bone_pose_rotation(b.x)*q)
		s.set_bone_pose_rotation(b.y,q.inverse()*mao)
