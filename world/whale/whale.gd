class_name Baleia
extends Node3D
## Baleia colossal (46 m) em geometria procedural para Godot 4.8.
## Cabeca para -Z, cauda para +Z, dorso para +Y, centro em (0, 0, 0).

const ANEIS_CORPO: int = 112
const PONTOS_ANEL: int = 56
const INDICE_CAUDA: int = 88
const JANELA_I0: int = 28
const JANELA_I1: int = 40
const JANELA_DIR_J0: int = 51
const JANELA_DIR_J1: int = 55
const JANELA_ESQ_J0: int = 29
const JANELA_ESQ_J1: int = 33
const PASSOS_PEITORAL: int = 24
const DURACAO_SOPRO: float = 2.5
const DURACAO_PISCAR: float = 0.56

@export var nivel_agua: float = 0.0:
	set(valor):
		nivel_agua = valor
		_aplicar_uniform("nivel_agua", nivel_agua)

var _construido: bool = false
var _fase: float = 0.0
var _dobra: float = 0.35
var _vel_nado: float = 1.0
var _cauda_k: float = 0.0
var _solida_ativa: bool = false

var _soprando: bool = false
var _sopro_tempo: float = 0.0

var _piscando: bool = false
var _piscar_tempo: float = 0.0
var _piscar_val: float = 0.0

var _olhar_e: Vector2 = Vector2.ZERO
var _olhar_d: Vector2 = Vector2.ZERO

var _materiais_corpo: Array[ShaderMaterial] = []
var _mat_corpo: ShaderMaterial = null
var _mat_olhos: ShaderMaterial = null
var _mat_sopro: ShaderMaterial = null

var _malha_sopro: MeshInstance3D = null
var _corpo_colisao: StaticBody3D = null
var _capsulas: Array[CollisionShape3D] = []

var _marcadores: Dictionary[String, Marker3D] = {}
var _pos_base_marcadores: Dictionary[String, Vector3] = {}
var _z_aneis: PackedFloat32Array = PackedFloat32Array()


func _init() -> void:
	_construir()


func _ready() -> void:
	if not _construido:
		_construir()
	_sincronizar_tudo()


func _process(delta: float) -> void:
	if delta <= 0.0:
		return

	# Avanca a fase de natacao continuamente de forma calma e pesada
	var taxa_fase: float = 0.28 + absf(_vel_nado) * 0.42
	_fase += delta * taxa_fase
	if _fase > TAU * 100.0:
		_fase -= TAU * 100.0
	_aplicar_uniform("fase", _fase)

	if _soprando:
		_sopro_tempo += delta
		if _sopro_tempo >= DURACAO_SOPRO:
			_soprando = false
			_sopro_tempo = 0.0
			if _malha_sopro != null:
				_malha_sopro.visible = false
			if _mat_sopro != null:
				_mat_sopro.set_shader_parameter("sopro_t", 0.0)
		else:
			if _mat_sopro != null:
				_mat_sopro.set_shader_parameter("sopro_t", _sopro_tempo / DURACAO_SOPRO)

	if _piscando:
		_piscar_tempo += delta
		if _piscar_tempo >= DURACAO_PISCAR:
			_piscando = false
			_piscar_tempo = 0.0
			_piscar_val = 0.0
		else:
			var t_p: float = _piscar_tempo / DURACAO_PISCAR
			if t_p < 0.40:
				_piscar_val = _suave(0.0, 0.40, t_p)
			elif t_p < 0.56:
				_piscar_val = 1.0
			else:
				_piscar_val = 1.0 - _suave(0.56, 1.0, t_p)
		if _mat_olhos != null:
			_mat_olhos.set_shader_parameter("piscar", _piscar_val)

	_atualizar_marcadores()


## Ajusta a velocidade de natacao (m/s) e a amplitude da dobradura do corpo.
func nada(vel: float) -> void:
	_vel_nado = clampf(vel, -8.0, 14.0)
	_dobra = clampf(0.16 + absf(_vel_nado) * 0.14, 0.14, 1.0)
	_aplicar_uniform("dobra", _dobra)
	_atualizar_marcadores()


## Levanta (> 0) ou baixa (< 0) apenas o ultimo terco do corpo, ate ~14 m.
func cauda(k: float) -> void:
	_cauda_k = clampf(k, -1.0, 1.0)
	_aplicar_uniform("cauda", _cauda_k)
	_atualizar_marcadores()


## Dispara o jato macio de vapor e gotas a partir do espiraculo (2,5 s).
func sopra() -> void:
	_soprando = true
	_sopro_tempo = 0.0
	if _malha_sopro != null:
		_malha_sopro.visible = true
	if _mat_sopro != null:
		_mat_sopro.set_shader_parameter("sopro_t", 0.02)
	_atualizar_marcadores()


## Faz os olhos acompanharem suavemente (e pouco) um ponto no mundo.
func olha(alvo: Vector3) -> void:
	var local_alvo: Vector3 = to_local(alvo) if is_inside_tree() else alvo
	var pos_e: Vector3 = _obter_pos_marcador("olho_e")
	var pos_d: Vector3 = _obter_pos_marcador("olho_d")

	_olhar_e = _calcular_desvio_olho(pos_e, local_alvo, -1.0)
	_olhar_d = _calcular_desvio_olho(pos_d, local_alvo, 1.0)

	if _mat_olhos != null:
		_mat_olhos.set_shader_parameter("olhar_e", _olhar_e)
		_mat_olhos.set_shader_parameter("olhar_d", _olhar_d)


## Inicia um piscar calmo das palpebras.
func pisca() -> void:
	_piscando = true
	_piscar_tempo = 0.0
	_piscar_val = 0.08
	if _mat_olhos != null:
		_mat_olhos.set_shader_parameter("piscar", _piscar_val)


## Liga ou desliga as seis capsulas de colisao na camada 1 (desligada por omissao).
func solida(sim: bool) -> void:
	_solida_ativa = sim
	for forma: CollisionShape3D in _capsulas:
		forma.disabled = not sim


func _construir() -> void:
	if _construido:
		return
	_construido = true

	_preparar_z_aneis()

	var pasta: String = _pasta_script()
	var sh_corpo: Shader = _carregar_shader(pasta.path_join("whale_body.gdshader"))
	var sh_ilha: Shader = _carregar_shader(pasta.path_join("whale_island.gdshader"))
	var sh_olho: Shader = _carregar_shader(pasta.path_join("whale_eye.gdshader"))
	var sh_sopro: Shader = _carregar_shader(pasta.path_join("whale_spout.gdshader"))

	_mat_corpo = ShaderMaterial.new()
	_mat_corpo.shader = sh_corpo

	var mat_cracas: ShaderMaterial = ShaderMaterial.new()
	mat_cracas.shader = sh_ilha
	mat_cracas.set_shader_parameter("e_alga", 0.0)

	var mat_algas: ShaderMaterial = ShaderMaterial.new()
	mat_algas.shader = sh_ilha
	mat_algas.set_shader_parameter("e_alga", 1.0)

	_mat_olhos = ShaderMaterial.new()
	_mat_olhos.shader = sh_olho

	_mat_sopro = ShaderMaterial.new()
	_mat_sopro.shader = sh_sopro
	_mat_sopro.set_shader_parameter("sopro_t", 0.0)

	_materiais_corpo = [_mat_corpo, mat_cracas, mat_algas, _mat_olhos]

	# 1. Malha unica do corpo (corpo + dorsal + cauda + ambas peitorais)
	var m_corpo: MeshInstance3D = MeshInstance3D.new()
	m_corpo.name = "Corpo"
	m_corpo.mesh = _gerar_malha_corpo()
	m_corpo.material_override = _mat_corpo
	m_corpo.extra_cull_margin = 16.0
	add_child(m_corpo)

	# 2. Olhos pequenos e meigos (esquerdo e direito)
	var m_olhos: MeshInstance3D = MeshInstance3D.new()
	m_olhos.name = "Olhos"
	m_olhos.mesh = _gerar_malha_olhos()
	m_olhos.material_override = _mat_olhos
	m_olhos.extra_cull_margin = 4.0
	add_child(m_olhos)

	# 3. Cracas no dorso, cabeca e borda das peitorais
	var m_cracas: MeshInstance3D = MeshInstance3D.new()
	m_cracas.name = "Cracas"
	m_cracas.mesh = _gerar_malha_cracas()
	m_cracas.material_override = mat_cracas
	m_cracas.extra_cull_margin = 16.0
	add_child(m_cracas)

	# 4. Algas ondulantes no dorso como uma ilhota
	var m_algas: MeshInstance3D = MeshInstance3D.new()
	m_algas.name = "Algas"
	m_algas.mesh = _gerar_malha_algas()
	m_algas.material_override = mat_algas
	m_algas.extra_cull_margin = 16.0
	add_child(m_algas)

	# 5. Sopro (vapor macio e gotas) preso ao espiraculo
	_malha_sopro = MeshInstance3D.new()
	_malha_sopro.name = "Sopro"
	_malha_sopro.mesh = _gerar_malha_sopro()
	_malha_sopro.material_override = _mat_sopro
	_malha_sopro.visible = false
	_malha_sopro.extra_cull_margin = 12.0
	add_child(_malha_sopro)

	# 6. Marcadores e colisao
	_criar_marcadores()
	_criar_colisao()
	_sincronizar_tudo()


