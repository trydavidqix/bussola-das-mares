class_name CameraOrbital
extends Node3D

const _VELOCIDADE_LENTE := 13.5
const GANHO_MOUSE := Vector2(.0026, deg_to_rad(.22))
const GIRO_CONTROLE := deg_to_rad(135.)
const _Entradas := preload("res://player/input_actions.gd")
const _Jogador := preload("res://player/player.gd")

@export_group("Alvo")
@export var alvo: Node3D
@export var deslocamento_alvo: Vector3 = Vector3(0.0, 1.5, 0.0)
@export var suavizacao_posicao: float = 16.0

@export_group("Orbita e Zoom")
@export var distancia_base: float = 5.0
@export var distancia_min: float = 2.5
@export var distancia_max: float = 9.0
@export var passo_zoom: float = 0.6
@export var distancia_extra_correr: float = 0.35
@export var velocidade_abrir_distancia: float = 6.5
@export var suavizacao_distancia: float = 6.0
@export var inclinacao_padrao_graus: float = -17.0
@export var inclinacao_min_graus: float = -65.0
@export var inclinacao_max_graus: float = 40.0

@export_group("Sensibilidade e Retorno")
@export var inverter_vertical: bool = false
@export var sensibilidade_rato: float = GANHO_MOUSE.x
@export var sensibilidade_toque: float = 0.0045
@export var velocidade_controle: float = GIRO_CONTROLE
@export var atraso_alinhar: float = 2.0
@export var velocidade_alinhar: float = 1.8
## Descanso um pouco de lado, para a vela nao tapar quem vai ao leme
@export var angulo_extra: float = 0.0
## Acompanhar o rumo do barco enquanto ele se desloca.
@export var acompanha: bool = false

@export_group("Colisao")
@export var margem_parede: float = 0.12
@export var raio_sonda: float = 0.22
@export_flags_3d_physics var mascara_colisao: int = 1

var braco: SpringArm3D
var camera: Camera3D

var interlocutor: Node3D
var sala_do_mico: Node3D
var _raio_sala := -1.0
var _altura_sala := 0.0
var _guinada: float = 0.0
var _inclinacao: float = 0.0
var _tempo_sem_mexer: float = 0.0
var _alinhando_manual: bool = false
var _tempo_ar := 0.
var _baixa := 0.
var _centro_y := 0.
var _pos_anterior := Vector3.INF
var _queda := 0.0
var _giro_pendente := false
var _tempo_volta := -1.0
var _inicio_volta := 0.0
var _costas_pedidas := 0.0
var _eixos := EixosMantidos.new()


# O Jogador já aceita uma referência para converter a entrada em rumo.
# Libera antes de ele ler uma direção nova, mesmo se a câmera tiver mudado.
class EixosMantidos extends Node3D:
	var jogador: Jogador
	var comando := Vector2.ZERO

	func soltar() -> void:
		if is_instance_valid(jogador) and jogador.referencia_camera == self:
			jogador.referencia_camera = null
		jogador = null
		set_physics_process(false)

	func prender(j: Jogador, entrada: Vector2, yaw: float) -> void:
		if jogador != null or j.referencia_camera != null or entrada.is_zero_approx():
			return
		jogador = j
		comando = entrada.normalized()
		global_rotation = Vector3(0, yaw, 0)
		j.referencia_camera = self
		process_physics_priority = j.process_physics_priority - 1
		set_physics_process(true)

	func _physics_process(_dt: float) -> void:
		var orb := get_parent() as CameraOrbital
		var entrada := Input.get_vector("mover_esquerda", "mover_direita", "mover_frente", "mover_tras")
		if not is_instance_valid(jogador) or orb.alvo != jogador or not orb.camera.current \
				or not orb.is_physics_processing() or comando.dot(entrada.normalized()) < 0.999 \
				or not orb._analogico().is_zero_approx():
			soltar()

	func _exit_tree() -> void:
		soltar()


func _init() -> void:
	add_child(_eixos)


