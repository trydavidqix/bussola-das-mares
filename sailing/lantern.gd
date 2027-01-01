class_name Lanterna
extends Node3D

## Lanterna de oleo (latao, vidro e alca, ~36 cm) pendurada fora do mastro.
## Balanca com inercia estavel (ate 40 graus, estavel com passos de 0,05 s),
## chama viva, OmniLight3D quente sem sombra (alcance 9 m), rasto vertical
## quebrado na agua (nivel_agua) e apaga-se com rajada forte sem castigo.

signal acendeu
signal apagou(por_rajada: bool)
signal efeito(nome: StringName)

const _SH_CHAMA: Shader = preload("res://sailing/flame.gdshader")
const _SH_REFLEXO: Shader = preload("res://sailing/water_reflection.gdshader")
const _SH_METAL: Shader = preload("res://sailing/lantern.gdshader")

const MAX_PASSO_PENDULO: float = 0.01
const MAX_BALANCO_RAD: float = 0.6981317 # 40.0 graus
const RIGIDEZ_PENDULO: float = 18.0
const AMORTECIMENTO_PENDULO: float = 3.2
const ENERGIA_LUZ_BASE: float = 1.7

const COR_LATAO: String = "e5a73c"
const COR_BRONZE: String = "a6601e"
const COR_ESCURO: String = "4a2a14"
const COR_COBRE: String = "cc7b2c"

@export var nivel_agua: float = 0.0
@export var alcance_luz: float = 9.0
@export var rajada_apaga: float = 13.5
@export var duracao_rajada_apaga: float = 0.40
@export var barco: Node3D = null
@export var vento: Node = null
@export var haste_para_mastro: Vector3 = Vector3(-0.22, 0.04, -0.70)

var acesa: bool = true

var _suporte_mesh: MeshInstance3D = null
var _pivo: Node3D = null
var _luz: OmniLight3D = null
var _chama_mesh: MeshInstance3D = null
var _vidro_mesh: MeshInstance3D = null
var _reflexo_mesh: MeshInstance3D = null

var _mat_metal: ShaderMaterial = null
var _mat_chama: ShaderMaterial = null
var _mat_reflexo: ShaderMaterial = null
var _mat_vidro: ShaderMaterial = null

var _ang_x: float = 0.0
var _ang_z: float = 0.0
var _vel_x: float = 0.0
var _vel_z: float = 0.0

var _pos_anterior: Vector3 = Vector3.ZERO
var _vel_pivo_anterior: Vector3 = Vector3.ZERO
var _tem_historico: bool = false

var _intensidade: float = 1.0
var _tempo: float = 0.0
var _tempo_rajada: float = 0.0
var _protecao_reacender: float = 0.0

# Buffers de construcao unica
var _v: PackedVector3Array = PackedVector3Array()
var _ns: PackedVector3Array = PackedVector3Array()
var _col: PackedColorArray = PackedColorArray()
var _uv: PackedVector2Array = PackedVector2Array()
var _uv2: PackedVector2Array = PackedVector2Array()
var _ix: PackedInt32Array = PackedInt32Array()
var _mat_id: float = 0.0
var _origem: Transform3D = Transform3D.IDENTITY
var _pilha: Array[Transform3D] = []


func _ready() -> void:
	efeito.connect(func(id): SomDaCena.tocar(id, self.global_position if is_instance_valid(self) and self.is_inside_tree() else Vector3.INF))
	_construir_modelo()
	_intensidade = 1.0 if acesa else 0.0
	_atualizar_visuais(0.0)


func configurar_haste(vetor_ate_mastro: Vector3) -> void:
	haste_para_mastro = vetor_ate_mastro
	if _suporte_mesh != null and is_instance_valid(_suporte_mesh):
		_suporte_mesh.queue_free()
		_suporte_mesh = null
	if _mat_metal != null:
		_construir_suporte()


func acender() -> void:
	if acesa:
		return
	acesa = true
	_tempo_rajada = 0.0
	_protecao_reacender = 1.4
	acendeu.emit()
	efeito.emit(&"lanterna_acender")


func apagar(por_rajada: bool = false) -> void:
	if not acesa:
		return
	acesa = false
	_tempo_rajada = 0.0
	apagou.emit(por_rajada)
	efeito.emit(&"lanterna_rajada" if por_rajada else &"lanterna_apagar")


func alternar() -> void:
	if acesa:
		apagar(false)
	else:
		acender()


func aplicar_rajada(intensidade_vento: float) -> void:
	if acesa and _protecao_reacender <= 0.0 and intensidade_vento >= rajada_apaga:
		apagar(true)


func angulo_balanco() -> Vector2:
	return Vector2(_ang_x, _ang_z)


func intensidade_atual() -> float:
	return _intensidade


func posicao_corpo_global() -> Vector3:
	if _pivo != null and is_inside_tree():
		return _pivo.to_global(Vector3(0.0, -0.24, 0.0))
	return global_position if is_inside_tree() else position


func _process(delta: float) -> void:
	passo(delta)


func passo(delta: float) -> void:
	var dt: float = clampf(delta, 0.0, 0.25)
	if dt <= 0.0:
		return
	_tempo += dt

	if _protecao_reacender > 0.0:
		_protecao_reacender = maxf(0.0, _protecao_reacender - dt)

	_verificar_rajada_vento(dt)
	_atualizar_pendulo(dt)
	_atualizar_visuais(dt)


func _verificar_rajada_vento(dt: float) -> void:
	if not acesa or _protecao_reacender > 0.0:
		_tempo_rajada = 0.0
		return
	var no_vento: Node = _obter_vento()
	if no_vento == null:
		_tempo_rajada = 0.0
		return
	var forca: float = 0.0
	if no_vento.has_method(&"forca_atual"):
		forca = float(no_vento.call(&"forca_atual"))
	elif no_vento.get(&"forca") != null:
		forca = float(no_vento.get(&"forca"))

	if forca >= rajada_apaga:
		_tempo_rajada += dt
		if _tempo_rajada >= duracao_rajada_apaga:
			apagar(true)
	else:
		_tempo_rajada = maxf(0.0, _tempo_rajada - dt * 1.5)


func _obter_vento() -> Node:
	if vento != null and is_instance_valid(vento):
		return vento
	if is_inside_tree() and get_tree() != null:
		return get_tree().get_first_node_in_group(&"vento")
	return null


func _atualizar_pendulo(dt: float) -> void:
	var pos_atual: Vector3 = global_position if is_inside_tree() else position
	var acel_mundo: Vector3 = Vector3.ZERO

	if not _tem_historico:
		_pos_anterior = pos_atual
		_vel_pivo_anterior = Vector3.ZERO
		_tem_historico = true
	else:
		var vel_atual: Vector3 = (pos_atual - _pos_anterior) / maxf(dt, 0.001)
		if vel_atual.length_squared() > 900.0:
			vel_atual = Vector3.ZERO
			_vel_pivo_anterior = Vector3.ZERO
		acel_mundo = (vel_atual - _vel_pivo_anterior) / maxf(dt, 0.001)
		if acel_mundo.length() > 22.0:
			acel_mundo = acel_mundo.normalized() * 22.0
		_pos_anterior = pos_atual
		_vel_pivo_anterior = vel_atual

	var base_inv: Basis = global_basis.orthonormalized().inverse() if is_inside_tree() else basis.orthonormalized().inverse()
	var grav_local: Vector3 = base_inv * Vector3.DOWN
	var acel_local: Vector3 = base_inv * acel_mundo

	var eq_x: float = clampf(atan2(-grav_local.z, maxf(0.15, -grav_local.y)), -MAX_BALANCO_RAD, MAX_BALANCO_RAD)
	var eq_z: float = clampf(atan2(grav_local.x, maxf(0.15, -grav_local.y)), -MAX_BALANCO_RAD, MAX_BALANCO_RAD)

	var imp_x: float = clampf(-acel_local.z * 0.95, -14.0, 14.0)
	var imp_z: float = clampf(acel_local.x * 0.95, -14.0, 14.0)

	var restante: float = dt
	while restante > 0.0:
		var h: float = minf(restante, MAX_PASSO_PENDULO)
		restante -= h

		var acel_ang_x: float = -RIGIDEZ_PENDULO * sin(_ang_x - eq_x) + imp_x
		var acel_ang_z: float = -RIGIDEZ_PENDULO * sin(_ang_z - eq_z) + imp_z

		var fator_amort: float = exp(-AMORTECIMENTO_PENDULO * h)
		_vel_x = clampf((_vel_x + acel_ang_x * h) * fator_amort, -6.5, 6.5)
		_vel_z = clampf((_vel_z + acel_ang_z * h) * fator_amort, -6.5, 6.5)

		_ang_x += _vel_x * h
		_ang_z += _vel_z * h

		var mag_sq: float = _ang_x * _ang_x + _ang_z * _ang_z
		var lim_sq: float = MAX_BALANCO_RAD * MAX_BALANCO_RAD
		if mag_sq > lim_sq:
			var mag: float = sqrt(mag_sq)
			var nx: float = _ang_x / mag
			var nz: float = _ang_z / mag
			_ang_x = nx * MAX_BALANCO_RAD
			_ang_z = nz * MAX_BALANCO_RAD
			var v_rad: float = _vel_x * nx + _vel_z * nz
			if v_rad > 0.0:
				_vel_x -= 1.25 * v_rad * nx
				_vel_z -= 1.25 * v_rad * nz

	if not is_finite(_ang_x) or not is_finite(_ang_z):
		_ang_x = 0.0
		_ang_z = 0.0
		_vel_x = 0.0
		_vel_z = 0.0

	if _pivo != null:
		_pivo.rotation = Vector3(_ang_x, 0.0, _ang_z)


