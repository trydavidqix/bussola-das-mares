extends Node3D
const Trilha = preload("res://music/music.gd")
## A travessia: o barco do vovo sai do porto de verdade e segue a agulha ate a luz do farol.
## Sem cronometro, sem minimapa e sem derrota: quem se perde e trazido de volta com jeito.
signal viu_a_luz
signal chegou
const FAROL_GD := "res://world/painted/lighthouse/island.tscn"
# Eixo do canal livre entre a praia e as pedras a nordeste do cais.
const SAIDA := Vector3(104.73, 0, 25.82)
const CANAL := Vector3(.76604444,0,-.64278761)
const INICIO := -0.872664626
const FAROL := SAIDA + CANAL * 310.
const REINO := Vector3(-90, 0, 960)   ## ilha ainda sem nome na carta
const LARGURA := 230.0                ## quanto se pode afastar do rumo antes de o mico avisar
const SENTADO := {&"coluna": Vector3(0, 1, .12), &"coxaE": Vector3(.28, -.12, 1), &"canelaE": Vector3(.05, -1, .15), &"coxaD": Vector3(-.28, -.12, 1), &"canelaD": Vector3(-.05, -1, .15), &"bracoE": Vector3(.35, -.9, .3), &"antebracoE": Vector3(-.1, -.35, 1), &"bracoD": Vector3(-.55, -.75, -.1), &"antebracoD": Vector3(-.35, -.35, -.8)}
const VIGIA := {&"coluna": Vector3(0, 1, .45), &"coxaE": Vector3(.35, -.2, 1), &"canelaE": Vector3(.05, -1, -.7), &"coxaD": Vector3(-.35, -.2, 1), &"canelaD": Vector3(-.05, -1, -.7), &"bracoE": Vector3(.3, -.8, .6), &"bracoD": Vector3(-.3, -.8, .6)}
var historia: Node3D
var vila: Node3D
var tela: Legenda
var barco := Barco.new()
var vento := preload("res://sailing/boat/wind.gd").new()
var rumo := preload("res://sailing/heading.gd").new()
var camera := preload("res://player/camera.gd").new()
var farol: Node3D
var costa: Node3D
var modo := "espera"  ## espera, vela, rumo, luz, fim
var _avo: Node3D
var alvo := FAROL       ## onde esta viagem acaba
var saida := SAIDA
var avista := 220.0     ## a que distancia se ve o destino
var perto := 40.0
var cidade := false     ## segunda viagem, de dia, para a cidade portuaria
var _poses: Array[PoseAlvo] = []
## O mar troca de material com a hora do dia: usar sempre o que esta posto
var _agua: ShaderMaterial:
	get:
		if not _aberto: return null
		if ondas and ondas.pintada: return ondas._superficie.material_override as ShaderMaterial
		var a := vila.get_node("Mar").material_override as ShaderMaterial
		if a: a.set_shader_parameter("mar_alto", 1.0)
		return a
var _aberto := false
var _falando := false
var _aviso := 0.0
var _direcionais := {}
var _aparelho_vela := -1

var ondas: Ondas


var _modelos := {}

func _modelo_de(q: Node) -> ModeloPersonagem:
	if not is_instance_valid(_modelos.get(q)):
		_modelos[q] = q.find_children("*", "ModeloPersonagem", true, false)[0]
	return _modelos[q]

func _ready() -> void:
	viu_a_luz.connect(func(): SomDaCena.tocar("avistar",barco.global_position))
	chegou.connect(func(): SomDaCena.tocar("atracar",barco.global_position))
	process_physics_priority = 5; vila = historia.vila; tela = historia.tela
	# A travessia é criada no início da noite. Preparar o horizonte enquanto
	# a carta está aberta evita compilar o terreno no primeiro quadro de vela.
	if completa():
		farol = load(FAROL_GD).instantiate()
		farol.panorama = true
		farol.vila = vila
		farol.rotation.y = INICIO
		farol.position = FAROL - farol.basis * Vector3(57,0,110)
		farol.hide()
		add_child(farol)
		# A demo termina no mar. Só a história completa precisa da costa jogável.
		if not _em_demo():
			costa = load(FAROL_GD).instantiate()
			costa.campanha = true
			costa.menino = vila.menino
			costa.camera = vila.camera
			costa.sol_exterior = vila.ilha.sol_exterior
			costa.hide()
			costa.process_mode = PROCESS_MODE_DISABLED
			add_child(costa)