func _ready() -> void:
	_Entradas.garantir_acoes()
	top_level = true
	rotation_order = EULER_ORDER_YXZ

	if alvo == null:
		alvo = get_parent() as Node3D

	braco = get_node_or_null("Braco") as SpringArm3D
	if braco == null:
		braco = SpringArm3D.new()
		braco.name = "Braco"
		add_child(braco)

	braco.spring_length = clampf(distancia_base, distancia_min, distancia_max)
	braco.margin = margem_parede
	braco.collision_mask = mascara_colisao
	if braco.shape == null:
		var esfera := SphereShape3D.new()
		esfera.radius = raio_sonda
		braco.shape = esfera
	if alvo is PhysicsBody3D:
		braco.add_excluded_object((alvo as PhysicsBody3D).get_rid())

	camera = braco.get_node_or_null("Camera") as Camera3D
	if camera == null:
		camera = Camera3D.new()
		if alvo is _Jogador: camera.fov = 65.0
		camera.name = "Camera"
		braco.add_child(camera)
	camera.current = true
	_eixos.top_level = true
	_eixos.soltar()
	# O braço resolve primeiro. Se Dupla assumir a órbita, continua livre
	# para posicionar a câmera durante todo o voo de troca.
	braco.process_physics_priority = process_physics_priority - 1
	_ponta.radius = .15
	for corpo in get_tree().root.find_children("*", "CharacterBody3D", true, false):
		_excluir_corpo(corpo)
	get_tree().node_added.connect(_excluir_corpo)

	_inclinacao = deg_to_rad(inclinacao_padrao_graus)
	if alvo is _Jogador:
		_guinada = (alvo as _Jogador).angulo_frente
	teletransportar()


func teletransportar() -> void:
	_tempo_volta = -1.
	_limpar_lente()
	_eixos.soltar()
	_alinhando_manual = false
	if alvo != null:
		global_position = alvo.global_position + deslocamento_alvo
	_pos_anterior = alvo.global_position if alvo else Vector3.INF
	_queda = 0.
	_centro_y=global_position.y
	_tempo_ar=0.
	_baixa=0.
	basis = Basis.from_euler(Vector3(_inclinacao, _guinada, 0.0))
	reset_physics_interpolation()


func ajustar_zoom(delta_distancia: float) -> void:
	distancia_base = clampf(distancia_base + delta_distancia, distancia_min, distancia_max)


func distancia_efetiva() -> float:
	if braco == null:
		return 0.0
	if _comprimento >= 0.0:
		return camera.position.length()
	return braco.get_hit_length()


func _unhandled_input(evento: InputEvent) -> void:
	if not camera.current or not is_physics_processing(): return
	if evento is InputEventKey and evento.pressed and not evento.echo:
		if evento.keycode == KEY_O and alvo is _Jogador and not is_instance_valid(interlocutor) and _velocidade_alvo() < .1:
			_inicio_volta = _guinada
			_tempo_volta = 0.
			_alinhando_manual = false
	elif evento is InputEventMouseMotion:
		var mm := evento as InputEventMouseMotion
		if mm.device == InputEvent.DEVICE_ID_EMULATION:
			return
		var capturado: bool = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
		var botao_direito: bool = (mm.button_mask & MOUSE_BUTTON_MASK_RIGHT) != 0
		if capturado or botao_direito:
			_girar(mm.screen_relative * GANHO_MOUSE * (sensibilidade_rato / GANHO_MOUSE.x))
	elif evento is InputEventMouseButton:
		var mb := evento as InputEventMouseButton
		if mb.pressed:
			if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
				ajustar_zoom(-passo_zoom)
			elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				ajustar_zoom(passo_zoom)


## O que fica entre a lente e quem se joga deixa de tapar (art/shaders/lens.gdshaderinc)
var _abre_folhas := false