func _atualizar_visuais(dt: float) -> void:
	var alvo: float = 1.0 if acesa else 0.0
	var vel_trans: float = 8.0 if acesa else 12.0
	if dt > 0.0:
		_intensidade = move_toward(_intensidade, alvo, vel_trans * dt)
	else:
		_intensidade = alvo

	var tremor: float = sin(_tempo * 13.7) * 0.45 + sin(_tempo * 23.3 + 0.8) * 0.35 + cos(_tempo * 31.1) * 0.20

	if _luz != null:
		_luz.omni_range = alcance_luz
		_luz.light_energy = _intensidade * ENERGIA_LUZ_BASE * (1.0 + 0.10 * tremor)
		_luz.visible = _intensidade > 0.01
		_luz.position = Vector3(tremor * 0.008, -0.235 + tremor * 0.005, -tremor * 0.006)

	if _mat_chama != null:
		_mat_chama.set_shader_parameter(&"intensidade", _intensidade)
		_mat_chama.set_shader_parameter(&"inclinacao_x", clampf(-_vel_z * 0.35 - _ang_z * 0.6, -1.0, 1.0))
		_mat_chama.set_shader_parameter(&"inclinacao_z", clampf(_vel_x * 0.35 + _ang_x * 0.6, -1.0, 1.0))
	if _chama_mesh != null:
		_chama_mesh.visible = _intensidade > 0.01

	if _mat_metal != null:
		_mat_metal.set_shader_parameter(&"intensidade", _intensidade)
		_mat_metal.set_shader_parameter(&"tremor", tremor)

	if _mat_vidro != null:
		_mat_vidro.set_shader_parameter(&"intensidade", _intensidade)
		_mat_vidro.set_shader_parameter(&"tremor", tremor)

	# Rasto vertical quebrado na agua diretamente abaixo da lanterna, orientado para a camera
	if _reflexo_mesh != null and _pivo != null and is_inside_tree():
		var pos_chama: Vector3 = _pivo.to_global(Vector3(0.0, -0.24, 0.0))
		var altura_sobre_agua: float = maxf(0.1, pos_chama.y - nivel_agua)
		var fator_altura: float = clampf(1.0 - (altura_sobre_agua - 1.2) / 9.0, 0.30, 1.0)

		var yaw_cam: float = 0.0
		var dir_para_cam: Vector3 = Vector3(0.0, 0.0, 1.0)
		var vp: Viewport = get_viewport()
		var cam: Camera3D = vp.get_camera_3d() if vp != null else null
		if cam != null and is_instance_valid(cam):
			var d_cam: Vector3 = Vector3(cam.global_position.x - pos_chama.x, 0.0, cam.global_position.z - pos_chama.z)
			if d_cam.length_squared() > 0.01:
				dir_para_cam = d_cam.normalized()
				yaw_cam = atan2(dir_para_cam.x, dir_para_cam.z)

		# Centra o rasto logo abaixo da lanterna estendendo-se levemente na direcao da camera
		var pos_ref: Vector3 = Vector3(pos_chama.x, nivel_agua + 0.035, pos_chama.z) + dir_para_cam * 0.45
		_reflexo_mesh.global_position = pos_ref
		_reflexo_mesh.global_rotation = Vector3(0.0, yaw_cam, 0.0)
		_reflexo_mesh.visible = _intensidade > 0.01
		if _mat_reflexo != null:
			_mat_reflexo.set_shader_parameter(&"intensidade", _intensidade * fator_altura)
			_mat_reflexo.set_shader_parameter(&"pulso", tremor)
			_mat_reflexo.set_shader_parameter(&"tempo_mar", _tempo * 0.42)


# ==============================================================================
# Construcao procedural da lanterna de oleo (~36 cm, visivel de tras e de lado)
# ==============================================================================

func _construir_modelo() -> void:
	_mat_metal = ShaderMaterial.new()
	_mat_metal.shader = _SH_METAL
	_mat_metal.set_shader_parameter(&"intensidade", 1.0)
	_mat_metal.set_shader_parameter(&"tremor", 0.0)

	_construir_suporte()

	# Pivo do pendulo no gancho superior
	_pivo = Node3D.new()
	_pivo.name = "Pivo"
	_pivo.position = Vector3.ZERO
	add_child(_pivo)

	# Corpo de latao (~39 cm de altura total de +0.011 a -0.382, diametro ~26 cm)
	_limpar_buffers()
	_construir_tampa_e_chamine()
	_construir_asa_e_argola()
	_construir_grade()
	_construir_base_e_deposito()
	_construir_queimador()
	_juntar(_pivo, "CorpoLatao", _mat_metal)

	# Vidro bojudo redondo com espessura no bordo, fuligem em cima e reflexo pintado estreito
	_mat_vidro = _criar_material_vidro()
	_limpar_buffers()
	_construir_vidro()
	_vidro_mesh = _juntar(_pivo, "Vidro", _mat_vidro)

	# Chama viva dentro do vidro
	_mat_chama = ShaderMaterial.new()
	_mat_chama.shader = _SH_CHAMA
	_mat_chama.set_shader_parameter(&"intensidade", 1.0)

	_chama_mesh = MeshInstance3D.new()
	_chama_mesh.name = "Chama"
	_chama_mesh.mesh = _criar_malha_chama(0.115, 0.165)
	_chama_mesh.material_override = _mat_chama
	_chama_mesh.position = Vector3(0.0, -0.218, 0.0)
	_chama_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pivo.add_child(_chama_mesh)

	# OmniLight3D quente, alcance 9 m, sem sombra, especular baixo para nao criar bola dura na agua
	_luz = OmniLight3D.new()
	_luz.name = "LuzQuente"
	_luz.position = Vector3(0.0, -0.235, 0.0)
	_luz.light_color = Color(1.0, 0.74, 0.36)
	_luz.light_energy = ENERGIA_LUZ_BASE
	_luz.light_specular = 0.12
	_luz.omni_range = alcance_luz
	_luz.omni_attenuation = 1.45
	_luz.shadow_enabled = false
	_pivo.add_child(_luz)

	# Quad de reflexo na agua (rasto vertical quebrado em 5-7 riscos sob a lanterna)
	_mat_reflexo = ShaderMaterial.new()
	_mat_reflexo.shader = _SH_REFLEXO
	_mat_reflexo.set_shader_parameter(&"intensidade", 1.0)

	var quad: PlaneMesh = PlaneMesh.new()
	quad.size = Vector2(2.4, 5.2)
	quad.subdivide_width = 0
	quad.subdivide_depth = 0

	_reflexo_mesh = MeshInstance3D.new()
	_reflexo_mesh.name = "ReflexoAgua"
	_reflexo_mesh.mesh = quad
	_reflexo_mesh.material_override = _mat_reflexo
	_reflexo_mesh.top_level = true
	_reflexo_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_reflexo_mesh)