func completa() -> bool: return ResourceLoader.exists(FAROL_GD)


## Ecra ja escuro: monta tudo e abre no mar
func comecar() -> void:
	_abre_a_baia(); _abre_o_horizonte(); _aberto = true; _agua.set_shader_parameter("mar_alto", 1.0)
	vento.direcao = CANAL.rotated(Vector3.UP,-.12); vento.forca = 8.0; vento.rajada_amplitude = 1.2; add_child(vento); vento.add_to_group(&"vento")
	_avo = vila.get_node("BarcoAvo"); _avo.atracado = false; _avo.set_process(false); _avo.casco.transform = Transform3D.IDENTITY
	var forma := CollisionShape3D.new(); var caixa := BoxShape3D.new(); caixa.size = Vector3(1.9, 1.0, 4.6); forma.shape = caixa; forma.position.y = .45; barco.add_child(forma)
	var casco := Node3D.new(); casco.name = "Casco"; barco.add_child(casco)
	barco.name = "BarcoDoVovo"; barco.position = _avo.global_position; barco.rotation.y = INICIO; barco.velocidade_maxima = 8.5; barco.velocidade_giro_max = .8; barco.inclinacao_curva_graus = 7.0
	barco.comprimento_flutuacao = 4.2; barco.altura_mar = _onda; barco.preso_a_bordo = true; barco.vento = vento; add_child(barco)
	ondas = instalar_ondas(vila)
	ondas.barco = barco
	_avo.reparent(casco, false); _avo.transform = Transform3D(Basis(Vector3.UP, PI * .5), Vector3.ZERO); _avo.reset_physics_interpolation()
	for quem: CharacterBody3D in [vila.menino, vila.mico]:
		quem.show(); quem.velocity = Vector3.ZERO; quem.set_physics_process(false)
		var corpo: ModeloPersonagem = _modelo_de(quem); var pose := PoseAlvo.new()
		pose.alvo = SENTADO if quem == vila.menino else VIGIA; pose.peso = 1.0; corpo.esqueleto.add_child(pose); _poses.append(pose)
		if quem == vila.mico:
			pose.modification_processed.connect(_apoiar_vigia.bind(corpo.esqueleto))
	barco.embarcar(vila.menino); vila.mico.collision_layer = 0; vila.mico.collision_mask = 0
	camera.alvo = barco; camera.deslocamento_alvo = Vector3(0, 1.7, 0); camera.distancia_base = 6.6; camera.distancia_min = 5.0; camera.distancia_max = 13.0; camera.inclinacao_padrao_graus = -19.0; camera.mascara_colisao = 0; add_child(camera)
	camera.angulo_extra = -.5; camera._guinada = INICIO - .5; camera.camera.fov = 62.0; camera.teletransportar(); camera.camera.current = true
	var demo := _em_demo()
	if "noite" in historia and historia.noite and historia.noite.convite.meio == Entradas.rotulo("X"):
		rumo.aparelho_atual = rumo.APARELHO_PS if Entradas.rotulo("X") == "□" else rumo.APARELHO_XBOX
	_solta_direcional(); add_child(rumo); rumo.preparar(barco, camera.camera, alvo); rumo.dicas_ligadas = false; rumo.lanterna.reparent(_avo, false); rumo.lanterna.acender()
	rumo.carta.caixa_fala = tela.caixa
	tela.caixa.visibility_changed.connect(rumo.carta._atualizar_rotulos)
	rumo.carta.mostrar_brasao = false # A campanha ainda não revelou o reino.
	rumo.carta.ilhas = [{"pos": Vector2(99, 40), "raio": 34.0, "tipo": &"vila", "nome": "Nossa vila"}, {"pos": Vector2(FAROL.x, FAROL.z), "raio": 24.0, "tipo": &"farol", "nome": "Farol"}, {"pos": Vector2(171, 4), "raio": 14.0, "tipo": &"rocha", "nome": "Pedras"}]
	if not demo: rumo.carta.ilhas.append({"pos": Vector2(REINO.x, REINO.z), "raio": 44.0, "tipo": &"ilha", "nome": ""})
	rumo.dica.connect(func(texto: String) -> void: _diz("Mico", texto, 3.0))
	if farol:
		farol.show()
	SomDaCena.lugar("mar_aberto"); modo = "vela"; _posa(); objetivo()


