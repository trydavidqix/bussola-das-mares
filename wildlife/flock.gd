class_name Bando
extends Node3D
## Bandos de gaivotas (40) e passarinhos da vila (60) no porto da Bussola das Mares.
## Regras de bando (juntar, alinhar, afastar, pousar, levantar com susto, desviar de perigo)
## adaptadas de blood-benchmark-crows (MIT License, Copyright (c) 2026 Eri Dervishi).
## Passo fixo (60 Hz), percepcao em 4 fatias (15 Hz) com integracao leve a 60 Hz,
## dados planos SoA em PackedFloat32Array (zero alocacoes / zero Callable no ciclo quente)
## e 2 MultiMeshInstance3D (upload em lote via MultiMesh.buffer, 2 chamadas de desenho).

const SHADER_AVE: Shader = preload("res://wildlife/bird.gdshader")

const ESPECIE_GAIVOTA: int = 0
const ESPECIE_PASSARINHO: int = 1

const ESTADO_VOANDO: int = 0
const ESTADO_POUSANDO: int = 1
const ESTADO_POUSADA: int = 2

const QTD_GAIVOTAS: int = 40
const QTD_PASSARINHOS: int = 60
const TOTAL_AVES: int = QTD_GAIVOTAS + QTD_PASSARINHOS

const DT_FIXO: float = 1.0 / 60.0
const CELULA_TAM: float = 6.0
const INV_CELULA: float = 1.0 / CELULA_TAM
const MAX_VIZ: int = 6
const PASSO_MAPA: float = 1.0
const BUF_STRIDE: int = 20  # 12 transform (3x4) + 4 color + 4 custom_data
const TINY: float = 0.000001

# Estado geral
var _montado: bool = false
var _preparado: bool = false
var _dentro: bool = false
var _hora: float = 0.0
var _tempo: float = 0.0
var _acumulador: float = 0.0
var _passo_id: int = 0
var _ha_alarme_ativo: bool = false
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

# Contexto do mundo
var _jogador: Node3D = null
var _jog_pos_ant: Vector3 = Vector3.ZERO
var _jog_pos_valido: bool = false
var _altura: Callable = Callable()
var _area: AABB = AABB(Vector3(-28.0, -5.0, -28.0), Vector3(56.0, 40.0, 56.0))
var _area_voo: AABB = AABB(Vector3(-40.0, -5.0, -40.0), Vector3(80.0, 45.0, 80.0))
var _mar_y: float = 0.0
var _lado_mar_z: float = 1.0

# Limites escalares cacheados da area de voo
var _voo_min_x: float = -37.5
var _voo_max_x: float = 37.5
var _voo_min_z: float = -37.5
var _voo_max_z: float = 37.5
var _voo_max_y: float = 39.0
var _teto_ceu: float = 32.0

# Susto manual e perigo externo (regra "hawk" do bando-mit, sem elementos assustadores)
var _susto_pos: Vector3 = Vector3.ZERO
var _susto_raio: float = 0.0
var _susto_tempo: float = 0.0
var _perigo_pos: Vector3 = Vector3.ZERO
var _perigo_raio: float = 0.0

# 2 MultiMeshInstance3D (no maximo 2 chamadas de desenho) + buffers planos de upload em lote
var _mmi_gaivotas: MultiMeshInstance3D
var _mmi_passarinhos: MultiMeshInstance3D
var _g_perto: Mesh
var _g_longe: Mesh
var _p_perto: Mesh
var _p_longe: Mesh
var _mm_gaivotas: MultiMesh
var _mm_passarinhos: MultiMesh
var _mat_gaivotas: ShaderMaterial
var _mat_passarinhos: ShaderMaterial
var _buf_g: PackedFloat32Array = PackedFloat32Array()
var _buf_p: PackedFloat32Array = PackedFloat32Array()

# Grelha espacial 3D em lista ligada plana (O(N), sem alocacoes)
var _gx: int = 16
var _gy: int = 8
var _gz: int = 16
var _grelha_min_x: float = -48.0
var _grelha_min_y: float = -4.0
var _grelha_min_z: float = -48.0
var _grelha_cabeca: PackedInt32Array = PackedInt32Array()
var _grelha_prox: PackedInt32Array = PackedInt32Array()
var _celulas_usadas: PackedInt32Array = PackedInt32Array()
var _num_celulas_usadas: int = 0
var _acx: PackedInt32Array = PackedInt32Array()
var _acy: PackedInt32Array = PackedInt32Array()
var _acz: PackedInt32Array = PackedInt32Array()
var _arx: PackedByteArray = PackedByteArray()
var _ary: PackedByteArray = PackedByteArray()
var _arz: PackedByteArray = PackedByteArray()

# Mapa 2D de terreno e tetos/casas cobrindo toda _area_voo (pre-calculado uma vez em preparar())
var _costa := false
var _mx: int = 82
var _mz: int = 82
var _mapa_min_x: float = -40.0
var _mapa_min_z: float = -40.0
var _mapa_chao: PackedFloat32Array = PackedFloat32Array()
var _mapa_piso: PackedFloat32Array = PackedFloat32Array()
var _mapa_teto: PackedFloat32Array = PackedFloat32Array()
var _mapa_teto_dil: PackedFloat32Array = PackedFloat32Array()
var _mapa_solido: PackedByteArray = PackedByteArray()
var _mapa_tem_casa: PackedByteArray = PackedByteArray()
var _mapa_tem_casa_dil: PackedByteArray = PackedByteArray()

# Pousos separados por especie
var _pousos_gaivota: PackedVector3Array = PackedVector3Array()
var _pousos_passarinho: PackedVector3Array = PackedVector3Array()

# Dados SoA das 100 aves (0..39 gaivotas, 40..99 passarinhos) - zero Vector3 no ciclo quente
var _px: PackedFloat32Array = PackedFloat32Array()
var _py: PackedFloat32Array = PackedFloat32Array()
var _pz: PackedFloat32Array = PackedFloat32Array()
var _vx: PackedFloat32Array = PackedFloat32Array()
var _vy: PackedFloat32Array = PackedFloat32Array()
var _vz: PackedFloat32Array = PackedFloat32Array()
var _fx: PackedFloat32Array = PackedFloat32Array()
var _fy: PackedFloat32Array = PackedFloat32Array()
var _fz: PackedFloat32Array = PackedFloat32Array()
var _alx: PackedFloat32Array = PackedFloat32Array()
var _aly: PackedFloat32Array = PackedFloat32Array()
var _alz: PackedFloat32Array = PackedFloat32Array()
var _sdx: PackedFloat32Array = PackedFloat32Array()
var _sdy: PackedFloat32Array = PackedFloat32Array()
var _sdz: PackedFloat32Array = PackedFloat32Array()
var _especie: PackedInt32Array = PackedInt32Array()
var _estado: PackedInt32Array = PackedInt32Array()
var _livres_g: Array[int] = []
var _livres_p: Array[int] = []
var _pouso_idx: PackedInt32Array = PackedInt32Array()
var _fase: PackedFloat32Array = PackedFloat32Array()
var _dobrar: PackedFloat32Array = PackedFloat32Array()
var _inclinacao: PackedFloat32Array = PackedFloat32Array()
var _incl_alvo: PackedFloat32Array = PackedFloat32Array()
var _esforco: PackedFloat32Array = PackedFloat32Array()
var _esforco_alvo: PackedFloat32Array = PackedFloat32Array()
var _alarme: PackedFloat32Array = PackedFloat32Array()
var _semente: PackedFloat32Array = PackedFloat32Array()
var _escala: PackedFloat32Array = PackedFloat32Array()
var _planeio_t: PackedFloat32Array = PackedFloat32Array()
var _planando: PackedByteArray = PackedByteArray()
var _espera_pouso: PackedFloat32Array = PackedFloat32Array()
var _susto_atraso: PackedFloat32Array = PackedFloat32Array()
var _rumo_pouso: PackedFloat32Array = PackedFloat32Array()
var _sujo_vis: PackedByteArray = PackedByteArray()  # 0=estatico no buffer, 1=ativo, 2=ultima gravacao

# Acumuladores reutilizados no passo (zero alocacoes)
var _viz_cont: int = 0
var _viz_vx: float = 0.0
var _viz_vy: float = 0.0
var _viz_vz: float = 0.0
var _viz_ox: float = 0.0
var _viz_oy: float = 0.0
var _viz_oz: float = 0.0
var _viz_ax: float = 0.0
var _viz_ay: float = 0.0
var _viz_az: float = 0.0
var _viz_alarme: float = 0.0

var _rota_g0: Vector3 = Vector3.ZERO
var _rota_g1: Vector3 = Vector3.ZERO
var _rota_g2: Vector3 = Vector3.ZERO
var _rota_p0: Vector3 = Vector3.ZERO
var _rota_p1: Vector3 = Vector3.ZERO
var _rota_p2: Vector3 = Vector3.ZERO


func _ready() -> void:
	_montar()
	if not _preparado:
		set_process(false)


## Configura o bando no porto. Pode ser chamado antes ou depois de entrar na arvore.
func preparar(
	jogador: Node3D,
	altura: Callable,
	area: AABB,
	mar_y: float,
	pousos: Array[Vector3] = []
) -> void:
	_montar()
	_jogador = jogador
	_altura = altura
	_area = area
	_mar_y = mar_y
	_area_voo = area.grow(10.0)
	_voo_min_x = _area_voo.position.x + 0.5
	_voo_max_x = _area_voo.end.x - 0.5
	_voo_min_z = _area_voo.position.z + 0.5
	_voo_max_z = _area_voo.end.z - 0.5
	_voo_max_y = _area.end.y + 4.0
	_teto_ceu = _area.end.y - 3.0

	_rng.seed = 202604
	_tempo = 0.0
	_acumulador = 0.0
	_passo_id = 0
	_ha_alarme_ativo = false
	_susto_tempo = 0.0
	_susto_raio = 0.0
	_perigo_raio = 0.0
	_jog_pos_valido = false
	if _jogador != null and is_instance_valid(_jogador):
		_jog_pos_ant = _jogador.global_position
		_jog_pos_valido = true

	var aabb_vis: AABB = _area_voo.grow(16.0)
	_mmi_gaivotas.multimesh.custom_aabb = aabb_vis
	_mmi_passarinhos.multimesh.custom_aabb = aabb_vis

	_inicializar_grelha()
	_mapear_obstaculos_e_pousos(pousos)
	_popular_aves()
	_preparado = true
	_aplicar_hora_material()
	_atualizar_rotas()
	_preencher_grelha()
	atualizar_visual()
	_atualizar_ativo()


## Hora do dia: 0.0 = dia pleno, 0.5 = entardecer, 1.0 = noite (recolhem).
func definir_hora(h: float) -> void:
	if not is_finite(h):
		return
	_hora = clampf(h, 0.0, 1.0)
	if _montado:
		_aplicar_hora_material()


## Esconde e pausa quando o jogador entra em casa.
func dentro(sim: bool) -> void:
	_dentro = sim
	_atualizar_ativo()


## Dispara um susto calmo a partir de um ponto (ex: corrida perto dos passarinhos).
func assustar(origem: Vector3, raio: float = 8.5) -> void:
	if not _preparado:
		return
	_susto_pos = origem
	_susto_raio = maxf(raio, 1.0)
	_susto_tempo = 0.36
	_ha_alarme_ativo = true
	_aplicar_susto_imediato(origem, _susto_raio)


func _atualizar_ativo() -> void:
	var ativo: bool = _preparado and not _dentro
	visible = ativo
	set_process(ativo)
	if _montado:
		_mmi_gaivotas.visible = ativo
		_mmi_passarinhos.visible = ativo


func _process(delta: float) -> void:
	if not _preparado or _dentro or delta <= 0.0:
		return
	var dt_lim: float = minf(delta, 0.05)
	_acumulador += dt_lim
	var passos: int = 0
	while _acumulador >= DT_FIXO and passos < 3:
		_acumulador -= DT_FIXO
		passo_simulacao(DT_FIXO)
		passos += 1
	if passos > 0:
		atualizar_visual()


# =============================================================================
# MONTAGEM UNICA (2 MULTIMESHES, ZERO NOS EM JOGO)
# =============================================================================

func _montar() -> void:
	if _montado:
		return
	_montado = true

	_mat_gaivotas = ShaderMaterial.new()
	_mat_gaivotas.shader = SHADER_AVE
	_mat_gaivotas.set_shader_parameter(&"raiz_asa", 0.064)
	_mat_gaivotas.set_shader_parameter(&"altura_ombro", 0.165)
	_mat_gaivotas.set_shader_parameter(&"z_ombro", -0.025)
	_mat_gaivotas.set_shader_parameter(&"amp_bater", 0.72)
	_mat_gaivotas.set_shader_parameter(&"arco_planeio", 0.19)
	_mat_gaivotas.set_shader_parameter(&"dobrar_escala", 0.42)
	_mat_gaivotas.set_shader_parameter(&"forca_debicar", 0.14)
	_mat_gaivotas.set_shader_parameter(&"pivo_cabeca_y", 0.19)
	_mat_gaivotas.set_shader_parameter(&"pivo_cabeca_z", -0.11)
	_mat_gaivotas.set_shader_parameter(&"pivo_pata_y", 0.105)
	_mat_gaivotas.set_shader_parameter(&"pivo_pata_z", 0.015)
	_mat_gaivotas.set_shader_parameter(&"pivo_cauda_y", 0.15)
	_mat_gaivotas.set_shader_parameter(&"pivo_cauda_z", 0.12)

	_mat_passarinhos = ShaderMaterial.new()
	_mat_passarinhos.shader = SHADER_AVE
	_mat_passarinhos.set_shader_parameter(&"raiz_asa", 0.036)
	_mat_passarinhos.set_shader_parameter(&"altura_ombro", 0.088)
	_mat_passarinhos.set_shader_parameter(&"z_ombro", -0.008)
	_mat_passarinhos.set_shader_parameter(&"amp_bater", 0.72)
	_mat_passarinhos.set_shader_parameter(&"arco_planeio", 0.08)
	_mat_passarinhos.set_shader_parameter(&"dobrar_escala", 0.48)
	_mat_passarinhos.set_shader_parameter(&"forca_debicar", 1.0)
	_mat_passarinhos.set_shader_parameter(&"pivo_cabeca_y", 0.098)
	_mat_passarinhos.set_shader_parameter(&"pivo_cabeca_z", -0.042)
	_mat_passarinhos.set_shader_parameter(&"pivo_pata_y", 0.052)
	_mat_passarinhos.set_shader_parameter(&"pivo_pata_z", 0.005)
	_mat_passarinhos.set_shader_parameter(&"pivo_cauda_y", 0.082)
	_mat_passarinhos.set_shader_parameter(&"pivo_cauda_z", 0.048)

	_g_perto = _malha_gaivota()
	_p_perto = _malha_passarinho()
	_g_longe = _malha_gaivota(true)
	_p_longe = _malha_passarinho(true)
	_mmi_gaivotas = _criar_mmi("Gaivotas", _g_perto, QTD_GAIVOTAS, _mat_gaivotas)
	_mmi_passarinhos = _criar_mmi("Passarinhos", _p_perto, QTD_PASSARINHOS, _mat_passarinhos)
	_mm_gaivotas = _mmi_gaivotas.multimesh
	_mm_passarinhos = _mmi_passarinhos.multimesh

	_buf_g.resize(QTD_GAIVOTAS * BUF_STRIDE)
	_buf_p.resize(QTD_PASSARINHOS * BUF_STRIDE)


func _criar_mmi(nome: String, malha: Mesh, total: int, mat: Material) -> MultiMeshInstance3D:
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = malha
	mm.instance_count = total
	mm.visible_instance_count = total

	var mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
	mmi.name = nome
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	mmi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	RenderingServer.multimesh_set_physics_interpolated(mm.get_rid(), false)
	add_child(mmi)
	return mmi


