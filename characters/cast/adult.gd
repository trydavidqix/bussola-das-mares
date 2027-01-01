extends "res://characters/model.gd"
## Ossos leves para o roteiro antes de a malha chegar. Os três GLBs partilham a
## mesma pose de referência e os vínculos por nome, inclusive os painéis de pano.
const Medidas = preload("res://characters/cast/measures.gd")
const Fila = preload("res://characters/cast/queue.gd")
const RostoAdulto = preload("res://characters/cast/face.gd")
const Movimento = preload("res://characters/cast/movement.gd")
const BIB := "res://characters/cast/motions.tres"
var id: String
var anim := AnimationPlayer.new()
var alvo := -1
var forcar := -2
var montar_na_carga := false
var _solicitado := ""
var _pendente: PackedScene
var _fonte: PackedScene
var _biblioteca: AnimationLibrary
var _pediu_biblioteca := false
var _visual: MeshInstance3D
var _tempo := 0.
var _clipe: StringName = &"parado"
var _ritmo := 1.
var _mistura := .1
var _movimento: Movimento
var _rig := Node3D.new()
var _martelo: BoneAttachment3D
var _prato: Node3D

func _init() -> void:
	nivel = -1  # a malha chega depois

func _ready() -> void:
	var dados: Array = Medidas.RIG[id]
	altura = dados[0]
	_rig.rotation.y = PI
	_rig.name = "Adulto"
	add_child(_rig)
	esqueleto = Skeleton3D.new()
	esqueleto.name = "Rig"
	_rig.add_child(esqueleto)
	for osso: Array in dados[1]:
		var i := esqueleto.add_bone(osso[0])
		if osso[1] >= 0: esqueleto.set_bone_parent(i,osso[1])
		esqueleto.set_bone_rest(i,Transform3D(Basis.IDENTITY,osso[2]))
	esqueleto.reset_bone_poses()
	_rig.add_child(anim)
	material = ShaderMaterial.new()
	material.shader = preload("res://characters/cast/face.gdshader")
	material.set_shader_parameter("olho_esq",dados[2])
	material.set_shader_parameter("olho_dir",dados[3])
	material.set_shader_parameter("labio",dados[4])
	material.set_shader_parameter("palpebra",dados[5])
	material.set_shader_parameter("listras",id=="marujo")
	material.set_shader_parameter("gola",id=="capitao")
	material.set_shader_parameter("avental",id=="mestre")
	material.set_shader_parameter("macio",.29)
	material.set_shader_parameter("borda",.14)
	_movimento = Movimento.new()
	esqueleto.add_child(_movimento)
	_movimento.ligar(self)
	_visual = MeshInstance3D.new()
	_visual.name = "Traje"
	_visual.mesh = ArrayMesh.new()
	esqueleto.add_child(_visual)
	_visual.skeleton = NodePath("..")
	var rosto := RostoAdulto.new(_visual)
	rosto.configurar()
	cara = rosto
	add_child(cara)
	cara.set_process(false)
	visibility_changed.connect(_visibilidade)
	if modelo:
		# Inspeção direta do GLB já carregado por uma ferramenta de cena.
		forcar = 0
		alvo = 0
		_pendente = modelo
		_biblioteca = load(BIB)
		montar()
	else:
		_ver_distancia()
		montar_na_carga = false

func _visibilidade() -> void:
	if forcar < 0 and not is_visible_in_tree() and alvo >= 0: _trocar(-1)
	_tempo = 0.

func preparar_entrada() -> void:
	forcar = 0
	_ver_distancia()
	var fila: Node = Fila.obter(get_tree())
	fila.adiantar(BIB)
	fila.adiantar(_solicitado)

func _process(dt: float) -> void:
	_tempo -= dt
	if _tempo <= 0.:
		_tempo = .10 + float(get_instance_id()%11)*.004
		_ver_distancia()

func _ver_distancia() -> void:
	var cam := get_viewport().get_camera_3d()
	var novo := -1
	if forcar >= -1:
		novo = forcar
	elif is_visible_in_tree() and cam:
		var d := global_position.distance_to(cam.global_position)
		if d < (8.5 if alvo == 0 else 7.0): novo = 0
		elif d < (20. if alvo in [0,1] else 18.): novo = 1
		elif d < (46. if alvo >= 0 else 42.): novo = 2
	if novo != alvo: _trocar(novo)

