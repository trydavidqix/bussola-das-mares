extends Node3D
const Trilha = preload("res://music/music.gd")
## Abertura: o menino acorda no aniversario, a familia entra com o bolo e o papai leva-o a taverna.
var fecho: Callable
var _pesca_pronta: Node3D
var _festa_pronta: Node3D
var livro_pronto: LivroBrasoes

# A carta já cobre o mundo. Preparar o primeiro desenho sem mudar a
# posição do elenco, sem entrar na taverna e sem consumir comandos.
func preparar_desenhos() -> void:
	if not _festa_pronta or DisplayServer.get_name() == "headless": return
	var anterior := get_viewport().get_camera_3d()
	_festa_pronta.sala.show()
	_festa_pronta.lente.olhar(Vector3(0, 3.3, 6.58), Vector3(0, .76, 3.13), 61.)
	_festa_pronta.lente.cam.current = true
	livro_pronto = LivroBrasoes.new()
	livro_pronto.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(livro_pronto)
	livro_pronto.abrir()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	livro_pronto.fechar()
	livro_pronto.process_mode = Node.PROCESS_MODE_INHERIT
	_festa_pronta.sala.hide()
	anterior.current = true

var maes: Array[Ator] = []

func preparar_pistas() -> void:
	if oficina.has_node("achado_menino/MapaDoBrasao"): return
	var pecas := preload("res://story/clues.gd").new()
	oficina.get_node("achado_menino").add_child(pecas.mapa())
	oficina.get_node("achado_mico").add_child(pecas.bussola())

func _preparar_dia() -> void:
	preparar_pistas()
	_pesca_pronta = Pesca.new()
	_pesca_pronta.name = "Pesca"
	_pesca_pronta.process_mode = Node.PROCESS_MODE_DISABLED
	porto.add_child(_pesca_pronta)
	_pesca_pronta.painel.hide()
	_festa_pronta = Festa.new()
	_festa_pronta.name = "Festa"
	_festa_pronta.process_mode = Node.PROCESS_MODE_DISABLED
	porto.add_child(_festa_pronta)
	_festa_pronta.preparar_sala(porto)
	for lugar: Node in [vila.quarto, oficina.sala]:
		var atriz := Ator.criar("mae", Color(.90, .62, .48), .58)
		lugar.add_child(atriz)
		atriz.hide()
		maes.append(atriz)

signal cena_acabou
signal chegou_taverna
signal festa_feita
signal tem_peixe  ## o menino acabou de pescar o peixe da vovo
const Pesca := preload("res://fishing/fishing.gd")
const Festa := preload("res://party/party.gd")
var PRACA: Vector2:
	get: return vila.plano("tavern",-3.4, 3.2)
var PORTA: Vector2:
	get: return vila.plano("tavern",-.9, 3.0)
var VOVO_COZINHEIRA: Vector2:
	get: return vila.plano("tavern",.1, 1.8)
var VOVO_PESCADOR: Vector2:
	get: return vila.plano("tavern",1.7, 4.2)
const JUNTO_A_TESTA := Vector3(.155, .105, .136)
const PELE := Color(0.80, 0.50, 0.34)
var porto: Node3D
var vila: Node3D
var tela: Legenda
var cam: Camera3D
var palco: Node3D
var menino: Ator
var mico: Ator
var pai: Ator
var mae: Ator
var bolo: Node3D
var em_cena := true
var pulou := false
var _solto := false  ## a tecla tem de ser largada antes, para um toque nao saltar duas cenas
var _rota: Array[Vector2] = []
var _guia: Morador
var pesca: Node3D
var festa: Node3D
var volta: Node3D  ## a mamae busca o menino: casa, quarto e forja
var mar: Node3D  ## a travessia ate ao farol
var ilha: Node3D  ## o barco abandonado e o farol
var peixe: Node3D  ## o medalhao e o fundo do mar
var _carga_cidade: Array[String] = []
var _costa_pronta: Array[Resource] = []
var _em_leitura: Array[String] = []
var porto_novo: Node3D  ## a cidade portuaria
var ferraria: Node3D
var preparativos: Node3D
var baleia: Node3D
const Baleia := preload("res://story/whale.gd")
const Preparativos := preload("res://story/preparations.gd")
const Chegada := preload("res://story/arrival.gd")
const Ferraria := preload("res://story/smithy.gd")
var manha: Node3D  ## acordar, pescar e comer no barco
var noite: Node3D  ## a escada, o livro, a fuga e o barco
var bagunca: Node3D
const Oficina = preload("res://world/dad_workshop/workshop.gd")
var oficina: Oficina
const Relogio = preload("res://wildlife/sky/time_of_day.gd")
var relogio: Relogio
var _peixe := &"pescada"
var _olhos: Tween


func _ready() -> void:
	# No menu, o porto ja e filho desta cena. O roteiro espera a escolha.
	if porto != null:
		set_process(false)
		return
	porto = preload("res://world/harbour.tscn").instantiate()
	add_child(porto)
	iniciar_historia()