func _aplicar_hora_material() -> void:
	var tarde: float = smoothstep(0.0, 0.55, _hora)
	var noite: float = smoothstep(0.55, 1.0, _hora)
	var tinta: Color = Color(1.0, 1.0, 1.0).lerp(Color(1.06, 0.86, 0.64), tarde).lerp(Color(0.46, 0.58, 0.80), noite)
	_mat_gaivotas.set_shader_parameter(&"tinta_hora", tinta)
	_mat_passarinhos.set_shader_parameter(&"tinta_hora", tinta)
	_mat_gaivotas.set_shader_parameter(&"nivel_noite", noite)
	_mat_passarinhos.set_shader_parameter(&"nivel_noite", noite)


# =============================================================================
# GRELHA ESPACIAL E MAPA DE OBSTACULOS / POUSOS
# =============================================================================

func _inicializar_grelha() -> void:
	var gmin: Vector3 = _area_voo.position - Vector3(4.0, 2.0, 4.0)
	_grelha_min_x = gmin.x
	_grelha_min_y = gmin.y
	_grelha_min_z = gmin.z
	var tam: Vector3 = _area_voo.size + Vector3(8.0, 14.0, 8.0)
	_gx = maxi(4, int(ceilf(tam.x * INV_CELULA)))
	_gy = maxi(4, int(ceilf(tam.y * INV_CELULA)))
	_gz = maxi(4, int(ceilf(tam.z * INV_CELULA)))
	var total_cel: int = _gx * _gy * _gz
	_grelha_cabeca.resize(total_cel)
	_grelha_cabeca.fill(-1)
	_grelha_prox.resize(TOTAL_AVES)
	_celulas_usadas.resize(TOTAL_AVES)
	_acx.resize(TOTAL_AVES)
	_acy.resize(TOTAL_AVES)
	_acz.resize(TOTAL_AVES)
	_arx.resize(TOTAL_AVES)
	_ary.resize(TOTAL_AVES)
	_arz.resize(TOTAL_AVES)
	_num_celulas_usadas = 0


func _chao(x: float, z: float) -> float:
	if _altura.is_valid():
		return float(_altura.call(x, z))
	return _mar_y + 1.5


func _limites_mapa() -> void:
	# Cobre toda _area_voo com folga para nunca chamar Callable no ciclo quente
	var margem: float = 12.0
	_mapa_min_x = _area.position.x - margem
	_mapa_min_z = _area.position.z - margem
	_mx = maxi(8, int(ceilf((_area.size.x + margem * 2.0) / PASSO_MAPA)) + 2)
	_mz = maxi(8, int(ceilf((_area.size.z + margem * 2.0) / PASSO_MAPA)) + 2)

func _mapear_obstaculos_e_pousos(pousos_externos: Array[Vector3]) -> void:
	_limites_mapa()
	var total_m: int = _mx * _mz
	_mapa_chao.resize(total_m)
	_mapa_piso.resize(total_m)
	_mapa_teto.resize(total_m)
	_mapa_teto_dil.resize(total_m)
	_mapa_solido.resize(total_m)
	_mapa_tem_casa.resize(total_m)
	_mapa_tem_casa_dil.resize(total_m)

	var tem_fisica: bool = is_inside_tree() and get_world_3d() != null
	var espaco: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state if tem_fisica else null
	var topo_raio: float = _area.end.y + 8.0
	var exc: Array[RID] = []
	if _jogador != null and is_instance_valid(_jogador) and _jogador is CollisionObject3D:
		exc.append((_jogador as CollisionObject3D).get_rid())

	var ray_min_x: float = _area.position.x - 4.0
	var ray_max_x: float = _area.end.x + 4.0
	var ray_min_z: float = _area.position.z - 4.0
	var ray_max_z: float = _area.end.z + 4.0

	var cand_telhado: Array[Vector3] = []
	var cand_pier_areia: Array[Vector3] = []
	var cand_vila: Array[Vector3] = []

	var soma_z_mar: float = 0.0
	var cont_mar: int = 0

	for iz: int in _mz:
		var z: float = _mapa_min_z + float(iz) * PASSO_MAPA
		var linha: int = iz * _mx
		var z_em_ray: bool = z >= ray_min_z and z <= ray_max_z
		var dentro_z: bool = z >= _area.position.z + 2.0 and z <= _area.end.z - 2.0
		for ix: int in _mx:
			var x: float = _mapa_min_x + float(ix) * PASSO_MAPA
			var y_c: float = _chao(x, z)
			var idx: int = linha + ix
			_mapa_chao[idx] = y_c
			_mapa_piso[idx] = maxf(y_c, _mar_y)
			var y_teto: float = y_c
			var solido: int = 0
			var normal_hit: Vector3 = Vector3.UP

			if dentro_z and x >= _area.position.x + 2.0 and x <= _area.end.x - 2.0 and y_c < _mar_y + 0.05:
				soma_z_mar += z
				cont_mar += 1

			if espaco != null and z_em_ray and x >= ray_min_x and x <= ray_max_x:
				var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
					Vector3(x, topo_raio, z),
					Vector3(x, minf(y_c, _mar_y) - 1.0, z)
				)
				q.collide_with_areas = false
				q.collision_mask = 1
				if not exc.is_empty():
					q.exclude = exc
				var hit: Dictionary = espaco.intersect_ray(q)
				if not hit.is_empty():
					var hp: Vector3 = hit["position"] as Vector3
					if hit.collider is CharacterBody3D: hp.y = y_c
					normal_hit = hit["normal"] as Vector3
					if hp.y > y_c + 0.35:
						y_teto = hp.y
						solido = 1

			_mapa_teto[idx] = y_teto
			_mapa_solido[idx] = solido
			_mapa_tem_casa[idx] = 1 if y_teto > y_c + 0.35 else 0

			# Coleta candidatos dentro da area principal
			var dentro_x: bool = x >= _area.position.x + 2.0 and x <= _area.end.x - 2.0
			if not (dentro_x and dentro_z):
				continue

			if solido == 1 and normal_hit.y > 0.68:
				if y_c <= _mar_y + 0.35 and y_teto > _mar_y + 0.35 and y_teto <= _mar_y + 3.5:
					cand_pier_areia.append(Vector3(x, y_teto + 0.02, z))
				elif y_teto > maxf(y_c, _mar_y) + 2.1 and y_teto < _area.end.y - 4.0:
					cand_telhado.append(Vector3(x, y_teto + 0.02, z))
			elif solido == 0:
				var h_mar: float = y_c - _mar_y
				if h_mar >= 0.16 and h_mar <= 1.35:
					cand_pier_areia.append(Vector3(x, y_c + 0.01, z))
				elif h_mar >= 1.0 and h_mar <= 9.0:
					cand_vila.append(Vector3(x, y_c + 0.01, z))

	# Detecta para qual lado fica o mar para orientar o planeio das gaivotas
	var centro_z: float = _area.get_center().z
	if cont_mar > 0:
		var media_z_mar: float = soma_z_mar / float(cont_mar)
		_lado_mar_z = 1.0 if media_z_mar >= centro_z else -1.0
	else:
		_lado_mar_z = 1.0

	# Filtra candidatos de vila para longe de paredes (3x3 aberto e terreno plano)
	var vila_aberta: Array[Vector3] = []
	for pt: Vector3 in cand_vila:
		if _ponto_aberto_plano(pt.x, pt.z):
			vila_aberta.append(pt)

	_montar_listas_pousos(pousos_externos, cand_telhado, cand_pier_areia, vila_aberta)
	if not _costa:
		_dilatar_tetos()


func _dilatar_tetos() -> void:
	# Dilatacao 3x3 dos tetos (1 m de folga lateral para asas nao entrarem em paredes/beirais)
	for iz: int in _mz:
		var z0: int = maxi(0, iz - 1)
		var z1: int = mini(_mz - 1, iz + 1)
		var lin_dst: int = iz * _mx
		for ix: int in _mx:
			var x0: int = maxi(0, ix - 1)
			var x1: int = mini(_mx - 1, ix + 1)
			var idx_d: int = lin_dst + ix
			var maior: float = _mapa_teto[idx_d]
			for jz: int in range(z0, z1 + 1):
				var lin: int = jz * _mx
				for jx: int in range(x0, x1 + 1):
					var v: float = _mapa_teto[lin + jx]
					if v > maior:
						maior = v
			_mapa_teto_dil[idx_d] = maior
			_mapa_tem_casa_dil[idx_d] = 1 if maior > _mapa_chao[idx_d] + 0.35 else 0


func _ponto_aberto_plano(x: float, z: float) -> bool:
	var ix: int = clampi(int(roundf((x - _mapa_min_x) / PASSO_MAPA)), 1, _mx - 2)
	var iz: int = clampi(int(roundf((z - _mapa_min_z) / PASSO_MAPA)), 1, _mz - 2)
	for jz: int in range(iz - 1, iz + 2):
		var lin: int = jz * _mx
		for jx: int in range(ix - 1, ix + 2):
			if _mapa_solido[lin + jx] != 0:
				return false
	var h0: float = _chao(x, z)
	if absf(_chao(x + 0.6, z) - h0) > 0.09 or absf(_chao(x - 0.6, z) - h0) > 0.09:
		return false
	if absf(_chao(x, z + 0.6) - h0) > 0.09 or absf(_chao(x, z - 0.6) - h0) > 0.09:
		return false
	return true


func _montar_listas_pousos(
	externos: Array[Vector3],
	telhados: Array[Vector3],
	pier_areia: Array[Vector3],
	vila_aberta: Array[Vector3]
) -> void:
	var lista_g: Array[Vector3] = []
	var lista_p: Array[Vector3] = []

	# 1) Respeita pousos fornecidos pelo chamador (validando contra chao e casas)
	for raw_p: Vector3 in externos:
		var p: Vector3 = _validar_pouso(raw_p)
		var chao_p: float = _chao(p.x, p.z)
		if p.y > chao_p + 1.3 or chao_p <= _mar_y + 1.35:
			lista_g.append(p)
		else:
			lista_p.append(p)

	# 2) Completa pousos de gaivotas (telhados + pier/estacas + areia) com espacamento
	_adicionar_amostrados(lista_g, telhados, 22, 1.35)
	_adicionar_amostrados(lista_g, pier_areia, QTD_GAIVOTAS, 1.15)
	if lista_g.size() < QTD_GAIVOTAS:
		_adicionar_amostrados(lista_g, telhados, QTD_GAIVOTAS, 0.85)
	if lista_g.size() < QTD_GAIVOTAS:
		_adicionar_amostrados(lista_g, vila_aberta, QTD_GAIVOTAS, 1.1)

	# 3) Completa pousos de passarinhos em grupinhos naturais pela vila (bons de ver e assustar)
	if lista_p.size() < QTD_PASSARINHOS and not vila_aberta.is_empty():
		var centros_cluster: Array[Vector3] = []
		var foco_ref: Vector3 = _jog_pos_ant if _jog_pos_valido else _area.get_center()
		var melhor_perto: Vector3 = vila_aberta[0]
		var melhor_d: float = 999999.0
		for cand: Vector3 in vila_aberta:
			var d: float = absf(Vector2(cand.x - foco_ref.x, cand.z - foco_ref.z).length() - 6.0)
			if d < melhor_d:
				melhor_d = d
				melhor_perto = cand
		centros_cluster.append(melhor_perto)

		for _t: int in 90:
			if centros_cluster.size() >= 6:
				break
			var cand: Vector3 = vila_aberta[_rng.randi_range(0, vila_aberta.size() - 1)]
			var longe: bool = true
			for cc: Vector3 in centros_cluster:
				if cand.distance_squared_to(cc) < 49.0:
					longe = false
					break
			if longe:
				centros_cluster.append(cand)

		var por_cluster: int = maxi(1, int(ceilf(float(QTD_PASSARINHOS - lista_p.size()) / float(centros_cluster.size()))))
		for cc: Vector3 in centros_cluster:
			var adicionados: int = 0
			for _k: int in 60:
				if adicionados >= por_cluster or lista_p.size() >= QTD_PASSARINHOS:
					break
				var ang: float = _rng.randf_range(0.0, TAU)
				var r: float = sqrt(_rng.randf()) * 2.4
				var px: float = clampf(cc.x + cos(ang) * r, _area.position.x + 2.0, _area.end.x - 2.0)
				var pz: float = clampf(cc.z + sin(ang) * r, _area.position.z + 2.0, _area.end.z - 2.0)
				if not _ponto_aberto_plano(px, pz):
					continue
				var py: float = _chao(px, pz) + 0.01
				if py < _mar_y + 0.65:
					continue
				var pt: Vector3 = Vector3(px, py, pz)
				if _distante_de_todos(pt, lista_p, 0.48):
					lista_p.append(pt)
					adicionados += 1

	if lista_p.size() < QTD_PASSARINHOS:
		_adicionar_amostrados(lista_p, vila_aberta, QTD_PASSARINHOS, 0.55)

	# Nos cais sem clareiras, preferir os pontos de apoio secos aos do mar.
	for pontos: Array[Vector3] in [pier_areia, telhados]:
		if lista_p.size() >= QTD_PASSARINHOS:
			break
		var secos: Array[Vector3] = []
		for apoio: Vector3 in pontos:
			if apoio.y > _mar_y + 0.25 and _distante_de_todos(apoio, lista_g, 0.75):
				secos.append(apoio)
		_adicionar_amostrados(lista_p, secos, QTD_PASSARINHOS, 0.55)

	# Uma reserva por ave, inclusive durante o voo. Compartilha o espaço entre espécies.
	var gaivotas: Array[Vector3] = []
	var pequenos: Array[Vector3] = []
	for fonte: Array[Vector3] in [lista_g, pier_areia, telhados, vila_aberta]:
		for ponto in fonte:
			if gaivotas.size() >= QTD_GAIVOTAS+8: break
			if ponto.y > _mar_y+.12 and _distante_de_todos(ponto,gaivotas,.78):
				gaivotas.append(ponto)
	for fonte: Array[Vector3] in [lista_p, vila_aberta, pier_areia, telhados]:
		for ponto in fonte:
			if pequenos.size() >= QTD_PASSARINHOS+12: break
			if ponto.y > _mar_y+.12 and _distante_de_todos(ponto,pequenos,.42) and _distante_de_todos(ponto,gaivotas,.64):
				pequenos.append(ponto)
	# Mapas sintéticos sem terra firme. Procura apoios diferentes antes de iniciar.
	for k in 2:
		var banco := gaivotas if k==0 else pequenos
		var meta := QTD_GAIVOTAS if k==0 else QTD_PASSARINHOS
		if banco.size()>=meta: continue
		for i in 4096:
			if banco.size()>=meta+4: break
			var x := _area.position.x + 1.0 + fmod(i*.618034,1.0)*(_area.size.x-2.0)
			var z := _area.position.z + 1.0 + fmod(i*.414214,1.0)*(_area.size.z-2.0)
			var ponto := _validar_pouso(Vector3(x,maxf(_chao(x,z),_mar_y)+.02,z))
			if i<2048 and ponto.y<_mar_y+.12: continue
			if _distante_de_todos(ponto,gaivotas,.78) and _distante_de_todos(ponto,pequenos,.55):
				banco.append(ponto)
	_pousos_gaivota = PackedVector3Array(gaivotas)
	_pousos_passarinho = PackedVector3Array(pequenos)
	_livres_g.clear()
	_livres_p.clear()
	for k in range(QTD_GAIVOTAS,gaivotas.size()): _livres_g.append(k)
	for k in range(QTD_PASSARINHOS,pequenos.size()): _livres_p.append(k)


func _validar_pouso(p: Vector3) -> Vector3:
	var x: float = clampf(p.x, _area.position.x + 1.0, _area.end.x - 1.0)
	var z: float = clampf(p.z, _area.position.z + 1.0, _area.end.z - 1.0)
	var piso: float = maxf(_chao(x, z), _mar_y)
	var teto: float = _teto_em(x, z, false)
	var y_seguro: float = maxf(p.y, piso + 0.01)
	if teto > piso + 0.35 and y_seguro < teto:
		y_seguro = teto + 0.02
	return Vector3(x, y_seguro, z)


