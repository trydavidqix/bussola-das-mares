extends RefCounted

# A ordem dos vertices muda quando o elenco recebe uma nova malha.
# Selecionar os pes do modelo carregado e reaproveitar a pose de cada osso.
# Extremos encontrados nas transicoes entre poses. Sao pontos extras,
# pois uma reexportacao do modelo pode mudar a ordem dos vertices.
const EXTREMOS := {
	"pirata":[492,2004,2023,2290,4284],
	"vigia":[850,2471,4009,4010,4043,6872,7252],
	"contramestre":[871,874,1182,2560,4342,4343,9790],
}
var poses: Array[Transform3D]=[]
var indices := PackedInt32Array()
var rig: Skeleton3D
var bones := PackedInt32Array()
var vinculos := PackedVector3Array()
var pesos := PackedFloat32Array()
var fim := PackedInt32Array()
var relativa: Transform3D

func _init(nome: String, ator: Node3D) -> void:
	var m := ator.get_node_or_null("Skeleton3D/Corpo") as MeshInstance3D
	if not m or not m.skin: return
	rig=m.get_node(m.skeleton) as Skeleton3D
	relativa=ator.global_transform.affine_inverse()*m.global_transform
	var dados := m.mesh.surface_get_arrays(0)
	var v: PackedVector3Array=dados[Mesh.ARRAY_VERTEX]
	var ids: PackedInt32Array=dados[Mesh.ARRAY_BONES]
	var w: PackedFloat32Array=dados[Mesh.ARRAY_WEIGHTS]
	var largura := ids.size()/v.size()
	var usados := {}
	var sola := {}
	var alturas := {}
	for i in v.size():
		var p := relativa*v[i]
		if p.y>.18: continue
		var celula := Vector2i(floori(p.x/.014),floori(p.z/.014))
		if p.y<float(alturas.get(celula,INF)):
			alturas[celula]=p.y
			sola[celula]=i
	var pontos := sola.values()
	for i: int in EXTREMOS.get(nome,[]):
		if i<v.size() and (relativa*v[i]).y<=.18 and not pontos.has(i):
			pontos.append(i)
	for i: int in pontos:
		for k in largura:
			var j := i*largura+k
			if w[j]<=.00001: continue
			var id := ids[j]
			if not usados.has(id):
				var osso := m.skin.get_bind_bone(id)
				if osso<0: osso=rig.find_bone(m.skin.get_bind_name(id))
				usados[id]=bones.size()
				bones.append(osso)
				poses.append(Transform3D.IDENTITY)
			indices.append(usados[id])
			vinculos.append(m.skin.get_bind_pose(id)*v[i])
			pesos.append(w[j])
		fim.append(indices.size())

func altura() -> float:
	if fim.is_empty(): return 0.
	for j in bones.size():
		var pose := rig.get_bone_global_pose(bones[j]) if bones[j]>=0 else Transform3D.IDENTITY
		poses[j]=relativa*pose
	var baixo := INF
	var i := 0
	for limite: int in fim:
		var y := 0.
		while i<limite:
			y+=(poses[indices[i]]*vinculos[i]).y*pesos[i]
			i+=1
		baixo=minf(baixo,y)
	return -baixo