func _process(_dt: float) -> void:
	var sim := camera != null and camera.current and (alvo is _Jogador or alvo is Companheiro) and alvo.is_visible_in_tree()
	if sim: abrir_folhas(camera, alvo)
	elif _abre_folhas: RenderingServer.global_shader_parameter_set(&"foco_lente", Vector4.ZERO)
	_abre_folhas = sim


static func abrir_folhas(lente: Camera3D, quem: Node3D) -> void:
	var o := lente.get_global_transform_interpolated().origin
	var p := quem.get_global_transform_interpolated().origin + Vector3.UP * (.3 if quem is Companheiro else .75)
	RenderingServer.global_shader_parameter_set(&"olho_lente", Vector4(o.x, o.y, o.z, 0.0))
	RenderingServer.global_shader_parameter_set(&"foco_lente", Vector4(p.x, p.y, p.z, 1.0))


func _physics_process(delta: float) -> void:
	if alvo == null:
		return

	var movendo := _pos_anterior.is_finite() and alvo.global_position.distance_squared_to(_pos_anterior) > delta*delta*.25
	_queda = clampf(_pos_anterior.y - alvo.global_position.y,0.,1.) if _pos_anterior.is_finite() else 0.
	_pos_anterior = alvo.global_position
	var giro_controle := _analogico() if camera.current else Vector2.ZERO
	if not giro_controle.is_zero_approx():
		_girar(giro_controle * velocidade_controle * delta)

	var entradas := get_tree().get_first_node_in_group(&"entradas") as _Entradas
	if entradas != null and camera.current:
		var arrasto: Vector2 = entradas.consumir_arrasto_camera()
		if arrasto.length_squared() > 0.0001:
			_girar(arrasto * sensibilidade_toque)

	var anterior := _guinada
	var centralizando := _alinhando_manual
	# Volta pedida com O, independente da órbita livre e do movimento.
	var voltar_agora := false
	if _tempo_volta >= 0.:
		if not camera.current or movendo or is_instance_valid(interlocutor):
			_tempo_volta = -1.
		elif Input.is_action_just_pressed(&"camera_centralizar"):
			_tempo_volta = -1.
			_guinada = _obter_angulo_costas()
			_giro_pendente = true
			voltar_agora = true
			_limpar_lente()
		else:
			_tempo_volta += delta
			_guinada = _inicio_volta - TAU * smoothstep(0., 12., _tempo_volta)
			_giro_pendente = true
			if _tempo_volta >= 12.:
				_guinada = _inicio_volta
				_tempo_volta = -1.
	if not _giro_pendente:
		_tempo_sem_mexer += delta
		# A borda do botão pode chegar no passo seguinte ao evento de mouse.
		if camera.current and Input.is_action_just_pressed(&"camera_centralizar") and _tempo_sem_mexer > delta * 1.5:
			_costas_pedidas = _obter_angulo_costas()
			_alinhando_manual = true
		if _alinhando_manual:
			var meta := _costas_pedidas if alvo is _Jogador else _obter_angulo_costas()
			var giro := angle_difference(_guinada, meta) * (1.0 - exp(-velocidade_alinhar * 4.0 * delta))
			if alvo is _Jogador:
				# O arco de R precisa caber no deslocamento da lente deste passo.
				# Reservar primeiro o movimento do foco e usar o raio maior na reabertura.
				var raio := maxf(braco.spring_length, camera.position.length())
				var livre := maxf(0.0, _VELOCIDADE_LENTE - (alvo as _Jogador).velocity.length())
				var passo := minf(velocidade_controle, livre / maxf(raio, camera.near)) * delta
				giro = clampf(giro, -passo, passo)
			_guinada += giro
			_alinhando_manual = absf(angle_difference(_guinada, meta)) >= 0.03
		# Só a viagem guiada da baleia pede acompanhamento de rumo.
		elif acompanha and movendo and _tempo_sem_mexer >= atraso_alinhar:
			var passo := deg_to_rad(45.0) * delta
			var giro := angle_difference(_guinada, _obter_angulo_costas()) * (1.0 - exp(-velocidade_alinhar * delta))
			_guinada += clampf(giro, -passo, passo)
	var manual := _giro_pendente or centralizando
	var eixo_anterior := global_basis.z
	_giro_pendente = false
	if alvo is _Jogador and (alvo as _Jogador).estado == _Jogador.Estado.NADANDO and not manual:
		_eixos.soltar()
	elif alvo is _Jogador and camera.current and anterior != _guinada:
		var entrada := Input.get_vector("mover_esquerda", "mover_direita", "mover_frente", "mover_tras")
		_eixos.prender(alvo, entrada, anterior)

	# Seguimento suave independente de FPS
	var ponto_alvo: Vector3 = alvo.global_position + deslocamento_alvo
	var piloto:=alvo is _Jogador or alvo is Companheiro
	var ritmo:=0.
	if piloto:
		var voando:bool=alvo.estado in [_Jogador.Estado.PULANDO,_Jogador.Estado.CAINDO,_Jogador.Estado.PLANANDO] if alvo is _Jogador else alvo.estado==Companheiro.Estado.PULANDO
		_tempo_ar=_tempo_ar+delta if voando else 0.
		# O braço permanece aberto no salto em corrida. Descer o foco
		# gradualmente revela o piso de chegada sem seguir a oscilação do quadril.
		ritmo=smoothstep(alvo.velocidade_andar*.94,alvo.velocidade_correr,_velocidade_alvo())
		var longo:=smoothstep(.15,.43,_tempo_ar)
		var peso:=1. if alvo is _Jogador else .65
		_baixa=lerpf(_baixa,longo*peso*(.12+.17*ritmo),1.-exp(-delta*9.))
		if global_position.distance_squared_to(ponto_alvo)>144.:
			teletransportar()
			return
		# No impulso, deixar o personagem subir dentro do quadro. Na queda
		# longa a lente precisa recuperar a altura para não perder o chão.
		var taxa_y := 14.
		if voando:
			taxa_y = lerpf(6., 21., smoothstep(.3, .7, _tempo_ar))
		_centro_y = lerpf(_centro_y, ponto_alvo.y - _baixa, 1. - exp(-delta * taxa_y))
		ponto_alvo.y=_centro_y
	var proxima := global_position.lerp(ponto_alvo, 1.0 - exp(-suavizacao_posicao * delta))
	if piloto:
		# A lente já amortece a translação. Filtrar também o pivô em X/Z
		# deixava o personagem escapar do centro ao inverter o passo.
		proxima.x = ponto_alvo.x
		proxima.z = ponto_alvo.z
		# O atraso vertical não pode deixar o jogador abaixo da vista na queda.
		proxima.y = minf(proxima.y,alvo.global_position.y+deslocamento_alvo.y+.36)
	global_position = proxima
	basis = Basis.from_euler(Vector3(_inclinacao, _guinada, 0.0))

	# Distancia abre ao correr
	if not piloto:ritmo=1. if _velocidade_alvo()>=velocidade_abrir_distancia else 0.
	var extra:=distancia_extra_correr*ritmo
	var comp_desejado: float = clampf(distancia_base, distancia_min, distancia_max) + extra
	braco.spring_length = lerpf(braco.spring_length, comp_desejado, 1.0 - exp(-suavizacao_distancia * delta))
	_proteger_lente(delta, eixo_anterior.distance_to(global_basis.z) if manual else 0.0)
	if voltar_agora:
		reset_physics_interpolation()


