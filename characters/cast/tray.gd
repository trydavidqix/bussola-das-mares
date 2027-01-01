extends SkeletonModifier3D
## Depois de PoseAlvo, aproximar os pulsos e apoiar o prato nas duas palmas.
var objeto: Node3D
var pontos := [Vector3.ZERO,Vector3.ZERO]
var maos: Array[Dictionary] = []

func ligar(prato: Node3D) -> void:
	objeto = prato
	var s := get_skeleton()
	for l: String in ["E","D"]:
		var id := func(k: String) -> int: return s.find_bone(k+l)
		var ponto := func(k: String) -> Vector3: return s.get_bone_global_rest(id.call(k)).origin
		var meio: Vector3 = ponto.call("medio1")-ponto.call("mao")
		var lado: Vector3 = ponto.call("indicador1")-ponto.call("minimo1")
		var x := lado.slide(meio.normalized()).normalized()
		var base := Basis(x,meio.normalized(),x.cross(meio.normalized()))
		maos.append({"a":id.call("braco"),"b":id.call("antebraco"),"c":id.call("mao"),
			"polegar":id.call("polegar1"),"base":base.inverse(),"u":ponto.call("antebraco")-ponto.call("braco"),
			"v":ponto.call("mao")-ponto.call("antebraco"),"meio":meio})
	s.skeleton_updated.connect(_acompanhar)

func _process_modification_with_delta(_dt: float) -> void:
	var s := get_skeleton()
	var peito := s.get_bone_global_pose(s.find_bone("peito")).origin
	for i in 2:
		var m := maos[i]
		var sinal := 1. if i==0 else -1.
		var ombro := s.get_bone_global_pose(m.a)
		var pulso := peito+Vector3(sinal*.145,-.178-sinal*.0032,.364)
		var direcao := ombro.origin.direction_to(pulso)
		var u: Vector3 = m.u
		var v: Vector3 = m.v
		var d := minf(ombro.origin.distance_to(pulso),u.length()+v.length()-.001)
		var t := (u.length_squared()-v.length_squared()+d*d)/(2.*d)
		var fora := Vector3(sinal*.38,-1.,-.14).slide(direcao).normalized()
		var superior := direcao*t+fora*sqrt(maxf(0.,u.length_squared()-t*t))
		ombro.basis = Basis(Quaternion(u.normalized(),superior.normalized()))
		s.set_bone_global_pose(m.a,ombro)
		var cotovelo := s.get_bone_global_pose(m.b)
		cotovelo.basis = Basis(Quaternion(v.normalized(),(direcao*d-superior).normalized()))
		s.set_bone_global_pose(m.b,cotovelo)
		var mao := s.get_bone_global_pose(m.c)
		var dedos := Vector3(-.25*sinal,0.,1.).normalized()
		var lateral := Vector3.UP.cross(dedos)*sinal
		mao.basis = Basis(lateral,dedos,lateral.cross(dedos))*m.base
		s.set_bone_global_pose(m.c,mao)
		# Afastar a primeira falange da borda e manter a unha para fora.
		var polegar := s.get_bone_global_pose(m.polegar)
		polegar.basis = Basis(lateral,sinal*.49)*polegar.basis
		s.set_bone_global_pose(m.polegar,polegar)
		# Pontos de contato medidos nas duas polpas da malha em repouso.
		var polpa := Vector3(.359240,.658159,.038001) if i==0 else Vector3(-.366271,.658041,.037402)
		var guia: int = s.find_bone("minimo2"+("E" if i==0 else "D"))
		var p := s.get_bone_global_pose(guia)*(s.get_bone_global_rest(guia).affine_inverse()*polpa)
		# A pele recebe mais de uma influência. Compensar a distância entre
		# o osso guia e a superfície medida em cada mão, em metros.
		var pele := .00212 if i==0 else .00168
		pontos[i] = Vector3((mao*(m.meio*.92)).x,p.y+pele,(mao*(m.meio*.92)).z+.052)

func _acompanhar() -> void:
	if not is_instance_valid(objeto) or not objeto.is_inside_tree(): return
	if get_skeleton().get_parent().get_parent().nivel < 0: return
	var centro: Vector3 = (pontos[0]+pontos[1])*.5
	centro.y = maxf(pontos[0].y,pontos[1].y)+.0001
	objeto.global_position = get_skeleton().to_global(centro)
	objeto.show()