extends "res://story/lighthouse.gd"
## A cidade portuaria: seguir a agulha de dia, amarrar o barco, conversar com quem passa e achar o rumo da ferraria.
## Sem pressa e sem derrota: fala-se com quem se quiser, pela ordem que se quiser.
signal viu_a_cidade
signal desembarcou
signal soube_do_navio
signal achou_ferraria
const COSTA := "res://world/painted/city/island.tscn"
const PARTIDA := Vector3(-277, 0, 104)
const VAGA := Vector3(-71.4, .06, 32.9)
const FRENTE := -1.282
# Os índices são os das falas e pistas. A feirante fica no posto 8.
const POSTOS := [
	[-70,54,145], [-60,34.75,35], [-60.8,53.35,100], [-59,30.5,160],
	[-98,1.1,50], [-57,72.2,148], [-76.2,-19.8,85], [-50.6,-6.5,50],
	[-53.5,-2.1,0], [66,-52,160], [74,-41,24], [-54,24,80],
	[-44,29,180], [79,89,50]]
const PUXA := {&"coluna": Vector3(-.12, 1, .18), &"bracoE": Vector3(.2, -.45, .9), &"antebracoE": Vector3(-.2, .1, 1), &"bracoD": Vector3(-.2, -.45, .9), &"antebracoD": Vector3(.2, .1, 1)}
## nome do modelo: [raio, altura, palpebra]
const GENTE := {"redeiro": [.28, 1.66, Color(.74, .5, .36)], "feirante": [.32, 1.58, Color(.42, .26, .18)], "marujo": [.3, 1.74, Color(.88, .62, .48)], "moradora": [.27, 1.6, Color(.88, .66, .5)]}
const LUGARES: Array[String] = ["marujo","moradora","redeiro","marujo","moradora","marujo","redeiro","marujo","feirante","moradora","redeiro","moradora","redeiro","moradora"]
const FALAS: Array[String] = ["Bom dia! Barquinho bonito, o seu.", "Cuidado com as cordas no chão!", "Um ferreiro sumido? Não sei, não.", "Navio estranho? Pergunte ao velho da rede.", "Peixe fresco! Olha o peixe fresco!", "Que mico mais simpático!", "Fruta docinha! Leva uma para a viagem.", "Quem sabe dos navios é o pescador da rede.", "Pão quentinho, saiu agora do forno!", "Não vi seu pai, querido. Boa sorte!", "Minhas pernas não sobem mais esta rua.", "A ferraria fica lá em cima, na praça.", "Esta fonte é mais velha que a cidade.", "O mestre ferreiro anda tão calado..."]
const DICAS := [2, 3, 7, 9]
static var molde := {}   ## so nos testes: que corpo usar enquanto falta um modelo
var manha: Node3D
var cidade: Node3D
var gente: Array[Morador] = []
var pescador: Morador
var falou := {}
var sabe := false        ## ja lhe disseram quem procurar
var _firme := Vector3.ZERO
var _com: Morador
var _lembrou_troca := false
var _dica_troca := 0.0
var coberturas: Array[StaticBody3D] = []


func _ready() -> void:
	desembarcou.connect(func(): SomDaCena.lugar("mercado","porto"))
	achou_ferraria.connect(func(): SomDaCena.lugar("lareira"))
	super(); convite.palavras["amarrar"] = "Amarrar o barco"; convite.palavras["conversar"] = "Conversar"


static func completa() -> bool: return ResourceLoader.exists(COSTA) and GENTE.keys().all(func(q: String) -> bool: return ResourceLoader.exists("res://characters/%s.glb" % q))


# Só lê recursos no segundo plano. Nós, colisões e materiais dinâmicos
# continuam sendo montados na thread principal ao terminar o recife.
static func arquivos_costa() -> Array[String]:
	var pasta := COSTA.get_base_dir() + "/"
	var recursos: Array[String] = [COSTA]
	var usadas := {}
	for item in JSON.parse_string(FileAccess.get_file_as_string(pasta + "list.json")):
		usadas[item.peca] = true
	for item in JSON.parse_string(FileAccess.get_file_as_string(pasta + "pieces/catalog.json")):
		if usadas.has(item.nome):
			recursos.append(pasta + "pieces/%s/%s.scn" % [item.familia, item.nome])
	for nome in ResourceLoader.list_directory(pasta + "dados"):
		if nome.ends_with(".res"):
			recursos.append(pasta + "data/" + nome)
	for nome in GENTE:
		recursos.append("res://characters/%s.glb" % nome)
	return recursos


