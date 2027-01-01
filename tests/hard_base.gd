extends SceneTree

const ACOES: Array[StringName] = [&"mover_direita", &"mover_esquerda", &"mover_tras", &"mover_frente"]
var usar_controle: bool = false
func enviar_tecla(codigo: Key, pressionada: bool) -> void:
	var ev: InputEventKey = InputEventKey.new()
	ev.keycode = codigo
	ev.physical_keycode = codigo
	ev.pressed = pressionada
	Input.parse_input_event(ev)


func enviar_joy_btn(botao: JoyButton, pressionado: bool) -> void:
	var ev: InputEventJoypadButton = InputEventJoypadButton.new()
	ev.device = 0
	ev.button_index = botao
	ev.pressed = pressionado
	Input.parse_input_event(ev)


func enviar_joy_eixo(eixo: JoyAxis, valor: float) -> void:
	var ev: InputEventJoypadMotion = InputEventJoypadMotion.new()
	ev.device = 0
	ev.axis = eixo
	ev.axis_value = clampf(valor, -1.0, 1.0)
	Input.parse_input_event(ev)


func larga_mov() -> void:
	if usar_controle:
		enviar_joy_eixo(JOY_AXIS_LEFT_X, 0.0)
		enviar_joy_eixo(JOY_AXIS_LEFT_Y, 0.0)
	else:
		for a: StringName in ACOES:
			Input.action_release(a)


func segurar_agir(ativo: bool) -> void:
	if usar_controle:
		enviar_joy_btn(JOY_BUTTON_X, ativo)
	else:
		if ativo:
			Input.action_press(&"agir")
		else:
			Input.action_release(&"agir")


func segurar_correr(ativo: bool) -> void:
	if usar_controle:
		enviar_joy_btn(JOY_BUTTON_B, ativo)
	else:
		if ativo:
			Input.action_press(&"correr")
		else:
			Input.action_release(&"correr")


func segurar_saltar(ativo: bool) -> void:
	if usar_controle:
		enviar_joy_btn(JOY_BUTTON_A, ativo)
	else:
		if ativo:
			Input.action_press(&"saltar")
		else:
			Input.action_release(&"saltar")


func quadros(n: int) -> void:
	for q: int in n:
		await physics_frame


func aperta() -> void:
	segurar_agir(true)
	await quadros(4)
	segurar_agir(false)
	await quadros(4)


func _initialize() -> void:
	call_deferred("_rodar")
