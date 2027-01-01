class_name Barco
extends CharacterBody3D

const _Entradas := preload("res://player/input_actions.gd")
const _Jogador := preload("res://player/player.gd")
const _Vento := preload("res://sailing/boat/wind.gd")

enum PosicaoVela {
	RECOLHIDA = 0,
	MEIA = 1,
	CHEIA = 2,
}

signal mudou_vela(posicao: int)
signal embarcou(ocupante: Node3D)
signal desembarcou(ocupante: Node3D)

@export_group("Vela e Vento")
@export var velocidade_maxima: float = 10.5
@export var velocidade_re: float = 2.8
@export var fator_meia_vela: float = 0.58
@export_range(0.15, 0.8, 0.05) var fator_contra_vento: float = 0.35
@export var forca_vento_referencia: float = 8.0
@export var aceleracao_vela: float = 3.6
@export var arrasto_agua: float = 1.1
@export var tempo_repetir_vela: float = 0.45

@export_group("Leme e Inclinacao")
@export var velocidade_leme: float = 4.5
@export var velocidade_giro_max: float = 1.35
@export var inclinacao_curva_graus: float = 10.0
@export var arfagem_max_graus: float = 20.0
@export var adernamento_max_graus: float = 24.0
@export var suavizacao_inclinacao: float = 6.0

@export_group("Flutuacao e Praia")
@export var comprimento_flutuacao: float = 2.8
@export var largura_flutuacao: float = 1.4
@export var deslocamento_flutuacao: float = 0.0
@export var velocidade_vertical_max: float = 5.0
@export var arrasto_praia: float = 8.5
@export var altura_max_encalhe: float = 0.35

@export_group("Embarque e Referencias")
@export var distancia_embarque: float = 3.2
@export var altura_assento: float = 0.35
@export var distancia_desembarque: float = 1.6
@export var deslocamento_alvo_camera: Vector3 = Vector3(0.0, 1.5, 0.0)
@export var controle_direto: bool = false
@export var vento: Node
@export var jogador_padrao: Node3D

var altura_mar: Callable = _altura_mar_padrao
var posicao_vela: int = PosicaoVela.RECOLHIDA
var leme: float = 0.0
var velocidade_plana: float = 0.0
var encalhado: bool = false
var piloto: Node3D = null
## Na historia ninguem salta para a agua por engano: `agir` serve para outras coisas
var preso_a_bordo: bool = false
## Com o mapa aberto o barco segue sozinho o rumo que levava
var maos_ocupadas: bool = false
var alvo_camera: Node3D
var casco: Node3D

var _tempo: float = 0.0
var _guinada: float = 0.0
var _arfagem: float = 0.0
var _adernamento: float = 0.0
var _vel_balanco := Vector2.ZERO
var _abertura := 0.0
var _pano_usado := 0.0
var _lado_vela := 1.0
var _barriga := 0.15
var _pano: MeshInstance3D
var _base_pano := Basis.IDENTITY
var _frente_antes: bool = false
var _tras_antes: bool = false
var _agir_antes: bool = false
var _timer_segura_frente: float = 0.0
var _timer_segura_tras: float = 0.0

var _piloto_processo: bool = true
var _piloto_camada: int = 1
var _piloto_mascara: int = 1


func _ready() -> void:
	_Entradas.garantir_acoes()
	rotation_order = EULER_ORDER_YXZ
	floor_max_angle = deg_to_rad(50.0)
	_guinada = rotation.y

	casco = get_node_or_null("Casco") as Node3D
	if casco == null:
		casco = Node3D.new()
		casco.name = "Casco"
		add_child(casco)

	alvo_camera = get_node_or_null("AlvoCamera") as Node3D
	if alvo_camera == null:
		alvo_camera = Node3D.new()
		alvo_camera.name = "AlvoCamera"
		alvo_camera.position = deslocamento_alvo_camera
		add_child(alvo_camera)

	# O modelo entra em Casco depois do _ready na história.
	_ligar_vela.call_deferred()


