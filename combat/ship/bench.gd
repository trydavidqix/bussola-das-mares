extends RefCounted
# O banco tem braços em T, a tripulação em A. Cada segmento recebe
# sua própria correção de repouso, no referencial global do esqueleto.
const BANCO = preload("res://combat/golpes.res")
const ARMAS = preload("res://combat/armas.res")
const CLIPES = ["Sword_Regular_A","Sword_Regular_B","Sword_Regular_C","Sword_Heavy_Combo","Hit_Chest","Hit_Knockback","OverhandThrow","Sword_Block","Sword_Idle","Sword_Dash"]
var pares := {"pelvis":"Hips","spine_01":"Spine","spine_02":"Spine1","spine_03":"Spine2","neck_01":"Neck","Head":"Head"}
var eixos := {}

func instalar(modelo: Skeleton3D, rig: Skeleton3D, ap: AnimationPlayer, arma: MeshInstance3D, tipo: String) -> void:
	for lado: String in ["Left","Right"]:
		var fim := "_l" if lado=="Left" else "_r"
		var nomes := ["Shoulder","Arm","ForeArm","Hand","UpLeg","Leg","Foot","ToeBase"]
		var ossos := ["clavicle","upperarm","lowerarm","hand","thigh","calf","foot","ball"]
		for i in nomes.size(): pares[ossos[i]+fim] = lado+nomes[i]
		for dedo: String in ["thumb","index","middle","ring","pinky"]:
			for i in range(1,4): pares[dedo+"_0"+str(i)+fim] = lado+"Hand"+dedo.capitalize()+str(i)
		for i in [1,2,3]:
			var id := rig.find_bone(lado+nomes[i])
			var filho := rig.find_bone(lado+("HandMiddle1" if i==3 else nomes[i+1]))
			var dir := rig.get_bone_global_rest(filho).origin-rig.get_bone_global_rest(id).origin
			eixos[ossos[i]+fim] = Quaternion(dir.normalized(),Vector3.LEFT if lado=="Right" else Vector3.RIGHT)
	var lib := AnimationLibrary.new()
	for nome: String in CLIPES:
		var fonte: Animation = BANCO.get_animation(nome)
		var clip := Animation.new()
		clip.length = fonte.length
		for i in fonte.get_track_count():
			var osso := str(fonte.track_get_path(i).get_subname(0))
			if not pares.has(osso) or fonte.track_get_type(i)!=Animation.TYPE_ROTATION_3D: continue
			var id := modelo.find_bone(osso)
			var pai := modelo.get_bone_parent(id)
			var antes: Quaternion = eixos.get(str(modelo.get_bone_name(pai)),Quaternion.IDENTITY)
			var depois: Quaternion = eixos.get(osso,Quaternion.IDENTITY)
			var base := antes.inverse()*modelo.get_bone_global_rest(pai).basis.get_rotation_quaternion()
			var volta := modelo.get_bone_global_rest(id).basis.get_rotation_quaternion().inverse()*depois
			var t := clip.add_track(Animation.TYPE_ROTATION_3D)
			clip.track_set_path(t,NodePath("Skeleton3D:"+pares[osso]))
			for k in fonte.track_get_key_count(i):
				var q: Quaternion = fonte.track_get_key_value(i,k)
				clip.rotation_track_insert_key(t,fonte.track_get_key_time(i,k),(base*q*volta).normalized())
		lib.add_animation(nome,clip)
	ap.add_animation_library("duelo",lib)
	var pega: Transform3D = ARMAS.get_meta("ossos").pega
	var mao := modelo.get_bone_global_rest(modelo.find_bone("hand_r")).basis
	var base_mao := Basis((eixos.hand_r as Quaternion).inverse())*mao
	arma.mesh = ARMAS.get_meta("pecas")[&"machado" if tipo=="pesado" else &"espada"]
	arma.transform = Transform3D(base_mao*pega.basis,base_mao*pega.origin*1.24)
	arma.scale *= 1.48 if tipo=="capitao" else (1.3 if tipo=="pesado" else 1.05)

