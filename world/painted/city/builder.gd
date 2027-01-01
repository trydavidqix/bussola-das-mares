extends Node3D
## Posições em metros, giro em graus. y absoluto substitui a altura do terreno.
const DIR := "res://world/painted/city/"
const Feira := preload("fair.gd")

func montar(ilha: Node3D, lista := DIR+"list.json") -> void:
	preload("res://world/vegetation/wind.gd").instalar(self)
	var catalogo := {}
	for item in JSON.parse_string(FileAccess.get_file_as_string(DIR+"pieces/catalog.json")):
		catalogo[item.nome] = DIR+"pieces/"+item.familia+"/"+item.nome+".scn"
	var feira := Feira.new()
	feira.name = "Soltos"
	feira.piso = ilha.altura
	add_child(feira)
	var lotes := {}
	var superficies := {}
	for q in JSON.parse_string(FileAccess.get_file_as_string(lista)):
		var grupo := get_node_or_null(q.grupo)
		if not grupo:
			grupo = Node3D.new()
			grupo.name = q.grupo
			add_child(grupo)
		var n: Node3D = load(catalogo[q.peca]).instantiate()
		n.name = q.nome
		n.position = Vector3(q.x, q.y if q.has("y") else ilha.altura(q.x,q.z), q.z)
		n.rotation_degrees.y = q.giro
		n.scale = Vector3.ONE*q.escala
		# As fiadas do cais se cruzam nas curvas. Desnivel milimetrico
		# so nas lajes, para nao criar degrau de colisao.
		if q.peca=="cais" and lista==DIR+"list.json":
			var indice:=int(String(q.nome).get_slice("_",1))
			n.get_node("Pedra").position.y=.004*(indice%3)
		# Ajustar antes de gravar a transformação no MultiMesh.
		if q.peca=="lampiao" and q.grupo=="Luzes" and lista==DIR+"list.json":
			var poste: Node3D = grupo.get_child(-1)
			n.position.y = poste.position.y+1.98
		# Manter o corpo da banca para que Soltos possa retirar o apoio ao quebrar.
		var bandeira: bool = q.peca in ["bandeira", "bandeirolas"]
		if bandeira or q.peca.begins_with("casa_") or q.peca == "carroca" or q.peca.begins_with("banca_"):
			var visual: MeshInstance3D = n.get_node("Fachada" if q.peca.begins_with("casa_") else "LOD0")
			var forma: CollisionShape3D = n.find_children("*","CollisionShape3D",true,false)[0]
			if not superficies.has(visual.mesh):
				superficies[visual.mesh] = _haste(visual.mesh, q.peca == "bandeira") if bandeira else visual.mesh.create_trimesh_shape()
			forma.shape = superficies[visual.mesh]
			forma.transform = forma.get_parent().transform.affine_inverse() * visual.transform
		if q.peca in ["oficina", "hospedaria", "vila_1", "vila_3", "lanco", "poste", "placa", "pier", "escada", "armazem", "molhe"]:
			# As caixas internas deixam beirais, ameias e travessas sem apoio.
			var nome_parte: String = {"lanco":"Pedra","escada":"Pedra","pier":"Pier","molhe":"Arco"}.get(q.peca,"LOD0")
			for parte in n.find_children(nome_parte,"MeshInstance3D",true,false):
				if not superficies.has(parte.mesh):
					superficies[parte.mesh] = parte.mesh.create_trimesh_shape()
				var apoio := StaticBody3D.new()
				var superficie := CollisionShape3D.new()
				superficie.shape = superficies[parte.mesh]
				apoio.add_child(superficie)
				parte.add_child(apoio)
		grupo.add_child(n)
		if feira.registrar(n,q.peca): continue
		var celula := (n.position/24.).floor()
		for m in n.find_children("*","MeshInstance3D",true,false):
			var chave := [grupo,celula,q.peca,n.get_path_to(m)]
			if not lotes.has(chave): lotes[chave] = []
			lotes[chave].append(m)
	for chave in lotes:
		if lotes[chave].size()>1: _juntar(chave[0],lotes[chave])
	feira.montar()

func _juntar(grupo: Node3D, partes: Array) -> void:
	var modelo: MeshInstance3D = partes[0]
	var lote := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = modelo.mesh
	mm.instance_count = partes.size()
	lote.multimesh = mm
	lote.material_override = modelo.material_override
	lote.visibility_range_begin = modelo.visibility_range_begin
	lote.visibility_range_end = modelo.visibility_range_end
	lote.cast_shadow = modelo.cast_shadow
	grupo.add_child(lote)
	var limites := AABB()
	var inversa := grupo.global_transform.affine_inverse()
	for i in partes.size():
		var m: MeshInstance3D = partes[i]
		var pose := inversa*m.global_transform
		mm.set_instance_transform(i, pose)
		var caixa := pose*(m.custom_aabb if m.custom_aabb.has_volume() else m.get_aabb())
		limites = limites.merge(caixa) if i else caixa
		m.hide()
	# Mesmo centro para que as três malhas troquem no mesmo quadro.
	mm.custom_aabb = limites

# As caixas de fábrica ficam no centro do pano. Usar só o poste, a base e a travessa.
func _haste(malha: Mesh, grande: bool) -> ConcavePolygonShape3D:
	var faces := malha.get_faces()
	var solidas := PackedVector3Array()
	for i in range(0, faces.size(), 3):
		var centro := (faces[i]+faces[i+1]+faces[i+2])/3.
		if grande:
			if centro.x > -.06 and centro.y > .38 and centro.y < 2.54: continue
		elif centro.x > -.72: continue
		for k in 3: solidas.append(faces[i+k])
	var forma := ConcavePolygonShape3D.new()
	forma.backface_collision = true
	forma.set_faces(solidas)
	return forma