func _construir_tampa_e_chamine() -> void:
	# 1) Colarinho inferior de assento do vidro (bronze, escuro nas juntas)
	var perfil_colar: Array = [
		_anel(-0.1550, 0.0790, COR_ESCURO, 0.32, 0.0),
		_anel(-0.1652, 0.0910, COR_BRONZE, 0.72, 0.45),
		_anel(-0.1610, 0.1075, COR_BRONZE, 0.82, 0.45),
		_anel(-0.1530, 0.1150, COR_ESCURO, 0.35, 0.0),
	]
	_torno_suave(Vector3.ZERO, perfil_colar, 32)

	# 2) Aba com rebordo virado, frisado discreto e cupula conica suave da tampa (com mossas)
	var cor_aresta: String = "f0bd58"
	var cor_junta: String = "8a521b"
	var mossas_tampa: Array = [
		{"ang": 0.68, "y": -0.125, "prof": 0.0018, "ra": 0.28, "ry": 0.0085},
		{"ang": 2.18, "y": -0.119, "prof": 0.0015, "ra": 0.26, "ry": 0.0080},
		{"ang": 3.74, "y": -0.124, "prof": 0.0020, "ra": 0.30, "ry": 0.0090},
		{"ang": 5.32, "y": -0.118, "prof": 0.0014, "ra": 0.25, "ry": 0.0075},
	]
	var perfil_tampa: Array = [
		_anel(-0.1530, 0.1130, cor_junta, 0.32, 0.0),
		_anel(-0.1552, 0.1235, COR_BRONZE, 0.58, 0.25),
		_anel(-0.1525, 0.1286, COR_LATAO, 0.82, 0.70),
		_anel(-0.1475, 0.1298, cor_aresta, 0.96, 1.00),
		_anel(-0.1422, 0.1282, COR_LATAO, 0.92, 0.78),
		_anel(-0.1388, 0.1236, cor_junta, 0.62, 0.10),
		_anel(-0.1364, 0.1246, cor_aresta, 0.88, 0.75),
		_anel(-0.1338, 0.1208, COR_BRONZE, 0.72, 0.15),
		_anel(-0.1280, 0.1112, COR_LATAO, 0.88, 0.25),
		_anel(-0.1218, 0.0985, COR_LATAO, 0.94, 0.30),
		_anel(-0.1155, 0.0855, COR_LATAO, 0.92, 0.35),
		_anel(-0.1112, 0.0752, cor_aresta, 0.86, 0.55),
		_anel(-0.1095, 0.0706, cor_junta, 0.36, 0.05),
	]
	_torno_suave(Vector3.ZERO, perfil_tampa, 36, mossas_tampa)

	# 3) Colo ventilado da chamine com colarinho frisado discreto e pescoco concavo
	var perfil_colo: Array = [
		_anel(-0.1095, 0.0702, cor_junta, 0.38, 0.05),
		_anel(-0.1070, 0.0718, cor_aresta, 0.86, 0.72),
		_anel(-0.1045, 0.0686, COR_BRONZE, 0.68, 0.20),
		_anel(-0.1022, 0.0694, COR_LATAO, 0.84, 0.65),
		_anel(-0.0965, 0.0568, COR_BRONZE, 0.66, 0.15),
		_anel(-0.0895, 0.0476, COR_ESCURO, 0.40, 0.05),
		_anel(-0.0848, 0.0455, COR_ESCURO, 0.28, 0.0),
	]
	_torno_suave(Vector3.ZERO, perfil_colo, 28, [], 7, 0.00050, -0.1090, -0.1015)

	# 4) Chapeu da chamine com rebordo virado, cupula suave e pequenas mossas
	var mossas_chapeu: Array = [
		{"ang": 1.15, "y": -0.0685, "prof": 0.0009, "ra": 0.38, "ry": 0.0055},
		{"ang": 4.35, "y": -0.0670, "prof": 0.0008, "ra": 0.34, "ry": 0.0050},
	]
	var perfil_chapeu: Array = [
		_anel(-0.0848, 0.0445, COR_ESCURO, 0.30, 0.0),
		_anel(-0.0836, 0.0510, COR_BRONZE, 0.55, 0.25),
		_anel(-0.0808, 0.0536, cor_aresta, 0.92, 0.95),
		_anel(-0.0768, 0.0532, cor_aresta, 0.95, 0.90),
		_anel(-0.0736, 0.0496, COR_LATAO, 0.84, 0.45),
		_anel(-0.0715, 0.0468, cor_junta, 0.68, 0.15),
		_anel(-0.0676, 0.0405, COR_LATAO, 0.92, 0.35),
		_anel(-0.0636, 0.0308, cor_aresta, 0.96, 0.65),
		_anel(-0.0610, 0.0185, COR_LATAO, 0.95, 0.40),
		_anel(-0.0598, 0.0000, COR_LATAO, 0.95, 0.30),
	]
	_torno_suave(Vector3.ZERO, perfil_chapeu, 28, mossas_chapeu)


func _construir_asa_e_argola() -> void:
	var cor_aresta: String = "f0bd58"
	var cor_junta: String = "8a521b"

	# 1) Roseta e olhal superior no topo do chapeu da chamine (plano YZ)
	var perfil_roseta: Array = [
		_anel(-0.0614, 0.0138, cor_junta, 0.42, 0.05),
		_anel(-0.0598, 0.0128, COR_BRONZE, 0.75, 0.40),
		_anel(-0.0584, 0.0092, COR_LATAO, 0.92, 0.65),
		_anel(-0.0580, 0.0000, COR_LATAO, 0.90, 0.30),
	]
	_torno_suave(Vector3.ZERO, perfil_roseta, 14)

	var pts_olhal_sup: Array[Vector3] = []
	for i: int in 9:
		var ang_o: float = PI * float(i) / 8.0
		var zo: float = -cos(ang_o) * 0.0085
		var yo: float = -0.0530 + sin(ang_o) * 0.0085
		if i == 0 or i == 8:
			yo = -0.0608
		pts_olhal_sup.append(Vector3(0.0, yo, zo))
	_tubo_curva(pts_olhal_sup, 0.0024, COR_BRONZE, 6, false, true, PackedFloat32Array(), 0.78, 0.45)

	# 2) Argola superior em varao redondo continuo passando dentro do olhal superior
	var pts_argola: Array[Vector3] = []
	var n_argola: int = 24
	for i: int in n_argola:
		var u_a: float = TAU * float(i) / float(n_argola)
		pts_argola.append(Vector3(cos(u_a) * 0.0200, -0.0325 + sin(u_a) * 0.0200, 0.0))
	_tubo_curva(pts_argola, 0.0043, COR_LATAO, 8, true, false, PackedFloat32Array(), 0.92, 0.65)

	# 3) Dois olhais laterais (forquilha dupla + pino com cabecas) assentados na tampa + anel da asa
	for lado_idx: int in 2:
		var s: float = 1.0 if lado_idx == 0 else -1.0
		var p_pino: Vector3 = Vector3(s * 0.1060, -0.1210, 0.0)

		# Duas orelhas da forquilha em z = -0.0060 e z = +0.0060
		for o_idx: int in 2:
			var zo_lat: float = -0.0060 if o_idx == 0 else 0.0060
			# Haste ligando a cabeca da orelha para dentro do cone da tampa
			var pts_orelha: Array[Vector3] = [
				Vector3(s * 0.0915, -0.1292, zo_lat),
				Vector3(s * 0.0990, -0.1252, zo_lat),
				Vector3(s * 0.1060, -0.1210, zo_lat),
			]
			_tubo_curva(pts_orelha, 0.0028, COR_BRONZE, 6, false, true, PackedFloat32Array(), 0.68, 0.30)

			# Disco/cabeca arredondada da orelha ao redor do pino (orientada ao longo do eixo Z)
			_local(Vector3(p_pino.x, p_pino.y, zo_lat - 0.0014), _eixo(Vector3.BACK))
			var perfil_orelha: Array = [
				_anel(0.0000, 0.0000, COR_BRONZE, 0.55, 0.20),
				_anel(0.0004, 0.0054, COR_LATAO, 0.85, 0.70),
				_anel(0.0024, 0.0054, COR_LATAO, 0.85, 0.70),
				_anel(0.0028, 0.0000, COR_BRONZE, 0.55, 0.20),
			]
			_torno_suave(Vector3.ZERO, perfil_orelha, 10)
			_volta()

		# Pino horizontal atravessando as duas orelhas e o olhal da asa, com cabecas boleadas
		_local(Vector3(p_pino.x, p_pino.y, -0.0096), _eixo(Vector3.BACK))
		var perfil_pino: Array = [
			_anel(0.0000, 0.0000, cor_aresta, 0.85, 0.75),
			_anel(0.0012, 0.0037, COR_LATAO, 0.86, 0.70),
			_anel(0.0022, 0.0026, cor_junta, 0.45, 0.15),
			_anel(0.0170, 0.0026, cor_junta, 0.45, 0.15),
			_anel(0.0180, 0.0037, COR_LATAO, 0.86, 0.70),
			_anel(0.0192, 0.0000, cor_aresta, 0.85, 0.75),
		]
		_torno_suave(Vector3.ZERO, perfil_pino, 8)
		_volta()

		# Olhal terminal na ponta da asa (anel forjado no plano XY abracando o pino)
		var pts_elo: Array[Vector3] = []
		var n_elo: int = 12
		for i: int in n_elo:
			var u_e: float = TAU * float(i) / float(n_elo)
			pts_elo.append(Vector3(p_pino.x + cos(u_e) * 0.0053, p_pino.y + sin(u_e) * 0.0053, 0.0))
		_tubo_curva(pts_elo, 0.0028, COR_LATAO, 6, true, false, PackedFloat32Array(), 0.85, 0.60)

	# 4) Asa principal em varao redondo continuo (nasce nos olhais terminais e passa pelo pivo y = 0)
	var pts_asa: Array[Vector3] = []
	var raios_asa: PackedFloat32Array = PackedFloat32Array()
	var n_asa: int = 28
	for i: int in n_asa + 1:
		var t: float = float(i) / float(n_asa)
		var ang_a: float = PI * t
		var ax: float = cos(ang_a) * 0.1065
		var ay: float = -0.1155 + sin(ang_a) * 0.1210
		pts_asa.append(Vector3(ax, ay, 0.0))
		var ponta: float = minf(t, 1.0 - t)
		var afin: float = smoothstep(0.0, 0.08, ponta)
		raios_asa.append(lerpf(0.0036, 0.0054, afin))
	_tubo_curva(pts_asa, 0.0054, COR_LATAO, 8, false, true, raios_asa, 0.94, 0.72)