func iniciar_historia() -> void:
	tree_exiting.connect(Trilha.limpar)
	set_process(true)
	vila = porto.vila
	tela = Legenda.new()
	cam = Camera3D.new()
	palco = Node3D.new()
	bolo = Node3D.new()
	oficina = Oficina.new()
	relogio = Relogio.new()
	add_child(tela)
	oficina.name = "Oficina"; porto.add_child(oficina); oficina.ligar(porto); porto.add_child(relogio)
	tela.preto.color.a = 1.0; tela.abertura = 0.0; tela.pular.text = "Esc para pular"
	palco.position = vila.origem_quarto; palco.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(palco)
	menino = Ator.criar("menino", Color(.87, .55, .40), .65); mico = Ator.criar("mico", Color(.42, .28, .27), .21); pai = Ator.criar("pai", PELE, .751); mae = Ator.criar("mae", Color(.90, .62, .48), .58)
	for a: Ator in [menino, mico, pai, mae]: palco.add_child(a)
	palco.add_child(cam); cam.near = 0.04; cam.fov = 60
	bolo.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; preload("res://story/cake.gd").new().montar(bolo); pai.add_child(bolo); pai.corpo.levar_bandeja(bolo)
	# Os dois entram juntos assim que a porta abre. Carregar enquanto o
	# menino acorda e liberar com o palco quando a cena terminar.
	for adulto: Ator in [pai,mae]:
		adulto.corpo.preparar_entrada()
	var pecas := preload("res://story/mess.gd").new(); pecas.montar(vila.quarto); bagunca = pecas.tudo
	vila.mudar(true); vila.process_mode = Node.PROCESS_MODE_DISABLED; vila.menino.visible = false; vila.mico.visible = false
	if fecho.is_valid(): _preparar_dia()
	cam.current = true; _roteiro()


func _sombras_quarto() -> void:
	var sotao: MeshInstance3D = vila.quarto.get_node("Sotao")
	var mat := sotao.get_active_material(0) as ShaderMaterial
	var pontos := PackedVector4Array()
	pontos.resize(4)
	var elenco := [menino, mico, pai, mae] if em_cena and is_instance_valid(palco) else [vila.menino, vila.mico, null, volta._na_sala if volta != null else null]
	for i in 4:
		var ator: Node3D = elenco[i]
		if is_instance_valid(ator) and ator.is_visible_in_tree():
			var p := sotao.to_local(ator.global_position)
			pontos[i] = Vector4(p.x, p.y, p.z, [.231, .167, .319, .295][i])
	mat.set_shader_parameter("atores", pontos)


## Quem cai na agua e nao acha a saida ouve do Caju por onde se sobe
var _na_agua := 0.0

func _ajuda_na_agua(dt: float) -> void:
	var nada: bool = vila.menino.estado == Jogador.Estado.NADANDO and not vila.ilha.em_agua_doce
	var antes := _na_agua; _na_agua = _na_agua + dt if nada else 0.0
	if antes < 5.0 and _na_agua >= 5.0 and not tela.caixa.visible: tela.diz("Mico", "Vamos subir! Nade até o píer e siga em frente.")
	elif (antes >= 5.0 and antes < 9.0) and (_na_agua >= 9.0 or not nada) and tela.fala.text.begins_with("Vamos subir!"): tela.diz("", "")
	if _na_agua >= 25.0: _na_agua = 0.0


func _input(evento: InputEvent) -> void:
	# Na prévia do título, a confirmação chega antes de existir o capítulo salvo.
	if vila == null and evento.is_pressed() and (evento is InputEventMouseButton or evento.is_action(&"ui_accept")):
		Legenda.controle = evento is InputEventJoypadButton
	if em_cena and _solto and evento is InputEventJoypadButton and evento.button_index == JOY_BUTTON_START and evento.pressed:
		pulou = true


func _process(_delta: float) -> void:
	if vila.quarto.visible: _sombras_quarto()
	if em_cena:
		var aperta := Input.is_key_pressed(KEY_ESCAPE)
		if aperta and _solto: pulou = true
		_solto = not aperta
		if not Input.get_connected_joypads().is_empty(): tela.pular.text = "Esc ou Options para pular" if Entradas.rotulo("X") != "X" else "Esc ou Start para pular"
	else:
		_ajuda_na_agua(_delta)
		if _guia != null: _guiar(_delta)
		if pesca != null and (festa == null or festa.modo == "fora"):  # em casa e na oficina nao ha pesca nem caderno
			# À noite o píer é a partida do barco. A pesca da vila já terminou.
			var ligada: bool = noite == null and not vila.dentro and oficina.modo == &"fora"
			pesca.process_mode = Node.PROCESS_MODE_INHERIT if ligada else Node.PROCESS_MODE_DISABLED; pesca.painel.visible = ligada


