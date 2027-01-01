extends RefCounted
## Catálogo de escala e pigmentos. Uma superfície e dois LODs nativos por malha.
const PALETA := preload("palette.gd")
const TINTA := preload("plant.gdshader")
const BASE := "res://world/nature/stock/"
var materiais := {}
var mapas := {}

func _textura(nome: String, imagem: Image) -> ImageTexture:
	if not mapas.has(nome):
		mapas[nome] = ImageTexture.create_from_image(imagem)
	return mapas[nome]

func exemplar(id: int, metros := 0.0) -> MeshInstance3D:
	var dados: Array = PALETA.ITENS[id]
	var mesh: ArrayMesh = load(BASE + str(id) + ".res")
	var a := maxf(.001,mesh.get_aabb().size.y)
	if not materiais.has(id):
		var mat := ShaderMaterial.new()
		mat.shader = TINTA
		mat.set_shader_parameter("pedra",dados[0]==7)
		var nome: String = mesh.get_meta("mapa")
		mat.set_shader_parameter("mapa",_textura(nome,load(BASE + nome + ".res")))
		mat.set_shader_parameter("casca",_textura("fibra",preload("res://world/village/fibra.res")) if dados[0]==0 else _textura("casca",preload("res://world/village/casca.res")))
		mat.set_shader_parameter("tintas",preload("res://world/village/painting/tintas.res"))
		mat.set_shader_parameter("altura",a)
		mat.set_shader_parameter("rigido",mesh.get_meta("rigido") or dados[0] in [7,8,9])
		mat.set_shader_parameter("mar",dados[0]>=9)
		mat.set_shader_parameter("tinta",dados[3])
		materiais[id] = mat
	var no := MeshInstance3D.new()
	no.name = "Flora%d" % id
	no.mesh = mesh
	no.material_override = materiais[id]
	no.extra_cull_margin = .45
	no.scale = Vector3.ONE * (metros if metros>0.0 else float(dados[2])) / a
	return no
