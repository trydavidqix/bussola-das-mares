class_name Jogador
extends "res://characters/walker.gd"

const _Entradas := preload("res://player/input_actions.gd")

enum Estado {
	PARADO,
	ANDANDO,
	CORRENDO,
	PULANDO,
	CAINDO,
	PLANANDO,
	NADANDO,
	ESCALANDO,
}

signal saltou
signal pousou(forca: float)
signal mudou_estado(novo: Estado)

@export_group("Movimento")
@export var velocidade_andar: float = 5.5
@export var velocidade_correr: float = 9.0
@export var aceleracao_chao: float = 28.0
@export var travagem_chao: float = 34.0
@export var aceleracao_ar: float = 12.0
@export var altura_degrau: float = 0.35

@export_group("Salto e Gravidade")
@export var gravidade: float = 26.0
@export var velocidade_salto: float = 10.5
@export var corte_salto: float = 0.45
@export var tempo_borda: float = 0.14
@export var tempo_pedido_salto: float = 0.15
@export var velocidade_queda_maxima: float = 28.0

@export_group("Planar")
@export var velocidade_planar_queda: float = 2.4
@export var velocidade_planar_horizontal: float = 7.0
@export var aceleracao_planar: float = 8.0
@export var atraso_planar: float = 0.12
@export var gasto_folego_planar: float = 6.0

@export_group("Nadar")
@export var nivel_agua: float = -1000.0
var _nivel_anterior_nado := 0.0
const ALTURA_MARGEM := 2.4  ## ate onde se sobe da agua, acima do nivel
@export var profundidade_nado: float = 0.9
@export var velocidade_nadar: float = 4.2
@export var velocidade_nadar_rapido: float = 6.0
@export var aceleracao_agua: float = 10.0
@export var empuxo_agua: float = 6.0
@export var velocidade_subida_agua: float = 4.5
@export var amortecimento_agua: float = 8.0
@export var gasto_folego_nadar: float = 12.0

@export_group("Escalar e Folego")
@export var velocidade_escalar: float = 3.2
@export var folego_maximo: float = 100.0
@export var gasto_folego_escalar: float = 18.0
@export var gasto_folego_segurar: float = 4.0
@export var recuperacao_folego: float = 28.0
@export var distancia_parede: float = 0.6
@export var altura_peito: float = 1.0

@export_group("Referencias")
@export var referencia_camera: Node3D

var estado: Estado = Estado.PARADO
var velocidade_plana: float = 0.0
var folego: float = 100.0
var corpo: Node3D

var _timer_borda: float = 0.0
var _timer_pedido_salto: float = 0.0
var _timer_degrau: float = 0.0
var _timer_planar: float = 0.0
var _cooldown_escalar: float = 0.0
var orientar_passagem: Callable
var _lado_pier := 0.0
var _empurra_borda: float = 0.0  ## ha quanto tempo nada contra uma margem
var _saida_t: float = -1.0  ## a subir da agua para a margem, de 0 a 1
var _saida_de: Vector3
var _saida_para: Vector3
var _topo_t := -1.
var _topo_de:Vector3
var _topo_para:Vector3
var _quina:Vector3
var _cortou_salto: bool = false
var _esgotado: bool = false
var _trajeto: Array[Vector3] = []
var _passada_segura := 0.0
var _origem_passada := Vector3.INF
var _normal_parede: Vector3 = Vector3.BACK
var _saltar_antes: bool = false
var _agir_antes: bool = false
var _rolar_antes := false

const TEMPO_ROLAR := .4
# Alcance lateral das mãos na transição do rolo para a corrida, com margem.
const ESPACO_BRACOS := .45
const TEMPO_DUPLO := .30
const PASSO_BAIXO := .96
# Distância acumulada em metros a cada 0,1 s de agachado_andar.
# Vem do recuo da sola em apoio (correr_solas), diferente nos dois pés.
const PASSADA_BAIXA := [
	0., .009, .026, .054, .091, .136, .187, .242, .303, .369, .407,
	.458, .502, .546, .590, .634, .678, .725, .763, .785, .799
]
var agachado := false
var rolando := false
var _forma: CollisionShape3D
var _em_pe: CapsuleShape3D
var _baixa: CapsuleShape3D
var _centro_em_pe: float
var _resta_rolar := 0.0
var _rumo_rolar := Vector3.ZERO
var _parede_rolo: KinematicCollision3D
var _sonda_lateral := PhysicsShapeQueryParameters3D.new()
var _sonda_piso := PhysicsRayQueryParameters3D.new()
var _contato_degrau := KinematicCollision3D.new()
var _pode_duplo := false
var _resta_duplo := 0.0
var _animador: Node
var _dirige_duplo := false


func _ready() -> void:
	_Entradas.garantir_acoes()
	# Dos 6 aos 98 cm do chão e de 25 cm atrás até 1,45 m adiante.
	# Inclui o alcance à frente das mãos e tempo para sair da quina.
	var faixa := BoxShape3D.new()
	faixa.size = Vector3(.04, .92, 1.70)
	_sonda_lateral.shape = faixa
	_sonda_lateral.exclude = [get_rid()]
	_sonda_piso.exclude = [get_rid()]
	folego = folego_maximo
	corpo = get_node_or_null("Corpo") as Node3D
	if corpo == null:
		corpo = Node3D.new()
		corpo.name = "Corpo"
		add_child(corpo)
	angulo_frente = corpo.rotation.y
	_animador = get_node_or_null("Animador")
	for filho in get_children():
		if filho is CollisionShape3D and filho.shape is CapsuleShape3D:
			_forma = filho
			_em_pe = filho.shape
			_centro_em_pe = filho.position.y
			_baixa = _em_pe.duplicate()
			_baixa.height = maxf(_baixa.radius * 2.0, _em_pe.height * .75)
			break
	set_process(false)
	get_tree().physics_frame.connect(_entrada_em_pausa)


func _entrada_em_pausa() -> void:
	# RT vira a página e o Caju pode ter recebido G ou RT. Acompanhar o
	# botão durante o corte de física sem consumir o primeiro toque na volta.
	if not is_physics_processing():
		_rolar_antes = Input.is_action_pressed(&"rolar")