## Espera t segundos; volta logo se a cena foi saltada
func _t(t: float) -> void:
	var passou := 0.0
	while passou < t and not pulou:
		await get_tree().process_frame
		passou += get_process_delta_time()


func _fala(nome: String, texto: String, t := 2.6) -> void:
	if pulou: return
	var quem: Ator = menino if nome == "Você" else (mico if nome == "Mico" else null)
	if nome == "Papai": quem = pai
	if nome == "Mamãe": quem = mae
	if quem and quem.corpo.cara: quem.corpo.cara.falar(texto,t)
	tela.diz(nome, texto); await _t(t); tela.diz("", "")
	await _t(0.18)


func _corta(onde: Vector3, para: Vector3, fov := 50.0) -> void:
	cam.position = onde; cam.look_at(palco.to_global(para)); cam.fov = fov


## Movimento lento da camera, a olhar sempre para o mesmo sitio
func _desliza(de: Vector3, ate: Vector3, para: Vector3, t: float) -> void:
	var w := create_tween(); w.tween_method(func(k: float) -> void: if not pulou: cam.position = de.lerp(ate, k); cam.look_at(palco.to_global(para)), 0.0, 1.0, t).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _pisca(ate: float, t: float) -> void:
	if pulou: return
	if _olhos: _olhos.kill()
	_olhos = create_tween(); _olhos.tween_property(tela, "abertura", ate, t).set_trans(Tween.TRANS_SINE); await _t(t)


const ESPARRAMADO := {&"bracoE": Vector3(1, .5, -.1), &"antebracoE": Vector3(.7, .9, -.1), &"bracoD": Vector3(-1, -.25, -.05), &"antebracoD": Vector3(-1, .15, -.05), &"coxaE": Vector3(.55, -1, .1), &"canelaE": Vector3(.2, -1, -.12), &"coxaD": Vector3(-.35, -1, .45), &"canelaD": Vector3(-.4, -1, -.45)}
const MICO_TORTO := {&"coluna": Vector3(.1, 1, 0), &"bracoE": Vector3(1, .6, 0), &"bracoD": Vector3(-1, .3, 0), &"antebracoD": Vector3(-.6, 1, 0), &"coxaE": Vector3(.9, -.8, .1), &"canelaE": Vector3(.3, -1, -.2), &"coxaD": Vector3(-.1, -1, .12), &"canelaD": Vector3(0, -1, -.42), &"peD": Vector3(0, -1, -.12)}
const LEVA_BOLO := {&"bracoE": Vector3(.28, -1, .28), &"antebracoE": Vector3(-.22, -.42, 1), &"maoE": Vector3(-.3, .1, 1), &"bracoD": Vector3(-.28, -1, .28), &"antebracoD": Vector3(.22, -.42, 1), &"maoD": Vector3(.3, .1, 1)}
const SENTADO := {&"coluna": Vector3(0, 1, .06), &"coxaE": Vector3(.25, -.12, 1), &"canelaE": Vector3(.05, -.18, 1), &"coxaD": Vector3(-.25, -.12, 1), &"canelaD": Vector3(-.05, -.18, 1), &"bracoE": Vector3(.55, -1, .1), &"antebracoE": Vector3(.2, -1, .5), &"bracoD": Vector3(-.55, -1, .1), &"antebracoD": Vector3(-.2, -1, .5)}
const VIVA := {&"coluna": Vector3(0, 1, .02), &"coxaE": Vector3(.25, -.12, 1), &"canelaE": Vector3(.05, -.18, 1), &"coxaD": Vector3(-.25, -.12, 1), &"canelaD": Vector3(-.05, -.18, 1), &"bracoE": Vector3(.6, 1, .1), &"antebracoE": Vector3(.1, 1, .1), &"bracoD": Vector3(-.6, 1, .1), &"antebracoD": Vector3(-.1, 1, .1)}
const BEIJO := {&"coluna": Vector3(0, 1, .55), &"peito": Vector3(0, 1, .75), &"bracoE": Vector3(.2, -.5, 1), &"antebracoE": Vector3(-.1, 0, 1), &"bracoD": Vector3(-.2, -.5, 1), &"antebracoD": Vector3(.1, 0, 1)}


func _dormem() -> void:
	menino.deitar(Vector3(2.62, .61, 2.45), .08); menino.posar(ESPARRAMADO); menino.dormir(true); menino.toca(&"parado", .5)
	mico.deitar(Vector3(2.9, .73, 3.65), 1.25); mico.posar(MICO_TORTO); mico.dormir(true); mico.toca(&"parado", .6)


## Onde um osso fica ja com a pose aplicada (o esqueleto so a mostra durante a modificacao)
func _osso(a: Ator, nome: StringName) -> Vector3:
	await a.pose.modification_processed
	var e := a.corpo.esqueleto; return palco.to_local(e.to_global(e.get_bone_global_pose(OssosBussola.id(e,nome)).origin))


