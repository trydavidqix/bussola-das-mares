extends SceneTree

var n:=0
var falhas:=0
var jogo
var b:Jogador
func _initialize() -> void:
	call_deferred("_rodar")


func confere(ok:bool,descricao:String) -> void:
	n+=1
	if not ok:
		falhas+=1
		print("FALHOU ",descricao)


func quadros(k:int) -> void:
	for i in k: await physics_frame


func local() -> Vector3:
	return jogo.sala.to_local(b.global_position)


func apertar() -> void:
	Input.action_press("agir")
	await quadros(4)
	Input.action_release("agir")
	await quadros(3)


func tecla_voltar() -> void:
	var e:=InputEventKey.new()
	e.keycode=KEY_ESCAPE
	e.pressed=true
	root.push_input(e,true)
	await quadros(3)
	e.pressed=false
	root.push_input(e,true)
	await quadros(3)


func controle() -> void:
	for p in [true,false]:
		var j:=InputEventJoypadButton.new()
		j.button_index=JOY_BUTTON_X
		j.pressed=p
		Input.parse_input_event(j)
		await quadros(4)


func tocar(pos:Vector2) -> void:
	for p in [true,false]:
		var e:=InputEventScreenTouch.new()
		e.index=0
		e.position=pos
		e.pressed=p
		root.push_input(e,true)
		await quadros(3)
