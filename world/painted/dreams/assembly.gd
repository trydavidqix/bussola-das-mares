extends Node3D

const BASE = "res://world/painted/dreams/"
const PECAS = BASE+"pieces/"
var ilha
var interior := false
var mao: BoneAttachment3D
var lampiao: Node3D
var brasa: OmniLight3D
var penumbra := Environment.new()
var luzes: Node3D
var tempo := 0.
var abertura := 0.
var pedreira := {}
var afastada := false

var caminhos := {}
var lista: Array

# Indexa apenas os recursos que aparecem na lista.
func preparar():
	var catalogo := {}
	for d in JSON.parse_string(FileAccess.get_file_as_string(PECAS+"catalog.json")):
		catalogo[d.nome] = PECAS+d.familia+"/"+d.nome+".scn"
	lista = JSON.parse_string(FileAccess.get_file_as_string(BASE+"list.json"))
	for q in lista:
		if caminhos.has(q.peca): continue
		caminhos[q.peca] = catalogo[q.peca]


# Cada haste do caule liga a base ao primeiro anel. As folhas ficam livres.
func _caule(malha: Mesh) -> ConvexPolygonShape3D:
	var faces := malha.get_faces()
	var pontos := PackedVector3Array()
	for i in range(0, faces.size(), 3):
		if minf(faces[i].y, minf(faces[i+1].y, faces[i+2].y)) < .01:
			pontos.append_array(faces.slice(i, i+3))
	var forma := ConvexPolygonShape3D.new()
	forma.points = pontos
	return forma

