extends RefCounted
# O banco tem braços em T, a guarda em A. Cada segmento recebe
# sua própria correção de repouso, no referencial global do esqueleto.
const BANCO = preload("res://combat/golpes.res")
const ARMAS = preload("res://combat/armas.res")
const CLIPES = ["Sword_Regular_A","Sword_Regular_B","Sword_Regular_C","Sword_Heavy_Combo","Hit_Chest","Hit_Knockback","OverhandThrow","Sword_Block","Sword_Idle","Sword_Dash"]
var pares := {}
var eixos := {}

func instalar(modelo: Skeleton3D, rig: Skeleton3D, ap: AnimationPlayer, arma: MeshInstance3D, tipo: String) -> void:
	for i in rig.get_bone_count():
		var nome := str(rig.get_bone_name(i))
		if not nome.begins_with("dedos"): pares[str(OssosBussola.nome(modelo,nome))] = nome
	for lado in ["E","D"]:
		for par in [["braco","antebraco"],["antebraco","mao"],["mao","medio1"]]:
			var id := rig.find_bone(par[0]+lado)
			var filho := rig.find_bone(par[1]+lado)
			var dir := rig.get_bone_global_rest(filho).origin-rig.get_bone_global_rest(id).origin
			eixos[OssosBussola.nome(modelo,par[0]+lado)] = Quaternion(dir.normalized(),Vector3.LEFT if lado=="D" else Vector3.RIGHT)
	var lib := AnimationLibrary.new()
	for nome: String in CLIPES:
		var fonte: Animation = BANCO.get_animation(nome)
		var clip := Animation.new()
		clip.length = fonte.length
		for i in fonte.get_track_count():
			var osso := str(fonte.track_get_path(i).get_subname(0))
			if osso=="root" or not pares.has(osso) or fonte.track_get_type(i)!=Animation.TYPE_ROTATION_3D: continue
			var id := modelo.find_bone(osso)
			var pai := modelo.get_bone_parent(id)
			var antes: Quaternion = eixos.get(str(modelo.get_bone_name(pai)),Quaternion.IDENTITY)
			var depois: Quaternion = eixos.get(osso,Quaternion.IDENTITY)
			var base := antes.inverse()*modelo.get_bone_global_rest(pai).basis.get_rotation_quaternion()
			var volta := modelo.get_bone_global_rest(id).basis.get_rotation_quaternion().inverse()*depois
			var t := clip.add_track(Animation.TYPE_ROTATION_3D)
			clip.track_set_path(t,NodePath("Rig:"+pares[osso]))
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