## Encosta a sola do mico na JUNTO_A_TESTA do menino, seja qual for a pose
func _junto_a_testa() -> void:
	await get_tree().process_frame
	var cara: Vector3 = await _osso(menino, &"cabeca"); var pe: Vector3 = await _osso(mico, &"bicoD")
	mico.position += cara + JUNTO_A_TESTA - pe


func _roteiro() -> void:
	_dormem(); pai.posar(LEVA_BOLO); pai.de_pe(Vector3(-.15, 0, -3.1), Vector3(-.15, 0, 0)); mae.de_pe(Vector3(.95, 0, -3.5), Vector3(.95, 0, 0))
	await _junto_a_testa()
	# 1. Pelos olhos do menino, ainda com sono
	menino.visible = false; mico.visible = false; pai.visible = false; mae.visible = false; _corta(Vector3(2.93, .85, 3.6), Vector3(1.4, 1.75, -2.5), 72)
	Trilha.tocar("02-Sete-Velas")
	SomDaCena.lugar("sol")
	tela.escurece(0.0, .6); await _t(1.0); await _pisca(.22, 1.1); await _t(.35); await _pisca(.02, .5); await _t(.4); await _pisca(.5, .9)
	_fala("", "( nhéééc... a porta abre devagarinho )", 2.6); await _t(1.2); await _pisca(.0, .35); await _pisca(.62, .5); await _t(.9); await _pisca(0, .45)
	# 2. Por tras dos pais: a grande bagunca
	# Se o disco ainda estiver ocupado, terminar a piscada com os dois
	# já no palco. Um erro de importação não pode prender o roteiro.
	var prazo := Time.get_ticks_msec()+5000
	while not pulou and (pai.corpo.nivel != 0 or mae.corpo.nivel != 0) and Time.get_ticks_msec() < prazo:
		await get_tree().process_frame
	menino.visible = true; mico.visible = true; pai.visible = true; mae.visible = true; _desliza(Vector3(.35, 2.15, -4.1), Vector3(.45, 2.0, -3.1), Vector3(1.6, .7, 2.4), 5.5); cam.fov = 58; tela.abertura = 1.0
	Trilha.baixo = true
	pai.anda(Vector3(.1, 0, -.9), .55); mae.anda(Vector3(1.35, 0, -1.2), .55)
	await _t(1.0); await _fala("Mamãe", "Shhh... eles ainda estão dormindo.", 2.8); await _t(.5)
	# 3. De perto: os dois no travesseiro
	_desliza(Vector3(2.35, 2.08, 2.45), Vector3(2.5, 1.78, 2.8), Vector3(2.74, .65, 3.43), 5.5); cam.fov = 48; await _t(.8)
	await _fala("Papai", "Olha só essa bagunça!", 2.3); await _fala("Mamãe", "Hoje pode. É aniversário dele!", 2.5)
	# 4. Acordar
	pai.de_pe(Vector3(1.1, 0, .9), Vector3(2.9, 0, 2.6)); mae.de_pe(Vector3(.75, 0, 1.95), Vector3(2.9, 0, 2.7)); pai.toca(&"parado"); mae.toca(&"parado")
	_corta(Vector3(3.1, 1.1, 3.3), Vector3(1.05, 1.28, 1.5), 60); menino.visible = false; mico.visible = false
	await _fala("Papai", "Feliz aniversário, filhão!", 2.6)
	menino.dormir(false); mico.dormir(false); menino.visible = true; mico.visible = true
	menino.transform = Transform3D(Basis(Vector3.UP, .95), Vector3(2.85, .11, 2.95)); menino.posar(SENTADO); mico.transform = Transform3D(Basis(Vector3.UP, .85), Vector3(2.5, .57, 2.4)); mico.solta(.01); mico.toca(&"acenar")
	_desliza(Vector3(.35, 1.75, .9), Vector3(.6, 1.65, 1.15), Vector3(2.8, .85, 2.6), 5.0); cam.fov = 48; pai.visible = false; mae.visible = false
	Trilha.tocar("03-O-Rabo-do-Caju_loop")
	await _fala("Mico", "Bolo?! Cadê o bolo?", 2.3); menino.posar(VIVA); await _fala("Você", "Oba! Bolo!", 2.0); mico.toca(&"parado")
	# 5. Beijos e o combinado do dia
	pai.visible = true; mae.visible = true; menino.posar(SENTADO); mae.de_pe(Vector3(1.98, 0, 2.62), Vector3(3.0, 0, 2.95)); mae.posar(BEIJO, .7); _desliza(Vector3(3.5, 1.65, .25), Vector3(3.35, 1.5, .5), Vector3(2.4, .85, 2.7), 6.0); cam.fov = 52
	await _fala("Mamãe", "Parabéns, meu amor. Muitos beijos!", 2.8); mae.solta(.6)
	await _fala("Papai", "Agora a gente precisa trabalhar.", 2.6); await _fala("Mamãe", "Hoje você fica com a vovó, na taverna.", 2.9)
	mico.toca(&"acenar"); await _fala("Mico", "Comida da vovó? Eu vou!", 2.4)
	tela.diz("", ""); tela.escurece(1.0, .5); await get_tree().create_timer(.55, false).timeout; _joga()