func _adicionar_amostrados(destino: Array[Vector3], origem: Array[Vector3], meta: int, min_dist: float) -> void:
	if origem.is_empty() or destino.size() >= meta:
		return
	var tentativas: int = mini(origem.size() * 2, 420)
	for _t: int in tentativas:
		if destino.size() >= meta:
			break
		var cand: Vector3 = origem[_rng.randi_range(0, origem.size() - 1)]
		if _distante_de_todos(cand, destino, min_dist):
			destino.append(cand)


func _distante_de_todos(p: Vector3, lista: Array[Vector3], min_dist: float) -> bool:
	var min2: float = min_dist * min_dist
	for q: Vector3 in lista:
		if p.distance_squared_to(q) < min2:
			return false
	return true


func _teto_em(x: float, z: float, dilatado: bool) -> float:
	var ix: int = clampi(int(x - _mapa_min_x + 0.5), 0, _mx - 1)
	var iz: int = clampi(int(z - _mapa_min_z + 0.5), 0, _mz - 1)
	var idx: int = iz * _mx + ix
	return _mapa_teto_dil[idx] if dilatado else _mapa_teto[idx]


func _piso_bilinear(x: float, z: float) -> float:
	var fx_m: float = clampf(x - _mapa_min_x, 0.0, float(_mx - 2))
	var fz_m: float = clampf(z - _mapa_min_z, 0.0, float(_mz - 2))
	var ix0: int = int(fx_m)
	var iz0: int = int(fz_m)
	var tx: float = fx_m - float(ix0)
	var tz: float = fz_m - float(iz0)
	var row0: int = iz0 * _mx + ix0
	var row1: int = row0 + _mx
	var p0: float = _mapa_piso[row0]
	var p1: float = _mapa_piso[row0 + 1]
	var p2: float = _mapa_piso[row1]
	var p3: float = _mapa_piso[row1 + 1]
	return (p0 + (p1 - p0) * tx) * (1.0 - tz) + (p2 + (p3 - p2) * tx) * tz


func _definir_pouso_ave(i: int, esp: int, idx_p: int) -> void:
	_pouso_idx[i] = idx_p
	var pt: Vector3 = _pousos_gaivota[idx_p] if esp == ESPECIE_GAIVOTA else _pousos_passarinho[idx_p]
	_alx[i] = pt.x
	_aly[i] = pt.y
	_alz[i] = pt.z


# =============================================================================
# POPULACAO INICIAL DAS 100 AVES (40 GAIVOTAS + 60 PASSARINHOS)
# =============================================================================

func _popular_aves() -> void:
	_px.resize(TOTAL_AVES)
	_py.resize(TOTAL_AVES)
	_pz.resize(TOTAL_AVES)
	_vx.resize(TOTAL_AVES)
	_vy.resize(TOTAL_AVES)
	_vz.resize(TOTAL_AVES)
	_fx.resize(TOTAL_AVES)
	_fy.resize(TOTAL_AVES)
	_fz.resize(TOTAL_AVES)
	_alx.resize(TOTAL_AVES)
	_aly.resize(TOTAL_AVES)
	_alz.resize(TOTAL_AVES)
	_sdx.resize(TOTAL_AVES)
	_sdy.resize(TOTAL_AVES)
	_sdz.resize(TOTAL_AVES)
	_especie.resize(TOTAL_AVES)
	_estado.resize(TOTAL_AVES)
	_pouso_idx.resize(TOTAL_AVES)
	_fase.resize(TOTAL_AVES)
	_dobrar.resize(TOTAL_AVES)
	_inclinacao.resize(TOTAL_AVES)
	_incl_alvo.resize(TOTAL_AVES)
	_esforco.resize(TOTAL_AVES)
	_esforco_alvo.resize(TOTAL_AVES)
	_alarme.resize(TOTAL_AVES)
	_semente.resize(TOTAL_AVES)
	_escala.resize(TOTAL_AVES)
	_planeio_t.resize(TOTAL_AVES)
	_planando.resize(TOTAL_AVES)
	_espera_pouso.resize(TOTAL_AVES)
	_susto_atraso.resize(TOTAL_AVES)
	_rumo_pouso.resize(TOTAL_AVES)
	_sujo_vis.resize(TOTAL_AVES)

	_fx.fill(0.0)
	_fy.fill(0.0)
	_fz.fill(0.0)
	_sujo_vis.fill(1)

	var centro: Vector3 = _area.get_center()

	var tons_gaivota: Array[Color] = [
		Color(1.00, 1.00, 1.00),
		Color(1.02, 0.99, 0.96),
		Color(0.96, 0.98, 1.02),
		Color(0.98, 0.97, 0.95),
	]
	var tons_passarinho: Array[Color] = [
		Color(1.00, 0.98, 0.95),  # canela quente
		Color(1.04, 1.00, 0.86),  # areia dourada
		Color(0.92, 0.95, 1.02),  # cinza-marinho suave
		Color(1.02, 0.90, 0.84),  # terracota macia
	]

	for i: int in TOTAL_AVES:
		var eh_gaivota: bool = i < QTD_GAIVOTAS
		var esp: int = ESPECIE_GAIVOTA if eh_gaivota else ESPECIE_PASSARINHO
		_especie[i] = esp
		_semente[i] = _rng.randf()
		_fase[i] = _rng.randf()
		_inclinacao[i] = 0.0
		_incl_alvo[i] = 0.0
		_alarme[i] = 0.0
		_susto_atraso[i] = -1.0
		_sdx[i] = 0.0
		_sdy[i] = 1.0
		_sdz[i] = 0.0
		_rumo_pouso[i] = _rng.randf_range(0.0, TAU)

		if eh_gaivota:
			var idx_g: int = i
			_definir_pouso_ave(i, esp, idx_g % _pousos_gaivota.size())
			_escala[i] = _rng.randf_range(0.92, 1.12)
			var comeca_voando: bool = idx_g < 26
			if comeca_voando:
				var ang: float = TAU * float(idx_g) / 26.0 + _rng.randf_range(-0.2, 0.2)
				var raio: float = _rng.randf_range(7.0, 21.0)
				var px: float = clampf(centro.x + cos(ang) * raio, _area.position.x + 3.0, _area.end.x - 3.0)
				var pz: float = clampf(centro.z + _lado_mar_z * 6.0 + sin(ang) * raio * 0.85, _area.position.z + 3.0, _area.end.z - 3.0)
				var piso_v: float = maxf(_piso_bilinear(px, pz) + 4.5, _teto_em(px, pz, true) + 3.0)
				var py: float = piso_v + _rng.randf_range(2.5, 9.5)
				_px[i] = px
				_py[i] = py
				_pz[i] = pz
				var dir_t: Vector3 = Vector3(-sin(ang), _rng.randf_range(-0.08, 0.08), cos(ang)).normalized()
				var vel0: float = _rng.randf_range(5.5, 7.8)
				_vx[i] = dir_t.x * vel0
				_vy[i] = dir_t.y * vel0
				_vz[i] = dir_t.z * vel0
				_estado[i] = ESTADO_VOANDO
				_dobrar[i] = 0.0
				_planando[i] = 1 if (idx_g % 2 == 0) else 0
				_planeio_t[i] = _rng.randf_range(1.5, 4.5)
				_esforco[i] = 0.05 if _planando[i] == 1 else 0.62
				_esforco_alvo[i] = _esforco[i]
				_espera_pouso[i] = _rng.randf_range(6.0, 22.0)
			else:
				_px[i] = _alx[i]
				_py[i] = _aly[i]
				_pz[i] = _alz[i]
				_vx[i] = -sin(_rumo_pouso[i]) * 0.1
				_vy[i] = 0.0
				_vz[i] = -cos(_rumo_pouso[i]) * 0.1
				_estado[i] = ESTADO_POUSADA
				_dobrar[i] = 1.0
				_planando[i] = 0
				_planeio_t[i] = _rng.randf_range(2.0, 4.0)
				_esforco[i] = 0.0
				_esforco_alvo[i] = 0.0
				_espera_pouso[i] = _rng.randf_range(8.0, 24.0)
				_sujo_vis[i] = 2

			var cg: Color = tons_gaivota[idx_g % tons_gaivota.size()]
			var og: int = idx_g * BUF_STRIDE + 12
			_buf_g[og + 0] = cg.r
			_buf_g[og + 1] = cg.g
			_buf_g[og + 2] = cg.b
			_buf_g[og + 3] = cg.a
		else:
			var idx_p: int = i - QTD_GAIVOTAS
			_definir_pouso_ave(i, esp, idx_p % _pousos_passarinho.size())
			_escala[i] = _rng.randf_range(0.88, 1.14)
			var comeca_pousado: bool = idx_p < 46
			if comeca_pousado:
				_px[i] = _alx[i]
				_py[i] = _aly[i]
				_pz[i] = _alz[i]
				_vx[i] = -sin(_rumo_pouso[i]) * 0.1
				_vy[i] = 0.0
				_vz[i] = -cos(_rumo_pouso[i]) * 0.1
				_estado[i] = ESTADO_POUSADA
				_dobrar[i] = 1.0
				_planando[i] = 0
				_planeio_t[i] = _rng.randf_range(0.5, 1.4)
				_esforco[i] = 0.0
				_esforco_alvo[i] = 0.0
				_espera_pouso[i] = _rng.randf_range(7.0, 20.0)
				_sujo_vis[i] = 2
			else:
				var rx: float = _alx[i]
				var rz: float = _alz[i]
				var piso_p: float = maxf(_piso_bilinear(rx, rz) + 3.0, _teto_em(rx, rz, true) + 2.0)
				_px[i] = rx
				_py[i] = piso_p + _rng.randf_range(1.2, 4.5)
				_pz[i] = rz
				var ang_p: float = _rng.randf_range(0.0, TAU)
				_vx[i] = cos(ang_p) * 4.8
				_vy[i] = 0.0
				_vz[i] = sin(ang_p) * 4.8
				_estado[i] = ESTADO_VOANDO
				_dobrar[i] = 0.0
				_planando[i] = 0
				_planeio_t[i] = _rng.randf_range(0.6, 1.5)
				_esforco[i] = 0.72
				_esforco_alvo[i] = 0.72
				_espera_pouso[i] = _rng.randf_range(3.0, 9.0)

			var cp: Color = tons_passarinho[idx_p % tons_passarinho.size()]
			var op: int = idx_p * BUF_STRIDE + 12
			_buf_p[op + 0] = cp.r
			_buf_p[op + 1] = cp.g
			_buf_p[op + 2] = cp.b
			_buf_p[op + 3] = cp.a


# =============================================================================
# SIMULACAO EM PASSO FIXO (4 FATIAS DE PERCEPCAO + INTEGRACAO LEVE 60 HZ)
# =============================================================================

func passo_simulacao(dt: float) -> void:
	if not _preparado or dt <= 0.0:
		return
	_tempo += dt
	var fatia: int = _passo_id & 3
	_passo_id += 1

	# Atualiza posicao e velocidade do jogador (fonte de susto suave ao correr perto)
	var tem_jog: bool = _jogador != null and is_instance_valid(_jogador)
	var jog_x: float = _jog_pos_ant.x
	var jog_y: float = _jog_pos_ant.y
	var jog_z: float = _jog_pos_ant.z
	var jog_vel: float = 0.0
	if tem_jog:
		var jp: Vector3 = _jogador.global_position
		if _jog_pos_valido:
			var dxj: float = jp.x - jog_x
			var dyj: float = jp.y - jog_y
			var dzj: float = jp.z - jog_z
			jog_vel = sqrt(dxj * dxj + dyj * dyj + dzj * dzj) / dt
		jog_x = jp.x
		jog_y = jp.y
		jog_z = jp.z
		_jog_pos_ant = jp
		_jog_pos_valido = true

	if _susto_tempo > 0.0:
		_susto_tempo = maxf(0.0, _susto_tempo - dt)
		if _susto_tempo <= 0.0:
			_susto_raio = 0.0

	var recolher_noite: bool = _hora >= 0.65

	# Grelha espacial e rotas atualizadas 1 vez a cada 4 passos (15 Hz)
	if fatia == 0:
		_atualizar_rotas()
		_preencher_grelha()

	var raio_jog_pass: float = 6.8 if jog_vel > 1.2 else 3.8
	var raio_jog_gaiv: float = 5.6 if jog_vel > 1.2 else 3.2
	var dt4: float = dt * 4.0

	# 1) Susto imediato em aves pousadas se o jogador estiver correndo ou houver perigo/susto ativo
	if not recolher_noite and ((tem_jog and jog_vel > 1.2) or _susto_raio > 0.0 or _perigo_raio > 0.0):
		_verificar_susto_pousadas(tem_jog, jog_x, jog_y, jog_z, raio_jog_gaiv, raio_jog_pass)

	# 2) Camada de percepcao e forcas (1/4 das aves por passo = 25 aves/passo)
	var i: int = fatia
	while i < TOTAL_AVES:
		var est: int = _estado[i]
		var esp: int = _especie[i]
		if est == ESTADO_POUSADA:
			_percepcao_pousada(i, esp, dt4, recolher_noite, tem_jog, jog_x, jog_y, jog_z, raio_jog_gaiv, raio_jog_pass)
		else:
			_percepcao_voo(i, esp, est, dt4, recolher_noite, tem_jog, jog_x, jog_y, jog_z, raio_jog_gaiv, raio_jog_pass)
		i += 4

	# 3) Integracao leve a 60 Hz para todas as aves (pousadas acomodadas custam quase zero)
	_integrar_todas(dt, recolher_noite)


func _atualizar_rotas() -> void:
	var c: Vector3 = _area.get_center()
	var sx: float = _area.size.x * 0.36
	var sz: float = _area.size.z * 0.34
	var t_g: float = _tempo * 0.14
	var base_mar_z: float = c.z + _lado_mar_z * (sz * 0.55)
	_rota_g0 = Vector3(c.x + cos(t_g) * sx, _mar_y + 11.5 + sin(t_g * 1.3) * 2.5, base_mar_z + sin(t_g) * sz * 0.6)
	_rota_g1 = Vector3(c.x + cos(t_g + 1.8) * sx * 0.7, _mar_y + 13.5, base_mar_z + sin(t_g + 1.8) * sz * 0.5)
	_rota_g2 = Vector3(c.x + cos(t_g + 3.6) * sx, _mar_y + 10.5, base_mar_z + sin(t_g + 3.6) * sz * 0.6)

	var t_p: float = _tempo * 0.28
	var base_vila_z: float = c.z - _lado_mar_z * (sz * 0.18)
	var chao_c: float = maxf(_piso_bilinear(c.x, base_vila_z), _mar_y + 1.2)
	_rota_p0 = Vector3(c.x + cos(t_p) * sx * 0.65, chao_c + 5.8 + sin(t_p * 1.6) * 1.2, base_vila_z + sin(t_p) * sz * 0.55)
	_rota_p1 = Vector3(c.x + cos(t_p + 2.0) * sx * 0.5, chao_c + 6.8, base_vila_z + sin(t_p + 2.0) * sz * 0.45)
	_rota_p2 = Vector3(c.x + cos(t_p + 4.1) * sx * 0.65, chao_c + 5.4, base_vila_z + sin(t_p + 4.1) * sz * 0.55)


func _preencher_grelha() -> void:
	for k: int in _num_celulas_usadas:
		_grelha_cabeca[_celulas_usadas[k]] = -1
	_num_celulas_usadas = 0

	var ox: float = _grelha_min_x
	var oy: float = _grelha_min_y
	var oz: float = _grelha_min_z
	var max_x: int = _gx - 1
	var max_y: int = _gy - 1
	var max_z: int = _gz - 1
	var gx: int = _gx
	var gy: int = _gy
	var algum_alarme: bool = _susto_raio > 0.0 or _perigo_raio > 0.0

	for i: int in TOTAL_AVES:
		var est: int = _estado[i]
		var al: float = _alarme[i]
		if al > 0.08:
			algum_alarme = true
		var fx_c: float = (_px[i] - ox) * INV_CELULA
		var fy_c: float = (_py[i] - oy) * INV_CELULA
		var fz_c: float = (_pz[i] - oz) * INV_CELULA
		var cx: int = clampi(int(fx_c), 0, max_x)
		var cy: int = clampi(int(fy_c), 0, max_y)
		var cz: int = clampi(int(fz_c), 0, max_z)
		_acx[i] = cx
		_acy[i] = cy
		_acz[i] = cz
		_arx[i] = 1 if (fx_c - float(cx)) >= 0.5 else 0
		_ary[i] = 1 if (fy_c - float(cy)) >= 0.5 else 0
		_arz[i] = 1 if (fz_c - float(cz)) >= 0.5 else 0
		# Aves pousadas calmas nao entram na grelha de voo
		if est == ESTADO_POUSADA and al <= 0.10:
			continue
		var cel: int = (cz * gy + cy) * gx + cx
		var cab: int = _grelha_cabeca[cel]
		if cab == -1:
			_celulas_usadas[_num_celulas_usadas] = cel
			_num_celulas_usadas += 1
		_grelha_prox[i] = cab
		_grelha_cabeca[cel] = i

	_ha_alarme_ativo = algum_alarme