func _construir_grade() -> void:
	var cor_junta: String = "7e4918"
	var cor_aresta: String = "f0bd58"

	# 4 hastes curvas em arame redondo continuo nascendo dos aros superior e inferior
	for i: int in 4:
		var a: float = PI * 0.25 + float(i) * PI * 0.5
		var dx: float = cos(a)
		var dz: float = sin(a)

		var pts_haste: Array[Vector3] = []
		var n_h: int = 10
		for k: int in n_h + 1:
			var t: float = float(k) / float(n_h)
			var yh: float = lerpf(-0.1565, -0.3135, t)
			var rh: float = lerpf(0.1055, 0.1085, t) + sin(t * PI) * 0.0185
			pts_haste.append(Vector3(dx * rh, yh, dz * rh))
		_tubo_curva(pts_haste, 0.0044, COR_BRONZE, 6, false, true, PackedFloat32Array(), 0.84, 0.52)

		# Sapata de engate no aro superior da tampa
		var p_sup0: Vector3 = pts_haste[0]
		var dir_sup: Vector3 = (pts_haste[1] - p_sup0).normalized()
		_local(p_sup0 - dir_sup * 0.0020, _eixo(dir_sup))
		var perf_sap_sup: Array = [
			_anel(0.0000, 0.0074, cor_junta, 0.42, 0.10),
			_anel(0.0038, 0.0068, COR_LATAO, 0.78, 0.65),
			_anel(0.0085, 0.0046, COR_BRONZE, 0.82, 0.40),
		]
		_torno_suave(Vector3.ZERO, perf_sap_sup, 8)
		_volta()

		# Sapata de engate no aro inferior do reservatorio
		var p_inf0: Vector3 = pts_haste[n_h]
		var dir_inf: Vector3 = (pts_haste[n_h - 1] - p_inf0).normalized()
		_local(p_inf0 - dir_inf * 0.0020, _eixo(dir_inf))
		var perf_sap_inf: Array = [
			_anel(0.0000, 0.0078, cor_junta, 0.42, 0.10),
			_anel(0.0042, 0.0070, COR_LATAO, 0.78, 0.65),
			_anel(0.0092, 0.0046, COR_BRONZE, 0.82, 0.40),
		]
		_torno_suave(Vector3.ZERO, perf_sap_inf, 8)
		_volta()

		# Luva/abracadeira de solda no cruzamento com o anel horizontal central
		var p_meio: Vector3 = Vector3(dx * 0.1255, -0.2350, dz * 0.1255)
		_local(p_meio + Vector3(0.0, -0.0060, 0.0))
		var perf_luva: Array = [
			_anel(0.0000, 0.0048, cor_junta, 0.55, 0.25),
			_anel(0.0030, 0.0064, cor_aresta, 0.90, 0.85),
			_anel(0.0090, 0.0064, cor_aresta, 0.90, 0.85),
			_anel(0.0120, 0.0048, cor_junta, 0.55, 0.25),
		]
		_torno_suave(Vector3.ZERO, perf_luva, 8)
		_volta()

	# Anel horizontal central em arame redondo continuo (passando nas 4 luvas)
	var pts_anel: Array[Vector3] = []
	var n_anel: int = 28
	for i: int in n_anel:
		var u_g: float = TAU * float(i) / float(n_anel)
		pts_anel.append(Vector3(cos(u_g) * 0.1255, -0.2350, sin(u_g) * 0.1255))
	_tubo_curva(pts_anel, 0.0038, COR_LATAO, 6, true, false, PackedFloat32Array(), 0.90, 0.68)


func _construir_base_e_deposito() -> void:
	var cor_aresta: String = "f0bd58"
	var cor_junta: String = "7e4918"

	# 1) Base + reservatorio de oleo redondo e liso com rebordos virados, friso e pequenas mossas
	var mossas_dep: Array = [
		{"ang": 0.42, "y": -0.345, "prof": 0.0018, "ra": 0.28, "ry": 0.0090},
		{"ang": 1.92, "y": -0.340, "prof": 0.0021, "ra": 0.30, "ry": 0.0095},
		{"ang": 3.58, "y": -0.348, "prof": 0.0017, "ra": 0.27, "ry": 0.0085},
		{"ang": 5.18, "y": -0.339, "prof": 0.0019, "ra": 0.29, "ry": 0.0090},
	]
	var perfil_dep: Array = [
		_anel(-0.3806, 0.0000, COR_ESCURO, 0.28, 0.0),
		_anel(-0.3820, 0.0940, COR_BRONZE, 0.48, 0.20),
		_anel(-0.3765, 0.1190, cor_aresta, 0.92, 0.92),
		_anel(-0.3695, 0.1252, COR_LATAO, 0.82, 0.60),
		_anel(-0.3660, 0.1230, cor_junta, 0.44, 0.10),
		_anel(-0.3545, 0.1302, COR_BRONZE, 0.85, 0.28),
		_anel(-0.3420, 0.1320, COR_BRONZE, 0.92, 0.35),
		_anel(-0.3300, 0.1288, COR_BRONZE, 0.88, 0.30),
		_anel(-0.3240, 0.1240, cor_junta, 0.56, 0.12),
		_anel(-0.3210, 0.1262, cor_aresta, 0.94, 0.92),
		_anel(-0.3125, 0.1105, COR_LATAO, 0.86, 0.48),
		_anel(-0.3082, 0.0988, cor_junta, 0.50, 0.12),
		_anel(-0.3046, 0.0948, cor_aresta, 0.92, 0.86),
		_anel(-0.3135, 0.0852, COR_ESCURO, 0.36, 0.10),
		_anel(-0.3145, 0.0475, COR_ESCURO, 0.36, 0.05),
	]
	_torno_suave(Vector3.ZERO, perfil_dep, 32, mossas_dep)

	# 2) Tampao/bocal de enchimento de oleo no ombro do reservatorio (entre haste e roda)
	var ang_tampao: float = 2.74
	var ct: float = cos(ang_tampao)
	var st: float = sin(ang_tampao)
	var pos_tampao: Vector3 = Vector3(ct * 0.1155, -0.3168, st * 0.1155)
	var dir_tampao: Vector3 = Vector3(ct * 0.42, 0.907, st * 0.42).normalized()
	_local(pos_tampao, _eixo(dir_tampao))
	var perfil_tampao: Array = [
		_anel(-0.0030, 0.0076, cor_junta, 0.38, 0.05),
		_anel(0.0025, 0.0074, COR_BRONZE, 0.70, 0.30),
		_anel(0.0040, 0.0094, cor_aresta, 0.92, 0.88),
		_anel(0.0082, 0.0094, cor_aresta, 0.94, 0.90),
		_anel(0.0094, 0.0068, COR_LATAO, 0.88, 0.55),
		_anel(0.0098, 0.0000, COR_LATAO, 0.86, 0.30),
	]
	_torno_suave(Vector3.ZERO, perfil_tampao, 16, [], 4, 0.0005, 0.0038, 0.0086)
	_volta()


func _construir_queimador() -> void:
	var cor_aresta: String = "f0bd58"
	var cor_junta: String = "7e4918"

	# 1) Corpo do queimador (colarinho, galeria de ar, cupula defletora e guia de pavio)
	var perfil_queim: Array = [
		_anel(-0.3152, 0.0505, cor_junta, 0.34, 0.05),
		_anel(-0.3102, 0.0512, COR_COBRE, 0.78, 0.65),
		_anel(-0.3052, 0.0452, COR_BRONZE, 0.54, 0.15),
		_anel(-0.2998, 0.0472, cor_aresta, 0.88, 0.82),
		_anel(-0.2925, 0.0412, COR_COBRE, 0.75, 0.35),
		_anel(-0.2835, 0.0345, COR_COBRE, 0.82, 0.50),
		_anel(-0.2775, 0.0235, COR_LATAO, 0.90, 0.82),
		_anel(-0.2704, 0.0124, cor_aresta, 0.88, 0.78),
		_anel(-0.2722, 0.0078, COR_ESCURO, 0.25, 0.0),
	]
	_torno_suave(Vector3.ZERO, perfil_queim, 20)

	# 2) Pavio escuro e carbonizado na ponta, visivel logo na base da chama (ID 1 = pavio fosco)
	_mat_id = 1.0 / 255.0
	var perfil_pavio: Array = [
		_anel(-0.2735, 0.0076, "3a2614", 0.42, 0.0),
		_anel(-0.2645, 0.0070, "23180f", 0.62, 0.05),
		_anel(-0.2592, 0.0056, "16110e", 0.75, 0.10),
		_anel(-0.2575, 0.0000, "2b241d", 0.80, 0.10),
	]
	_torno_suave(Vector3.ZERO, perfil_pavio, 10)
	_mat_id = 0.0

	# 3) Eixo, bucha e roda recartilhada de regular a chama (saindo para -X logo acima do ombro)
	var y_bucha: float = -0.3045
	var y_roda: float = -0.3000
	var pts_eixo: Array[Vector3] = [
		Vector3(-0.0430, y_bucha, 0.0),
		Vector3(-0.0950, y_bucha, 0.0),
		Vector3(-0.1280, y_roda, 0.0),
	]
	_tubo_curva(pts_eixo, 0.0025, COR_BRONZE, 6, false, true, PackedFloat32Array(), 0.72, 0.35)

	# Bucha/colarinho no aro inferior por onde sai o eixo
	_local(Vector3(-0.0910, y_bucha, 0.0), _eixo(Vector3.LEFT))
	var perfil_bucha: Array = [
		_anel(0.0000, 0.0058, cor_junta, 0.42, 0.10),
		_anel(0.0055, 0.0056, COR_COBRE, 0.78, 0.58),
		_anel(0.0125, 0.0038, COR_LATAO, 0.88, 0.72),
	]
	_torno_suave(Vector3.ZERO, perfil_bucha, 10)
	_volta()

	# Roda recartilhada de regular a chama (6 gomos suaves na borda, rebaixo e porca central)
	_local(Vector3(-0.1275, y_roda, 0.0), _eixo(Vector3.LEFT))
	var perfil_roda: Array = [
		_anel(-0.0022, 0.0000, COR_BRONZE, 0.45, 0.10),
		_anel(-0.0016, 0.0138, COR_LATAO, 0.90, 0.85),
		_anel(0.0016, 0.0140, cor_aresta, 0.96, 0.96),
		_anel(0.0023, 0.0096, COR_BRONZE, 0.70, 0.45),
		_anel(0.0016, 0.0044, COR_ESCURO, 0.45, 0.10),
		_anel(0.0035, 0.0034, cor_aresta, 0.94, 0.88),
		_anel(0.0039, 0.0000, cor_aresta, 0.90, 0.75),
	]
	_torno_suave(Vector3.ZERO, perfil_roda, 24, [], 6, 0.0014, -0.0020, 0.0022)
	_volta()