## Passa o controle ao jogador, no quarto
func _joga() -> void:
	em_cena = false; palco.queue_free()
	if _olhos: _olhos.kill()
	tela.diz("", ""); tela.abertura = 1.0; tela.pular.text = ""
	vila.process_mode = Node.PROCESS_MODE_INHERIT; vila.menino.visible = true; vila.mico.visible = true
	vila.menino.position = vila.origem_quarto + Vector3(1.1, .05, 1.0); vila.mico.position = vila.origem_quarto + Vector3(.3, .05, .6)
	for c: CharacterBody3D in [vila.menino, vila.mico]: c.velocity = Vector3.ZERO; c.reset_physics_interpolation()
	vila._interior(); vila.vista_quarto.reset_physics_interpolation(); vila.vista_quarto.current = true
	# a mamae ja foi trabalhar; o papai espera a porta
	for m: Morador in porto.moradores.duplicate():
		if m.name == &"Mae": porto.moradores.erase(m); m.visible = false; m.process_mode = Node.PROCESS_MODE_DISABLED
		if m.name == &"Pai": _guia = m
	_rota.assign([Vector2(72,23), Vector2(79.4,26.6), Vector2(87.6,45.4), Vector2(95,47), PRACA, PORTA])
	_guia.position = vila.ponto("home",-8.9,-12,.05); _guia.pontos_passeio.clear(); _guia.pausa_min = 0.0; _guia.pausa_max = 0.0; _guia.velocidade_andar = 2.1; _guia.distancia_acenar = 3.0; _guia.reset_physics_interpolation()
	# os avos esperam a porta da taverna
	_espera(&"AvoCozinheira", [VOVO_COZINHEIRA]); _espera(&"AvoPescador", [VOVO_PESCADOR])
	tela.objetivo("Vá com o papai até a taverna da vovó"); tela.escurece(0.0, .7); cena_acabou.emit()


func _espera(nome: StringName, pontos: Array[Vector2], ja := true) -> void:
	var m: Morador = porto.get_node(NodePath(nome)); m.pontos_passeio.clear()
	for q: Vector2 in pontos: m.pontos_passeio.append(Vector3(q.x, vila.altura(q.x, q.y), q.y))
	if ja: m.position = m.pontos_passeio[0] + Vector3(0, .05, 0); m.reset_physics_interpolation()


## Quem já está na praça ou com os avós não precisa voltar para buscar o pai.
func _na_praca() -> bool:
	if vila.dentro: return false
	var filho := Vector2(vila.menino.position.x, vila.menino.position.z)
	var trecho := Geometry2D.get_closest_point_to_segment(filho, PRACA, PORTA)
	var alcance := _guia.distancia_acenar
	return filho.distance_to(trecho) <= alcance or filho.distance_to(VOVO_COZINHEIRA) <= alcance or filho.distance_to(VOVO_PESCADOR) <= alcance


func _filho_no_caminho(direcao: Vector2) -> bool:
	for i in _guia.get_slide_collision_count():
		var contato := _guia.get_slide_collision(i)
		for j in contato.get_collision_count():
			if contato.get_collider(j) != vila.menino: continue
			var normal := contato.get_normal(j)
			if Vector2(normal.x, normal.z).dot(direcao) < 0.0: return true
	return false


var _saiu_de_casa := false
var _espera_pai := 0.0
var _pai_chamou := false

## O papai vai a frente e espera se o menino ficar para tras
func _guiar(dt: float) -> void:
	if vila.dentro or _rota.is_empty(): return
	if not _saiu_de_casa:
		_saiu_de_casa = true
		SomDaCena.tocar("porta",vila.menino.global_position); SomDaCena.lugar("sol","porto")
		Trilha.tocar("04-Rua-das-Redes_loop")
	var p := Vector2(_guia.position.x, _guia.position.z); var perto: float = _guia.position.distance_to(vila.menino.position)
	var restante := _rota[0] - p
	if restante.length() < .6:
		_rota.pop_front()
	_guia.pontos_passeio.clear()
	if _rota.is_empty():
		_chegada(); return
	if perto >= 6.0 and not _na_praca():
		if not _pai_chamou:
			_espera_pai += dt
			if _espera_pai >= 6.0 and not tela.caixa.visible:
				_guia._timer_aceno = _guia.duracao_aceno
				_pai_chamou = true
		return
	if _pai_chamou and _espera_pai > 0.0:
		_guia._timer_aceno = 0.0
	_espera_pai = 0.0
	var alvo := _rota[0]
	if _filho_no_caminho(alvo - p):
		if _rota.size() == 1:
			# Já junto dos avós, pode falar daqui sem empurrar o menino.
			_rota.clear()
			_chegada(); return
		# Antes da praça, contorna pelo lado mais próximo e retoma a rota.
		var lado := (alvo - p).normalized().orthogonal()
		var filho := Vector2(vila.menino.position.x, vila.menino.position.z)
		if lado.dot(filho - p) > 0.0: lado = -lado
		alvo = p + lado
	_guia.pontos_passeio.append(Vector3(alvo.x, vila.altura(alvo.x, alvo.y), alvo.y))