## Busca rapida no octante 2x2x2 (no maximo 8 celulas) com teto de MAX_VIZ vizinhos.
func _olhar_em_volta(idx: int, esp: int, px: float, py: float, pz: float) -> void:
	var visao2: float = 20.25 if esp == ESPECIE_GAIVOTA else 14.0
	var perto2: float = 6.76 if esp == ESPECIE_GAIVOTA else 1.96

	var cx: int = _acx[idx]
	var cy: int = _acy[idx]
	var cz: int = _acz[idx]
	var x1: int = clampi(cx + (1 if _arx[idx] == 1 else -1), 0, _gx - 1)
	var y1: int = clampi(cy + (1 if _ary[idx] == 1 else -1), 0, _gy - 1)
	var z1: int = clampi(cz + (1 if _arz[idx] == 1 else -1), 0, _gz - 1)

	var x_ini: int = cx if cx <= x1 else x1
	var x_fim: int = x1 if cx <= x1 else cx
	var y_ini: int = cy if cy <= y1 else y1
	var y_fim: int = y1 if cy <= y1 else cy
	var z_ini: int = cz if cz <= z1 else z1
	var z_fim: int = z1 if cz <= z1 else cz

	var cont: int = 0
	var vx: float = 0.0
	var vy: float = 0.0
	var vz: float = 0.0
	var ox: float = 0.0
	var oy: float = 0.0
	var oz: float = 0.0
	var ax: float = 0.0
	var ay: float = 0.0
	var az: float = 0.0
	var maior_alarme: float = 0.0
	var gx: int = _gx
	var gy: int = _gy

	var iz: int = z_ini
	while iz <= z_fim:
		var plano_z: int = iz * gy
		var iy: int = y_ini
		while iy <= y_fim:
			var linha: int = (plano_z + iy) * gx
			var ix: int = x_ini
			while ix <= x_fim:
				var j: int = _grelha_cabeca[linha + ix]
				while j != -1:
					if j != idx and _especie[j] == esp:
						var dx: float = _px[j] - px
						var dy: float = _py[j] - py
						var dz: float = _pz[j] - pz
						var d2: float = dx * dx + dy * dy + dz * dz
						if d2 < visao2 and d2 > TINY:
							var al_j: float = _alarme[j]
							if al_j > maior_alarme:
								maior_alarme = al_j
							if _estado[j] != ESTADO_POUSADA:
								cont += 1
								vx += _vx[j]
								vy += _vy[j]
								vz += _vz[j]
								ox += dx
								oy += dy
								oz += dz
								if d2 < perto2:
									var empurra: float = perto2 / (d2 + 0.2) - 0.978
									ax -= dx * empurra
									ay -= dy * empurra
									az -= dz * empurra
								if cont >= MAX_VIZ:
									_viz_cont = cont
									_viz_vx = vx
									_viz_vy = vy
									_viz_vz = vz
									_viz_ox = ox
									_viz_oy = oy
									_viz_oz = oz
									_viz_ax = ax
									_viz_ay = ay
									_viz_az = az
									_viz_alarme = maior_alarme
									return
					j = _grelha_prox[j]
				ix += 1
			iy += 1
		iz += 1

	_viz_cont = cont
	_viz_vx = vx
	_viz_vy = vy
	_viz_vz = vz
	_viz_ox = ox
	_viz_oy = oy
	_viz_oz = oz
	_viz_ax = ax
	_viz_ay = ay
	_viz_az = az
	_viz_alarme = maior_alarme


func _maior_alarme_vizinho(idx: int, esp: int, px: float, py: float, pz: float) -> float:
	var visao2: float = 20.25 if esp == ESPECIE_GAIVOTA else 14.0
	var cx: int = _acx[idx]
	var cy: int = _acy[idx]
	var cz: int = _acz[idx]
	var x1: int = clampi(cx + (1 if _arx[idx] == 1 else -1), 0, _gx - 1)
	var y1: int = clampi(cy + (1 if _ary[idx] == 1 else -1), 0, _gy - 1)
	var z1: int = clampi(cz + (1 if _arz[idx] == 1 else -1), 0, _gz - 1)

	var x_ini: int = cx if cx <= x1 else x1
	var x_fim: int = x1 if cx <= x1 else cx
	var y_ini: int = cy if cy <= y1 else y1
	var y_fim: int = y1 if cy <= y1 else cy
	var z_ini: int = cz if cz <= z1 else z1
	var z_fim: int = z1 if cz <= z1 else cz

	var maior: float = 0.0
	var gx: int = _gx
	var gy: int = _gy
	var iz: int = z_ini
	while iz <= z_fim:
		var plano_z: int = iz * gy
		var iy: int = y_ini
		while iy <= y_fim:
			var linha: int = (plano_z + iy) * gx
			var ix: int = x_ini
			while ix <= x_fim:
				var j: int = _grelha_cabeca[linha + ix]
				while j != -1:
					if j != idx and _especie[j] == esp:
						var al_j: float = _alarme[j]
						if al_j > maior:
							var dx: float = _px[j] - px
							var dy: float = _py[j] - py
							var dz: float = _pz[j] - pz
							if dx * dx + dy * dy + dz * dz < visao2:
								maior = al_j
								if maior >= 0.95:
									return maior
					j = _grelha_prox[j]
				ix += 1
			iy += 1
		iz += 1
	return maior


func _aplicar_susto_imediato(origem: Vector3, raio: float) -> void:
	var raio2: float = raio * raio
	var ox: float = origem.x
	var oy: float = origem.y
	var oz: float = origem.z
	var inv_r: float = 1.0 / maxf(raio, 0.1)
	for i: int in TOTAL_AVES:
		var dx: float = _px[i] - ox
		var dy: float = _py[i] - oy
		var dz: float = _pz[i] - oz
		var d2: float = dx * dx + dy * dy + dz * dz
		if d2 < raio2:
			_alarme[i] = 1.0
			var inv_d: float = 1.0 / sqrt(d2 + TINY)
			_sdx[i] = dx * inv_d
			_sdy[i] = dy * inv_d
			_sdz[i] = dz * inv_d
			if _estado[i] == ESTADO_POUSADA and _susto_atraso[i] < 0.0:
				_susto_atraso[i] = sqrt(d2) * inv_r * 0.09
			elif _estado[i] == ESTADO_POUSANDO:
				_estado[i] = ESTADO_VOANDO


func _verificar_susto_pousadas(
	tem_jog: bool,
	jog_x: float,
	jog_y: float,
	jog_z: float,
	raio_jog_gaiv: float,
	raio_jog_pass: float
) -> void:
	var rg2: float = raio_jog_gaiv * raio_jog_gaiv
	var rp2: float = raio_jog_pass * raio_jog_pass
	var rs2: float = _susto_raio * _susto_raio
	var rper2: float = _perigo_raio * _perigo_raio
	var sx: float = _susto_pos.x
	var sy: float = _susto_pos.y
	var sz: float = _susto_pos.z
	var per_x: float = _perigo_pos.x
	var per_y: float = _perigo_pos.y
	var per_z: float = _perigo_pos.z

	for i: int in TOTAL_AVES:
		if _estado[i] != ESTADO_POUSADA or _susto_atraso[i] >= 0.0:
			continue
		var px: float = _px[i]
		var py: float = _py[i]
		var pz: float = _pz[i]
		var assustada: bool = false
		var fx_d: float = 0.0
		var fy_d: float = 0.0
		var fz_d: float = 0.0

		if tem_jog:
			var dx: float = px - jog_x
			var dz: float = pz - jog_z
			var d2_h: float = dx * dx + dz * dz
			var r2_j: float = rg2 if _especie[i] == ESPECIE_GAIVOTA else rp2
			if d2_h < r2_j and absf(py - jog_y) < 4.5:
				assustada = true
				var dy: float = py - jog_y
				var inv: float = 1.0 / sqrt(d2_h + dy * dy + TINY)
				fx_d += dx * inv
				fy_d += dy * inv
				fz_d += dz * inv

		if rs2 > 0.0:
			var dx: float = px - sx
			var dy: float = py - sy
			var dz: float = pz - sz
			var d2: float = dx * dx + dy * dy + dz * dz
			if d2 < rs2:
				assustada = true
				var inv: float = 1.0 / sqrt(d2 + TINY)
				fx_d += dx * inv
				fy_d += dy * inv
				fz_d += dz * inv

		if rper2 > 0.0:
			var dx: float = px - per_x
			var dy: float = py - per_y
			var dz: float = pz - per_z
			var d2: float = dx * dx + dy * dy + dz * dz
			if d2 < rper2:
				assustada = true
				var inv: float = 1.0 / sqrt(d2 + TINY)
				fx_d += dx * inv
				fy_d += dy * inv
				fz_d += dz * inv

		if assustada:
			_alarme[i] = 1.0
			_ha_alarme_ativo = true
			var m2: float = fx_d * fx_d + fy_d * fy_d + fz_d * fz_d
			if m2 > TINY:
				var inv_m: float = 1.0 / sqrt(m2)
				_sdx[i] = fx_d * inv_m
				_sdy[i] = fy_d * inv_m
				_sdz[i] = fz_d * inv_m
			else:
				var rumo: float = _rumo_pouso[i]
				_sdx[i] = -sin(rumo)
				_sdy[i] = 0.2
				_sdz[i] = -cos(rumo)
			_susto_atraso[i] = _semente[i] * 0.08


func _escolher_outro_pouso(i: int, esp: int, ev_x: float, ev_y: float, ev_z: float) -> void:
	var lista: PackedVector3Array = _pousos_gaivota if esp == ESPECIE_GAIVOTA else _pousos_passarinho
	var livres := _livres_g if esp == ESPECIE_GAIVOTA else _livres_p
	if livres.is_empty(): return
	var atual := _pouso_idx[i]
	var ant_pt := lista[atual]
	var melhor := -1
	var melhor_nota := -1.0
	var evitar := Vector3(ev_x, ev_y, ev_z)
	for k in livres.size():
		var pt := lista[livres[k]]
		var dist := pt.distance_to(ant_pt)
		var nota := pt.distance_to(evitar) + minf(dist,16.0)*.8 + (8.0 if dist>4.0 else 0.0)
		if nota > melhor_nota:
			melhor = k
			melhor_nota = nota
	var novo := livres[melhor]
	livres[melhor] = atual
	_definir_pouso_ave(i,esp,novo)


func _decolar(i: int, esp: int, df_x: float, df_y: float, df_z: float, com_alarme: bool) -> void:
	if com_alarme: SomDaCena.tocar("gaivota" if esp == ESPECIE_GAIVOTA else "passaro",Vector3(_px[i],_py[i],_pz[i]),-6.0)
	var h2: float = df_x * df_x + df_z * df_z
	var dx_h: float
	var dz_h: float
	if h2 < 0.01:
		var ang: float = _rumo_pouso[i] + _rng.randf_range(-0.6, 0.6)
		dx_h = -sin(ang)
		dz_h = -cos(ang)
	else:
		var inv_h: float = 1.0 / sqrt(h2)
		dx_h = df_x * inv_h
		dz_h = df_z * inv_h

	var vel_h: float = (6.2 if esp == ESPECIE_GAIVOTA else 5.2) if com_alarme else (4.8 if esp == ESPECIE_GAIVOTA else 3.8)
	var vel_y: float = (3.4 if esp == ESPECIE_GAIVOTA else 3.6) if com_alarme else 2.2
	_vx[i] = dx_h * vel_h
	_vy[i] = vel_y
	_vz[i] = dz_h * vel_h
	_fx[i] = 0.0
	_fy[i] = 2.0
	_fz[i] = 0.0
	_esforco[i] = 1.0
	_esforco_alvo[i] = 1.0
	_planando[i] = 0
	_planeio_t[i] = _rng.randf_range(1.6, 2.8) if esp == ESPECIE_GAIVOTA else _rng.randf_range(0.8, 1.5)
	_estado[i] = ESTADO_VOANDO
	_susto_atraso[i] = -1.0
	_sujo_vis[i] = 1
	_espera_pouso[i] = _rng.randf_range(7.0, 14.0) if esp == ESPECIE_GAIVOTA else _rng.randf_range(2.8, 5.2)
	if com_alarme:
		_alarme[i] = maxf(_alarme[i], 0.92)
		_ha_alarme_ativo = true
		_escolher_outro_pouso(i, esp, _px[i] - df_x * 4.0, _py[i] - df_y * 4.0, _pz[i] - df_z * 4.0)
	else:
		_escolher_outro_pouso(i, esp, _px[i], _py[i], _pz[i])


func _percepcao_pousada(
	i: int,
	esp: int,
	dt4: float,
	recolher_noite: bool,
	tem_jog: bool,
	jog_x: float,
	jog_y: float,
	jog_z: float,
	raio_jog_gaiv: float,
	raio_jog_pass: float
) -> void:
	var alarme: float = _alarme[i] * maxf(0.0, 1.0 - 0.45 * dt4)
	if recolher_noite:
		_alarme[i] = alarme * 0.5
		return

	var px: float = _px[i]
	var py: float = _py[i]
	var pz: float = _pz[i]
	var assustada: bool = false
	var dfx: float = 0.0
	var dfy: float = 0.0
	var dfz: float = 0.0

	if tem_jog:
		var raio_j: float = raio_jog_gaiv if esp == ESPECIE_GAIVOTA else raio_jog_pass
		var dx: float = px - jog_x
		var dz: float = pz - jog_z
		var d2_h: float = dx * dx + dz * dz
		if d2_h < raio_j * raio_j and absf(py - jog_y) < 4.5:
			assustada = true
			var dy: float = py - jog_y
			var inv: float = 1.0 / sqrt(d2_h + dy * dy + TINY)
			dfx += dx * inv
			dfy += dy * inv
			dfz += dz * inv

	if assustada:
		alarme = 1.0
		_ha_alarme_ativo = true
		var m2: float = dfx * dfx + dfy * dfy + dfz * dfz
		if m2 > TINY:
			var inv_m: float = 1.0 / sqrt(m2)
			_sdx[i] = dfx * inv_m
			_sdy[i] = dfy * inv_m
			_sdz[i] = dfz * inv_m
		else:
			var rumo: float = _rumo_pouso[i]
			_sdx[i] = -sin(rumo)
			_sdy[i] = 0.2
			_sdz[i] = -cos(rumo)
		if _susto_atraso[i] < 0.0:
			_susto_atraso[i] = _semente[i] * 0.08
	elif _ha_alarme_ativo and _susto_atraso[i] < 0.0:
		var viz_al: float = _maior_alarme_vizinho(i, esp, px, py, pz)
		if viz_al > 0.55:
			alarme = maxf(alarme, viz_al * 0.94)
			var rumo_v: float = _rumo_pouso[i]
			_susto_atraso[i] = 0.03 + _semente[i] * 0.08
			_sdx[i] = -sin(rumo_v)
			_sdy[i] = 0.3
			_sdz[i] = -cos(rumo_v)

	_alarme[i] = alarme

	if _susto_atraso[i] >= 0.0:
		return

	# Decolagem espontanea durante o dia para dar vida continua ao porto
	var esp_t: float = _espera_pouso[i] - dt4
	if esp_t <= 0.0:
		var chance: float = 0.55 if esp == ESPECIE_GAIVOTA else 0.35
		if _rng.randf() < chance:
			var rumo_d: float = _rumo_pouso[i]
			_decolar(i, esp, -sin(rumo_d), 0.2, -cos(rumo_d), false)
			return
		esp_t = _rng.randf_range(5.0, 14.0)
	_espera_pouso[i] = esp_t


