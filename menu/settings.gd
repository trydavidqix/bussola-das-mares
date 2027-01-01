class_name Configuracoes
extends Control
## Configuracoes por cima da vila, que fica desfocada atras. Tudo se faz com teclado, rato ou controle.
signal fechou
const TEM_SOM := true  ## Efeitos disponiveis. Falas ainda em texto.
const LETRA := preload("res://menu/font/garamond.ttf")
const LETRA_FORTE := preload("res://menu/font/garamond-bold.ttf")
const OURO := Color("ffd888")
const CREME := Color("fff6e0")
const LINHAS := [[&"musica", "Música"], [&"vozes", "Vozes"], [&"efeitos", "Efeitos"], [&"imagem", "Imagem", ["Leve", "Média", "Alta"]], [&"tela", "Tela", ["Janela", "Cheia"]], [&"camera", "Velocidade da câmera"], [&"invertida", "Câmera invertida", ["Não", "Sim"]], [&"calmo", "Modo calmo", ["Não", "Sim"]]]
var ajustes: Ajustes
var aberta := false
var linhas := {}
var comandos := Opcao.new("Controles", 40)
var voltar := Opcao.new("Voltar", 40)
var _nevoa := ColorRect.new()
var _coluna := VBoxContainer.new()
var _titulo := Titulo.new()
var _lista := VBoxContainer.new()
var _quadro := Comandos.new()
var _anima: Tween


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_STOP; hide()
	_nevoa.set_anchors_preset(Control.PRESET_FULL_RECT); _nevoa.mouse_filter = Control.MOUSE_FILTER_IGNORE; _nevoa.material = ShaderMaterial.new(); _nevoa.material.shader = preload("res://menu/mist.gdshader"); add_child(_nevoa)
	var meio := CenterContainer.new(); meio.set_anchors_preset(Control.PRESET_FULL_RECT); meio.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(meio)
	_coluna.add_theme_constant_override(&"separation", 16); meio.add_child(_coluna); _coluna.add_child(_titulo); _coluna.add_child(_lista); _coluna.add_child(_quadro); _quadro.hide(); _lista.add_theme_constant_override(&"separation", 4)
	for q: Array in LINHAS:
		if q[0] == &"vozes" or (q[0] == &"efeitos" and not TEM_SOM) or (q[0] == &"tela" and OS.has_feature("mobile")) or (q[0] == &"invertida" and not Ajustes.sabe_inverter()): continue
		var l := Linha.new(); l.nome = q[1]; l.opcoes = q[2] if q.size() > 2 else []; l.de = Ajustes.LIMITES[q[0]][0]; l.ate = Ajustes.LIMITES[q[0]][1]; l.valor = ajustes.valores[q[0]]
		l.mudou.connect(func(v: int) -> void: ajustes.poe(q[0], v)); _lista.add_child(l); linhas[q[0]] = l
	var pe := HBoxContainer.new(); pe.alignment = BoxContainer.ALIGNMENT_CENTER; pe.add_theme_constant_override(&"separation", 90); _coluna.add_child(pe); pe.add_child(comandos); pe.add_child(voltar)
	comandos.focus_neighbor_right = comandos.get_path_to(voltar)
	voltar.focus_neighbor_left = voltar.get_path_to(comandos)
	comandos.pressed.connect(_pagina.bind(true)); voltar.pressed.connect(_volta)


func abre() -> void:
	_coluna.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
	_coluna.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED
	aberta = true; show(); _pagina(false)
	for nome: StringName in linhas: linhas[nome].valor = ajustes.valores[nome]; linhas[nome].queue_redraw()
	(_lista.get_child(0) as Control).grab_focus(); _passa(1.0)


func _volta() -> void:
	SomDaCena.tocar("voltar")
	if _quadro.visible: _pagina(false); comandos.grab_focus(); return
	if not aberta: return
	aberta = false
	var foco := get_viewport().gui_get_focus_owner()
	if foco and _coluna.is_ancestor_of(foco): foco.release_focus()
	_coluna.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	_coluna.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	ajustes.guarda(); await _passa(0.0); hide(); fechou.emit()