func _ligar_vela() -> void:
	_pano = casco.find_child("Velame", true, false) as MeshInstance3D
	if not _pano:
		_pano = casco.find_child("VelaProa", true, false) as MeshInstance3D
	if _pano:
		_base_pano = _pano.basis
		if _pano.name == &"Velame" and _pano.mesh:
			_iluminar_pano()


# Na vela pequena cada retalho tem quatro vértices próprios. Quando a vela
# muda de bordo, uma normal por retalho faz a luz atravessar a curva aos
# saltos. Só na instância em uso, iluminar as costuras com as normais médias.
func _iluminar_pano() -> void:
	var original := _pano.material_override as ShaderMaterial
	if not original or original.shader != preload("res://world/village/sail.gdshader"): return
	var dados := _pano.mesh.surface_get_arrays(0)
	var pontos: PackedVector3Array = dados[Mesh.ARRAY_VERTEX]
	var normais: PackedVector3Array = dados[Mesh.ARRAY_NORMAL]
	var somas: Dictionary[Vector3, Vector3] = {}
	for i in pontos.size():
		somas[pontos[i]] = somas.get(pontos[i], Vector3.ZERO) + normais[i]
	# A tabela é criada uma vez. Mantém a malha, o pigmento e o movimento
	# do tecido originais, inclusive as cores diferentes nas bainhas.
	var tabela := Image.create_empty(pontos.size(), 1, false, Image.FORMAT_RGBAH)
	for i in pontos.size():
		var n := somas[pontos[i]].normalized()
		tabela.set_pixel(i, 0, Color(n.x, n.y, n.z, 1))
	var fonte := original.shader.code.replace("\"pigment.gdshaderinc\"", "\"res://world/village/pigment.gdshaderinc\"")
	var luz := Shader.new()
	luz.code = fonte.replace("void vertex(){", """
uniform sampler2D normais_pano : filter_nearest, repeat_disable;
void vertex(){
	NORMAL = texelFetch(normais_pano, ivec2(VERTEX_ID, 0), 0).xyz;
""")
	var tecido := ShaderMaterial.new()
	tecido.shader = luz
	tecido.set_shader_parameter("tintas", original.get_shader_parameter("tintas"))
	tecido.set_shader_parameter("normais_pano", ImageTexture.create_from_image(tabela))
	_pano.material_override = tecido


func ocupado() -> bool:
	return piloto != null


func subir_vela() -> void:
	definir_vela(posicao_vela + 1)


func descer_vela() -> void:
	definir_vela(posicao_vela - 1)


func definir_vela(nova_pos: int) -> void:
	var limitada: int = clampi(nova_pos, PosicaoVela.RECOLHIDA, PosicaoVela.CHEIA)
	if limitada == posicao_vela:
		return
	if is_inside_tree(): SomDaCena.tocar("vela_subir" if limitada > posicao_vela else "vela_baixar",global_position)
	posicao_vela = limitada
	mudou_vela.emit(posicao_vela)


func embarcar(candidato: Node3D) -> bool:
	if candidato == null or piloto != null:
		return false
	piloto = candidato
	_piloto_processo = piloto.is_physics_processing()
	piloto.set_physics_process(false)
	if piloto is PhysicsBody3D:
		var pb := piloto as PhysicsBody3D
		_piloto_camada = pb.collision_layer
		_piloto_mascara = pb.collision_mask
		pb.collision_layer = 0
		pb.collision_mask = 0
	if piloto is CharacterBody3D:
		(piloto as CharacterBody3D).velocity = Vector3.ZERO
	piloto.set_meta(&"no_barco", true)
	_posicionar_piloto()
	piloto.reset_physics_interpolation()
	SomDaCena.tocar("embarcar",global_position); embarcou.emit(piloto)
	return true