func _pasta_script() -> String:
	var scr: Script = get_script() as Script
	if scr != null and scr.resource_path != "":
		return scr.resource_path.get_base_dir()
	return "res://world/whale"


func _carregar_shader(caminho: String) -> Shader:
	var rec: Resource = ResourceLoader.load(caminho)
	if rec is Shader:
		return rec as Shader
	push_error("Baleia: falha ao carregar shader em " + caminho)
	return Shader.new()


func _aplicar_uniform(nome: String, valor: Variant) -> void:
	for mat: ShaderMaterial in _materiais_corpo:
		mat.set_shader_parameter(nome, valor)


func _sincronizar_tudo() -> void:
	_aplicar_uniform("fase", _fase)
	_aplicar_uniform("dobra", _dobra)
	_aplicar_uniform("cauda", _cauda_k)
	_aplicar_uniform("nivel_agua", nivel_agua)
	if _mat_olhos != null:
		_mat_olhos.set_shader_parameter("olhar_e", _olhar_e)
		_mat_olhos.set_shader_parameter("olhar_d", _olhar_d)
		_mat_olhos.set_shader_parameter("piscar", _piscar_val)
	_atualizar_marcadores()


func _suave(a: float, b: float, x: float) -> float:
	if absf(b - a) < 1e-6:
		return 0.0 if x < a else 1.0
	var t: float = clampf((x - a) / (b - a), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


func _gauss(x: float, centro: float, largura: float) -> float:
	var d: float = (x - centro) / maxf(largura, 1e-4)
	return exp(-d * d)


func _preparar_z_aneis() -> void:
	_z_aneis.resize(ANEIS_CORPO + 1)
	for i: int in range(ANEIS_CORPO + 1):
		var z_val: float = 0.0
		if i <= 14:
			var t0: float = float(i) / 14.0
			z_val = lerpf(-22.90, -17.0, pow(t0, 1.25))
		elif i <= 28:
			var t1: float = float(i - 14) / 14.0
			z_val = lerpf(-17.0, -11.8, t1)
		elif i <= 40:
			var t2: float = float(i - 28) / 12.0
			z_val = lerpf(-11.8, -5.2, t2)
		elif i <= 58:
			var t3: float = float(i - 40) / 18.0
			z_val = lerpf(-5.2, 3.8, t3)
		elif i <= 72:
			var t4: float = float(i - 58) / 14.0
			z_val = lerpf(3.8, 9.6, t4)
		elif i <= INDICE_CAUDA:
			var t5: float = float(i - 72) / float(INDICE_CAUDA - 72)
			z_val = lerpf(9.6, 16.8, t5)
		else:
			var t6: float = float(i - INDICE_CAUDA) / float(ANEIS_CORPO - INDICE_CAUDA)
			z_val = lerpf(16.8, 22.8, t6)
		_z_aneis[i] = z_val


# ==============================================================================
# MATEMATICA ANATOMICA DO CORPO (46 m, cabeca -Z, cauda +Z, dorso +Y)
# ==============================================================================

func _perfil_tronco(z: float) -> Vector3:
	# Retorna Vector3(rx, y_topo, y_fundo) para z em [-22.90, 16.8]
	var u: float = clampf((z + 23.0) / 39.8, 0.0, 1.0)

	# Meia-largura rx: focinho largo em U (jubarte), ombro robusto (4.75 m), pedunculo fino (0.88 m)
	var frente_rx: float = pow(_suave(0.0, 0.30, u), 0.58)
	var tras_rx: float = 1.0 - _suave(0.42, 1.0, u)
	var rx: float = 0.34 + 4.42 * frente_rx * (0.14 + 0.86 * pow(tras_rx, 0.88))
	# Reforco suave no ombro/cabeca
	rx += 0.32 * _gauss(z, -10.5, 5.5)
	# Converge exatamente para 0.88 m no encontro com a cauda (z = 16.8)
	var w_fim: float = _suave(13.5, 16.8, z)
	rx = lerpf(rx, 0.88, w_fim)

	# Linha do dorso (+Y): sobe no focinho, espiraculo em -14.8, pico de ilhota em -4.0
	var y_topo: float = 0.16
	y_topo += 4.22 * pow(_suave(0.0, 0.42, u), 0.65) * (1.0 - 0.74 * _suave(0.48, 1.0, u))
	# Leve elevacao do espiraculo (-14.8)
	y_topo += 0.24 * _gauss(z, -14.8, 1.8)
	y_topo = lerpf(y_topo, 1.12, w_fim)

	# Linha do ventre (-Y): queixo fundo e bolsa gular cheia de pregas
	var y_fundo: float = -0.20
	y_fundo -= 4.05 * pow(_suave(0.0, 0.33, u), 0.56) * (1.0 - 0.76 * _suave(0.46, 1.0, u))
	y_fundo -= 0.35 * _gauss(z, -10.0, 5.2)
	y_fundo = lerpf(y_fundo, -1.12, w_fim)

	return Vector3(maxf(rx, 0.22), maxf(y_topo, 0.14), minf(y_fundo, -0.14))


func _linha_boca_sy(z: float) -> float:
	# Altura angular aproximada da linha da boca nos flancos da cabeca
	var t: float = clampf((z + 22.8) / 10.6, 0.0, 1.0)
	return -0.02 + 0.16 * sin(t * PI) - 0.30 * pow(t, 2.2)


func _ponto_superficie_tronco(z: float, theta: float) -> Vector3:
	var perf: Vector3 = _perfil_tronco(z)
	var rx: float = perf.x
	var y_topo: float = perf.y
	var y_fundo: float = perf.z

	var yc: float = 0.5 * (y_topo + y_fundo)
	var ry: float = 0.5 * (y_topo - y_fundo)

	var cx: float = cos(theta)
	var sy: float = sin(theta)
	var ax: float = absf(cx)

	# Forma da secao na cabeca: rostrum um pouco mais estreito em cima, mandibula larga embaixo
	var f_cabeca: float = 1.0 - _suave(-14.5, -9.5, z)
	var fator_x: float = 1.0 + f_cabeca * (-0.15 * maxf(sy, 0.0) + 0.07 * maxf(-sy, 0.0))

	# No pedunculo, leve quilha vertical hidrodinamica
	var f_ped: float = _suave(9.0, 16.5, z)
	fator_x *= 1.0 - f_ped * 0.12 * (sy * sy)

	var x: float = rx * fator_x * cx
	var y: float = yc + ry * sy

	# Achatamento gentil no cume do dorso (como o lombo de uma ilhota)
	var f_ilha: float = _suave(-13.0, -7.5, z) * (1.0 - _suave(2.5, 8.0, z))
	if sy > 0.55:
		var t_t: float = (sy - 0.55) / 0.45
		y -= 0.18 * f_ilha * t_t * t_t

	# Tuberculos suaves no topo do focinho (estilo jubarte)
	if z < -15.0 and sy > 0.25:
		var f_foc: float = _suave(-22.6, -21.0, z) * (1.0 - _suave(-16.8, -15.0, z))
		var crista_centro: float = _gauss(cx, 0.0, 0.20) * (0.5 + 0.5 * sin(z * 2.2))
		var crista_lat: float = _gauss(ax, 0.58, 0.18) * (0.5 + 0.5 * cos(z * 2.45 + 0.6))
		y += f_foc * (0.11 * crista_centro + 0.09 * crista_lat) * _suave(0.25, 0.65, sy)

	# Sulco suave da boca nas laterais da cabeca
	if z < -12.0 and ax > 0.45:
		var f_boca: float = _suave(-22.7, -21.5, z) * (1.0 - _suave(-13.4, -12.0, z))
		var sy_b: float = _linha_boca_sy(z)
		var g_boca: float = _gauss(sy, sy_b, 0.095) * _suave(0.45, 0.82, ax)
		x -= signf(cx) * 0.18 * f_boca * g_boca

	# Arcada orbital suave acima do olho (z ~ -13.45)
	if ax > 0.72:
		var g_z_olho: float = _gauss(z, -13.45, 1.15)
		var g_sobr: float = _gauss(sy, 0.04, 0.11)
		var g_cova: float = _gauss(sy, -0.09, 0.085)
		x += signf(cx) * g_z_olho * (0.14 * g_sobr - 0.09 * g_cova) * _suave(0.72, 0.92, ax)

	# Sulcos ventrais longos (pregas gulares em relevo suave na geometria)
	if sy < -0.14 and z > -22.2 and z < 2.2:
		var f_sulco: float = _suave(-22.0, -19.2, z) * (1.0 - _suave(-1.8, 2.0, z)) * _suave(-0.14, -0.45, sy)
		var ang_v: float = atan2(cx, maxf(0.18, -sy))
		var onda_s: float = sin(ang_v * 24.0)
		var desl_s: float = 0.075 * onda_s * f_sulco
		x += cx * desl_s * 0.55
		y += sy * desl_s

	# Barbatana dorsal pequena e continua (jubarte: bossa longa + ponta recurvada)
	var z_out: float = z
	if sy > 0.65 and z > 3.8 and z < 9.6:
		var f_d_ang: float = _gauss(cx, 0.0, 0.17) * _suave(0.65, 0.92, sy)
		var subida: float = _suave(4.0, 7.1, z)
		var descida: float = 1.0 - _suave(7.2, 9.4, z)
		var perfil_z: float = subida * descida
		# Bossa baixa + pequena crista recurvada no pico
		var bossa: float = 0.55 * _gauss(z, 6.4, 1.55) * _gauss(cx, 0.0, 0.30)
		var crista: float = 1.18 * perfil_z * f_d_ang
		y += bossa + crista
		z_out += 0.48 * crista

	return Vector3(x, y, z_out)


func _ponto_superficie_cauda(tc: float, theta: float) -> Vector3:
	var cx: float = cos(theta)
	var sy: float = sin(theta)
	var ax: float = absf(cx)

	# Envergadura da cauda: cresce do pedunculo (0.88 m) ate 9.2 m (18.4 m ponta a ponta!)
	var alarga: float = _suave(0.0, 0.68, tc)
	var ponta_volta: float = _suave(0.72, 1.0, tc)
	var rx: float = lerpf(0.88, 9.25, pow(alarga, 0.78)) - 0.75 * ponta_volta

	# Bordo de fuga com entalhe central (z = 20.55) e lobos ate z = 23.00 (46 m exatos!)
	var z_lobo: float = 20.55 + 2.45 * _suave(0.05, 0.56, ax) - 0.65 * _suave(0.84, 1.0, ax)
	# Recorte ondulado muito sutil na borda traseira
	z_lobo += 0.11 * sin(ax * 13.0) * _suave(0.16, 0.88, ax)

	# Z avanca monotonicamente de 16.8 (tc=0) ate z_lobo (tc=1) com flecha para tras nas asas
	var z_pos: float = lerpf(16.8, z_lobo, tc)
	z_pos += (1.0 - tc) * _suave(0.0, 0.55, tc) * 1.10 * pow(ax, 1.35)

	# Espessura em perfil de aerofolio: 1.12 m no encontro do pedunculo, afinando para a borda
	var esp_centro: float = lerpf(1.12, 0.16, pow(tc, 0.82)) * _gauss(ax, 0.0, 0.24)
	var perfil_asa: float = sin(clampf(tc * 0.88 + 0.08, 0.0, 1.0) * PI)
	var esp_pa: float = (0.045 + 0.36 * perfil_asa) * (1.0 - 0.55 * pow(ax, 1.8))
	var ry: float = maxf(esp_centro + esp_pa * _suave(0.0, 0.25, tc), 0.042)
	if tc < 0.15:
		ry = lerpf(1.12, ry, _suave(0.0, 0.15, tc))

	# Leve curvatura elegante para baixo nas extremidades da cauda
	var y_arco: float = -0.32 * pow(ax, 2.0) * tc
	var x_pos: float = rx * cx
	var y_pos: float = y_arco + ry * sy

	return Vector3(x_pos, y_pos, z_pos)


func _ponto_anel_corpo(i: int, j: int) -> Vector3:
	var theta: float = TAU * float(j) / float(PONTOS_ANEL)
	if i <= INDICE_CAUDA:
		return _ponto_superficie_tronco(_z_aneis[i], theta)
	var tc: float = float(i - INDICE_CAUDA) / float(ANEIS_CORPO - INDICE_CAUDA)
	return _ponto_superficie_cauda(tc, theta)


func _mascara_corpo(p: Vector3, theta: float, eh_cauda: bool) -> Color:
	var sy: float = sin(theta)
	var ax: float = absf(cos(theta))

	# R: 1.0 = dorso azul-petroleo, 0.0 = ventre creme
	var lim_ventre: float = -0.10 + 0.18 * _suave(-22.0, -8.0, p.z) - 0.24 * _suave(-2.0, 10.0, p.z)
	var r_dorso: float = _suave(lim_ventre - 0.24, lim_ventre + 0.26, sy)
	if eh_cauda:
		# Face inferior da cauda tem lindo padrao claro/creme de jubarte; face superior escura
		r_dorso = _suave(-0.18, 0.12, sy)
		if sy < 0.0:
			r_dorso = lerpf(0.28, 0.68, _suave(0.25, 0.85, ax))

	# G: sulcos ventrais
	var g_sulco: float = 0.0
	if not eh_cauda:
		g_sulco = _suave(-22.0, -19.0, p.z) * (1.0 - _suave(-1.5, 2.5, p.z)) * _suave(-0.08, -0.45, sy)

	# B: intensidade das manchas claras pintadas
	var b_mancha: float = _suave(-0.15, 0.35, sy) * 0.85
	if eh_cauda:
		b_mancha = 0.95 if sy < 0.0 else 0.70

	# A: oclusao pintada (sulco da boca, espiraculo, base da dorsal)
	var a_ocl: float = 1.0
	if p.z < -12.0 and ax > 0.45:
		var f_b: float = _suave(-22.7, -21.2, p.z) * (1.0 - _suave(-13.4, -12.0, p.z))
		var g_b: float = _gauss(sy, _linha_boca_sy(p.z), 0.085) * _suave(0.45, 0.85, ax)
		a_ocl = minf(a_ocl, 1.0 - 0.58 * f_b * g_b)
	# Espiraculo escuro no topo da cabeca
	if sy > 0.85:
		var g_esp: float = _gauss(p.z, -14.8, 0.55) * _gauss(p.x, 0.0, 0.48)
		a_ocl = minf(a_ocl, 1.0 - 0.52 * g_esp)

	return Color(
		clampf(r_dorso, 0.0, 1.0),
		clampf(g_sulco, 0.0, 1.0),
		clampf(b_mancha, 0.0, 1.0),
		clampf(a_ocl, 0.0, 1.0)
	)


# ==============================================================================
# GERACAO DA MALHA UNICA DO CORPO + DORSAL + CAUDA + PEITORAIS CONTINUAS
# ==============================================================================

func _na_janela_peitoral(i: int, j: int) -> bool:
	if i < JANELA_I0 or i >= JANELA_I1:
		return false
	if j >= JANELA_DIR_J0 and j < JANELA_DIR_J1:
		return true
	if j >= JANELA_ESQ_J0 and j < JANELA_ESQ_J1:
		return true
	return false


func _gerar_malha_corpo() -> ArrayMesh:
	var verts: PackedVector3Array = PackedVector3Array()
	var uvs: PackedVector2Array = PackedVector2Array()
	var cores: PackedColorArray = PackedColorArray()
	var indices: PackedInt32Array = PackedInt32Array()

	# Grade principal: (ANEIS_CORPO + 1) x PONTOS_ANEL vertices sem costura
	for i: int in range(ANEIS_CORPO + 1):
		var u_long: float = float(i) / float(ANEIS_CORPO)
		var eh_cauda: bool = i > INDICE_CAUDA
		for j: int in range(PONTOS_ANEL):
			var theta: float = TAU * float(j) / float(PONTOS_ANEL)
			var p: Vector3 = _ponto_anel_corpo(i, j)
			verts.append(p)
			uvs.append(Vector2(u_long, float(j) / float(PONTOS_ANEL)))
			cores.append(_mascara_corpo(p, theta, eh_cauda))

	# Quads da superficie principal (pulando apenas as duas janelas onde nascem as peitorais)
	for i: int in range(ANEIS_CORPO):
		var linha0: int = i * PONTOS_ANEL
		var linha1: int = (i + 1) * PONTOS_ANEL
		for j: int in range(PONTOS_ANEL):
			if _na_janela_peitoral(i, j):
				continue
			var j_prox: int = (j + 1) % PONTOS_ANEL
			var p00: int = linha0 + j
			var p10: int = linha1 + j
			var p11: int = linha1 + j_prox
			var p01: int = linha0 + j_prox
			indices.append(p00)
			indices.append(p10)
			indices.append(p11)
			indices.append(p00)
			indices.append(p11)
			indices.append(p01)

	# Tampa frontal do focinho (em z = -23.00)
	var idx_ponta_focinho: int = verts.size()
	verts.append(Vector3(0.0, -0.02, -23.00))
	uvs.append(Vector2(0.0, 0.5))
	cores.append(Color(0.55, 0.0, 0.45, 0.85))
	for j: int in range(PONTOS_ANEL):
		var j_prox: int = (j + 1) % PONTOS_ANEL
		indices.append(idx_ponta_focinho)
		indices.append(j)
		indices.append(j_prox)

	# Fecho do bordo de fuga da cauda (i = ANEIS_CORPO) sem triangulos de area zero
	var base_fim: int = ANEIS_CORPO * PONTOS_ANEL
	var metade: int = PONTOS_ANEL >> 1
	for j: int in range(metade):
		var v_sup0: int = base_fim + j
		var v_sup1: int = base_fim + j + 1
		var v_inf0: int = base_fim + ((PONTOS_ANEL - j) % PONTOS_ANEL)
		var v_inf1: int = base_fim + ((PONTOS_ANEL - (j + 1)) % PONTOS_ANEL)
		if j == 0:
			indices.append(v_sup0)
			indices.append(v_inf1)
			indices.append(v_sup1)
		elif j == metade - 1:
			indices.append(v_sup0)
			indices.append(v_inf0)
			indices.append(v_sup1)
		else:
			indices.append(v_sup0)
			indices.append(v_inf0)
			indices.append(v_inf1)
			indices.append(v_sup0)
			indices.append(v_inf1)
			indices.append(v_sup1)

	# Extrusao continua das duas peitorais diretamente dos loops das janelas
	_adicionar_peitoral(verts, uvs, cores, indices, JANELA_DIR_J0, JANELA_DIR_J1, 1.0)
	_adicionar_peitoral(verts, uvs, cores, indices, JANELA_ESQ_J0, JANELA_ESQ_J1, -1.0)

	return _montar_array_mesh(verts, uvs, cores, indices)


func _adicionar_peitoral(
	verts: PackedVector3Array,
	uvs: PackedVector2Array,
	cores: PackedColorArray,
	indices: PackedInt32Array,
	j0: int,
	j1: int,
	lado: float
) -> void:
	# Monta o loop ordenado de contorno da janela [JANELA_I0..JANELA_I1] x [j0..j1]
	var loop_raiz: PackedInt32Array = PackedInt32Array()
	for i: int in range(JANELA_I0, JANELA_I1):
		loop_raiz.append(i * PONTOS_ANEL + j0)
	for j: int in range(j0, j1):
		loop_raiz.append(JANELA_I1 * PONTOS_ANEL + j)
	for i: int in range(JANELA_I1, JANELA_I0, -1):
		loop_raiz.append(i * PONTOS_ANEL + j1)
	for j: int in range(j1, j0, -1):
		loop_raiz.append(JANELA_I0 * PONTOS_ANEL + j)

	var perim: int = loop_raiz.size()
	var pos_raiz: PackedVector3Array = PackedVector3Array()
	pos_raiz.resize(perim)
	var centro_raiz: Vector3 = Vector3.ZERO
	var z_min: float = 1e9
	var z_max: float = -1e9
	var y_min: float = 1e9
	var y_max: float = -1e9

	for k: int in range(perim):
		var p: Vector3 = verts[loop_raiz[k]]
		pos_raiz[k] = p
		centro_raiz += p
		z_min = minf(z_min, p.z)
		z_max = maxf(z_max, p.z)
		y_min = minf(y_min, p.y)
		y_max = maxf(y_max, p.y)
	centro_raiz /= float(perim)

	var corda_raiz: float = maxf(z_max - z_min, 0.5)
	var esp_raiz: float = maxf(0.5 * (y_max - y_min), 0.25)

	# Coordenadas normalizadas ao redor do perfil da peitoral: u_c em [0..1] (frente->tras), v_e em [-1..1] (baixo->cima)
	var u_corda: PackedFloat32Array = PackedFloat32Array()
	var v_esp: PackedFloat32Array = PackedFloat32Array()
	u_corda.resize(perim)
	v_esp.resize(perim)
	for k: int in range(perim):
		var p: Vector3 = pos_raiz[k]
		u_corda[k] = clampf((p.z - z_min) / corda_raiz, 0.0, 1.0)
		v_esp[k] = clampf((p.y - centro_raiz.y) / esp_raiz, -1.0, 1.0)

	var anel_anterior: PackedInt32Array = loop_raiz
	var envergadura: float = 13.8

	for s: int in range(1, PASSOS_PEITORAL + 1):
		var t: float = float(s) / float(PASSOS_PEITORAL)
		var anel_atual: PackedInt32Array = PackedInt32Array()
		anel_atual.resize(perim)

		# Eixo central da peitoral (asa longa e elegante de jubarte)
		var x_c: float = centro_raiz.x + lado * envergadura * t
		var z_c: float = centro_raiz.z + 9.8 * pow(t, 1.24)
		var y_c: float = centro_raiz.y - 2.15 * sin(t * 2.10) + 0.45 * pow(t, 2.3)

		# Corda: larga na raiz, afina levemente no ombro, cheia no meio e afinando para a ponta
		var fator_corda: float = lerpf(1.0, 0.68, _suave(0.0, 0.22, t))
		fator_corda *= lerpf(1.0, 0.14, pow(_suave(0.32, 1.0, t), 1.35))
		var corda_atual: float = maxf(corda_raiz * fator_corda, 0.42)

		# Espessura em aerofolio afinando ate a ponta
		var esp_atual: float = maxf(lerpf(esp_raiz, 0.065, pow(t, 0.65)), 0.055)

		# Transicao suave nos primeiros 18% para emendar sem vinco na raiz
		var w_forma: float = _suave(0.0, 0.18, t)

		for k: int in range(perim):
			var uc: float = u_corda[k]
			var ve: float = v_esp[k]

			# Perfil de aerofolio: mais espesso em uc ~ 0.30, mais fino no bordo de fuga (uc = 1.0)
			var perfil_esp: float = 0.28 + 0.72 * sin(pow(clampf(uc, 0.02, 0.98), 0.72) * PI)
			var local_z: float = (uc - 0.46) * corda_atual
			var local_y: float = ve * esp_atual * perfil_esp

			# Borda anterior ondulada (7 tuberculos marcantes de jubarte!)
			var w_borda_frente: float = pow(clampf(1.0 - uc / 0.36, 0.0, 1.0), 1.45)
			var env_tub: float = sin(clampf((t - 0.06) / 0.90, 0.0, 1.0) * PI)
			var onda_tub: float = 0.5 + 0.5 * sin(t * 7.5 * TAU - 0.9)
			local_z -= 0.64 * onda_tub * w_borda_frente * env_tub
			local_y *= 1.0 + 0.22 * onda_tub * w_borda_frente * env_tub

			# Borda traseira levemente recortada
			var w_borda_tras: float = pow(clampf((uc - 0.72) / 0.28, 0.0, 1.0), 1.5)
			local_z += 0.14 * sin(t * 11.0 * TAU) * w_borda_tras * env_tub

			# Leve inclinacao de aerofolio acompanhando a varredura
			var p_asa: Vector3 = Vector3(x_c, y_c + local_y, z_c + local_z)
			var p_raiz_proj: Vector3 = pos_raiz[k] + Vector3(lado * envergadura * t, -2.15 * sin(t * 2.10), 9.8 * pow(t, 1.24))
			var p_final: Vector3 = p_raiz_proj.lerp(p_asa, w_forma)

			var idx_v: int = verts.size()
			verts.append(p_final)
			uvs.append(Vector2(0.32 + 0.12 * t, uc))

			# Pintura da peitoral: dorso escuro com manchas claras na borda, ventre creme claro!
			var r_dorso: float = _suave(-0.22, 0.30, ve)
			# Borda frontal e ponta ficam mais claras/marmoreadas como em jubartes
			r_dorso *= 1.0 - 0.48 * w_borda_frente * _suave(0.15, 0.85, t)
			var b_mancha: float = clampf(0.55 + 0.45 * w_borda_frente + 0.35 * t, 0.0, 1.0)
			var a_ocl: float = lerpf(0.76, 1.0, _suave(0.0, 0.14, t))
			cores.append(Color(clampf(r_dorso, 0.0, 1.0), 0.0, b_mancha, a_ocl))
			anel_atual[k] = idx_v

		# Conecta anel anterior ao anel atual mantendo o winding exterior
		for k: int in range(perim):
			var k_prox: int = (k + 1) % perim
			var a: int = anel_anterior[k]
			var b: int = anel_anterior[k_prox]
			var c: int = anel_atual[k_prox]
			var d: int = anel_atual[k]
			indices.append(a)
			indices.append(b)
			indices.append(c)
			indices.append(a)
			indices.append(c)
			indices.append(d)

		anel_anterior = anel_atual

	# Fecha a ponta arredondada da peitoral
	var centro_ponta: Vector3 = Vector3.ZERO
	for k: int in range(perim):
		centro_ponta += verts[anel_anterior[k]]
	centro_ponta /= float(perim)
	centro_ponta += Vector3(lado * 0.36, 0.02, 0.22)

	var idx_tip: int = verts.size()
	verts.append(centro_ponta)
	uvs.append(Vector2(0.45, 0.5))
	cores.append(Color(0.38, 0.0, 0.95, 1.0))

	for k: int in range(perim):
		var k_prox: int = (k + 1) % perim
		indices.append(anel_anterior[k])
		indices.append(anel_anterior[k_prox])
		indices.append(idx_tip)


# ==============================================================================
# GERACAO DOS OLHOS (pequenos, meigos, com anel de palpebra)
# ==============================================================================

func _pos_olho(lado: float) -> Vector3:
	# Encontra a superficie exata da cabeca na regiao do olho (z = -13.45)
	var theta: float = -0.10 if lado > 0.0 else (PI + 0.10)
	var p_sup: Vector3 = _ponto_superficie_tronco(-13.45, theta)
	return Vector3(p_sup.x + lado * 0.02, p_sup.y - 0.02, p_sup.z)


func _gerar_malha_olhos() -> ArrayMesh:
	var verts: PackedVector3Array = PackedVector3Array()
	var uvs: PackedVector2Array = PackedVector2Array()
	var cores: PackedColorArray = PackedColorArray()
	var indices: PackedInt32Array = PackedInt32Array()

	var lados_olhos: PackedFloat32Array = PackedFloat32Array([-1.0, 1.0])
	for lado: float in lados_olhos:
		var centro: Vector3 = _pos_olho(lado)
		var flag_lado: float = 1.0 if lado > 0.0 else 0.0
		# Eixo de saida do olho (ligeiramente inclinado para frente -Z e para fora +-X)
		var eixo_fora: Vector3 = Vector3(lado * 0.96, -0.05, -0.27).normalized()
		var eixo_cima: Vector3 = Vector3(0.0, 1.0, 0.0)
		var eixo_frente: Vector3 = eixo_cima.cross(eixo_fora).normalized()
		if eixo_frente.z > 0.0:
			eixo_frente = -eixo_frente
		eixo_cima = eixo_fora.cross(eixo_frente).normalized()
		if eixo_cima.y < 0.0:
			eixo_cima = -eixo_cima

		# Globo ocular suave (sem polos degenerados)
		_adicionar_globo_olho(verts, uvs, cores, indices, centro, eixo_fora, eixo_frente, eixo_cima, 0.27, flag_lado)
		# Anel de palpebra externa integrado a pele
		_adicionar_anel_palpebra(verts, uvs, cores, indices, centro - eixo_fora * 0.05, eixo_fora, eixo_frente, eixo_cima, 0.275, 0.085, flag_lado)

	return _montar_array_mesh(verts, uvs, cores, indices)


func _adicionar_globo_olho(
	verts: PackedVector3Array,
	uvs: PackedVector2Array,
	cores: PackedColorArray,
	indices: PackedInt32Array,
	centro: Vector3,
	eixo_fora: Vector3,
	eixo_frente: Vector3,
	eixo_cima: Vector3,
	raio: float,
	flag_lado: float
) -> void:
	# Calota esferica com polo central apontando para fora (eixo_fora)
	var aneis: int = 8
	var segs: int = 18
	var idx_centro: int = verts.size()
	verts.append(centro + eixo_fora * (raio * 0.86))
	uvs.append(Vector2(0.0, 0.0))
	cores.append(Color(flag_lado, 0.0, 1.0, 1.0))

	var base_anel: int = verts.size()
	for r: int in range(1, aneis + 1):
		var phi: float = (float(r) / float(aneis)) * (PI * 0.58)
		var s_phi: float = sin(phi)
		var c_phi: float = cos(phi)
		for s: int in range(segs):
			var ang: float = TAU * float(s) / float(segs)
			var u_loc: float = cos(ang) * s_phi
			var v_loc: float = sin(ang) * s_phi
			var p: Vector3 = centro + (eixo_frente * u_loc + eixo_cima * v_loc + eixo_fora * (c_phi * 0.86)) * raio
			verts.append(p)
			uvs.append(Vector2(u_loc, v_loc))
			cores.append(Color(flag_lado, 0.0, maxf(c_phi, 0.0), 1.0))

	# Determina se a base (eixo_frente, eixo_cima, eixo_fora) e destra ou canhota para manter winding CW exterior
	var sinal_base: float = eixo_frente.cross(eixo_cima).dot(eixo_fora)
	var inverter: bool = sinal_base < 0.0

	# Leque central
	for s: int in range(segs):
		var s_prox: int = (s + 1) % segs
		var a: int = idx_centro
		var b: int = base_anel + s
		var c: int = base_anel + s_prox
		if inverter:
			indices.append(a)
			indices.append(b)
			indices.append(c)
		else:
			indices.append(a)
			indices.append(c)
			indices.append(b)

	# Aneis seguintes
	for r: int in range(aneis - 1):
		var l0: int = base_anel + r * segs
		var l1: int = base_anel + (r + 1) * segs
		for s: int in range(segs):
			var s_prox: int = (s + 1) % segs
			var a: int = l0 + s
			var b: int = l0 + s_prox
			var c: int = l1 + s_prox
			var d: int = l1 + s
			if inverter:
				indices.append(a)
				indices.append(d)
				indices.append(c)
				indices.append(a)
				indices.append(c)
				indices.append(b)
			else:
				indices.append(a)
				indices.append(b)
				indices.append(c)
				indices.append(a)
				indices.append(c)
				indices.append(d)


func _adicionar_anel_palpebra(
	verts: PackedVector3Array,
	uvs: PackedVector2Array,
	cores: PackedColorArray,
	indices: PackedInt32Array,
	centro: Vector3,
	eixo_fora: Vector3,
	eixo_frente: Vector3,
	eixo_cima: Vector3,
	raio_maior: float,
	raio_tubo: float,
	flag_lado: float
) -> void:
	var segs_u: int = 18
	var segs_v: int = 8
	var base_idx: int = verts.size()
	var sinal_base: float = eixo_frente.cross(eixo_cima).dot(eixo_fora)
	var inverter: bool = sinal_base < 0.0

	for i: int in range(segs_u):
		var ang_u: float = TAU * float(i) / float(segs_u)
		var cu: float = cos(ang_u)
		var su: float = sin(ang_u)
		# Formato ligeiramente amendoado (mais largo na horizontal)
		var dir_rad: Vector3 = (eixo_frente * (cu * 1.15) + eixo_cima * (su * 0.92))
		var centro_tubo: Vector3 = centro + dir_rad * raio_maior
		var rad_norm: Vector3 = dir_rad.normalized()

		for j: int in range(segs_v):
			var ang_v: float = TAU * float(j) / float(segs_v)
			var cv: float = cos(ang_v)
			var sv: float = sin(ang_v)
			var p: Vector3 = centro_tubo + (rad_norm * cv + eixo_fora * (sv * 0.72)) * raio_tubo
			verts.append(p)
			uvs.append(Vector2(cu, su))
			cores.append(Color(flag_lado, 1.0, 0.5 + 0.5 * sv, 1.0))

	for i: int in range(segs_u):
		var i_prox: int = (i + 1) % segs_u
		for j: int in range(segs_v):
			var j_prox: int = (j + 1) % segs_v
			var a: int = base_idx + i * segs_v + j
			var b: int = base_idx + i_prox * segs_v + j
			var c: int = base_idx + i_prox * segs_v + j_prox
			var d: int = base_idx + i * segs_v + j_prox
			if inverter:
				indices.append(a)
				indices.append(b)
				indices.append(c)
				indices.append(a)
				indices.append(c)
				indices.append(d)
			else:
				indices.append(a)
				indices.append(d)
				indices.append(c)
				indices.append(a)
				indices.append(c)
				indices.append(b)


# ==============================================================================
# CRACAS E ALGAS NO DORSO (como uma ilhota viva)
# ==============================================================================

func _normal_superficie_tronco(z: float, theta: float) -> Vector3:
	var dz: float = 0.08
	var dt: float = 0.025
	var p0: Vector3 = _ponto_superficie_tronco(z, theta)
	var pz: Vector3 = _ponto_superficie_tronco(minf(z + dz, 16.75), theta)
	var pt: Vector3 = _ponto_superficie_tronco(z, theta + dt)
	var n: Vector3 = (pt - p0).cross(pz - p0)
	if n.length_squared() < 1e-8:
		return Vector3.UP
	return n.normalized()


func _centros_ilhas() -> Array[Vector2]:
	# Cada Vector2 guarda (z, deslocamento_theta_relativo_ao_dorso_PI/2)
	return [
		Vector2(-19.8, 0.04),
		Vector2(-18.2, -0.18),
		Vector2(-17.4, 0.22),
		Vector2(-15.9, -0.05),
		Vector2(-12.6, 0.14),
		Vector2(-10.4, -0.22),
		Vector2(-8.8, 0.06),
		Vector2(-6.9, 0.30),
		Vector2(-5.4, -0.14),
		Vector2(-3.8, 0.02),
		Vector2(-2.1, -0.28),
		Vector2(-0.4, 0.18),
		Vector2(1.4, -0.08),
		Vector2(3.1, 0.24),
		Vector2(4.6, -0.15),
		Vector2(6.2, 0.18),
		Vector2(8.0, -0.12),
	]


func _gerar_malha_cracas() -> ArrayMesh:
	var verts: PackedVector3Array = PackedVector3Array()
	var uvs: PackedVector2Array = PackedVector2Array()
	var cores: PackedColorArray = PackedColorArray()
	var indices: PackedInt32Array = PackedInt32Array()

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 4601

	var centros: Array[Vector2] = _centros_ilhas()
	for centro: Vector2 in centros:
		var qtd: int = rng.randi_range(8, 15)
		for _k: int in range(qtd):
			var z_c: float = clampf(centro.x + rng.randf_range(-1.35, 1.35), -21.8, 10.5)
			var th: float = PI * 0.5 + centro.y + rng.randf_range(-0.26, 0.26)
			var pos: Vector3 = _ponto_superficie_tronco(z_c, th)
			var norm: Vector3 = _normal_superficie_tronco(z_c, th)
			var raio: float = rng.randf_range(0.11, 0.36)
			var alt: float = raio * rng.randf_range(0.55, 0.92)
			var tom: float = rng.randf_range(0.0, 1.0)
			var cor: Color = Color(0.76, 0.75, 0.68).lerp(Color(0.56, 0.60, 0.54), tom)
			_adicionar_uma_craca(verts, uvs, cores, indices, pos - norm * 0.06, norm, raio, alt, cor, rng.randf_range(0.0, TAU))

	# Cracas tambem ao longo dos tuberculos frontais das peitorais
	var lados_peit: PackedFloat32Array = PackedFloat32Array([-1.0, 1.0])
	for lado: float in lados_peit:
		for k: int in range(7):
			var t: float = lerpf(0.16, 0.84, float(k) / 6.0)
			var px: float = lado * (4.35 + 13.8 * t)
			var py: float = -1.25 - 2.15 * sin(t * 2.10) + 0.45 * pow(t, 2.3) + 0.14 * (1.0 - t)
			var pz: float = -8.5 + 9.8 * pow(t, 1.24) - lerpf(2.8, 0.7, t) - 0.18
			var norm: Vector3 = Vector3(lado * 0.15, 0.85, -0.50).normalized()
			var raio: float = lerpf(0.24, 0.13, t)
			var cor: Color = Color(0.78, 0.77, 0.70)
			_adicionar_uma_craca(verts, uvs, cores, indices, Vector3(px, py, pz), norm, raio, raio * 0.62, cor, float(k) * 1.1)

	return _montar_array_mesh(verts, uvs, cores, indices)


func _adicionar_uma_craca(
	verts: PackedVector3Array,
	uvs: PackedVector2Array,
	cores: PackedColorArray,
	indices: PackedInt32Array,
	base_pos: Vector3,
	eixo_y: Vector3,
	raio: float,
	altura: float,
	cor: Color,
	rot_ang: float
) -> void:
	var lados: int = 7
	var ref: Vector3 = Vector3(0.0, 0.0, 1.0) if absf(eixo_y.z) < 0.85 else Vector3(1.0, 0.0, 0.0)
	var eixo_x: Vector3 = ref.cross(eixo_y).normalized()
	var eixo_z: Vector3 = eixo_y.cross(eixo_x).normalized()

	var idx_base: int = verts.size()
	var idx_topo: int = idx_base + lados
	var idx_cratera: int = idx_topo + lados

	# 3 aneis: base larga, coroa superior, fundo da cratera
	for i: int in range(lados):
		var a: float = rot_ang + TAU * float(i) / float(lados)
		var onda_r: float = 1.0 + 0.10 * sin(float(i) * 3.0)
		var dir: Vector3 = eixo_x * cos(a) + eixo_z * sin(a)
		verts.append(base_pos + dir * (raio * onda_r))
		uvs.append(Vector2(float(i) / float(lados), 0.0))
		cores.append(cor * Color(0.76, 0.80, 0.76))

	for i: int in range(lados):
		var a: float = rot_ang + TAU * float(i) / float(lados)
		var onda_r: float = 1.0 + 0.08 * cos(float(i) * 2.0)
		var dir: Vector3 = eixo_x * cos(a) + eixo_z * sin(a)
		verts.append(base_pos + eixo_y * altura + dir * (raio * 0.56 * onda_r))
		uvs.append(Vector2(float(i) / float(lados), 1.0))
		cores.append(cor)

	for i: int in range(lados):
		var a: float = rot_ang + TAU * float(i) / float(lados)
		var dir: Vector3 = eixo_x * cos(a) + eixo_z * sin(a)
		verts.append(base_pos + eixo_y * (altura * 0.62) + dir * (raio * 0.30))
		uvs.append(Vector2(float(i) / float(lados), 0.35))
		cores.append(cor * Color(0.45, 0.48, 0.46))

	var idx_fundo: int = verts.size()
	verts.append(base_pos + eixo_y * (altura * 0.55))
	uvs.append(Vector2(0.5, 0.2))
	cores.append(cor * Color(0.32, 0.36, 0.36))

	for i: int in range(lados):
		var i_prox: int = (i + 1) % lados
		# Parede externa (winding CW visto de fora)
		indices.append(idx_base + i)
		indices.append(idx_topo + i)
		indices.append(idx_topo + i_prox)
		indices.append(idx_base + i)
		indices.append(idx_topo + i_prox)
		indices.append(idx_base + i_prox)
		# Borda entrando na cratera
		indices.append(idx_topo + i)
		indices.append(idx_cratera + i)
		indices.append(idx_cratera + i_prox)
		indices.append(idx_topo + i)
		indices.append(idx_cratera + i_prox)
		indices.append(idx_topo + i_prox)
		# Fundo da cratera
		indices.append(idx_cratera + i)
		indices.append(idx_fundo)
		indices.append(idx_cratera + i_prox)


func _gerar_malha_algas() -> ArrayMesh:
	var verts: PackedVector3Array = PackedVector3Array()
	var uvs: PackedVector2Array = PackedVector2Array()
	var cores: PackedColorArray = PackedColorArray()
	var indices: PackedInt32Array = PackedInt32Array()

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7713

	var centros: Array[Vector2] = _centros_ilhas()
	for c_idx: int in range(centros.size()):
		var centro: Vector2 = centros[c_idx]
		# Mais algas no dorso central (entre -14 e +7), menos na ponta do focinho
		if centro.x < -16.5:
			continue
		var fitas: int = rng.randi_range(8, 13)
		for _f: int in range(fitas):
			var z_a: float = clampf(centro.x + rng.randf_range(-1.15, 1.15), -15.8, 9.2)
			var th: float = PI * 0.5 + centro.y + rng.randf_range(-0.22, 0.22)
			var raiz: Vector3 = _ponto_superficie_tronco(z_a, th)
			var norm: Vector3 = _normal_superficie_tronco(z_a, th)
			var comp: float = rng.randf_range(1.1, 3.2)
			var larg: float = rng.randf_range(0.18, 0.38)
			var desvio_lat: float = rng.randf_range(-0.45, 0.45)
			var cor_a: Color = Color(0.12, 0.30, 0.19).lerp(Color(0.28, 0.39, 0.16), rng.randf())
			_adicionar_fita_alga(verts, uvs, cores, indices, raiz - norm * 0.04, norm, comp, larg, desvio_lat, cor_a, rng.randf_range(0.0, TAU))

	return _montar_array_mesh(verts, uvs, cores, indices)


func _adicionar_fita_alga(
	verts: PackedVector3Array,
	uvs: PackedVector2Array,
	cores: PackedColorArray,
	indices: PackedInt32Array,
	raiz: Vector3,
	norm: Vector3,
	comprimento: float,
	largura: float,
	desvio_lat: float,
	cor: Color,
	fase_curva: float
) -> void:
	var segs: int = 6
	var base_idx: int = verts.size()
	var dir_tras: Vector3 = Vector3(desvio_lat, 0.0, 1.0).normalized()
	var dir_lado: Vector3 = norm.cross(dir_tras).normalized()
	if dir_lado.length_squared() < 1e-6:
		dir_lado = Vector3(1.0, 0.0, 0.0)

	for s: int in range(segs + 1):
		var t: float = float(s) / float(segs)
		# Fita nasce um pouco erguida e cai acompanhando o fluxo para tras (+Z)
		var sobe: float = 0.36 * sin(t * PI * 0.78) * (1.0 - 0.45 * t)
		var avanca: float = comprimento * t
		var serpent: float = sin(t * 4.2 + fase_curva) * 0.22 * t
		var p_centro: Vector3 = raiz + norm * sobe + dir_tras * avanca + dir_lado * serpent

		# Largura de folha de kelp: media na raiz, larga no meio, estreita (mas nao zero) na ponta
		var w_folha: float = largura * (0.48 + 0.65 * sin(t * PI * 0.88)) * lerpf(1.0, 0.22, t * t)
		var p_esq: Vector3 = p_centro - dir_lado * (w_folha * 0.5)
		var p_dir: Vector3 = p_centro + dir_lado * (w_folha * 0.5)

		verts.append(p_esq)
		uvs.append(Vector2(0.0, t))
		cores.append(cor)

		verts.append(p_dir)
		uvs.append(Vector2(1.0, t))
		cores.append(cor)

	for s: int in range(segs):
		var r0: int = base_idx + s * 2
		var r1: int = base_idx + (s + 1) * 2
		indices.append(r0)
		indices.append(r1)
		indices.append(r1 + 1)
		indices.append(r0)
		indices.append(r1 + 1)
		indices.append(r0 + 1)


# ==============================================================================
# SOPRO (duplo jato em V de vapor macio + gotas, 2,5 s)
# ==============================================================================

func _gerar_malha_sopro() -> ArrayMesh:
	var verts: PackedVector3Array = PackedVector3Array()
	var uvs: PackedVector2Array = PackedVector2Array()
	var uv2s: PackedVector2Array = PackedVector2Array()
	var cores: PackedColorArray = PackedColorArray()
	var indices: PackedInt32Array = PackedInt32Array()

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 2525

	# 46 nuvens macias de vapor em duplo jato em V (narinas esquerda e direita)
	for k: int in range(46):
		var lado_bin: float = -1.0 if (k % 2 == 0) else 1.0
		var atraso: float = rng.randf_range(0.0, 0.38)
		var vel_n: float = rng.randf_range(0.15, 0.95)
		var lado_col: float = clampf(0.5 + lado_bin * rng.randf_range(0.18, 0.48), 0.0, 1.0)
		var alt_alvo: float = rng.randf_range(5.2, 8.8)
		var abertura: float = rng.randf_range(1.6, 3.8)
		var off_base: Vector2 = Vector2(lado_bin * rng.randf_range(0.12, 0.34), rng.randf_range(-0.25, 0.25))
		var raio: float = rng.randf_range(0.28, 0.46)
		var dados_cor: Color = Color(atraso, vel_n, lado_col, 0.0)
		_adicionar_octaedro_subdiv(verts, uvs, uv2s, cores, indices, raio, Vector2(alt_alvo, abertura), off_base, dados_cor, true)

	# 84 gotas finas em arco parabolico
	for k: int in range(84):
		var lado_bin: float = -1.0 if (k % 2 == 0) else 1.0
		var atraso: float = rng.randf_range(0.0, 0.32)
		var vel_n: float = rng.randf_range(0.20, 1.0)
		var lado_col: float = clampf(0.5 + lado_bin * rng.randf_range(0.10, 0.50), 0.0, 1.0)
		var alt_alvo: float = rng.randf_range(4.2, 8.2)
		var abertura: float = rng.randf_range(1.4, 4.6)
		var off_base: Vector2 = Vector2(lado_bin * rng.randf_range(0.08, 0.30), rng.randf_range(-0.22, 0.22))
		var raio: float = rng.randf_range(0.055, 0.095)
		var dados_cor: Color = Color(atraso, vel_n, lado_col, 1.0)
		_adicionar_octaedro_subdiv(verts, uvs, uv2s, cores, indices, raio, Vector2(alt_alvo, abertura), off_base, dados_cor, false)

	return _montar_array_mesh_com_uv2(verts, uvs, uv2s, cores, indices)


func _adicionar_octaedro_subdiv(
	verts: PackedVector3Array,
	uvs: PackedVector2Array,
	uv2s: PackedVector2Array,
	cores: PackedColorArray,
	indices: PackedInt32Array,
	raio: float,
	uv_info: Vector2,
	uv2_info: Vector2,
	cor_info: Color,
	subdividir: bool
) -> void:
	# Octaedro unitario (8 faces, sem polos degenerados); se subdividir, 32 faces macias
	var p_top: Vector3 = Vector3(0.0, 1.0, 0.0)
	var p_bot: Vector3 = Vector3(0.0, -1.0, 0.0)
	var p_px: Vector3 = Vector3(1.0, 0.0, 0.0)
	var p_nx: Vector3 = Vector3(-1.0, 0.0, 0.0)
	var p_pz: Vector3 = Vector3(0.0, 0.0, 1.0)
	var p_nz: Vector3 = Vector3(0.0, 0.0, -1.0)

	# 8 triangulos com winding CW visto de fora ((p2-p0)x(p1-p0) aponta para fora)
	var faces: Array[PackedVector3Array] = [
		PackedVector3Array([p_top, p_px, p_pz]),
		PackedVector3Array([p_top, p_nz, p_px]),
		PackedVector3Array([p_top, p_nx, p_nz]),
		PackedVector3Array([p_top, p_pz, p_nx]),
		PackedVector3Array([p_bot, p_pz, p_px]),
		PackedVector3Array([p_bot, p_px, p_nz]),
		PackedVector3Array([p_bot, p_nz, p_nx]),
		PackedVector3Array([p_bot, p_nx, p_pz]),
	]

	for tri: PackedVector3Array in faces:
		var a: Vector3 = tri[0]
		var b: Vector3 = tri[1]
		var c: Vector3 = tri[2]
		if subdividir:
			var ab: Vector3 = (a + b).normalized()
			var bc: Vector3 = (b + c).normalized()
			var ca: Vector3 = (c + a).normalized()
			_emitir_tri_sopro(verts, uvs, uv2s, cores, indices, a * raio, ab * raio, ca * raio, uv_info, uv2_info, cor_info)
			_emitir_tri_sopro(verts, uvs, uv2s, cores, indices, ab * raio, b * raio, bc * raio, uv_info, uv2_info, cor_info)
			_emitir_tri_sopro(verts, uvs, uv2s, cores, indices, ca * raio, bc * raio, c * raio, uv_info, uv2_info, cor_info)
			_emitir_tri_sopro(verts, uvs, uv2s, cores, indices, ab * raio, bc * raio, ca * raio, uv_info, uv2_info, cor_info)
		else:
			_emitir_tri_sopro(verts, uvs, uv2s, cores, indices, a * raio, b * raio, c * raio, uv_info, uv2_info, cor_info)


func _emitir_tri_sopro(
	verts: PackedVector3Array,
	uvs: PackedVector2Array,
	uv2s: PackedVector2Array,
	cores: PackedColorArray,
	indices: PackedInt32Array,
	a: Vector3,
	b: Vector3,
	c: Vector3,
	uv_info: Vector2,
	uv2_info: Vector2,
	cor_info: Color
) -> void:
	var base: int = verts.size()
	verts.append(a)
	verts.append(b)
	verts.append(c)
	for _i: int in range(3):
		uvs.append(uv_info)
		uv2s.append(uv2_info)
		cores.append(cor_info)
	indices.append(base)
	indices.append(base + 1)
	indices.append(base + 2)


# ==============================================================================
# MONTAGEM DE ARRAYMESH COM NORMAIS SUAVES PONDERADAS POR AREA
# ==============================================================================

func _calcular_normais_suaves(verts: PackedVector3Array, indices: PackedInt32Array) -> PackedVector3Array:
	var qtd_v: int = verts.size()
	var normais: PackedVector3Array = PackedVector3Array()
	normais.resize(qtd_v)
	for i: int in range(qtd_v):
		normais[i] = Vector3.ZERO

	var qtd_i: int = indices.size()
	var k: int = 0
	while k + 2 < qtd_i:
		var i0: int = indices[k]
		var i1: int = indices[k + 1]
		var i2: int = indices[k + 2]
		var p0: Vector3 = verts[i0]
		var p1: Vector3 = verts[i1]
		var p2: Vector3 = verts[i2]
		# No Godot (winding CW visto de fora), (p2 - p0).cross(p1 - p0) aponta para fora com modulo = 2 * area
		var n_face: Vector3 = (p2 - p0).cross(p1 - p0)
		normais[i0] += n_face
		normais[i1] += n_face
		normais[i2] += n_face
		k += 3

	for i: int in range(qtd_v):
		var n: Vector3 = normais[i]
		if n.length_squared() > 1e-12:
			normais[i] = n.normalized()
		else:
			normais[i] = Vector3.UP
	return normais


func _montar_array_mesh(
	verts: PackedVector3Array,
	uvs: PackedVector2Array,
	cores: PackedColorArray,
	indices: PackedInt32Array
) -> ArrayMesh:
	var normais: PackedVector3Array = _calcular_normais_suaves(verts, indices)
	var dados: Array = []
	dados.resize(Mesh.ARRAY_MAX)
	dados[Mesh.ARRAY_VERTEX] = verts
	dados[Mesh.ARRAY_NORMAL] = normais
	dados[Mesh.ARRAY_TEX_UV] = uvs
	dados[Mesh.ARRAY_COLOR] = cores
	dados[Mesh.ARRAY_INDEX] = indices
	var malha: ArrayMesh = ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dados)
	return malha