func _trocar(novo: int) -> void:
	alvo = novo
	_pendente = null
	_solicitado = ""
	if novo < 0:
		if _martelo: _martelo.hide()
		if is_instance_valid(_prato): _prato.hide()
		_fonte = null
		_visual.mesh = null
		_visual.skin = null
		material.set_shader_parameter("mapa",null)
		_biblioteca = null
		_pediu_biblioteca = false
		nivel = -1
		if anim.has_animation_library(&""):
			anim.stop(true)
			anim.remove_animation_library(&"")
		cara.set_process(false)
		_movimento.active = false
		return
	if nivel == novo: return
	_solicitado = ("res://characters/%s.glb" if novo==0 else "res://characters/cast/%s-meio.glb" if novo==1 else "res://characters/cast/%s-longe.glb") % id
	if montar_na_carga and novo <= 1:
		_biblioteca = load(BIB)
		_pendente = load(_solicitado)
		montar()
		return
	var fila: Node = Fila.obter(get_tree())
	if not _biblioteca and not _pediu_biblioteca:
		_pediu_biblioteca = true
		fila.pedir(self,BIB)
	fila.pedir(self,_solicitado)

func receber(caminho: String, recurso: Resource) -> void:
	if alvo < 0: return
	if caminho == BIB:
		_biblioteca = recurso
		_pediu_biblioteca = false
	elif caminho == _solicitado: _pendente = recurso

func montar() -> bool:
	if not _pendente or not _biblioteca or alvo < 0: return false
	# O esqueleto compartilhado já está na árvore. Ler apenas mesh e skin
	# evita criar e destruir outro rig inteiro a cada troca de nível.
	var dados := _pendente.get_state()
	var malha: Mesh
	var pele: Skin
	for i in dados.get_node_count():
		if dados.get_node_type(i) != &"MeshInstance3D": continue
		for j in dados.get_node_property_count(i):
			match dados.get_node_property_name(i,j):
				&"mesh": malha = dados.get_node_property_value(i,j)
				&"skin": pele = dados.get_node_property_value(i,j)
		break
	if not malha or not pele:
		push_error("Malha ou skin ausente em " + id)
		return false
	_fonte = _pendente
	var base := malha.surface_get_material(0) as BaseMaterial3D
	_visual.mesh = malha
	_visual.skin = pele
	material.set_shader_parameter("mapa",base.albedo_texture)
	_visual.material_override = material
	_visual.extra_cull_margin = .65
	_pendente = null
	nivel = alvo
	if _martelo: _martelo.show()
	cara.set_process(nivel==0)
	_movimento.active = true
	if not anim.has_animation_library(&""):
		anim.add_animation_library(&"",_biblioteca)
		tocar(_clipe,_ritmo,0.)
		anim.advance(0.)
	return true

func tocar(clipe: StringName, ritmo:=1., mistura:=.14) -> void:
	_clipe = clipe
	_ritmo = ritmo
	_mistura = mistura
	if anim.has_animation(clipe): anim.play(clipe,mistura,ritmo)

func passo(clipe: StringName) -> float:
	return _movimento.passo(clipe)

func levar_bandeja(objeto: Node3D) -> void:
	_prato = objeto
	_prato.hide()
	var apoio := preload("res://characters/cast/tray.gd").new()
	esqueleto.add_child(apoio)
	apoio.ligar(objeto)

func equipar_martelo() -> void:
	if _martelo: return
	_martelo = BoneAttachment3D.new()
	_martelo.bone_name = &"maoD"
	esqueleto.add_child(_martelo)
	_martelo.visible = nivel >= 0
	var palma := esqueleto.get_bone_rest(esqueleto.find_bone("medio1D")).origin
	var lateral := esqueleto.get_bone_rest(esqueleto.find_bone("indicador1D")).origin - esqueleto.get_bone_rest(esqueleto.find_bone("minimo1D")).origin
	var eixo := lateral.slide(palma.normalized()).normalized()
	var x := palma.normalized()
	var base := Basis(x,eixo,x.cross(eixo))
	var ferramenta := preload("res://world/city/city_ironwork.gd").new()
	ferramenta.martelo(Vector3.ZERO,0.,.75)
	var cabo := ferramenta.juntar(_martelo,"Martelo")
	cabo.transform = Transform3D(base,x*0.104069-eixo*.125-base.z*0.056332)