func desembarcar() -> void:
	if piloto == null:
		return
	if not controle_direto:
		SomDaCena.camada("barco_agua",0.)
		SomDaCena.camada("vela_vento",0.)
	var ocupante: Node3D = piloto
	piloto = null
	ocupante.set_meta(&"no_barco", false)
	if ocupante is PhysicsBody3D:
		var pb := ocupante as PhysicsBody3D
		pb.collision_layer = _piloto_camada
		pb.collision_mask = _piloto_mascara
	ocupante.global_position = _ponto_desembarque()
	if ocupante is CharacterBody3D:
		(ocupante as CharacterBody3D).velocity = Vector3.ZERO
	ocupante.set_physics_process(_piloto_processo)
	ocupante.reset_physics_interpolation()
	SomDaCena.tocar("desembarcar",global_position); desembarcou.emit(ocupante)


func direcao_frente() -> Vector3:
	return Vector3(-sin(_guinada), 0.0, -cos(_guinada))


var _virando := false
func _physics_process(delta: float) -> void:
	if (piloto != null or controle_direto) and SomDaCena.instancia and SomDaCena.instancia.alvo.has("mar_aberto_loop") and is_visible_in_tree():
		SomDaCena.camada("barco_agua",clampf(absf(velocidade_plana)/10.,0.,.72))
		SomDaCena.camada("vela_vento",_fracao_vela()*.55)
		if not _virando and absf(leme) > .6: SomDaCena.tocar("leme",global_position,-5.)
		_virando = absf(leme) > .3
	_tempo += delta
	_processar_embarque()

	var ativo: bool = piloto != null or controle_direto
	var entrada: Vector2 = Vector2.ZERO
	var re_ativa: bool = false
	if ativo and not maos_ocupadas:
		entrada = Input.get_vector(
			&"mover_esquerda", &"mover_direita", &"mover_frente", &"mover_tras"
		)
		re_ativa = _processar_entrada_vela(delta, entrada)

	# Na manobra dá para apontar mesmo parado. Em cruzeiro, um toque corrige pouco.
	var vel_h := Vector3(velocity.x, 0.0, velocity.z)
	var marcha := clampf(vel_h.length() / maxf(velocidade_maxima, 0.1), 0.0, 1.0)
	# O comando da vela não deve encurtar o curso do leme (W+D, por exemplo).
	var comando := Input.get_axis(&"mover_esquerda", &"mover_direita") if ativo and not maos_ocupadas else 0.0
	var retorno := 1.0 + 0.5 * marcha if is_zero_approx(comando) or leme * comando < 0.0 else 1.0
	leme = move_toward(leme, comando, velocidade_leme * retorno * delta)
	var giro := -leme * velocidade_giro_max * lerpf(1.0, 0.64, smoothstep(0.12, 1.0, marcha))
	_guinada += giro * delta
	# A quilha acompanha a guinada sem gastar a aceleração da vela nem criar embalo.
	if not encalhado:
		vel_h = vel_h.rotated(Vector3.UP, giro * delta * 0.86)

	var frente: Vector3 = direcao_frente()
	var direita := Vector3(-frente.z, 0.0, frente.x)

	# Uma leitura alimenta a forma do pano, o impulso e a velocidade sustentável.
	var fonte := _obter_vento()
	var ar := fonte.vetor() if fonte else Vector3.RIGHT * forca_vento_referencia
	var impulso := _encher_vela(delta, ar, frente, direita)
	# Contra o vento anda devagar, mas anda sempre.
	var vel_desejada: Vector3 = Vector3.ZERO
	if re_ativa:
		vel_desejada = -frente * velocidade_re
	elif posicao_vela > PosicaoVela.RECOLHIDA:
		var vel_vela: float = _calcular_velocidade_vela(frente, ar)
		vel_desejada = frente * vel_vela

	# Encalhe suave na praia sem prender
	var nivel_local := _amostrar_mar(global_position)
	var taxa_h: float = aceleracao_vela if vel_desejada.length_squared() > 0.01 else arrasto_agua
	if not encalhado and not is_on_wall() and not re_ativa:
		var falta := clampf((vel_desejada.length() - vel_h.length()) / maxf(velocidade_maxima, 0.1), 0.0, 1.0)
		taxa_h += impulso * falta
	if encalhado:
		var normal_chao: Vector3 = get_floor_normal()
		var dir_agua := Vector3(normal_chao.x, 0.0, normal_chao.z)
		var subindo_praia: bool = false
		if dir_agua.length_squared() > 0.001:
			subindo_praia = vel_desejada.dot(dir_agua.normalized()) < -0.1
		elif not re_ativa and global_position.y > nivel_local + altura_max_encalhe:
			subindo_praia = true

		if subindo_praia:
			var sobre: float = maxf(global_position.y - nivel_local, 0.0)
			var fator_praia: float = clampf(1.0 - sobre / maxf(altura_max_encalhe, 0.05), 0.0, 1.0)
			vel_desejada *= fator_praia
			taxa_h = arrasto_praia
		elif re_ativa or vel_desejada.length_squared() > 0.01:
			# Empurrao leve de volta para a agua ao dar re ou apontar para o mar
			if dir_agua.length_squared() > 0.001:
				vel_desejada += dir_agua.normalized() * 1.2

	# Mantem inercia com alinhamento progressivo a proa
	if is_on_wall():
		var normal := get_wall_normal()
		normal.y = 0.0
		normal = normal.normalized()
		# Ao raspar o cais, conserva o movimento paralelo e libera a saída de ré.
		vel_desejada -= normal * minf(0.0, vel_desejada.dot(normal))
		if vel_desejada.dot(normal) > 0.1:
			taxa_h = maxf(taxa_h, arrasto_praia)
	vel_h = vel_h.move_toward(vel_desejada, taxa_h * delta)
	velocity.x = vel_h.x
	velocity.z = vel_h.z

	# A referência é a linha d'água no centro ao final deste passo. O peso vem
	# da rotação, sem somar um segundo atraso ao deslocamento vertical da onda.
	var alvo_y := _amostrar_mar(global_position + vel_h * delta) + deslocamento_flutuacao
	var distancia := alvo_y - global_position.y
	if encalhado and distancia < -0.05:
		velocity.y = minf(velocity.y, -1.5)
	else:
		velocity.y = clampf(distancia / maxf(delta, 0.0001), -velocidade_vertical_max, velocidade_vertical_max)
	move_and_slide()

	encalhado = is_on_floor() and global_position.y >= nivel_local - 0.15
	velocidade_plana = Vector2(velocity.x, velocity.z).length()

	# Inclinacao com ondas + curva, sempre limitada para nunca virar
	var proa := frente * (comprimento_flutuacao * 0.5)
	var bordo := direita * (largura_flutuacao * 0.5)
	var h_pe := _amostrar_mar(global_position + proa - bordo)
	var h_pd := _amostrar_mar(global_position + proa + bordo)
	var h_re := _amostrar_mar(global_position - proa - bordo)
	var h_rd := _amostrar_mar(global_position - proa + bordo)
	var h_proa: float = (h_pe + h_pd) * 0.5
	var h_popa: float = (h_re + h_rd) * 0.5
	var h_esq: float = (h_pe + h_re) * 0.5
	var h_dir: float = (h_pd + h_rd) * 0.5
	var arfagem_alvo: float = atan2(h_proa - h_popa, maxf(comprimento_flutuacao, 0.1))
	var adernamento_alvo := atan2(h_dir - h_esq, maxf(largura_flutuacao, 0.1))
	var avanco := clampf(velocity.dot(frente) / maxf(velocidade_maxima, 0.1), -1.0, 1.0)
	var curva := giro / maxf(velocidade_giro_max, 0.1) * avanco * deg_to_rad(inclinacao_curva_graus)
	var vento_lateral := ar.dot(direita) / maxf(forca_vento_referencia, 0.1)
	var pressao := -deg_to_rad(1.6) * vento_lateral * _abertura
	var porte := smoothstep(4.2, 7.5, comprimento_flutuacao)
	var resposta := lerpf(0.90, 1.0, absf(avanco)) * lerpf(1.0, 0.68, porte)
	var alvo := Vector2(arfagem_alvo, adernamento_alvo + pressao) * resposta
	alvo.y += curva
	_balancar(delta, alvo, porte)
	rotation = Vector3(_arfagem, _guinada, _adernamento)

	if piloto != null:
		_posicionar_piloto()