func _montar_array_mesh_com_uv2(
	verts: PackedVector3Array,
	uvs: PackedVector2Array,
	uv2s: PackedVector2Array,
	cores: PackedColorArray,
	indices: PackedInt32Array
) -> ArrayMesh:
	var normais: PackedVector3Array = _calcular_normais_suaves(verts, indices)
	var dados: Array = []
	dados.resize(Mesh.ARRAY_MAX)
	dados[Mesh.ARRAY_VERTEX] = verts
	dados[Mesh.ARRAY_NORMAL] = normais
	dados[Mesh.ARRAY_TEX_UV] = uvs
	dados[Mesh.ARRAY_TEX_UV2] = uv2s
	dados[Mesh.ARRAY_COLOR] = cores
	dados[Mesh.ARRAY_INDEX] = indices
	var malha: ArrayMesh = ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dados)
	return malha


# ==============================================================================
# MARCADORES E COLISAO (6 capsulas na camada 1, desligada por omissao)
# ==============================================================================

func _criar_marcadores() -> void:
	var pos_oe: Vector3 = _pos_olho(-1.0)
	var pos_od: Vector3 = _pos_olho(1.0)
	var pos_esp: Vector3 = _ponto_superficie_tronco(-14.8, PI * 0.5)
	var pos_dorso: Vector3 = _ponto_superficie_tronco(-3.8, PI * 0.5)
	var pos_cauda: Vector3 = Vector3(0.0, 0.0, 22.8)

	_adicionar_marcador("olho_e", pos_oe)
	_adicionar_marcador("olho_d", pos_od)
	_adicionar_marcador("espiraculo", pos_esp)
	_adicionar_marcador("cauda_ponta", pos_cauda)
	_adicionar_marcador("dorso", pos_dorso)


