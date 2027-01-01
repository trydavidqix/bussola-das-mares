## O que todas as ilhas pintadas partilham: altura do chão, luz e hora do céu.
extends "res://world/painted/beach.gd"

const LOCAL := DIR+"starting_island/"
const PASSO := 512.0/1023.0
var acabamento: CanvasLayer
var firmamento: MeshInstance3D
var ar_livre: Environment
var sol_exterior: DirectionalLight3D
var hora_exterior := 0.0
var marcas := {}
var folhagem: Array[ShaderMaterial] = []
var copa: ShaderMaterial
var rio: ShaderMaterial

func altura(x: float,z: float) -> float:
	var u := clampf(x/PASSO+511.5,0,1022.999)
	var v := clampf(z/PASSO+511.5,0,1022.999)
	var i := int(v)*1024+int(u)
	var f := u-floorf(u)
	return lerpf(lerpf(alturas[i],alturas[i+1],f),lerpf(alturas[i+1024],alturas[i+1025],f),v-floorf(v))


func iluminar(sol: Color, ambiente: Color, ceu: Color, hora := 0.0) -> void:
	_hora_do_ceu(hora)
	for m: ShaderMaterial in [chao,pedra,rio,mar] + folhagem:
		m.set_shader_parameter("luz_sol",Vector3(sol.r,sol.g,sol.b))
		m.set_shader_parameter("luz_ambiente",Vector3(ambiente.r,ambiente.g,ambiente.b))
		m.set_shader_parameter("luz_ceu",Vector3(ceu.r,ceu.g,ceu.b))


func _hora_do_ceu(h: float) -> void:
	hora_exterior = h
	chao.set_shader_parameter("noite",smoothstep(1.,2.,h))
	nuvens.set_shader_parameter("hora",h)
	mar.set_shader_parameter("hora_pintada",h)
	var tarde := smoothstep(0.,1.,h)
	var noite := smoothstep(1.,2.,h)
	ar_livre.ambient_light_color = Color("d1dcff").lerp(Color("edb9ae"),tarde).lerp(Color("91b5fa"),noite)
	ar_livre.ambient_light_energy = lerpf(lerpf(.52,.46,tarde),.34,noite)
	ar_livre.glow_enabled = h > .5
	ar_livre.glow_intensity = smoothstep(.5,1.3,h)*.48
	ar_livre.glow_hdr_threshold = 1.0


func _detalhes():
	pedra = _material("pedra")
	nuvens = _material("firmamento")
	var fundo := MeshInstance3D.new()
	var tela := QuadMesh.new()
	tela.size = Vector2(2,2)
	tela.material = nuvens
	fundo.mesh = tela
	fundo.custom_aabb = AABB(Vector3.ONE*-500,Vector3.ONE*1000)
	fundo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(fundo)

	var camada := CanvasLayer.new()
	var folha := ColorRect.new()
	folha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	folha.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	folha.material = _material("aguada")
	# A primeira camada 2D recebe apenas o quadro 3D, antes de qualquer controle.
	camada.layer = -1
	acabamento = camada
	firmamento = fundo
	ar_livre = Environment.new()
	ar_livre.background_mode = Environment.BG_COLOR
	ar_livre.background_color = Color("beddeb")
	ar_livre.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_hora_do_ceu(0.)
	camada.add_child(folha)
	add_child(camada)


func _marcar_lugares(pasta: String) -> void:
	for d in JSON.parse_string(FileAccess.get_file_as_string(pasta+"places.json")):
		var lugar := Marker3D.new()
		lugar.name = d.name
		lugar.set_meta("id",d.id)
		lugar.position = Vector3(d.x,altura(d.x,d.z),d.z)
		add_child(lugar)
		marcas[d.id]=lugar
