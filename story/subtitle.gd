class_name Legenda
extends CanvasLayer
const Trilha = preload("res://music/music.gd")
## Falas em baixo, objetivo em cima, palpebras e escurecer. Uma frase de cada vez.
const CORES := {"Mamãe": "ff9db0", "Papai": "ffc36b", "Vovó": "e3b8ff", "Vovô": "9fd8ff", "Mico": "ffa53d", "Você": "ffffff", "Capitão": "b9c7d9"}
## Nome que aparece na tela; no codigo a chave continua "Mico"
const NOMES := {"Mico": "Caju"}
var caixa := PanelContainer.new()
var quem := Label.new()
var fala := Label.new()
var alvo := Label.new()
var pular := Label.new()
var preto := ColorRect.new()
var olhos := ColorRect.new()
var abertura := 1.0: set = _abrir


# O último dispositivo acompanha as dicas entre a abertura e os capítulos.
static var controle := false

static func dispositivo(e: InputEvent, limite := .35) -> bool:
	if e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > limite):
		controle = true
	elif e is InputEventKey:
		controle = false
	return controle

func _texto(l: Label, tam: int, cor: Color) -> void:
	l.add_theme_font_size_override(&"font_size", tam); l.add_theme_color_override(&"font_color", cor); l.add_theme_color_override(&"font_outline_color", Color(0.07, 0.1, 0.18)); l.add_theme_constant_override(&"outline_size", tam / 4)


# Engrossa a letra e escurece em volta: lê-se também sobre areia, pedra e céu claro.
func _reforcar(l: Label, contorno: int) -> void:
	var grossa := FontVariation.new(); grossa.base_font = l.get_theme_font(&"font"); grossa.variation_embolden = 0.6
	l.add_theme_font_override(&"font", grossa); l.add_theme_constant_override(&"outline_size", contorno)
	l.add_theme_color_override(&"font_shadow_color", Color(0.04, 0.06, 0.12, 0.55)); l.add_theme_constant_override(&"shadow_outline_size", contorno * 2)
	l.add_theme_constant_override(&"shadow_offset_x", 0); l.add_theme_constant_override(&"shadow_offset_y", 2)


func _ready() -> void:
	layer = 20
	olhos.material = ShaderMaterial.new(); (olhos.material as ShaderMaterial).shader = preload("res://story/eyelids.gdshader"); preto.color = Color(0.02, 0.02, 0.05, 0.0)
	for r: ColorRect in [olhos, preto]: r.set_anchors_preset(Control.PRESET_FULL_RECT); r.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(r)
	var e := StyleBoxFlat.new(); e.bg_color = Color(0.07, 0.12, 0.2, 0.78); e.set_corner_radius_all(18); e.set_content_margin_all(18); e.content_margin_left = 34; e.content_margin_right = 34
	caixa.add_theme_stylebox_override(&"panel", e); caixa.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM); caixa.offset_top = -190; caixa.offset_bottom = -60; caixa.grow_horizontal = Control.GROW_DIRECTION_BOTH; caixa.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var v := VBoxContainer.new(); v.add_child(quem); v.add_child(fala); caixa.add_child(v); add_child(caixa); caixa.hide()
	_texto(quem, 26, Color.WHITE); _texto(fala, 38, Color("fff6e0")); _texto(alvo, 32, Color("ffe9a8")); _texto(pular, 20, Color(1, 1, 1, 0.75)); fala.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_reforcar(alvo, 12)
	alvo.position = Vector2(90, 36)
	alvo.draw.connect(_seta)
	add_child(alvo)
	pular.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT); pular.offset_left = -360; pular.offset_top = -44; add_child(pular); _abrir(1.0)


class PausaRelogio extends Configuracoes:
	func _input(e):
		if aberta and e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_START:
			get_viewport().set_input_as_handled()
			_volta()
		else:
			super(e)

func pausar_relogio(e: InputEvent) -> void:
	if not e.is_pressed() or e.is_echo() or get_tree().paused: return
	if not ((e is InputEventKey and e.keycode==KEY_ESCAPE) or (e is InputEventJoypadButton and e.button_index==JOY_BUTTON_START)): return
	get_viewport().set_input_as_handled()
	var camada = CanvasLayer.new()
	camada.layer = 105
	camada.process_mode = PROCESS_MODE_ALWAYS
	var opcoes = PausaRelogio.new()
	opcoes.ajustes = Ajustes.new()
	add_child(camada)
	camada.add_child(opcoes.ajustes)
	camada.add_child(opcoes)
	var mouse = Input.mouse_mode
	opcoes.fechou.connect(func():
		Input.mouse_mode = mouse
		get_tree().paused = false
		camada.queue_free())
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	opcoes.abre()