func _adicionar_marcador(nome: String, pos_base: Vector3) -> void:
	var m: Marker3D = Marker3D.new()
	m.name = nome
	m.position = pos_base
	add_child(m)
	_marcadores[nome] = m
	_pos_base_marcadores[nome] = pos_base


func _obter_pos_marcador(nome: String) -> Vector3:
	if _marcadores.has(nome):
		var m: Marker3D = _marcadores[nome] as Marker3D
		if m != null:
			return m.position
	return Vector3.ZERO


func _deformar_ponto(p_in: Vector3) -> Vector3:
	# Espelha exatamente a deformacao do vertex shader para manter marcadores e sopro sincronizados
	var p: Vector3 = p_in
	var u: float = clampf((p.z + 23.0) / 46.0, 0.0, 1.0)
	var amp: float = _dobra * (0.14 + 2.85 * pow(u, 1.85))
	var ang_onda: float = u * 4.35 - _fase
	p.y += sin(ang_onda) * amp
	p.x += sin(u * 2.6 - _fase * 0.5) * 0.22 * _dobra * pow(u, 1.4)

	var z0: float = 6.8
	var k: float = clampf(_cauda_k, -1.0, 1.0)
	if p.z > z0 and absf(k) > 0.0001:
		var s: float = p.z - z0
		var l1: float = 5.2
		var l2: float = 11.0
		var a1: float = k * 1.32
		var da2: float = k * 0.30

		var y_esp: float = 0.0
		var z_esp: float = z0
		var ang: float = 0.0

		if s <= l1:
			var f1: float = s / l1
			ang = a1 * f1
			var r1: float = l1 / a1
			y_esp = r1 * (1.0 - cos(ang))
			z_esp = z0 + r1 * sin(ang)
		else:
			var r1: float = l1 / a1
			var y1: float = r1 * (1.0 - cos(a1))
			var z1: float = z0 + r1 * sin(a1)
			var s2: float = s - l1
			var f2: float = s2 / l2
			ang = a1 + da2 * f2
			var r2: float = l2 / da2
			y_esp = y1 + r2 * (cos(a1) - cos(ang))
			z_esp = z1 + r2 * (sin(ang) - sin(a1))

		var ca: float = cos(ang)
		var sa: float = sin(ang)
		var y_loc: float = p.y
		p.y = y_esp + y_loc * ca
		p.z = z_esp - y_loc * sa
	return p