func _passa(para: float) -> void:
	if _anima: _anima.kill()
	_anima = create_tween().set_parallel().set_trans(Tween.TRANS_SINE); var de: float = _nevoa.material.get_shader_parameter(&"forca") if _nevoa.material.get_shader_parameter(&"forca") != null else 0.0
	_anima.tween_method(func(v: float) -> void: _nevoa.material.set_shader_parameter(&"forca", v), de, para, .32); _anima.tween_property(_coluna, "modulate:a", para, .26).from(1.0 - para); await _anima.finished


func _pagina(ver_comandos: bool) -> void:
	_quadro.visible = ver_comandos; _lista.visible = not ver_comandos; comandos.visible = not ver_comandos; _titulo.texto = "Controles" if ver_comandos else "Configurações"; _titulo.queue_redraw()
	if ver_comandos: _quadro.queue_redraw(); voltar.grab_focus()


func _input(e: InputEvent) -> void:
	if aberta and _quadro.visible and (e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > .4)):
		_quadro.queue_redraw()
	if aberta and e.is_action_pressed(&"ui_cancel"): get_viewport().set_input_as_handled(); _volta()


## Bussola pequena, nome da pagina e um traco fino
class Titulo extends Control:
	const DISCO := preload("res://menu/art/bussola.png")
	const AGULHA := preload("res://menu/art/agulha.png")
	var texto := ""
	func _init() -> void: custom_minimum_size = Vector2(900, 214); mouse_filter = Control.MOUSE_FILTER_IGNORE; texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	func _process(_dt: float) -> void: if is_visible_in_tree(): queue_redraw()
	func _draw() -> void:
		var t := Time.get_ticks_msec() / 1000.0; var c := Vector2(size.x * .5, 58)
		draw_texture_rect(DISCO, Rect2(c - Vector2.ONE * 62, Vector2.ONE * 124), false); draw_set_transform(c, sin(t * .9) * .5 + sin(t * 2.1) * .12, Vector2.ONE * 124.0 / 640.0); draw_texture(AGULHA, -AGULHA.get_size() * .5); draw_set_transform(Vector2.ZERO)
		var l := LETRA_FORTE.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 62).x; draw_string(LETRA_FORTE, Vector2((size.x - l) * .5, 176), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 62, CREME); Opcao.enfeite(self, Vector2(size.x * .5, 203), 300, .85)