func direcao_frente() -> Vector3:
	return Vector3(-sin(angulo_frente), 0.0, -cos(angulo_frente))


var acao_direita := &"mover_direita"
var acao_frente := &"mover_frente"


func entrada_movimento() -> Vector2:
	return Input.get_vector(&"mover_esquerda", acao_direita, acao_frente, &"mover_tras")

func _input(evento: InputEvent) -> void:
	if evento.is_action_released(&"saltar"):
		_saltar_antes = false


func _physics_process(delta: float) -> void:
	var entrada := entrada_movimento()
	var saltar_segurado: bool = Input.is_action_pressed(&"saltar")
	var saltou_agora: bool = not _saltar_antes and (saltar_segurado or Input.is_action_just_pressed(&"saltar"))
	_saltar_antes = saltar_segurado

	var agir_segurado: bool = Input.is_action_pressed(&"agir")
	var agiu_agora: bool = not _agir_antes and (agir_segurado or Input.is_action_just_pressed(&"agir"))
	_agir_antes = agir_segurado

	var correndo_btn: bool = Input.is_action_pressed(&"correr")
	var segura_rolo := Input.is_action_pressed(&"rolar")
	var pediu_rolo := not _rolar_antes and (segura_rolo or Input.is_action_just_pressed(&"rolar"))
	_rolar_antes = segura_rolo

	_timer_degrau = maxf(_timer_degrau - delta, 0.0)
	_cooldown_escalar = maxf(_cooldown_escalar - delta, 0.0)
	if saltou_agora:
		_timer_pedido_salto = tempo_pedido_salto
	else:
		_timer_pedido_salto = maxf(_timer_pedido_salto - delta, 0.0)

	var dir_mundo: Vector3 = _entrada_para_mundo(entrada)
	# Um toque leve no analógico orienta os pés sem deslocar a cápsula.
	if is_on_floor() and estado==Estado.PARADO and entrada.length() < .16 and entrada.length() > .01:
		_virar_para(dir_mundo,delta)
		dir_mundo=Vector3.ZERO

	if not _trajeto.is_empty():
		_seguir_encosta(delta)
	elif _topo_t>=0.:
		_transpor(delta)
	elif _saida_t >= 0.0:
		_subir_margem(delta)
	elif estado == Estado.ESCALANDO:
		_processar_escalada(delta, entrada, saltou_agora, agiu_agora)
	elif estado == Estado.NADANDO:
		_processar_nado(delta, dir_mundo, correndo_btn, saltou_agora, agiu_agora)
	else:
		_processar_terra_e_ar(delta, dir_mundo, correndo_btn, saltar_segurado, agiu_agora, saltou_agora, pediu_rolo)

	velocidade_plana = Vector2(velocity.x, velocity.z).length()
	if corpo != null:
		corpo.rotation.y = angulo_frente
	_gesto_de_movimento()


func _agachar(baixar: bool) -> void:
	if not _forma or agachado == baixar:
		return
	# Subir a cápsula curta por toda a diferença varre o volume que faltava,
	# inclusive nos cantos. Nem o raio nem a base dos pés se deslocam.
	var curso := _em_pe.height - _baixa.height
	if not baixar and test_move(global_transform, Vector3.UP * curso):
		return
	agachado = baixar
	if baixar: SomDaCena.tocar("roupa",global_position)
	_forma.shape = _baixa if baixar else _em_pe
	_forma.position.y = _centro_em_pe - (curso * .5 if baixar else 0.0)


func _gesto_de_movimento() -> void:
	if not _animador:
		return
	if not (agachado or rolando or _pode_duplo or _dirige_duplo or _resta_duplo > 0.0):
		if is_processing():
			set_process(false)
		return
	if _resta_duplo > 0.0 and estado in [Estado.PULANDO, Estado.CAINDO]:
		# gesto() interrompe ao andar. Durante a cambalhota no ar, deixar
		# o mesmo reprodutor terminar o clipe mesmo com velocidade horizontal.
		if not _dirige_duplo and _animador.is_processing() and _animador.reprodutor:
			_dirige_duplo = true
			_animador.set_process(false)
			_animador._atualizar_reproducao(&"salto_duplo", velocidade_plana)
			_animador.reprodutor.speed_scale = _animador.reprodutor.current_animation_length / TEMPO_DUPLO
	elif _dirige_duplo:
		_dirige_duplo = false
		_animador.set_process(true)
	if agachado and estado != Estado.NADANDO:
		_animador.gesto(&"agachado_andar" if velocidade_plana > .1 else &"agachado", .05)
	elif rolando and _resta_rolar == TEMPO_ROLAR:
		_animador.gesto(&"rolar")
	set_process(_dirige_duplo or agachado or rolando or _pode_duplo)


func _acompanhar_passada(delta: float) -> void:
	var ap: AnimationPlayer = _animador.reprodutor
	if not ap or ap.current_animation != &"agachado_andar" or delta <= 0.0:
		return
	# Converte a posição atual do clipe em metros e volta ao tempo após
	# somar o avanço. O AnimationPlayer mantém a mistura e o ciclo originais.
	var t := ap.current_animation_position * 10.
	var i := mini(int(t), PASSADA_BAIXA.size()-2)
	var d := lerpf(PASSADA_BAIXA[i], PASSADA_BAIXA[i+1], t-i)
	d += get_real_velocity().slide(Vector3.UP).length() * delta
	var volta := floorf(d / PASSADA_BAIXA[-1])
	d -= volta * PASSADA_BAIXA[-1]
	i = maxi(0, PASSADA_BAIXA.bsearch(d)-1)
	var fase := i + inverse_lerp(PASSADA_BAIXA[i], PASSADA_BAIXA[i+1], d)
	ap.speed_scale = maxf(0., (fase-t+volta*(PASSADA_BAIXA.size()-1))*.1/delta)


func _process(delta: float) -> void:
	# A conversa, a pesca e a troca para o mico desligam a física do menino.
	if is_physics_processing():
		if agachado:
			_acompanhar_passada(delta)
		return
	_resta_duplo = 0.0
	_pode_duplo = false
	_resta_rolar = 0.0
	rolando = false
	_parede_rolo = null
	_agachar(false)
	_gesto_de_movimento()