func _percepcao_voo(
	i: int,
	esp: int,
	est: int,
	dt4: float,
	recolher_noite: bool,
	tem_jog: bool,
	jog_x: float,
	jog_y: float,
	jog_z: float,
	raio_jog_gaiv: float,
	raio_jog_pass: float
) -> void:
	var px: float = _px[i]
	var py: float = _py[i]
	var pz: float = _pz[i]
	var vx: float = _vx[i]
	var vy: float = _vy[i]
	var vz: float = _vz[i]
	var alarme: float = _alarme[i] * maxf(0.0, 1.0 - (1.4 if recolher_noite else 0.38) * dt4)
	var pousando: bool = (est == ESTADO_POUSANDO)

	if pousando and alarme > 0.45 and not recolher_noite:
		pousando = false

	if not pousando:
		if recolher_noite:
			pousando = true
		else:
			var esp_t: float = _espera_pouso[i] - dt4
			_espera_pouso[i] = esp_t
			if esp_t <= 0.0 and alarme < 0.08:
				pousando = true

	var alx: float = _alx[i]
	var aly: float = _aly[i]
	var alz: float = _alz[i]
	var adx: float = alx - px
	var adz: float = alz - pz
	var dist_h: float = sqrt(adx * adx + adz * adz + TINY)

	var fx: float = 0.0
	var fy: float = 0.0
	var fz: float = 0.0

	# Consulta vizinhos (pula na aproximacao final do pouso para nao disputar/orbitar)
	if (not pousando) or dist_h > 2.2:
		_olhar_em_volta(i, esp, px, py, pz)
		fx = _viz_ax * 3.0
		fy = _viz_ay * 3.0
		fz = _viz_az * 3.0
	else:
		_viz_cont = 0

	# Desvio de perigo externo (regra "hawk")
	if _perigo_raio > 0.0:
		var dpx: float = px - _perigo_pos.x
		var dpy: float = py - _perigo_pos.y
		var dpz: float = pz - _perigo_pos.z
		var d_p: float = sqrt(dpx * dpx + dpy * dpy + dpz * dpz + TINY)
		if d_p < _perigo_raio:
			var emp_p: float = 48.0 * (1.0 - d_p / _perigo_raio) / d_p
			fx += dpx * emp_p
			fy += dpy * emp_p + 4.0
			fz += dpz * emp_p
			alarme = 1.0

	# Desvio de susto explicito
	if _susto_raio > 0.0:
		var dsx: float = px - _susto_pos.x
		var dsy: float = py - _susto_pos.y
		var dsz: float = pz - _susto_pos.z
		var d_s: float = sqrt(dsx * dsx + dsy * dsy + dsz * dsz + TINY)
		if d_s < _susto_raio:
			var emp_s: float = 55.0 * (1.0 - d_s / _susto_raio) / d_s
			fx += dsx * emp_s
			fy += maxf(dsy * emp_s, 0.0) + 5.0
			fz += dsz * emp_s
			alarme = 1.0

	# Desvio suave do jogador em voo rasante
	if tem_jog and not recolher_noite:
		var raio_j: float = (raio_jog_gaiv if esp == ESPECIE_GAIVOTA else raio_jog_pass) * 0.75
		var djx: float = px - jog_x
		var djy: float = py - (jog_y + 1.0)
		var djz: float = pz - jog_z
		var d_j: float = sqrt(djx * djx + djy * djy + djz * djz + TINY)
		if d_j < raio_j:
			var emp_j: float = 28.0 * (1.0 - d_j / raio_j) / d_j
			fx += djx * emp_j
			fy += absf(djy) * emp_j + 4.5
			fz += djz * emp_j
			alarme = maxf(alarme, 0.75)

	if pousando:
		# Arco de aproximacao suave subindo com antecedencia sobre casas no trajeto
		var arco_y: float = clampf(dist_h * 0.22 - 0.25, 0.0, 4.2)
		var y_alvo: float = aly + arco_y
		if dist_h > 1.8:
			var dir_x: float = adx / dist_h
			var dir_z: float = adz / dist_h
			var s1: float = minf(1.4, dist_h * 0.45)
			var s2: float = minf(3.6, dist_h * 0.85)
			var t_max: float = _teto_em(px, pz, true)
			var t1: float = _teto_em(px + dir_x * s1, pz + dir_z * s1, true)
			var t2: float = _teto_em(px + dir_x * s2, pz + dir_z * s2, true)
			if t1 > t_max:
				t_max = t1
			if t2 > t_max:
				t_max = t2
			var piso_f: float = _piso_bilinear(px + dir_x * s1, pz + dir_z * s1)
			if t_max > piso_f + 0.35:
				y_alvo = maxf(y_alvo, t_max + 1.35)
		var dy: float = y_alvo - py
		var dist_3d: float = sqrt(adx * adx + dy * dy + adz * adz + TINY)
		var vel_teto: float = 9.4 if recolher_noite else 8.8
		var vel_des: float = clampf(1.2 + dist_3d * 1.1, 1.0, vel_teto) / dist_3d
		var peso_sep: float = 0.0 if (dist_h < 2.2 or recolher_noite) else 0.18
		fx = fx * peso_sep + (adx * vel_des - vx) * 4.8
		fy = fy * peso_sep + (dy * vel_des - vy) * 4.8
		fz = fz * peso_sep + (adz * vel_des - vz) * 4.8
	else:
		# Regras de bando-mit: alinhar (1.7) + juntar (0.9)
		if _viz_cont > 0:
			var inv_n: float = 1.0 / float(_viz_cont)
			fx += (_viz_vx * inv_n - vx) * 1.7 + (_viz_ox * inv_n) * 0.9
			fy += (_viz_vy * inv_n - vy) * 1.7 + (_viz_oy * inv_n) * 0.9
			fz += (_viz_vz * inv_n - vz) * 1.7 + (_viz_oz * inv_n) * 0.9

		# Ponto favorito ao longo da curva Bezier quadratica (favouriteSpot do bando-mit)
		var idx_esp: int = i if esp == ESPECIE_GAIVOTA else (i - QTD_GAIVOTAS)
		var inv_qtd: float = (1.0 / float(QTD_GAIVOTAS)) if esp == ESPECIE_GAIVOTA else (1.0 / float(QTD_PASSARINHOS))
		var t_b: float = float(idx_esp) * inv_qtd
		var s_b: float = 1.0 - t_b
		var a_b: float = s_b * s_b
		var b_b: float = 2.0 * s_b * t_b
		var c_b: float = t_b * t_b
		var p0: Vector3 = _rota_g0 if esp == ESPECIE_GAIVOTA else _rota_p0
		var p1: Vector3 = _rota_g1 if esp == ESPECIE_GAIVOTA else _rota_p1
		var p2: Vector3 = _rota_g2 if esp == ESPECIE_GAIVOTA else _rota_p2
		var espalha: float = 1.21 if esp == ESPECIE_GAIVOTA else 0.704
		var spot_x: float = p0.x * a_b + p1.x * b_b + p2.x * c_b + (float(idx_esp % 11) - 5.0) * espalha
		var spot_y: float = p0.y * a_b + p1.y * b_b + p2.y * c_b + (float(idx_esp % 7) - 3.0) * 0.45
		var spot_z: float = p0.z * a_b + p1.z * b_b + p2.z * c_b + (float(idx_esp % 9) - 4.0) * espalha

		var sx: float = spot_x - px
		var sy: float = spot_y - py
		var sz: float = spot_z - pz
		var sdist: float = sqrt(sx * sx + sy * sy + sz * sz + TINY)
		var inv_sd: float = 1.0 / sdist
		var puxa: float = clampf(sdist * 0.22, 0.0, 6.8) * inv_sd
		var giro: float = (1.8 if esp == ESPECIE_GAIVOTA else 1.3) * inv_sd
		fx += sx * puxa + sz * giro
		fy += sy * puxa * 1.5 - vy * 0.75
		fz += sz * puxa - sx * giro

		# Suavizacao de bordas da area de voo
		var b_min_x: float = _area_voo.position.x + 4.0
		var b_max_x: float = _area_voo.end.x - 4.0
		var b_min_z: float = _area_voo.position.z + 4.0
		var b_max_z: float = _area_voo.end.z - 4.0
		if px < b_min_x:
			fx += (b_min_x - px) * 3.0
		elif px > b_max_x:
			fx -= (px - b_max_x) * 3.0
		if pz < b_min_z:
			fz += (b_min_z - pz) * 3.0
		elif pz > b_max_z:
			fz -= (pz - b_max_z) * 3.0
		if py > _teto_ceu:
			fy -= (py - _teto_ceu) * 3.5

		# Leve variacao organica sem jitter
		var t_ruido: float = _tempo * 1.3 + _semente[i] * TAU
		fx += sin(t_ruido) * 1.1
		fy += cos(t_ruido * 1.3) * 0.65
		fz += cos(t_ruido * 0.9) * 1.1

		# Repulsao preventiva do chao/mar/telhados APENAS em voo livre (nunca em pouso!)
		var midx: int = clampi(int(pz - _mapa_min_z + 0.5), 0, _mz - 1) * _mx + clampi(int(px - _mapa_min_x + 0.5), 0, _mx - 1)
		var piso_base: float = _mapa_piso[midx]
		var margem_voo: float = 1.6 if esp == ESPECIE_GAIVOTA else 0.95
		var piso_min: float = piso_base + margem_voo
		if _mapa_tem_casa_dil[midx] != 0:
			var margem_teto: float = 0.85 if esp == ESPECIE_GAIVOTA else 0.65
			piso_min = maxf(piso_min, _mapa_teto_dil[midx] + margem_teto)
		if py < piso_min + 1.8:
			fy += (piso_min + 1.8 - py) * 9.5

	# Limite de aceleracao (bando-mit)
	var f_mag2: float = fx * fx + fy * fy + fz * fz
	var f_lim: float = 24.0 + alarme * 20.0
	if f_mag2 > f_lim * f_lim:
		var kf: float = f_lim / sqrt(f_mag2)
		fx *= kf
		fy *= kf
		fz *= kf

	_fx[i] = fx
	_fy[i] = fy
	_fz[i] = fz
	_alarme[i] = alarme
	_estado[i] = ESTADO_POUSANDO if pousando else ESTADO_VOANDO

	# Inclinacao lateral (bank) e esforco alvo
	var flat: float = sqrt(vx * vx + vz * vz + TINY)
	var lateral: float = (fx * vz - fz * vx) / flat
	var frente: float = (fx * vx + fz * vz) / flat
	var incl_lim: float = 0.85 if esp == ESPECIE_GAIVOTA else 0.70
	_incl_alvo[i] = clampf(lateral * 0.075, -incl_lim, incl_lim)

	var pt_pl: float = _planeio_t[i] - dt4
	if pt_pl <= 0.0:
		if _planando[i] == 1:
			_planando[i] = 0
			pt_pl = _rng.randf_range(1.6, 3.0) if esp == ESPECIE_GAIVOTA else _rng.randf_range(0.9, 1.8)
		else:
			_planando[i] = 1
			pt_pl = _rng.randf_range(2.6, 5.2) if esp == ESPECIE_GAIVOTA else _rng.randf_range(0.35, 0.70)
	_planeio_t[i] = pt_pl

	var pode_planar: bool = (not pousando) and alarme < 0.22 and vy < 0.55 and vy > -2.4 and _planando[i] == 1
	if pode_planar:
		_esforco_alvo[i] = 0.0
	else:
		_esforco_alvo[i] = clampf(0.45 + vy * 0.11 + frente * 0.035 + alarme * 0.45 + (0.35 if pousando else 0.0), 0.18, 1.0)


