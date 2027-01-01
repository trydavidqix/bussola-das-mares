extends Node
## O plano da cena continua até o primeiro movimento manual.
var mouse := Vector2.ZERO
var livre := false
var yaw := 0.
var pitch := 0.
var raio := 0.
var valores := Ajustes.DE_FABRICA.duplicate()
var transicao := Vector3.ZERO
var ultima_leitura := -1
var sonda := PhysicsShapeQueryParameters3D.new()

func _ready() -> void:
	preload("res://player/input_actions.gd").garantir_acoes()
	var esfera := SphereShape3D.new()
	esfera.radius = .14
	sonda.shape = esfera
	sonda.collision_mask = 1
	for n in get_tree().root.find_children("*","Ajustes",true,false):
		valores = n.valores
		return
	# Nas arenas o menu sai da árvore. Ler apenas as opções salvas.
	var salvos := Ajustes.new()
	salvos.le()
	valores = salvos.valores
	salvos.free()

func zerar() -> void:
	livre = false
	mouse = Vector2.ZERO

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and get_parent().current and e.device != InputEvent.DEVICE_ID_EMULATION:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or e.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			mouse += e.screen_relative

func atualizar(b: CharacterBody3D, dt: float, alcance: float) -> bool:
	var cam := get_parent() as Camera3D
	if not cam.current or dt <= 0. or Input.is_action_just_pressed("camera_centralizar"):
		zerar()
		return false
	var quadro := Engine.get_physics_frames()
	if quadro - ultima_leitura > 5:
		zerar()
	ultima_leitura = quadro
	var pedido := Input.get_vector("camera_esquerda","camera_direita","camera_cima","camera_baixo")
	var giro := (mouse * CameraOrbital.GANHO_MOUSE + pedido * CameraOrbital.GIRO_CONTROLE * dt) * pow(1.2,valores.camera-5)
	mouse = Vector2.ZERO
	var centro := b.global_position + Vector3.UP*1.04
	if not livre:
		if giro.is_zero_approx(): return false
		livre = true
		yaw = cam.global_rotation.y
		pitch = cam.global_rotation.x
		raio = centro.distance_to(cam.global_position)
		transicao = cam.global_position - centro - cam.global_basis.z * raio
	yaw -= giro.x
	pitch = clampf(pitch + (giro.y if valores.invertida else -giro.y),deg_to_rad(-65.),deg_to_rad(40.))
	var direcao := Basis.from_euler(Vector3(pitch,yaw,0)).z
	transicao *= exp(-dt*12.)
	sonda.transform = Transform3D(Basis.IDENTITY,centro)
	var ponto := CameraOrbital.acima_do_piso(b,centro+direcao*alcance,pitch,sonda.collision_mask)
	direcao = (ponto-centro).normalized()
	sonda.motion = ponto-centro + transicao
	sonda.exclude = [b.get_rid()]
	var limite := b.get_world_3d().direct_space_state.cast_motion(sonda)[0]*sonda.motion.length()
	raio = maxf(.06,minf(limite,lerpf(raio,alcance,1.-exp(-dt*7.))))
	cam.global_position = centro + (direcao*raio + transicao).limit_length(limite)
	cam.global_rotation = Vector3(-asin(direcao.y) + deg_to_rad(2.5)*smoothstep(1.5,3.8,raio),yaw,0.)
	return true