var _destino_chao:=Vector3.ZERO
var _diferenca_chao:=0.

func _curva_chao(v:Vector3, destino:Vector3, passo:float)->Vector3:
	# Curva S simétrica. A área e o tempo até o alvo continuam os mesmos
	# da rampa linear. A derivada inicial é 68% da taxa, sem quadro morto.
	var d:=v.distance_to(destino)
	if d<=passo:
		_diferenca_chao=0.
		return destino
	if destino.distance_squared_to(_destino_chao)>.0025 or d>_diferenca_chao:
		_destino_chao=destino
		_diferenca_chao=d
	var x:=d/_diferenca_chao
	var t:=x
	for i in 3:
		t-=(t-.32*sin(TAU*t)/TAU-x)/(1.-.32*cos(TAU*t))
	t=maxf(0.,t-passo/_diferenca_chao)
	return v.move_toward(destino,d-_diferenca_chao*(t-.32*sin(TAU*t)/TAU))

## Duas cápsulas de frente podem anular todo o movimento uma da outra.
## Só ao insistir contra um morador, usar parte do passo na tangente.
## A direção de entrada escolhe o lado. A colisão continua a cargo de move_and_slide.
func _contornar_morador(dir: Vector3) -> Vector3:
	if not is_on_wall() or velocidade_plana > .45 or dir.length() < .35:
		return dir
	for i in get_slide_collision_count():
		var contato := get_slide_collision(i)
		if not contato.get_collider() is Morador:
			continue
		var normal := contato.get_normal().slide(Vector3.UP).normalized()
		if dir.normalized().dot(normal) > -.94:
			continue
		var lado := Vector3.UP.cross(normal)
		if lado.dot(dir) < 0.0:
			lado = -lado
		return (dir.normalized() + lado).normalized() * dir.length()
	return dir


func _espaco_lateral(espaco: PhysicsDirectSpaceState3D, origem: Transform3D, lado: Vector3, alcance: float) -> float:
	# Varre a faixa inteira para pegar também muretes, travessas e pontas.
	var sonda := _sonda_lateral
	sonda.transform = origem
	sonda.motion = lado * (alcance - .02)
	var limite := espaco.cast_motion(sonda)
	if limite[0] >= 1.0:
		return alcance
	# Confirmar a face no primeiro contato. Não desviar de moradores,
	# degraus à frente ou superfícies inclinadas do chão.
	sonda.transform = origem.translated(sonda.motion * limite[1] + lado * .003)
	sonda.motion = Vector3.ZERO
	var contato := espaco.get_rest_info(sonda)
	if contato.is_empty() or lado.dot(contato.normal) > -.99 or not instance_from_id(contato.collider_id) is StaticBody3D:
		return alcance
	return clampf(lado.dot(contato.point - origem.origin), 0.0, alcance)


func _dar_espaco_aos_bracos(rumo: Vector3, delta: float) -> void:
	var frente := rumo.normalized()
	var lado := frente.cross(Vector3.UP)
	var origem := Transform3D(Basis(lado, Vector3.UP, -frente), global_position + Vector3.UP * .52 + frente * .60)
	var espaco := get_world_3d().direct_space_state
	_sonda_lateral.collision_mask = collision_mask
	var direita := _espaco_lateral(espaco, origem, lado, ESPACO_BRACOS)
	var esquerda := _espaco_lateral(espaco, origem, -lado, 2.0 * ESPACO_BRACOS - direita)
	if esquerda < ESPACO_BRACOS and direita == ESPACO_BRACOS:
		direita = _espaco_lateral(espaco, origem, lado, 2.0 * ESPACO_BRACOS - esquerda)
	# Se não couberem os dois braços, ficar no meio sem oscilar.
	var ajuste := (esquerda - direita) * .5
	if absf(ajuste) <= .001:
		return
	# Não tirar o menino da borda de um cais nem saltar colisões.
	var destino := global_position - lado * ajuste
	var raio := _sonda_piso
	raio.collision_mask = collision_mask
	raio.from = destino + Vector3.UP * .05
	raio.to = destino - Vector3.UP * .08
	var piso := espaco.intersect_ray(raio)
	if piso.is_empty() or piso.normal.y < cos(floor_max_angle):
		return
	# Saindo do repouso, a mão do rolo já alcança 34 cm em 0,05 s.
	var velocidade_lateral := 2.4 if rolando else 1.5
	move_and_collide(-lado * clampf(ajuste, -velocidade_lateral * delta, velocidade_lateral * delta))


func _apoiado_no_chao() -> bool:
	# Na rampa, o contato pode durar um passo depois do impulso.
	return is_on_floor() and not (estado == Estado.PULANDO and velocity.y > 0.0)


