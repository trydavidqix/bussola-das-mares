@abstract
extends SceneTree

var args = OS.get_cmdline_user_args()

const BOTOES = {KEY_W:JOY_BUTTON_DPAD_UP,KEY_A:JOY_BUTTON_DPAD_LEFT,KEY_S:JOY_BUTTON_DPAD_DOWN,KEY_D:JOY_BUTTON_DPAD_RIGHT,KEY_E:JOY_BUTTON_X,KEY_SHIFT:JOY_BUTTON_B,KEY_Q:JOY_BUTTON_LEFT_SHOULDER,KEY_L:JOY_BUTTON_Y,KEY_RIGHT:JOY_BUTTON_RIGHT_SHOULDER,KEY_ESCAPE:JOY_BUTTON_B,KEY_T:JOY_BUTTON_RIGHT_SHOULDER}
var pad = "pad" in args

func evento(k,pressionada):
	var e
	if pad:
		e = InputEventJoypadButton.new()
		e.button_index = BOTOES[k]
	else:
		e = InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
	e.pressed = pressionada
	Input.parse_input_event(e)


@abstract func iniciar()


func _initialize():
	iniciar.call_deferred()