func _abraco() -> void:
	SomDaCena.tocar("abraco",vila.menino.global_position)
	var filho: Jogador = vila.menino
	var centro := Vector3(PRACA.x, vila.altura(PRACA.x, PRACA.y), PRACA.y)
	var poses := []
	for ator: CharacterBody3D in [filho, _guia]:
		var adulto := ator == _guia
		ator.set_physics_process(false)
		ator.velocity = Vector3.ZERO
		ator.velocidade_plana = 0.
		ator.position = centro + Vector3(.18 if adulto else -.18, 0, 0)
		ator.angulo_frente = PI*.5 if adulto else -PI*.5
		ator.corpo.rotation.y = ator.angulo_frente
		ator.reset_physics_interpolation()
		var pose := preload("res://story/hug.gd").new()
		pose.adulto = adulto
		ator.corpo.esqueleto.add_child(pose)
		poses.append(pose)
	var lente := Camera3D.new()
	add_child(lente)
	lente.fov = 43
	lente.global_position = filho.global_position + Vector3(-.62, 1.24, 2.12)
	lente.look_at(filho.global_position + Vector3(.18, .72, 0))
	lente.make_current()
	await _dito("Papai", "Pronto, filho. Obedece à vovó!")
	vila.camera.camera.make_current()
	lente.queue_free()
	for pose in poses: pose.queue_free()
	_guia.position.x += .54
	_guia.reset_physics_interpolation()
	for ator in [filho, _guia]: ator.set_physics_process(true)


func _chegada() -> void:
	Trilha.tocar("04-Rua-das-Redes_loop")
	while vila.menino.position.distance_to(_guia.position) > 4.5 and not _na_praca(): await get_tree().physics_frame
	tela.objetivo("")
	await _abraco()
	vila.camera.interlocutor = _guia
	await _dito("Vovó", "Feliz aniversário, meu netinho!"); await _dito("Vovó", "Vovó fez uma comida que você gosta!"); await _dito("Vovô", "Mas falta o peixe. Vamos pescar?")
	vila.camera.interlocutor = null
	# o papai segue para a forja
	_guia.pontos_passeio.assign([vila.ponto("tavern",4,3),vila.ponto("smith",8,2.2),vila.ponto("smith",10.6,1.6),vila.ponto("smith",10.55,-1)]); _guia.pausa_min = 1.5; _guia.pausa_max = 4.0; _guia.velocidade_andar = 1.25; _guia = null
	_espera(&"AvoPescador", [vila.plano("tavern",-4,2),Vector2(98,41),vila.plano("dock",-10,4),vila.plano("dock",-10,9),vila.plano("dock",-10.3,13),vila.plano("dock",-9.8,16.3)], false)
	if _pesca_pronta:
		pesca = _pesca_pronta
		pesca.process_mode = Node.PROCESS_MODE_INHERIT
		pesca.painel.show()
	else:
		pesca = Pesca.new(); pesca.name = "Pesca"; porto.add_child(pesca)
	pesca.objetivo(1); pesca.efeito.connect(_pescando); pesca.terminou.connect(_pescou); pesca.pescou.connect(func(id: StringName, _cm: float) -> void: _peixe = id)
	tela.objetivo("Encontre o vovô no píer para pescar"); chegou_taverna.emit()
	SomDaCena.lugar("porto")


func _pescando(fase: StringName) -> void:
	if fase == &"lanca": Trilha.tocar("05-A-Boia-do-Avo_loop")
	if Trilha.faixa == "05-A-Boia-do-Avo_loop": Trilha.baixo = fase == &"morde"
	if fase == &"chegada": tela.objetivo("")


func _pescou(quantos: int) -> void:
	if Trilha.faixa == "05-A-Boia-do-Avo_loop": Trilha.tocar("04-Rua-das-Redes_loop" if volta == null else "")
	if volta != null: volta.objetivo(); return
	if quantos < 1 and festa == null: tela.objetivo("Pesque com o vovô no píer"); return
	if festa != null:
		if not festa.pronto: festa.peixe_da_vez = _peixe
		if festa.porto != null: tela.objetivo("Saia da taverna: a mamãe vem chegando" if festa.apagou else "Leve o peixe para a vovó, na taverna")
		return
	if _festa_pronta:
		festa = _festa_pronta
		festa.process_mode = Node.PROCESS_MODE_INHERIT
	else:
		festa = Festa.new(); festa.name = "Festa"; porto.add_child(festa)
	festa.peixe_da_vez = _peixe; festa.efeito.connect(_na_taverna); festa.festa_acabou.connect(_depois_da_festa)
	await _dito("Vovô", "Que peixão! A vovó vai adorar.")
	festa.porto = porto; tela.objetivo("Leve o peixe para a vovó, na taverna"); tem_peixe.emit()


