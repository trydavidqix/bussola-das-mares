extends SkeletonModifier3D
## O GLB olha para +Z. Mede na base de Corpo (-Z no jogo), independente dos eixos dos ossos.
var morador: Morador
var giro := Vector2.ZERO
var _cabeca := -1
var _pescoco := -1

func _ready() -> void:
	_cabeca = OssosBussola.id(get_skeleton(), &"cabeca")
	_pescoco = OssosBussola.id(get_skeleton(), &"pescoco")

func _process_modification_with_delta(dt: float) -> void:
	if _cabeca < 0 or not morador.is_physics_processing() or not morador.is_visible_in_tree(): return
	var e := get_skeleton()
	var origem := e.to_global(e.get_bone_global_pose(_cabeca).origin)
	var base := morador.corpo.global_basis.orthonormalized()
	var rumo := base.inverse()*(morador.olhar_para-origem)
	var alvo := Vector2.ZERO
	if rumo.length_squared() > .01 and rumo.normalized().z < .35:
		alvo.x = clampf(atan2(-rumo.x,-rumo.z),-.72,.72)
		alvo.y = clampf(atan2(rumo.y,Vector2(rumo.x,rumo.z).length()),-.35,.25)
	giro = giro.lerp(alvo,1.0-exp(-9.0*dt))
	var ref := e.global_basis.orthonormalized().inverse()*base
	if _pescoco >= 0: _virar(e,_pescoco,ref,.32)
	_virar(e,_cabeca,ref,.68 if _pescoco >= 0 else 1.0)

func _virar(e: Skeleton3D, osso: int, ref: Basis, peso: float) -> void:
	var pose := e.get_bone_global_pose(osso)
	pose.basis = ref * Basis.from_euler(Vector3(giro.y,giro.x,0)*peso) * ref.inverse() * pose.basis
	e.set_bone_global_pose(osso,pose)