## Segunda viagem: sai de novo com a vela em baixo, ecra ja escuro
func retoma(de: Vector3, para: Vector3) -> void:
	rumo.atualizar_destino(para)
	rumo.ligar()
	barco.maos_ocupadas = false
	cidade = true; saida = de; alvo = para; avista = 170.0; perto = 46.0
	barco.definir_vela(0); barco.global_position = de; var d := para - de; barco._guinada = atan2(-d.x, -d.z); barco.rotation = Vector3(0, barco._guinada, 0); barco.velocidade_plana = 0.0; barco.velocity = Vector3.ZERO; barco.reset_physics_interpolation()
	for quem: CharacterBody3D in [vila.menino, vila.mico]:
		quem.show(); quem.velocity = Vector3.ZERO; quem.set_physics_process(false); quem.collision_layer = 0
		var corpo: ModeloPersonagem = _modelo_de(quem); var pose := PoseAlvo.new()
		pose.alvo = SENTADO if quem == vila.menino else VIGIA; pose.peso = 1.0; corpo.esqueleto.add_child(pose); _poses.append(pose)
		if quem == vila.mico:
			pose.modification_processed.connect(_apoiar_vigia.bind(corpo.esqueleto))
	barco.embarcar(vila.menino); vila.mico.collision_mask = 0; barco.set_physics_process(true)
	rumo.process_mode = Node.PROCESS_MODE_INHERIT
	for c: Node in rumo.get_children(): if c is CanvasLayer or c is CanvasItem or c is Node3D: c.show()
	rumo.bussola.show(); rumo.lanterna.hide(); rumo.dicas_ligadas = false
	var ilhas: Array = rumo.carta.ilhas.duplicate(); ilhas.append({"pos": Vector2(para.x + 30.0, para.z - 30.0), "raio": 26.0, "tipo": &"vila", "nome": "Porto"}); rumo.carta.ilhas = ilhas
	camera.set_physics_process(true); camera.set_process_unhandled_input(true); camera._guinada = barco._guinada - .5; camera.teletransportar(); camera.camera.current = true
	SomDaCena.lugar("mar_aberto"); modo = "vela"; _posa(); objetivo()


func _em_demo() -> bool:
	return "fecho" in historia and historia.fecho.is_valid()


## Um plano calmo da ilha, com o barco a deslizar para o atracadouro
func _chega() -> void:
	# O casco ainda desliza. Guardar a carta e bloquear o leme e a vela até atracar.
	barco.maos_ocupadas = true
	rumo.ativo = false
	rumo.carta.fechar()
	rumo.carta.hide()
	var c := Camera3D.new(); add_child(c); rumo.bussola.hide()
	var olha := alvo + Vector3.UP * 6.0 if cidade else farol.to_global(Vector3(61,14,66)); var de := barco.position + (barco.position - alvo).normalized() * 9.0 + Vector3(5.5, 2.2, 0)
	if cidade: de = barco.position + Vector3(-9, 4, -4)
	c.fov = 58.0; c.global_position = de; c.look_at(olha); c.current = true
	create_tween().tween_property(c, "global_position", de + Vector3(-2.5, 1.4, 3.0), 7.0).set_trans(Tween.TRANS_SINE)