func _processar_terra_e_ar(
	delta: float,
	dir_mundo: Vector3,
	correndo_btn: bool,
	saltar_segurado: bool,
	agiu_agora: bool,
	saltou_agora: bool,
	pediu_rolo: bool
) -> void:
	var no_chao_antes := _apoiado_no_chao()
	_resta_duplo = maxf(0.0, _resta_duplo - delta)
	_resta_rolar = maxf(0.0, _resta_rolar - delta)
	var profundidade: float = nivel_agua - global_position.y
	if profundidade >= profundidade_nado:
		_agachar(false)
		velocity.y *= 0.25
		_definir_estado(Estado.NADANDO)
		return

	var rolar := no_chao_antes and pediu_rolo
	var quer_baixar := no_chao_antes and Input.is_action_pressed(&"agachar")
	_agachar(quer_baixar and not rolando and not rolar and not saltou_agora)
	if not agachado and _tentar_iniciar_escalada(dir_mundo, agiu_agora):
		return

	var vel_y_antes: float = velocity.y
	if not no_chao_antes:
		_resta_rolar = 0.0
	rolando = _resta_rolar > .00001
	if rolar and not rolando and not agachado and _timer_pedido_salto <= 0.0:
		_rumo_rolar = dir_mundo.normalized() if dir_mundo.length() > .1 else direcao_frente()
		# No mergulho as mãos passam da cápsula. Verificar o percurso antes
		# de lançar o corpo, sem mudar a colisão nem a marcha normal.
		_parede_rolo = KinematicCollision3D.new()
		if not test_move(global_transform, _rumo_rolar * velocidade_correr * TEMPO_ROLAR, _parede_rolo):
			_parede_rolo = null
			rolando = true
			_resta_rolar = TEMPO_ROLAR
			angulo_frente = atan2(-_rumo_rolar.x, -_rumo_rolar.z)
	if rolando:
		# Aceitar a direção de saída nos últimos quatro passos de física.
		if _resta_rolar <= .07 and dir_mundo.length() > .1:
			_rumo_rolar = dir_mundo.normalized()
		dir_mundo = _rumo_rolar
		correndo_btn = true
	elif agachado:
		correndo_btn = false
		_timer_pedido_salto = 0.0

	if no_chao_antes:
		_pode_duplo = false
		if not agiu_agora and not rolando:
			if orientar_passagem.is_valid():
				dir_mundo = orientar_passagem.call(global_position, dir_mundo)
			dir_mundo = _contornar_morador(dir_mundo)
		_timer_borda = tempo_borda
		_timer_planar = 0.0
		_cortou_salto = false
		_recuperar_folego(delta)
	else:
		_timer_borda = maxf(_timer_borda - delta, 0.0)

	if not no_chao_antes and _timer_degrau <= 0.0 and saltar_segurado and velocity.y < -0.5:
		_timer_planar += delta
	else:
		_timer_planar = 0.0

	var quer_planar: bool = (
		_timer_planar >= atraso_planar
		and folego > 0.0
		and not _esgotado
	)

	# Movimento horizontal
	var vel_h := Vector3(velocity.x, 0.0, velocity.z)
	var inversao:=no_chao_antes and vel_h.length()>2.1 and vel_h.normalized().dot(dir_mundo)<-.62
	set_meta(&"inverte",inversao)
	set_meta(&"freia",no_chao_antes and dir_mundo.is_zero_approx())
	var vel_alvo: float = velocidade_correr if correndo_btn else velocidade_andar
	var taxa: float = aceleracao_chao
	if agachado:
		vel_alvo = PASSO_BAIXO
		vel_h = vel_h.limit_length(vel_alvo)
	elif quer_planar:
		vel_alvo = velocidade_planar_horizontal
		taxa = aceleracao_planar
	elif not no_chao_antes:
		taxa = aceleracao_ar

	if rolando:
		vel_h = _rumo_rolar * velocidade_correr
		_virar_para(_rumo_rolar, delta)
	elif dir_mundo.length_squared() > 0.001:
		var alvo_h: Vector3 = dir_mundo * vel_alvo
		if no_chao_antes and vel_h.dot(dir_mundo) < 0.0:
			taxa = travagem_chao
		if no_chao_antes:
			vel_h = _curva_chao(vel_h, alvo_h, taxa * delta)
		else:
			_diferenca_chao=0.
			vel_h = vel_h.move_toward(alvo_h, taxa * delta)
		if inversao:
			var rumo:=atan2(-dir_mundo.x,-dir_mundo.z)
			var arco:=absf(angle_difference(angulo_frente,rumo))/PI
			angulo_frente=rotate_toward(angulo_frente,rumo,velocidade_giro*delta*(1.-.24*cos(TAU*arco)))
		else:
			_virar_para(dir_mundo, delta)
	elif no_chao_antes:
		vel_h = _curva_chao(vel_h, Vector3.ZERO, travagem_chao * delta)

	# Se faltou espaço para o rolo, chegar de pé, sem bater de rosto.
	# Frear só na direção da parede, até soltar, virar ou liberar o caminho.
	if _parede_rolo:
		var busca := _rumo_rolar * velocidade_correr * TEMPO_ROLAR
		if not no_chao_antes or saltou_agora or dir_mundo.dot(_rumo_rolar) < .5 or not test_move(global_transform, busca, _parede_rolo):
			_parede_rolo = null
		elif _altura_do_degrau(_parede_rolo.get_position(), _rumo_rolar) > 0.0:
			# O passo normal precisa de velocidade para vencer a soleira.
			_parede_rolo = null
		else:
			var normal := _parede_rolo.get_normal().slide(Vector3.UP).normalized()
			var livre := maxf(0., -_parede_rolo.get_travel().dot(normal))
			vel_h += normal * maxf(0., -vel_h.dot(normal) - livre / .16)

	velocity.x = vel_h.x
	velocity.z = vel_h.z

	# Apenas um novo toque usa o impulso, mesmo ao fechar o planador ou perto do piso.
	var duplo := saltou_agora and _pode_duplo and not no_chao_antes and estado in [Estado.PULANDO, Estado.CAINDO, Estado.PLANANDO]
	var salto := _timer_pedido_salto > 0.0 and _timer_borda > 0.0 and not rolando
	if salto or duplo:
		_pode_duplo = not duplo
		_resta_duplo = TEMPO_DUPLO if duplo else 0.0
		velocity.y = velocidade_salto * .45 if duplo else velocidade_salto
		_timer_pedido_salto = 0.0
		_timer_borda = 0.0
		_timer_degrau = 0.0
		_timer_planar = 0.0
		_cortou_salto = duplo
		_definir_estado(Estado.PULANDO)
		saltou.emit()
	else:
		# Corte de salto variavel ao soltar cedo
		if velocity.y > 0.0 and not saltar_segurado and not _cortou_salto and estado == Estado.PULANDO:
			var trecho:=1.-clampf(velocity.y/velocidade_salto,0.,1.)
			velocity.y *= lerpf(corte_salto,1.,smoothstep(.16,.88,trecho))
			_cortou_salto = true

		if quer_planar:
			velocity.y = move_toward(velocity.y, -velocidade_planar_queda, gravidade * 1.5 * delta)
			folego = maxf(folego - gasto_folego_planar * delta, 0.0)
			if folego <= 0.0:
				_esgotado = true
		elif not no_chao_antes:
			velocity.y = maxf(velocity.y - gravidade * delta, -velocidade_queda_maxima)

	_passada_segura = maxf(0.0, _passada_segura - delta)
	var proteger := _passada_segura > 0.0 and no_chao_antes and velocity.y <= 0.1 and global_position.distance_to(_origem_passada) < 6.0
	var inicio := global_position
	if not proteger and (no_chao_antes or _timer_degrau > 0.0) and velocity.y <= 0.1 and vel_h.length() > 0.1:
		if no_chao_antes and correndo_btn and dir_mundo.length_squared() > .01:
			_dar_espaco_aos_bracos(dir_mundo, delta)
		_tentar_subir_degrau(delta, vel_h)

	move_and_slide()

	# Na saída, frear antes do desnível se a passada perder a base.
	if proteger and (not is_on_floor() or global_position.distance_to(inicio) > 0.28):
		global_position = inicio
		velocity = Vector3.DOWN * 0.5
		move_and_slide()
		velocity = Vector3.ZERO
	var no_chao_depois: bool = _apoiado_no_chao()
	if no_chao_depois:
		_pode_duplo = false
		_resta_duplo = 0.0
		var estava_no_ar: bool = (
			estado == Estado.PULANDO or estado == Estado.CAINDO or estado == Estado.PLANANDO
		)
		if estava_no_ar and _timer_degrau <= 0.0:
			pousou.emit(absf(vel_y_antes))
		var vel_plano: float = Vector2(velocity.x, velocity.z).length()
		if vel_plano < 0.15:
			_definir_estado(Estado.PARADO)
		elif correndo_btn and vel_plano > velocidade_andar * 0.9:
			_definir_estado(Estado.CORRENDO)
		else:
			_definir_estado(Estado.ANDANDO)
	elif _timer_degrau <= 0.0:
		if quer_planar and folego > 0.0:
			_definir_estado(Estado.PLANANDO)
		elif velocity.y > 0.0:
			_definir_estado(Estado.PULANDO)
		else:
			_definir_estado(Estado.CAINDO)


