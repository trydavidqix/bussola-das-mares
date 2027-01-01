extends "res://characters/cast/adult.gd"

# Mesma biblioteca e shader do elenco, com as medidas gravadas na skin nova.
var niveis: Array[PackedScene] = []

func vestir(caminho: String, distancia := false) -> void:
	id = "soldado"
	for sufixo in (["","-meio","-longe"] if distancia else [""]):
		var arquivo := caminho+str(sufixo)+".glb"
		if ResourceLoader.exists(arquivo,"PackedScene"):
			niveis.append(load(arquivo))
		else:
			# Permite rodar os ensaios isolados antes da primeira abertura no editor.
			var doc := GLTFDocument.new()
			var estado := GLTFState.new()
			estado.use_named_skin_binds = true
			var erro := doc.append_from_file(arquivo,estado)
			assert(erro==OK)
			var cena := doc.generate_scene(estado)
			var rig := cena.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
			var pele := (cena.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D).skin
			for i in pele.get_bind_count():
				if pele.get_bind_name(i)==&"": pele.set_bind_name(i,rig.get_bone_name(pele.get_bind_bone(i)))
			var pacote := PackedScene.new()
			pacote.pack(cena)
			cena.free()
			niveis.append(pacote)
	modelo = niveis[0]

func _ready() -> void:
	super()
	altura = 1.90
	var original := modelo.instantiate()
	var fonte := original.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	for i in esqueleto.get_bone_count():
		var idx := fonte.find_bone(esqueleto.get_bone_name(i))
		esqueleto.set_bone_rest(i,fonte.get_bone_rest(idx))
	original.free()
	esqueleto.reset_bone_poses()
	_movimento.ligar(self)
	_movimento.active = true
	_medir_solas()

func _ver_distancia() -> void:
	var cam := get_viewport().get_camera_3d()
	if not cam or not is_visible_in_tree() or niveis.size()<3: return
	var d := global_position.distance_to(cam.global_position)
	var n := 0 if d<(8.5 if nivel==0 else 7.) else (1 if d<(20. if nivel==1 else 18.) else 2)
	if n!=nivel:
		alvo = n
		_pendente = niveis[n]
		montar()



# O banco de espadas guarda rotacoes. A altura do quadril depende da
# perna de cada ator. Mede a sola nos dois pes depois da pose de combate.
var solas := {}
func _medir_solas() -> void:
	var vertices: PackedVector3Array = _visual.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for lado in ["E","D"]:
		var id := esqueleto.find_bone("pe"+lado)
		var origem := esqueleto.get_bone_global_rest(id).origin
		var extremos := {}
		for ponto in vertices:
			if ponto.y>.061 or ponto.x*origem.x<0.: continue
			var celula := Vector2i(floori(ponto.x*20.),floori(ponto.z*20.))
			if not extremos.has(celula) or ponto.y<extremos[celula].y: extremos[celula] = ponto
		var locais := PackedVector3Array()
		for ponto: Vector3 in extremos.values(): locais.append(ponto-origem)
		solas[id] = locais
	_movimento.modification_processed.connect(_apoiar)

func _apoiar() -> void:
	if not anim.current_animation.begins_with("duelo/") or absf(rotation.x)>.15: return
	var y := INF
	for id: int in solas:
		var pe := esqueleto.get_bone_global_pose(id)
		for p: Vector3 in solas[id]: y = minf(y,(pe*p).y)
	var quadril := esqueleto.find_bone("quadril")
	var base := esqueleto.get_bone_pose_position(quadril)
	esqueleto.set_bone_pose_position(quadril,base-Vector3.UP*clampf(y,-.09,.34))