## A baia deixa de ter paredes; o casco amarrado deixa de existir como obstaculo
func _abre_a_baia() -> void:
	if "lotes" in vila:
		vila.colisao_barco.disabled = true
		return
	for f: Node in vila.solido.get_children():
		var c := f as CollisionShape3D
		if c == null: continue
		if c.shape is BoxShape3D and (c.shape as BoxShape3D).size.y > 100.0: c.disabled = true
		elif c.shape is ConvexPolygonShape3D:
			var meio := Vector3.ZERO; var pts: PackedVector3Array = (c.shape as ConvexPolygonShape3D).points
			for p: Vector3 in pts: meio += p / pts.size()
			if Vector2(meio.x + 5.85, meio.z - 10.85).length() < 1.0: c.disabled = true


## As serras do fundo dao a volta a baia; do lado do mar ficariam no caminho
func _abre_o_horizonte() -> void:
	var serras := vila.find_child("Serras", true, false) as MeshInstance3D
	if serras == null: return
	var nova := ArrayMesh.new()
	for s in serras.mesh.get_surface_count():
		var dados := MeshDataTool.new(); var origem := ArrayMesh.new(); origem.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, serras.mesh.surface_get_arrays(s)); dados.create_from_surface(origem, 0)
		var a: Array = serras.mesh.surface_get_arrays(s); var ficam := PackedInt32Array()
		for f in dados.get_face_count():
			var i := dados.get_face_vertex(f, 0); var j := dados.get_face_vertex(f, 1); var k := dados.get_face_vertex(f, 2)
			if dados.get_vertex(i).z < 35.0: ficam.append_array([i, j, k])
		if ficam.is_empty(): continue
		a[Mesh.ARRAY_INDEX] = ficam; nova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	serras.mesh = nova


static func exposicao(p: Vector2) -> float:
	return Ondas.exposicao(p)


func _onda(p: Vector3, t: float) -> float:
	if is_instance_valid(ondas): return ondas.nivel(p)
	var ponto := Vector2(p.x, p.z)
	return Vento.altura_onda(ponto, t, exposicao(ponto))


## A vila pode instalar antes de zarpar. Com a travessia o mesmo nó segue o casco.
static func instalar_ondas(local: Node3D) -> Ondas:
	var agua := local.get_node("Mar") as MeshInstance3D
	var simulacao := agua.get_node_or_null("Ondas") as Ondas
	if not simulacao:
		simulacao = Ondas.new()
		simulacao.name = "Ondas"
		simulacao.menino = local.menino
		simulacao.pintada = "ilha" in local
		simulacao._superficie = agua
		agua.add_child(simulacao)
	return simulacao