func _ilha_proxima() -> Node3D:
	for ilha: Node3D in get_tree().get_nodes_in_group(&"ilha_farol"):
		if ilha.is_visible_in_tree() and ilha.global_position.distance_to(global_position) < 36.0:
			return ilha
	return null


func _planejar_subida(ilha: Node3D, rumo: Vector3) -> bool:
	var dentro := (ilha.global_position - global_position).slide(Vector3.UP).normalized()
	if dentro.dot(rumo) < -0.15: return false
	# Só agarrar a rocha ao alcance das mãos, inclusive no raso.
	var frente := (rumo + dentro).normalized()
	var alcance := global_transform.translated(Vector3.UP * 0.85)
	# Detectar também a borda saliente antes de nadar para baixo dela.
	var borda := global_transform.translated(Vector3.UP * 1.50)
	if not test_move(global_transform, rumo * 1.05) and not test_move(global_transform, frente * 1.05) and not test_move(alcance, frente * 1.05) and not test_move(borda, frente * 1.05):
		return false
	var contato := KinematicCollision3D.new()
	# O topo das encostas pode passar de oito metros. Sondar de
	# cima da crista, mesmo com o corpo ainda abaixo da ?gua.
	var vertical := Vector3.UP * 14.0
	var melhor := -INF
	var direcao := frente
	var alvo := Vector3.ZERO
	for angulo: float in [0.0, 0.38, -0.38, 0.78, -0.78, 1.15, -1.15]:
		var dir := frente.rotated(Vector3.UP, angulo)
		if dir.dot(dentro) < 0.1: continue
		for distancia: float in [1.55, 2.1, 2.65, 3.2, 3.75, 4.3, 5.0, 5.6, 6.2, 6.8, 7.4]:
			var alto := global_transform.translated(dir * distancia + vertical)
			if not test_move(alto, -vertical, contato): continue
			if contato.get_normal().y < 0.86: continue
			var piso := alto.origin + contato.get_travel()
			if piso.y < nivel_agua + 0.35 or piso.y > nivel_agua + 11.0: continue
			if not ilha.piso_exposto(piso, 0.26): continue
			var pontos := _apoio_encosta(piso, 0.65) + _apoio_encosta(piso, 1.2)
			var nota := pontos - distancia * 0.65 - absf(angulo) * 2.0
			if nota <= melhor: continue
			# Testar o trajeto da cápsula por cima da quina, recuando
			# até a face externa se houver uma saliência sobre a cabeça.
			for recuo: float in [0.0, 0.25, 0.55, 0.95, 1.45, 2.0]:
				var afastar := -dentro * recuo
				if recuo > 0.0 and test_move(global_transform, afastar): break
				var base := global_transform.translated(afastar)
				var sobe := Vector3.UP * (piso.y + 0.10 - base.origin.y)
				if test_move(base, sobe): continue
				var cume := base.translated(sobe)
				var avanco := piso + Vector3.UP * 0.10 - cume.origin
				if test_move(cume, avanco): continue
				melhor = nota
				direcao = dir
				alvo = piso
				_trajeto.assign([base.origin, cume.origin, piso + Vector3.UP * 0.10])
				break
			if melhor > 14.0: break
		if melhor > 14.0: break
	if _trajeto.is_empty(): return false
	_acompanhar_rocha()
	_normal_parede = -direcao
	_quina = alvo
	velocity = Vector3.ZERO
	_definir_estado(Estado.ESCALANDO)
	# Soltar o contato anterior no raso antes de iniciar a subida.
	velocity = Vector3.UP * 0.1
	move_and_slide()
	velocity = Vector3.ZERO
	return true


# Aproximar a escalada do perfil da rocha mantendo folga para o corpo.
# Cada avan?o s? entra quando a coluna acima tamb?m est? desimpedida.
func _acompanhar_rocha() -> void:
	var base: Vector3 = _trajeto[0]
	var topo: Vector3 = _trajeto[1]
	var fim: Vector3 = _trajeto[2]
	var ponto := base
	var contato := KinematicCollision3D.new()
	_trajeto.assign([base])
	while ponto.y < topo.y - 0.25:
		ponto.y += 0.22
		var de := Transform3D(global_basis, ponto)
		var avanco := (fim - ponto).slide(Vector3.UP)
		if test_move(de, avanco, contato):
			avanco = contato.get_travel()
		var distancia := maxf(0.0, avanco.length() - 0.06)
		avanco = avanco.normalized() * minf(distancia, 0.25)
		var vertical := Vector3.UP * (topo.y - ponto.y)
		var proximo := de.translated(avanco)
		if not test_move(proximo, vertical) and not test_move(proximo.translated(vertical), fim - ponto - vertical - avanco):
			if not test_move(Transform3D(global_basis, _trajeto.back()), ponto + avanco - _trajeto.back()):
				ponto += avanco
		_trajeto.append(ponto)
	_trajeto.append(Vector3(ponto.x, topo.y, ponto.z))
	_trajeto.append(fim)