func _integrar_todas(dt: float, recolher_noite: bool) -> void:
	var mx: int = _mx
	var mx_1: int = mx - 1
	var mx_2: float = float(mx - 2)
	var mz_1: int = _mz - 1
	var mz_2: float = float(_mz - 2)
	var m_min_x: float = _mapa_min_x
	var m_min_z: float = _mapa_min_z
	var mar_y: float = _mar_y
	var min_y_abs: float = mar_y + 0.02
	var v_min_x: float = _voo_min_x
	var v_max_x: float = _voo_max_x
	var v_min_z: float = _voo_min_z
	var v_max_z: float = _voo_max_z
	var v_max_y: float = _voo_max_y
	var ease_incl: float = clampf(5.0 * dt, 0.0, 1.0)
	var ease_esf: float = clampf(4.5 * dt, 0.0, 1.0)
	var passo_pouso_max: float = 1.8 * dt

	for i: int in TOTAL_AVES:
		var est: int = _estado[i]
		var esp: int = _especie[i]

		# Caminho rapido para aves pousadas
		if est == ESTADO_POUSADA:
			var atraso: float = _susto_atraso[i]
			if atraso >= 0.0:
				atraso -= dt
				_susto_atraso[i] = atraso
				if atraso <= 0.0:
					_decolar(i, esp, _sdx[i], _sdy[i], _sdz[i], true)
					continue
			if _sujo_vis[i] == 0:
				continue

			# Acomodacao final suave sobre o pouso
			var px0: float = _px[i]
			var py0: float = _py[i]
			var pz0: float = _pz[i]
			var dxp: float = _alx[i] - px0
			var dyp: float = _aly[i] - py0
			var dzp: float = _alz[i] - pz0
			var dist_p2: float = dxp * dxp + dyp * dyp + dzp * dzp
			var chegou_pos: bool = false
			if dist_p2 > passo_pouso_max * passo_pouso_max:
				var inv_dp: float = passo_pouso_max / sqrt(dist_p2)
				px0 += dxp * inv_dp
				py0 += dyp * inv_dp
				pz0 += dzp * inv_dp
			else:
				px0 = _alx[i]
				py0 = _aly[i]
				pz0 = _alz[i]
				chegou_pos = true

			var piso_p: float = _aly[i] if _costa else _piso_bilinear(px0, pz0) + 0.01
			if py0 < piso_p:
				py0 = piso_p
			_px[i] = px0
			_py[i] = py0
			_pz[i] = pz0

			var dob: float = clampf(_dobrar[i] + 3.8 * dt, 0.0, 1.0)
			var inc: float = _inclinacao[i] * maxf(0.0, 1.0 - 7.0 * dt)
			var esf: float = maxf(0.0, _esforco[i] - 4.0 * dt)
			_dobrar[i] = dob
			_inclinacao[i] = inc
			_esforco[i] = esf
			if chegou_pos and dob >= 0.999 and absf(inc) < 0.005 and esf <= 0.001:
				_sujo_vis[i] = 2  # grava a pose final uma vez e depois fica estatica
			else:
				_sujo_vis[i] = 1
			continue

		# Aves em voo ou pousando
		var px: float = _px[i]
		var py: float = _py[i]
		var pz: float = _pz[i]
		var vx: float = _vx[i]
		var vy: float = _vy[i]
		var vz: float = _vz[i]
		var fx: float = _fx[i]
		var fy: float = _fy[i]
		var fz: float = _fz[i]

		if recolher_noite and est == ESTADO_VOANDO:
			est = ESTADO_POUSANDO
			_estado[i] = ESTADO_POUSANDO

		var pousando: bool = (est == ESTADO_POUSANDO)
		var alx: float = _alx[i]
		var aly: float = _aly[i]
		var alz: float = _alz[i]
		var adx: float = alx - px
		var adz: float = alz - pz
		var dist_h2: float = adx * adx + adz * adz

		if pousando:
			var ady: float = aly - py
			var dist_3d2: float = dist_h2 + ady * ady
			var chegou := dist_3d2 < 0.2025 or (dist_h2 < 0.1444 and absf(ady) < 0.45)
			if _costa:
				chegou = dist_h2 < .018 and absf(ady) < .24
			if chegou:
				var inv_h: float = 1.0 / sqrt(vx * vx + vz * vz + TINY)
				_rumo_pouso[i] = atan2(-vx, -vz)
				_vx[i] = vx * inv_h * 0.1
				_vy[i] = 0.0
				_vz[i] = vz * inv_h * 0.1
				_estado[i] = ESTADO_POUSADA
				_sujo_vis[i] = 1
				_espera_pouso[i] = _rng.randf_range(8.0, 22.0) if esp == ESPECIE_GAIVOTA else _rng.randf_range(7.0, 18.0)
				continue

			# Aproximacao final a 60 Hz para pouso cirurgico sem overshoot
			if dist_h2 < 6.76:
				var dist_h: float = sqrt(dist_h2 + TINY)
				var y_al: float = aly + clampf(dist_h * 0.18 - 0.18, 0.0, 1.2)
				if _costa:
					# Descer por cima do apoio só quando o corpo já passou da borda.
					var crista := maxf(aly+.5,_teto_em(px,pz,true)+.65)
					y_al = lerpf(aly,crista,smoothstep(.15,1.15,dist_h))
				elif dist_h > 0.9:
					var t_meio: float = _teto_em(px + adx * 0.5, pz + adz * 0.5, false)
					if t_meio > aly + 0.5:
						y_al = maxf(y_al, t_meio + 0.9)
				var dy_f: float = y_al - py
				var d3: float = sqrt(dist_h2 + dy_f * dy_f + TINY)
				var vd: float = clampf(0.9 + d3 * 1.4, 0.8, 6.0) / d3
				fx = (adx * vd - vx) * 5.2
				fy = (dy_f * vd - vy) * 5.2
				fz = (adz * vd - vz) * 5.2

		var vel_min: float = 0.6 if pousando else (4.4 if esp == ESPECIE_GAIVOTA else 3.4)
		var vel_max: float = ((9.6 if recolher_noite else 9.2) if esp == ESPECIE_GAIVOTA else (9.2 if recolher_noite else 7.4)) + _alarme[i] * 2.4

		var nx: float = vx + fx * dt
		var ny: float = vy + fy * dt
		var nz: float = vz + fz * dt
		var spd: float = sqrt(nx * nx + ny * ny + nz * nz + TINY)
		var ks: float = clampf(spd, vel_min, vel_max) / spd
		nx *= ks
		ny *= ks
		nz *= ks

		var npx: float = clampf(px + nx * dt, v_min_x, v_max_x)
		var npy: float = clampf(py + ny * dt, min_y_abs, v_max_y)
		var npz: float = clampf(pz + nz * dt, v_min_z, v_max_z)

		# Protecao rigida inline: piso rapido (bilinear so quando perto do chao) + teto de casas
		var mix: int = clampi(int(npx - m_min_x + 0.5), 0, mx_1)
		var miz: int = clampi(int(npz - m_min_z + 0.5), 0, mz_1)
		var midx: int = miz * mx + mix
		var piso_n: float = _mapa_piso[midx]
		if npy < piso_n + 1.4:
			var fx_m: float = clampf(npx - m_min_x, 0.0, mx_2)
			var fz_m: float = clampf(npz - m_min_z, 0.0, mz_2)
			var ix0: int = int(fx_m)
			var iz0: int = int(fz_m)
			var tx: float = fx_m - float(ix0)
			var tz: float = fz_m - float(iz0)
			var row0: int = iz0 * mx + ix0
			var row1: int = row0 + mx
			var p0: float = _mapa_piso[row0]
			var p1: float = _mapa_piso[row0 + 1]
			var p2: float = _mapa_piso[row1]
			var p3: float = _mapa_piso[row1 + 1]
			piso_n = (p0 + (p1 - p0) * tx) * (1.0 - tz) + (p2 + (p3 - p2) * tx) * tz

		var usar_dil: bool = (not pousando) or dist_h2 > 4.84
		var tem_casa_n: bool = (_mapa_tem_casa_dil[midx] != 0) if usar_dil else (_mapa_tem_casa[midx] != 0)
		var min_y_seguro: float = piso_n + 0.03
		if tem_casa_n:
			var teto_n: float = _mapa_teto_dil[midx] if usar_dil else _mapa_teto[midx]
			min_y_seguro = maxf(min_y_seguro, teto_n + (0.04 if pousando else 0.45))
		elif not pousando:
			min_y_seguro = maxf(min_y_seguro, piso_n + 0.55)

		if _costa:
			var alto := maxf(_mapa_teto_dil[midx], mar_y) + .42
			min_y_seguro = alto
			tem_casa_n = true
			if pousando and dist_h2 < 1.0:
				var falta := Vector2(npx-alx,npz-alz).length()
				min_y_seguro = lerpf(aly,alto,smoothstep(.13,.62,falta))
				tem_casa_n = false

		if npy < min_y_seguro:
			if tem_casa_n and (min_y_seguro - npy) > 0.20:
				npx = px
				npz = pz
				nx = -nx * 0.35
				nz = -nz * 0.35
				ny = maxf(ny, 4.2)
				npy = maxf(py + ny * dt, _piso_bilinear(px, pz) + 0.05)
			else:
				npy = min_y_seguro
				if ny < 0.0:
					ny = absf(ny) * 0.35

		# Teto absoluto de deslocacao por quadro (garante movimento sem saltos)
		var mx_d: float = npx - px
		var my_d: float = npy - py
		var mz_d: float = npz - pz
		var mov2: float = mx_d * mx_d + my_d * my_d + mz_d * mz_d
		var max_mov: float = (vel_max + 0.5) * dt
		if mov2 > max_mov * max_mov:
			var km: float = max_mov / sqrt(mov2)
			npx = px + mx_d * km
			npy = py + my_d * km
			npz = pz + mz_d * km

		_px[i] = npx
		_py[i] = npy
		_pz[i] = npz
		_vx[i] = nx
		_vy[i] = ny
		_vz[i] = nz

		if _dobrar[i] > 0.0:
			var dob_n: float = _dobrar[i] - 4.8 * dt
			_dobrar[i] = dob_n if dob_n > 0.0 else 0.0
		_inclinacao[i] += (_incl_alvo[i] - _inclinacao[i]) * ease_incl
		var esf_n: float = _esforco[i] + (_esforco_alvo[i] - _esforco[i]) * ease_esf
		_esforco[i] = esf_n

		# Avanco inline da fase das asas
		var fase: float = _fase[i]
		if esf_n < 0.10:
			var step_f: float = 1.4 * dt
			if fase < 0.5:
				fase = fase - step_f if fase > step_f else 0.0
			else:
				fase = fase + step_f if (1.0 - fase) > step_f else 0.0
		else:
			if esp == ESPECIE_GAIVOTA:
				fase += dt * (1.9 + esf_n * 2.4)
			else:
				fase += dt * (3.8 + esf_n * 4.6)
			if fase >= 1.0:
				fase -= 1.0
		_fase[i] = fase
		_sujo_vis[i] = 1


# =============================================================================
# SINCRONIZACAO EM LOTE DOS 2 MULTIMESHES VIA MultiMesh.buffer (ZERO Basis/atan2)
# =============================================================================

# Envia para a GPU apenas as aves que podem entrar na imagem. A margem
# inclui a ponta das asas. Os 100 estados de voo e as reservas permanecem.
func _desenhar(mm: MultiMesh, dados: PackedFloat32Array, mudou: bool, margem: float, perto: Mesh, longe: Mesh) -> void:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() and is_processing() else null
	if cam == null:
		if mm.mesh != perto: mm.mesh = perto
		if mudou or mm.visible_instance_count != mm.instance_count:
			mm.visible_instance_count = mm.instance_count
			mm.buffer = dados
		return
	var planos := cam.get_frustum()
	var olho := cam.global_position
	var distancia2 := INF
	var visiveis := PackedFloat32Array()
	for i in mm.instance_count:
		var j := i * BUF_STRIDE
		var p := Vector3(dados[j+3],dados[j+7],dados[j+11])
		var incluir := true
		for plano: Plane in planos:
			if plano.distance_to(p) > margem:
				incluir = false
				break
		if incluir:
			distancia2 = minf(distancia2,olho.distance_squared_to(p))
			visiveis.append_array(dados.slice(j,j+BUF_STRIDE))
	var n := visiveis.size()/BUF_STRIDE
	if mm.visible_instance_count != n: mm.visible_instance_count = n
	if n > 0:
		# Um nível por espécie, escolhido pela ave visível mais próxima.
		# A margem de troca evita alternância rápida na borda.
		var limite := margem * (7.5 if mm.mesh == perto else 6.0)
		var modelo := perto if distancia2 <= limite*limite or cam.projection != Camera3D.PROJECTION_PERSPECTIVE else longe
		if mm.mesh != modelo: mm.mesh = modelo
		visiveis.resize(dados.size())
		mm.buffer = visiveis


func atualizar_visual() -> void:
	if not _preparado:
		return

	var px_a: PackedFloat32Array = _px
	var py_a: PackedFloat32Array = _py
	var pz_a: PackedFloat32Array = _pz
	var vx_a: PackedFloat32Array = _vx
	var vy_a: PackedFloat32Array = _vy
	var vz_a: PackedFloat32Array = _vz
	var esc_a: PackedFloat32Array = _escala
	var dob_a: PackedFloat32Array = _dobrar
	var inc_a: PackedFloat32Array = _inclinacao
	var rumo_a: PackedFloat32Array = _rumo_pouso
	var fase_a: PackedFloat32Array = _fase
	var esf_a: PackedFloat32Array = _esforco
	var sem_a: PackedFloat32Array = _semente
	var est_a: PackedInt32Array = _estado

	var mudou_g: bool = false
	var o: int = 0
	var i: int = 0
	while i < QTD_GAIVOTAS:
		var sujo: int = _sujo_vis[i]
		if sujo == 0:
			i += 1
			o += BUF_STRIDE
			continue

		var px: float = px_a[i]
		var py: float = py_a[i]
		var pz: float = pz_a[i]
		var esc: float = esc_a[i]
		var dobrar: float = dob_a[i]

		if est_a[i] == ESTADO_POUSADA and dobrar > 0.85:
			var rumo: float = rumo_a[i]
			var cy: float = cos(rumo) * esc
			var sy: float = sin(rumo) * esc
			_buf_g[o + 0] = cy;  _buf_g[o + 1] = 0.0; _buf_g[o + 2] = sy;  _buf_g[o + 3] = px
			_buf_g[o + 4] = 0.0; _buf_g[o + 5] = esc; _buf_g[o + 6] = 0.0; _buf_g[o + 7] = py
			_buf_g[o + 8] = -sy; _buf_g[o + 9] = 0.0; _buf_g[o + 10] = cy; _buf_g[o + 11] = pz
		else:
			var vx: float = vx_a[i]
			var vy: float = vy_a[i]
			var vz: float = vz_a[i]
			var inv_flat: float = 1.0 / sqrt(vx * vx + vz * vz + TINY)
			var fxh: float = vx * inv_flat
			var fzh: float = vz * inv_flat

			var inv_dob: float = 1.0 - dobrar
			var slope: float = clampf(vy * inv_flat, -0.57, 0.63) * inv_dob
			var cp: float = 1.0
			var sp: float = 0.0
			if slope > 0.01 or slope < -0.01:
				var inv_l: float = 1.0 / sqrt(1.0 + slope * slope)
				cp = inv_l
				sp = slope * inv_l

			var x0x: float = -fzh
			var x0z: float = fxh
			var y0x: float = -fxh * sp
			var y0z: float = -fzh * sp

			var roll: float = inc_a[i] * inv_dob
			if roll > -0.01 and roll < 0.01:
				_buf_g[o + 0] = x0x * esc; _buf_g[o + 1] = y0x * esc; _buf_g[o + 2] = -fxh * cp * esc; _buf_g[o + 3] = px
				_buf_g[o + 4] = 0.0;       _buf_g[o + 5] = cp * esc;  _buf_g[o + 6] = -sp * esc;       _buf_g[o + 7] = py
				_buf_g[o + 8] = x0z * esc; _buf_g[o + 9] = y0z * esc; _buf_g[o + 10] = -fzh * cp * esc; _buf_g[o + 11] = pz
			else:
				var cr: float = cos(roll) * esc
				var sr: float = sin(roll) * esc
				_buf_g[o + 0] = x0x * cr - y0x * sr; _buf_g[o + 1] = x0x * sr + y0x * cr; _buf_g[o + 2] = -fxh * cp * esc; _buf_g[o + 3] = px
				_buf_g[o + 4] = -cp * sr;            _buf_g[o + 5] = cp * cr;             _buf_g[o + 6] = -sp * esc;       _buf_g[o + 7] = py
				_buf_g[o + 8] = x0z * cr - y0z * sr; _buf_g[o + 9] = x0z * sr + y0z * cr; _buf_g[o + 10] = -fzh * cp * esc; _buf_g[o + 11] = pz

		_buf_g[o + 16] = fase_a[i]
		_buf_g[o + 17] = esf_a[i]
		_buf_g[o + 18] = dobrar
		_buf_g[o + 19] = sem_a[i]
		mudou_g = true
		if sujo == 2:
			_sujo_vis[i] = 0
		i += 1
		o += BUF_STRIDE

	_desenhar(_mm_gaivotas,_buf_g,mudou_g,1.05,_g_perto,_g_longe)

	var mudou_p: bool = false
	o = 0
	i = QTD_GAIVOTAS
	while i < TOTAL_AVES:
		var sujo: int = _sujo_vis[i]
		if sujo == 0:
			i += 1
			o += BUF_STRIDE
			continue

		var px: float = px_a[i]
		var py: float = py_a[i]
		var pz: float = pz_a[i]
		var esc: float = esc_a[i]
		var dobrar: float = dob_a[i]

		if est_a[i] == ESTADO_POUSADA and dobrar > 0.85:
			var rumo: float = rumo_a[i]
			var cy: float = cos(rumo) * esc
			var sy: float = sin(rumo) * esc
			_buf_p[o + 0] = cy;  _buf_p[o + 1] = 0.0; _buf_p[o + 2] = sy;  _buf_p[o + 3] = px
			_buf_p[o + 4] = 0.0; _buf_p[o + 5] = esc; _buf_p[o + 6] = 0.0; _buf_p[o + 7] = py
			_buf_p[o + 8] = -sy; _buf_p[o + 9] = 0.0; _buf_p[o + 10] = cy; _buf_p[o + 11] = pz
		else:
			var vx: float = vx_a[i]
			var vy: float = vy_a[i]
			var vz: float = vz_a[i]
			var inv_flat: float = 1.0 / sqrt(vx * vx + vz * vz + TINY)
			var fxh: float = vx * inv_flat
			var fzh: float = vz * inv_flat

			var inv_dob: float = 1.0 - dobrar
			var slope: float = clampf(vy * inv_flat, -0.57, 0.63) * inv_dob
			var cp: float = 1.0
			var sp: float = 0.0
			if slope > 0.01 or slope < -0.01:
				var inv_l: float = 1.0 / sqrt(1.0 + slope * slope)
				cp = inv_l
				sp = slope * inv_l

			var x0x: float = -fzh
			var x0z: float = fxh
			var y0x: float = -fxh * sp
			var y0z: float = -fzh * sp

			var roll: float = inc_a[i] * inv_dob
			if roll > -0.01 and roll < 0.01:
				_buf_p[o + 0] = x0x * esc; _buf_p[o + 1] = y0x * esc; _buf_p[o + 2] = -fxh * cp * esc; _buf_p[o + 3] = px
				_buf_p[o + 4] = 0.0;       _buf_p[o + 5] = cp * esc;  _buf_p[o + 6] = -sp * esc;       _buf_p[o + 7] = py
				_buf_p[o + 8] = x0z * esc; _buf_p[o + 9] = y0z * esc; _buf_p[o + 10] = -fzh * cp * esc; _buf_p[o + 11] = pz
			else:
				var cr: float = cos(roll) * esc
				var sr: float = sin(roll) * esc
				_buf_p[o + 0] = x0x * cr - y0x * sr; _buf_p[o + 1] = x0x * sr + y0x * cr; _buf_p[o + 2] = -fxh * cp * esc; _buf_p[o + 3] = px
				_buf_p[o + 4] = -cp * sr;            _buf_p[o + 5] = cp * cr;             _buf_p[o + 6] = -sp * esc;       _buf_p[o + 7] = py
				_buf_p[o + 8] = x0z * cr - y0z * sr; _buf_p[o + 9] = x0z * sr + y0z * cr; _buf_p[o + 10] = -fzh * cp * esc; _buf_p[o + 11] = pz

		_buf_p[o + 16] = fase_a[i]
		_buf_p[o + 17] = esf_a[i]
		_buf_p[o + 18] = dobrar
		_buf_p[o + 19] = sem_a[i]
		mudou_p = true
		if sujo == 2:
			_sujo_vis[i] = 0
		i += 1
		o += BUF_STRIDE

	_desenhar(_mm_passarinhos,_buf_p,mudou_p,.56,_p_perto,_p_longe)