class Ondas extends Node:
	const ABRIGOS := [
		Vector4(SAIDA.x, SAIDA.z, 12, 75),
		Vector4(FAROL.x, FAROL.z, 42, 105),
		Vector4(-64, 700, 54, 118),
		Vector4(150, 250, 22, 65),
		Vector4(REINO.x, REINO.z, 66, 126),
	]
	const ONDA_ANTIGA := "VERTEX.y += .10*sin(mundo.x*.25+TIME*.9)+.07*sin(mundo.z*.4-TIME*1.2);"

	var menino: Jogador
	var barco: Barco
	var tempo := 0.0
	var _superficie: MeshInstance3D
	var pintada := false
	var _grade := ArrayMesh.new()
	var _desenho := Shader.new()
	var _preparado := false
	var _centro := Vector2.ZERO
	var _vertices := PackedVector3Array()
	var _vagas_antes: Array = []
	var _vagas_agora: Array = []
	var _leu_vagas := false

	func _ready() -> void:
		process_physics_priority = -10
		if not pintada:
			_preparar_ondas()
			return
		usar_mar_pintado(_superficie)

	# Durante a travessia o casco e a água visível precisam da mesma fase.
	func usar_mar_pintado(agua: MeshInstance3D) -> void:
		if agua != _superficie:
			_superficie.material_override.set_shader_parameter("navegavel", false)
			_superficie = agua
		var m := _superficie.material_override as ShaderMaterial
		m.set_shader_parameter("kx",Vento.KX)
		m.set_shader_parameter("kz",Vento.KZ)
		m.set_shader_parameter("amplitudes",Vento.AMPLITUDES)
		m.set_shader_parameter("nivel_medio",Vento.NIVEL)
		m.set_shader_parameter("abrigos",PackedVector4Array(ABRIGOS))
		m.set_shader_parameter("navegavel",true)
		_preparado = true
		_atualizar_ondas(tempo)

	func _physics_process(dt: float) -> void:
		tempo += dt
		if menino.is_physics_processing() and _superficie.is_visible_in_tree():
			menino.nivel_agua = nivel(menino.global_position)
		if barco and not barco.visible:
			# Sem desenho entre dois passos, o material ainda contém o passo anterior.
			_vagas_antes = _vagas_agora if _leu_vagas else _ler_vagas()
			_leu_vagas = false

	func nivel(p: Vector3) -> float:
		var ponto := Vector2(p.x, p.z)
		return Vento.altura_onda(ponto, tempo, _peso(ponto))

	static func exposicao(p: Vector2) -> float:
		var aberto := 1.0
		for a: Vector4 in ABRIGOS:
			var r := p.distance_squared_to(Vector2(a.x, a.y))
			if r < a.w * a.w:
				aberto = minf(aberto, smoothstep(a.z, a.w, sqrt(r)))
		return aberto

	func _peso(p: Vector2) -> float:
		# A cena de pesca põe o menino sobre um convés fixo, mesmo longe da costa.
		if barco and barco.visible and not barco.is_physics_processing():
			return minf(0.035, exposicao(p))
		return exposicao(p)


	# A grade acompanha o casco continuamente. Até 12 m o passo é de 80 cm.
	# Só abrimos as células grandes do horizonte depois que o relevo se dissolve.
	func _preparar_ondas() -> void:
		var eixo := PackedFloat32Array([0.0])
		while eixo[-1] < 180.0:
			var passo := lerpf(0.8, 3.2, smoothstep(12.0, 40.0, eixo[-1]))
			var raio := eixo[-1] + passo
			eixo.append(raio)
			eixo.insert(0, -raio)
		for raio: float in [216.0, 300.0, 480.0, 920.0]:
			eixo.append(raio)
			eixo.insert(0, -raio)
		var indices := PackedInt32Array()
		var fases := PackedFloat32Array()
		var n := eixo.size()
		for z in n:
			for x in n:
				var i := z * n + x
				var alcance := 1.0 - smoothstep(128.0, 180.0, Vector2(eixo[x], eixo[z]).length())
				_vertices.append(Vector3(eixo[x], alcance, eixo[z]))
				var local := Vento.KX * eixo[x] + Vento.KZ * eixo[z]
				for k in 4: fases.append(local[k])
				if x < n - 1 and z < n - 1:
					indices.append_array(PackedInt32Array([i, i+1, i+n, i+1, i+n+1, i+n]))

		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = _vertices
		arrays[Mesh.ARRAY_INDEX] = indices
		arrays[Mesh.ARRAY_CUSTOM0] = fases
		var formato := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
		_grade.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, formato)
		_grade.custom_aabb = AABB(Vector3(-940, -2, -940), Vector3(1880, 10, 1880))
		# Só esta instância recebe a altura da malha. Preserva as vagas da baleia,
		# os fragmentos e todos os parâmetros da água, mesmo na troca dia/noite.
		var fonte: String = preload("res://world/village/water.gdshaderinc").code
		if not fonte.contains(ONDA_ANTIGA):
			push_error("A altura de water.gdshaderinc mudou. Rever o deslocamento da travessia.")
			return
		# CUSTOM0 guarda as fases locais. O abrigo é calculado em coordenadas
		# do mundo, sem reconstruir os vértices a cada movimento do barco.
		var cabecalho := "shader_type spatial;\nrender_mode unshaded, cull_disabled;\n"
		cabecalho += "uniform vec4 fase_mar;\nuniform vec4 amplitudes;\nuniform float nivel_medio;\n"
		cabecalho += "uniform vec4 abrigos[%d];\nuniform float teto_onda = 1.0;\n" % ABRIGOS.size()
		var deslocar := """
		float aberto = teto_onda;
		for (int k = 0; k < %d; k++) {
			vec4 ilha = abrigos[k];
			aberto = min(aberto, smoothstep(ilha.z, ilha.w, distance(mundo.xz, ilha.xy)));
		}
		VERTEX.y = nivel_medio + encosta.z + VERTEX.y * aberto * dot(amplitudes, sin(CUSTOM0 + fase_mar));
		""" % ABRIGOS.size()
		_desenho.code = cabecalho + fonte.replace("VERTEX.y += encosta.z;", "").replace(ONDA_ANTIGA, deslocar)
		_superficie.mesh = _grade
		_superficie.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		_preparado = true
		_atualizar_ondas(tempo)


	func _atualizar_ondas(t: float) -> void:
		var material := _superficie.material_override as ShaderMaterial
		if pintada:
			material.set_shader_parameter("fase_mar",Vento.fases(Vector2.ZERO,t))
			var parado := barco != null and barco.visible and not barco.is_physics_processing()
			material.set_shader_parameter("teto_onda",.035 if parado else 1.)
			return
		if material.shader != _desenho:
			var anteriores := {}
			for chave: String in ["lado", "relevo", "hora", "amarra", "giro_amarra", "mar_alto"]:
				anteriores[chave] = material.get_shader_parameter(chave)
			material.shader = _desenho
			for chave: String in anteriores:
				if anteriores[chave] != null: material.set_shader_parameter(chave, anteriores[chave])
			if barco: material.set_shader_parameter("mar_alto", 1.0)
			material.set_shader_parameter("amplitudes", Vento.AMPLITUDES)
			material.set_shader_parameter("nivel_medio", Vento.NIVEL)
			material.set_shader_parameter("abrigos", PackedVector4Array(ABRIGOS))
		var p := barco.global_position if barco else menino.global_position
		_centro = Vector2(p.x, p.z)
		if barco and not barco.visible:
			# A cena da baleia publica a posição exata do barco maior na amarra.
			_centro = material.get_shader_parameter("amarra")
		_superficie.position = Vector3(_centro.x, 0, _centro.y)
		var fixo := barco != null and barco.visible and not barco.is_physics_processing()
		material.set_shader_parameter("teto_onda", 0.035 if fixo else 1.0)
		if _superficie.mesh != _grade:
			_superficie.mesh = _grade
		material.set_shader_parameter("fase_mar", Vento.fases(_centro, t))


	func _ler_vagas() -> Array:
		var material := _superficie.material_override as ShaderMaterial
		if not material.get_shader_parameter("vagas"): return []
		return Array(material.get_shader_parameter("vaga"))


	# A baleia envia as vagas do passo de física. A posição visível do casco
	# é interpolada entre dois passos. A crista deve usar a mesma fração.
	func _interpolar_vagas(fracao: float) -> void:
		if not _leu_vagas:
			_vagas_agora = _ler_vagas()
			_leu_vagas = true
		if _vagas_agora.is_empty() or _vagas_antes.is_empty(): return
		var desenho := _vagas_agora.duplicate()
		for i in desenho.size():
			var vaga: Vector4 = desenho[i]
			if vaga.y == 0.0: continue
			# Quando sai a primeira, as restantes mudam de índice.
			for outra: Vector4 in _vagas_antes:
				if outra.y == vaga.y and outra.w == vaga.w:
					desenho[i] = outra.lerp(vaga, fracao)
					break
		_superficie.material_override.set_shader_parameter("vaga", desenho)


	func _process(_dt: float) -> void:
		if not _superficie.is_visible_in_tree() or not _preparado:
			return
		var fracao := Engine.get_physics_interpolation_fraction()
		var atraso := (1.0 - fracao) / Engine.physics_ticks_per_second
		_atualizar_ondas(maxf(0.0, tempo - atraso))
		if barco and not barco.visible:
			_interpolar_vagas(fracao)