func _seguir_encosta(delta: float) -> void:
	_virar_para(-_normal_parede, delta)
	var proximo: Vector3 = _trajeto.front()
	var passo := global_position.move_toward(proximo, minf(velocidade_escalar * delta, 0.20))
	velocity = (passo - global_position) / delta
	global_position = passo
	if not passo.is_equal_approx(proximo): return
	_trajeto.pop_front()
	if not _trajeto.is_empty(): return
	velocity = Vector3.DOWN * (0.15 / delta)
	move_and_slide()
	velocity = Vector3.ZERO
	_passada_segura = 1.5
	_origem_passada = global_position
	_definir_estado(Estado.PARADO if is_on_floor() else Estado.CAINDO)


func _apoio_encosta(centro: Vector3, alcance: float) -> int:
	var apoio := 0
	var raio := PhysicsRayQueryParameters3D.create(centro, centro, collision_mask, [get_rid()])
	for i in 8:
		var ponto := centro + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 8.0) * alcance
		raio.from = ponto + Vector3.UP * 0.5
		raio.to = ponto - Vector3.UP * 0.5
		var hit := get_world_3d().direct_space_state.intersect_ray(raio)
		if hit and hit.normal.y >= cos(floor_max_angle): apoio += 1
	return apoio


## Sob o deque não há altura para içar. Depois da tentativa normal,
## nade até a lateral e deixe a mesma verificação de margem decidir a subida.
func _sair_sob_pier(dir: Vector3, velocidade: float) -> Vector3:
	var x := position.x + 10.0
	if _empurra_borda < .25 or position.z < 5.0 or position.z > 19.85 or absf(x) > 1.9:
		_lado_pier = 0.0
		return dir
	if _lado_pier == 0.0:
		# Teto não impede atravessar o deque. Só ajudar contra uma parede.
		if not is_on_wall() or not get_parent().has_node("pier") or not test_move(global_transform, Vector3.UP * 2.0):
			return dir
		# Distância lateral até liberar o corpo (meio deque + raio).
		# O nado ainda pode estar acelerando ao tocar na rampa.
		var lado := signf(dir.x)
		var distancia := 1.45 + .24 - lado * x
		var lateral := maxf(absf(dir.x) * velocidade, lado * get_real_velocity().x)
		# Reservar o fim da travessia para içar e firmar os pés.
		if lateral * maxf(0.0, 5.35 - _empurra_borda) >= distancia:
			return dir
		_lado_pier = signf(dir.x) if absf(dir.x) > .35 else (1.0 if x >= 0.0 else -1.0)
	return Vector3.RIGHT * _lado_pier * dir.length()


func _processar_nado(
	delta: float,
	dir_mundo: Vector3,
	correndo_btn: bool,
	saltou_agora: bool,
	agiu_agora: bool
) -> void:
	var ilha := _ilha_proxima()
	if ilha and dir_mundo.length() > 0.2 and _planejar_subida(ilha, dir_mundo.normalized()):
		return
	if not ilha and _tentar_iniciar_escalada(dir_mundo, agiu_agora):
		return
	if not ilha:
		if _tentar_sair_da_agua(delta, dir_mundo, saltou_agora):
			_lado_pier = 0.0
			return

	var profundidade: float = nivel_agua - global_position.y
	if profundidade < profundidade_nado - 0.15 and not (ilha and dir_mundo.length() > 0.2):
		_definir_estado(Estado.PARADO if is_on_floor() else Estado.CAINDO)
		return

	var rapido: bool = correndo_btn and dir_mundo.length_squared() > 0.01 and folego > 0.0 and not _esgotado
	var vel_alvo: float = velocidade_nadar_rapido if rapido else velocidade_nadar
	if not ilha:
		dir_mundo = _sair_sob_pier(dir_mundo, vel_alvo)
	if rapido:
		folego = maxf(folego - gasto_folego_nadar * delta, 0.0)
		if folego <= 0.0:
			_esgotado = true
	elif dir_mundo.length_squared() < 0.01:
		_recuperar_folego(delta * 0.5)

	var vel_h := Vector3(velocity.x, 0.0, velocity.z)
	var alvo_h: Vector3 = dir_mundo * vel_alvo
	vel_h = vel_h.move_toward(alvo_h, aceleracao_agua * delta)
	velocity.x = vel_h.x
	velocity.z = vel_h.z
	if dir_mundo.length_squared() > 0.001:
		_virar_para(dir_mundo, delta)

	# Empuxo mantem o peito junto a superficie sem afundar
	var subida := clampf((nivel_agua - _nivel_anterior_nado) / maxf(delta, 0.0001), -velocidade_subida_agua, velocidade_subida_agua)
	_nivel_anterior_nado = nivel_agua
	var alvo_y := nivel_agua - profundidade_nado
	var vel_y_alvo := clampf(subida + (alvo_y - global_position.y) * empuxo_agua, -velocidade_subida_agua, velocidade_subida_agua)
	velocity.y = lerpf(velocity.y, vel_y_alvo, 1.0 - exp(-amortecimento_agua * delta))

	if saltou_agora and is_on_floor():
		velocity.y = velocidade_salto * 0.75
		_definir_estado(Estado.PULANDO)
		saltou.emit()

	# Escadas e rampas que entram na agua: sobe degrau a degrau
	if not ilha and dir_mundo.length() > 0.2 and _timer_degrau <= 0.0:
		_tentar_subir_degrau(delta, vel_h if vel_h.length() > 0.3 else dir_mundo)
	move_and_slide()


