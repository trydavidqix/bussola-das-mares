extends PoseAlvo
## Pai de joelhos, rostos lado a lado. Direcoes no espaco de cada ator.
var adulto := false

func _ready() -> void:
	peso = 1.
	alvo = {"coluna":Vector3(.32,1,.20), "peito":Vector3(.28,1,.14)} if adulto else {"coluna":Vector3(.26,1,0)}
	for lado in ["E","D"]:
		var x := 1. if lado == "E" else -1.
		if adulto:
			alvo["coxa"+lado] = Vector3(x*.42,-1,.18)
			alvo["canela"+lado] = Vector3(0,-.04,-1)
			alvo["braco"+lado] = Vector3(x*.38-.5,-.4,1)
			alvo["antebraco"+lado] = Vector3(-x*.14-.20,.08,1)
			alvo["mao"+lado] = Vector3(-x,0,.72)
		else:
			alvo["braco"+lado] = Vector3(x*1.1,.42,1)
			alvo["antebraco"+lado] = Vector3(x*.35,.43,1)

func _process_modification_with_delta(dt: float) -> void:
	var s := get_skeleton()
	s.reset_bone_poses()
	if adulto:
		var i := OssosBussola.id(s,"quadril")
		var t := s.get_bone_global_rest(i)
		t.origin.y -= .39
		s.set_bone_global_pose(i,t)
	super(dt)