func preparar_metros(l: Label, cor: Color) -> void:
	_texto(l, 25, cor)
	var margem := StyleBoxEmpty.new()
	margem.content_margin_left = 28
	l.add_theme_stylebox_override(&"normal", margem)
	l.draw.connect(_losango.bind(l))


func _losango(l: Label) -> void:
	if l.text.is_empty(): return
	var c := Vector2(10, l.get_line_height() * .5)
	var pontos := PackedVector2Array([c + Vector2.UP * 10, c + Vector2.RIGHT * 10, c + Vector2.DOWN * 10, c + Vector2.LEFT * 10])
	l.draw_colored_polygon(pontos, l.get_theme_color(&"font_color"))
	pontos.append(pontos[0])
	l.draw_polyline(pontos, l.get_theme_color(&"font_outline_color"), 3., true)


func preparar_apontador(apontador: Label) -> void:
	add_child(apontador)
	apontador.add_theme_font_size_override("font_size",30)
	apontador.add_theme_color_override("font_outline_color",Color(.07,.1,.18))
	_reforcar(apontador,10)
	apontador.modulate = Color("ffe6a1")
	# O losango não depende dos glifos instalados no sistema.
	var marca := Polygon2D.new()
	marca.polygon = PackedVector2Array([Vector2(0,-8),Vector2(8,0),Vector2(0,8),Vector2(-8,0)])
	marca.color = Color("241a18")
	marca.position = Vector2(-17,21)
	marca.scale = Vector2.ONE*1.4
	var miolo := Polygon2D.new()
	miolo.polygon = marca.polygon
	miolo.scale = Vector2.ONE*.7
	marca.add_child(miolo)
	apontador.add_child(marca)


func apontar(apontador: Label, p: Vector3, corpo: Node3D) -> void:
	var cam := get_viewport().get_camera_3d()
	var alvo := p+Vector3.UP*1.3
	var tam := get_viewport().get_visible_rect().size
	var pos := cam.unproject_position(alvo)
	var d := pos-tam*.5
	if cam.is_position_behind(alvo): d = -d.normalized()*3000.
	pos = tam*.5+d/maxf(1.,maxf(absf(d.x)/(tam.x*.5-90),absf(d.y)/(tam.y*.5-130)))
	apontador.position = pos-Vector2(10,14)
	apontador.text = "%d m" % ceili(corpo.global_position.distance_to(p))
	apontador.visible = corpo.global_position.distance_to(p)>3.


func diz(nome: String, texto: String) -> void:
	Trilha.fala = not texto.is_empty() and not texto.begins_with("(")
	quem.text = NOMES.get(nome, nome); quem.visible = nome != ""; quem.add_theme_color_override(&"font_color", Color(CORES.get(nome, "ffffff"))); fala.text = texto; caixa.visible = texto != ""


func objetivo(texto: String) -> void:
	alvo.text = texto


# A fonte disponível nem sempre tem o glifo de seta. Desenhar no próprio
# rótulo faz o ícone acompanhar a escala, a visibilidade e a cor do objetivo.
func _seta() -> void:
	if alvo.text.is_empty():
		return
	var centro := Vector2(-42, alvo.size.y * .5)
	var ponta := PackedVector2Array([centro + Vector2(0, -10), centro + Vector2(24, 0),
			centro + Vector2(0, 10), centro + Vector2(5, 0)])
	var borda := ponta.duplicate()
	borda.append(ponta[0])
	alvo.draw_polyline(borda, alvo.get_theme_color(&"font_outline_color"), 5.0, true)
	alvo.draw_colored_polygon(ponta, alvo.get_theme_color(&"font_color"))


func _abrir(v: float) -> void:
	abertura = v; olhos.visible = v < 0.999
	if olhos.material: (olhos.material as ShaderMaterial).set_shader_parameter(&"aberto", v)


func escurece(ate: float, tempo: float) -> Tween:
	var t := create_tween(); t.tween_property(preto, "color:a", ate, tempo); return t