## Ecra ja escuro: o barco volta ao rumo, agora de dia
func comecar(_recursos: Array = []) -> void:
	_falando = true; tela.objetivo(""); historia.relogio.hora(historia.porto, 0.0, 0.0)
	if manha:  # arruma o barco: fogareiro, maleta e cama saem da vista
		for q: Variant in [manha.maleta, manha.caixote, manha.refeicao, manha.cama, manha.montagem]: if is_instance_valid(q): q.hide()
		for p: PoseAlvo in manha._poses.values(): if is_instance_valid(p): p.queue_free()
		manha._poses.clear(); manha.set_physics_process(false); manha.convite.hide()
	# O terreno e a água pintada usam coordenadas mundiais.
	vila.exterior.hide()
	vila.exterior.process_mode = PROCESS_MODE_DISABLED
	vila.ilha.hide()
	vila.ilha.acabamento.hide()
	vila.ilha.process_mode = PROCESS_MODE_DISABLED
	vila.get_node("Mar").hide()
	vila.set_physics_process(false)
	historia.porto.set_physics_process(false)
	historia.porto.bando.hide()
	for morador in historia.porto.moradores: morador.hide()
	mar.farol.hide()
	# O array mantém as referências vivas até o fim da montagem, em qualquer ordem.
	cidade = load(COSTA).instantiate()
	cidade.name = "Cidade"
	cidade.campanha = true
	cidade.menino = vila.menino
	cidade.mico = vila.mico
	cidade.camera = vila.camera
	cidade.sol_exterior = vila.ilha.sol_exterior
	add_child(cidade)
	await cidade.montar_costa()
	await get_tree().physics_frame
	_povoa()
	mar.viu_a_luz.connect(func() -> void: viu_a_cidade.emit()); mar.chegou.connect(_atraca)
	_dia_claro()
	mar._falando = true  # A dica da carta não pode cortar o diálogo da dupla.
	mar.ondas.usar_mar_pintado(cidade.get_node("Mar"))
	mar.retoma(PARTIDA, _la("atracar")); await get_tree().create_timer(.5, false).timeout; tela.escurece(0.0, 1.4)
	await _fala("Mico", "E agora, para onde a gente vai?", 2.4); await _fala("Você", "A agulha do papai ainda aponta para lá.", 2.8); await _fala("Mico", "Então vamos atrás do seu pai!", 2.4)
	_falando = false; mar._falando = false; mar.rumo.dicas_ligadas = true; mar.objetivo()


## Manha limpa: o sol entra pela rua e a cidade ve-se de longe
func _dia_claro() -> void:
	var ar: Environment = vila.find_children("*", "WorldEnvironment", false, false)[0].environment; ar.fog_depth_begin = 30.0; ar.fog_depth_end = 520.0
	var sol := vila.find_children("*", "DirectionalLight3D", false, false)[0] as DirectionalLight3D; sol.rotation_degrees = Vector3(-46, 152, 0)
	for v: MeshInstance3D in mar.barco.find_children("*Velame*", "MeshInstance3D", true, false): if v.material_override is ShaderMaterial: (v.material_override as ShaderMaterial).set_shader_parameter("passa_sol", .75)


func _la(nome: String) -> Vector3: return (cidade.get_node(nome) as Node3D).global_position


func _ilha(p: Vector3) -> Vector3: return cidade.global_transform * p


func _process(_dt: float) -> void:
	# Uma lona não prende o Caju por baixo. Só sustenta a descida.
	if not cidade or not cidade.visible: return
	for teto in coberturas:
		var y: float = teto.get_child(0).global_position.y + .043
		var acima: bool = vila.mico.global_position.y >= y - .025
		if acima == teto.get_meta(&"por_cima",true): continue
		teto.set_meta(&"por_cima",acima)
		if acima: vila.mico.remove_collision_exception_with(teto)
		else: vila.mico.add_collision_exception_with(teto)


## --- quem mora na cidade ---
func _posto(id: String, p: Vector3, giro := 0.) -> void:
	var no := Marker3D.new()
	no.name = id
	no.position = p
	no.rotation.y = deg_to_rad(giro)
	cidade.add_child(no)


