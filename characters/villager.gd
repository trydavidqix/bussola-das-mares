class_name Morador
extends "res://characters/walker.gd"

## As pessoas param o passo, mas não são piso, muro nem ponto de pouso.
const CAMADA := 1 << 7

enum Estado {
	PARADO,
	PASSEANDO,
	OLHANDO,
	ACENANDO,
	SENTADO,
}

signal mudou_estado(novo: Estado)
signal acenou

@export_group("Passeio")
@export var pontos_passeio: Array[Vector3] = []
@export var velocidade_andar: float = 1.8
@export var pausa_min: float = 1.5
@export var pausa_max: float = 4.0
@export var distancia_chegada: float = 0.45
@export var aceleracao: float = 14.0
@export var travagem: float = 18.0
@export var gravidade: float = 22.0
@export var tempo_preso: float = 1.5

@export_group("Interacao")
@export var distancia_olhar: float = 6.0
@export var distancia_acenar: float = 3.5
@export var duracao_aceno: float = 1.2
@export var descanso_aceno: float = 8.0
@export var altura_olhar: float = 1.2
@export var sentado: bool = false

var estado: Estado = Estado.PARADO
var velocidade_plana: float = 0.0
var olhar_para: Vector3 = Vector3.ZERO
var corpo: Node3D

# Só os postos da cidade têm chão fixo e nenhum trajeto de passeio.
var _mico_do_posto: Node3D
var _assentado := Vector3.INF
var _indice_ponto: int = 0
var _timer_pausa: float = 0.0
var _timer_preso: float = 0.0
var _timer_aceno: float = 0.0
var _descanso_restante: float = 0.0
var _ja_acenou_visita: bool = false
var convivio := preload("res://characters/villager_crowding.gd").new()
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	velocidade_giro = 4.5


func _ready() -> void:
	_rng.randomize()
	add_to_group(convivio.GRUPO)
	corpo = get_node_or_null("Corpo") as Node3D
	if corpo == null:
		corpo = Node3D.new()
		corpo.name = "Corpo"
		add_child(corpo)
	if corpo is ModeloPersonagem and corpo.esqueleto:
		var atencao := preload("res://characters/villager_attention.gd").new()
		atencao.name = "Atencao"
		atencao.morador = self
		corpo.esqueleto.add_child(atencao)
	angulo_frente = corpo.rotation.y
	olhar_para = _ponto_frente()
	if pontos_passeio.size() >= 2 and _dist_plana(global_position, pontos_passeio[0]) <= distancia_chegada:
		_indice_ponto = 1


func direcao_frente() -> Vector3:
	return Vector3(-sin(angulo_frente), 0.0, -cos(angulo_frente))