## No barco a cruz do comando cuida da lanterna; quem conduz e o analogico
func _solta_direcional() -> void:
	for acao: StringName in [&"mover_tras"]:
		for e: InputEvent in InputMap.action_get_events(acao):
			if e is InputEventJoypadButton: _direcionais[acao] = e; InputMap.action_erase_event(acao, e)


func devolve_direcional() -> void:
	for acao: StringName in _direcionais: InputMap.action_add_event(acao, _direcionais[acao])
	_direcionais.clear()


func _exit_tree() -> void:
	devolve_direcional()
	# Travessia cancelada antes de comecar(). Esses nós ainda não têm pai.
	for parte: Node in [barco, vento, rumo, camera]:
		if is_instance_valid(parte) and parte.get_parent() == null:
			parte.free()


func objetivo() -> void:
	match modo:
		"vela":
			_aparelho_vela = rumo.aparelho_atual
			tela.objetivo("Suba a vela: %s" % ("analógico para a frente" if _aparelho_vela in [rumo.APARELHO_XBOX, rumo.APARELHO_PS] else "W ou seta para cima"))
		"rumo": tela.objetivo("Siga para onde a agulha vermelha aponta")
		"luz": tela.objetivo("Vá até o porto" if cidade else "Vá até a luz")
		_: tela.objetivo("")