## A porta da taverna abre-se para dentro e para fora; la dentro a pesca descansa
func _na_taverna(nome: StringName) -> void:
	if nome == &"porta":
		var fora: bool = festa.modo == "fora"
		pesca.process_mode = Node.PROCESS_MODE_INHERIT if fora else Node.PROCESS_MODE_DISABLED; pesca.painel.visible = fora
		if volta == null:
			if fora: Trilha.tocar("08-Na-Volta-pra-Casa" if festa.apagou else "04-Rua-das-Redes_loop")
			else: Trilha.tocar()
		if not festa.apagou: tela.objetivo("Leve o peixe para a vovó, na taverna" if fora else "Cozinhe com a vovó no fogão")
		elif fora and volta == null:
			volta = preload("res://story/return_home.gd").new(); volta.name = "Volta"; volta.historia = self; add_child(volta); volta.hora_de_dormir.connect(_anoitece)
		elif volta != null: volta.objetivo() if fora else tela.objetivo("")
	elif nome == &"panela" or nome == &"parabens": tela.objetivo("")


## A noite so comeca quando todas as pecas dela estao no jogo
func _transicao() -> Carregando:
	if not fecho.is_valid() or get_parent().carta.aberta: return null
	var carta: Carregando = get_parent().carta
	await carta.mostra()
	await get_tree().process_frame
	return carta

func _anoitece() -> void:
	var carta := await _transicao()
	noite = preload("res://story/night.gd").new(); noite.name = "Noite"; noite.historia = self; noite.livro = livro_pronto; add_child(noite)
	mar = preload("res://story/sea.gd").new(); mar.name = "Travessia"; mar.historia = self; add_child(mar)
	if fecho.is_valid() and mar.completa(): mar.rumo.montar_lanterna(vila.get_node("BarcoAvo/Casco"))
	if carta:
		carta.anda(.3)
		if noite.completa(): noite.preparar_interiores()
		carta.anda(1.)
		await carta.some()
	if noite.completa() and mar.completa(): noite.partiu.connect(_zarpa); mar.chegou.connect(fecho if fecho.is_valid() else _avista, CONNECT_ONE_SHOT); noite.anoitecer()
	else: noite.queue_free(); noite = null; mar.queue_free(); mar = null


func _zarpa() -> void:
	var carta := await _transicao()
	noite.dupla.process_mode = Node.PROCESS_MODE_DISABLED
	noite.convite.hide()
	mar.comecar()
	if carta:
		mar.barco.set_physics_process(false)
		carta.anda(1.)
		await carta.some()
		mar.barco.set_physics_process(true)
	tela.escurece(0.0, 1.4)


## Do barco para a ilha; quando adormecem, fecha o capitulo com calma
func _avista() -> void:
	mar.devolve_direcional()
	await get_tree().create_timer(4.5, false).timeout
	ilha = preload("res://story/lighthouse.gd").new(); ilha.name = "IlhaDoFarol"; ilha.historia = self; ilha.mar = mar; add_child(ilha)
	ilha.dormiram.connect(_amanhece); ilha.comecar()


## A ilha descansa e o barco acorda em mar aberto
func _amanhece() -> void:
	ilha.dupla.process_mode = Node.PROCESS_MODE_DISABLED; ilha.convite.hide(); ilha.set_physics_process(false); if ilha._braco: ilha._braco.peso = 0.0
	manha = preload("res://story/morning.gd").new(); manha.name = "Manha"; manha.historia = self; manha.mar = mar; add_child(manha)
	_antecipar_cidade()
	manha.comeram.connect(_mergulha); manha.comecar()


## Depois de comer, o medalhao brilha: a primeira transformacao
func _mergulha() -> void:
	_antecipar_cidade()
	Trilha.tocar()
	peixe = preload("res://story/transform.gd").new(); peixe.name = "Transforma"; peixe.historia = self; peixe.mar = mar; peixe.manha = manha; add_child(peixe)
	peixe.voltou.connect(_segue_viagem); peixe.comecar()


func _antecipar_cidade() -> void:
	if not _costa_pronta.is_empty() or not _carga_cidade.is_empty() or not Chegada.completa(): return
	_carga_cidade = Chegada.arquivos_costa()
	_ler_costa()