func _povoa() -> void:
	_posto("atracar", Vector3(VAGA.x,0,VAGA.z))
	_posto("desembarque", Vector3(-77,.99,37.4))
	_posto("ferraria", Vector3(-35.25,3.2,30.45))
	_posto("pescador", Vector3(-69, .985, 36.2), -60)
	for i in POSTOS.size():
		var q: Array = POSTOS[i]
		var y: float = cidade.altura(q[0], q[1])
		if i == 0: y = 1.115
		elif i in [1,2,3,4]: y = 1.6
		_posto("gente%d" % i, Vector3(q[0],y,q[1]),q[2])
	# O balcão tem colisão própria. A cobertura recebe o peso do Caju.
	var i_teto := 0
	for banca in cidade.get_node("Cidade").find_children("banca_*","Node3D",true,false):
		var caixa: AABB = banca.get_node("LOD0").get_aabb()
		var corpo := StaticBody3D.new()
		var forma := CollisionShape3D.new()
		var apoio := BoxShape3D.new()
		apoio.size = Vector3(caixa.size.x,.09,caixa.size.z)
		forma.shape = apoio
		forma.position.y = caixa.end.y - .125
		corpo.add_child(forma)
		banca.add_child(corpo)
		coberturas.append(corpo)
		_posto("telhado%d" % i_teto, banca.to_global(forma.position + Vector3.UP*.045))
		i_teto += 1
	for i in LUGARES.size(): var m := _pessoa(LUGARES[i], "gente%d" % i); if m: m.set_meta(&"lugar", i); gente.append(m)
	pescador = _pessoa("redeiro", "pescador")
	if pescador:
		_senta(pescador)
		var trama := preload("res://world/village/painter.gd").new()
		trama.rede(Vector3(-.325,0,0),Vector3(.325,0,0),.57,false)
		for s in [-1,1]:
			trama.bola(Vector3(.1625*s,-.403,0),Vector3.ONE*.052,trama.OURO,7)
		var rede := trama.juntar(pescador,"Rede",55.)
		var rig: Skeleton3D = pescador.corpo.esqueleto
		var pose_rede := PoseAlvo.new()
		pose_rede.alvo = {&"bracoE":Vector3(.32,-.75,.69),&"bracoD":Vector3(-.32,-.75,.69),&"antebracoE":Vector3(.21,.08,1.),&"antebracoD":Vector3(-.21,.08,1.)}
		pose_rede.peso = 1.
		rig.add_child(pose_rede)
		rig.skeleton_updated.connect(_apoiar_rede.bind(rig,rede))


func _apoiar_rede(rig: Skeleton3D, rede: MeshInstance3D) -> void:
	if not rig.is_inside_tree() or not is_instance_valid(rede) or not rede.is_inside_tree(): return
	# Os dois nós da malha seguem os dedos, inclusive ao terminar de sentar.
	var a := rig.to_global(rig.get_bone_global_pose(rig.find_bone("medio1E")).origin)
	var b := rig.to_global(rig.get_bone_global_pose(rig.find_bone("medio1D")).origin)
	var eixo := (a-b)/.65
	rede.global_transform = Transform3D(Basis(eixo,Vector3.UP,eixo.cross(Vector3.UP).normalized()),(a+b)*.5)


func _pessoa(modelo: String, lugar: String) -> Morador:
	var glb := "res://characters/%s.glb" % molde.get(modelo, modelo)
	if not ResourceLoader.exists(glb): return null
	var f: Array = GENTE[modelo]; var m := Morador.new(); m.name = "Pessoa_" + lugar; var forma := CollisionShape3D.new(); var c := CapsuleShape3D.new(); c.radius = f[0]; c.height = f[1]; forma.shape = c; forma.position.y = f[1] * .5; m.add_child(forma)
	m.posto_fixo(vila.mico)
	preload("res://world/game.gd").veste(m, glb, f[2], .7, 1.85); var no := cidade.get_node(lugar) as Node3D
	m.transform = Transform3D(Basis.IDENTITY, no.global_position + Vector3.UP * .06); add_child(m)
	var olha := -no.global_basis.z; m.angulo_frente = atan2(-olha.x, -olha.z); m.corpo.rotation.y = m.angulo_frente; m.distancia_olhar = 3.4; m.distancia_acenar = 0.0; vila.camera.braco.add_excluded_object(m.get_rid()); return m