## Cais, pier e pedras: quem nada contra a margem (ou salta junto dela) sobe sozinho. Ninguem fica preso na agua.
func _tentar_sair_da_agua(delta: float, dir_mundo: Vector3, saltou_agora: bool) -> bool:
	if dir_mundo.length() < 0.2 and not saltou_agora:
		_empurra_borda = 0.0
		return false
	var dir: Vector3 = dir_mundo.normalized() if dir_mundo.length() >= 0.2 else direcao_frente()
	_empurra_borda += delta
	if _empurra_borda < 0.25 and not saltou_agora:
		return false
	# Em uma borda oblíqua o nado desliza ao longo da parede. Procurar
	# também ao alcance das duas mãos, sempre com caminho livre para o corpo.
	if _alcancar_margem(dir, saltou_agora):
		return true
	if saltou_agora or get_slide_collision_count() > 0:
		for angulo: float in [0.42, -0.42, 0.84, -0.84]:
			if _alcancar_margem(dir.rotated(Vector3.UP, angulo), saltou_agora):
				return true
	return false


func _alcancar_margem(dir: Vector3, saltou_agora: bool) -> bool:
	var espaco: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	for longe: float in [0.55, 0.85, 1.2]:
		var p: Vector3 = global_position + dir * longe
		var rq := PhysicsRayQueryParameters3D.create(Vector3(p.x, nivel_agua + ALTURA_MARGEM, p.z), Vector3(p.x, nivel_agua + 0.05, p.z), collision_mask, [get_rid()])
		var hit: Dictionary = espaco.intersect_ray(rq)
		if hit.is_empty() or (hit["normal"] as Vector3).y < cos(floor_max_angle):
			continue
		var topo: Vector3 = hit["position"] + Vector3.UP * 0.04
		# Nade até a distância de alcance da mão antes de se içar no cais.
		var origem:=Vector3(global_position.x,topo.y-.12,global_position.z)
		var face:=espaco.intersect_ray(PhysicsRayQueryParameters3D.create(origem,origem+dir*longe,collision_mask,[get_rid()]))
		if face and origem.distance_to(face.position)>.39 and not saltou_agora:continue
		var subida := Vector3.UP * (topo.y - global_position.y)
		if test_move(global_transform, subida) or test_move(global_transform.translated(subida), dir * longe):
			continue
		_empurra_borda = 0.0
		_saida_t = 0.0
		_saida_de = global_position
		_saida_para = topo
		_quina=Vector3(face.position.x,topo.y-.035,face.position.z) if face else topo
		velocity = Vector3.ZERO
		_definir_estado(Estado.PULANDO)
		saltou.emit()
		return true
	return false


func _subir_margem(delta: float) -> void:
	_saida_t = minf(_saida_t + delta / 0.55, 1.0)
	var sobe: float = smoothstep(0.0, 0.7, _saida_t)
	var anda: float = smoothstep(0.55, 1.0, _saida_t)
	global_position = Vector3(lerpf(_saida_de.x, _saida_para.x, anda), lerpf(_saida_de.y, _saida_para.y, sobe), lerpf(_saida_de.z, _saida_para.z, anda))
	if _saida_t >= 1.0:
		_saida_t = -1.0
		_definir_estado(Estado.CAINDO)


func _tentar_iniciar_escalada(dir_mundo: Vector3, agiu_agora: bool) -> bool:
	if folego <= 0.0 or _esgotado or _cooldown_escalar > 0.0:
		return false
	var dir_sonda: Vector3 = dir_mundo.normalized() if dir_mundo.length_squared() > 0.01 else direcao_frente()
	var hit: Dictionary = _sondar_parede(dir_sonda, distancia_parede)
	if hit.is_empty():
		return false
	var col: Object = hit["collider"]
	if not (col is Node and (col as Node).is_in_group(&"escalavel")):
		return false
	var normal: Vector3 = hit["normal"]
	if absf(normal.y) >= 0.5:
		return false
	var empurrando: bool = dir_mundo.length() > 0.2 and dir_mundo.normalized().dot(-normal) > 0.35
	if not empurrando and not agiu_agora:
		return false

	_normal_parede = normal.normalized()
	velocity = Vector3.ZERO
	_definir_estado(Estado.ESCALANDO)
	return true


func _processar_escalada(
	delta: float,
	entrada: Vector2,
	saltou_agora: bool,
	agiu_agora: bool
) -> void:
	var hit: Dictionary = _sondar_parede(-_normal_parede, distancia_parede + 0.25)
	if hit.is_empty():
		_cooldown_escalar = 0.25
		if -entrada.y > 0.1:
			if _buscar_topo():return
			velocity = -_normal_parede * 2.5 + Vector3.UP * (velocidade_salto * 0.6)
			_definir_estado(Estado.PULANDO)
		else:
			_definir_estado(Estado.CAINDO)
		return

	var col: Object = hit["collider"]
	var normal: Vector3 = hit["normal"]
	if not (col is Node and (col as Node).is_in_group(&"escalavel")) or absf(normal.y) >= 0.65:
		_cooldown_escalar = 0.25
		_definir_estado(Estado.CAINDO)
		return
	_normal_parede = normal.normalized()

	if saltou_agora:
		velocity = _normal_parede * 4.5 + Vector3.UP * (velocidade_salto * 0.8)
		_timer_pedido_salto=0.
		_timer_borda=0.
		_cortou_salto=false
		_cooldown_escalar = 0.25
		_definir_estado(Estado.PULANDO)
		saltou.emit()
		move_and_slide()
		return

	if agiu_agora or (is_on_floor() and entrada.y > 0.25):
		_cooldown_escalar = 0.25
		_definir_estado(Estado.PARADO if is_on_floor() else Estado.CAINDO)
		return

	var cima: Vector3 = (Vector3.UP - _normal_parede * Vector3.UP.dot(_normal_parede)).normalized()
	var direita: Vector3 = cima.cross(_normal_parede).normalized()
	var mov: Vector3 = direita * entrada.x + cima * (-entrada.y)
	if mov.length() > 1.0:
		mov = mov.normalized()

	velocity = mov * velocidade_escalar - _normal_parede * 1.5
	_virar_para(-_normal_parede, delta)

	var taxa_gasto: float = gasto_folego_escalar if entrada.length() > 0.1 else gasto_folego_segurar
	folego = maxf(folego - taxa_gasto * delta, 0.0)
	if folego <= 0.0:
		_esgotado = true
		_cooldown_escalar = 0.5
		velocity = _normal_parede * 2.0 + Vector3.DOWN * 1.0
		_definir_estado(Estado.CAINDO)
		return

	move_and_slide()


