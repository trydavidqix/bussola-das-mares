extends RefCounted
## Caixa sólida para os ensaios de corpo.

static func criar(pai: Node3D, pos: Vector3, tam: Vector3, grupo: StringName = &"") -> StaticBody3D:
	var corpo := StaticBody3D.new()
	corpo.position = pos
	var forma := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = tam
	forma.shape = caixa
	corpo.add_child(forma)
	if grupo != &"":
		corpo.add_to_group(grupo)
	pai.add_child(corpo)
	return corpo