func _senta(m: Morador) -> void:
	m.set_physics_process(false)
	m.position.y -= .06
	m.sentado = true
	m.estado = Morador.Estado.SENTADO
	preload("res://world/kit/props.gd").peca(m, "banqueta", -m.direcao_frente()*.035, .422, m.angulo_frente)


## --- chegar ---
func _atraca() -> void:
	_falando = true; await _fala("Você", "Olha o tamanho desse porto!", 2.6); await get_tree().create_timer(1.6, false).timeout; await tela.escurece(1.0, .8).finished
	var b: Node3D = mar.barco; mar.modo = "espera"; mar.rumo.process_mode = Node.PROCESS_MODE_DISABLED
	for c: Node in mar.rumo.get_children(): if c is CanvasLayer or c is CanvasItem or c is Node3D: c.hide()
	b.desembarcar(); b.set_physics_process(false); b.global_transform = cidade.global_transform * Transform3D(Basis(Vector3.UP, .289 + PI*.5), VAGA)
	mar._agua.set_shader_parameter("amarra", Vector2(b.position.x, b.position.z)); mar._agua.set_shader_parameter("giro_amarra", PI * 1.5)
	mar.ondas.usar_mar_pintado(vila.get_node("Mar"))
	for pose: PoseAlvo in mar._poses: pose.queue_free()
	mar._poses.clear(); mar.camera.set_physics_process(false); mar.camera.set_process_unhandled_input(false); mar.farol.hide()
	vila.menino.set_physics_process(false); vila.menino.estado = Jogador.Estado.PARADO; vila.mico.estado = Companheiro.Estado.SENTADO; _no_barco(vila.menino, Vector3(-.2, .2, -.55), PI * .5); _no_barco(vila.mico, Vector3(0, .62, -1.45), PI * .4)
	_mostra(b.global_transform * Vector3(-3.85, 3.2, 1.65), b.global_transform * Vector3(-.3, .92, -.55), 0.0, 48.0); tela.escurece(0.0, .9); modo = "amarra"; _falando = false; objetivo()


func _no_barco(q: CharacterBody3D, onde: Vector3, giro: float) -> void:
	var g: Transform3D = mar.barco.global_transform; _corpo(q).rotation = Vector3.ZERO; q.collision_layer = 0; q.collision_mask = 0
	_poe(q, g * onde, g.basis.get_euler().y + giro)


func _amarra() -> void:
	_falando = true; objetivo(); var b: Node3D = mar.barco; var p := PoseAlvo.new(); p.alvo = PUXA; _corpo(vila.menino).esqueleto.add_child(p); create_tween().tween_property(p, "peso", 1.0, .4)
	_corda(b.global_transform * Vector3(-.75, 1.0, -.6), cidade.to_global(Vector3(-72.22,1.27,34.47)))
	await get_tree().create_timer(.5, false).timeout;
	await _fala("Você", "Pronto. Agora dei o nó do vovô. Não foge!", 2.4); await tela.escurece(1.0, .5).finished; p.queue_free()
	vila.menino.collision_layer = 2 if b._piloto_camada == 0 else b._piloto_camada; vila.menino.collision_mask = b._piloto_mascara; vila.mico.collision_layer = vila.mico.camada_companheiro; vila.mico.collision_mask = vila.mico.mascara_mundo
	add_child(dupla); dupla.preparar(vila.menino, vila.mico, vila.camera); dupla.trocou.connect(_troca_na_rua)
	_poe(vila.menino, _ilha(Vector3(-71,.995,35.6)), FRENTE); _poe(vila.mico, _ilha(Vector3(-71.8,.995,35.25)), FRENTE); _firme = vila.menino.global_position
	vila.menino.set_physics_process(true); vila.mico.set_physics_process(true); vila.mico.estado = Companheiro.Estado.PARADO; vila.camera._guinada = FRENTE; vila.camera._inclinacao = -.16; vila.camera.teletransportar(); _solta_camera(); vila.mico.camera = vila.camera.camera
	dupla.ativa = true; modo = "procura"; desembarcou.emit(); tela.escurece(0.0, .8); _conversa(true)
	await _fala("Mico", "Quanta gente! Alguém deve ter visto o seu pai.", 3.0); await _fala("Você", "Vamos perguntar.", 1.8); _conversa(false)