func _analogico() -> Vector2:
	return Input.get_vector(&"camera_esquerda", &"camera_direita", &"camera_cima", &"camera_baixo")


func _girar(delta_rad: Vector2) -> void:
	if delta_rad.is_zero_approx():
		return
	_tempo_volta = -1.
	_eixos.soltar()
	_giro_pendente = true
	_guinada -= delta_rad.x
	_inclinacao = clampf(
		_inclinacao + (delta_rad.y if inverter_vertical else -delta_rad.y),
		deg_to_rad(inclinacao_min_graus),
		deg_to_rad(inclinacao_max_graus)
	)
	_tempo_sem_mexer = 0.0
	_alinhando_manual = false


func _obter_angulo_costas() -> float:
	if alvo is _Jogador or alvo is Companheiro:
		return alvo.angulo_frente
	return alvo.global_rotation.y + angulo_extra


func _velocidade_alvo() -> float:
	if alvo is _Jogador:
		return (alvo as _Jogador).velocidade_plana
	if alvo is CharacterBody3D:
		var v: Vector3 = (alvo as CharacterBody3D).velocity
		return Vector2(v.x, v.z).length()
	return 0.0

# O SpringArm continua responsável pelos outros alvos. Com o menino, a
# distância pedida e a distância realmente utilizável são independentes.
var _comprimento := -1.0
var _espera := 0.0
var _lente := Vector3.INF
var _altura_extra := 0.0
var _ombro := 0.
var _desvio := 0.
var _curto := 0.0
var _pitch_lente := INF
var _saindo_da_parede := false
var _sonda := PhysicsShapeQueryParameters3D.new()
var _ponta := SphereShape3D.new()
var _ignorar: Array[RID] = []