## Uma linha: nome a esquerda; a direita uma barra com losango, ou setas com a escolha
class Linha extends Control:
	signal mudou(v: int)
	var nome := ""
	var valor := 0
	var de := 0
	var ate := 10
	var opcoes: Array = []
	var _arrasta := false

	func _init() -> void:
		focus_mode = Control.FOCUS_ALL; custom_minimum_size = Vector2(900, 62); mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		mouse_entered.connect(grab_focus); focus_entered.connect(queue_redraw); focus_exited.connect(func() -> void: _arrasta = false; queue_redraw())

	func _barra() -> Rect2: return Rect2(size.x - 396, 0, 372, size.y)

	func _draw() -> void:
		var viva := has_focus(); var cor := OURO if viva else CREME; var y := size.y * .5; var b := _barra()
		if viva: draw_style_box(_faixa(), Rect2(Vector2.ZERO, size))
		draw_string(LETRA_FORTE if viva else LETRA, Vector2(26, y + 12), nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 37, cor)
		if opcoes.is_empty():
			var x := lerpf(b.position.x, b.end.x, float(valor - de) / (ate - de)); draw_line(Vector2(b.position.x, y), Vector2(b.end.x, y), Color(CREME, .32), 3.0, true); draw_line(Vector2(b.position.x, y), Vector2(x, y), cor, 5.0, true)
			for q: Array in [[17.0 if viva else 14.0, Color(.05, .1, .17)], [12.5 if viva else 10.0, cor]]: draw_colored_polygon(PackedVector2Array([Vector2(x, y - q[0]), Vector2(x + q[0], y), Vector2(x, y + q[0]), Vector2(x - q[0], y)]), q[1])
		else:
			var t: String = opcoes[valor]; var l := LETRA_FORTE.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 37).x; draw_string(LETRA_FORTE, Vector2(b.get_center().x - l * .5, y + 12), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 37, cor)
			for lado: float in [-1.0, 1.0]:
				var ha := valor > de if lado < 0 else valor < ate; var p := Vector2(b.get_center().x + lado * 150, y); draw_polyline(PackedVector2Array([p + Vector2(-lado * 7, -11), p + Vector2(lado * 5, 0), p + Vector2(-lado * 7, 11)]), Color(cor, 1.0 if ha else .22), 4.0, true)

	static func _faixa() -> StyleBoxFlat:
		var s := StyleBoxFlat.new(); s.bg_color = Color(1, .84, .5, .10); s.set_corner_radius_all(10); s.border_color = Color(OURO, .38); s.border_width_bottom = 1; s.border_width_top = 1; return s

	func poe(v: int) -> void:
		v = clampi(v, de, ate)
		if v != valor: valor = v; queue_redraw(); mudou.emit(v)

	func _foi(e: InputEvent, acao: StringName) -> bool: return e.is_action_pressed(acao, true) and (not e is InputEventJoypadMotion or Input.is_action_just_pressed(acao))

	func _gui_input(e: InputEvent) -> void:
		var b := _barra()
		if _foi(e, &"ui_left"): poe(valor - 1); accept_event()
		elif _foi(e, &"ui_right"): poe(valor + 1); accept_event()
		elif e.is_action_pressed(&"ui_accept") and not opcoes.is_empty(): poe(valor + 1 if valor < ate else de); accept_event()
		elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			_arrasta = e.pressed and opcoes.is_empty() and e.position.x > b.position.x - 24
			if _arrasta: _do_rato(e.position.x)
			elif e.pressed and not opcoes.is_empty() and e.position.x > b.position.x: poe(valor + (1 if e.position.x > b.get_center().x else -1))
			accept_event()
		elif e is InputEventMouseMotion and _arrasta: _do_rato(e.position.x); accept_event()

	func _do_rato(x: float) -> void: var b := _barra(); poe(roundi(lerpf(de, ate, clampf((x - b.position.x) / b.size.x, 0.0, 1.0))))