func _troca_na_rua(quem: StringName) -> void:
	objetivo()
	if modo != "procura" or _falando or quem != &"mico": return
	Trilha.tocar("03-O-Rabo-do-Caju_loop")
	await get_tree().create_timer(12.0, false).timeout
	if modo in ["procura", "sobe"] and Trilha.faixa == "03-O-Rabo-do-Caju_loop":
		Trilha.tocar("20-Cidade-dos-Mastros_loop")


func _corda(a: Vector3, b: Vector3) -> void:
	var pts := []
	for i in 11: var u := i / 10.0; pts.append(a.lerp(b, u) + Vector3.DOWN * sin(u * PI) * .22)
	var o := Pecas.new(); var no := Node3D.new(); add_child(no)
	for i in 10: o.tubo(pts[i], pts[i + 1], .022, "c99a5b", 7)
	o.juntar(no, "Amarra")


## --- a rua ---
func objetivo() -> void:
	if _falando: tela.objetivo(""); return
	match modo:
		"amarra": tela.objetivo("Amarre o barco no cais")
		"procura": tela.objetivo("Fale com o pescador que conserta a rede" if sabe else "Pergunte pelo papai na cidade")
		"sobe": tela.objetivo("Suba a rua até a ferraria, na praça")
		_: if modo != "espera": tela.objetivo("")


func pista() -> String:
	if _falando: return ""
	if modo == "amarra": return "amarrar"
	if modo in ["procura", "sobe"] and not dupla._voando and dupla.atual() == &"menino":
		_com = _perto(); if _com: return "conversar"
	return ""


func _perto() -> Morador:
	var p: Vector3 = _quem().global_position; var melhor: Morador; var d := 2.1
	var todos := gente.duplicate(); if pescador: todos.append(pescador)
	for m: Morador in todos:
		var q := m.global_position.distance_to(p); if q < d: d = q; melhor = m
	return melhor


func _physics_process(_dt: float) -> void:
	var segura := Input.is_action_pressed(&"agir"); var fazer: bool = convite.pedido or (segura and not _segurava); _segurava = segura; convite.pedido = false; convite.salto = false; convite.queue_redraw()
	if modo in ["espera", "fim"] or _falando: return
	if modo in ["procura", "sobe"]:
		if _molhou(): return
		if modo == "sobe" and vila.menino.global_position.distance_to(_la("ferraria")) < 5.6: _chega_ferraria(); return
		if _dica_troca > 0.0 or (fazer and not _lembrou_troca):
			var junto := not dupla._voando and dupla.atual() == &"mico" and not tela.caixa.visible and convite.meio != "●" and _perto() != null
			if junto and not _lembrou_troca:
				_lembrou_troca = true
				_dica_troca = 4.0
			_dica_troca = maxf(0.0, _dica_troca - _dt) if junto else 0.0
			if _dica_troca > 0.0:
				var botao := "Q" if convite.meio == "F" else ("L1" if convite.meio == "□" else "LB")
				tela.objetivo("%s   Volte para o menino" % botao)
			else:
				objetivo()
		if dupla.atual() == &"mico" and not falou.has("vista"):
			for i in 3: if vila.mico.is_on_floor() and vila.mico.global_position.distance_to(_la("telhado%d" % i)) < 1.6: falou["vista"] = true; _solto("Mico", "Que vista! Dá para ver a cidade inteira!")
	var id := pista(); if not fazer or id == "": return
	if id == "amarrar": _amarra()
	else: _conversa_com(_com)


## Quem cai na agua volta ao ultimo chao firme
func _molhou(etapa: Node3D = self) -> bool:
	var q: CharacterBody3D = etapa._quem()
	if q.is_on_floor() and q.global_position.y > .9: _firme = q.global_position; q.set_meta(&"porto_seco", _firme)
	elif q.global_position.y < .35: _seca(q, etapa); return true
	return false


func _seca(q: CharacterBody3D, etapa: Node3D) -> void:
	# A etapa que recebeu a queda bloqueia o movimento e recupera seu objetivo.
	etapa._conversa(true)
	await tela.escurece(1.0, .3).finished
	_poe(q, q.get_meta(&"porto_seco", _firme) + Vector3.UP * .1, q.angulo_frente)
	vila.camera.teletransportar()
	tela.escurece(0.0, .5)
	await etapa._fala("Mico", "Brrr! Que água gelada!", 1.8)
	etapa._conversa(false)