func _buscar_topo()->bool:
	var frente:=(-_normal_parede).slide(Vector3.UP).normalized()
	var alvo:=global_position+frente*.56
	var raio:=PhysicsRayQueryParameters3D.create(alvo+Vector3.UP*(altura_peito+.38),alvo,collision_mask,[get_rid()])
	var hit:=get_world_3d().direct_space_state.intersect_ray(raio)
	if hit.is_empty() or hit.normal.y<cos(floor_max_angle):return false
	var subida:Vector3=Vector3.UP*(hit.position.y-global_position.y+.035)
	var livre:=global_transform.translated(-frente*.015)
	if test_move(livre,subida) or test_move(livre.translated(subida),frente*.575):return false
	SomDaCena.tocar("borda",global_position)
	_topo_de=global_position
	_topo_para=global_position+subida+frente*.56
	_quina=global_position+subida+frente*.24-Vector3.UP*.035
	_topo_t=0.
	velocity=Vector3.ZERO
	return true

func _transpor(dt:float):
	_topo_t=minf(1.,_topo_t+dt/.5)
	var sobe:=smoothstep(0.,.68,_topo_t)
	var anda:=smoothstep(.52,1.,_topo_t)
	global_position=_topo_de.lerp(_topo_para,anda)
	global_position.y=lerpf(_topo_de.y,_topo_para.y,sobe)
	if _topo_t>=1.:
		_topo_t=-1.
		_cooldown_escalar=.2
		velocity=Vector3.DOWN
		move_and_slide()
		_definir_estado(Estado.PARADO if is_on_floor() else Estado.CAINDO)

func _tentar_subir_degrau(delta: float, vel_h: Vector3) -> void:
	var dir_h: Vector3 = vel_h.normalized()
	var passo_h: Vector3 = dir_h * maxf(vel_h.length() * delta, 0.04)
	var col_frente := _contato_degrau
	if not test_move(global_transform, passo_h, col_frente):
		return
	if col_frente.get_normal().y >= cos(floor_max_angle) - 0.01:
		return

	var ganho_y := _altura_do_degrau(col_frente.get_position(), dir_h)
	if ganho_y <= 0.0:
		return
	var subida := Vector3.UP * (ganho_y + 0.01)
	if test_move(global_transform, subida):
		return
	if test_move(global_transform.translated(subida), passo_h):
		return

	global_position.y += subida.y
	velocity.y = maxf(velocity.y, 0.0)
	_timer_degrau = 0.1


func _altura_do_degrau(impacto: Vector3, dir_h: Vector3) -> float:
	# A corrida e a decisão de frear usam o mesmo topo e o mesmo limite.
	var ponto_topo := Vector3(impacto.x, global_position.y, impacto.z) + dir_h * 0.05
	var espaco: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var rq := PhysicsRayQueryParameters3D.create(
		ponto_topo + Vector3.UP * (altura_degrau + 0.05),
		ponto_topo - Vector3.UP * 0.05
	)
	rq.exclude = [get_rid()]
	rq.collision_mask = collision_mask
	rq.hit_from_inside = true
	var hit: Dictionary = espaco.intersect_ray(rq)
	if hit.is_empty():
		return 0.0

	var norm_topo: Vector3 = hit["normal"]
	if norm_topo.y < cos(floor_max_angle) - 0.01:
		return 0.0
	var pos_topo: Vector3 = hit["position"]
	var ganho_y: float = pos_topo.y - global_position.y
	if ganho_y <= 0.01 or ganho_y > altura_degrau + 0.01:
		return 0.0
	return ganho_y


func _sondar_parede(direcao: Vector3, distancia: float) -> Dictionary:
	var espaco: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var origem: Vector3 = global_position + Vector3.UP * altura_peito
	var rq := PhysicsRayQueryParameters3D.create(origem, origem + direcao * distancia)
	rq.exclude = [get_rid()]
	rq.collision_mask = collision_mask
	return espaco.intersect_ray(rq)


func _entrada_para_mundo(entrada: Vector2) -> Vector3:
	if entrada.length_squared() < 0.0001:
		return Vector3.ZERO
	var cam: Node3D = referencia_camera
	if cam == null and get_viewport() != null:
		cam = get_viewport().get_camera_3d()

	var frente := Vector3.FORWARD
	var direita := Vector3.RIGHT
	if cam != null:
		var f := Vector3(-cam.global_basis.z.x, 0.0, -cam.global_basis.z.z)
		var d := Vector3(cam.global_basis.x.x, 0.0, cam.global_basis.x.z)
		if f.length_squared() > 0.001 and d.length_squared() > 0.001:
			frente = f.normalized()
			direita = d.normalized()

	var dir: Vector3 = direita * entrada.x - frente * entrada.y
	if dir.length() > 1.0:
		dir = dir.normalized()
	return dir


func _recuperar_folego(delta: float) -> void:
	folego = minf(folego + recuperacao_folego * delta, folego_maximo)
	if _esgotado and folego >= folego_maximo * 0.2:
		_esgotado = false


func _definir_estado(novo: Estado) -> void:
	if novo in [Estado.ESCALANDO, Estado.NADANDO, Estado.PLANANDO]:
		_parede_rolo = null
		if novo != Estado.PLANANDO: _pode_duplo = false
		_resta_duplo = 0.0
		rolando = false
		_resta_rolar = 0.0
	if estado == novo:
		return
	if not Engine.is_editor_hint() and is_inside_tree():
		if novo == Estado.PLANANDO: SomDaCena.tocar("planar",global_position)
		elif estado == Estado.PLANANDO: SomDaCena.tocar("recolher",global_position)
		elif novo == Estado.ESCALANDO: SomDaCena.tocar("escalar",global_position)
		elif novo == Estado.NADANDO: SomDaCena.tocar("mergulhar",global_position)
		elif estado == Estado.NADANDO: SomDaCena.tocar("emergir",global_position)
	estado = novo
	if novo == Estado.NADANDO:
		_nivel_anterior_nado = nivel_agua
	mudou_estado.emit(novo)