# =============================================================================
# MALHAS PROCEDURAIS ORIGINAIS (GAIVOTA E PASSARINHO, PINTADAS NOS VERTICES)
# =============================================================================

## Adiciona triangulo garantindo orientacao CW (padrao front-face Godot) contra normal media.
func _tri(
	st: SurfaceTool,
	p0: Vector3, p1: Vector3, p2: Vector3,
	n0: Vector3, n1: Vector3, n2: Vector3,
	c0: Color, c1: Color, c2: Color,
	uv0: Vector2, uv1: Vector2, uv2: Vector2
) -> void:
	var n_med: Vector3 = n0 + n1 + n2
	var cruz: Vector3 = (p1 - p0).cross(p2 - p0)
	if cruz.dot(n_med) > 0.0:
		st.set_normal(n0); st.set_color(c0); st.set_uv(uv0); st.add_vertex(p0)
		st.set_normal(n2); st.set_color(c2); st.set_uv(uv2); st.add_vertex(p2)
		st.set_normal(n1); st.set_color(c1); st.set_uv(uv1); st.add_vertex(p1)
	else:
		st.set_normal(n0); st.set_color(c0); st.set_uv(uv0); st.add_vertex(p0)
		st.set_normal(n1); st.set_color(c1); st.set_uv(uv1); st.add_vertex(p1)
		st.set_normal(n2); st.set_color(c2); st.set_uv(uv2); st.add_vertex(p2)


func _add_elipsoide(
	st: SurfaceTool,
	centro: Vector3,
	raios: Vector3,
	rot: Basis,
	segs_u: int,
	segs_v: int,
	fn_cor: Callable,
	uv_val: Vector2
) -> void:
	var anel: int = segs_u + 1
	var verts: PackedVector3Array = PackedVector3Array()
	var norms: PackedVector3Array = PackedVector3Array()
	var cols: PackedColorArray = PackedColorArray()
	verts.resize((segs_v + 1) * anel)
	norms.resize((segs_v + 1) * anel)
	cols.resize((segs_v + 1) * anel)

	for iv: int in segs_v + 1:
		var fv: float = float(iv) / float(segs_v)
		var phi: float = -PI * 0.5 + PI * fv
		var cp: float = cos(phi)
		var sp: float = sin(phi)
		for iu: int in anel:
			var fu: float = float(iu) / float(segs_u)
			var th: float = TAU * fu
			var d: Vector3 = Vector3(cos(th) * cp, sp, sin(th) * cp)
			var lp: Vector3 = Vector3(d.x * raios.x, d.y * raios.y, d.z * raios.z)
			var nl: Vector3 = Vector3(
				d.x / maxf(raios.x, 0.001),
				d.y / maxf(raios.y, 0.001),
				d.z / maxf(raios.z, 0.001)
			).normalized()
			var idx: int = iv * anel + iu
			verts[idx] = centro + rot * lp
			norms[idx] = (rot * nl).normalized()
			cols[idx] = fn_cor.call(lp, d) as Color

	for iv: int in segs_v:
		for iu: int in segs_u:
			var a: int = iv * anel + iu
			var b: int = a + 1
			var c: int = a + anel
			var d_i: int = c + 1
			if iv > 0:
				_tri(st, verts[a], verts[b], verts[c], norms[a], norms[b], norms[c], cols[a], cols[b], cols[c], uv_val, uv_val, uv_val)
			if iv < segs_v - 1:
				_tri(st, verts[b], verts[d_i], verts[c], norms[b], norms[d_i], norms[c], cols[b], cols[d_i], cols[c], uv_val, uv_val, uv_val)


## Corpo organico em fuselagem/gota (peito cheio na frente, afinando suavemente ate a cauda).
func _add_corpo_gota(
	st: SurfaceTool,
	centro: Vector3,
	raios: Vector3,
	rot: Basis,
	afila_tras: float,
	peito_cheio: float,
	segs_u: int,
	segs_v: int,
	fn_cor: Callable,
	uv_val: Vector2
) -> void:
	var anel: int = segs_u + 1
	var verts: PackedVector3Array = PackedVector3Array()
	var norms: PackedVector3Array = PackedVector3Array()
	var cols: PackedColorArray = PackedColorArray()
	verts.resize((segs_v + 1) * anel)
	norms.resize((segs_v + 1) * anel)
	cols.resize((segs_v + 1) * anel)

	# Eixo principal ao longo de Z (iv = 0 nariz/peito em -Z .. iv = segs_v cauda em +Z)
	for iv: int in segs_v + 1:
		var fv: float = float(iv) / float(segs_v)
		var phi: float = -PI * 0.5 + PI * fv
		var cp: float = cos(phi)
		var z_u: float = sin(phi)  # -1 frente .. +1 tras
		var t_tras: float = maxf(0.0, z_u)
		var t_frente: float = maxf(0.0, -z_u)
		var escala_xy: float = (1.0 - afila_tras * t_tras * t_tras) * (1.0 + peito_cheio * t_frente * (1.0 - t_frente))
		var curva_y: float = raios.y * (0.16 * t_tras * t_tras - 0.08 * t_frente * (1.0 - t_frente))
		for iu: int in anel:
			var fu: float = float(iu) / float(segs_u)
			var th: float = TAU * fu
			var cx: float = cos(th)
			var sy: float = sin(th)
			var d: Vector3 = Vector3(cx * cp, sy * cp, z_u)
			var rx: float = raios.x * escala_xy
			var ry: float = raios.y * escala_xy
			# Dorso levemente mais suave e peito fofo embaixo
			var lp: Vector3 = Vector3(cx * cp * rx, sy * cp * ry + curva_y, z_u * raios.z)
			var nl: Vector3 = Vector3(
				cx * cp / maxf(rx, 0.001),
				sy * cp / maxf(ry, 0.001),
				z_u / maxf(raios.z, 0.001)
			).normalized()
			var idx: int = iv * anel + iu
			verts[idx] = centro + rot * lp
			norms[idx] = (rot * nl).normalized()
			cols[idx] = fn_cor.call(lp, d) as Color

	for iv: int in segs_v:
		for iu: int in segs_u:
			var a: int = iv * anel + iu
			var b: int = a + 1
			var c: int = a + anel
			var d_i: int = c + 1
			if iv > 0:
				_tri(st, verts[a], verts[b], verts[c], norms[a], norms[b], norms[c], cols[a], cols[b], cols[c], uv_val, uv_val, uv_val)
			if iv < segs_v - 1:
				_tri(st, verts[b], verts[d_i], verts[c], norms[b], norms[d_i], norms[c], cols[b], cols[d_i], cols[c], uv_val, uv_val, uv_val)


func _add_tubo(
	st: SurfaceTool,
	pts: PackedVector3Array,
	raios: PackedFloat32Array,
	cores: PackedColorArray,
	uvs: PackedVector2Array,
	lados: int,
	fechar_ponta: bool
) -> void:
	var n_pts: int = pts.size()
	if n_pts < 2:
		return
	var anel: int = lados + 1
	var verts: PackedVector3Array = PackedVector3Array()
	var norms: PackedVector3Array = PackedVector3Array()
	verts.resize(n_pts * anel)
	norms.resize(n_pts * anel)

	for k: int in n_pts:
		var t: Vector3
		if k == 0:
			t = (pts[1] - pts[0]).normalized()
		elif k == n_pts - 1:
			t = (pts[k] - pts[k - 1]).normalized()
		else:
			t = (pts[k + 1] - pts[k - 1]).normalized()
		var ref_up: Vector3 = Vector3.UP if absf(t.y) < 0.92 else Vector3.RIGHT
		var u_vec: Vector3 = ref_up.cross(t).normalized()
		var v_vec: Vector3 = t.cross(u_vec).normalized()
		var r: float = raios[k]
		for j: int in anel:
			var ang: float = TAU * float(j) / float(lados)
			var n: Vector3 = (u_vec * cos(ang) + v_vec * sin(ang)).normalized()
			var idx: int = k * anel + j
			verts[idx] = pts[k] + n * r
			norms[idx] = n

	for k: int in n_pts - 1:
		for j: int in lados:
			var a: int = k * anel + j
			var b: int = a + 1
			var c: int = a + anel
			var d_i: int = c + 1
			_tri(st, verts[a], verts[c], verts[b], norms[a], norms[c], norms[b], cores[k], cores[k + 1], cores[k], uvs[k], uvs[k + 1], uvs[k])
			_tri(st, verts[b], verts[c], verts[d_i], norms[b], norms[c], norms[d_i], cores[k], cores[k + 1], cores[k + 1], uvs[k], uvs[k + 1], uvs[k + 1])

	if fechar_ponta:
		var ult: int = n_pts - 1
		var ponta_n: Vector3 = (pts[ult] - pts[ult - 1]).normalized()
		var ponta_p: Vector3 = pts[ult] + ponta_n * raios[ult] * 0.9
		for j: int in lados:
			var a: int = ult * anel + j
			var b: int = a + 1
			_tri(st, verts[a], ponta_p, verts[b], norms[a], ponta_n, norms[b], cores[ult], cores[ult], cores[ult], uvs[ult], uvs[ult], uvs[ult])


## Adiciona uma asa com perfil aerodinamico 3D (dorso, barriga, borda de ataque e fuga).
func _add_asa(
	st: SurfaceTool,
	lado: float,
	secoes: Array[Dictionary]
) -> void:
	var n_sec: int = secoes.size()
	var n_perf: int = 6
	var verts: PackedVector3Array = PackedVector3Array()
	var norms: PackedVector3Array = PackedVector3Array()
	var cols: PackedColorArray = PackedColorArray()
	var uvs: PackedVector2Array = PackedVector2Array()
	verts.resize(n_sec * n_perf)
	norms.resize(n_sec * n_perf)
	cols.resize(n_sec * n_perf)
	uvs.resize(n_sec)

	for s_i: int in n_sec:
		var sec: Dictionary = secoes[s_i]
		var x: float = float(sec["x"]) * lado
		var y: float = float(sec["y"])
		var z_f: float = float(sec["z_f"])
		var z_t: float = float(sec["z_t"])
		var esp: float = float(sec["esp"])
		var w: float = float(sec["w"])
		var cor_sup: Color = sec["cor_sup"] as Color
		var cor_inf: Color = sec["cor_inf"] as Color
		var cor_borda: Color = sec["cor_borda"] as Color

		var z_m1: float = lerpf(z_f, z_t, 0.34)
		var z_m2: float = lerpf(z_f, z_t, 0.72)
		var base: int = s_i * n_perf

		verts[base + 0] = Vector3(x, y, z_f)
		verts[base + 1] = Vector3(x, y + esp * 1.0, z_m1)
		verts[base + 2] = Vector3(x, y + esp * 0.52, z_m2)
		verts[base + 3] = Vector3(x, y, z_t)
		verts[base + 4] = Vector3(x, y - esp * 0.30, z_m2)
		verts[base + 5] = Vector3(x, y - esp * 0.42, z_m1)

		norms[base + 0] = Vector3(0.0, 0.15, -0.98).normalized()
		norms[base + 1] = Vector3(0.0, 0.98, -0.15).normalized()
		norms[base + 2] = Vector3(0.0, 0.94, 0.32).normalized()
		norms[base + 3] = Vector3(0.0, 0.0, 1.0)
		norms[base + 4] = Vector3(0.0, -0.96, 0.25).normalized()
		norms[base + 5] = Vector3(0.0, -0.98, -0.15).normalized()

		cols[base + 0] = cor_sup
		cols[base + 1] = cor_sup
		cols[base + 2] = cor_sup.lerp(cor_borda, 0.45)
		cols[base + 3] = cor_borda
		cols[base + 4] = cor_inf.lerp(cor_borda, 0.35)
		cols[base + 5] = cor_inf
		uvs[s_i] = Vector2(w, 1.0)

	for s_i: int in n_sec - 1:
		var b0: int = s_i * n_perf
		var b1: int = (s_i + 1) * n_perf
		var u0: Vector2 = uvs[s_i]
		var u1: Vector2 = uvs[s_i + 1]
		for k: int in n_perf:
			var kn: int = (k + 1) % n_perf
			_tri(st, verts[b0 + k], verts[b1 + k], verts[b0 + kn], norms[b0 + k], norms[b1 + k], norms[b0 + kn], cols[b0 + k], cols[b1 + k], cols[b0 + kn], u0, u1, u0)
			_tri(st, verts[b0 + kn], verts[b1 + k], verts[b1 + kn], norms[b0 + kn], norms[b1 + k], norms[b1 + kn], cols[b0 + kn], cols[b1 + k], cols[b1 + kn], u0, u1, u1)

	# Fecha a ponta da asa
	var bu: int = (n_sec - 1) * n_perf
	var u_u: Vector2 = uvs[n_sec - 1]
	var centro_ponta: Vector3 = Vector3.ZERO
	for k: int in n_perf:
		centro_ponta += verts[bu + k]
	centro_ponta /= float(n_perf)
	centro_ponta.x += lado * 0.014
	var n_ponta: Vector3 = Vector3(lado, 0.0, 0.15).normalized()
	for k: int in n_perf:
		var kn: int = (k + 1) % n_perf
		_tri(st, verts[bu + k], centro_ponta, verts[bu + kn], n_ponta, n_ponta, n_ponta, cols[bu + k], cols[bu], cols[bu + kn], u_u, u_u, u_u)


## Leque de cauda arredondado com 4 segmentos transversais (silhueta macia de penas).
func _add_leque_cauda(
	st: SurfaceTool,
	z_base: float,
	z_ponta: float,
	y_base: float,
	y_ponta: float,
	larg_base: float,
	larg_ponta: float,
	esp: float,
	cor_base: Color,
	cor_ponta: Color
) -> void:
	var uv_c: Vector2 = Vector2(0.0, 0.50)
	var segs: int = 4
	var b_sup: PackedVector3Array = PackedVector3Array()
	var b_inf: PackedVector3Array = PackedVector3Array()
	var p_sup: PackedVector3Array = PackedVector3Array()
	var p_inf: PackedVector3Array = PackedVector3Array()
	b_sup.resize(segs + 1)
	b_inf.resize(segs + 1)
	p_sup.resize(segs + 1)
	p_inf.resize(segs + 1)

	for k: int in segs + 1:
		var u: float = lerpf(-1.0, 1.0, float(k) / float(segs))
		var arco: float = 1.0 - u * u
		var xb: float = u * larg_base
		var xp: float = u * larg_ponta
		var zp: float = z_ponta + (z_ponta - z_base) * 0.16 * arco
		var eb: float = esp * (0.35 + 0.65 * arco)
		var ep: float = esp * 0.45 * (0.35 + 0.65 * arco)
		b_sup[k] = Vector3(xb, y_base + eb, z_base)
		b_inf[k] = Vector3(xb, y_base - eb * 0.65, z_base)
		p_sup[k] = Vector3(xp, y_ponta + ep, zp)
		p_inf[k] = Vector3(xp, y_ponta - ep * 0.65, zp)

	for k: int in segs:
		# Face superior
		_tri(st, b_sup[k], p_sup[k], b_sup[k + 1], Vector3.UP, Vector3.UP, Vector3.UP, cor_base, cor_ponta, cor_base, uv_c, uv_c, uv_c)
		_tri(st, b_sup[k + 1], p_sup[k], p_sup[k + 1], Vector3.UP, Vector3.UP, Vector3.UP, cor_base, cor_ponta, cor_ponta, uv_c, uv_c, uv_c)
		# Face inferior
		_tri(st, b_inf[k], b_inf[k + 1], p_inf[k], Vector3.DOWN, Vector3.DOWN, Vector3.DOWN, cor_base, cor_base, cor_ponta, uv_c, uv_c, uv_c)
		_tri(st, b_inf[k + 1], p_inf[k + 1], p_inf[k], Vector3.DOWN, Vector3.DOWN, Vector3.DOWN, cor_base, cor_ponta, cor_ponta, uv_c, uv_c, uv_c)