func _atualizar_marcadores() -> void:
	for nome: String in _marcadores.keys():
		var m: Marker3D = _marcadores[nome]
		var p_base: Vector3 = _pos_base_marcadores[nome]
		if m != null:
			m.position = _deformar_ponto(p_base)
	if _malha_sopro != null:
		_malha_sopro.position = _obter_pos_marcador("espiraculo")


func _calcular_desvio_olho(pos_olho: Vector3, alvo_local: Vector3, lado: float) -> Vector2:
	var dir: Vector3 = alvo_local - pos_olho
	if dir.length_squared() < 1e-6:
		return Vector2.ZERO
	dir = dir.normalized()
	# O olho segue pouco e com serenidade (maximo 0.22 no plano da iris)
	var eixo_fora: Vector3 = Vector3(lado * 0.96, -0.05, -0.27).normalized()
	var eixo_cima: Vector3 = Vector3(0.0, 1.0, 0.0)
	var eixo_frente: Vector3 = eixo_cima.cross(eixo_fora).normalized()
	if eixo_frente.z > 0.0:
		eixo_frente = -eixo_frente
	eixo_cima = eixo_fora.cross(eixo_frente).normalized()
	if eixo_cima.y < 0.0:
		eixo_cima = -eixo_cima

	var h: float = clampf(dir.dot(eixo_frente) * 0.22, -0.22, 0.22)
	var v: float = clampf(dir.dot(eixo_cima) * 0.18, -0.18, 0.18)
	return Vector2(h, v)