# Mola subamortecida. Os subpassos mantêm a resposta quando muda a taxa de física.
func _balancar(dt: float, alvo: Vector2, porte: float) -> void:
	var limite := Vector2(deg_to_rad(arfagem_max_graus), deg_to_rad(adernamento_max_graus))
	alvo = alvo.clamp(-limite, limite)
	var angulo := Vector2(_arfagem, _adernamento)
	var omega := clampf(suavizacao_inclinacao, 0.1, 15.0) * lerpf(1.85, 1.42, porte)
	var passos := maxi(1, ceili(dt * 90.0))
	var h := dt / passos
	for i in passos:
		_vel_balanco += ((alvo - angulo) * (omega * omega) - _vel_balanco * (1.22 * omega)) * h
		angulo += _vel_balanco * h
		for eixo in 2:
			if absf(angulo[eixo]) > limite[eixo]:
				angulo[eixo] = signf(angulo[eixo]) * limite[eixo]
				_vel_balanco[eixo] = 0.0
	_arfagem = angulo.x
	_adernamento = angulo.y


func _processar_entrada_vela(delta: float, entrada: Vector2) -> bool:
	var frente_agora: bool = entrada.y < -0.5
	var tras_agora: bool = entrada.y > 0.5

	if frente_agora and not _frente_antes:
		subir_vela()
		_timer_segura_frente = 0.0
	elif frente_agora:
		_timer_segura_frente += delta
		if _timer_segura_frente >= tempo_repetir_vela:
			_timer_segura_frente = 0.0
			subir_vela()
	else:
		_timer_segura_frente = 0.0

	if tras_agora and not _tras_antes:
		descer_vela()
		_timer_segura_tras = 0.0
	elif tras_agora:
		_timer_segura_tras += delta
		if _timer_segura_tras >= tempo_repetir_vela and posicao_vela > PosicaoVela.RECOLHIDA:
			_timer_segura_tras = 0.0
			descer_vela()
	else:
		_timer_segura_tras = 0.0

	_frente_antes = frente_agora
	_tras_antes = tras_agora
	return tras_agora and posicao_vela == PosicaoVela.RECOLHIDA