func _limpar_lente() -> void:
	_raio_sala = -1.0
	_comprimento = -1.0
	_espera = 0.0
	_lente = Vector3.INF
	_altura_extra = 0.0
	_ombro = 0.
	_desvio = 0.
	_curto = 0.
	_pitch_lente = INF
	_saindo_da_parede = false
	if camera:
		camera.basis = Basis.IDENTITY


func _excluir_corpo(no: Node) -> void:
	if no is CharacterBody3D:
		_ignorar.append(no.get_rid())
		_sonda.exclude = _ignorar


func _livre(de: Vector3, movimento: Vector3) -> float:
	var tamanho := movimento.length()
	if tamanho < 0.0001:
		return tamanho
	_sonda.shape = _ponta
	_sonda.transform = Transform3D(Basis.IDENTITY, de)
	_sonda.motion = movimento
	var fracao: float = get_world_3d().direct_space_state.cast_motion(_sonda)[0]
	# Separar as superfícies. Um cast que já comece dentro de uma
	# forma pode ignorá-la na consulta seguinte.
	return tamanho if fracao >= 1.0 else maxf(0.0, tamanho * fracao - 0.015)


# Na sala do Caju a parede encurta o braço sem girar o rumo de jogo.
func _orbita_sala(dt: float) -> void:
	_sonda.collision_mask = braco.collision_mask
	var foco := alvo.global_position + Vector3.UP * .42
	var pedido := maxf(2.0, braco.spring_length)
	var limite := _livre(foco, global_basis.z * 1.65)
	var perto := 1. - smoothstep(.30, 1.35, limite)
	var chao := 1. - smoothstep(.65, 1.95, (alvo.global_position - sala_do_mico.global_position).y)
	var altura := lerpf(-_inclinacao, lerpf(-.82,1.22,chao), perto)
	var inicio := _raio_sala < 0.
	_altura_sala = altura if inicio or perto == 0. else move_toward(_altura_sala, altura, 2. * dt)
	var eixos := Basis.from_euler(Vector3(-_altura_sala, _guinada, 0))
	var livre := _livre(foco, eixos.z * (pedido + .12))
	var alcance := maxf(.1, livre - .12)
	_raio_sala = alcance if inicio else minf(alcance, _raio_sala + 2. * dt)
	camera.global_transform = Transform3D(eixos, foco + eixos.z * _raio_sala)


# Em terreno inclinado, usar a altura sob a própria lente. Ao olhar
# para cima, deslizar sobre o chão em vez de colar no corpo.
static func acima_do_piso(b: CharacterBody3D, ponto: Vector3, inclinacao: float, mascara: int) -> Vector3:
	var livre := lerpf(1.22, .23, smoothstep(-.28,.21,inclinacao))
	var teto := maxf(ponto.y + .5,b.global_position.y + 1.1)
	var de := Vector3(ponto.x,teto,ponto.z)
	var ate := Vector3(ponto.x,ponto.y-livre,ponto.z)
	var raio := PhysicsRayQueryParameters3D.create(de,ate,mascara,[b.get_rid()])
	var hit := b.get_world_3d().direct_space_state.intersect_ray(raio)
	if not hit.is_empty() and hit.normal.y > .55:
		ponto.y = maxf(ponto.y,hit.position.y+livre)
	return ponto