func _criar_colisao() -> void:
	_corpo_colisao = StaticBody3D.new()
	_corpo_colisao.name = "Colisao"
	_corpo_colisao.collision_layer = 1
	_corpo_colisao.collision_mask = 0
	add_child(_corpo_colisao)

	_capsulas.clear()
	# 6 capsulas cobrindo corpo (4 ao longo de Z) e peitorais (2 laterais)
	_adicionar_capsula("CapsulaCabeca", Vector3(0.0, 0.05, -16.4), Vector3(PI * 0.5, 0.0, 0.0), 3.4, 12.6)
	_adicionar_capsula("CapsulaTroncoFrente", Vector3(0.0, 0.05, -6.4), Vector3(PI * 0.5, 0.0, 0.0), 4.3, 13.6)
	_adicionar_capsula("CapsulaTroncoTras", Vector3(0.0, 0.20, 4.4), Vector3(PI * 0.5, 0.0, 0.0), 3.1, 13.0)
	_adicionar_capsula("CapsulaCauda", Vector3(0.0, 0.0, 16.4), Vector3(PI * 0.5, 0.0, 0.0), 1.55, 12.2)
	_adicionar_capsula("CapsulaPeitoralE", Vector3(-10.5, -2.1, -4.4), Vector3(0.16, 0.58, PI * 0.5), 1.05, 13.0)
	_adicionar_capsula("CapsulaPeitoralD", Vector3(10.5, -2.1, -4.4), Vector3(0.16, -0.58, PI * 0.5), 1.05, 13.0)

	# Desligada por omissao
	solida(false)


func _adicionar_capsula(nome: String, pos: Vector3, rot: Vector3, raio: float, altura: float) -> void:
	var cs: CollisionShape3D = CollisionShape3D.new()
	cs.name = nome
	var forma: CapsuleShape3D = CapsuleShape3D.new()
	forma.radius = raio
	forma.height = altura
	cs.shape = forma
	cs.position = pos
	cs.rotation = rot
	cs.disabled = true
	_corpo_colisao.add_child(cs)
	_capsulas.append(cs)