func _diz(nome: String, texto: String, t := 2.8) -> void:
	if _falando: return
	_falando = true; var quem: Node = vila.mico if nome == "Mico" else vila.menino
	var corpo: ModeloPersonagem = _modelo_de(quem)
	if corpo.cara: corpo.cara.falar(texto, t)
	tela.diz(nome, texto); await get_tree().create_timer(t, false).timeout
	if tela.fala.text == texto and tela.quem.text == tela.NOMES.get(nome, nome): tela.diz("", "")
	await get_tree().create_timer(.25, false).timeout; _falando = false


# Inclina??o lateral para repartir o apoio entre as duas patas.
var _base_vigia := Basis.IDENTITY
var _altura_vigia := .501


func _posa() -> void:
	var b := barco.global_transform
	vila.menino.global_transform = b * Transform3D(Basis.IDENTITY, Vector3(0, .06, 1.02)); vila.mico.global_transform = b * Transform3D(_base_vigia, Vector3(.34, _altura_vigia, -.605))
	for q: CharacterBody3D in [vila.menino, vila.mico]:
		var corpo: Node3D = _modelo_de(q); corpo.rotation = Vector3.ZERO


# Pontos de apoio em repouso, do calcanhar à ponta dos dedos do vigia.
const SOLAS_VIGIA := {
	&"peD": [Vector3(-.051, .004, -.026), Vector3(-.067, 0, .010)],
	&"peE": [Vector3(.041, .004, -.024), Vector3(.070, 0, .013)],
	&"bicoD": [Vector3(-.076, 0, .021), Vector3(-.094, .004, .067), Vector3(-.070, .004, .075)],
	&"bicoE": [Vector3(.078, 0, .023), Vector3(.074, .003, .074)],
}