## Lista dos comandos, lida das acoes que o jogo tem mesmo, para teclado e para o controle ligado
class Comandos extends Control:
	const ACOES := [["Andar", &"mover_frente"], ["Olhar", &"camera_cima"], ["Correr", &"correr"], ["Pular e planar", &"saltar"], ["Agachar", &"agachar"], ["Rolar", &"rolar"], ["Agir e conversar", &"agir"], ["Troque para o Caju", &"trocar"], ["Chamar o Caju", &"assobiar"], ["Abrir o mapa", &"mapa"], ["Abrir o caderno de pesca", &""], ["Pular cena", &""]]
	const FIXAS := {"Andar": [["W", "A", "S", "D"], ["L"]], "Olhar": [["Botão direito + mouse"], ["R"]], "Abrir o caderno de pesca": [["C"], ["Y"]], "Pular cena": [["Esc"], ["Menu"]]}
	const BOTOES := {JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y", JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB", JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3", JOY_BUTTON_START: "Menu"}
	const DA_SONY := {"LB": "L1", "RB": "R1", "LT": "L2", "RT": "R2", "Menu": "Options"}
	const ALTO := 50.0

	func _init() -> void: custom_minimum_size = Vector2(900, 60 + ACOES.size() * ALTO); mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _ready() -> void: Entradas.garantir_acoes(); Dupla.garantir_acoes(); preload("res://sailing/heading.gd").garantir_acoes(); Input.joy_connection_changed.connect(func(_a: int, _b: bool) -> void: queue_redraw())

	## [teclas, botoes] de uma acao; vazio se este jogo nao a tem
	static func de(linha: Array) -> Array:
		if FIXAS.has(linha[0]): return FIXAS[linha[0]]
		if not InputMap.has_action(linha[1]): return []
		var teclas: Array = []; var botoes: Array = []
		for e: InputEvent in InputMap.action_get_events(linha[1]):
			if e is InputEventKey: teclas.append({KEY_SPACE: "Espaço"}.get(e.physical_keycode, OS.get_keycode_string(e.physical_keycode)))
			elif e is InputEventJoypadButton and BOTOES.has(e.button_index): botoes.append(BOTOES[e.button_index])
			elif e is InputEventJoypadMotion and e.axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]: botoes.append("LT" if e.axis == JOY_AXIS_TRIGGER_LEFT else "RT")
		return [teclas.slice(0, 2), botoes.slice(0, 2)]

	func _draw() -> void:
		var y := 22.0; var sony := Entradas.rotulo("X") != "X"
		for q: Array in [["Teclado e mouse", 560.0], ["Controle", 790.0]]: var l := LETRA.get_string_size(q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x; draw_string(LETRA, Vector2(q[1] - l * .5, y), q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 27, Color(OURO, .9))
		y = 62.0
		for linha: Array in ACOES:
			var k := de(linha)
			if k.is_empty(): continue
			draw_string(LETRA, Vector2(26, y + 11), linha[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 33, CREME); draw_line(Vector2(20, y + ALTO * .5), Vector2(size.x - 20, y + ALTO * .5), Color(CREME, .10), 1.0)
			_grupo(k[0], Vector2(560, y), false, sony); _grupo(k[1], Vector2(790, y), true, sony); y += ALTO

	func _grupo(nomes: Array, meio: Vector2, controle: bool, sony: bool) -> void:
		var larg: Array[float] = []; var tudo := 0.0
		for n: String in nomes:
			var texto: String = DA_SONY.get(n, n) if controle and sony else n
			var l := 40.0 if texto.length() == 1 else LETRA_FORTE.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 26.0
			larg.append(l); tudo += l + 9.0
		var x := meio.x - (tudo - 9.0) * .5
		for i in nomes.size(): _tecla(DA_SONY.get(nomes[i], nomes[i]) if controle and sony else nomes[i], Rect2(x, meio.y - 20, larg[i], 40), controle, sony); x += larg[i] + 9.0

	func _tecla(n: String, r: Rect2, controle: bool, sony: bool) -> void:
		var redonda := controle and n.length() == 1; var s := StyleBoxFlat.new(); s.bg_color = Color(.05, .1, .18, .88); s.border_color = Color(CREME, .75); s.set_border_width_all(2); s.set_corner_radius_all(20 if redonda else 8); s.anti_aliasing = true
		if not controle: s.border_width_bottom = 4
		draw_style_box(s, r); var c := r.get_center()
		if redonda and sony and n in ["A", "B", "X", "Y"]:
			match n:
				"A": draw_line(c - Vector2(8, 8), c + Vector2(8, 8), Color("8fb6ff"), 3.2, true); draw_line(c + Vector2(-8, 8), c + Vector2(8, -8), Color("8fb6ff"), 3.2, true)
				"B": draw_arc(c, 9.5, 0, TAU, 28, Color("ff8f86"), 3.2, true)
				"X": draw_rect(Rect2(c - Vector2.ONE * 8, Vector2.ONE * 16), Color("f0a5d6"), false, 3.0, true)
				"Y": draw_polyline(PackedVector2Array([c + Vector2(0, -10), c + Vector2(10, 7), c + Vector2(-10, 7), c + Vector2(0, -10), c + Vector2(4, -3)]), Color("83dcb4"), 3.0, true)
			return
		var cor: Color = {"A": Color("9be07a"), "B": Color("ff8f86"), "X": Color("8fb6ff"), "Y": Color("ffd96a")}.get(n, CREME) if redonda else CREME
		var l := LETRA_FORTE.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x; draw_string(LETRA_FORTE, Vector2(c.x - l * .5, c.y + 8), n, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, cor)