func _physics_process(delta: float) -> void:
	var j: Node3D = _encontrar_jogador()
	var dist_j: float = INF
	var cabeca_j: Vector3 = _ponto_frente()
	if j != null:
		dist_j = global_position.distance_to(j.global_position)
		cabeca_j = j.global_position + Vector3.UP * altura_olhar

	var dist_afastar: float = maxf(distancia_olhar, distancia_acenar) * 1.15
	if _ja_acenou_visita and (j == null or dist_j > dist_afastar):
		_descanso_restante = maxf(_descanso_restante - delta, 0.0)
		if _descanso_restante <= 0.0:
			_ja_acenou_visita = false

	_timer_aceno = maxf(_timer_aceno - delta, 0.0)

	var vel_h := Vector3(velocity.x, 0.0, velocity.z)
	var no_chao: bool = is_on_floor()
	var pos_antes: Vector3 = global_position
	var novo_estado: Estado = Estado.PARADO
	var tentando_andar: bool = false

	convivio.atualizar(self,j,dist_j,delta)
	if sentado:
		vel_h = vel_h.move_toward(Vector3.ZERO, travagem * delta)
		olhar_para = cabeca_j if j != null and dist_j <= distancia_olhar else _ponto_frente()
		novo_estado = Estado.SENTADO
		_timer_aceno = 0.0
		_timer_preso = 0.0
	elif _timer_aceno > 0.0:
		vel_h = vel_h.move_toward(Vector3.ZERO, travagem * delta)
		if j != null:
			_virar_para(j.global_position - global_position, delta)
			olhar_para = cabeca_j
		novo_estado = Estado.ACENANDO
		_timer_preso = 0.0
	elif j != null and dist_j <= distancia_acenar and not _ja_acenou_visita:
		_timer_aceno = duracao_aceno
		_ja_acenou_visita = true
		_descanso_restante = descanso_aceno
		vel_h = vel_h.move_toward(Vector3.ZERO, travagem * delta)
		_virar_para(j.global_position - global_position, delta)
		olhar_para = cabeca_j
		novo_estado = Estado.ACENANDO
		_timer_preso = 0.0
		acenou.emit()
	elif not convivio.roda.is_empty():
		_timer_preso = 0.0
		var ir: Vector3 = (convivio.lugar - global_position)*Vector3(1,0,1)
		if ir.length() > .12:
			vel_h = vel_h.move_toward(ir.normalized()*minf(.95,velocidade_andar),aceleracao*delta)
			_virar_para(ir,delta)
			novo_estado = Estado.PASSEANDO
		else:
			vel_h = vel_h.move_toward(Vector3.ZERO,travagem*delta)
			_virar_para(convivio.centro-global_position,delta)
			novo_estado = Estado.OLHANDO
		olhar_para = convivio.centro + Vector3.UP*1.45
	elif j != null and dist_j <= distancia_olhar and not _ja_acenou_visita:
		vel_h = vel_h.move_toward(Vector3.ZERO, travagem * delta)
		_virar_para(j.global_position - global_position, delta)
		olhar_para = cabeca_j
		novo_estado = Estado.OLHANDO
		_timer_preso = 0.0
	elif not pontos_passeio.is_empty():
		if _timer_pausa > 0.0:
			_timer_pausa = maxf(_timer_pausa - delta, 0.0)
			vel_h = vel_h.move_toward(Vector3.ZERO, travagem * delta)
			olhar_para = cabeca_j if j != null and dist_j <= distancia_olhar else _ponto_frente()
			novo_estado = Estado.PARADO
			_timer_preso = 0.0
		else:
			_indice_ponto = _indice_ponto % pontos_passeio.size()
			var destino: Vector3 = pontos_passeio[_indice_ponto]
			if _dist_plana(global_position, destino) <= distancia_chegada:
				vel_h = vel_h.move_toward(Vector3.ZERO, travagem * delta)
				_avancar_ponto()
				_timer_pausa = _sortear_pausa()
				_timer_preso = 0.0
				olhar_para = cabeca_j if j != null and dist_j <= distancia_olhar else _ponto_frente()
				novo_estado = Estado.PARADO
			else:
				var para_dest := Vector3(destino.x - global_position.x, 0.0, destino.z - global_position.z)
				var dir_h: Vector3 = para_dest.normalized()
				vel_h = vel_h.move_toward(dir_h * velocidade_andar, aceleracao * delta)
				_virar_para(dir_h, delta)
				olhar_para = cabeca_j if j != null and dist_j <= distancia_olhar else destino + Vector3.UP * altura_olhar
				novo_estado = Estado.PASSEANDO
				tentando_andar = true
	else:
		vel_h = vel_h.move_toward(Vector3.ZERO, travagem * delta)
		if j != null and dist_j <= distancia_olhar:
			_virar_para(j.global_position - global_position, delta)
			olhar_para = cabeca_j
			novo_estado = Estado.OLHANDO
		else:
			olhar_para = _ponto_frente()
			novo_estado = Estado.PARADO
		_timer_preso = 0.0

	if dist_j > distancia_olhar:
		convivio.olhar(self)
	vel_h = convivio.desviar(self,j,vel_h,delta)
	if vel_h.length() > .35 and novo_estado != Estado.ACENANDO:
		novo_estado = Estado.PASSEANDO
	velocity.x = vel_h.x
	velocity.z = vel_h.z
	if no_chao:
		velocity.y = 0.0
	else:
		velocity.y = maxf(velocity.y - gravidade * delta, -26.0)

	_deslocar(pos_antes, dist_j)
	convivio.afastar_aves(self,_dist_plana(pos_antes,global_position))

	if tentando_andar:
		var avancou: float = _dist_plana(pos_antes, global_position)
		if avancou < velocidade_andar * 0.2 * delta:
			_timer_preso += delta
			if _timer_preso >= tempo_preso:
				_timer_preso = 0.0
				if pontos_passeio.size() >= 2:
					_avancar_ponto()
				else:
					_timer_pausa = maxf(pausa_min, 0.5)
		else:
			_timer_preso = maxf(_timer_preso - delta * 2.0, 0.0)

	velocidade_plana = Vector2(velocity.x, velocity.z).length()
	if corpo != null:
		corpo.rotation.y = angulo_frente

	_definir_estado(novo_estado)


func posto_fixo(mico: Node3D) -> void:
	_mico_do_posto = mico


func _deslocar(pos: Vector3, dist_j: float) -> void:
	# O corpo continua sólido, girando e reagindo. Evita repetir a projeção no
	# mesmo chão só enquanto ambos os jogadores estão longe e nada se moveu.
	if is_instance_valid(_mico_do_posto) and _mico_do_posto.is_inside_tree() and pontos_passeio.is_empty() \
			and dist_j > distancia_olhar and _mico_do_posto.global_position.distance_squared_to(pos) > 16.0 \
			and velocity == Vector3.ZERO and is_on_floor() and get_platform_velocity() == Vector3.ZERO:
		# Refaz o contato a cada seis passos, em rodízio entre os moradores.
		if pos == _assentado and Engine.get_physics_frames() % 6 != get_index() % 6:
			return
		_assentado = pos
	else:
		_assentado = Vector3.INF
	move_and_slide()


func _avancar_ponto() -> void:
	if pontos_passeio.is_empty():
		return
	_indice_ponto = (_indice_ponto + 1) % pontos_passeio.size()


func _sortear_pausa() -> float:
	var lo: float = maxf(pausa_min, 0.0)
	var hi: float = maxf(pausa_max, lo)
	return _rng.randf_range(lo, hi)


func _encontrar_jogador() -> Node3D:
	if get_tree() == null:
		return null
	var melhor: Node3D = null
	var melhor_dist: float = INF
	for no: Node in get_tree().get_nodes_in_group(&"jogador"):
		if no is Node3D and no != self:
			var n3 := no as Node3D
			var d: float = global_position.distance_squared_to(n3.global_position)
			if d < melhor_dist:
				melhor_dist = d
				melhor = n3
	return melhor


func _ponto_frente() -> Vector3:
	return global_position + direcao_frente() * 3.0 + Vector3.UP * altura_olhar


func _definir_estado(novo: Estado) -> void:
	if estado == novo:
		return
	estado = novo
	mudou_estado.emit(novo)


static func _dist_plana(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
