extends RefCounted

## Só as instâncias novas recebem esta variante. Reaproveita a pintura
## original (texturas da ilha, tintas da vila, luz e neblina inclusive).
## Não há outra cópia da receita de cores para manter em sincronia.
const RELEVO := preload("res://effects/relief.gdshaderinc")
const PISOS := {
	"res://world/lighthouse/lighthouse_ground.gdshader": &"restinga",
	"res://world/village/coastal_scrub.gdshader": &"restinga",
	"res://world/hamlet/ground.gdshader": &"campo",
	"res://art/shaders/ground.gdshader": &"praia",
}

var variantes := {}

func variante(tinta: ShaderMaterial, cabecalho: String, antes: String, depois: String,
		fim: String = "") -> ShaderMaterial:
	var fonte := tinta.shader
	var nome := fonte.resource_path
	var copia := tinta.duplicate() as ShaderMaterial
	if not variantes.has(nome):
		var codigo := fonte.code
		# A cópia não tem caminho próprio para resolver includes relativos.
		for linha in codigo.split("\n"):
			if linha.strip_edges().begins_with('#include "'):
				var rel := linha.get_slice('"',1)
				if rel.is_relative_path():
					codigo = codigo.replace(linha,linha.replace(rel,nome.get_base_dir().path_join(rel)))
		if not fim.is_empty():
			codigo = _inserir(codigo,"fragment","",fim)
		codigo = _inserir(codigo,"vertex",antes,depois)
		var v := codigo.find("void vertex(")
		if v<0:
			push_error("Material de chão sem função vertex em "+nome)
			return null
		codigo = codigo.insert(v,"\n"+cabecalho+"\n")
		var shader := Shader.new()
		shader.code = codigo
		variantes[nome] = shader
	copia.shader = variantes[nome]
	return copia

static func _inserir(codigo: String, metodo: String, inicio: String, fim: String) -> String:
	var p := codigo.find("void "+metodo+"(")
	var a := codigo.find("{",p)
	if p<0 or a<0: return codigo
	var nivel := 1
	var b := a+1
	while nivel>0 and b<codigo.length():
		if codigo[b]=="{": nivel += 1
		elif codigo[b]=="}": nivel -= 1
		b += 1
	return codigo.insert(b-1,"\n"+fim+"\n").insert(a+1,"\n"+inicio+"\n")

func terreno(tinta: ShaderMaterial) -> ShaderMaterial:
	return variante(tinta,RELEVO.code,
		"fx_interpolar(INSTANCE_ID, VERTEX, NORMAL, COLOR);",
		"""
		vec3 fx_pos = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
		fx_nivel = fx_pos.y;
		fx_solo = fx_pos.xz;
		VERTEX.y += fx_cota(fx_ler(fx_solo));
		""",
		"fx_pintar(ALBEDO, NORMAL, ROUGHNESS, mat3(VIEW_MATRIX), fx_ler(fx_solo), fx_nivel);")