func _proteger_lente(dt: float, corda_manual: float = 0.0) -> void:
	if alvo is Companheiro and camera.current and is_instance_valid(sala_do_mico) and sala_do_mico.is_visible_in_tree():
		_orbita_sala(dt)
		return
	if not (alvo is _Jogador and camera.current and braco.collision_mask != 0):
		if _comprimento >= 0.0:
			_limpar_lente()
		return
	_sonda.collision_mask = braco.collision_mask
	# Medir no eixo pedido. Uma coluna ao lado não reduz o raio inteiro.
	var peito := alvo.global_position + Vector3.UP * .83
	var centro := global_position
	var pedido := braco.spring_length
	# Ao correr rente a uma parede, encurtar o braço e olhar um pouco
	# pelo lado aberto. O eixo de comando permanece na direção escolhida.
	# Ao descer um degrau o chão pode desaparecer por alguns passos de física.
	var estado := (alvo as _Jogador).estado
	var degrau := estado == _Jogador.Estado.CAINDO and _tempo_ar < .22 and (alvo as _Jogador).velocity.y > -4.
	var no_piso := (_tempo_ar == 0. or degrau) and estado != _Jogador.Estado.NADANDO
	var lateral := 0.
	if corda_manual == 0. and no_piso and _inclinacao > -.8:
		var parede := PhysicsRayQueryParameters3D.create(peito,peito,braco.collision_mask,_ignorar)
		for sinal in [-1.,1.]:
			parede.to = peito + global_basis.x * sinal
			var toque := get_world_3d().direct_space_state.intersect_ray(parede)
			if not toque.is_empty() and absf(toque.normal.y) < .35:
				lateral -= sinal * (1.-smoothstep(.42,.95,peito.distance_to(toque.position)))
	_ombro = move_toward(_ombro,lateral,dt*2.35)
	if absf(_ombro) < .001: _ombro = 0.
	pedido = lerpf(pedido,minf(2.35,pedido),absf(_ombro))
	var eixo := global_basis.z
	var horizontal := eixo.slide(Vector3.UP).normalized()
	var alvo_lente := acima_do_piso(alvo,centro + eixo * pedido,_inclinacao,braco.collision_mask)
	# A espuma não tem colisão. Ganhar altura antes de entrar na água,
	# usando a superfície de nado para não oscilar junto com o corpo.
	var mar := (alvo as _Jogador).nivel_agua
	var margem := 1. - smoothstep(-.45,0.,alvo.global_position.y-mar)
	alvo_lente.y = lerpf(alvo_lente.y,maxf(alvo_lente.y,mar+2.6),margem)
	# Um morador pode cruzar o enquadramento mesmo em campo aberto.
	# Diminuir a distância até passar à frente dele sem mudar seu aspecto.
	var linha := PhysicsRayQueryParameters3D.create(peito, alvo_lente, Morador.CAMADA)
	var ator := get_world_3d().direct_space_state.intersect_ray(linha)
	if not ator.is_empty() and ator.collider is Morador and ator.collider != interlocutor:
		var antes := peito.distance_to(ator.position) - .2
		if antes > 1.5: pedido = minf(pedido,antes)
	var caminho := alvo_lente - peito
	var limite := _livre(peito, caminho)
	var bloqueio := limite < caminho.length() - .001
	var folga_parede := maxf(.28,limite-.4) if no_piso else limite
	var distancia := minf(pedido,folga_parede) if bloqueio else pedido
	# Medir um semicírculo a partir do peito. As sondas paralelas que
	# começam dentro de uma coluna ignoram a própria coluna.
	if corda_manual == 0. and no_piso:
		var corredor := 2.3
		var de := peito + Vector3.UP * .65
		# Ao descer, a parede ao lado pode entrar no caminho da lente
		# antes de tocar o braço. Medir também adiante do jogador.
		var avanco := (alvo as _Jogador).velocity.slide(Vector3.UP)
		# Ao subir, uma sonda horizontal adiante acaba dentro dos degraus.
		var subindo := (alvo as _Jogador).get_floor_normal().dot(avanco) < -.1
		var prever := avanco.dot(horizontal) < -1. and not subindo
		var adiante := de + (avanco * .92).limit_length(2.4)
		for i in range(-4,5):
			var rumo := horizontal.rotated(Vector3.UP,i*PI/8.)
			var espaco := _livre(de,rumo*2.3)
			if prever and absi(i) >= 3:
				espaco = minf(espaco, _livre(adiante,rumo*2.3))
			corredor = minf(corredor,espaco)
		var fechar := lerpf(.35,pedido,smoothstep(1.12,2.3,corredor))
		# A aproximação preventiva pode esperar. A colisão efetiva, não.
		var ritmo := .93 + 4.2 * smoothstep(1.8,3.8,_comprimento)
		distancia = minf(distancia, maxf(fechar,_comprimento - ritmo * dt))
		if corredor < 1.36:
			_espera = .24
	# Durante a órbita, ler o arco à frente antes que a lente chegue
	# à quina. Permite dobrar o braço sem atrasar o giro do jogador.
	if corda_manual > .001 and eixo.y >= 0.:
		for lado in [-2.,-1.,1.,2.]:
			var antecipa := caminho.rotated(Vector3.UP, lado * minf(.42,corda_manual*1.25))
			var folga := _livre(peito,antecipa)
			if folga < antecipa.length() - .001:
				distancia = minf(distancia,maxf(.25,folga - .38))
	# Completar o retorno da vista alta da parede mesmo se o jogador parar.
	# Um degrau ou o fim de uma rampa não deve disparar esse movimento.
	if not no_piso or corda_manual > 0. or distancia < 3. or _velocidade_alvo() > .01:
		_saindo_da_parede = false
	elif _pitch_lente < _inclinacao - deg_to_rad(24.):
		_saindo_da_parede = true
	if _comprimento < 0. or distancia < _comprimento:
		_comprimento = distancia
		if bloqueio: _espera = maxf(_espera,.10)
	else:
		_espera = maxf(0., _espera - dt)
		if _espera <= 0.:
			var abrir := lerpf(_comprimento, distancia, 1. - exp(-8. * dt))
			if no_piso and corda_manual == 0.:
				var ritmo := .78 + 5. * smoothstep(1.8,3.5,_comprimento)
				if _comprimento < .95 or _saindo_da_parede:
					ritmo = maxf(ritmo,3.2)
				abrir = minf(abrir, _comprimento + dt * ritmo)
			_comprimento = abrir

	# Quando a parede fecha o braço, subir ao longo dela. Deixar o teto
	# limitar a subida. Não inclinar para o chão só porque há algo ao lado.
	var curto := 1. - smoothstep(.5, 2.25, _comprimento)
	var altura := curto * 1.08
	if not _lente.is_finite(): _altura_extra = altura
	_altura_extra = lerpf(_altura_extra, altura, 1. - exp(-dt * 14.))
	var sobra := maxf(0.,caminho.length()-braco.spring_length) * (smoothstep(2.5,4.,_comprimento) if no_piso else 1.)
	var desloc := caminho.limit_length(_comprimento+sobra)
	var destino := peito + desloc + Vector3.UP * _altura_extra
	var rente := 1. - smoothstep(.54,2.4,_comprimento) if no_piso else 0.
	# Com a parede nas costas não há espaço para atrasar o eixo lateral.
	_desvio = lerpf(_desvio,_ombro,1. - exp(-dt * 10.))
	# Na lateral, descer abaixo dos beirais e aproveitar o espaço ao
	# longo da fachada. O deslocamento não altera o eixo dos controles.
	var lado := absf(_desvio)
	var encostada := peito + horizontal * (.13 + .20 * lado * lado) + global_basis.x * (_desvio * .45)
	encostada.y = centro.y - deslocamento_alvo.y + 2.51 - .53 * lado * sqrt(lado)
	destino = destino.lerp(encostada,rente)
	var braco_real := destino - peito
	destino = peito + braco_real.limit_length(_livre(peito,braco_real))
	if _lente.is_finite():
		var trecho := destino - _lente
		# O limite amortece a órbita em relação ao corpo. Conservar o avanço
		# vertical mesmo quando a queda é mais rápida do que a própria mola.
		var passo := _VELOCIDADE_LENTE * dt + corda_manual * pedido + _queda
		if corda_manual == 0. and no_piso and _tempo_sem_mexer > .12 and not _alinhando_manual:
			# Rente à parede o braço acompanha a inversão de sentido do
			# jogador. Só a variação de distância precisa de amortecimento.
			var resposta := 1. - exp(-dt * 19.)
			trecho *= lerpf(resposta, 1., rente)
			passo = minf(passo, (maxf(_velocidade_alvo(), 2.) + 2.8) * dt + _queda)
		var avancar := trecho.limit_length(minf(passo, _livre(_lente,trecho)))
		var candidato := _lente + avancar
		var visada := candidato - peito
		if avancar.length() < .001 and trecho.length() > .02:
			# Recuar da face pelo caminho já visível, em vez de insistir contra ela.
			candidato = _lente.move_toward(peito, passo)
			visada = candidato - peito
		if _livre(peito,visada) >= visada.length() - .001 and visada.dot(horizontal) > .02:
			destino = candidato
	_lente = destino
	# Manter espaço à frente dos pés e deixar o herói subir no quadro
	# durante o salto. Perto da parede, voltar a mirar o peito.
	_curto = lerpf(_curto,1.-smoothstep(.75,2.7,destino.distance_to(peito)),1.-exp(-dt*12.))
	var junto := 1. - smoothstep(.2,1.3,(destino-peito).dot(horizontal))
	# Começar a baixar a mira enquanto ainda cabe o corpo todo na vista.
	var aproximacao := 1. - smoothstep(1.7,3.2,_comprimento)
	var foco := centro.lerp(peito, maxf(junto,aproximacao) if no_piso else curto)
	var mira := destino - foco
	var altura_real := atan2(mira.y, maxf(.01,mira.dot(horizontal)))
	var respiro := deg_to_rad(5.) * (1.-_curto)
	var limite_baixo := deg_to_rad(-76.) if _tempo_volta >= 0. else -1.25
	var pitch := clampf(respiro-altura_real,limite_baixo,1.25)
	if is_finite(_pitch_lente) and _tempo_sem_mexer > .12 and corda_manual == 0. and no_piso and not _alinhando_manual:
		var passo := deg_to_rad(45.) * dt
		if _velocidade_alvo() <= .01:
			passo = 0.
			if _saindo_da_parede:
				# Manter o peito abaixo do centro durante a abertura, até o
				# foco normal do braço voltar a dar o mesmo enquadramento.
				var raio := destino - peito
				var peito_baixo := deg_to_rad(10.) - atan2(raio.y,maxf(.01,raio.dot(horizontal)))
				pitch = lerpf(peito_baixo,pitch,smoothstep(2.5,3.35,_comprimento))
				passo = deg_to_rad(180.) * dt
				if absf(pitch - _pitch_lente) < .001 and _comprimento > 3.35:
					_saindo_da_parede = false
		var suave := move_toward(_pitch_lente,pitch,passo)
		pitch = clampf(suave,pitch-.32,pitch+.32)
	_pitch_lente = pitch
	var base := Basis.from_euler(Vector3(pitch,_guinada,0.))
	camera.global_transform = Transform3D(base, destino)
