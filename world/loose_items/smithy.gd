extends "res://world/city/city_ironwork.gd"
## Mesmo pintor da ForjaMestre. Separamos as peças na construção, depois de
## _assentar alinhar cada ferramenta e antes de juntar a decoração fixa.
const Objetos := preload("res://world/kit/props.gd")
var pecas: Array[Dictionary] = []
var carvoes := false


static func _adotar(sistema: Node3D, pai: Node3D, zona: AABB, modelos: Dictionary) -> void:
	# Malha e corpo do kit são irmãos. Só adotar o par coincidente dentro da zona.
	for n in pai.get_children():
		if not n is MeshInstance3D or not zona.has_point(n.position): continue
		for modelo: String in modelos:
			if n.mesh != Objetos.malha(modelo): continue
			for c in pai.get_children():
				if c is StaticBody3D and c.position.is_equal_approx(n.position) and str(c.name).begins_with(modelo.capitalize()):
					var id: int = sistema.incluir(modelos[modelo], modelo, n.mesh, n.transform)
					# Reutiliza o volume sólido original até a peça sair do lugar.
					sistema.itens[id].obstaculo = c
					n.hide()
					n.queue_free()
					break
			break


static func exterior(sistema: Node3D, cidade: Node3D, centro: Vector3) -> void:
	_adotar(sistema, cidade, AABB(centro - Vector3(5,1,1), Vector3(10,2,4)), {"barril":"barril", "balde":"ferro"})
	_adotar(sistema, cidade, AABB(Vector3(9,4,-66), Vector3(2,1,3)), {"banco":"banco"})


func interior(sistema: Node3D, sala: Node3D) -> void:
	# Os caixotes do caminho da janela, a bancada e a bigorna são apoios fixos.
	_adotar(sistema, sala, AABB(Vector3(-5,-1,0), Vector3(2,2,4)), {"barril":"barril"})
	var cesto_id := -1
	for q in pecas:
		var suporte := cesto_id if q.tipo == "carvao" else -1
		var id: int = sistema.incluir(q.tipo, q.nome, q.mesh, q.pose, q.tom, -1, suporte)
		if q.tipo == "cesto": cesto_id = id
	pecas.clear()


func _marca(tipo_item: String, nome: String, tom := Color.WHITE) -> void:
	pecas.append({"tipo":tipo_item, "nome":nome, "tom":tom, "v":v.size(), "ix":ix.size()})


func _fim() -> void:
	pecas.back().fim = v.size()
	pecas.back().ate = ix.size()


func tenaz(p: Vector3, a: float, deitada := false) -> void:
	_marca("ferro", "tenaz_%d" % pecas.size())
	super(p, a, deitada)
	_fim()


func martelo(p: Vector3, a: float, t := 1., deitado := false) -> void:
	_marca("ferro", "martelo_%d" % pecas.size())
	super(p, a, t, deitado)
	_fim()


func lamina(p: Vector3, curva: float) -> void:
	_marca("ferro", "lamina")
	super(p, curva)
	_fim()


func vaso(p: Vector3, t := 1., c: Variant = "c56033") -> void:
	_marca("vaso", "vaso_forja")
	super(p, t, c)
	_fim()


func cesto(p: Vector3, r: float, h: float) -> void:
	_marca("cesto", "cesto_forja")
	super(p, r, h)
	_fim()
	carvoes = true


func bola(p: Vector3, r: Vector3, c: Variant, n := 8) -> void:
	if carvoes:
		_marca("carvao", "carvao", Color(c))
		super(p, r, "ffffff", n)
		_fim()
	else:
		super(p, r, c, n)


func juntar(pai: Node3D, nome: String, dist := 0., sombra := true) -> MeshInstance3D:
	if nome == "Oficio":
		# De trás para frente para preservar todos os intervalos ainda não lidos.
		for i in range(pecas.size() - 1, -1, -1):
			var q := pecas[i]
			var pontos := v.slice(q.v, q.fim)
			var centro := Vector3.ZERO
			for pt in pontos: centro += pt
			centro /= pontos.size()
			for k in pontos.size(): pontos[k] -= centro
			var a := []
			a.resize(Mesh.ARRAY_MAX)
			a[Mesh.ARRAY_VERTEX] = pontos
			a[Mesh.ARRAY_NORMAL] = ns.slice(q.v, q.fim)
			a[Mesh.ARRAY_COLOR] = col.slice(q.v, q.fim)
			a[Mesh.ARRAY_TEX_UV] = bordas.slice(q.v, q.fim)
			var indices := ix.slice(q.ix, q.ate)
			for k in indices.size(): indices[k] -= int(q.v)
			a[Mesh.ARRAY_INDEX] = indices
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			mesh.surface_set_material(0, mat)
			q.mesh = mesh
			q.pose = Transform3D(Basis.IDENTITY, centro)
			v = v.slice(0, q.v) + v.slice(q.fim)
			ns = ns.slice(0, q.v) + ns.slice(q.fim)
			col = col.slice(0, q.v) + col.slice(q.fim)
			bordas = bordas.slice(0, q.v) + bordas.slice(q.fim)
			ix = ix.slice(0, q.ix) + ix.slice(q.ate)
			for k in range(q.ix, ix.size()): ix[k] -= int(q.fim) - int(q.v)
	return super(pai, nome, dist, sombra)