# Limitar a fila evita enviar todas as texturas e malhas à GPU de uma vez.
func _ler_costa() -> void:
	while not _carga_cidade.is_empty() or not _em_leitura.is_empty():
		for arquivo in _em_leitura.duplicate():
			if ResourceLoader.load_threaded_get_status(arquivo) == ResourceLoader.THREAD_LOAD_IN_PROGRESS: continue
			_costa_pronta.append(ResourceLoader.load_threaded_get(arquivo))
			_em_leitura.erase(arquivo)
		if _em_leitura.size() < 3 and not _carga_cidade.is_empty():
			var proximo: String = _carga_cidade.pop_front()
			if ResourceLoader.load_threaded_request(proximo) == OK:
				_em_leitura.append(proximo)
		await get_tree().process_frame


func _exit_tree() -> void:
	for arquivo in _em_leitura: ResourceLoader.load_threaded_get(arquivo)


## De volta ao rumo: a agulha leva a uma cidade portuaria
func _segue_viagem() -> void:
	_antecipar_cidade()
	await tela.escurece(1.0, 1.6).finished
	if not Chegada.completa(): _continua(); return
	while not _carga_cidade.is_empty() or not _em_leitura.is_empty(): await get_tree().process_frame
	var recursos := _costa_pronta
	_costa_pronta = []
	if peixe: peixe.set_physics_process(false); peixe.set_process(false); peixe.convite.hide(); peixe._claro.hide()
	porto_novo = Chegada.new(); porto_novo.name = "Chegada"; porto_novo.historia = self; porto_novo.mar = mar; porto_novo.manha = manha; add_child(porto_novo)
	porto_novo.achou_ferraria.connect(_na_ferraria); porto_novo.comecar(recursos)


func _na_ferraria() -> void:
	if not Ferraria.completa(): await tela.escurece(1.0, 1.6).finished; _continua(); return
	ferraria = Ferraria.new(); ferraria.name = "Ferraria"; ferraria.historia = self; ferraria.mar = mar; ferraria.chegada = porto_novo; add_child(ferraria)
	ferraria.olhou_o_mar.connect(_prepara); ferraria.comecar()


func _prepara() -> void:
	await tela.escurece(1.0, 1.2).finished
	if not Preparativos.completa(): _continua(); return
	preparativos = Preparativos.new(); preparativos.name = "Preparativos"; preparativos.historia = self; preparativos.mar = mar; preparativos.chegada = porto_novo; add_child(preparativos)
	ferraria.convite.hide(); preparativos.zarpou.connect(_mar_alto); preparativos.comecar()


func _mar_alto() -> void:
	await tela.escurece(1.0, 1.6).finished
	if not Baleia.completa(): _continua(); return
	baleia = Baleia.new(); baleia.name = "Baleia"; baleia.historia = self; baleia.mar = mar; add_child(baleia)
	baleia.zarpou.connect(_ao_navio, CONNECT_ONE_SHOT)
	baleia.comeca_de(preparativos)
	if Trilha.retomando and not fecho.is_valid() and not get_tree().has_meta("campanha"):
		var menu := get_tree().current_scene
		if menu and "viagem" in menu:
			var e: Dictionary = menu.viagem.le()
			if e.has("navio"):
				await menu.pronto
				menu.viagem.ligada = false
				load("res://story/ship.gd").continuar.call_deferred(get_tree(),e,menu.viagem.arquivo)


func _ao_navio() -> void:
	await tela.escurece(1.0, .8).finished
	var menu := get_tree().current_scene
	var perfil := "user://viagem.cfg"
	if menu and "viagem" in menu:
		menu.viagem.ligada = false
		perfil = menu.viagem.arquivo
	tela.objetivo("Navio Fantasma")
	if get_tree().has_meta("carregamento"): await get_tree().get_meta("carregamento").call(get_tree(),"Navio Fantasma")
	await get_tree().process_frame
	var bagagem: Dictionary = get_tree().get_meta("carga_v1",{}).duplicate(true)
	for origem in [preparativos,baleia]:
		if "bagagem" in origem and origem.bagagem is Dictionary: bagagem.merge(origem.bagagem,true)
		if origem.has_meta("emblema_sol"): bagagem.emblema_sol = origem.get_meta("emblema_sol")
	load("res://story/ship.gd").abrir.call_deferred(get_tree(),"avistar",bagagem,perfil)


func _continua() -> void: tela.diz("", "( Continua... )")


func _depois_da_festa() -> void:
	# o papai ja nao esta na vila quando anoitece
	for m: Morador in porto.moradores.duplicate():
		if m.name == &"Pai": porto.moradores.erase(m); festa.palco.origens.erase(m); m.visible = false; m.process_mode = Node.PROCESS_MODE_DISABLED
	tela.objetivo("Saia da taverna: a mamãe vem chegando"); festa_feita.emit()


func _dito(nome: String, texto: String) -> void:
	var pessoa: Morador = porto.get_node({"Papai":"Pai","Vovó":"AvoCozinheira","Vovô":"AvoPescador"}[nome])
	pessoa.corpo.cara.falar(texto,2.8)
	tela.diz(nome, texto); await get_tree().create_timer(2.8, false).timeout; tela.diz("", ""); await get_tree().create_timer(.2, false).timeout