func _construir_vidro() -> void:
	# 1) Parede interna emitida primeiro (de cima para baixo -> normais apontam para dentro;
	#    com cull_back, apenas a metade traseira aparece e desenha antes da parede frontal).
	#    UV2.x = 0.0 marca face interna; UV2.y = peso de espessura de bordo.
	var perfil_int: Array = [
		_anel(-0.1582, 0.0794, "ffffff", 0.0, 0.90),
		_anel(-0.1840, 0.0942, "ffffff", 0.0, 0.12),
		_anel(-0.2280, 0.1068, "ffffff", 0.0, 0.00),
		_anel(-0.2680, 0.1038, "ffffff", 0.0, 0.00),
		_anel(-0.2960, 0.0938, "ffffff", 0.0, 0.25),
		_anel(-0.3105, 0.0836, "ffffff", 0.0, 0.90),
	]
	_torno_suave(Vector3.ZERO, perfil_int, 32)

	# 2) Bordo superior espesso (~4 mm de vidro soprado)
	var perfil_bordo_sup: Array = [
		_anel(-0.1580, 0.0836, "ffffff", 0.7, 1.00),
		_anel(-0.1566, 0.0815, "ffffff", 0.7, 1.00),
		_anel(-0.1582, 0.0794, "ffffff", 0.7, 1.00),
	]
	_torno_suave(Vector3.ZERO, perfil_bordo_sup, 32)

	# 3) Parede externa emitida por ultimo (normais para fora -> metade frontal com reflexo e fuligem)
	#    Inclui labios de vidro espesso logo abaixo do colarinho (-0.165) e acima do aro (-0.303).
	var perfil_ext: Array = [
		_anel(-0.3112, 0.0878, "ffffff", 1.0, 1.00),
		_anel(-0.3030, 0.0932, "ffffff", 1.0, 0.90),
		_anel(-0.2920, 0.0985, "ffffff", 1.0, 0.28),
		_anel(-0.2640, 0.1088, "ffffff", 1.0, 0.04),
		_anel(-0.2320, 0.1112, "ffffff", 1.0, 0.00),
		_anel(-0.1970, 0.1044, "ffffff", 1.0, 0.04),
		_anel(-0.1652, 0.0878, "ffffff", 1.0, 0.92),
		_anel(-0.1580, 0.0836, "ffffff", 1.0, 1.00),
	]
	_torno_suave(Vector3.ZERO, perfil_ext, 32)


func _criar_material_vidro() -> ShaderMaterial:
	var sh: Shader = Shader.new()
	sh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, unshaded;

uniform float intensidade : hint_range(0.0, 1.0) = 1.0;
uniform float tremor = 0.0;

varying vec3 pos_local;
varying float dist_cam;

float hash31(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float n000 = hash31(i + vec3(0.0, 0.0, 0.0));
	float n100 = hash31(i + vec3(1.0, 0.0, 0.0));
	float n010 = hash31(i + vec3(0.0, 1.0, 0.0));
	float n110 = hash31(i + vec3(1.0, 1.0, 0.0));
	float n001 = hash31(i + vec3(0.0, 0.0, 1.0));
	float n101 = hash31(i + vec3(1.0, 0.0, 1.0));
	float n011 = hash31(i + vec3(0.0, 1.0, 1.0));
	float n111 = hash31(i + vec3(1.0, 1.0, 1.0));
	float nx00 = mix(n000, n100, f.x);
	float nx10 = mix(n010, n110, f.x);
	float nx01 = mix(n001, n101, f.x);
	float nx11 = mix(n011, n111, f.x);
	float nxy0 = mix(nx00, nx10, f.y);
	float nxy1 = mix(nx01, nx11, f.y);
	return mix(nxy0, nxy1, f.z);
}

float fbm3(vec3 p) {
	float v = 0.0;
	float amp = 0.55;
	for (int i = 0; i < 3; i++) {
		v += amp * noise3(p);
		p = p * 2.05 + vec3(11.3, 5.7, 17.1);
		amp *= 0.48;
	}
	return v;
}

void vertex() {
	pos_local = VERTEX;
	dist_cam = length((VIEW_MATRIX * (MODEL_MATRIX * vec4(VERTEX, 1.0))).xyz);
}