func _malha_gaivota(longe := false) -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_branco: Color = Color(0.98, 0.96, 0.92)
	var c_peito: Color = Color(0.95, 0.92, 0.87)
	var c_manto: Color = Color(0.56, 0.65, 0.74)
	var c_asa_escura: Color = Color(0.15, 0.18, 0.23)
	var c_bico: Color = Color(0.95, 0.72, 0.22)
	var c_bico_mancha: Color = Color(0.86, 0.30, 0.22)
	var c_pata: Color = Color(0.92, 0.60, 0.22)
	var c_olho: Color = Color(0.09, 0.11, 0.15)
	var c_brilho: Color = Color(1.0, 1.0, 1.0)

	# 1) Corpo esguio em fuselagem/gota (menos bola visto de baixo)
	var fn_corpo: Callable = func(_lp: Vector3, d: Vector3) -> Color:
		var dorso: float = smoothstep(0.14, 0.60, d.y) * smoothstep(-0.62, -0.02, d.z)
		var base: Color = c_peito.lerp(c_branco, smoothstep(-0.45, 0.35, -d.z))
		return base.lerp(c_manto, dorso * 0.90)
	_add_corpo_gota(
		st, Vector3(0.0, 0.154, 0.004), Vector3(0.070, 0.062, 0.156),
		Basis(Vector3.RIGHT, 0.06), 0.42, 0.12, 8 if longe else 14, 5 if longe else 10, fn_corpo, Vector2(0.0, 0.0)
	)

	# 2) Pescoco integrado e cabeca arredondada (UV.y = 0.25)
	var fn_cabeca: Callable = func(_lp: Vector3, d: Vector3) -> Color:
		return c_peito.lerp(c_branco, smoothstep(-0.3, 0.5, d.y))
	_add_tubo(
		st,
		PackedVector3Array([
			Vector3(0.0, 0.165, -0.088),
			Vector3(0.0, 0.195, -0.118),
			Vector3(0.0, 0.224, -0.140),
		]),
		PackedFloat32Array([0.052, 0.043, 0.036]),
		PackedColorArray([c_branco, c_branco, c_branco]),
		PackedVector2Array([Vector2(0.0, 0.25), Vector2(0.0, 0.25), Vector2(0.0, 0.25)]),
		4 if longe else 9, false
	)
	_add_elipsoide(
		st, Vector3(0.0, 0.236, -0.150), Vector3(0.043, 0.042, 0.056),
		Basis.IDENTITY, 8 if longe else 16, 5 if longe else 10, fn_cabeca, Vector2(0.0, 0.25)
	)

	# Bico de gaivota com leve curvatura na ponta e mancha coral
	_add_tubo(
		st,
		PackedVector3Array([
			Vector3(0.0, 0.232, -0.194),
			Vector3(0.0, 0.229, -0.238),
			Vector3(0.0, 0.222, -0.268),
			Vector3(0.0, 0.211, -0.282),
		]),
		PackedFloat32Array([0.017, 0.013, 0.0085, 0.0032]),
		PackedColorArray([c_bico, c_bico, c_bico.lerp(c_bico_mancha, 0.65), c_bico_mancha]),
		PackedVector2Array([Vector2(0.0, 0.25), Vector2(0.0, 0.25), Vector2(0.0, 0.25), Vector2(0.0, 0.25)]),
		4 if longe else 7, true
	)

	# Olhos escuros proporcionais com ponto de brilho discreto
	var fn_olho: Callable = func(_lp: Vector3, _d: Vector3) -> Color: return c_olho
	var fn_brilho: Callable = func(_lp: Vector3, _d: Vector3) -> Color: return c_brilho
	for lado_i: int in [-1, 1]:
		var s: float = float(lado_i)
		_add_elipsoide(st, Vector3(s * 0.034, 0.244, -0.170), Vector3(0.0082, 0.0082, 0.0082), Basis.IDENTITY, 4 if longe else 10, 3 if longe else 7, fn_olho, Vector2(0.0, 0.25))
		if not longe: _add_elipsoide(st, Vector3(s * 0.039, 0.247, -0.174), Vector3(0.0024, 0.0024, 0.0024), Basis.IDENTITY, 5, 3, fn_brilho, Vector2(0.0, 0.25))

	# 3) Cauda em leque branca macia (UV.y = 0.50)
	_add_leque_cauda(st, 0.115, 0.255, 0.150, 0.138, 0.036, 0.078, 0.010, c_branco.lerp(c_manto, 0.20), c_branco)

	# 4) Asas longas elegantes de gaivota com pontas pretas (raiz integrada no ombro, UV.y = 1.0)
	var secoes_g: Array[Dictionary] = [
		{"x": 0.056, "y": 0.166, "z_f": -0.078, "z_t": 0.058, "esp": 0.023, "w": 0.00, "cor_sup": c_manto, "cor_inf": c_branco, "cor_borda": c_branco},
		{"x": 0.195, "y": 0.194, "z_f": -0.096, "z_t": 0.050, "esp": 0.018, "w": 0.28, "cor_sup": c_manto, "cor_inf": c_branco, "cor_borda": c_branco},
		{"x": 0.345, "y": 0.180, "z_f": -0.078, "z_t": 0.052, "esp": 0.013, "w": 0.60, "cor_sup": c_manto.lerp(c_asa_escura, 0.22), "cor_inf": c_branco, "cor_borda": c_branco},
		{"x": 0.468, "y": 0.158, "z_f": -0.032, "z_t": 0.062, "esp": 0.009, "w": 0.85, "cor_sup": c_asa_escura, "cor_inf": c_asa_escura.lerp(c_branco, 0.25), "cor_borda": c_asa_escura},
		{"x": 0.550, "y": 0.144, "z_f": 0.018, "z_t": 0.068, "esp": 0.005, "w": 1.00, "cor_sup": c_asa_escura, "cor_inf": c_asa_escura, "cor_borda": c_branco},
	]
	_add_asa(st, 1.0, secoes_g)
	_add_asa(st, -1.0, secoes_g)

	# 5) Patas e pes palmados tocando y = 0.0 (UV.y = 0.75)
	var uv_p: Vector2 = Vector2(0.0, 0.75)
	for lado_i: int in [-1, 1]:
		var s: float = float(lado_i)
		_add_tubo(
			st,
			PackedVector3Array([Vector3(s * 0.030, 0.105, 0.010), Vector3(s * 0.032, 0.052, 0.018), Vector3(s * 0.032, 0.006, 0.008)]),
			PackedFloat32Array([0.0085, 0.006, 0.0055]),
			PackedColorArray([c_pata, c_pata, c_pata]),
			PackedVector2Array([uv_p, uv_p, uv_p]),
			5, false
		)
		# Membranas entre tres dedos e junta elevada no tornozelo.
		var junta := Vector3(s*.032,.006,.008)
		var leque := [Vector3(-.018,-.005,-.029), Vector3(-.009,-.005,-.025),
			Vector3(0,-.005,-.038), Vector3(.009,-.005,-.025), Vector3(.018,-.005,-.029)]
		for k in 4:
			_tri(st,junta,junta+leque[k],junta+leque[k+1],Vector3.UP,Vector3.UP,Vector3.UP,
				c_pata,c_bico_mancha,c_bico,uv_p,uv_p,uv_p)
		for k in [0,2,4]:
			_add_tubo(st,PackedVector3Array([junta,junta+leque[k]]),PackedFloat32Array([.0035,.0013]),
				PackedColorArray([c_pata,c_bico]),PackedVector2Array([uv_p,uv_p]),5,true)

	return st.commit()


func _malha_passarinho(longe := false) -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_costas: Color = Color(0.64, 0.42, 0.27)
	var c_coroa: Color = Color(0.50, 0.31, 0.20)
	var c_barriga: Color = Color(0.96, 0.90, 0.79)
	var c_bochecha: Color = Color(0.98, 0.94, 0.86)
	var c_asa: Color = Color(0.49, 0.31, 0.20)
	var c_asa_faixa: Color = Color(0.92, 0.84, 0.68)
	var c_asa_ponta: Color = Color(0.28, 0.19, 0.14)
	var c_cauda: Color = Color(0.36, 0.23, 0.16)
	var c_bico: Color = Color(0.90, 0.66, 0.25)
	var c_pata: Color = Color(0.76, 0.50, 0.34)
	var c_olho: Color = Color(0.08, 0.09, 0.12)
	var c_brilho: Color = Color(1.0, 1.0, 1.0)

	# 1) Corpo fofo em gota suave (peito redondinho, afinando graciosamente para a cauda)
	var fn_corpo: Callable = func(_lp: Vector3, d: Vector3) -> Color:
		var dorso: float = smoothstep(0.04, 0.58, d.y)
		var peito := smoothstep(.16,.76,-d.z) * (1.-smoothstep(.0,.54,absf(d.y+.14)))
		return c_barriga.lerp(Color(.96,.69,.38),peito*.78).lerp(c_costas,dorso)
	_add_corpo_gota(
		st, Vector3(0.0, 0.079, 0.005), Vector3(0.043, 0.042, 0.062),
		Basis(Vector3.RIGHT, 0.15), 0.34, 0.10, 8 if longe else 16, 5 if longe else 12, fn_corpo, Vector2(0.0, 0.0)
	)

	# 2) Pescoco curto + cabeca macia + biquinho conico (UV.y = 0.25)
	var fn_cabeca: Callable = func(_lp: Vector3, d: Vector3) -> Color:
		var topo: float = smoothstep(0.16, 0.62, d.y)
		var mascara := (1.-smoothstep(.02,.23,absf(d.y-.10)))*smoothstep(.32,.70,absf(d.x))
		return c_bochecha.lerp(c_coroa,topo).lerp(c_asa_ponta,mascara*.76)
	_add_tubo(
		st,
		PackedVector3Array([Vector3(0.0, 0.092, -0.028), Vector3(0.0, 0.108, -0.046)]),
		PackedFloat32Array([0.032, 0.028]),
		PackedColorArray([c_bochecha.lerp(c_costas, 0.35), c_bochecha.lerp(c_coroa, 0.35)]),
		PackedVector2Array([Vector2(0.0, 0.25), Vector2(0.0, 0.25)]),
		4 if longe else 8, false
	)
	_add_elipsoide(
		st, Vector3(0.0, 0.114, -0.050), Vector3(0.032, 0.031, 0.035),
		Basis.IDENTITY, 8 if longe else 16, 5 if longe else 10, fn_cabeca, Vector2(0.0, 0.25)
	)
	_add_tubo(
		st,
		PackedVector3Array([Vector3(0.0, 0.110, -0.078), Vector3(0.0, 0.107, -0.104)]),
		PackedFloat32Array([0.010, 0.0022]),
		PackedColorArray([c_bico, c_bico.lerp(Color(0.65, 0.42, 0.18), 0.35)]),
		PackedVector2Array([Vector2(0.0, 0.25), Vector2(0.0, 0.25)]),
		4 if longe else 7, true
	)

	# Olhinhos simpaticos bem encaixados com brilho delicado
	var fn_olho: Callable = func(_lp: Vector3, _d: Vector3) -> Color: return c_olho
	var fn_brilho: Callable = func(_lp: Vector3, _d: Vector3) -> Color: return c_brilho
	for lado_i: int in [-1, 1]:
		var s: float = float(lado_i)
		_add_elipsoide(st, Vector3(s * 0.0245, 0.119, -0.065), Vector3(0.0064, 0.0064, 0.0064), Basis.IDENTITY, 4 if longe else 10, 3 if longe else 7, fn_olho, Vector2(0.0, 0.25))
		if not longe: _add_elipsoide(st, Vector3(s * 0.0282, 0.1215, -0.0682), Vector3(0.002, 0.002, 0.002), Basis.IDENTITY, 5, 3, fn_brilho, Vector2(0.0, 0.25))

	# 3) Caudinha em leque suave e arrebitada (UV.y = 0.50)
	_add_leque_cauda(st, 0.048, 0.124, 0.084, 0.103, 0.015, 0.028, 0.005, c_costas, c_cauda)

	# 4) Asinhas arredondadas e cheias com faixa clara e barriga luminosa (UV.y = 1.0)
	var c_asa_inf: Color = c_barriga.lerp(c_asa_faixa, 0.28)
	var secoes_p: Array[Dictionary] = [
		{"x": 0.024, "y": 0.086, "z_f": -0.042, "z_t": 0.046, "esp": 0.015, "w": 0.00, "cor_sup": c_asa, "cor_inf": c_barriga, "cor_borda": c_asa_faixa},
		{"x": 0.058, "y": 0.094, "z_f": -0.044, "z_t": 0.052, "esp": 0.012, "w": 0.28, "cor_sup": c_asa, "cor_inf": c_asa_inf, "cor_borda": c_asa_faixa},
		{"x": 0.094, "y": 0.092, "z_f": -0.036, "z_t": 0.050, "esp": 0.009, "w": 0.58, "cor_sup": c_asa.lerp(c_asa_ponta, 0.35), "cor_inf": c_asa_inf, "cor_borda": c_asa_faixa},
		{"x": 0.120, "y": 0.087, "z_f": -0.020, "z_t": 0.044, "esp": 0.006, "w": 0.84, "cor_sup": c_asa_ponta, "cor_inf": c_asa.lerp(c_asa_faixa, 0.35), "cor_borda": c_asa_faixa},
		{"x": 0.134, "y": 0.083, "z_f": -0.002, "z_t": 0.034, "esp": 0.004, "w": 1.00, "cor_sup": c_asa_ponta, "cor_inf": c_asa, "cor_borda": c_asa_ponta},
	]
	_add_asa(st, 1.0, secoes_p)
	_add_asa(st, -1.0, secoes_p)

	# 5) Patinhas finas com dedinhos delicados tocando y = 0.0 (UV.y = 0.75)
	var uv_p: Vector2 = Vector2(0.0, 0.75)
	for lado_i: int in [-1, 1]:
		var s: float = float(lado_i)
		var px_p: float = s * 0.0155
		_add_tubo(
			st,
			PackedVector3Array([Vector3(px_p, 0.048, 0.004), Vector3(px_p, 0.023, 0.010), Vector3(px_p, 0.003, 0.002)]),
			PackedFloat32Array([0.0042, 0.0028, 0.0026]),
			PackedColorArray([c_pata, c_pata, c_pata]),
			PackedVector2Array([uv_p, uv_p, uv_p]),
			5, false
		)
		# Tres dedinhos frontais + um traseiro
		var base_pe: Vector3 = Vector3(px_p, 0.003, 0.003)
		for dedo_dir: Vector3 in [
			Vector3(-0.007, 0.0, -0.014),
			Vector3(0.0, 0.0, -0.016),
			Vector3(0.007, 0.0, -0.014),
			Vector3(0.0, 0.0, 0.011),
		]:
			var ponta_d: Vector3 = base_pe + dedo_dir
			var lat_d: Vector3 = Vector3(-dedo_dir.z, 0.0, dedo_dir.x).normalized() * 0.0018
			_tri(st, base_pe - lat_d, base_pe + lat_d, ponta_d, Vector3.UP, Vector3.UP, Vector3.UP, c_pata, c_pata, c_pata, uv_p, uv_p, uv_p)
			_tri(st, base_pe + lat_d, base_pe - lat_d, ponta_d, Vector3.DOWN, Vector3.DOWN, Vector3.DOWN, c_pata, c_pata, c_pata, uv_p, uv_p, uv_p)

	return st.commit()
