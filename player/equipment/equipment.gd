extends Node
## O menino olha para +Z no espaço do esqueleto. Os itens usam metros.
const Itens = preload("res://player/equipment/items.gd")
var presilhas := {}

func vestir(modelo: ModeloPersonagem, id: StringName) -> void:
	if presilhas.has(id): return
	var rig := modelo.esqueleto
	var faixa := id == &"faixa"
	var osso := rig.find_bone("Head" if faixa else "spine_03")
	if osso < 0:
		push_error("Falta o osso de apoio de " + String(id))
		return
	var apoio := BoneAttachment3D.new()
	apoio.name = "Apoio_" + String(id)
	rig.add_child(apoio)
	apoio.bone_idx = osso
	var peca: Node3D = Itens.new().montar(id, true)
	# montar normaliza a base para pousar na mesa. Recupera a origem de construção.
	var pose := Transform3D.IDENTITY
	if faixa:
		pose.origin = Vector3(0, .964, 0)
	else:
		pose = Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, .12), Vector3(0, .604, -.128))
	pose.origin += pose.basis.y * float(peca.get_meta("base"))
	peca.transform = rig.get_bone_global_rest(osso).affine_inverse() * pose
	apoio.add_child(peca)
	presilhas[id] = apoio