void fragment() {
	float face_ext = clamp(UV2.x, 0.0, 1.0);
	float bordo = clamp(UV2.y, 0.0, 1.0);
	float h = clamp((pos_local.y - (-0.3112)) / 0.1532, 0.0, 1.0);
	float viva = clamp(intensidade, 0.0, 1.0);
	float pulso = 1.0 + 0.10 * tremor;
	float longe = smoothstep(1.10, 2.80, dist_cam);

	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fres = pow(max(1.0 - ndv, 0.0001), 2.0);

	// Cores em espaco LINEAR real: vidro frio sem brilho quando apagada; ambar-ouro quente quando acesa
	vec3 cor_frio = mix(vec3(0.06, 0.11, 0.15), vec3(0.16, 0.27, 0.31), fres * 0.65 + bordo * 0.35);
	vec3 cor_quente_base = mix(vec3(0.80, 0.28, 0.025), vec3(1.00, 0.54, 0.08), fres * 0.55 + bordo * 0.45);
	vec3 cor = mix(cor_frio, cor_quente_base, viva);

	// Fuligem pintada em cima do vidro (mancha irregular marrom-carvao sob a tampa)
	float r_ful = fbm3(pos_local * 26.0 + vec3(3.2, 1.8, 7.4));
	float r_ful2 = noise3(pos_local * 58.0 + vec3(8.1, 4.3, 2.2));
	float h_ful = h + (r_ful - 0.5) * 0.24 + (r_ful2 - 0.5) * 0.08;
	float fuligem = smoothstep(0.60, 0.92, h_ful) * (0.72 + 0.28 * r_ful);
	vec3 cor_fuligem = mix(vec3(0.020, 0.013, 0.009), vec3(0.065, 0.032, 0.010), viva * (1.0 - fuligem * 0.65));

	// Alpha: limpido de perto sobre queimador/pavio; mais cheio a distancia para o vidro inteiro brilhar
	float halo_v = exp(-pow((h - 0.50) / 0.34, 2.0));
	float alpha_perto = mix(0.10, 0.48, fres) + bordo * 0.22 + halo_v * 0.10 * viva;
	float alpha_longe = mix(0.46, 0.72, fres) + bordo * 0.20 + halo_v * 0.20 * viva;
	float alpha_base = mix(alpha_perto, alpha_longe, longe * viva);
	float peso_face = mix(mix(0.22, 0.42, longe * viva), 1.0, face_ext);
	float alpha = alpha_base * peso_face;

	float f_vis = fuligem * mix(0.28, 0.86, face_ext);
	cor = mix(cor, cor_fuligem, clamp(f_vis * 1.15, 0.0, 0.94));
	alpha = max(alpha, f_vis * mix(0.76, 0.54, longe));

	// Brilho HDR em ouro-ambar LINEAR puro (canal azul baixo -> brilha dourado vivo sem virar branco!)
	float ndv_s = max(ndv, 0.0001);
	float nucleo = exp(-pow((h - 0.52) / 0.30, 2.0)) * (0.42 + 0.58 * pow(ndv_s, 0.78));
	float mask_pavio = smoothstep(0.28, 0.54, h);
	float peso_halo = mix(nucleo * mask_pavio, 0.62 + 0.38 * nucleo, longe);
	float corta_ful = 1.0 - fuligem * mix(0.88, 0.45, longe);

	vec3 c_miolo = vec3(1.00, 0.62, 0.11);
	vec3 c_ambar = vec3(1.00, 0.36, 0.03);
	vec3 c_luz = mix(c_ambar, c_miolo, pow(ndv_s, 1.10) * halo_v);

	float ganho_dist = mix(0.85, 3.85, longe);
	float peso_hdr_face = mix(mix(0.18, 0.40, longe), 1.0, face_ext);
	vec3 brilho_hdr = c_luz * (peso_halo * ganho_dist * corta_ful * peso_hdr_face * viva * pulso);

	// Bordo espesso guiando luz ambar quente por dentro quando acesa
	vec3 brilho_bordo = vec3(1.00, 0.44, 0.04) * (bordo * mix(0.24, 1.05, longe) * (1.0 - fuligem * 0.72) * peso_hdr_face * viva * pulso);
	// Halo quente nos bordos laterais (fresnel) a distancia para o globo brilhar dourado entre os arames
	vec3 brilho_fres = vec3(1.00, 0.38, 0.03) * (fres * mix(0.18, 1.30, longe) * corta_ful * peso_hdr_face * viva * pulso);
	vec3 emissao_tela = brilho_hdr + brilho_bordo + brilho_fres;

	// Reflexo pintado estreito apenas na parede externa (pincelada curva dourado-creme)
	if (face_ext > 0.55) {
		vec3 n_v = normalize(NORMAL);
		float traco_ruido = (fbm3(pos_local * 20.0 + vec3(5.5, 2.1, 9.0)) - 0.5) * 0.028;
		float curva_x = n_v.x + 0.36 + n_v.y * 0.13 + traco_ruido;
		float faixa_p = exp(-pow(curva_x / 0.044, 2.0));
		float janela_h = smoothstep(0.15, 0.25, h) * (1.0 - smoothstep(0.64, 0.77, h));
		float risco_p = smoothstep(0.34, 0.74, faixa_p) * janela_h * (1.0 - fuligem * 0.78);

		float quebra = 0.30 + 0.70 * smoothstep(0.012, 0.042, abs(h - 0.60));
		risco_p *= quebra;

		float curva_s = n_v.x - 0.60 - n_v.y * 0.10;
		float risco_s = smoothstep(0.46, 0.82, exp(-pow(curva_s / 0.034, 2.0)))
			* smoothstep(0.24, 0.36, h) * (1.0 - smoothstep(0.60, 0.72, h)) * 0.28 * (1.0 - fuligem * 0.82);

		float reflexo = clamp(risco_p + risco_s, 0.0, 1.0);
		vec3 cor_ref = mix(vec3(0.32, 0.44, 0.54), vec3(1.00, 0.74, 0.26), viva);
		cor = mix(cor, cor_ref, reflexo * 0.86);
		alpha = clamp(alpha + reflexo * 0.50, 0.0, 0.90);
		emissao_tela += vec3(1.00, 0.72, 0.24) * (reflexo * 0.24 * viva * (1.0 - longe * 0.5));
	}

	float alpha_final = clamp(alpha, 0.0, 0.90);
	// Compensa blend_mix (ALBEDO * ALPHA) para entregar a energia HDR exata na tela sem perder transparencia
	ALBEDO = cor + emissao_tela / max(alpha_final, 0.16);
	ALPHA = alpha_final;
}
"""
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = sh
	mat.render_priority = 1
	mat.set_shader_parameter(&"intensidade", 1.0)
	mat.set_shader_parameter(&"tremor", 0.0)
	return mat


func _construir_suporte() -> void:
	_limpar_buffers()
	var ponta_haste: Vector3 = Vector3(0.0, 0.04, 0.0)
	var base_mastro: Vector3 = haste_para_mastro
	if base_mastro.length_squared() < 0.01:
		base_mastro = Vector3(0.0, 0.04, 0.22)

	# Braco superior suave ligando o mastro ao gancho da lanterna (ID 2 = ferro forjado)
	_mat_id = 2.0 / 255.0
	var pts_braco: Array[Vector3] = [
		base_mastro,
		base_mastro.lerp(ponta_haste, 0.35) + Vector3(0.0, 0.010, 0.0),
		base_mastro.lerp(ponta_haste, 0.72) + Vector3(0.0, 0.012, 0.0),
		ponta_haste,
	]
	var raios_braco: PackedFloat32Array = PackedFloat32Array([0.017, 0.0155, 0.014, 0.0125])
	_tubo_curva(pts_braco, 0.015, COR_ESCURO, 10, false, true, raios_braco, 0.76, 0.30)

	# Mao francesa curva elegante abaixo do braco
	var pe_escora: Vector3 = base_mastro + Vector3(0.0, -0.22, 0.0)
	var meio_braco: Vector3 = base_mastro.lerp(ponta_haste, 0.58) + Vector3(0.0, 0.008, 0.0)
	var ctrl_escora: Vector3 = pe_escora.lerp(meio_braco, 0.5) + Vector3(0.0, 0.032, 0.0)
	var pts_escora: Array[Vector3] = []
	for i: int in 7:
		var t: float = float(i) / 6.0
		var u: float = 1.0 - t
		pts_escora.append(pe_escora * (u * u) + ctrl_escora * (2.0 * u * t) + meio_braco * (t * t))
	_tubo_curva(pts_escora, 0.0115, COR_ESCURO, 8, false, true, PackedFloat32Array(), 0.72, 0.28)

	# Gancho curvo de latao descendo da ponta ate abracar o pivo (0, 0, 0) (ID 0 = latao)
	_mat_id = 0.0
	var pts_gancho: Array[Vector3] = [
		ponta_haste,
		Vector3(0.0, 0.022, 0.0),
		Vector3(0.0, 0.012, -0.008),
		Vector3(0.0, 0.002, -0.011),
		Vector3(0.0, -0.005, -0.003),
		Vector3(0.0, -0.003, 0.009),
		Vector3(0.0, 0.006, 0.013),
	]
	_tubo_curva(pts_gancho, 0.0068, COR_LATAO, 8, false, true, PackedFloat32Array(), 0.88, 0.65)

	# Abracadeira suave no mastro com rebordos
	var perfil_abr: Array = [
		_anel(-0.040, 0.038, COR_ESCURO, 0.45, 0.10),
		_anel(-0.036, 0.047, COR_BRONZE, 0.85, 0.70),
		_anel(-0.024, 0.045, COR_BRONZE, 0.82, 0.35),
		_anel(0.024, 0.045, COR_BRONZE, 0.82, 0.35),
		_anel(0.036, 0.047, COR_BRONZE, 0.85, 0.70),
		_anel(0.040, 0.038, COR_ESCURO, 0.45, 0.10),
	]
	_torno_suave(base_mastro, perfil_abr, 14)
	_suporte_mesh = _juntar(self, "SuporteMastro", _mat_metal)


func _criar_malha_chama(larg: float, alt: float) -> ArrayMesh:
	var mw: float = larg * 0.5
	var mh: float = alt * 0.5
	var verts: PackedVector3Array = PackedVector3Array([
		Vector3(-mw, -mh, 0.0), Vector3(mw, -mh, 0.0), Vector3(mw, mh, 0.0), Vector3(-mw, mh, 0.0),
		Vector3(0.0, -mh, -mw), Vector3(0.0, -mh, mw), Vector3(0.0, mh, mw), Vector3(0.0, mh, -mw),
	])
	var uvs: PackedVector2Array = PackedVector2Array([
		Vector2(0.0, 1.0), Vector2(1.0, 1.0), Vector2(1.0, 0.0), Vector2(0.0, 0.0),
		Vector2(0.0, 1.0), Vector2(1.0, 1.0), Vector2(1.0, 0.0), Vector2(0.0, 0.0),
	])
	var norms: PackedVector3Array = PackedVector3Array([
		Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK,
		Vector3.RIGHT, Vector3.RIGHT, Vector3.RIGHT, Vector3.RIGHT,
	])
	var idx: PackedInt32Array = PackedInt32Array([
		0, 1, 2, 0, 2, 3,
		4, 5, 6, 4, 6, 7,
	])
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_INDEX] = idx
	var m: ArrayMesh = ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


# ==============================================================================
# Auxiliares de geometria (construcao unica em _ready)
# ==============================================================================

func _limpar_buffers() -> void:
	_v.clear()
	_ns.clear()
	_col.clear()
	_uv.clear()
	_uv2.clear()
	_ix.clear()
	_mat_id = 0.0
	_origem = Transform3D.IDENTITY
	_pilha.clear()


func _local(p: Vector3, b: Basis = Basis.IDENTITY) -> void:
	_pilha.append(_origem)
	_origem = _origem * Transform3D(b, p)


func _volta() -> void:
	_origem = _pilha.pop_back() as Transform3D


func _juntar(pai: Node3D, nome: String, mat: Material) -> MeshInstance3D:
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = _v.duplicate()
	arr[Mesh.ARRAY_NORMAL] = _ns.duplicate()
	arr[Mesh.ARRAY_COLOR] = _col.duplicate()
	if _uv.size() == _v.size() and _uv.size() > 0:
		arr[Mesh.ARRAY_TEX_UV] = _uv.duplicate()
	if _uv2.size() == _v.size() and _uv2.size() > 0:
		arr[Mesh.ARRAY_TEX_UV2] = _uv2.duplicate()
	arr[Mesh.ARRAY_INDEX] = _ix.duplicate()

	var malha: ArrayMesh = ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	malha.surface_set_material(0, mat)

	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.name = nome
	mi.mesh = malha
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(mi)
	_limpar_buffers()
	return mi


func _anel(y: float, r: float, cor_hex: String, ao: float = 1.0, aresta: float = 0.0) -> Dictionary:
	return {"y": y, "r": r, "cor": cor_hex, "ao": ao, "aresta": aresta}


func _emitir_tri(i0: int, i1: int, i2: int, inverter: bool = false) -> void:
	var a: Vector3 = _v[i0]
	var b: Vector3 = _v[i1]
	var c: Vector3 = _v[i2]
	if (b - a).cross(c - a).length_squared() <= 1e-14:
		return
	_ix.append(i0)
	if inverter:
		_ix.append(i2)
		_ix.append(i1)
	else:
		_ix.append(i1)
		_ix.append(i2)


func _torno_suave(
	p: Vector3,
	perfil: Array,
	n: int = 36,
	mossas: Array = [],
	friso_freq: int = 0,
	friso_amp: float = 0.0,
	friso_y0: float = 0.0,
	friso_y1: float = 0.0
) -> void:
	var m: int = perfil.size()
	if m < 2 or n < 3:
		return
	_local(p)
	var inv_det: bool = _origem.basis.determinant() < 0.0
	var mat_n: Basis = _origem.basis.inverse().transposed()

	# Pre-calcula posicoes locais na grade m x n (com mossas e frisado discreto)
	var pos_grade: Array = []
	var eh_polo: PackedByteArray = PackedByteArray()
	var cores: PackedColorArray = PackedColorArray()
	var aos: PackedFloat32Array = PackedFloat32Array()
	var arestas: PackedFloat32Array = PackedFloat32Array()

	for k: int in m:
		var d: Dictionary = perfil[k] as Dictionary
		var yk: float = float(d["y"])
		var rk: float = float(d["r"])
		var polo: bool = rk <= 1e-5
		eh_polo.append(1 if polo else 0)
		var cor_raw: Color = Color(String(d["cor"]))
		cores.append(Color(cor_raw.r, cor_raw.g, cor_raw.b, _mat_id))
		aos.append(float(d["ao"]))
		arestas.append(float(d["aresta"]))

		var linha: PackedVector3Array = PackedVector3Array()
		if polo:
			linha.append(Vector3(0.0, yk, 0.0))
		else:
			var f_peso: float = 0.0
			if friso_freq > 0 and friso_amp > 0.0 and friso_y1 > friso_y0:
				var ft: float = (yk - friso_y0) / (friso_y1 - friso_y0)
				if ft > 0.0 and ft < 1.0:
					f_peso = sin(ft * PI)
			for i: int in n:
				var u: float = TAU * float(i) / float(n)
				var r_mod: float = rk
				if f_peso > 0.0:
					r_mod += friso_amp * f_peso * cos(u * float(friso_freq))
				if not mossas.is_empty() and k > 0 and k < m - 1:
					for mv: Variant in mossas:
						var md: Dictionary = mv as Dictionary
						var da: float = wrapf(u - float(md["ang"]), -PI, PI)
						var ra: float = float(md["ra"])
						var ry: float = float(md["ry"])
						var d2: float = (da / ra) * (da / ra) + ((yk - float(md["y"])) / ry) * ((yk - float(md["y"])) / ry)
						if d2 < 6.0:
							r_mod -= float(md["prof"]) * exp(-d2)
				r_mod = maxf(0.0005, r_mod)
				linha.append(Vector3(cos(u) * r_mod, yk, sin(u) * r_mod))
		pos_grade.append(linha)

	# Adiciona vertices com normais suaves (Tv x Tu aponta para fora no sentido anti-horario (r,y))
	var idx_linhas: Array = []
	for k: int in m:
		var v_coord: float = float(k) / float(m - 1)
		var cor_k: Color = cores[k]
		var uv2_k: Vector2 = Vector2(aos[k], arestas[k])
		var indices_k: PackedInt32Array = PackedInt32Array()

		if eh_polo[k] == 1:
			var pos_polo: Vector3 = (pos_grade[k] as PackedVector3Array)[0]
			var nrm_polo: Vector3 = Vector3.DOWN if k == 0 else Vector3.UP
			var nrm_w: Vector3 = (mat_n * nrm_polo).normalized()
			var idx_p: int = _v.size()
			_v.append(_origem * pos_polo)
			_ns.append(nrm_w)
			_col.append(cor_k)
			_uv.append(Vector2(0.5, v_coord))
			_uv2.append(uv2_k)
			indices_k.append(idx_p)
		else:
			var linha_k: PackedVector3Array = pos_grade[k] as PackedVector3Array
			for i_col: int in n + 1:
				var i: int = i_col % n
				var i_prev: int = (i - 1 + n) % n
				var i_next: int = (i + 1) % n
				var pk: Vector3 = linha_k[i]
				var tu: Vector3 = linha_k[i_next] - linha_k[i_prev]

				var tv: Vector3 = Vector3.ZERO
				if k == 0:
					var l_next: PackedVector3Array = pos_grade[1] as PackedVector3Array
					var p_next: Vector3 = l_next[0] if eh_polo[1] == 1 else l_next[i]
					tv = (p_next - pk).normalized()
				elif k == m - 1:
					var l_prev: PackedVector3Array = pos_grade[m - 2] as PackedVector3Array
					var p_prev: Vector3 = l_prev[0] if eh_polo[m - 2] == 1 else l_prev[i]
					tv = (pk - p_prev).normalized()
				else:
					var l_prev2: PackedVector3Array = pos_grade[k - 1] as PackedVector3Array
					var l_next2: PackedVector3Array = pos_grade[k + 1] as PackedVector3Array
					var p_prev2: Vector3 = l_prev2[0] if eh_polo[k - 1] == 1 else l_prev2[i]
					var p_next2: Vector3 = l_next2[0] if eh_polo[k + 1] == 1 else l_next2[i]
					var d1: Vector3 = pk - p_prev2
					var d2: Vector3 = p_next2 - pk
					var s1: Vector3 = d1.normalized() if d1.length_squared() > 1e-12 else Vector3.ZERO
					var s2: Vector3 = d2.normalized() if d2.length_squared() > 1e-12 else Vector3.ZERO
					tv = s1 + s2
					if tv.length_squared() < 1e-10:
						tv = s2 if s2.length_squared() > 1e-10 else Vector3.UP
					else:
						tv = tv.normalized()

				var nrm_l: Vector3 = tv.cross(tu)
				if nrm_l.length_squared() < 1e-12:
					var u_fb: float = TAU * float(i) / float(n)
					nrm_l = Vector3(cos(u_fb), 0.0, sin(u_fb))
				else:
					nrm_l = nrm_l.normalized()

				var idx_v: int = _v.size()
				_v.append(_origem * pk)
				_ns.append((mat_n * nrm_l).normalized())
				_col.append(cor_k)
				_uv.append(Vector2(float(i_col) / float(n), v_coord))
				_uv2.append(uv2_k)
				indices_k.append(idx_v)
		idx_linhas.append(indices_k)

	# Conecta aneis sem triangulos degenerados nos polos
	for k: int in m - 1:
		var a_idx: PackedInt32Array = idx_linhas[k] as PackedInt32Array
		var b_idx: PackedInt32Array = idx_linhas[k + 1] as PackedInt32Array
		var polo_a: bool = eh_polo[k] == 1
		var polo_b: bool = eh_polo[k + 1] == 1
		if polo_a and polo_b:
			continue
		elif polo_a:
			var p0: int = a_idx[0]
			for i: int in n:
				_emitir_tri(p0, b_idx[i + 1], b_idx[i], inv_det)
		elif polo_b:
			var p1: int = b_idx[0]
			for i: int in n:
				_emitir_tri(a_idx[i], a_idx[i + 1], p1, inv_det)
		else:
			for i: int in n:
				var v00: int = a_idx[i]
				var v01: int = a_idx[i + 1]
				var v10: int = b_idx[i]
				var v11: int = b_idx[i + 1]
				_emitir_tri(v00, v01, v11, inv_det)
				_emitir_tri(v00, v11, v10, inv_det)

	_volta()


func _tubo_curva(
	pts_in: Array[Vector3],
	raio: float,
	cor_hex: String,
	lados: int = 10,
	fechado: bool = false,
	tampas: bool = true,
	raios_por_ponto: PackedFloat32Array = PackedFloat32Array(),
	ao: float = 1.0,
	aresta: float = 0.0
) -> void:
	# Limpa pontos duplicados consecutivos para evitar segmentos de comprimento zero
	var pts: Array[Vector3] = []
	var raios: PackedFloat32Array = PackedFloat32Array()
	var usar_raios: bool = raios_por_ponto.size() == pts_in.size()
	for i: int in pts_in.size():
		var pt: Vector3 = pts_in[i]
		if pts.is_empty() or pts[pts.size() - 1].distance_squared_to(pt) > 1e-10:
			pts.append(pt)
			raios.append(raios_por_ponto[i] if usar_raios else raio)
	if fechado and pts.size() >= 2 and pts[0].distance_squared_to(pts[pts.size() - 1]) <= 1e-10:
		pts.pop_back()
		raios.resize(pts.size())

	var m: int = pts.size()
	if m < (3 if fechado else 2) or lados < 3:
		return

	var inv_det: bool = _origem.basis.determinant() < 0.0
	var mat_n: Basis = _origem.basis.inverse().transposed()
	var cor_raw: Color = Color(cor_hex)
	var cor_v: Color = Color(cor_raw.r, cor_raw.g, cor_raw.b, _mat_id)
	var uv2_v: Vector2 = Vector2(ao, aresta)

	# Calcula tangentes suaves ao longo da curva
	var tangs: Array[Vector3] = []
	for k: int in m:
		var tk: Vector3 = Vector3.UP
		if fechado:
			var p_ant: Vector3 = pts[(k - 1 + m) % m]
			var p_prox: Vector3 = pts[(k + 1) % m]
			var d_c: Vector3 = p_prox - p_ant
			tk = d_c.normalized() if d_c.length_squared() > 1e-12 else Vector3.UP
		elif k == 0:
			tk = (pts[1] - pts[0]).normalized()
		elif k == m - 1:
			tk = (pts[m - 1] - pts[m - 2]).normalized()
		else:
			var d1: Vector3 = (pts[k] - pts[k - 1]).normalized()
			var d2: Vector3 = (pts[k + 1] - pts[k]).normalized()
			var soma: Vector3 = d1 + d2
			tk = soma.normalized() if soma.length_squared() > 1e-10 else d2
		tangs.append(tk)

	# Transporte paralelo (Bishop frame) com b = n x t (mesma orientacao do torno)
	var ns_f: Array[Vector3] = []
	var bs_f: Array[Vector3] = []
	var t0: Vector3 = tangs[0]
	var ref_ini: Vector3 = Vector3.BACK if absf(t0.z) < 0.9 else Vector3.RIGHT
	var n_cur: Vector3 = (ref_ini - t0 * ref_ini.dot(t0)).normalized()
	ns_f.append(n_cur)
	bs_f.append(n_cur.cross(t0).normalized())

	for k: int in range(1, m):
		var t_prev: Vector3 = tangs[k - 1]
		var t_cur: Vector3 = tangs[k]
		var eixo_r: Vector3 = t_prev.cross(t_cur)
		var sin_r: float = eixo_r.length()
		var cos_r: float = clampf(t_prev.dot(t_cur), -1.0, 1.0)
		if sin_r > 1e-6:
			var ang_r: float = atan2(sin_r, cos_r)
			n_cur = n_cur.rotated(eixo_r / sin_r, ang_r)
		n_cur = n_cur - t_cur * n_cur.dot(t_cur)
		if n_cur.length_squared() < 1e-10:
			var ref_fb: Vector3 = Vector3.BACK if absf(t_cur.z) < 0.9 else Vector3.RIGHT
			n_cur = (ref_fb - t_cur * ref_fb.dot(t_cur)).normalized()
		else:
			n_cur = n_cur.normalized()
		ns_f.append(n_cur)
		bs_f.append(n_cur.cross(t_cur).normalized())

	# Remove qualquer torcao acumulada ao fechar aneis (argola / olhal)
	if fechado:
		var t_ult: Vector3 = tangs[m - 1]
		var eixo_f: Vector3 = t_ult.cross(t0)
		var sin_f: float = eixo_f.length()
		var n_volta: Vector3 = ns_f[m - 1]
		if sin_f > 1e-6:
			var ang_f: float = atan2(sin_f, clampf(t_ult.dot(t0), -1.0, 1.0))
			n_volta = n_volta.rotated(eixo_f / sin_f, ang_f)
		n_volta = (n_volta - t0 * n_volta.dot(t0)).normalized()
		var twist: float = atan2(n_volta.dot(bs_f[0]), n_volta.dot(ns_f[0]))
		if absf(twist) > 1e-5:
			for k: int in m:
				var corr: float = -twist * (float(k) / float(m))
				var nk_c: Vector3 = ns_f[k] * cos(corr) + bs_f[k] * sin(corr)
				ns_f[k] = nk_c.normalized()
				bs_f[k] = ns_f[k].cross(tangs[k]).normalized()

	# Gera vertices dos aneis (se fechado, duplica o primeiro anel no fim para UV continua)
	var total_aneis: int = m + 1 if fechado else m
	var idx_aneis: Array = []
	for k_step: int in total_aneis:
		var k: int = k_step % m
		var pk: Vector3 = pts[k]
		var rk: float = maxf(0.0004, raios[k])
		var nk: Vector3 = ns_f[k]
		var bk: Vector3 = bs_f[k]
		var v_coord: float = float(k_step) / float(total_aneis - 1)
		var linha_idx: PackedInt32Array = PackedInt32Array()
		for i_col: int in lados + 1:
			var i: int = i_col % lados
			var u: float = TAU * float(i) / float(lados)
			var dir_rad: Vector3 = nk * cos(u) + bk * sin(u)
			var pos_l: Vector3 = pk + dir_rad * rk
			var idx_v: int = _v.size()
			_v.append(_origem * pos_l)
			_ns.append((mat_n * dir_rad).normalized())
			_col.append(cor_v)
			_uv.append(Vector2(float(i_col) / float(lados), v_coord))
			_uv2.append(uv2_v)
			linha_idx.append(idx_v)
		idx_aneis.append(linha_idx)

	for k_step: int in total_aneis - 1:
		var a_idx: PackedInt32Array = idx_aneis[k_step] as PackedInt32Array
		var b_idx: PackedInt32Array = idx_aneis[k_step + 1] as PackedInt32Array
		for i: int in lados:
			var v00: int = a_idx[i]
			var v01: int = a_idx[i + 1]
			var v10: int = b_idx[i]
			var v11: int = b_idx[i + 1]
			_emitir_tri(v00, v01, v11, inv_det)
			_emitir_tri(v00, v11, v10, inv_det)

	# Tampas arredondadas planas nas extremidades de tubos abertos (com normais proprias)
	if not fechado and tampas:
		var n_ini: Vector3 = (mat_n * (-tangs[0])).normalized()
		var p_ini_idx: int = _v.size()
		_v.append(_origem * pts[0])
		_ns.append(n_ini)
		_col.append(cor_v)
		_uv.append(Vector2(0.5, 0.0))
		_uv2.append(uv2_v)
		var ring_ini: PackedInt32Array = PackedInt32Array()
		var r0: float = maxf(0.0004, raios[0])
		for i: int in lados + 1:
			var u0: float = TAU * float(i % lados) / float(lados)
			var d0: Vector3 = ns_f[0] * cos(u0) + bs_f[0] * sin(u0)
			var vi0: int = _v.size()
			_v.append(_origem * (pts[0] + d0 * r0))
			_ns.append(n_ini)
			_col.append(cor_v)
			_uv.append(Vector2(0.5 + 0.5 * cos(u0), 0.5 + 0.5 * sin(u0)))
			_uv2.append(uv2_v)
			ring_ini.append(vi0)
		for i: int in lados:
			_emitir_tri(p_ini_idx, ring_ini[i + 1], ring_ini[i], inv_det)

		var n_fim: Vector3 = (mat_n * tangs[m - 1]).normalized()
		var p_fim_idx: int = _v.size()
		_v.append(_origem * pts[m - 1])
		_ns.append(n_fim)
		_col.append(cor_v)
		_uv.append(Vector2(0.5, 1.0))
		_uv2.append(uv2_v)
		var ring_fim: PackedInt32Array = PackedInt32Array()
		var rf: float = maxf(0.0004, raios[m - 1])
		for i: int in lados + 1:
			var uf: float = TAU * float(i % lados) / float(lados)
			var df: Vector3 = ns_f[m - 1] * cos(uf) + bs_f[m - 1] * sin(uf)
			var vif: int = _v.size()
			_v.append(_origem * (pts[m - 1] + df * rf))
			_ns.append(n_fim)
			_col.append(cor_v)
			_uv.append(Vector2(0.5 + 0.5 * cos(uf), 0.5 + 0.5 * sin(uf)))
			_uv2.append(uv2_v)
			ring_fim.append(vif)
		for i: int in lados:
			_emitir_tri(ring_fim[i], ring_fim[i + 1], p_fim_idx, inv_det)


func _eixo(d: Vector3) -> Basis:
	var u: Vector3 = d.normalized()
	var ref_v: Vector3 = Vector3.BACK if absf(u.z) < 0.96 else Vector3.RIGHT
	var w: Vector3 = ref_v.cross(u).normalized()
	return Basis(w, u, w.cross(u))
