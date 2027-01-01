extends RefCounted

const FLORA := preload("flora.gd")
# id, x, z, altura, giro. Pontos no referencial da ilha ou da bacia.
const PRAIA := [
	[12,-9.16,11.44,6.61,1.9],
	[460,-1.42,8.19,2.18,.35], [462,-2.12,8.38,1.07,2.1],
	[461,-1.49,8.58,.88,3.278], [463,-2.56,8.63,.98,.27],
	[464,-4.23,8.63,.52,2.2]
]
const BANCO := [
	[632,-23.46,14.61,.94,.4], [637,-23.09,15.22,.63,2.1],
	[638,-20.47,14.28,1.0,1.2], [635,-21.02,14.63,.56,2.3],
	[546,-19.83,14.68,.46,2.14]
]

## Uma superfície por canteiro com índices para as três distâncias.
## Os seis samplers apontam para as imagens comprimidas do próprio acervo.
static func montar(pai: Node3D, relevo: Callable, mar: bool) -> void:
	var folhagem := pai.get_node_or_null("Folhagem") as MeshInstance3D if not mar else null
	if pai.has_node("Canteiro") or (folhagem and folhagem.has_meta(&"praia")): return
	var flora := FLORA.new()
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	var pos := PackedVector3Array()
	var normais := PackedVector3Array()
	var cores := PackedColorArray()
	var uv := PackedVector2Array()
	var dados := PackedVector2Array()
	var indices: Array[PackedInt32Array] = [PackedInt32Array(),PackedInt32Array(),PackedInt32Array()]
	var mat: ShaderMaterial
	var camada := 0
	for linha: Array in (BANCO if mar else PRAIA):
		var id: int = linha[0]
		var x: float = linha[1]
		var z: float = linha[2]
		var h: float = linha[3]
		var y: float = relevo.call(x,z)
		var modelo := flora.exemplar(id,h)
		modelo.position = Vector3(x,y-minf(.24,h*.135),z)
		modelo.rotation.y = linha[4]
		if id == 461:
			# A costela-de-adão cresce para fora da encosta com o centro
			# dos pecíolos apoiado na face visível do terreno.
			modelo.basis = Basis(Vector3.BACK, .306) * Basis(Vector3.RIGHT, 1.096) * modelo.basis
			# A face triangulada fica acima do relevo analítico neste ponto.
			modelo.position.y = 2.07
		var tinta: ShaderMaterial = modelo.material_override
		if camada == 0:
			mat = tinta
			mat.set_shader_parameter("lote",true)
		else:
			mat.set_shader_parameter("mapa%d" % camada,tinta.get_shader_parameter("mapa"))
		mat.set_shader_parameter("tom%d" % camada,tinta.get_shader_parameter("tinta"))
		var malha: ArrayMesh = modelo.mesh
		var b := malha.surface_get_arrays(0)
		var s: Dictionary = malha.get("_surfaces")[0]
		var inicio := pos.size()
		var giro := modelo.basis.orthonormalized()
		for i in s.vertex_count:
			var p: Vector3 = b[Mesh.ARRAY_VERTEX][i]
			if id == 461:
				# Prolonga apenas o pé dos talos até a rocha. As bordas das
				# folhas pendem mais baixo que o pé no modelo de origem.
				var local := p * modelo.scale
				var raio := Vector2(local.x, local.z).length()
				var pe := (1.0 - smoothstep(.10, .24, raio)) * (1.0 - smoothstep(.15, .34, local.y))
				p.y -= .102 * pe / modelo.scale.y
			pos.append(modelo.transform*p)
			normais.append(giro*b[Mesh.ARRAY_NORMAL][i])
			var c: Color = b[Mesh.ARRAY_COLOR][i]
			c.a = clampf(p.y*modelo.scale.y/h,0.,1.)
			cores.append(c)
			var info: Vector2 = b[Mesh.ARRAY_TEX_UV2][i]
			info.y += camada*2.
			dados.append(info)
		uv.append_array(b[Mesh.ARRAY_TEX_UV])
		for i: int in b[Mesh.ARRAY_INDEX]: indices[0].append(inicio+i)
		for k in [1,2]:
			var bytes: PackedByteArray = s.lods[k*2-1]
			for i in bytes.size()/2: indices[k].append(inicio+bytes.decode_u16(i*2))
		camada += 1
		modelo.free()
	a[Mesh.ARRAY_VERTEX] = pos
	a[Mesh.ARRAY_NORMAL] = normais
	a[Mesh.ARRAY_COLOR] = cores
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = dados
	a[Mesh.ARRAY_INDEX] = indices[0]
	var lods := {.006:indices[1],.018:indices[2]}
	if folhagem:
		# A ilha já reúne a vegetação em Folhagem. Mantém o material e os
		# vértices da relva na superfície original, acrescentando só uma.
		var destino := folhagem.mesh as ArrayMesh
		destino.surface_set_material(0,folhagem.material_override)
		folhagem.material_override = null
		destino.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],lods)
		destino.surface_set_material(destino.get_surface_count()-1,mat)
		folhagem.extra_cull_margin = .45
		folhagem.set_meta(&"praia",true)
		return
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],lods)
	var no := MeshInstance3D.new()
	no.name = "Canteiro"
	no.mesh = malha
	no.material_override = mat
	no.extra_cull_margin = .45
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.visibility_range_end = 24.0 if mar else 85.0
	no.visibility_range_end_margin = 1.0
	pai.add_child(no)