func _encher_vela(dt: float, ar: Vector3, frente: Vector3, direita: Vector3) -> float:
	var forca := ar.length()
	var carga := clampf(forca / maxf(forca_vento_referencia, 0.1), 0.0, 1.3)
	var traves := ar.dot(direita) / maxf(forca, 0.1)
	# Faixa morta para a vela não bater de um lado para outro com vento de popa.
	if absf(traves) > 0.16 and carga > 0.05:
		_lado_vela = signf(traves)
	_abertura = move_toward(_abertura, _fracao_vela(), dt * 2.4)
	var novo := maxf(_abertura - _pano_usado, 0.0)
	_pano_usado += novo
	if is_zero_approx(_abertura):
		_pano_usado = move_toward(_pano_usado, 0.0, dt * arrasto_agua / 2.5)
	var favor := clampf(0.5 + 0.5 * ar.dot(frente) / maxf(forca, 0.1), 0.0, 1.0)
	var tensao := _abertura * carga * (0.25 + 0.50 * favor + 0.35 * absf(traves))
	var alvo := _lado_vela * (0.14 + 0.94 * tensao)
	var antes := _barriga
	_barriga = lerpf(_barriga, alvo, 1.0 - exp(-10.0 * dt))
	# Nos dois veleiros a barriga está no Z local. Costuras e verga ficam no plano XY.
	if is_instance_valid(_pano):
		var z := maxf(absf(_barriga), 0.025) * (1.0 if _barriga >= 0.0 else -1.0)
		_pano.basis = _base_pano * Basis.from_scale(Vector3(1, 1, z))
		if antes * z <= 0.0:
			_pano.reset_physics_interpolation()
	# Apenas o pano que acabou de abrir dá impulso. Uma rajada não rearma a largada.
	return novo / maxf(dt, 0.0001) * carga * favor * 1.85


