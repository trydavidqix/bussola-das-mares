class_name Opcao
extends Button
## Palavra que se escolhe: a da vez fica dourada, com um traco e um losango por baixo.
const LETRA := preload("res://menu/font/garamond-bold.ttf")
const OURO := Color("ffd888")
const CREME := Color("fff6e0")
const NOITE := Color(.035, .07, .13)
var _brilho := 0.0


func _init(texto := "", tam := 46) -> void:
	text = texto; focus_mode = Control.FOCUS_ALL; add_theme_font_override(&"font", LETRA); add_theme_font_size_override(&"font_size", tam)
	add_theme_color_override(&"font_color", CREME); add_theme_color_override(&"font_outline_color", Color(NOITE, .9)); add_theme_constant_override(&"outline_size", maxi(6, tam / 5))
	for q: StringName in [&"font_focus_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color"]: add_theme_color_override(q, OURO)
	add_theme_color_override(&"font_disabled_color", Color(CREME, .32)); var vazio := StyleBoxEmpty.new(); vazio.content_margin_left = 16; vazio.content_margin_right = 16; vazio.content_margin_bottom = 20
	for q: StringName in [&"normal", &"hover", &"pressed", &"focus", &"disabled", &"hover_pressed"]: add_theme_stylebox_override(q, vazio)
	mouse_entered.connect(func() -> void: if not disabled: grab_focus())
	focus_entered.connect(_acende.bind(1.0)); focus_exited.connect(_acende.bind(0.0))


func _acende(para: float) -> void:
	if is_inside_tree(): create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).tween_method(func(v: float) -> void: _brilho = v; queue_redraw(), _brilho, para, .22)


func _draw() -> void:
	if _brilho < .01: return
	enfeite(self, Vector2(size.x * .5, size.y - 11), minf(size.x * .42, 120.0) * _brilho, _brilho)


## Traco fino com um losango ao meio
static func enfeite(c: CanvasItem, meio: Vector2, larg: float, alfa: float) -> void:
	var ouro := Color(OURO, alfa); var sombra := Color(NOITE, alfa * .75)
	for q: Array in [[Vector2(0, 2), sombra, 5.0], [Vector2.ZERO, ouro, 2.4]]:
		for lado: float in [-1.0, 1.0]: c.draw_line(meio + q[0] + Vector2(lado * 15, 0), meio + q[0] + Vector2(lado * maxf(larg, 16), 0), q[1], q[2], true)
	for q: Array in [[9.5, sombra], [6.5, ouro]]: c.draw_colored_polygon(PackedVector2Array([meio + Vector2(0, -q[0]), meio + Vector2(q[0], 0), meio + Vector2(0, q[0]), meio + Vector2(-q[0], 0)]), q[1])