func _apoiar_vigia(s: Skeleton3D) -> void:
	var local: Transform3D = vila.mico.global_transform.affine_inverse() * s.global_transform
	var pontos := PackedVector2Array()
	for nome in SOLAS_VIGIA:
		var i := OssosBussola.id(s,nome)
		var osso := local * s.get_bone_global_pose(i) * s.get_bone_global_rest(i).affine_inverse()
		for ponto: Vector3 in SOLAS_VIGIA[nome]:
			var p := osso * ponto
			pontos.append(Vector2(p.x, p.y))
	# A rotação pode trocar o apoio do calcanhar para os dedos.
	# Recalcula a tangente comum até os dois contatos ficarem no mesmo nível.
	var normal := Vector2.DOWN
	for passo in 4:
		var esquerdo := Vector2(0, INF)
		var direito := Vector2(0, INF)
		for p in pontos:
			if p.x < 0 and normal.dot(p) < normal.dot(esquerdo):
				esquerdo = p
			elif p.x > 0 and normal.dot(p) < normal.dot(direito):
				direito = p
		var linha := direito - esquerdo
		if absf(normal.dot(linha)) < .00001:
			break
		normal = Vector2(-linha.y, linha.x).normalized()
	_base_vigia = Basis(Vector3.BACK, atan2(normal.x, normal.y))
	var sola := INF
	for p in pontos:
		sola = minf(sola, normal.dot(p))
	# Banco a .546. Margem para a pele entre os pontos amostrados.
	_altura_vigia = .552 - sola
	vila.mico.global_transform = barco.global_transform * Transform3D(_base_vigia, Vector3(.34, _altura_vigia, -.605))


func _physics_process(dt: float) -> void:
	if modo == "espera": return
	if cidade and modo == "fim":
		_posa()
		return
	barco.maos_ocupadas = modo == "fim" or rumo.carta.aberta; _posa()
	if _agua: _agua.set_shader_parameter("amarra", Vector2(barco.position.x, barco.position.z)); _agua.set_shader_parameter("giro_amarra", barco.rotation.y + PI * .5)
	_aviso -= dt; var p := barco.position
	if modo == "vela" and _aparelho_vela != rumo.aparelho_atual: objetivo()
	if modo == "vela" and barco.posicao_vela > 0:
		Trilha.tocar("14-Velas-ao-Vento" if cidade else "13-Alem-do-Molhe")
		modo = "rumo"; rumo.dicas_ligadas = true; objetivo()
	var eixo := (alvo-saida).normalized() if cidade else CANAL
	var avancou := (p-saida).dot(eixo)
	var lateral := absf((p-saida).dot(eixo.cross(Vector3.UP)))
	var fora := avancou < -14. or lateral > (110.0 if cidade else LARGURA) or avancou > saida.distance_to(alvo)+(-20.0 if cidade else 130.0)
	# De volta ao cais, corrigir antes de tocar a costa ou os postes.
	if not cidade and avancou < 100. and barco.direcao_frente().dot(eixo)<.96:
		fora = true
	if fora:
		var la := alvo - p; barco._guinada = lerp_angle(barco._guinada, atan2(-la.x, -la.z), 1.0 - exp(-1.6 * dt))
		if _aviso <= 0.0: _aviso = 9.0; _diz("Mico", "Por aí não! Olha a agulha." if modo != "luz" else ("A cidade é para lá!" if cidade else "A luz ficou para trás!"))
	var falta := Vector2(p.x - alvo.x, p.z - alvo.z).length()
	if modo == "rumo" and falta < avista and not _falando:
		if cidade: Trilha.tocar("20-Cidade-dos-Mastros_loop")
		modo = "luz"; objetivo(); viu_a_luz.emit(); _diz("Mico", "Terra à vista! Uma cidade inteira!" if cidade else "Olha! Uma luz lá na frente!")
	elif modo == "luz" and falta < perto: modo = "fim"; objetivo(); barco.definir_vela(0); _chega(); chegou.emit()