func _fracao_vela() -> float:
	if posicao_vela == PosicaoVela.RECOLHIDA:
		return 0.0
	return fator_meia_vela if posicao_vela == PosicaoVela.MEIA else 1.0


func _calcular_velocidade_vela(frente: Vector3, ar: Vector3) -> float:
	var mult_vela := _fracao_vela()
	var forca_vento := ar.length()
	var alinhamento := frente.dot(ar.normalized())
	var t_alinhamento: float = clampf((alinhamento + 1.0) * 0.5, 0.0, 1.0)
	var mult_direcao: float = lerpf(fator_contra_vento, 1.0, pow(t_alinhamento, 0.65))
	var mult_forca: float = clampf(forca_vento / maxf(forca_vento_referencia, 0.1), 0.4, 1.3)
	return velocidade_maxima * mult_vela * mult_direcao * mult_forca


func _obter_vento() -> _Vento:
	if vento is _Vento:
		return vento as _Vento
	if get_tree() != null:
		return get_tree().get_first_node_in_group(&"vento") as _Vento
	return null


func _amostrar_mar(pos: Vector3) -> float:
	if altura_mar.is_valid():
		return float(altura_mar.call(pos, _tempo))
	return 0.0


func _altura_mar_padrao(pos: Vector3, tempo: float) -> float:
	return _Vento.altura_onda(Vector2(pos.x, pos.z), tempo)


func _processar_embarque() -> void:
	var agir_segurado: bool = Input.is_action_pressed(&"agir")
	var agiu_agora: bool = not _agir_antes and (agir_segurado or Input.is_action_just_pressed(&"agir"))
	_agir_antes = agir_segurado
	if not agiu_agora or preso_a_bordo:
		return
	if piloto != null:
		desembarcar()
		return
	var candidato: Node3D = _encontrar_jogador_proximo()
	if candidato != null and candidato.global_position.distance_to(global_position) <= distancia_embarque:
		embarcar(candidato)


func _encontrar_jogador_proximo() -> Node3D:
	if jogador_padrao != null:
		return jogador_padrao
	if get_tree() != null:
		var do_grupo := get_tree().get_first_node_in_group(&"jogador") as Node3D
		if do_grupo != null:
			return do_grupo
	var pai: Node = get_parent()
	if pai != null:
		for filho: Node in pai.get_children():
			if filho is _Jogador:
				return filho as Node3D
	return null


func _posicionar_piloto() -> void:
	if piloto == null:
		return
	piloto.global_position = to_global(Vector3(0.0, altura_assento, 0.2))
	if piloto is _Jogador:
		var j := piloto as _Jogador
		j.angulo_frente = _guinada
		if j.corpo != null:
			j.corpo.rotation.y = _guinada


func _ponto_desembarque() -> Vector3:
	var frente: Vector3 = direcao_frente()
	var direita := Vector3(-frente.z, 0.0, frente.x)
	var candidatos: Array[Vector3] = [
		global_position + direita * distancia_desembarque + Vector3.UP * 0.4,
		global_position - direita * distancia_desembarque + Vector3.UP * 0.4,
		global_position - frente * distancia_desembarque + Vector3.UP * 0.4,
		global_position + Vector3.UP * 1.2,
	]
	var espaco: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	for cand: Vector3 in candidatos:
		var rq := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.8, cand)
		rq.exclude = [get_rid()]
		rq.collision_mask = collision_mask
		if espaco.intersect_ray(rq).is_empty():
			return cand
	return candidatos[3]