func _solto(nome: String, texto: String) -> void:
	tela.diz(nome, texto); await get_tree().create_timer(2.8, false).timeout
	if tela.fala.text == texto and tela.quem.text == tela.NOMES.get(nome, nome): tela.diz("", "")


func _conversa_com(m: Morador) -> void:
	_conversa(true); var eu: Vector3 = vila.menino.global_position; var d := m.global_position - eu; d.y = 0; d = d.normalized()
	vila.menino.angulo_frente = atan2(-d.x, -d.z); vila.menino.corpo.rotation.y = vila.menino.angulo_frente
	if m == pescador: await _pescador(d)
	else:
		_enquadra(m, d)
		var i: int = m.get_meta(&"lugar"); falou[i] = true; await _fala("Você", ["Oi! Você viu o meu pai? Ele é ferreiro.", "Com licença! Procuro o meu pai."][i % 2], 2.4); _diz_por(m, FALAS[i], 3.2); await get_tree().create_timer(3.4, false).timeout; tela.diz("", "")
		if not sabe and (i in DICAS or falou.size() >= 2): sabe = true; await _fala("Mico", "O pescador da rede! Ele deve saber.", 2.6)
	_solta_camera(); _conversa(false)


## Os dois de lado, do lado que estiver livre
func _enquadra(m: Morador, d: Vector3) -> void:
	var meio: Vector3 = (vila.menino.global_position + m.global_position) * .5 + Vector3.UP * 1.0; var e := get_world_3d().direct_space_state; var melhor := meio; var longe := 0.0
	for giro: float in [1.2, -1.2, .8, -.8, 1.7, -1.7]:
		var para := meio - d.rotated(Vector3.UP, giro) * 2.9 + Vector3.UP * .4; var c := PhysicsRayQueryParameters3D.create(meio, para, 1); var r := e.intersect_ray(c); var livre: float = 1.0 if r.is_empty() else meio.distance_to(r.position) / 2.95
		if livre > longe + .05: longe = livre; melhor = meio.lerp(para, livre * (1.0 if livre >= 1.0 else .88))
		if livre >= 1.0: break
	if longe > .55: _mostra(melhor, meio, .8, 46.0)


func _diz_por(m: Morador, texto: String, t: float) -> void:
	var c := _corpo(m); if c.cara: c.cara.falar(texto, t)
	tela.diz("Pescador" if m == pescador else "", texto)


func _velho(texto: String, t: float) -> void:
	_diz_por(pescador, texto, t); await get_tree().create_timer(t, false).timeout; tela.diz("", ""); await get_tree().create_timer(.18, false).timeout


func _pescador(d: Vector3) -> void:
	var meio: Vector3 = (vila.menino.global_position + pescador.global_position) * .5 + Vector3.UP * .85; var lado := d.cross(Vector3.UP)
	_mostra(meio + lado * 2.7 + Vector3.UP * .35, meio, 1.0, 44.0); await _fala("Você", "Bom dia! Procuro o meu pai. Ele é ferreiro.", 2.8)
	if modo == "sobe": await _velho("O mestre ferreiro fica lá na praça. Suba a rua.", 3.0); return
	await _velho("Ferreiro? Aqui só tem o mestre lá da praça.", 3.0); await _fala("Mico", "E passou algum navio diferente?", 2.4)
	_mostra(pescador.global_position + Vector3.UP * 1.15 - d * 1.5 + lado * .55, pescador.global_position + Vector3.UP * 1.0, 1.1, 38.0)
	await _velho("Passou um, de noite. Bem grande, cheio de soldados de azul.", 3.8); await _fala("Você", "São eles! Levaram o meu pai!", 2.6)
	await _velho("Shh! Fale baixo, menino. Pergunte ao mestre ferreiro.", 3.6); await _fala("Você", "Obrigado, moço!", 1.8); sabe = true; modo = "sobe"; soube_do_navio.emit()


func _chega_ferraria() -> void:
	_conversa(true); var f := _la("ferraria")
	_mostra(f + Vector3(1.25, 2.35, -5.7), f + Vector3(.3, 1.35, 2.5), 1.8, 52.0); await _fala("Mico", "É aqui! Olha o fogo aceso.", 2.6); await _fala("Você", "Ele vai reconhecer a marca do papai.", 3.0)
	Trilha.tocar()
	modo = "fim"; achou_ferraria.emit()