# Mesma variacao de forma de canopy.gdshader, sem as folhas (UV.x > 0) nem o vento.
func _troncos_abrigo(lote: MultiMeshInstance3D) -> void:
	var mm := lote.multimesh
	if lote.visibility_range_begin > 0. or not mm.mesh.resource_path.get_file().begins_with("tree"): return
	var dados := mm.mesh.surface_get_arrays(0)
	var pontos: PackedVector3Array = dados[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = dados[Mesh.ARRAY_TEX_UV]
	var indices: PackedInt32Array = dados[Mesh.ARRAY_INDEX]
	var corpo := StaticBody3D.new()
	for i in mm.instance_count:
		var s := mm.get_instance_custom_data(i).b
		var perfil := Vector4(91.7,53.3,137.9,71.1) * s
		perfil -= perfil.floor()
		var vertices := pontos.duplicate()
		for j in vertices.size():
			if uv[j].x > 0.: continue
			var p := pontos[j]
			var h := clampf(p.y,0.,1.)
			var largura := 1. + 1.1 * (fposmod(s*29.9,1.)-.5) * (h-.6) * h
			var curva := .34 * perfil.w * h * sqrt(h)
			p.x = p.x * lerpf(.8,1.22,perfil.x) * largura + curva * sin(perfil.z*40.+1.57)
			p.z = p.z * lerpf(.8,1.22,perfil.y) * largura + curva * sin(perfil.z*40.)
			p.y += (perfil.z-.5)*.7*h*(1.-h)
			vertices[j] = p
		var faces := PackedVector3Array()
		for k in range(0,indices.size(),3):
			if uv[indices[k]].x > 0.: continue
			for u in 3: faces.append(vertices[indices[k+u]])
		var forma := ConcavePolygonShape3D.new()
		forma.set_faces(faces)
		var contato := CollisionShape3D.new()
		contato.shape = forma
		contato.transform = mm.get_instance_transform(i)
		corpo.add_child(contato)
	lote.add_child(corpo)

func montar(mundo):
	ilha = mundo
	var cenas := {}
	var superficies := {}
	for q in lista:
		var grupo = get_node_or_null(q.grupo)
		if not grupo:
			grupo = Node3D.new()
			grupo.name = q.grupo
			add_child(grupo)
		if not cenas.has(q.peca): cenas[q.peca] = load(caminhos[q.peca])
		var obj = cenas[q.peca].instantiate()
		obj.name = q.nome
		obj.position = Vector3(q.x,q.y,q.z)
		obj.rotation_degrees.y = q.giro
		obj.scale = Vector3(q.get("largura",1),1,1)*q.escala
		if q.has("solo"):
			var normal = Vector3(ilha.altura(q.x-.5,q.z)-ilha.altura(q.x+.5,q.z),1,ilha.altura(q.x,q.z-.5)-ilha.altura(q.x,q.z+.5)).normalized()
			obj.basis = Basis(Quaternion(Vector3.UP,normal))*obj.basis
			obj.position.y = ilha.altura(q.x,q.z)
		if q.grupo=="Catacumba" and q.peca in ["entrada","fim","corredor","curva","sala","escada","muro2","galeria","sepultura","sarcofago"]:
			_pedra_fria(obj)
		if q.peca=="tronco":
			var forma = obj.find_children("*","CollisionShape3D",true,false)[0]
			var tronco = obj.find_child("Tronco",true,false)
			forma.shape = tronco.mesh.create_trimesh_shape()
			forma.transform = tronco.transform
		if q.grupo != "Catacumba" and q.peca in ["muro4", "muro6", "coluna", "coluna_partida", "menir", "parede1", "parede2", "parede3"]:
			var arte: MeshInstance3D = obj.get_node("Arte")
			var corpo: StaticBody3D = obj.get_node("Solido")
			var volume: CollisionShape3D = corpo.find_children("*","CollisionShape3D",false,false)[0]
			if not superficies.has(arte.mesh):
				superficies[arte.mesh] = arte.mesh.create_trimesh_shape()
			volume.shape = superficies[arte.mesh]
			volume.transform = corpo.transform.affine_inverse() * arte.transform
		if q.peca == "tenda":
			# As caixas baixas deixavam a lona aberta por cima e fechavam a entrada nas laterais.
			for caixa in obj.find_children("*","CollisionShape3D",true,false):
				if caixa.get_parent() is StaticBody3D: caixa.disabled = true
		if q.peca in ["porta","bloqueio","toca","gigante","raiz_ponte","bananeira","tenda"]:
			# A pedra se afasta com seu proprio no. A folha do portal permanece livre.
			var parte: MeshInstance3D = obj.get_node("Pedra/Arte" if q.peca=="bloqueio" else "Arte")
			if not superficies.has(parte.mesh):
				superficies[parte.mesh] = _caule(parte.mesh) if q.peca == "bananeira" else parte.mesh.create_trimesh_shape()
				if q.peca == "tenda": superficies[parte.mesh].backface_collision = true
			var apoio := StaticBody3D.new()
			var contato := CollisionShape3D.new()
			contato.shape = superficies[parte.mesh]
			apoio.add_child(contato)
			parte.add_child(apoio)
		grupo.add_child(obj)
		if q.peca in ["coqueiro","gigante"]:
			for lote in obj.find_children("*","MultiMeshInstance3D",true,false):
				if q.peca == "gigante": _troncos_abrigo(lote)
				elif lote.visibility_range_begin == 0.:
					# O coqueiro da praia tem um corpo proprio. Manter os cocos independentes.
					var fixo: StaticBody3D = obj.get_node("Solido")
					var raiz: CollisionShape3D = fixo.find_children("*","CollisionShape3D",false,false)[0]
					var mm: MultiMesh = lote.multimesh
					if not superficies.has(mm.mesh): superficies[mm.mesh] = ilha.tronco_palma(mm.mesh)
					raiz.shape = superficies[mm.mesh]
					raiz.transform = fixo.global_transform.affine_inverse() * lote.global_transform * mm.get_instance_transform(0)
				var tinta = lote.material_override
				if not tinta is ShaderMaterial or tinta in ilha.folhagem: continue
				var programa := Shader.new()
				programa.code = tinta.shader.code.replace(ilha.DIR+"island.gdshaderinc",ilha.LOCAL+"island.gdshaderinc")
				tinta.shader = programa
				ilha.folhagem.append(tinta)
	_fundo($Serra/Toca)
	_fundo($Serra/Saida)
	luzes = $Terraco/Luzes
	lampiao = $Catacumba/Lanterna
	for c in lampiao.find_children("*","CollisionShape3D",true,false): c.disabled = true
	mao = BoneAttachment3D.new()
	mao.bone_name = OssosBussola.nome(ilha.menino.corpo.esqueleto,&"maoE")
	ilha.menino.corpo.esqueleto.add_child(mao)
	_luz($Catacumba,Vector3(619.2,61.05,-20.3),"a8a2ff",.54,1.1)
	brasa = _luz(lampiao,Vector3(0,.54,0),"ffca87",1.24,3.8)
	for v in [Vector3(600,62,-17),Vector3(608,62,-18),Vector3(620,62.8,-18),Vector3(630,62,-18)]:
		_luz($Catacumba,v,"86bfff",.92,7.5)
	_luz($Catacumba,Vector3(639,65,-18),"d9faff",5.,8.)
	var claridade := MeshInstance3D.new()
	var tela := QuadMesh.new()
	tela.size = Vector2(3.2,3.6)
	var branco := StandardMaterial3D.new()
	branco.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	branco.albedo_color = Color("dafaff")
	tela.material = branco
	claridade.mesh = tela
	claridade.rotation.y = -PI/2
	claridade.position = Vector3(640.9,64.9,-18)
	$Catacumba.add_child(claridade)
	penumbra.background_mode = Environment.BG_COLOR
	penumbra.background_color = Color("192538")
	penumbra.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	penumbra.ambient_light_color = Color("91b5ed")
	penumbra.ambient_light_energy = .41
	penumbra.ssao_enabled = true
	penumbra.ssao_radius = .75
	penumbra.ssao_intensity = 2.
	$Catacumba.hide()
	ilha.mico.distancia_correr = 1.5
	ilha.mico.margem_camera = .45
	ilha.mico.distancia_parar = .22
	ilha.mico.distancia_lado = .62
	ilha.mico.margem_caminho = .32
	ilha.mico.distancia_atras = .8

func _pedra_fria(obj):
	for m in obj.find_children("*","MeshInstance3D",true,false):
		for i in m.mesh.get_surface_count():
			var fonte = m.get_active_material(i)
			if fonte is ShaderMaterial and "ALBEDO=COLOR" in fonte.shader.code:
				if not pedreira.has("xisto"):
					var rocha = fonte.duplicate()
					var programa := Shader.new()
					programa.code = fonte.shader.code.replace("p=VERTEX;", "p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;").replace("ALBEDO=COLOR.rgb*(1.+wash)+vec3(.014,.012,.02);", """
float cinza = dot(COLOR.rgb, vec3(.32,.54,.14));
vec3 base = vec3(.76,.91,1.08)*(.07+.78*cinza);
float veios = texture(pincel,vec2(st.y*1.35+st.x*.13,st.x*.36)).b;
ALBEDO=base*(.91+.46*wash+.17*veios);
""")
					rocha.shader = programa
					pedreira["xisto"] = rocha
				m.set_surface_override_material(i,pedreira["xisto"])
				continue
			if not fonte is StandardMaterial3D: continue
			if not pedreira.has(fonte):
				var tinta = fonte.duplicate()
				tinta.albedo_color = Color("80b5df")
				tinta.roughness = .96
				pedreira[fonte] = tinta
			m.set_surface_override_material(i,pedreira[fonte])

func _luz(pai,pos,cor,energia,raio):
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = Color(cor)
	l.light_energy = energia
	l.omni_range = raio
	l.omni_attenuation = .77
	pai.add_child(l)
	return l

func ambiente(dentro: bool):
	interior = dentro
	$Catacumba.visible = dentro
	ilha.sol_exterior.visible = not dentro
	ilha.firmamento.visible = not dentro
	ilha.acabamento.visible = not dentro
	ilha.camera.camera.environment = penumbra if dentro else ilha.ar_livre
	ilha.mico.distancia_lado = .32 if dentro else .62
	ilha.mico.margem_camera = .22 if dentro else .45

func _passar(pos: Vector3,angulo: float,dentro: bool):
	ambiente(dentro)
	for corpo in [ilha.menino,ilha.mico]:
		corpo.velocity = Vector3.ZERO
		corpo.position = pos
		if corpo==ilha.mico: corpo.position += Vector3(.38,0,.62).rotated(Vector3.UP,angulo)
		corpo.reset_physics_interpolation()
	ilha.camera._guinada = angulo
	ilha.camera.teletransportar()

func _physics_process(dt):
	if ilha.historia: return
	var p: Vector3 = ilha.menino.position
	if interior:
		if p.z>1.3: _passar(Vector3(-32.28,6.1,37.4),0.,false)
		elif p.x>639.35: _passar(Vector3(110.5,9.82,-39),-PI/2,false)
		return
	# No passeio sem historia, P libera os dois acessos ao norte.
	var perto := afastada and absf(p.x+32.28)<1.5 and p.z>36 and p.z<40 and p.y<7.5
	var novo := move_toward(abertura,1. if perto else 0.,dt*1.65)
	if novo!=abertura:
		abertura = novo
		$Ruina/Portal.abrir(abertura)
	if perto and p.z>38.94 and abertura>.92: _passar(Vector3(600,60.09,0),0.,true)
	elif absf(p.z+39)<1.15 and p.x<109.05 and p.x>106.5 and p.y<11: _passar(Vector3(638.8,63.29,-18),PI/2,true)

func _process(dt):
	tempo += dt
	if interior:
		lampiao.position = mao.global_position+Vector3(.04,-.35,0)
		brasa.light_energy = 1.24+.043*sin(tempo*9.7)
	if luzes.visible:
		luzes.position.y = 10.1+.14*sin(tempo*1.6)
		luzes.rotation.y = -1.6+.26*sin(tempo*.69)


# Fundo em concha acompanha o intradorso irregular do arco.
func _fundo(arco):
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 20:
		var a := PI*i/20.
		var b := PI*(i+1)/20.
		for camada in 3:
			for v in [[a,0],[a,1],[b,1],[a,0],[b,1],[b,0]]:
				var r: float = 1.-(camada+v[1])/3.
				st.set_color(Color("0b1120").lerp(Color("403a43"),r*r).srgb_to_linear())
				st.add_vertex(Vector3(2.07*cos(v[0])*r,-.32+2.94*sin(v[0])*r,.35*r+.53))
	st.generate_normals()
	var tela := MeshInstance3D.new()
	tela.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	tela.material_override = mat
	arco.add_child(tela)



