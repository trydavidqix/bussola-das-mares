extends "res://world/lighthouse/build_triangles.gd"
## Construtor geometrico do interior do farol (raio 5,2 m, altura 14 m).

const SHADER_TORRE: Shader = preload("res://world/lighthouse/tower_inside.gdshader")

const RAIO := 5.2
const ALTURA := 14.0
const SEGS := 16

const PEDRA_QUENTE := ["9e8e7a", "8c7d6b", "ac9a83", "7c7063", "b5a38b", "867969"]
const RODAPE_UMIDO := ["474d49", "515650", "3e4442", "595e56"]
const REBOCO_CLARO := ["e2d4bc", "d8c9b0", "e8dcc6"]
const OCRE_VELHO := ["b98f62", "ad8459", "c49a6c"]
const TABUA_CHAO := ["8b6849", "7a593e", "977250", "6e5038", "836144"]
const MADEIRA_ESC := ["765339", "694832", "855e40", "5e402c"]
const FOLHA_SECA := ["9c6c31", "855529", "b4803c", "724a26", "c48c44"]

# Paleta dedicada das pecas detalhadas da subida e da sala (tower_inside.gdshader).
const MAT_FERRO: int = 0
const MAT_CERA: int = 1
const MAT_PAVIO: int = 2
const MAT_MADEIRA: int = 3
const MAT_TABUA_TOPO: int = 4
const MAT_TOPO_MADEIRA: int = 5
const MAT_CORDA: int = 6
const MAT_PANO: int = 7
const MAT_COURO: int = 8
const MAT_PAPEL: int = 9
const MAT_MIOLO_FOLHAS: int = 10
const MAT_TAPETE: int = 11
const MAT_AGUA_BALDE: int = 12
const MAT_LONA: int = 13
const MAT_LATAO: int = 14
const MAT_CERAMICA: int = 15
const MAT_CHAO: int = 16

const COR_FERRO_BASE: String = "5e544b"
const COR_FERRO_ESC: String = "50473f"
const COR_FERRO_BATIDO: String = "6b6055"
const COR_CERA_BASE: String = "f7deb0"
const COR_CERA_GOTA: String = "ecc98e"
const COR_PAVIO: String = "221d18"

const COR_VIGA_CLARA: String = "845736"
const COR_VIGA_ESC: String = "664129"
const COR_TOPO_VIGA_CLARO: String = "f4d092"
const COR_TOPO_CORTADO: String = "916843"
const COR_TOPO_TABUA: String = "ccaa7a"
const COR_CAVILHA_ESC: String = "5a3820"
const COR_CAVILHA_CLARA: String = "a37345"
const COR_CORDA_BASE: String = "ecd098"
const COR_CORDA_NO: String = "dfb97e"
const COR_PANO_BASE: String = "ea9e2e"

# Posicao e dimensoes externas do tapete central.
const TAPETE_POS := Vector3(0.25, 0.0, -0.35)
const TAPETE_ROT: float = 0.18
const TAPETE_LARG: float = 2.35
const TAPETE_PROF: float = 1.65

# Posicoes principais compartilhadas com colisoes, marcadores e testes.
const POS_ENTRADA := Vector3(0.0, 0.0, 3.80)
const POS_SAIDA := Vector3(0.0, 0.0, 4.70)
const POS_OLHAR_CIMA := Vector3(0.0, 1.60, 1.50)

# Painel 5 (centro 135 deg -> +X, -Z): nicho a 11,4 m e patamar pouso a 11,0 m.
const ANG_NICHO := 2.3561945  # 135 graus
const POS_POUSO := Vector3(3.02, 11.00, -3.02)
const POS_NICHO := Vector3(3.55, 11.40, -3.55)
const POS_TIJOLO := Vector3(3.60, 11.40, -3.60)

# Painel 9 (centro 225 deg -> -X, -Z): janelinha alta de luar a 11,6 m.
const POS_JANELA := Vector3(-3.55, 11.60, -3.55)

const POS_CANDEIA := Vector3(-0.85, 0.0, 1.05)

const POS_CORDA1 := Vector3(-3.45, 6.50, 0.12)
const POS_CORDA2 := Vector3(1.45, 8.40, -1.65)
const POS_CORDA3 := Vector3(-2.75, 10.45, -2.55)

const POS_VIGA1 := Vector3(-1.25, 7.00, -0.15)
const POS_VIGA2 := Vector3(1.20, 9.00, -1.75)
const POS_VIGA3 := Vector3(-2.35, 9.95, -2.10)
const POS_VIGA4 := Vector3(-0.90, 11.00, -2.55)
const POS_LUSTRE := Vector3(0.0, 7.85, -0.45)

# Buffers proprios da malha detalhada da subida e da sala (nao alteram self.rng nem buffers do pintor).
var _rng_obra: RandomNumberGenerator = RandomNumberGenerator.new()
var _rng_sala: RandomNumberGenerator = RandomNumberGenerator.new()
var _rng_escada: RandomNumberGenerator = RandomNumberGenerator.new()
var _dv: PackedVector3Array = PackedVector3Array()
var _dn: PackedVector3Array = PackedVector3Array()
var _dc: PackedColorArray = PackedColorArray()
var _duv: PackedVector2Array = PackedVector2Array()
var _duv2: PackedVector2Array = PackedVector2Array()
var _dix: PackedInt32Array = PackedInt32Array()

static func degrau_info(i: int) -> Dictionary:
	var ang: float = 0.55 + float(i) * 0.19
	var y: float = float(i + 1) * 0.25
	var r: float = 4.35
	return {
		"pos": Vector3(sin(ang) * r, y, cos(ang) * r),
		"ang": ang,
	}

static func rota_mico() -> Array[Vector3]:
	var pts: Array[Vector3] = [
		POS_ENTRADA,
		Vector3(1.20, 0.0, 3.80),
		Vector3(2.27, 0.0, 3.71),
	]
	for i: int in range(24):
		var d: Dictionary = degrau_info(i)
		pts.append(d["pos"] as Vector3)
	pts.append_array([
		Vector3(-3.45, 6.50, 0.12),  # corda1 base
		Vector3(-3.45, 7.00, 0.12),  # corda1 topo
		Vector3(-2.50, 7.00, -0.15), # viga1 oeste
		POS_VIGA1,
		Vector3(0.00, 7.00, -0.15),  # viga1 centro
		Vector3(0.00, 7.85, 0.25),   # lustre borda sul
		POS_LUSTRE,
		Vector3(0.75, 7.85, -1.15),  # lustre borda NE
		Vector3(1.45, 8.40, -1.65),  # corda2 base
		Vector3(1.45, 9.00, -1.65),  # corda2 topo
		POS_VIGA2,
		Vector3(0.00, 9.00, -1.75),  # viga2 centro
		Vector3(-1.20, 9.00, -1.75), # viga2 oeste
		Vector3(-2.10, 9.00, -1.75), # viga2 extremo oeste
		POS_VIGA3,                   # viga3 a 9,95 m
		Vector3(-2.75, 10.45, -2.55),# corda3 base
		Vector3(-2.75, 11.00, -2.55),# corda3 topo
		Vector3(-2.10, 11.00, -2.55),# viga4 oeste
		POS_VIGA4,
		Vector3(0.35, 11.00, -2.55), # viga4 centro
		Vector3(1.55, 11.00, -2.55), # viga4 leste
		Vector3(2.25, 11.00, -2.55), # viga4 encontro com pouso
		POS_POUSO,                   # patamar pouso perto do nicho
	])
	return pts


func montar(pai: Node3D, tijolo_pivo: Node3D) -> Dictionary:
	rng.seed = 9421
	var refs: Dictionary = {}
	_construir_paredes_e_piso(pai)
	_construir_escada_vigas_lustre(pai)
	_construir_moveis_e_objetos(pai)
	_construir_obra_sala(pai)
	_construir_tijolo_solto(tijolo_pivo)
	refs["reliquia"] = _construir_reliquia_nicho(pai)
	refs["chama"] = _construir_chama_candeia(pai)
	_construir_teias(pai)
	return refs

func _anel_int(y_loc: float, r: float) -> Array:
	var pts: Array = []
	for i: int in range(SEGS):
		var a: float = TAU * (float(i) + 0.5) / float(SEGS)
		pts.append(Vector3(sin(a) * r, y_loc, cos(a) * r))
	return pts

func _construir_paredes_e_piso(pai: Node3D) -> void:
	# 1. Subpiso escuro em y = -0,025 (tabuas variadas e pregos detalhados em _construir_obra_sala).
	# Preserva exatamente a sequencia de self.rng do chao antigo para nao alterar as pedras da parede.
	camada = 2
	var anel_sub: Array = _anel_int(-0.025, RAIO + 0.08)
	face(anel_sub, "2d221b", Y)
	var n_tabuas: int = 26
	var passo_z: float = (RAIO * 2.0) / float(n_tabuas)
	for tz: int in range(n_tabuas):
		var zc: float = -RAIO + (float(tz) + 0.5) * passo_z
		var x_lim: float = sqrt(maxf(0.0, (RAIO + 0.04) * (RAIO + 0.04) - zc * zc))
		if x_lim < 0.35:
			continue
		var cortes: int = 3 if x_lim > 3.2 else 2
		var x0: float = -x_lim
		for c_i: int in range(cortes):
			var frac: float = float(c_i + 1) / float(cortes)
			var x1: float = x_lim if c_i == cortes - 1 else lerpf(-x_lim, x_lim, frac) + rng.randf_range(-0.35, 0.35)
			var comp_t: float = x1 - x0 - 0.014
			if comp_t > 0.25:
				sorte(TABUA_CHAO)
				rng.randf_range(0.92, 1.08)
			x0 = x1

	# 2. Fundo de argamassa escura nas paredes (r = 5,20) com recortes reais do nicho e da janela.
	camada = 1
	for t_i: int in range(7):
		var y0: float = float(t_i) * 2.0
		var y1: float = y0 + 2.0
		var a0: Array = _anel_int(y0, RAIO)
		var a1: Array = _anel_int(y1, RAIO)
		for i: int in range(SEGS):
			var j: int = (i + 1) % SEGS
			var ang_m: float = TAU * (float(i) + 1.0) / float(SEGS)
			var guia_in := Vector3(-sin(ang_m), 0.0, -cos(ang_m)).normalized()
			if t_i == 5 and i == 5:
				_painel_com_abertura(a0[i] as Vector3, a0[j] as Vector3, y0, y1, guia_in, 0.36, 0.64, 11.18, 11.62, true)
				continue
			if t_i == 5 and i == 9:
				_painel_com_abertura(a0[i] as Vector3, a0[j] as Vector3, y0, y1, guia_in, 0.28, 0.72, 11.05, 11.98, false)
				continue
			face([a0[j], a0[i], a1[i], a1[j]], "625649", guia_in)

	# 3. Fiadas reais de blocos de pedra (0,5 a 0,8 m) com juntas e arestas gastas, sem blocos
	#    soltos brilhando demais que os vizinhos (preservando a sequencia exata de self.rng).
	_rng_obra.seed = 8103
	var n_fiadas: int = 24
	var alt_f: float = ALTURA / float(n_fiadas)
	var a_base: Array = _anel_int(0.0, RAIO)
	for f: int in range(n_fiadas):
		var fy0: float = float(f) * alt_f + 0.008
		var fy1: float = float(f + 1) * alt_f - 0.008
		var fy_m: float = (fy0 + fy1) * 0.5
		for i: int in range(SEGS):
			var j: int = (i + 1) % SEGS
			var p_esq: Vector3 = a_base[i] as Vector3
			var p_dir: Vector3 = a_base[j] as Vector3
			var ang_m: float = TAU * (float(i) + 1.0) / float(SEGS)
			var guia_in := Vector3(-sin(ang_m), 0.0, -cos(ang_m)).normalized()
			if i == 15 and fy0 < 2.55:
				continue
			if i == 5 and fy1 > 11.08 and fy0 < 11.72:
				continue
			if i == 9 and fy1 > 10.95 and fy0 < 12.10:
				continue
			var div_pts: Array = [0.0, 0.34, 0.67, 1.0] if f % 2 == 0 else [0.0, 0.22, 0.56, 0.84, 1.0]
			for b_i: int in range(div_pts.size() - 1):
				var u0: float = float(div_pts[b_i]) + 0.0065
				var u1: float = float(div_pts[b_i + 1]) - 0.0065
				if u1 - u0 < 0.08:
					continue
				var pe: Vector3 = p_esq.lerp(p_dir, u0)
				var pd: Vector3 = p_esq.lerp(p_dir, u1)
				var sali_raw: float = rng.randf_range(0.016, 0.040)
				var sali: float = lerpf(0.018, 0.034, (sali_raw - 0.016) / 0.024)
				var cor_bloco: String
				var eh_reboco: bool = false
				if fy_m < 1.15:
					camada = 8
					cor_bloco = sorte(RODAPE_UMIDO)
				elif fy_m >= 2.75 and fy_m <= 4.50 and rng.randf() > 0.38:
					camada = 0
					cor_bloco = sorte(OCRE_VELHO)
					sali = 0.032
				elif sin(ang_m * 2.1 + fy_m * 0.42) > 0.58 and rng.randf() > 0.25:
					camada = 1
					cor_bloco = sorte(REBOCO_CLARO)
					eh_reboco = true
					sali = 0.030
				else:
					camada = 1
					cor_bloco = sorte(PEDRA_QUENTE)
				var k_raw: float = rng.randf_range(0.86, 1.12)
				var k_tom: float = lerpf(0.91, 1.04, (k_raw - 0.86) / 0.26)
				# Suaviza blocos de reboco soltos para nao brilharem demais ao lado das pedras.
				var cor_efet: String = PEDRA_QUENTE[0] if eh_reboco else cor_bloco
				var tom_b: Color = variar(cor_efet, k_tom * (1.03 if eh_reboco else 1.0))

				# Desgaste organico nas arestas da face frontal (chanfro gasto + juntas limpas).
				var ins_u: float = _rng_obra.randf_range(0.004, 0.007)
				var ins_y0: float = _rng_obra.randf_range(0.008, 0.016)
				var ins_y1: float = _rng_obra.randf_range(0.008, 0.016)
				var pe_f: Vector3 = p_esq.lerp(p_dir, minf(u0 + ins_u, (u0 + u1) * 0.48))
				var pd_f: Vector3 = p_esq.lerp(p_dir, maxf(u1 - ins_u, (u0 + u1) * 0.52))
				var fy0_f: float = fy0 + ins_y0
				var fy1_f: float = fy1 - ins_y1
				var dy_d0: float = _rng_obra.randf_range(-0.004, 0.004)
				var dy_e0: float = _rng_obra.randf_range(-0.004, 0.004)
				var dy_e1: float = _rng_obra.randf_range(-0.004, 0.004)
				var dy_d1: float = _rng_obra.randf_range(-0.004, 0.004)

				var q0: Vector3 = Vector3(pd_f.x, fy0_f + dy_d0, pd_f.z) + guia_in * sali
				var q1: Vector3 = Vector3(pe_f.x, fy0_f + dy_e0, pe_f.z) + guia_in * sali
				var q2: Vector3 = Vector3(pe_f.x, fy1_f + dy_e1, pe_f.z) + guia_in * sali
				var q3: Vector3 = Vector3(pd_f.x, fy1_f + dy_d1, pd_f.z) + guia_in * sali
				face([q0, q1, q2, q3], tom_b, guia_in)
				# Bordas chanfradas gastas acentuando as juntas sem brilho duro.
				var b0: Vector3 = Vector3(pd.x, fy0, pd.z) + guia_in * 0.004
				var b1: Vector3 = Vector3(pe.x, fy0, pe.z) + guia_in * 0.004
				var b2: Vector3 = Vector3(pe.x, fy1, pe.z) + guia_in * 0.004
				var b3: Vector3 = Vector3(pd.x, fy1, pd.z) + guia_in * 0.004
				face([q2, b2, b3, q3], variar(tom_b, 1.06), Y)
				face([q0, b0, b1, q1], variar(tom_b, 0.78), -Y)

	# 4. Teto escuro a 14 m + pilastras de pedra (sem frisos retos tipo ripa; os cachorros de pedra apoiam as vigas).
	camada = 1
	var anel_teto: Array = _anel_int(ALTURA, RAIO + 0.08)
	face(anel_teto, "4a433d", -Y)
	for i: int in range(8):
		var a: float = TAU * (float(i) * 2.0 + 0.5) / float(SEGS)
		local(Vector3(sin(a) * (RAIO - 0.12), ALTURA * 0.5, cos(a) * (RAIO - 0.12)), a)
		caixa(O, Vector3(0.36, ALTURA, 0.28), PEDRA_QUENTE[1], 0.018)
		volta()

	# 5. Porta de entrada vista por dentro (lado sul +Z, z = 5,04).
	local(Vector3(0.0, 0.0, RAIO - 0.16), PI)
	camada = 1
	for lado: int in [-1, 1]:
		caixa(Vector3(float(lado) * 0.78, 1.10, 0.04), Vector3(0.30, 2.20, 0.42), PEDRA_QUENTE[0], 0.02)
	arco(Vector3(0.0, 1.90, 0.08), 0.64, 0.52, 0.54, 0.42, PEDRA_QUENTE[0], true)
	camada = 2
	for i: int in range(5):
		var tx: float = -0.48 + float(i) * 0.24
		var alt_b: float = 1.95 + 0.42 * sqrt(maxf(0.0, 1.0 - (tx / 0.65) * (tx / 0.65)))
		caixa(Vector3(tx, alt_b * 0.5, -0.05), Vector3(0.225, alt_b, 0.10), P if i % 2 == 0 else MEL, 0.012)
	camada = 5
	for hy: float in [0.58, 1.56]:
		caixa(Vector3(0.0, hy, 0.03), Vector3(1.06, 0.09, 0.03), FERRO, 0.008)
	argola(Vector3(-0.38, 1.02, 0.07), 0.085, 0.02, FERRO, 8)
	volta()

	# Vigas do teto em y = 13,68 m.
	camada = 2
	for ang_t: float in [0.0, PI * 0.5]:
		local(Vector3(0.0, ALTURA - 0.32, 0.0), ang_t)
		caixa(O, Vector3(RAIO * 1.94, 0.36, 0.34), ESC, 0.018)
		volta()

	# 6. Encaixes de pedra talhada na alvenaria (mesmo shader pintado da parede, sem alterar self.rng).
	_construir_encaixes_parede()

	camada = -1
	juntar(pai, "ParedesEPiso", 0, true)

func _construir_encaixes_parede() -> void:
	# Cachorros de pedra rusticos e cavidades escuras exatamente onde as vigas entram na parede.
	camada = 1
	var vigas_enc: Array = [
		[7.00, -0.15, 0.38, 0.46, true, true],
		[9.00, -1.75, 0.38, 0.46, true, true],
		[9.95, -2.10, 0.32, 0.46, true, false],
		[10.996, -2.55, 0.38, 0.46, true, true],
	]
	for ve: Array in vigas_enc:
		var yt: float = float(ve[0])
		var zc: float = float(ve[1])
		var alt: float = float(ve[2])
		var larg: float = float(ve[3])
		if bool(ve[4]):
			var he: Dictionary = _parede_encontro_x(zc, -1.0)
			_encaixe_alvenaria(Vector3(float(he["x"]), yt, zc), he["n_in"] as Vector3, larg, alt)
		if bool(ve[5]):
			var hd: Dictionary = _parede_encontro_x(zc, 1.0)
			_encaixe_alvenaria(Vector3(float(hd["x"]), yt, zc), hd["n_in"] as Vector3, larg, alt)

	# Cachorro simples sob a mao-francesa da viga 3.
	var enc_m3: Dictionary = _parede_encontro_x(-2.10, -1.0)
	_cachorro_alvenaria(Vector3(float(enc_m3["x"]), 9.04, -2.10), enc_m3["n_in"] as Vector3, 0.28, 0.26, 0.16)

	# Dois cachorros simples sob as maos-francesas do patamar `pouso`.
	var b_p: Basis = Basis(Vector3.UP, ANG_NICHO)
	var xf_p: Transform3D = Transform3D(b_p, POS_POUSO)
	var dir_par_in: Vector3 = -Vector3(sin(ANG_NICHO), 0.0, cos(ANG_NICHO)).normalized()
	for lx: float in [-0.72, 0.72]:
		var p_corb: Vector3 = xf_p * Vector3(lx, -0.94, 0.82)
		_cachorro_alvenaria(p_corb, dir_par_in, 0.26, 0.24, 0.16)

func _encaixe_alvenaria(pos_topo: Vector3, n_in: Vector3, larg: float, alt: float) -> void:
	var uz: Vector3 = n_in.normalized()
	var ux: Vector3 = Vector3.UP.cross(uz).normalized()
	var c_viga: Vector3 = pos_topo - Vector3.UP * (alt * 0.5)
	local(c_viga, Basis(ux, Vector3.UP, uz))

	# 1. Cavidade de argamassa escura sutil contornando a entrada da madeira (sem moldura preta dura).
	var cor_fenda: Color = variar("4b4036", 1.0)
	var lx_f: float = larg * 0.5 + 0.040
	var hy_f: float = alt * 0.5 + 0.022
	face([
		Vector3(-lx_f, -hy_f, 0.024), Vector3(lx_f, -hy_f, 0.024),
		Vector3(lx_f, hy_f, 0.024), Vector3(-lx_f, hy_f, 0.024)
	], cor_fenda, Z)

	# 2. Cachorro de pedra rustico afilado sob a viga (faces planares/triangulares, mesmo shader da parede).
	var c_ped: String = PEDRA_QUENTE[1]
	var c_ped_esc: Color = variar(PEDRA_QUENTE[3], 0.88)
	var c_ped_cla: Color = variar(PEDRA_QUENTE[0], 1.06)
	var wt: float = larg * 0.5 + 0.105
	var wb: float = larg * 0.5 - 0.015
	var y_top: float = -alt * 0.5 + 0.008
	var y_mid: float = y_top - 0.145
	var y_bot: float = y_top - 0.34
	var z_t: float = 0.22
	var z_m: float = 0.17
	var z_b: float = 0.035
	var z_p: float = -0.04

	face([Vector3(-wt, y_top, z_p), Vector3(wt, y_top, z_p), Vector3(wt, y_top, z_t), Vector3(-wt, y_top, z_t)], c_ped_cla, Y)
	face([Vector3(-wt, y_mid, z_m), Vector3(wt, y_mid, z_m), Vector3(wt, y_top, z_t), Vector3(-wt, y_top, z_t)], c_ped, Z)
	face([Vector3(-wb, y_bot, z_b), Vector3(wb, y_bot, z_b), Vector3(wt, y_mid, z_m), Vector3(-wt, y_mid, z_m)], c_ped_esc, Vector3(0.0, -0.5, 0.85))
	# Laterais esquerda e direita (quad superior planar + 2 triangulos planos no afilamento inferior).
	face([Vector3(-wt, y_top, z_p), Vector3(-wt, y_top, z_t), Vector3(-wt, y_mid, z_m), Vector3(-wt, y_mid, z_p)], c_ped, -X)
	face([Vector3(-wt, y_mid, z_p), Vector3(-wt, y_mid, z_m), Vector3(-wb, y_bot, z_b)], c_ped_esc, Vector3(-0.92, -0.35, 0.12))
	face([Vector3(-wt, y_mid, z_p), Vector3(-wb, y_bot, z_b), Vector3(-wb, y_bot, z_p)], c_ped_esc, Vector3(-0.92, -0.35, 0.12))
	face([Vector3(wt, y_top, z_t), Vector3(wt, y_top, z_p), Vector3(wt, y_mid, z_p), Vector3(wt, y_mid, z_m)], c_ped, X)
	face([Vector3(wt, y_mid, z_m), Vector3(wt, y_mid, z_p), Vector3(wb, y_bot, z_b)], c_ped_esc, Vector3(0.92, -0.35, 0.12))
	face([Vector3(wt, y_mid, z_p), Vector3(wb, y_bot, z_p), Vector3(wb, y_bot, z_b)], c_ped_esc, Vector3(0.92, -0.35, 0.12))

	# 3. Duas pedras laterais discretas (ombreiras rentes a alvenaria, poucos triangulos).
	for sx: float in [-1.0, 1.0]:
		var x0_o: float = sx * (larg * 0.5 + 0.045)
		var x1_o: float = sx * (larg * 0.5 + 0.155)
		var xo_min: float = minf(x0_o, x1_o)
		var xo_max: float = maxf(x0_o, x1_o)
		var yo_min: float = -alt * 0.5 - 0.015
		var yo_max: float = alt * 0.5 + 0.010
		var zo_f: float = 0.056
		var c_omb: String = PEDRA_QUENTE[0] if sx > 0.0 else PEDRA_QUENTE[5]
		face([Vector3(xo_min, yo_min, zo_f), Vector3(xo_max, yo_min, zo_f), Vector3(xo_max, yo_max, zo_f), Vector3(xo_min, yo_max, zo_f)], c_omb, Z)
		face([Vector3(xo_min, yo_max, -0.02), Vector3(xo_max, yo_max, -0.02), Vector3(xo_max, yo_max, zo_f), Vector3(xo_min, yo_max, zo_f)], variar(c_omb, 1.06), Y)
		face([Vector3(x0_o, yo_min, -0.02), Vector3(x0_o, yo_min, zo_f), Vector3(x0_o, yo_max, zo_f), Vector3(x0_o, yo_max, -0.02)], variar(c_omb, 0.78), Vector3(-sx, 0.0, 0.0))
		face([Vector3(x1_o, yo_min, zo_f), Vector3(x1_o, yo_min, -0.02), Vector3(x1_o, yo_max, -0.02), Vector3(x1_o, yo_max, zo_f)], c_omb, Vector3(sx, 0.0, 0.0))
	volta()

func _cachorro_alvenaria(pos_par: Vector3, n_in: Vector3, larg: float, alt: float, prof: float) -> void:
	var uz: Vector3 = n_in.normalized()
	var ux: Vector3 = Vector3.UP.cross(uz).normalized()
	local(pos_par, Basis(ux, Vector3.UP, uz))
	var wt: float = larg * 0.5
	var wb: float = larg * 0.34
	var y_top: float = 0.02
	var y_bot: float = -alt
	var z_p: float = -0.04
	face([Vector3(-wt, y_top, z_p), Vector3(wt, y_top, z_p), Vector3(wt, y_top, prof), Vector3(-wt, y_top, prof)], variar(PEDRA_QUENTE[0], 1.05), Y)
	face([Vector3(-wb, y_bot, 0.03), Vector3(wb, y_bot, 0.03), Vector3(wt, y_top, prof), Vector3(-wt, y_top, prof)], PEDRA_QUENTE[3], Vector3(0.0, -0.45, 0.89))
	face([Vector3(-wt, y_top, z_p), Vector3(-wt, y_top, prof), Vector3(-wb, y_bot, 0.03)], PEDRA_QUENTE[1], Vector3(-0.92, -0.35, 0.12))
	face([Vector3(-wt, y_top, z_p), Vector3(-wb, y_bot, 0.03), Vector3(-wb, y_bot, z_p)], PEDRA_QUENTE[1], Vector3(-0.92, -0.35, 0.12))
	face([Vector3(wt, y_top, prof), Vector3(wt, y_top, z_p), Vector3(wb, y_bot, 0.03)], PEDRA_QUENTE[1], Vector3(0.92, -0.35, 0.12))
	face([Vector3(wt, y_top, z_p), Vector3(wb, y_bot, z_p), Vector3(wb, y_bot, 0.03)], PEDRA_QUENTE[1], Vector3(0.92, -0.35, 0.12))
	volta()

func _painel_com_abertura(p_esq: Vector3, p_dir: Vector3, y0: float, y1: float,
		guia_in: Vector3, u0: float, u1: float, ha: float, hb: float, eh_nicho: bool) -> void:
	var e_base := Vector3(p_esq.x, y0, p_esq.z)
	var d_base := Vector3(p_dir.x, y0, p_dir.z)
	var a_esq: Vector3 = e_base.lerp(d_base, u0)
	var a_dir: Vector3 = e_base.lerp(d_base, u1)
	var tom := PEDRA_QUENTE[1]
	face([d_base, e_base, Vector3(p_esq.x, ha, p_esq.z), Vector3(p_dir.x, ha, p_dir.z)], tom, guia_in)
	face([Vector3(p_dir.x, hb, p_dir.z), Vector3(p_esq.x, hb, p_esq.z), Vector3(p_esq.x, y1, p_esq.z), Vector3(p_dir.x, y1, p_dir.z)], tom, guia_in)
	face([Vector3(a_esq.x, ha, a_esq.z), Vector3(p_esq.x, ha, p_esq.z), Vector3(p_esq.x, hb, p_esq.z), Vector3(a_esq.x, hb, a_esq.z)], tom, guia_in)
	face([Vector3(p_dir.x, ha, p_dir.z), Vector3(a_dir.x, ha, a_dir.z), Vector3(a_dir.x, hb, a_dir.z), Vector3(p_dir.x, hb, p_dir.z)], tom, guia_in)

	var prof: float = 0.44 if eh_nicho else 0.52
	var rec: Vector3 = -guia_in * prof
	var f0 := Vector3(a_esq.x, ha, a_esq.z)
	var f1 := Vector3(a_dir.x, ha, a_dir.z)
	var f2 := Vector3(a_dir.x, hb, a_dir.z)
	var f3 := Vector3(a_esq.x, hb, a_esq.z)
	var b0 := f0 + rec
	var b1 := f1 + rec
	var b2 := f2 + rec
	var b3 := f3 + rec
	var dir_lat := (f1 - f0).normalized()
	face([f0, f1, b1, b0], "5b544c", Y)
	face([f3, b3, b2, f2], "504942", -Y)
	face([f0, b0, b3, f3], "58514a", dir_lat)
	face([f1, f2, b2, b1], "58514a", -dir_lat)
	if eh_nicho:
		face([b1, b0, b3, b2], "3a332d", guia_in)
		var centro_n: Vector3 = (f0 + f1 + b0 + b1) * 0.25 + Y * 0.04
		camada = 6
		tubo(centro_n - dir_lat * 0.14, centro_n + dir_lat * 0.14, 0.042, "e6d5b2", 8)
		camada = 1
	else:
		camada = 6
		face([b1, b0, b3, b2], "4675b8", guia_in)
		camada = 5
		for g_i: int in range(3):
			var u_g: float = 0.25 + float(g_i) * 0.25
			var bg: Vector3 = f0.lerp(f1, u_g) + rec * 0.45
			tubo(bg, bg + Y * (hb - ha), 0.022, FERRO, 6)
		camada = 1

func _construir_escada_vigas_lustre(pai: Node3D) -> void:
	# Preserva os 27 sorteios de self.rng da escada e restos antigos (24 degraus + 3 restos).
	for _e_i: int in range(27):
		sorte(MADEIRA_ESC)

	# 1 e 2. Escada em caracol e restos de degraus detalhados no mesmo no EscadaEVigas (tower_inside.gdshader).
	_construir_escada_detalhada(pai)

	# 3. Malha detalhada da subida (tower_inside.gdshader): lustre + vigas + pouso + cordas + panos ocre.
	_construir_obra_subida(pai)

# ==============================================================================
# Malha detalhada da subida (tower_inside.gdshader)
# ==============================================================================

func _construir_obra_subida(pai: Node3D) -> void:
	_dv.clear()
	_dn.clear()
	_dc.clear()
	_duv.clear()
	_duv2.clear()
	_dix.clear()

	_construir_lustre(POS_LUSTRE)
	_malha_subida(pai,"Lustre")
	_construir_vigas_e_pouso()
	_construir_cordas()
	_construir_panos_ocre()
	_malha_subida(pai,"ObraSubida")

func _malha_subida(pai: Node3D, nome: String) -> void:

	if _dix.is_empty():
		return
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _dv
	arrays[Mesh.ARRAY_NORMAL] = _dn
	arrays[Mesh.ARRAY_COLOR] = _dc
	arrays[Mesh.ARRAY_TEX_UV] = _duv
	arrays[Mesh.ARRAY_TEX_UV2] = _duv2
	arrays[Mesh.ARRAY_INDEX] = _dix

	var malha_sub: ArrayMesh = ArrayMesh.new()
	malha_sub.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mat_sub: ShaderMaterial = ShaderMaterial.new()
	mat_sub.shader = SHADER_TORRE
	malha_sub.surface_set_material(0, mat_sub)

	var inst: MeshInstance3D = MeshInstance3D.new()
	inst.name = nome
	inst.mesh = malha_sub
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	pai.add_child(inst)

	_dv.clear()
	_dn.clear()
	_dc.clear()
	_duv.clear()
	_duv2.clear()
	_dix.clear()

func _d_cor(hex: String, mat_id: int, mult: float = 1.0) -> Color:
	var c: Color = Color(hex).srgb_to_linear()
	return Color(c.r * mult, c.g * mult, c.b * mult, float(mat_id) / 255.0)

func _d_add_v(p: Vector3, n: Vector3, c: Color, uv: Vector2, uv2: Vector2) -> int:
	var idx: int = _dv.size()
	_dv.append(p)
	_dn.append(n.normalized() if n.length_squared() > 1e-12 else Vector3.UP)
	_dc.append(c)
	_duv.append(uv)
	_duv2.append(uv2)
	return idx

func _d_tri(ia: int, ib: int, ic: int, n_guia: Vector3) -> void:
	var a: Vector3 = _dv[ia]
	var b: Vector3 = _dv[ib]
	var c: Vector3 = _dv[ic]
	var cr: Vector3 = (c - a).cross(b - a)
	if cr.length_squared() < 4e-10:
		return
	if cr.dot(n_guia) < 0.0:
		_dix.append(ia)
		_dix.append(ic)
		_dix.append(ib)
	else:
		_dix.append(ia)
		_dix.append(ib)
		_dix.append(ic)

func _d_leque(cp: Vector3, cn: Vector3, cc: Color, cuv: Vector2, cuv2: Vector2,
		anel_p: Array, anel_n: Array, anel_c: Array, anel_uv: Array, anel_uv2: Array,
		n_guia_padrao: Vector3) -> void:
	var n_pts: int = anel_p.size()
	if n_pts < 3:
		return
	var ic: int = _d_add_v(cp, cn, cc, cuv, cuv2)
	var base_idx: int = _dv.size()
	for j: int in range(n_pts):
		_d_add_v(anel_p[j] as Vector3, anel_n[j] as Vector3, anel_c[j] as Color, anel_uv[j] as Vector2, anel_uv2[j] as Vector2)
	for j: int in range(n_pts - 1):
		var i0: int = base_idx + j
		var i1: int = base_idx + j + 1
		var ng: Vector3 = _dn[ic] + _dn[i0] + _dn[i1]
		if ng.length_squared() < 1e-8:
			ng = n_guia_padrao
		_d_tri(ic, i0, i1, ng)

func _d_emitir_grade(pts: Array, nrms: Array, cors: Array, uvs: Array, uv2s: Array) -> void:
	var linhas: int = pts.size()
	if linhas < 2:
		return
	var cols: int = (pts[0] as Array).size()
	if cols < 2:
		return
	var base_idx: int = _dv.size()
	for r: int in range(linhas):
		var pr: Array = pts[r] as Array
		var nr: Array = nrms[r] as Array
		var cr: Array = cors[r] as Array
		var uvr: Array = uvs[r] as Array
		var uv2r: Array = uv2s[r] as Array
		for s: int in range(cols):
			var n: Vector3 = nr[s] as Vector3
			_dv.append(pr[s] as Vector3)
			_dn.append(n.normalized() if n.length_squared() > 1e-12 else Vector3.UP)
			_dc.append(cr[s] as Color)
			_duv.append(uvr[s] as Vector2)
			_duv2.append(uv2r[s] as Vector2)
	for r: int in range(linhas - 1):
		for s: int in range(cols - 1):
			var i00: int = base_idx + r * cols + s
			var i10: int = base_idx + (r + 1) * cols + s
			var i11: int = base_idx + (r + 1) * cols + (s + 1)
			var i01: int = base_idx + r * cols + (s + 1)
			var ng: Vector3 = _dn[i00] + _dn[i10] + _dn[i11] + _dn[i01]
			_d_tri(i00, i10, i11, ng)
			_d_tri(i00, i11, i01, ng)

func _d_normais_grade(pts: Array, wrap_u: bool, wrap_v: bool, du_x_dv: bool, centros: Array = []) -> Array:
	var linhas: int = pts.size()
	var cols: int = (pts[0] as Array).size()
	var out: Array = []
	for r: int in range(linhas):
		var row_n: Array = []
		var r_ant: int = (linhas - 2) if (wrap_u and (r == 0 or r == linhas - 1)) else maxi(0, r - 1)
		var r_seg: int = 1 if (wrap_u and (r == 0 or r == linhas - 1)) else mini(linhas - 1, r + 1)
		var tem_centro: bool = centros.size() == linhas
		var c_row: Vector3 = (centros[r] as Vector3) if tem_centro else Vector3.ZERO
		for s: int in range(cols):
			var s_ant: int = (cols - 2) if (wrap_v and (s == 0 or s == cols - 1)) else maxi(0, s - 1)
			var s_seg: int = 1 if (wrap_v and (s == 0 or s == cols - 1)) else mini(cols - 1, s + 1)
			var p_cur: Vector3 = (pts[r] as Array)[s] as Vector3
			var du: Vector3 = ((pts[r_seg] as Array)[s] as Vector3) - ((pts[r_ant] as Array)[s] as Vector3)
			var dv: Vector3 = ((pts[r] as Array)[s_seg] as Vector3) - ((pts[r] as Array)[s_ant] as Vector3)
			var n: Vector3 = du.cross(dv) if du_x_dv else dv.cross(du)
			if n.length_squared() < 1e-12:
				if tem_centro and (p_cur - c_row).length_squared() > 1e-10:
					n = (p_cur - c_row).normalized()
				else:
					n = Vector3.UP
			else:
				n = n.normalized()
				if tem_centro:
					var rad_v: Vector3 = p_cur - c_row
					if rad_v.length_squared() > 1e-10 and n.dot(rad_v) < 0.0:
						n = -n
			row_n.append(n)
		out.append(row_n)
	return out

func _d_normais_folha(pts: Array, n_ref: Vector3) -> Array:
	var linhas: int = pts.size()
	var cols: int = (pts[0] as Array).size()
	var n_pad: Vector3 = n_ref.normalized() if n_ref.length_squared() > 1e-12 else Vector3.UP
	var out: Array = []
	for r: int in range(linhas):
		var row_n: Array = []
		var r_ant: int = maxi(0, r - 1)
		var r_seg: int = mini(linhas - 1, r + 1)
		for s: int in range(cols):
			var s_ant: int = maxi(0, s - 1)
			var s_seg: int = mini(cols - 1, s + 1)
			var du: Vector3 = ((pts[r_seg] as Array)[s] as Vector3) - ((pts[r_ant] as Array)[s] as Vector3)
			var dv: Vector3 = ((pts[r] as Array)[s_seg] as Vector3) - ((pts[r] as Array)[s_ant] as Vector3)
			var n: Vector3 = du.cross(dv)
			if n.length_squared() < 1e-12:
				n = n_pad
			else:
				n = n.normalized()
				if n.dot(n_pad) < 0.0:
					n = -n
			row_n.append(n)
		out.append(row_n)
	return out

static func _perfil_aro(phi: float, rx: float, ry: float) -> Vector2:
	var cp: float = cos(phi)
	var sp: float = sin(phi)
	var px: float = signf(cp) * pow(absf(cp), 0.78) * rx
	var py: float = signf(sp) * pow(absf(sp), 0.78) * ry
	return Vector2(px, py)

func _d_torno_detalhe(origem_pos: Vector3, perfil: Array, segs: int, cor: Color,
		ao_vals: PackedFloat32Array, det_vals: PackedFloat32Array) -> void:
	var m: int = perfil.size()
	if m < 2:
		return
	var tem_polo_ini: bool = (perfil[0] as Vector2).y < 0.008
	var tem_polo_fim: bool = (perfil[m - 1] as Vector2).y < 0.008
	var r_ini: int = 1 if tem_polo_ini else 0
	var r_fim: int = (m - 2) if tem_polo_fim else (m - 1)
	if r_fim < r_ini:
		return

	var pts: Array = []
	var cors: Array = []
	var uvs: Array = []
	var uv2s: Array = []
	for r: int in range(r_ini, r_fim + 1):
		var pf: Vector2 = perfil[r] as Vector2
		var row_p: Array = []
		var row_c: Array = []
		var row_uv: Array = []
		var row_uv2: Array = []
		var v_coord: float = float(r) / float(maxi(1, m - 1))
		var ao_v: float = ao_vals[r] if r < ao_vals.size() else 0.9
		var det_v: float = det_vals[r] if r < det_vals.size() else 0.15
		for j: int in range(segs + 1):
			var u_f: float = float(j) / float(segs)
			var ang: float = TAU * u_f
			row_p.append(origem_pos + Vector3(cos(ang) * pf.y, pf.x, sin(ang) * pf.y))
			row_c.append(cor)
			row_uv.append(Vector2(u_f, v_coord))
			row_uv2.append(Vector2(ao_v, det_v))
		pts.append(row_p)
		cors.append(row_c)
		uvs.append(row_uv)
		uv2s.append(row_uv2)

	var nrms: Array = _d_normais_grade(pts, false, true, true)
	if pts.size() >= 2:
		_d_emitir_grade(pts, nrms, cors, uvs, uv2s)

	if tem_polo_ini:
		var pf0: Vector2 = perfil[0] as Vector2
		var ao0: float = ao_vals[0] if ao_vals.size() > 0 else 0.75
		var det0: float = det_vals[0] if det_vals.size() > 0 else 0.25
		_d_leque(
			origem_pos + Vector3(0.0, pf0.x, 0.0), Vector3.DOWN, cor, Vector2(0.5, 0.0), Vector2(ao0, det0),
			pts[0] as Array, nrms[0] as Array, cors[0] as Array, uvs[0] as Array, uv2s[0] as Array,
			Vector3.DOWN
		)
	if tem_polo_fim:
		var pff: Vector2 = perfil[m - 1] as Vector2
		var aof: float = ao_vals[m - 1] if m - 1 < ao_vals.size() else 0.90
		var detf: float = det_vals[m - 1] if m - 1 < det_vals.size() else 0.20
		var ul: int = pts.size() - 1
		_d_leque(
			origem_pos + Vector3(0.0, pff.x, 0.0), Vector3.UP, cor, Vector2(0.5, 1.0), Vector2(aof, detf),
			pts[ul] as Array, nrms[ul] as Array, cors[ul] as Array, uvs[ul] as Array, uv2s[ul] as Array,
			Vector3.UP
		)

func _d_rebite(pos: Vector3, eixo_n: Vector3, raio: float, alt: float, cor: Color, segs: int = 6) -> void:
	var n_ax: Vector3 = eixo_n.normalized()
	var ref_v: Vector3 = Vector3.UP if absf(n_ax.y) < 0.88 else Vector3.RIGHT
	var u_ax: Vector3 = ref_v.cross(n_ax).normalized()
	var v_ax: Vector3 = n_ax.cross(u_ax).normalized()
	var aneis_r: PackedFloat32Array = PackedFloat32Array([raio * 1.04, raio * 0.72])
	var aneis_h: PackedFloat32Array = PackedFloat32Array([-0.002, alt * 0.74])
	var aneis_ao: PackedFloat32Array = PackedFloat32Array([0.46, 0.92])
	var aneis_det: PackedFloat32Array = PackedFloat32Array([0.90, 0.26])
	var pts: Array = []
	var nrms: Array = []
	var cors: Array = []
	var uvs: Array = []
	var uv2s: Array = []
	for k: int in range(2):
		var rk: float = aneis_r[k]
		var hk: float = aneis_h[k]
		var row_p: Array = []
		var row_n: Array = []
		var row_c: Array = []
		var row_uv: Array = []
		var row_uv2: Array = []
		var elev: float = 0.0 if k == 0 else 0.65
		for j: int in range(segs + 1):
			var u_f: float = float(j) / float(segs)
			var ang: float = TAU * u_f
			var dir_r: Vector3 = u_ax * cos(ang) + v_ax * sin(ang)
			row_p.append(pos + dir_r * rk + n_ax * hk)
			var n_loc: Vector3 = (dir_r * (1.0 - elev * 0.65) + n_ax * (0.28 + elev * 1.15)).normalized()
			row_n.append(n_loc)
			row_c.append(cor)
			row_uv.append(Vector2(u_f, elev))
			row_uv2.append(Vector2(aneis_ao[k], aneis_det[k]))
		pts.append(row_p)
		nrms.append(row_n)
		cors.append(row_c)
		uvs.append(row_uv)
		uv2s.append(row_uv2)
	_d_emitir_grade(pts, nrms, cors, uvs, uv2s)
	_d_leque(
		pos + n_ax * alt, n_ax, cor, Vector2(0.5, 1.0), Vector2(1.0, 0.10),
		pts[1] as Array, nrms[1] as Array, cors[1] as Array, uvs[1] as Array, uv2s[1] as Array,
		n_ax
	)

func _d_tubo_curvo(pontos: Array[Vector3], raios: PackedFloat32Array, segs: int,
		cor: Color, aos: PackedFloat32Array, dets: PackedFloat32Array, fechar_topo: bool = false) -> void:
	var m: int = pontos.size()
	if m < 2:
		return
	var tangs: Array[Vector3] = []
	for i: int in range(m):
		var t_v: Vector3
		if i == 0:
			t_v = pontos[1] - pontos[0]
		elif i == m - 1:
			t_v = pontos[m - 1] - pontos[m - 2]
		else:
			t_v = pontos[i + 1] - pontos[i - 1]
		tangs.append(t_v.normalized() if t_v.length_squared() > 1e-12 else Vector3.UP)

	var ref0: Vector3 = Vector3.UP if absf(tangs[0].y) < 0.90 else Vector3.RIGHT
	var nf: Vector3 = ref0.cross(tangs[0]).normalized()
	var bf: Vector3 = tangs[0].cross(nf).normalized()

	var pts: Array = []
	var centros: Array = []
	var cors: Array = []
	var uvs: Array = []
	var uv2s: Array = []

	for i: int in range(m):
		var ti: Vector3 = tangs[i]
		if i > 0:
			var proj: Vector3 = nf - ti * nf.dot(ti)
			if proj.length_squared() > 1e-10:
				nf = proj.normalized()
			bf = ti.cross(nf).normalized()
		var ri: float = raios[i]
		var aoi: float = aos[i] if i < aos.size() else 0.9
		var deti: float = dets[i] if i < dets.size() else 0.18
		var ui: float = float(i) / float(m - 1)
		var row_p: Array = []
		var row_c: Array = []
		var row_uv: Array = []
		var row_uv2: Array = []
		for j: int in range(segs + 1):
			var vf: float = float(j) / float(segs)
			var phi: float = TAU * vf
			var d_rad: Vector3 = nf * cos(phi) + bf * sin(phi)
			row_p.append(pontos[i] + d_rad * ri)
			row_c.append(cor)
			row_uv.append(Vector2(ui, vf))
			row_uv2.append(Vector2(aoi, deti))
		pts.append(row_p)
		centros.append(pontos[i])
		cors.append(row_c)
		uvs.append(row_uv)
		uv2s.append(row_uv2)

	var nrms: Array = _d_normais_grade(pts, false, true, false, centros)
	_d_emitir_grade(pts, nrms, cors, uvs, uv2s)

	if fechar_topo:
		var ul: int = m - 1
		var p_ap: Vector3 = pontos[ul] + tangs[ul] * maxf(0.005, raios[ul] * 1.25)
		var aof: float = aos[ul] if ul < aos.size() else 1.0
		var detf: float = dets[ul] if ul < dets.size() else 1.0
		_d_leque(
			p_ap, tangs[ul], cor, Vector2(1.0, 0.5), Vector2(aof, detf),
			pts[ul] as Array, nrms[ul] as Array, cors[ul] as Array, uvs[ul] as Array, uv2s[ul] as Array,
			tangs[ul]
		)

func _d_elo_corrente(pos: Vector3, rot_y: float, rx: float, ry: float, r_fio: float,
		segs_fio: int, cor: Color, segs_curva: int = 5) -> void:
	var h_ret: float = maxf(0.004, ry - rx)
	var b_rot: Basis = Basis(Vector3.UP, rot_y)
	var est_pos: Array[Vector3] = []
	var est_nin: Array[Vector3] = []
	var est_sin: PackedFloat32Array = PackedFloat32Array()

	for k: int in range(segs_curva + 1):
		var ang: float = PI * float(k) / float(segs_curva)
		est_pos.append(Vector3(cos(ang) * rx, h_ret + sin(ang) * rx, 0.0))
		est_nin.append(Vector3(cos(ang), sin(ang), 0.0))
		est_sin.append(absf(sin(ang)))
	for k: int in range(segs_curva + 1):
		var ang: float = PI + PI * float(k) / float(segs_curva)
		est_pos.append(Vector3(cos(ang) * rx, -h_ret + sin(ang) * rx, 0.0))
		est_nin.append(Vector3(cos(ang), sin(ang), 0.0))
		est_sin.append(absf(sin(ang)))
	est_pos.append(est_pos[0])
	est_nin.append(est_nin[0])
	est_sin.append(est_sin[0])

	var b_plano: Vector3 = Vector3(0.0, 0.0, -1.0)
	var pts: Array = []
	var nrms: Array = []
	var cors: Array = []
	var uvs: Array = []
	var uv2s: Array = []
	var n_est: int = est_pos.size()

	for i: int in range(n_est):
		var c_loc: Vector3 = est_pos[i]
		var n_in: Vector3 = est_nin[i]
		var curva_topo: float = est_sin[i]
		var u_f: float = float(i) / float(n_est - 1)
		var row_p: Array = []
		var row_n: Array = []
		var row_c: Array = []
		var row_uv: Array = []
		var row_uv2: Array = []
		for j: int in range(segs_fio + 1):
			var v_f: float = float(j) / float(segs_fio)
			var phi: float = TAU * v_f
			var c_phi: float = cos(phi)
			var s_phi: float = sin(phi)
			var n_loc: Vector3 = (n_in * c_phi + b_plano * s_phi).normalized()
			var p_loc: Vector3 = c_loc + n_loc * r_fio
			row_p.append(pos + b_rot * p_loc)
			row_n.append((b_rot * n_loc).normalized())
			row_c.append(cor)
			row_uv.append(Vector2(u_f * 2.0, v_f))
			var interno: float = clampf(-c_phi, 0.0, 1.0)
			var contato: float = interno * smoothstep(0.55, 0.98, curva_topo)
			var ao_v: float = lerpf(0.95, 0.50, contato) * lerpf(1.0, 0.84, interno * 0.6)
			var fer_v: float = lerpf(0.18, 0.84, contato)
			row_uv2.append(Vector2(ao_v, fer_v))
		pts.append(row_p)
		nrms.append(row_n)
		cors.append(row_c)
		uvs.append(row_uv)
		uv2s.append(row_uv2)

	_d_emitir_grade(pts, nrms, cors, uvs, uv2s)

# ==============================================================================
# 1. Lustre de ferro forjado e velas gastas
# ==============================================================================

func _construir_lustre(centro: Vector3) -> void:
	_rng_obra.seed = 4101

	var cor_aro: Color = _d_cor(COR_FERRO_BASE, MAT_FERRO, 1.0)
	var cor_batido: Color = _d_cor(COR_FERRO_BATIDO, MAT_FERRO, 1.02)
	var cor_esc: Color = _d_cor(COR_FERRO_ESC, MAT_FERRO, 1.0)
	var cor_cera: Color = _d_cor(COR_CERA_BASE, MAT_CERA, 1.0)
	var cor_gota: Color = _d_cor(COR_CERA_GOTA, MAT_CERA, 1.0)
	var cor_pavio: Color = _d_cor(COR_PAVIO, MAT_PAVIO, 1.0)

	const R_ARO: float = 1.12
	const RX_ARO: float = 0.068
	const RY_ARO: float = 0.072
	var y_aro: float = centro.y - RY_ARO
	var no_sup: Vector3 = centro + Y * 1.45

	var ang_emendas: PackedFloat32Array = PackedFloat32Array([
		deg_to_rad(22.5), deg_to_rad(90.0), deg_to_rad(157.5),
		deg_to_rad(202.5), deg_to_rad(270.0), deg_to_rad(337.5),
	])
	var ang_bracos: PackedFloat32Array = PackedFloat32Array([
		PI * 0.25, PI * 0.75, PI * 1.25, PI * 1.75,
	])

	var n_aro: int = 40
	var n_perf: int = 12
	var pts_aro: Array = []
	var cent_aro: Array = []
	var cors_aro: Array = []
	var uvs_aro: Array = []
	var uv2s_aro: Array = []

	for i: int in range(n_aro + 1):
		var u_f: float = float(i) / float(n_aro)
		var ang: float = TAU * u_f
		var dir_r: Vector3 = Vector3(cos(ang), 0.0, sin(ang))
		var forja_r: float = 0.0022 * sin(ang * 3.0 + 0.7) + 0.0014 * sin(ang * 7.0 - 1.1)
		var rx_loc: float = RX_ARO + 0.0016 * sin(ang * 5.0 + 0.4)
		var c_est: Vector3 = Vector3(centro.x + dir_r.x * (R_ARO + forja_r), y_aro, centro.z + dir_r.z * (R_ARO + forja_r))

		var prox_junta: float = 0.0
		for ae: float in ang_emendas:
			var da: float = absf(wrapf(ang - ae, -PI, PI))
			prox_junta = maxf(prox_junta, 1.0 - smoothstep(0.055, 0.16, da))
		for ab: float in ang_bracos:
			var dab: float = absf(wrapf(ang - ab, -PI, PI))
			prox_junta = maxf(prox_junta, 1.0 - smoothstep(0.065, 0.17, dab))

		var row_p: Array = []
		var row_c: Array = []
		var row_uv: Array = []
		var row_uv2: Array = []
		for j: int in range(n_perf + 1):
			var v_f: float = float(j) / float(n_perf)
			var phi: float = TAU * v_f
			var pf: Vector2 = _perfil_aro(phi, rx_loc, RY_ARO)
			row_p.append(c_est + dir_r * pf.x + Vector3.UP * pf.y)
			row_c.append(cor_aro)
			row_uv.append(Vector2(u_f * 8.0, v_f))
			var cima_f: float = clampf(0.55 + 0.45 * sin(phi), 0.0, 1.0)
			var ao_v: float = lerpf(0.62, 1.0, cima_f) * lerpf(1.0, 0.78, prox_junta)
			var fer_v: float = lerpf(0.14, 0.76, prox_junta)
			row_uv2.append(Vector2(ao_v, fer_v))
		pts_aro.append(row_p)
		cent_aro.append(c_est)
		cors_aro.append(row_c)
		uvs_aro.append(row_uv)
		uv2s_aro.append(row_uv2)

	var nrms_aro: Array = _d_normais_grade(pts_aro, true, true, false, cent_aro)
	_d_emitir_grade(pts_aro, nrms_aro, cors_aro, uvs_aro, uv2s_aro)

	for ae_i: int in range(ang_emendas.size()):
		var ae: float = ang_emendas[ae_i]
		_lustre_cinta_aro(centro, y_aro, R_ARO, RX_ARO, RY_ARO, ae, deg_to_rad(3.6), 0.0095, 0.0052, cor_batido)
		for sgn_a: float in [-1.0, 1.0]:
			var ar: float = ae + sgn_a * deg_to_rad(1.85)
			var dr: Vector3 = Vector3(cos(ar), 0.0, sin(ar))
			var base_c: Vector3 = Vector3(centro.x + dr.x * R_ARO, y_aro, centro.z + dr.z * R_ARO)
			_d_rebite(base_c + dr * (RX_ARO + 0.0085), dr, 0.014, 0.0095, cor_batido, 5)
			if ae_i == 2 or ae_i == 3:
				_d_rebite(base_c - dr * (RX_ARO + 0.0085), -dr, 0.014, 0.0095, cor_batido, 5)
			_d_rebite(base_c + Vector3.UP * (RY_ARO + 0.0042), Vector3.UP, 0.013, 0.0048, cor_batido, 5)

	for i: int in range(4):
		var ab: float = ang_bracos[i]
		var dir_b: Vector3 = Vector3(cos(ab), 0.0, sin(ab))
		var tang_b: Vector3 = Vector3(-sin(ab), 0.0, cos(ab))

		_lustre_cinta_aro(centro, y_aro, R_ARO, RX_ARO, RY_ARO, ab, deg_to_rad(4.8), 0.0105, 0.0052, cor_batido)
		for sgn_r: float in [-1.0, 1.0]:
			var ar_b: float = ab + sgn_r * deg_to_rad(2.15)
			var dr_b: Vector3 = Vector3(cos(ar_b), 0.0, sin(ar_b))
			var p_rev: Vector3 = Vector3(centro.x + dr_b.x * (R_ARO + RX_ARO + 0.0095), y_aro, centro.z + dr_b.z * (R_ARO + RX_ARO + 0.0095))
			_d_rebite(p_rev, dr_b, 0.015, 0.010, cor_batido, 5)

		_lustre_braco_radial(centro, dir_b, tang_b, cor_aro)
		_lustre_voluta(centro, dir_b, cor_esc)

		var p_orelha: Vector3 = Vector3(centro.x + dir_b.x * R_ARO, centro.y, centro.z + dir_b.z * R_ARO)
		_lustre_orelha_haste(p_orelha, dir_b, tang_b, cor_batido)

		var p_h0: Vector3 = p_orelha + Vector3.UP * 0.042
		var p_h1: Vector3 = no_sup + dir_b * 0.072 - Vector3.UP * 0.016
		_lustre_haste(p_h0, p_h1, dir_b, cor_aro)

	var perf_miolo: Array = [
		Vector2(-0.390, 0.0),
		Vector2(-0.362, 0.036),
		Vector2(-0.312, 0.054),
		Vector2(-0.272, 0.030),
		Vector2(-0.228, 0.112),
		Vector2(-0.180, 0.138),
		Vector2(-0.136, 0.196),
		Vector2(-0.100, 0.228),
		Vector2(-0.025, 0.228),
		Vector2(-0.002, 0.205),
		Vector2(0.002, 0.112),
		Vector2(0.008, 0.048),
		Vector2(0.010, 0.0),
	]
	var ao_miolo: PackedFloat32Array = PackedFloat32Array([0.65, 0.72, 0.80, 0.56, 0.68, 0.72, 0.78, 0.88, 0.94, 1.0, 1.0, 1.0, 1.0])
	var det_miolo: PackedFloat32Array = PackedFloat32Array([0.32, 0.25, 0.20, 0.65, 0.52, 0.45, 0.48, 0.55, 0.42, 0.22, 0.16, 0.25, 0.20])
	_d_torno_detalhe(centro, perf_miolo, 14, cor_aro, ao_miolo, det_miolo)
	for i: int in range(4):
		var am: float = float(i) * PI * 0.5
		var pm: Vector3 = centro + Vector3(cos(am) * 0.145, 0.001, sin(am) * 0.145)
		_d_rebite(pm, Vector3.UP, 0.013, 0.0048, cor_batido, 5)

	var perf_coroa: Array = [
		Vector2(-0.125, 0.0),
		Vector2(-0.095, 0.040),
		Vector2(-0.055, 0.072),
		Vector2(-0.032, 0.106),
		Vector2(0.025, 0.106),
		Vector2(0.062, 0.058),
		Vector2(0.102, 0.042),
		Vector2(0.114, 0.0),
	]
	var ao_coroa: PackedFloat32Array = PackedFloat32Array([0.65, 0.72, 0.70, 0.86, 0.90, 0.80, 0.68, 0.64])
	var det_coroa: PackedFloat32Array = PackedFloat32Array([0.35, 0.30, 0.62, 0.68, 0.50, 0.50, 0.70, 0.68])
	_d_torno_detalhe(no_sup, perf_coroa, 12, cor_batido, ao_coroa, det_coroa)
	_d_elo_corrente(no_sup + Vector3.UP * 0.155, PI * 0.5, 0.038, 0.056, 0.021, 6, cor_batido, 5)

	var y_teto_viga: float = ALTURA - 0.50
	var perf_anc: Array = [
		Vector2(-0.065, 0.0),
		Vector2(-0.052, 0.064),
		Vector2(-0.025, 0.115),
		Vector2(0.010, 0.138),
		Vector2(0.022, 0.138),
		Vector2(0.024, 0.0),
	]
	var ao_anc: PackedFloat32Array = PackedFloat32Array([0.60, 0.66, 0.74, 0.80, 0.75, 0.70])
	var det_anc: PackedFloat32Array = PackedFloat32Array([0.55, 0.58, 0.48, 0.42, 0.50, 0.50])
	_d_torno_detalhe(Vector3(centro.x, y_teto_viga, centro.z), perf_anc, 10, cor_esc, ao_anc, det_anc)
	_d_elo_corrente(Vector3(centro.x, y_teto_viga - 0.085, centro.z), 0.0, 0.042, 0.056, 0.022, 5, cor_esc, 4)

	var y_elo0: float = no_sup.y + 0.270
	var y_elo_fim: float = y_teto_viga - 0.198
	var n_elos: int = 24
	for k: int in range(n_elos):
		var t_e: float = float(k) / float(n_elos - 1)
		var cy: float = lerpf(y_elo0, y_elo_fim, t_e)
		var giro: float = float(k % 2) * PI * 0.5 + _rng_obra.randf_range(-0.06, 0.06)
		var segs_e: int = 6 if cy < 11.4 else 5
		var segs_c: int = 5 if cy < 11.4 else 4
		_d_elo_corrente(Vector3(centro.x, cy, centro.z), giro, 0.048, 0.110, 0.026, segs_e, cor_esc if k % 2 == 0 else cor_aro, segs_c)

	var h_velas: PackedFloat32Array = PackedFloat32Array([0.165, 0.105, 0.210, 0.145, 0.095, 0.180])
	var r_velas: PackedFloat32Array = PackedFloat32Array([0.047, 0.045, 0.049, 0.048, 0.044, 0.046])
	for i: int in range(6):
		var ac: float = TAU * float(i) / 6.0
		var p_prato: Vector3 = Vector3(centro.x + cos(ac) * R_ARO, centro.y, centro.z + sin(ac) * R_ARO)
		_lustre_prato_com_rebordo(p_prato, cor_batido)
		_lustre_vela_gasta(p_prato + Vector3.UP * 0.040, h_velas[i], r_velas[i], ac + 0.55, cor_cera, cor_gota, cor_pavio)

func _lustre_cinta_aro(centro: Vector3, y_aro: float, r_aro: float, rx: float, ry: float,
		ang_c: float, meia_ang: float, pad_lat: float, pad_topo: float, cor: Color) -> void:
	var u_est: PackedFloat32Array = PackedFloat32Array([-1.0, -0.78, 0.0, 0.78, 1.0])
	var esc_pad: PackedFloat32Array = PackedFloat32Array([-0.22, 0.90, 1.0, 0.90, -0.22])
	var n_perf: int = 12
	var pts: Array = []
	var cent: Array = []
	var cors: Array = []
	var uvs: Array = []
	var uv2s: Array = []

	for k: int in range(u_est.size()):
		var ang: float = ang_c + u_est[k] * meia_ang
		var dr: Vector3 = Vector3(cos(ang), 0.0, sin(ang))
		var c_est: Vector3 = Vector3(centro.x + dr.x * r_aro, y_aro, centro.z + dr.z * r_aro)
		var f_p: float = esc_pad[k]
		var borda_k: float = clampf(1.0 - maxf(f_p, 0.0), 0.0, 1.0)
		var row_p: Array = []
		var row_c: Array = []
		var row_uv: Array = []
		var row_uv2: Array = []
		for j: int in range(n_perf + 1):
			var v_f: float = float(j) / float(n_perf)
			var phi: float = TAU * v_f
			var topo_m: float = smoothstep(0.35, 0.90, sin(phi))
			var off_x: float = pad_lat * f_p
			var off_y: float = lerpf(pad_lat, pad_topo, topo_m) * f_p
			var pf: Vector2 = _perfil_aro(phi, rx + off_x, ry + off_y)
			row_p.append(c_est + dr * pf.x + Vector3.UP * pf.y)
			row_c.append(cor)
			row_uv.append(Vector2((u_est[k] + 1.0) * 0.5, v_f))
			var ao_v: float = lerpf(0.95, 0.52, borda_k) * lerpf(0.66, 1.0, clampf(0.55 + 0.45 * sin(phi), 0.0, 1.0))
			var fer_v: float = lerpf(0.30, 0.90, borda_k)
			row_uv2.append(Vector2(ao_v, fer_v))
		pts.append(row_p)
		cent.append(c_est)
		cors.append(row_c)
		uvs.append(row_uv)
		uv2s.append(row_uv2)

	var nrms: Array = _d_normais_grade(pts, false, true, false, cent)
	_d_emitir_grade(pts, nrms, cors, uvs, uv2s)

func _lustre_braco_radial(centro: Vector3, dir_b: Vector3, tang_b: Vector3, cor: Color) -> void:
	var est_r: PackedFloat32Array = PackedFloat32Array([0.160, 0.275, 0.620, 0.965, 1.070])
	var est_hw: PackedFloat32Array = PackedFloat32Array([0.068, 0.056, 0.041, 0.062, 0.082])
	var est_hh: PackedFloat32Array = PackedFloat32Array([0.056, 0.048, 0.039, 0.052, 0.063])
	var est_fer: PackedFloat32Array = PackedFloat32Array([0.74, 0.42, 0.14, 0.46, 0.80])
	var est_ao: PackedFloat32Array = PackedFloat32Array([0.62, 0.88, 0.98, 0.86, 0.60])
	var y_topo_b: float = centro.y - 0.002
	var n_perf: int = 8

	var pts: Array = []
	var cent: Array = []
	var cors: Array = []
	var uvs: Array = []
	var uv2s: Array = []

	for k: int in range(est_r.size()):
		var rk: float = est_r[k]
		var hw: float = est_hw[k]
		var hh: float = est_hh[k]
		var c_est: Vector3 = Vector3(centro.x + dir_b.x * rk, y_topo_b - hh, centro.z + dir_b.z * rk)
		var u_f: float = float(k) / float(est_r.size() - 1)
		var row_p: Array = []
		var row_c: Array = []
		var row_uv: Array = []
		var row_uv2: Array = []
		for j: int in range(n_perf + 1):
			var v_f: float = float(j) / float(n_perf)
			var phi: float = TAU * v_f
			var pf: Vector2 = _perfil_aro(phi, hw, hh)
			row_p.append(c_est + tang_b * pf.x + Vector3.UP * pf.y)
			row_c.append(cor)
			row_uv.append(Vector2(u_f * 2.5, v_f))
			var cima_f: float = clampf(0.55 + 0.45 * sin(phi), 0.0, 1.0)
			row_uv2.append(Vector2(est_ao[k] * lerpf(0.60, 1.0, cima_f), est_fer[k]))
		pts.append(row_p)
		cent.append(c_est)
		cors.append(row_c)
		uvs.append(row_uv)
		uv2s.append(row_uv2)

	var nrms: Array = _d_normais_grade(pts, false, true, false, cent)
	_d_emitir_grade(pts, nrms, cors, uvs, uv2s)

func _lustre_voluta(centro: Vector3, dir_b: Vector3, cor: Color) -> void:
	var pts: Array[Vector3] = []
	var raios: PackedFloat32Array = PackedFloat32Array()
	var aos: PackedFloat32Array = PackedFloat32Array()
	var dets: PackedFloat32Array = PackedFloat32Array()
	var coords: Array = [
		Vector2(0.115, -0.228),
		Vector2(0.240, -0.266),
		Vector2(0.390, -0.256),
		Vector2(0.530, -0.196),
		Vector2(0.640, -0.118),
		Vector2(0.710, -0.068),
	]
	for k: int in range(coords.size()):
		var v2: Vector2 = coords[k] as Vector2
		pts.append(centro + dir_b * v2.x + Vector3.UP * v2.y)
		var fim: float = 1.0 if (k == 0 or k == coords.size() - 1) else 0.0
		raios.append(0.020 if fim > 0.5 else 0.0155)
		aos.append(0.64 if fim > 0.5 else 0.84)
		dets.append(0.68 if fim > 0.5 else 0.22)
	_d_tubo_curvo(pts, raios, 6, cor, aos, dets, false)

func _lustre_orelha_haste(p_topo_aro: Vector3, dir_b: Vector3, tang_b: Vector3, cor: Color) -> void:
	var est_y: PackedFloat32Array = PackedFloat32Array([-0.005, 0.018, 0.044, 0.062])
	var est_dr: PackedFloat32Array = PackedFloat32Array([0.040, 0.036, 0.030, 0.021])
	var est_dt: PackedFloat32Array = PackedFloat32Array([0.036, 0.032, 0.027, 0.020])
	var est_ao: PackedFloat32Array = PackedFloat32Array([0.55, 0.84, 0.94, 0.98])
	var est_det: PackedFloat32Array = PackedFloat32Array([0.82, 0.48, 0.30, 0.24])
	var segs: int = 8
	var pts: Array = []
	var cent: Array = []
	var cors: Array = []
	var uvs: Array = []
	var uv2s: Array = []

	for k: int in range(est_y.size()):
		var c_est: Vector3 = p_topo_aro + Vector3.UP * est_y[k]
		var row_p: Array = []
		var row_c: Array = []
		var row_uv: Array = []
		var row_uv2: Array = []
		var uf: float = float(k) / float(est_y.size())
		for j: int in range(segs + 1):
			var vf: float = float(j) / float(segs)
			var phi: float = TAU * vf
			var pf: Vector2 = _perfil_aro(phi, est_dr[k], est_dt[k])
			row_p.append(c_est + dir_b * pf.x + tang_b * pf.y)
			row_c.append(cor)
			row_uv.append(Vector2(uf, vf))
			row_uv2.append(Vector2(est_ao[k], est_det[k]))
		pts.append(row_p)
		cent.append(c_est)
		cors.append(row_c)
		uvs.append(row_uv)
		uv2s.append(row_uv2)

	var nrms: Array = _d_normais_grade(pts, false, true, false, cent)
	_d_emitir_grade(pts, nrms, cors, uvs, uv2s)
	var ul: int = est_y.size() - 1
	_d_leque(
		p_topo_aro + Vector3.UP * 0.072, Vector3.UP, cor, Vector2(1.0, 0.5), Vector2(1.0, 0.20),
		pts[ul] as Array, nrms[ul] as Array, cors[ul] as Array, uvs[ul] as Array, uv2s[ul] as Array,
		Vector3.UP
	)

	var p_pino: Vector3 = p_topo_aro + Vector3.UP * 0.038
	_d_rebite(p_pino + tang_b * 0.025, tang_b, 0.012, 0.008, cor, 5)
	_d_rebite(p_pino - tang_b * 0.025, -tang_b, 0.012, 0.008, cor, 5)

func _lustre_haste(p0: Vector3, p1: Vector3, dir_b: Vector3, cor: Color) -> void:
	var ts: PackedFloat32Array = PackedFloat32Array([0.0, 0.060, 0.088, 0.115, 0.50, 0.880, 0.908, 0.935, 1.0])
	var rs: PackedFloat32Array = PackedFloat32Array([0.024, 0.021, 0.0265, 0.021, 0.021, 0.021, 0.0265, 0.021, 0.024])
	var aos: PackedFloat32Array = PackedFloat32Array([0.62, 0.86, 0.94, 0.92, 0.95, 0.92, 0.94, 0.84, 0.62])
	var dets: PackedFloat32Array = PackedFloat32Array([0.76, 0.32, 0.52, 0.18, 0.14, 0.18, 0.52, 0.36, 0.74])
	var pts: Array[Vector3] = []
	for k: int in range(ts.size()):
		var t: float = ts[k]
		var q: Vector3 = p0.lerp(p1, t)
		q += dir_b * (0.016 * sin(t * PI) * (1.0 - t))
		pts.append(q)
	_d_tubo_curvo(pts, rs, 8, cor, aos, dets, false)

func _lustre_prato_com_rebordo(p_centro_topo: Vector3, cor: Color) -> void:
	var perf: Array = [
		Vector2(-0.016, 0.068),
		Vector2(0.010, 0.052),
		Vector2(0.026, 0.044),
		Vector2(0.046, 0.126),
		Vector2(0.072, 0.132),
		Vector2(0.067, 0.114),
		Vector2(0.039, 0.062),
		Vector2(0.039, 0.0),
	]
	var ao_p: PackedFloat32Array = PackedFloat32Array([0.52, 0.70, 0.62, 0.84, 1.0, 0.82, 0.62, 0.58])
	var det_p: PackedFloat32Array = PackedFloat32Array([0.78, 0.52, 0.62, 0.30, 0.20, 0.54, 0.70, 0.75])
	_d_torno_detalhe(p_centro_topo, perf, 14, cor, ao_p, det_p)

static func _vela_raio_parede(raio: float, tf: float, th: float, fase: float) -> float:
	var saia: float = 1.0 + 0.14 * pow(clampf(1.0 - tf, 0.0, 1.0), 3.0)
	var topo_curva: float = 0.07 * pow(clampf((tf - 0.86) / 0.14, 0.0, 1.0), 2.0)
	var ond: float = 1.0 + 0.032 * sin(th * 3.0 + fase + tf * 2.4)
	return raio * (saia - topo_curva) * ond

func _lustre_vela_gasta(p_base: Vector3, alt: float, raio: float, fase: float,
		cor_cera: Color, cor_gota: Color, cor_pavio: Color) -> void:
	var segs_v: int = 12
	var pts_poca: Array = []
	var cors_poca: Array = []
	var uvs_poca: Array = []
	var uv2s_poca: Array = []
	var anel_poca: PackedFloat32Array = PackedFloat32Array([0.55, 1.0])
	var alt_poca: PackedFloat32Array = PackedFloat32Array([0.0095, 0.0018])
	for k: int in range(anel_poca.size()):
		var row_p: Array = []
		var row_c: Array = []
		var row_uv: Array = []
		var row_uv2: Array = []
		var fk: float = anel_poca[k]
		var yk: float = alt_poca[k]
		for j: int in range(segs_v + 1):
			var vf: float = float(j) / float(segs_v)
			var th: float = TAU * vf
			var r_ond: float = raio * (1.66 + 0.24 * sin(th * 2.0 + fase) + 0.14 * sin(th * 3.0 - fase * 1.4))
			r_ond = minf(r_ond, 0.098)
			row_p.append(p_base + Vector3(cos(th) * r_ond * fk, yk, sin(th) * r_ond * fk))
			row_c.append(cor_gota)
			row_uv.append(Vector2(vf, fk))
			row_uv2.append(Vector2(lerpf(0.76, 0.94, 1.0 - fk * 0.3), 0.92))
		pts_poca.append(row_p)
		cors_poca.append(row_c)
		uvs_poca.append(row_uv)
		uv2s_poca.append(row_uv2)
	var nrms_poca: Array = _d_normais_grade(pts_poca, false, true, false)
	_d_emitir_grade(pts_poca, nrms_poca, cors_poca, uvs_poca, uv2s_poca)
	_d_leque(
		p_base + Vector3(0.0, 0.011, 0.0), Vector3.UP, cor_gota, Vector2(0.5, 0.0), Vector2(0.80, 0.92),
		pts_poca[0] as Array, nrms_poca[0] as Array, cors_poca[0] as Array, uvs_poca[0] as Array, uv2s_poca[0] as Array,
		Vector3.UP
	)

	var amp1: float = clampf(alt * 0.11, 0.008, 0.019)
	var amp2: float = clampf(alt * 0.045, 0.003, 0.008)
	var h_min: float = alt - amp1 - amp2
	var y_cratera: float = maxf(0.022, h_min - clampf(alt * 0.13, 0.012, 0.020))

	var frac_h: PackedFloat32Array = PackedFloat32Array([0.0, 0.24, 0.64, 0.92, 1.0, 0.0, 0.0])
	var frac_r_int: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.82, 0.56, 0.28])
	var ao_v: PackedFloat32Array = PackedFloat32Array([0.74, 0.90, 0.98, 1.0, 0.98, 0.82, 0.68])
	var det_v: PackedFloat32Array = PackedFloat32Array([0.65, 0.18, 0.16, 0.55, 0.90, 0.96, 0.98])

	var pts_v: Array = []
	var cors_v: Array = []
	var uvs_v: Array = []
	var uv2s_v: Array = []

	for k: int in range(frac_h.size()):
		var row_p: Array = []
		var row_c: Array = []
		var row_uv: Array = []
		var row_uv2: Array = []
		var uk: float = float(k) / float(frac_h.size())
		for j: int in range(segs_v + 1):
			var vf: float = float(j) / float(segs_v)
			var th: float = TAU * vf
			var h_borda: float = alt + amp1 * sin(th + fase) + amp2 * sin(th * 2.0 - fase * 0.7)
			var yk: float
			var rk: float
			if k <= 3:
				var tf: float = frac_h[k]
				yk = h_borda * tf
				rk = _vela_raio_parede(raio, tf, th, fase)
			elif k == 4:
				yk = h_borda + 0.0025
				rk = raio * frac_r_int[k]
			elif k == 5:
				yk = lerpf(h_borda, y_cratera, 0.55)
				rk = raio * frac_r_int[k]
			else:
				yk = lerpf(h_borda, y_cratera, 0.90)
				rk = raio * frac_r_int[k]
			row_p.append(p_base + Vector3(cos(th) * rk, yk, sin(th) * rk))
			row_c.append(cor_cera if k < 4 else cor_gota)
			row_uv.append(Vector2(vf, uk))
			row_uv2.append(Vector2(ao_v[k], det_v[k]))
		pts_v.append(row_p)
		cors_v.append(row_c)
		uvs_v.append(row_uv)
		uv2s_v.append(row_uv2)

	var nrms_v: Array = _d_normais_grade(pts_v, false, true, true)
	_d_emitir_grade(pts_v, nrms_v, cors_v, uvs_v, uv2s_v)
	var ul_v: int = frac_h.size() - 1
	_d_leque(
		p_base + Vector3(0.0, y_cratera, 0.0), Vector3.UP, cor_gota, Vector2(0.5, 1.0), Vector2(0.62, 1.0),
		pts_v[ul_v] as Array, nrms_v[ul_v] as Array, cors_v[ul_v] as Array, uvs_v[ul_v] as Array, uv2s_v[ul_v] as Array,
		Vector3.UP
	)

	var ang_baixo: float = -PI * 0.5 - fase
	var offsets_g: PackedFloat32Array = PackedFloat32Array([-0.24, 0.34, 2.05])
	var quedas_g: PackedFloat32Array = PackedFloat32Array([0.82, 0.52, 0.66])
	for g_i: int in range(3):
		var ag: float = ang_baixo + offsets_g[g_i] + _rng_obra.randf_range(-0.14, 0.14)
		var h_b: float = alt + amp1 * sin(ag + fase) + amp2 * sin(ag * 2.0 - fase * 0.7)
		var comp_g: float = maxf(0.032, h_b * clampf(quedas_g[g_i] + _rng_obra.randf_range(-0.08, 0.08), 0.32, 0.90))
		var y_ini_g: float = h_b - 0.003
		var y_fim_g: float = maxf(0.008, y_ini_g - comp_g)
		var zig: float = _rng_obra.randf_range(-0.10, 0.10)
		var grossura: float = _rng_obra.randf_range(0.0080, 0.0112)
		_lustre_gota_cera(p_base, raio, fase, h_b, ag, y_ini_g, y_fim_g, zig, grossura, cor_gota)

	var dir_tombo: Vector3 = Vector3(cos(ang_baixo), 0.0, sin(ang_baixo))
	var dir_lado: Vector3 = Vector3(-dir_tombo.z, 0.0, dir_tombo.x)
	var h_pav: float = (alt - y_cratera) + _rng_obra.randf_range(0.022, 0.032)
	var p_pav0: Vector3 = p_base + Vector3.UP * (y_cratera - 0.002)
	var pts_pav: Array[Vector3] = [
		p_pav0,
		p_pav0 + Vector3.UP * (h_pav * 0.36) + dir_tombo * 0.003,
		p_pav0 + Vector3.UP * (h_pav * 0.72) + dir_tombo * 0.009 + dir_lado * 0.002,
		p_pav0 + Vector3.UP * (h_pav * 0.98) + dir_tombo * 0.017 + dir_lado * 0.004,
		p_pav0 + Vector3.UP * (h_pav * 0.91) + dir_tombo * 0.024 + dir_lado * 0.005,
	]
	var r_pav: PackedFloat32Array = PackedFloat32Array([0.0048, 0.0042, 0.0038, 0.0048, 0.0038])
	var ao_pav: PackedFloat32Array = PackedFloat32Array([0.75, 0.90, 0.95, 1.0, 1.0])
	var det_pav: PackedFloat32Array = PackedFloat32Array([0.0, 0.28, 0.62, 0.88, 1.0])
	_d_tubo_curvo(pts_pav, r_pav, 5, cor_pavio, ao_pav, det_pav, true)

func _lustre_gota_cera(p_base: Vector3, raio_vela: float, fase: float, h_borda: float,
		ang0: float, y_ini: float, y_fim: float, meandro: float, r_gota: float, cor: Color) -> void:
	var us: PackedFloat32Array = PackedFloat32Array([0.0, 0.36, 0.72, 0.90])
	var larg_f: PackedFloat32Array = PackedFloat32Array([0.58, 0.58, 0.84, 1.05])
	var sal_f: PackedFloat32Array = PackedFloat32Array([0.24, 0.50, 0.76, 0.96])
	var n_arco: int = 3
	var pts: Array = []
	var cent: Array = []
	var cors: Array = []
	var uvs: Array = []
	var uv2s: Array = []

	for k: int in range(us.size()):
		var u: float = us[k]
		var yk: float = lerpf(y_ini, y_fim, u)
		var ak: float = ang0 + meandro * sin(u * PI * 1.35)
		var dr: Vector3 = Vector3(cos(ak), 0.0, sin(ak))
		var dt: Vector3 = Vector3(-sin(ak), 0.0, cos(ak))
		var tf: float = clampf(yk / maxf(h_borda, 0.01), 0.0, 1.0)
		var r_base: float = _vela_raio_parede(raio_vela, tf, ak, fase) - 0.0025
		var c_est: Vector3 = p_base + Vector3(dr.x * r_base, yk, dr.z * r_base)
		var rw_k: float = r_gota * larg_f[k]
		var rs_k: float = r_gota * sal_f[k] + 0.0025
		var row_p: Array = []
		var row_c: Array = []
		var row_uv: Array = []
		var row_uv2: Array = []
		for j: int in range(n_arco + 1):
			var vf: float = float(j) / float(n_arco)
			var alpha: float = lerpf(-PI * 0.55, PI * 0.55, vf)
			var ca: float = cos(alpha)
			var sa: float = sin(alpha)
			row_p.append(c_est + dr * (ca * rs_k) + dt * (sa * rw_k))
			row_c.append(cor)
			row_uv.append(Vector2(u, vf))
			var borda_g: float = 1.0 - clampf(ca, 0.0, 1.0)
			row_uv2.append(Vector2(lerpf(1.0, 0.78, borda_g), 0.96))
		pts.append(row_p)
		cent.append(c_est)
		cors.append(row_c)
		uvs.append(row_uv)
		uv2s.append(row_uv2)

	var nrms: Array = _d_normais_grade(pts, false, false, false, cent)
	_d_emitir_grade(pts, nrms, cors, uvs, uv2s)

	var ak_f: float = ang0 + meandro * sin(PI * 1.35)
	var dr_f: Vector3 = Vector3(cos(ak_f), 0.0, sin(ak_f))
	var tf_f: float = clampf(y_fim / maxf(h_borda, 0.01), 0.0, 1.0)
	var r_f: float = _vela_raio_parede(raio_vela, tf_f, ak_f, fase) + 0.001
	var p_ponta: Vector3 = p_base + Vector3(dr_f.x * r_f, y_fim, dr_f.z * r_f)
	var n_ponta: Vector3 = (dr_f * 0.45 - Vector3.UP * 0.89).normalized()
	var ul_g: int = us.size() - 1
	_d_leque(
		p_ponta, n_ponta, cor, Vector2(1.0, 0.5), Vector2(0.86, 0.96),
		pts[ul_g] as Array, nrms[ul_g] as Array, cors[ul_g] as Array, uvs[ul_g] as Array, uv2s[ul_g] as Array,
		n_ponta
	)

# ==============================================================================
# 2. Vigas talhadas, topos com veio/fendas, cavilhas e pouso
# ==============================================================================

static func _parede_encontro_x(z_val: float, lado: float) -> Dictionary:
	var d_face: float = RAIO * cos(PI / float(SEGS)) - 0.024
	var melhor_abs: float = 99.0
	var melhor_x: float = lado * 4.8
	var melhor_n: Vector3 = Vector3(-lado, 0.0, 0.0)
	for i: int in range(SEGS):
		var ang_m: float = TAU * (float(i) + 1.0) / float(SEGS)
		var sx: float = sin(ang_m)
		var cz: float = cos(ang_m)
		if sx * lado <= 0.12:
			continue
		var x_hit: float = (d_face - z_val * cz) / sx
		if x_hit * lado > 0.0 and absf(x_hit) < melhor_abs:
			melhor_abs = absf(x_hit)
			melhor_x = x_hit
			melhor_n = Vector3(-sx, 0.0, -cz).normalized()
	return {"x": melhor_x, "n_in": melhor_n}

func _construir_vigas_e_pouso() -> void:
	_rng_obra.seed = 5207

	var cor_viga_a: Color = _d_cor(COR_VIGA_CLARA, MAT_MADEIRA, 1.0)
	var cor_viga_b: Color = _d_cor(COR_VIGA_ESC, MAT_MADEIRA, 1.0)
	var cor_tabua_topo: Color = _d_cor(COR_TOPO_VIGA_CLARO, MAT_TABUA_TOPO, 1.0)
	var cor_topo_viga: Color = _d_cor(COR_TOPO_CORTADO, MAT_TOPO_MADEIRA, 1.0)
	var cor_topo_tabua: Color = _d_cor(COR_TOPO_TABUA, MAT_TOPO_MADEIRA, 1.0)
	var cor_cav_esc: Color = _d_cor(COR_CAVILHA_ESC, MAT_MADEIRA, 1.0)
	var cor_cav_clara: Color = _d_cor(COR_CAVILHA_CLARA, MAT_MADEIRA, 1.0)

	# 1. Viga 1 (y_topo = 7,00, z = -0,15)
	_construir_viga_principal(7.00, -0.15, 0.38, 0.46, true, true, -5.15, 5.15,
		cor_viga_a, cor_tabua_topo, cor_topo_viga, cor_topo_tabua, cor_cav_esc, cor_cav_clara, 1.0)

	# 2. Viga 2 (y_topo = 9,00, z = -1,75)
	_construir_viga_principal(9.00, -1.75, 0.38, 0.46, true, true, -4.825, 4.825,
		cor_viga_b, cor_tabua_topo, cor_topo_viga, cor_topo_tabua, cor_cav_esc, cor_cav_clara, 2.0)

	# 3. Viga 3 (y_topo = 9,95, z = -2,10, topo livre em x = -1,375)
	_construir_viga_principal(9.95, -2.10, 0.32, 0.46, true, false, -4.725, -1.375,
		cor_viga_a, cor_tabua_topo, cor_topo_viga, cor_topo_tabua, cor_cav_esc, cor_cav_clara, 3.0)
	var p_m0: Vector3 = Vector3(-4.68, 9.04, -2.10)
	var p_m1: Vector3 = Vector3(-2.58, 9.73, -2.10)
	_d_trave_inclinada(p_m0, p_m1, 0.18, 0.18, cor_viga_b, 3.7)
	_d_cavilha(Vector3(-2.68, 9.74, -2.10 + 0.225), Vector3.BACK, 0.018, 0.016, cor_cav_clara)
	_d_cavilha(Vector3(-2.68, 9.74, -2.10 - 0.225), Vector3.FORWARD, 0.018, 0.016, cor_cav_clara)

	# 4. Viga 4 (y_topo = 10,996 -> 4 mm abaixo do pouso para zero z-fighting no encontro)
	_construir_viga_principal(10.996, -2.55, 0.38, 0.46, true, true, -4.525, 4.525,
		cor_viga_a, cor_tabua_topo, cor_topo_viga, cor_topo_tabua, cor_cav_esc, cor_cav_clara, 4.0)

	# 5. Patamar `pouso` perto do nicho (y_topo = 11,000).
	_construir_pouso(cor_viga_a, cor_viga_b, cor_tabua_topo, cor_topo_viga, cor_topo_tabua, cor_cav_esc, cor_cav_clara)

func _construir_viga_principal(y_topo: float, z_c: float, alt: float, larg: float,
		entra_esq: bool, entra_dir: bool, x_esq_ref: float, x_dir_ref: float,
		cor_corpo: Color, cor_tabua: Color, cor_topo_c: Color, cor_topo_t: Color,
		cor_cav_topo: Color, cor_cav_lat: Color, sem_v: float) -> void:
	var h_tabua: float = 0.044
	var h_corpo: float = alt - h_tabua
	var y_corpo_c: float = y_topo - h_tabua - h_corpo * 0.5
	var y_tabua_c: float = y_topo - h_tabua * 0.5

	var x_par_esq: float = x_esq_ref
	if entra_esq:
		var he: Dictionary = _parede_encontro_x(z_c, -1.0)
		x_par_esq = float(he["x"])

	var x_par_dir: float = x_dir_ref
	if entra_dir:
		var hd: Dictionary = _parede_encontro_x(z_c, 1.0)
		x_par_dir = float(hd["x"])

	# Corpo principal da viga talhada com irregularidade visivel de enxó.
	var x0_c: float = (x_par_esq - 0.16) if entra_esq else x_esq_ref
	var x1_c: float = (x_par_dir + 0.16) if entra_dir else x_dir_ref
	var comp_c: float = x1_c - x0_c
	var xm_c: float = (x0_c + x1_c) * 0.5
	var segs_c: int = clampi(int(round(comp_c / 0.52)), 7, 20)
	var xf_c: Transform3D = Transform3D(Basis.IDENTITY, Vector3(xm_c, y_corpo_c, z_c))
	_d_madeira_talhada(xf_c, comp_c, h_corpo, larg, segs_c, 0.034, 0.017,
		cor_corpo, cor_topo_c, not entra_esq, not entra_dir, true, false, sem_v * 11.3, not entra_dir)

	# Tabua superior clara gasta pelo uso (pranchas com juntas naturais, bordas irregulares e cavilhas).
	var x0_t: float = (x_par_esq + 0.015) if entra_esq else (x_esq_ref + 0.01)
	var x1_t: float = (x_par_dir - 0.015) if entra_dir else (x_dir_ref - 0.008)
	var comp_t_tot: float = x1_t - x0_t
	var n_pranchas: int = 3 if comp_t_tot > 6.0 else 2
	var juntas: PackedFloat32Array = PackedFloat32Array([x0_t])
	for p_i: int in range(1, n_pranchas):
		var frac: float = float(p_i) / float(n_pranchas)
		juntas.append(lerpf(x0_t, x1_t, frac) + _rng_obra.randf_range(-0.22, 0.22))
	juntas.append(x1_t)

	for p_i: int in range(n_pranchas):
		var px0: float = juntas[p_i] + (0.008 if p_i > 0 else 0.0)
		var px1: float = juntas[p_i + 1] - (0.008 if p_i < n_pranchas - 1 else 0.0)
		var pcomp: float = px1 - px0
		if pcomp < 0.25:
			continue
		var pxm: float = (px0 + px1) * 0.5
		var psegs: int = clampi(int(round(pcomp / 0.52)), 4, 9)
		var k_tom: float = _rng_obra.randf_range(0.94, 1.05)
		var tom_p: Color = Color(cor_tabua.r * k_tom, cor_tabua.g * k_tom, cor_tabua.b * k_tom, cor_tabua.a)
		var xf_t: Transform3D = Transform3D(Basis.IDENTITY, Vector3(pxm, y_tabua_c, z_c))
		_d_madeira_talhada(xf_t, pcomp, h_tabua, larg + 0.022, psegs, 0.013, 0.010,
			tom_p, cor_topo_t, true, true, false, true, sem_v * 23.7 + float(p_i) * 5.1, false)

		for x_cav: float in [px0 + 0.14, px1 - 0.14]:
			if x_cav > x0_t + 0.25 and x_cav < x1_t - 0.25:
				for sz: float in [-0.145, 0.145]:
					_d_cavilha(Vector3(x_cav, y_topo - 0.001, z_c + sz), Vector3.UP, 0.015, 0.0042, cor_cav_topo)

	var x_cavs_lat: PackedFloat32Array = PackedFloat32Array()
	if not entra_dir:
		x_cavs_lat.append(x1_c - 0.19)
		x_cavs_lat.append(x1_c - 0.42)
	var passo_cav: float = 2.45
	var xc_cur: float = x0_t + 0.85
	while xc_cur < x1_t - 0.65:
		x_cavs_lat.append(xc_cur)
		xc_cur += passo_cav
	for xcl: float in x_cavs_lat:
		var yc_lat: float = y_corpo_c + _rng_obra.randf_range(-0.04, 0.05)
		_d_cavilha(Vector3(xcl, yc_lat, z_c + larg * 0.5 - 0.004), Vector3.BACK, 0.018, 0.016, cor_cav_lat)
		_d_cavilha(Vector3(xcl + 0.04, yc_lat - 0.02, z_c - larg * 0.5 + 0.004), Vector3.FORWARD, 0.018, 0.016, cor_cav_lat)

func _construir_pouso(cor_viga_a: Color, cor_viga_b: Color, cor_tabua: Color,
		cor_topo_c: Color, cor_topo_t: Color, cor_cav_topo: Color, cor_cav_lat: Color) -> void:
	var b_p: Basis = Basis(Vector3.UP, ANG_NICHO)
	var xf_p: Transform3D = Transform3D(b_p, POS_POUSO)

	for lx: float in [-0.72, 0.72]:
		var xf_vig: Transform3D = xf_p * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(lx, -0.105, 0.06))
		_d_madeira_talhada(xf_vig, 1.84, 0.135, 0.155, 4, 0.020, 0.010,
			cor_viga_a, cor_topo_c, true, true, false, false, 61.0 + lx * 7.0, false)
	var xf_frente: Transform3D = xf_p * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.105, -0.76))
	_d_madeira_talhada(xf_frente, 1.94, 0.135, 0.145, 5, 0.020, 0.010,
		cor_viga_b, cor_topo_c, true, true, true, false, 73.2, false)
	var xf_meio: Transform3D = xf_p * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.105, 0.06))
	_d_madeira_talhada(xf_meio, 1.86, 0.125, 0.135, 4, 0.018, 0.008,
		cor_viga_a, cor_topo_c, true, true, false, false, 79.5, false)

	for lx: float in [-0.72, 0.72]:
		var pa: Vector3 = xf_p * Vector3(lx, -0.95, 0.88)
		var pb: Vector3 = xf_p * Vector3(lx, -0.13, -0.60)
		_d_trave_inclinada(pa, pb, 0.145, 0.16, cor_viga_b, 85.0 + lx * 9.0)
		var p_cav_m: Vector3 = xf_p * Vector3(lx + (0.075 if lx > 0.0 else -0.075), -0.12, -0.52)
		var n_cav_m: Vector3 = (b_p * Vector3.RIGHT) * (1.0 if lx > 0.0 else -1.0)
		_d_cavilha(p_cav_m, n_cav_m, 0.017, 0.015, cor_cav_lat)

	# Sete tabuas de larguras e comprimentos variados (feitas a mao, nao ripas identicas).
	var pesos_w: PackedFloat32Array = PackedFloat32Array([0.24, 0.21, 0.26, 0.22, 0.25, 0.20, 0.24])
	var soma_w: float = 0.0
	for pw: float in pesos_w:
		soma_w += pw
	var z_cur: float = -0.86
	var span_z: float = 1.72
	for ti: int in range(pesos_w.size()):
		var fatia: float = span_z * (pesos_w[ti] / soma_w)
		var zc_t: float = z_cur + fatia * 0.5
		z_cur += fatia
		var larg_t: float = fatia - 0.013
		var comp_t: float = 1.92 + _rng_obra.randf_range(-0.045, 0.045)
		var y_var: float = _rng_obra.randf_range(-0.0028, 0.0028)
		var h_t: float = 0.042
		var k_tab: float = _rng_obra.randf_range(0.90, 1.07)
		var tom_t: Color = Color(cor_tabua.r * k_tab, cor_tabua.g * k_tab, cor_tabua.b * k_tab, cor_tabua.a)
		var xf_tab: Transform3D = xf_p * Transform3D(Basis.IDENTITY, Vector3(_rng_obra.randf_range(-0.018, 0.018), -h_t * 0.5 + y_var, zc_t))
		_d_madeira_talhada(xf_tab, comp_t, h_t, larg_t, 5, 0.011, 0.008,
			tom_t, cor_topo_t, true, true, false, true, 101.0 + float(ti) * 7.3, false)
		for lx: float in [-0.72, 0.72]:
			var pc_t: Vector3 = xf_p * Vector3(lx + _rng_obra.randf_range(-0.02, 0.02), -0.001 + y_var, zc_t + _rng_obra.randf_range(-0.025, 0.025))
			_d_cavilha(pc_t, Vector3.UP, 0.014, 0.0040, cor_cav_topo)

func _d_madeira_talhada(xform: Transform3D, comp: float, alt: float, larg: float,
		n_seg_x: int, chanfro: float, wobble: float, cor_corpo: Color, cor_topo: Color,
		fechar_esq: bool, fechar_dir: bool, fenda_lados: bool, eh_tabua_topo: bool,
		semente: float, topo_heroi_dir: bool) -> void:
	var hx: float = comp * 0.5
	var hy: float = alt * 0.5
	var hz: float = larg * 0.5
	var ch: float = minf(chanfro, minf(hy, hz) * 0.44)

	var base_zy: Array[Vector2] = [
		Vector2(-hz + ch, -hy),
		Vector2(0.0, -hy),
		Vector2(hz - ch, -hy),
		Vector2(hz, -hy + ch),
		Vector2(hz, 0.0),
		Vector2(hz, hy - ch),
		Vector2(hz - ch, hy),
		Vector2(0.0, hy),
		Vector2(-hz + ch, hy),
		Vector2(-hz, hy - ch),
		Vector2(-hz, 0.0),
		Vector2(-hz, -hy + ch),
	]
	var eh_quina: PackedFloat32Array = PackedFloat32Array([1.0, 0.0, 1.0, 1.0, 0.0, 1.0, 1.0, 0.0, 1.0, 1.0, 0.0, 1.0])
	var perim_v: PackedFloat32Array = PackedFloat32Array([0.0])
	for j: int in range(12):
		var pa: Vector2 = base_zy[j]
		var pb: Vector2 = base_zy[(j + 1) % 12]
		perim_v.append(perim_v[j] + pa.distance_to(pb))

	var pts: Array = []
	var cent: Array = []
	var cors: Array = []
	var uvs: Array = []
	var uv2s: Array = []

	for i: int in range(n_seg_x + 1):
		var uf: float = float(i) / float(n_seg_x)
		var xl: float = lerpf(-hx, hx, uf)
		var arqueio_y: float = -sin(uf * PI) * wobble * (0.12 if eh_tabua_topo else 0.85)
		var c_loc: Vector3 = Vector3(xl, arqueio_y * 0.3, 0.0)
		var row_p: Array = []
		var row_c: Array = []
		var row_uv: Array = []
		var row_uv2: Array = []

		for j_raw: int in range(13):
			var j: int = j_raw % 12
			var p2: Vector2 = base_zy[j]
			var z_loc: float = p2.x
			var y_loc: float = p2.y

			var w1: float = sin(xl * 1.95 + semente + float(j) * 1.37)
			var w2: float = sin(xl * 4.90 - semente * 1.7 + float(j) * 2.41)
			var lasca: float = smoothstep(0.62, 0.98, sin(xl * 3.25 + semente * 0.7 + float(j) * 1.8))
			var entalhe: float = (w1 * 0.62 + w2 * 0.38) * wobble
			var eh_topo_j: bool = (j == 6 or j == 7 or j == 8)

			if eh_quina[j] > 0.5:
				z_loc += signf(z_loc) * (entalhe - lasca * wobble * 0.55)
				if eh_topo_j:
					# Topo caminhavel mantido dentro de +-3 mm da altura de colisao.
					y_loc += clampf(entalhe * 0.22, -0.0028, 0.0028)
				else:
					y_loc += entalhe * 1.05 + arqueio_y + lasca * wobble * 0.45
			else:
				if j == 1:
					y_loc += arqueio_y + entalhe * 0.55
				elif j == 7:
					y_loc += clampf(entalhe * 0.14, -0.002, 0.002)

			var prof_fenda: float = 0.0
			if fenda_lados and (j == 4 or j == 10):
				var f_onda: float = sin(xl * 1.35 + semente * 2.1 + float(j) * 0.9) + 0.55 * sin(xl * 3.1 - semente)
				prof_fenda = smoothstep(0.45, 1.25, f_onda)
				z_loc -= signf(z_loc) * prof_fenda * 0.015

			var p_w: Vector3 = xform * Vector3(xl, y_loc, z_loc)
			row_p.append(p_w)
			row_c.append(cor_corpo)
			row_uv.append(Vector2(xl + semente * 0.37, perim_v[j_raw]))

			var ao_v: float
			var det_v: float
			if eh_tabua_topo:
				var borda_x: float = minf(smoothstep(0.0, 0.08, uf), smoothstep(0.0, 0.08, 1.0 - uf))
				if j == 7:
					ao_v = lerpf(0.76, 1.0, borda_x)
					det_v = 1.0
				elif j == 6 or j == 8:
					ao_v = lerpf(0.70, 0.95, borda_x)
					det_v = 0.35
				elif j == 5 or j == 9:
					ao_v = 0.76
					det_v = 0.14
				else:
					ao_v = 0.56
					det_v = 0.08
			else:
				var cima_f: float = clampf((y_loc / maxf(hy, 0.01)) * 0.5 + 0.5, 0.0, 1.0)
				ao_v = lerpf(0.54, 0.96, cima_f) * lerpf(1.0, 0.28, prof_fenda)
				det_v = (0.85 + 0.15 * lasca) if eh_quina[j] > 0.5 else 0.16
			row_uv2.append(Vector2(ao_v, det_v))

		pts.append(row_p)
		cent.append(xform * c_loc)
		cors.append(row_c)
		uvs.append(row_uv)
		uv2s.append(row_uv2)

	var nrms: Array = _d_normais_grade(pts, false, true, false, cent)
	_d_emitir_grade(pts, nrms, cors, uvs, uv2s)

	if fechar_esq:
		_d_tampa_topo_madeira(xform, pts[0] as Array, Vector3(-hx, 0.0, 0.0), -xform.basis.x.normalized(), cor_topo, false)
	if fechar_dir:
		_d_tampa_topo_madeira(xform, pts[n_seg_x] as Array, Vector3(hx, 0.0, 0.0), xform.basis.x.normalized(), cor_topo, topo_heroi_dir)

func _d_tampa_topo_madeira(xform: Transform3D, anel_borda: Array, centro_loc: Vector3,
		n_fora: Vector3, cor_topo: Color, com_fendas_3d: bool) -> void:
	var inv_xf: Transform3D = xform.affine_inverse()
	var c_w: Vector3 = xform * centro_loc
	var n_pts: int = anel_borda.size()
	var r0_p: Array = []
	var r0_n: Array = []
	var r0_c: Array = []
	var r0_uv: Array = []
	var r0_uv2: Array = []
	var r1_p: Array = []
	var r1_n: Array = []
	var r1_c: Array = []
	var r1_uv: Array = []
	var r1_uv2: Array = []

	for j: int in range(n_pts):
		var pw: Vector3 = anel_borda[j] as Vector3
		var pl: Vector3 = inv_xf * pw
		var dz: float = pl.z
		var dy: float = pl.y
		var rebaixo: float = 0.0
		var ao_m: float = 0.88
		if com_fendas_3d and (j == 3 or j == 9):
			rebaixo = 0.015
			ao_m = 0.32
		var p_meio_w: Vector3 = c_w.lerp(pw, 0.54) - n_fora * rebaixo
		r0_p.append(pw)
		r0_n.append(n_fora)
		r0_c.append(cor_topo)
		r0_uv.append(Vector2(dz, dy))
		r0_uv2.append(Vector2(0.84, 0.70))

		r1_p.append(p_meio_w)
		r1_n.append(n_fora)
		r1_c.append(cor_topo)
		r1_uv.append(Vector2(dz * 0.54, dy * 0.54))
		r1_uv2.append(Vector2(ao_m, 0.25))

	_d_emitir_grade([r0_p, r1_p], [r0_n, r1_n], [r0_c, r1_c], [r0_uv, r1_uv], [r0_uv2, r1_uv2])
	var p_med_w: Vector3 = c_w - n_fora * (0.010 if com_fendas_3d else 0.002)
	_d_leque(
		p_med_w, n_fora, cor_topo, Vector2.ZERO, Vector2(0.56 if com_fendas_3d else 0.80, 0.15),
		r1_p, r1_n, r1_c, r1_uv, r1_uv2, n_fora
	)

func _d_trave_inclinada(pa: Vector3, pb: Vector3, larg: float, prof: float, cor: Color, semente: float) -> void:
	var d: Vector3 = pb - pa
	var comp: float = d.length()
	if comp < 0.05:
		return
	var ux: Vector3 = d / comp
	var ref_v: Vector3 = Vector3.UP if absf(ux.y) < 0.92 else Vector3.RIGHT
	var uz: Vector3 = ux.cross(ref_v).normalized()
	var uy: Vector3 = uz.cross(ux).normalized()
	var xf: Transform3D = Transform3D(Basis(ux, uy, uz), (pa + pb) * 0.5)
	_d_madeira_talhada(xf, comp, prof, larg, clampi(int(round(comp / 0.35)), 4, 8), 0.018, 0.009,
		cor, cor, false, false, false, false, semente, false)

func _d_cavilha(pos: Vector3, eixo: Vector3, raio: float, saliencia: float, cor: Color) -> void:
	var n_ax: Vector3 = eixo.normalized()
	var ref_v: Vector3 = Vector3.UP if absf(n_ax.y) < 0.88 else Vector3.RIGHT
	var u_ax: Vector3 = ref_v.cross(n_ax).normalized()
	var v_ax: Vector3 = n_ax.cross(u_ax).normalized()
	var segs: int = 5
	var h_base: float = -0.005
	var h_ombro: float = saliencia * 0.72
	var pts: Array = []
	var nrms: Array = []
	var cors: Array = []
	var uvs: Array = []
	var uv2s: Array = []
	for k: int in range(2):
		var rk: float = raio if k == 0 else (raio * 0.82)
		var hk: float = h_base if k == 0 else h_ombro
		var row_p: Array = []
		var row_n: Array = []
		var row_c: Array = []
		var row_uv: Array = []
		var row_uv2: Array = []
		for j: int in range(segs + 1):
			var vf: float = float(j) / float(segs)
			var ang: float = TAU * vf
			var dr: Vector3 = u_ax * cos(ang) + v_ax * sin(ang)
			row_p.append(pos + dr * rk + n_ax * hk)
			row_n.append((dr * (0.95 if k == 0 else 0.72) + n_ax * (0.15 if k == 0 else 0.68)).normalized())
			row_c.append(cor)
			row_uv.append(Vector2(float(k) * 0.08, vf * 0.12))
			row_uv2.append(Vector2(0.45 if k == 0 else 0.92, 0.25 if k == 0 else 0.78))
		pts.append(row_p)
		nrms.append(row_n)
		cors.append(row_c)
		uvs.append(row_uv)
		uv2s.append(row_uv2)
	_d_emitir_grade(pts, nrms, cors, uvs, uv2s)
	_d_leque(
		pos + n_ax * saliencia, n_ax, cor, Vector2(0.12, 0.06), Vector2(0.98, 0.85),
		pts[1] as Array, nrms[1] as Array, cors[1] as Array, uvs[1] as Array, uv2s[1] as Array,
		n_ax
	)

# ==============================================================================
# 3. Cordas de fibra torcida, nos reais 3D, amarracoes na viga e ponta desfiada
# ==============================================================================

func _construir_cordas() -> void:
	_rng_obra.seed = 6311
	var cor_c: Color = _d_cor(COR_CORDA_BASE, MAT_CORDA, 1.0)
	var cor_n: Color = _d_cor(COR_CORDA_NO, MAT_CORDA, 1.0)

	# Corda 1: amarrada na viga 1 (y=7,00, z=-0,15), pende em (-3,45, y, 0,12) de 6,96 ate 5,75.
	_construir_corda_completa(
		Vector3(-3.45, 5.75, 0.12), 6.94,
		Vector3(-3.45, 7.00, -0.15), 0.38, 0.46, 3, cor_c, cor_n, 1.3
	)
	# Corda 2: amarrada na viga 2 (y=9,00, z=-1,75), pende em (1,45, y, -1,42) de 8,94 ate 7,12.
	_construir_corda_completa(
		Vector3(1.45, 7.12, -1.42), 8.94,
		Vector3(1.45, 9.00, -1.75), 0.38, 0.46, 5, cor_c, cor_n, 2.7
	)
	# Corda 3: amarrada na viga 4 (y=10,996, z=-2,55), pende por baixo em (-2,75, y, -2,55) de 10,60 ate 9,65.
	_construir_corda_completa(
		Vector3(-2.75, 9.65, -2.55), 10.62,
		Vector3(-2.75, 10.996, -2.55), 0.38, 0.46, 3, cor_c, cor_n, 4.1
	)

func _construir_corda_completa(p_base: Vector3, y_topo_cabo: float,
		p_viga_topo: Vector3, alt_viga: float, larg_viga: float,
		n_nos: int, cor_c: Color, cor_n: Color, semente: float) -> void:
	# 1. Amarracao em 3 voltas de corda torcida abracando a viga (sem balde no topo!).
	_d_amarracao_viga(p_viga_topo, alt_viga, larg_viga, p_base, y_topo_cabo, cor_c, cor_n, semente)

	# 2. Posicoes dos nos reais ao longo da corda.
	var h_tot: float = y_topo_cabo - p_base.y
	var y_nos: PackedFloat32Array = PackedFloat32Array()
	for k: int in range(n_nos):
		var frac: float = (float(k) + 0.5) / float(n_nos)
		y_nos.append(p_base.y + frac * h_tot)

	# 3. Cabo vertical de 3 pernas torcidas (9 lados = 3 exatos por perna) com leve balanco natural.
	var n_est: int = clampi(int(round(h_tot * 14.0)), 14, 26)
	var pts_cabo: Array[Vector3] = []
	var raios_cabo: PackedFloat32Array = PackedFloat32Array()
	var aos_cabo: PackedFloat32Array = PackedFloat32Array()
	var dets_cabo: PackedFloat32Array = PackedFloat32Array()

	for i: int in range(n_est + 1):
		var uf: float = float(i) / float(n_est)
		var yi: float = lerpf(p_base.y, y_topo_cabo, uf)
		var bal_x: float = sin(uf * PI) * 0.011 * sin(uf * PI * 1.6 + semente)
		var bal_z: float = sin(uf * PI) * 0.009 * cos(uf * PI * 1.4 - semente)
		var puxa_viga: float = smoothstep(0.84, 1.0, uf)
		var z_alvo_viga: float = p_viga_topo.z + clampf(p_base.z - p_viga_topo.z, -larg_viga * 0.52, larg_viga * 0.52)
		var zi: float = lerpf(p_base.z + bal_z, z_alvo_viga, puxa_viga * 0.65)
		pts_cabo.append(Vector3(p_base.x + bal_x, yi, zi))

		var prox_no: float = 0.0
		for yn: float in y_nos:
			prox_no = maxf(prox_no, 1.0 - smoothstep(0.03, 0.11, absf(yi - yn)))
		var r_i: float = 0.056 * lerpf(1.0, 0.84, prox_no)
		raios_cabo.append(r_i)
		aos_cabo.append(lerpf(0.96, 0.54, prox_no))
		dets_cabo.append(0.15 if uf > 0.08 else lerpf(0.55, 0.15, uf / 0.08))

	_d_corda_torcida(pts_cabo, raios_cabo, 9, 0.23, cor_c, aos_cabo, dets_cabo, false)

	# 4. Nos reais esculpidos em 3D (duas lacadas diagonais entrelacadas por no).
	for k: int in range(n_nos):
		var yn: float = y_nos[k]
		var uf_n: float = clampf((yn - p_base.y) / maxf(h_tot, 0.01), 0.0, 1.0)
		var bx: float = sin(uf_n * PI) * 0.011 * sin(uf_n * PI * 1.6 + semente)
		var bz: float = sin(uf_n * PI) * 0.009 * cos(uf_n * PI * 1.4 - semente)
		var giro_no: float = semente * 1.7 + float(k) * 2.05
		_d_no_corda(Vector3(p_base.x + bx, yn, p_base.z + bz), giro_no, cor_n)

	# 5. Ponta inferior desfiada (mechas soltas abrindo abaixo do ultimo aperto).
	_d_ponta_desfiada(p_base, cor_c, cor_n, semente)

func _d_corda_torcida(pontos: Array[Vector3], raios: PackedFloat32Array, segs_rad: int,
		passo_torcao: float, cor: Color, aos: PackedFloat32Array, dets: PackedFloat32Array,
		fechar_fim: bool = false, escala_y_topo: float = 1.0) -> void:
	var m: int = pontos.size()
	if m < 2:
		return
	var tangs: Array[Vector3] = []
	var dists: PackedFloat32Array = PackedFloat32Array([0.0])
	for i: int in range(m):
		if i > 0:
			dists.append(dists[i - 1] + pontos[i].distance_to(pontos[i - 1]))
		var tv: Vector3
		if i == 0:
			tv = pontos[1] - pontos[0]
		elif i == m - 1:
			tv = pontos[m - 1] - pontos[m - 2]
		else:
			tv = pontos[i + 1] - pontos[i - 1]
		tangs.append(tv.normalized() if tv.length_squared() > 1e-12 else Vector3.UP)

	var ref0: Vector3 = Vector3.UP if absf(tangs[0].y) < 0.90 else Vector3.RIGHT
	var nf: Vector3 = ref0.cross(tangs[0]).normalized()
	var bf: Vector3 = tangs[0].cross(nf).normalized()

	var pts: Array = []
	var centros: Array = []
	var cors: Array = []
	var uvs: Array = []
	var uv2s: Array = []
	var freq_s: float = TAU / maxf(passo_torcao, 0.04)

	for i: int in range(m):
		var ti: Vector3 = tangs[i]
		if i > 0:
			var proj: Vector3 = nf - ti * nf.dot(ti)
			if proj.length_squared() > 1e-10:
				nf = proj.normalized()
			bf = ti.cross(nf).normalized()
		var ri: float = raios[i]
		var aoi: float = aos[i] if i < aos.size() else 0.94
		var deti: float = dets[i] if i < dets.size() else 0.12
		var si: float = dists[i]
		var row_p: Array = []
		var row_c: Array = []
		var row_uv: Array = []
		var row_uv2: Array = []
		for j: int in range(segs_rad + 1):
			var vf: float = float(j) / float(segs_rad)
			var phi: float = TAU * vf
			var psi: float = 3.0 * phi + si * freq_s
			var lobo: float = pow(0.5 + 0.5 * cos(psi), 0.72)
			var r_loc: float = ri * (0.83 + 0.23 * lobo)
			var off: Vector3 = (nf * cos(phi) + bf * sin(phi)) * r_loc
			if escala_y_topo < 0.99 and off.y > 0.0:
				off.y *= escala_y_topo
			row_p.append(pontos[i] + off)
			row_c.append(cor)
			row_uv.append(Vector2(si * 2.2, (psi / TAU) * 1.4))
			row_uv2.append(Vector2(aoi * lerpf(0.46, 1.0, lobo), deti))
		pts.append(row_p)
		centros.append(pontos[i])
		cors.append(row_c)
		uvs.append(row_uv)
		uv2s.append(row_uv2)

	var nrms: Array = _d_normais_grade(pts, false, true, false, centros)
	_d_emitir_grade(pts, nrms, cors, uvs, uv2s)

	if fechar_fim:
		var ul: int = m - 1
		var p_ap: Vector3 = pontos[ul] + tangs[ul] * maxf(0.010, raios[ul] * 1.5)
		var aof: float = aos[ul] if ul < aos.size() else 0.9
		var detf: float = dets[ul] if ul < dets.size() else 0.95
		_d_leque(
			p_ap, tangs[ul], cor, Vector2(dists[ul] * 2.2 + 0.2, 0.5), Vector2(aof, detf),
			pts[ul] as Array, nrms[ul] as Array, cors[ul] as Array, uvs[ul] as Array, uv2s[ul] as Array,
			tangs[ul]
		)

func _d_no_corda(pos: Vector3, rot_y: float, cor: Color) -> void:
	# No de escalada/marinheiro real: duas lacadas torcidas diagonais que se cruzam e entram no cabo.
	var b_rot: Basis = Basis(Vector3.UP, rot_y)

	# Lacada A: volta principal inclinada (+28 deg), entrando no centro do cabo nas duas pontas.
	var pts_a: Array[Vector3] = []
	var rs_a: PackedFloat32Array = PackedFloat32Array()
	var aos_a: PackedFloat32Array = PackedFloat32Array()
	var dets_a: PackedFloat32Array = PackedFloat32Array()
	var n_a: int = 10
	for i: int in range(n_a + 1):
		var t: float = float(i) / float(n_a)
		var ang: float = lerpf(-0.18 * PI, 1.88 * PI, t)
		var entr: float = sin(t * PI)
		var r_loop: float = lerpf(0.022, 0.072 + 0.012 * sin(ang + 0.5), pow(entr, 0.45))
		var y_loc: float = lerpf(-0.078, 0.068, t) + 0.036 * sin(ang)
		var p_loc: Vector3 = Vector3(cos(ang) * r_loop, y_loc, sin(ang) * r_loop)
		pts_a.append(pos + b_rot * p_loc)
		rs_a.append(lerpf(0.032, 0.044, pow(entr, 0.35)))
		aos_a.append(lerpf(0.55, 0.96, pow(entr, 0.40)))
		dets_a.append(0.14)
	_d_corda_torcida(pts_a, rs_a, 6, 0.16, cor, aos_a, dets_a, false)

	var b_rot2: Basis = Basis(Vector3.UP, rot_y + 2.35)
	var pts_b: Array[Vector3] = []
	var rs_b: PackedFloat32Array = PackedFloat32Array()
	var aos_b: PackedFloat32Array = PackedFloat32Array()
	var dets_b: PackedFloat32Array = PackedFloat32Array()
	var n_b: int = 10
	for i: int in range(n_b + 1):
		var t: float = float(i) / float(n_b)
		var ang: float = lerpf(0.05 * PI, 1.62 * PI, t)
		var entr: float = sin(t * PI)
		var r_loop: float = lerpf(0.018, 0.080 + 0.010 * cos(ang), pow(entr, 0.45))
		var y_loc: float = lerpf(0.074, -0.072, t) - 0.032 * sin(ang)
		var p_loc: Vector3 = Vector3(cos(ang) * r_loop, y_loc, sin(ang) * r_loop)
		pts_b.append(pos + b_rot2 * p_loc)
		rs_b.append(lerpf(0.030, 0.042, pow(entr, 0.35)))
		aos_b.append(lerpf(0.52, 0.96, pow(entr, 0.40)))
		dets_b.append(0.16)
	_d_corda_torcida(pts_b, rs_b, 6, 0.15, cor, aos_b, dets_b, false)

func _d_amarracao_viga(p_viga_topo: Vector3, alt_viga: float, larg_viga: float,
		p_base: Vector3, y_topo_cabo: float, cor_c: Color, cor_n: Color, semente: float) -> void:
	# Tres voltas de corda torcida amarradas a mao abracando a viga (topo <= +1,2 cm).
	var hz: float = larg_viga * 0.5 + 0.022
	var y_top: float = p_viga_topo.y + 0.002
	var y_bot: float = p_viga_topo.y - alt_viga - 0.014
	var yc_v: float = (y_top + y_bot) * 0.5
	var hy_v: float = (y_top - y_bot) * 0.5

	for volta_i: int in range(3):
		var dx_v: float = (float(volta_i) - 1.0) * 0.050 + (0.008 if volta_i == 1 else -0.004)
		var incl: float = -0.018 if volta_i == 0 else (0.022 if volta_i == 1 else -0.012)
		var pts_v: Array[Vector3] = []
		var rs_v: PackedFloat32Array = PackedFloat32Array()
		var aos_v: PackedFloat32Array = PackedFloat32Array()
		var dets_v: PackedFloat32Array = PackedFloat32Array()
		var n_seg: int = 14
		for k: int in range(n_seg + 1):
			var th: float = TAU * float(k) / float(n_seg)
			var cp: float = cos(th)
			var sp: float = sin(th)
			var pz: float = signf(cp) * pow(absf(cp), 0.42) * hz
			var py: float = signf(sp) * pow(absf(sp), 0.42) * hy_v
			var px: float = p_viga_topo.x + dx_v + incl * cp + 0.012 * sin(th * 2.0 + semente)
			pts_v.append(Vector3(px, yc_v + py, p_viga_topo.z + pz))
			rs_v.append(0.023 if sp > 0.55 else 0.027)
			aos_v.append(0.84 if sp < -0.4 else 0.96)
			dets_v.append(0.14)
		_d_corda_torcida(pts_v, rs_v, 5, 0.16, cor_c if volta_i != 1 else cor_n, aos_v, dets_v, false, 0.42)

	var z_saida: float = p_viga_topo.z + clampf(p_base.z - p_viga_topo.z, -larg_viga * 0.52, larg_viga * 0.52)
	var p_engate: Vector3 = Vector3(p_base.x, y_topo_cabo - 0.02, lerpf(p_base.z, z_saida, 0.5))
	_d_no_corda(p_engate, semente + 0.8, cor_n)

func _d_ponta_desfiada(p_base: Vector3, cor_c: Color, cor_n: Color, semente: float) -> void:
	var pts_col: Array[Vector3] = []
	var rs_col: PackedFloat32Array = PackedFloat32Array()
	var aos_col: PackedFloat32Array = PackedFloat32Array()
	var dets_col: PackedFloat32Array = PackedFloat32Array()
	for k: int in range(11):
		var a: float = TAU * float(k) / 10.0
		pts_col.append(p_base + Vector3(cos(a) * 0.056, 0.022 + 0.008 * sin(a * 2.0), sin(a) * 0.056))
		rs_col.append(0.020)
		aos_col.append(0.82)
		dets_col.append(0.28)
	_d_corda_torcida(pts_col, rs_col, 5, 0.12, cor_n, aos_col, dets_col, false)

	var n_mechas: int = 6
	for m_i: int in range(n_mechas):
		var ang_m: float = TAU * float(m_i) / float(n_mechas) + _rng_obra.randf_range(-0.24, 0.24)
		var comp_m: float = _rng_obra.randf_range(0.16, 0.26)
		var abre_m: float = _rng_obra.randf_range(0.052, 0.102)
		var dir_m: Vector3 = Vector3(cos(ang_m), 0.0, sin(ang_m))
		var tang_m: Vector3 = Vector3(-dir_m.z, 0.0, dir_m.x)
		var curva_lat: float = _rng_obra.randf_range(-0.028, 0.028)
		var pts_m: Array[Vector3] = []
		var rs_m: PackedFloat32Array = PackedFloat32Array()
		var aos_m: PackedFloat32Array = PackedFloat32Array()
		var dets_m: PackedFloat32Array = PackedFloat32Array()
		for k: int in range(4):
			var u: float = float(k) / 3.0
			var r_rad: float = lerpf(0.018, abre_m, pow(u, 0.85))
			var p_m: Vector3 = p_base + Vector3.UP * (0.02 - comp_m * u) + dir_m * r_rad + tang_m * (curva_lat * sin(u * PI))
			pts_m.append(p_m)
			rs_m.append(lerpf(0.017, 0.006, u))
			aos_m.append(lerpf(0.62, 0.98, u))
			dets_m.append(lerpf(0.30, 1.0, u))
		_d_corda_torcida(pts_m, rs_m, 4, 0.09, cor_c if m_i % 2 == 0 else cor_n, aos_m, dets_m, true)

# ==============================================================================
# 4. Panos ocre com espessura, dobra sobre a viga e bainha rasgada
# ==============================================================================

func _construir_panos_ocre() -> void:
	_rng_obra.seed = 7423
	# 3 panos ocre marcando os apoios do caminho (afastados das amarracoes das cordas para zero recorte).
	_d_pano_ocre(Vector3(-3.08, 7.00, -0.15), 0.48, 0.92, 0.24, 0.06, 1.2)
	_d_pano_ocre(Vector3(1.10, 9.00, -1.75), 0.46, 0.96, 0.24, -0.05, 2.9)
	_d_pano_ocre(Vector3(1.95, 10.996, -2.55), 0.50, 1.04, 0.26, 0.05, 4.7)

func _d_pano_ocre(p_topo: Vector3, larg: float, queda_frente: float, queda_tras: float,
		ang_y: float, semente: float) -> void:
	var xf: Transform3D = Transform3D(Basis(Vector3.UP, ang_y), p_topo)
	var cor_p: Color = _d_cor(COR_PANO_BASE, MAT_PANO, 1.0)
	var n_u: int = 8   # 9 colunas na largura
	var n_s: int = 13  # 14 linhas ao longo da dobra (caida traseira -> topo -> caida frontal)

	var rasgo_f: PackedFloat32Array = PackedFloat32Array()
	var rasgo_t: PackedFloat32Array = PackedFloat32Array()
	var pad_f: PackedFloat32Array = PackedFloat32Array([0.82, 0.98, 0.56, 0.86, 1.05, 0.62, 0.84, 0.95, 0.68])
	var pad_t: PackedFloat32Array = PackedFloat32Array([0.88, 1.02, 0.72, 0.94, 0.66, 0.98, 0.80, 0.92, 0.76])
	var shift_r: int = int(floor(semente * 2.0)) % 9
	for c: int in range(n_u + 1):
		var idx_r: int = (c + shift_r) % 9
		rasgo_f.append(pad_f[idx_r] * queda_frente)
		rasgo_t.append(pad_t[(idx_r + 3) % 9] * queda_tras)

	var z_borda: float = 0.260
	var mid_pts: Array = []
	var uvs_base: Array = []
	var uv2s_base: Array = []
	var esps: PackedFloat32Array = PackedFloat32Array()

	for r: int in range(n_s + 1):
		var row_p: Array = []
		var row_uv: Array = []
		var row_uv2: Array = []
		var esp_r: float = 0.013
		if r == 0 or r == n_s:
			esp_r = 0.0085
		elif r == 1 or r == n_s - 1:
			esp_r = 0.0105
		esps.append(esp_r)

		for c: int in range(n_u + 1):
			var uc: float = float(c) / float(n_u)
			var u_sym: float = uc * 2.0 - 1.0
			var lx: float = u_sym * (larg * 0.5)
			var ly: float
			var lz: float
			var bainha_m: float = 0.0
			var prega_ao: float = 1.0
			var v_coord: float = float(r) / float(n_s)

			if r <= 2:
				var ft: float = 1.0 - float(r) / 2.0
				var prega_t: float = sin(u_sym * 4.5 + semente) * 0.014 * ft
				ly = -lerpf(0.028, rasgo_t[c], ft)
				lz = -(z_borda + 0.016 + 0.022 * ft * ft) + prega_t
				lx = lx * (1.0 - 0.07 * ft)
				bainha_m = smoothstep(0.55, 1.0, ft)
				prega_ao = 0.80 + 0.16 * cos(u_sym * 4.5 + semente)
			elif r == 3:
				ly = 0.005
				lz = -(z_borda + 0.005)
				prega_ao = 0.92
			elif r <= 5:
				var ts_top: float = float(r - 4)
				lz = lerpf(-0.18, 0.18, ts_top)
				var ruga: float = 0.0022 * sin(u_sym * 5.0 + ts_top * 2.4 + semente)
				ly = 0.0115 + ruga
				prega_ao = 0.96
			elif r == 6:
				ly = 0.005
				lz = z_borda + 0.005
				prega_ao = 0.94
			else:
				var ff: float = float(r - 7) / float(n_s - 7)
				var prega1: float = sin(u_sym * 4.8 + semente + ff * 0.6)
				var prega2: float = sin(u_sym * 9.0 - semente * 1.3 - ff * 0.8)
				var dz_p: float = (0.028 * prega1 + 0.013 * prega2) * smoothstep(0.0, 0.35, ff)
				ly = -lerpf(0.042, rasgo_f[c], ff)
				lz = z_borda + 0.018 + 0.072 * ff * ff + dz_p
				lx = lx * (1.0 - 0.13 * ff) + 0.032 * ff * sin(semente + ff * 1.2)
				bainha_m = smoothstep(0.62, 1.0, ff)
				prega_ao = lerpf(0.95, 0.62 + 0.38 * clampf(0.5 + 0.5 * prega1, 0.0, 1.0), smoothstep(0.0, 0.35, ff))

			row_p.append(xf * Vector3(lx, ly, lz))
			row_uv.append(Vector2(uc * larg, v_coord * (queda_frente + 0.75)))
			row_uv2.append(Vector2(prega_ao, bainha_m))

		mid_pts.append(row_p)
		uvs_base.append(row_uv)
		uv2s_base.append(row_uv2)

	# Normais externas da superficie media (du x dv aponta para fora: -Z atras, +Y no topo, +Z na frente).
	var n_mid: Array = _d_normais_grade(mid_pts, false, false, true)

	# Face externa (+esp/2) e face interna (-esp/2) formando tecido com espessura real fechada.
	var out_p: Array = []
	var out_n: Array = []
	var in_p: Array = []
	var in_n: Array = []
	var cors_f: Array = []
	var uv2_in: Array = []

	for r: int in range(n_s + 1):
		var mp: Array = mid_pts[r] as Array
		var mn: Array = n_mid[r] as Array
		var u2r: Array = uv2s_base[r] as Array
		var meia_e: float = esps[r] * 0.5
		var op: Array = []
		var on: Array = []
		var ip: Array = []
		var inn: Array = []
		var cf: Array = []
		var u2i: Array = []
		for c: int in range(n_u + 1):
			var p: Vector3 = mp[c] as Vector3
			var n: Vector3 = mn[c] as Vector3
			var u2: Vector2 = u2r[c] as Vector2
			op.append(p + n * meia_e)
			on.append(n)
			ip.append(p - n * meia_e)
			inn.append(-n)
			cf.append(cor_p)
			u2i.append(Vector2(u2.x * 0.78, u2.y))
		out_p.append(op)
		out_n.append(on)
		in_p.append(ip)
		in_n.append(inn)
		cors_f.append(cf)
		uv2_in.append(u2i)

	_d_emitir_grade(out_p, out_n, cors_f, uvs_base, uv2s_base)
	_d_emitir_grade(in_p, in_n, cors_f, uvs_base, uv2_in)

	# Costura das 4 bordas de espessura (esquerda, direita, bainha traseira, bainha rasgada frontal).
	var n_esq: Vector3 = -xf.basis.x.normalized()
	var n_dir: Vector3 = xf.basis.x.normalized()
	_d_costura_borda_pano(out_p, in_p, uvs_base, uv2s_base, cor_p, n_esq, true, 0)
	_d_costura_borda_pano(out_p, in_p, uvs_base, uv2s_base, cor_p, n_dir, true, n_u)
	_d_costura_borda_pano(out_p, in_p, uvs_base, uv2s_base, cor_p, Vector3.DOWN, false, 0)
	_d_costura_borda_pano(out_p, in_p, uvs_base, uv2s_base, cor_p, Vector3.DOWN, false, n_s)

func _d_costura_borda_pano(out_p: Array, in_p: Array, uvs_base: Array, uv2s_base: Array,
		cor_p: Color, n_borda: Vector3, eh_coluna: bool, idx_fixo: int) -> void:
	var r0_p: Array = []
	var r1_p: Array = []
	var r_n: Array = []
	var r_c: Array = []
	var r_uv: Array = []
	var r_uv2: Array = []
	var tam: int = out_p.size() if eh_coluna else (out_p[0] as Array).size()
	for k: int in range(tam):
		var rr: int = k if eh_coluna else idx_fixo
		var cc: int = idx_fixo if eh_coluna else k
		r0_p.append((out_p[rr] as Array)[cc] as Vector3)
		r1_p.append((in_p[rr] as Array)[cc] as Vector3)
		r_n.append(n_borda)
		r_c.append(cor_p)
		r_uv.append((uvs_base[rr] as Array)[cc] as Vector2)
		var u2: Vector2 = (uv2s_base[rr] as Array)[cc] as Vector2
		r_uv2.append(Vector2(u2.x * 0.85, maxf(u2.y, 0.35)))
	_d_emitir_grade([r0_p, r1_p], [r_n, r_n], [r_c, r_c], [r_uv, r_uv], [r_uv2, r_uv2])

func _construir_moveis_e_objetos(pai: Node3D) -> void:
	# 1. Tapete velho -> detalhado em _construir_obra_sala (nao consumia self.rng).

	# 2. Mesa tombada -> detalhada em _construir_obra_sala (preserva 5 sorteios de self.rng de mesa()).
	for _m_i: int in range(5):
		rng.randf_range(0.8, 1.0)

	# 3. Candeia de latao -> detalhada em _construir_obra_sala (nao consumia self.rng).
	# 4. Cadeira de madeira -> detalhada em _construir_obra_sala (nao consumia self.rng).
	# 5. Livros caidos no chao -> detalhados em _construir_obra_sala (nao consumiam self.rng).
	# 6. Balde de madeira -> detalhado em _construir_obra_sala (nao consumia self.rng).
	# 7. Corda enrolada -> detalhada em _construir_obra_sala (nao consumia self.rng).
	# 8. Cama de lona -> detalhada em _construir_obra_sala (nao consumia self.rng).

	# 9. Base de pedra do fogareiro (ferro e chamine detalhados em _construir_obra_sala; preserva 10 sorteios de self.rng).
	local(Vector3(-2.15, 0.0, -3.55), 0.32)
	camada = 1
	caixa(Vector3(0.0, 0.02, 0.0), Vector3(1.15, 0.04, 1.15), PEDRA_QUENTE[3], 0.012)
	camada = -1
	volta()
	for _f_i: int in range(10):
		rng.randf_range(-0.18, 0.18)

	# 10. Casaco no gancho -> detalhado em _construir_obra_sala (nao consumia self.rng).
	# 11. Prateleira com frascos -> detalhada em _construir_obra_sala (nao consumia self.rng).

	# 12. Mapa rasgado pregado na parede noroeste (afastado da alvenaria, sem z-fighting).
	var ang_mapa: float = -2.35
	local(Vector3(sin(ang_mapa) * (RAIO - 0.12), 1.88, cos(ang_mapa) * (RAIO - 0.12)), ang_mapa + PI)
	camada = 6
	face([
		Vector3(-0.62, -0.44, 0.0), Vector3(0.18, -0.46, 0.0),
		Vector3(0.44, -0.14, 0.0), Vector3(0.58, 0.46, 0.0), Vector3(-0.60, 0.44, 0.0)
	], "e5d1a6", Z)
	face([Vector3(-0.38, 0.05, 0.014), Vector3(-0.08, 0.16, 0.014), Vector3(-0.14, -0.12, 0.014)], "7c5c3b", Z)
	face([Vector3(0.06, 0.22, 0.014), Vector3(0.32, 0.18, 0.014), Vector3(0.24, 0.02, 0.014)], "8a6642", Z)
	camada = 5
	for px_p: float in [-0.54, 0.50]:
		bola(Vector3(px_p, 0.39, 0.02), Vector3.ONE * 0.026, FERRO, 5)
	camada = -1
	volta()

	# 13. Folhas secas sopradas junto a porta (55 folhas bem visiveis no chao).
	camada = 6
	for f_i: int in range(55):
		var lx: float = rng.randf_range(-2.10, 2.10)
		var lz: float = rng.randf_range(2.45, 4.92)
		var d: float = rng.randf_range(0.09, 0.19)
		var w: float = rng.randf_range(0.04, 0.075)
		local(Vector3(lx, 0.014, lz), rng.randf() * TAU)
		var dobra := Vector3(d * 0.5, d * 0.12, 0.0)
		var fim := Vector3(d, rng.randf_range(0.010, 0.030), 0.0)
		var cor_f: String = sorte(FOLHA_SECA)
		face([O, Vector3(d * 0.45, 0.016, w), dobra], cor_f, Y)
		face([dobra, Vector3(d * 0.45, 0.016, w), fim], variar(cor_f, 1.14), Y)
		face([O, dobra, Vector3(d * 0.45, 0.016, -w)], variar(cor_f, 0.86), Y)
		face([dobra, fim, Vector3(d * 0.45, 0.016, -w)], cor_f, Y)
		volta()
	camada = -1
	juntar(pai, "MoveisEObjetos", 0, true)

func _construir_tijolo_solto(tijolo_pivo: Node3D) -> void:
	camada = 1
	caixa(O, Vector3(0.54, 0.42, 0.24), "a89882", 0.022)
	camada = -1
	juntar(tijolo_pivo, "TijoloSolto", 0, true)

func _construir_reliquia_nicho(pai: Node3D) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dir_fora := Vector3(sin(ANG_NICHO), 0.0, cos(ANG_NICHO)).normalized()
	var centro := Vector3(sin(ANG_NICHO) * 5.26, 11.27, cos(ANG_NICHO) * 5.26)
	var r: float = 0.085
	var segs_o: int = 8
	var aneis_o: Array = [
		Vector2(0.04, -0.055),
		Vector2(r, 0.0),
		Vector2(0.04, 0.055),
	]
	for k: int in range(aneis_o.size() - 1):
		var ra: float = (aneis_o[k] as Vector2).x
		var ya: float = (aneis_o[k] as Vector2).y
		var rb: float = (aneis_o[k + 1] as Vector2).x
		var yb: float = (aneis_o[k + 1] as Vector2).y
		for i: int in range(segs_o):
			var a0: float = TAU * float(i) / float(segs_o)
			var a1: float = TAU * float(i + 1) / float(segs_o)
			var am: float = (a0 + a1) * 0.5
			var n_g := Vector3(cos(am), 0.35 * (ya + yb), sin(am)).normalized()
			var p00 := centro + Vector3(cos(a0) * ra, ya, sin(a0) * ra)
			var p10 := centro + Vector3(cos(a1) * ra, ya, sin(a1) * ra)
			var p01 := centro + Vector3(cos(a0) * rb, yb, sin(a0) * rb)
			var p11 := centro + Vector3(cos(a1) * rb, yb, sin(a1) * rb)
			_tri(st, p00, p10, p11, n_g, n_g, n_g, n_g, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)
			_tri(st, p00, p11, p01, n_g, n_g, n_g, n_g, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)
	var p_top := centro + Vector3(0.0, 0.06, 0.0) - dir_fora * 0.01
	for i: int in range(segs_o):
		var a0: float = TAU * float(i) / float(segs_o)
		var a1: float = TAU * float(i + 1) / float(segs_o)
		_tri(st, p_top, centro + Vector3(cos(a0) * 0.04, 0.055, sin(a0) * 0.04), centro + Vector3(cos(a1) * 0.04, 0.055, sin(a1) * 0.04), Y, Y, Y, Y, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)

	var mat_rel := StandardMaterial3D.new()
	mat_rel.albedo_color = Color("ffd970")
	mat_rel.metallic = 0.65
	mat_rel.roughness = 0.25
	mat_rel.emission_enabled = true
	mat_rel.emission = Color("ffc848")
	mat_rel.emission_energy_multiplier = 3.6
	var m := MeshInstance3D.new()
	m.name = "ReliquiaNicho"
	m.mesh = st.commit()
	m.material_override = mat_rel
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(m)
	return m

func _construir_chama_candeia(pai: Node3D) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := POS_CANDEIA + Vector3(-0.14, 0.11, 0.08)
	var topo := c + Vector3(0.0, 0.12, 0.0)
	var base := c + Vector3(0.0, -0.03, 0.0)
	var r: float = 0.042
	for i: int in range(6):
		var a0: float = TAU * float(i) / 6.0
		var a1: float = TAU * float(i + 1) / 6.0
		var am: float = (a0 + a1) * 0.5
		var n := Vector3(cos(am), 0.25, sin(am)).normalized()
		var p0 := c + Vector3(cos(a0) * r, 0.0, sin(a0) * r)
		var p1 := c + Vector3(cos(a1) * r, 0.0, sin(a1) * r)
		_tri(st, p0, p1, topo, n, n, n, Y, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)
		_tri(st, p1, p0, base, -Y, n, n, -Y, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)
	var mat_ch := StandardMaterial3D.new()
	mat_ch.albedo_color = Color("ffe699")
	mat_ch.emission_enabled = true
	mat_ch.emission = Color("ffad33")
	mat_ch.emission_energy_multiplier = 5.5
	var m := MeshInstance3D.new()
	m.name = "ChamaCandeia"
	m.mesh = st.commit()
	m.material_override = mat_ch
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(m)
	return m

func _add_teia_canto(st: SurfaceTool, apice: Vector3, lado_a: Vector3, lado_b: Vector3) -> void:
	var n := (lado_a - apice).cross(lado_b - apice)
	if n.length_squared() < 1e-6:
		return
	n = n.normalized()
	var segs: int = 5
	for i: int in range(segs):
		var u0: float = float(i) / float(segs)
		var u1: float = float(i + 1) / float(segs)
		var p0: Vector3 = lado_a.lerp(lado_b, u0).lerp(apice, 0.22 * sin(PI * u0))
		var p1: Vector3 = lado_a.lerp(lado_b, u1).lerp(apice, 0.22 * sin(PI * u1))
		_tri(st, apice, p0, p1, n, n, n, n, Vector2(0.0, 0.0), Vector2(u0, 1.0), Vector2(u1, 1.0))

func _construir_teias(pai: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_teia_canto(st, Vector3(4.85, 1.95, 1.35), Vector3(3.45, 0.65, 2.75), Vector3(4.45, 2.85, 0.55))
	_add_teia_canto(st, Vector3(2.95, 2.35, -4.15), Vector3(4.45, 1.85, -2.65), Vector3(2.65, 3.65, -4.35))
	_add_teia_canto(st, Vector3(-2.35, 3.05, -4.45), Vector3(-1.10, 2.45, -4.85), Vector3(-2.45, 1.55, -4.35))
	_add_teia_canto(st, Vector3(-4.85, 2.55, 1.45), Vector3(-3.65, 1.45, 2.65), Vector3(-4.65, 3.95, 0.85))
	_add_teia_canto(st, Vector3(0.0, 9.25, -0.45), Vector3(1.10, 7.90, -0.45), Vector3(0.0, 7.90, 0.65))
	_add_teia_canto(st, Vector3(-4.75, 6.80, -0.15), Vector3(-3.25, 6.80, -0.15), Vector3(-4.85, 5.45, -0.15))
	_add_teia_canto(st, Vector3(4.15, 10.85, -2.55), Vector3(2.45, 10.85, -2.55), Vector3(4.25, 9.35, -2.55))
	var mat_teia := StandardMaterial3D.new()
	mat_teia.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_teia.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat_teia.albedo_color = Color(0.88, 0.88, 0.90, 0.28)
	mat_teia.roughness = 0.96
	var m := MeshInstance3D.new()
	m.name = "Teias"
	m.mesh = st.commit()
	m.material_override = mat_teia
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(m)

# ==============================================================================
# Malha detalhada da sala de baixo (tower_inside.gdshader)
# ==============================================================================

func _construir_obra_sala(pai: Node3D) -> void:
	_dv.clear()
	_dn.clear()
	_dc.clear()
	_duv.clear()
	_duv2.clear()
	_dix.clear()

	_rng_sala.seed = 9103
	_construir_chao()
	_construir_tapete()
	_construir_livros()
	_construir_balde()
	var inicio_moveis := _dix.size()
	_construir_cadeira()
	_construir_mesa_tombada()
	_construir_cama_lona()
	_construir_candeia_latao()
	_construir_corda_enrolada()
	_construir_fogareiro()
	_construir_prateleira_e_frascos()
	# A sala e um lote unico. Apenas os moveis entram no corpo rigido.
	var faces := PackedVector3Array()
	for i in range(inicio_moveis, _dix.size()):
		faces.append(_dv[_dix[i]])
	var forma := ConcavePolygonShape3D.new()
	forma.set_faces(faces)
	var moveis := StaticBody3D.new()
	moveis.name = "ColisaoMoveis"
	moveis.collision_mask = 0
	moveis.shape_owner_add_shape(moveis.create_shape_owner(moveis), forma)
	pai.add_child(moveis)

	_construir_casaco_gancho()

	if _dix.is_empty():
		return
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _dv
	arrays[Mesh.ARRAY_NORMAL] = _dn
	arrays[Mesh.ARRAY_COLOR] = _dc
	arrays[Mesh.ARRAY_TEX_UV] = _duv
	arrays[Mesh.ARRAY_TEX_UV2] = _duv2
	arrays[Mesh.ARRAY_INDEX] = _dix

	var malha_sala: ArrayMesh = ArrayMesh.new()
	malha_sala.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mat_sala: ShaderMaterial = ShaderMaterial.new()
	mat_sala.shader = SHADER_TORRE
	malha_sala.surface_set_material(0, mat_sala)

	var inst: MeshInstance3D = MeshInstance3D.new()
	inst.name = "ObraSala"
	inst.mesh = malha_sala
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	pai.add_child(inst)

	_dv.clear()
	_dn.clear()
	_dc.clear()
	_duv.clear()
	_duv2.clear()
	_dix.clear()

# ==============================================================================
# Sala 1. Tapete tecido com espessura, dobra, canto levantado e franjas
# ==============================================================================

func _tapete_xf() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, TAPETE_ROT), TAPETE_POS)

func _tapete_deform_local(lx: float, lz: float) -> Dictionary:
	var hx: float = TAPETE_LARG * 0.5
	var hz: float = TAPETE_PROF * 0.5

	# Achatamento real sob o peso do balde (+1.222, +0.151) e da perna da cadeira (-1.05, -0.78).
	var d_balde: float = Vector2(lx - 1.222, lz - 0.151).length()
	var peso_balde: float = smoothstep(0.20, 0.36, d_balde)
	var d_cad: float = Vector2(lx + 1.05, lz + 0.78).length()
	var peso_cad: float = smoothstep(0.18, 0.34, d_cad)

	# Ondulacao organica muito sutil do tecido velho sobre as tabuas.
	var ond: float = 0.0016 * (0.5 + 0.5 * sin(lx * 3.2 + 0.5) * cos(lz * 3.8 - 0.4))

	# Dobra obliqua principal bem visivel no espaco aberto a direita do menino (livre de livros e balde).
	var u_d1: float = (lx - 0.62) * 0.64 + (lz - 0.34) * 0.77
	var v_d1: float = -(lx - 0.62) * 0.77 + (lz - 0.34) * 0.64
	var env_v1: float = exp(-pow(v_d1 / 0.28, 2.0))
	var crista1: float = exp(-pow(u_d1 / 0.064, 2.0))
	var dobra1: float = 0.056 * crista1 * env_v1 * peso_balde
	var vale1: float = exp(-pow((absf(u_d1) - 0.088) / 0.046, 2.0)) * env_v1 * peso_balde

	# Segunda dobra suave no quadrante fundo-esquerdo (livre de livros e cadeira).
	var u_d2: float = (lx + 0.22) * 0.80 - (lz + 0.58) * 0.60
	var v_d2: float = (lx + 0.22) * 0.60 + (lz + 0.58) * 0.80
	var env_v2: float = exp(-pow(v_d2 / 0.24, 2.0))
	var crista2: float = exp(-pow(u_d2 / 0.068, 2.0))
	var dobra2: float = 0.026 * crista2 * env_v2 * peso_cad
	var vale2: float = exp(-pow((absf(u_d2) - 0.095) / 0.048, 2.0)) * env_v2 * peso_cad

	# Canto levantado frente-direita (+X, +Z), erguendo e enrolando para dentro com leitura clara.
	var s_c: float = (lx - 0.72) * 0.58 + (lz - 0.42) * 0.81
	var t_c: float = clampf(s_c / 0.56, 0.0, 1.0)
	var canto_dy: float = 0.105 * pow(t_c, 1.80) * peso_balde
	var dx: float = -0.044 * pow(t_c, 2.0) * peso_balde
	var dz: float = -0.052 * pow(t_c, 2.0) * peso_balde

	# Contorno artesanal levemente irregular nas bordas (sem corte de regua).
	var bx: float = clampf(absf(lx) / hx, 0.0, 1.0)
	var bz: float = clampf(absf(lz) / hz, 0.0, 1.0)
	dx += 0.009 * sin(lz * 5.2 + 0.9) * bx
	dz += 0.008 * cos(lx * 4.3 - 0.4) * bz

	var borda_f: float = maxf(bx, bz)
	var esp: float = lerpf(0.0125, 0.0085, smoothstep(0.86, 1.0, borda_f))
	var dy: float = ond + dobra1 + dobra2 + canto_dy
	var ao_top: float = clampf(1.0 - 0.46 * vale1 - 0.28 * vale2 - 0.14 * smoothstep(0.92, 1.0, borda_f) - 0.22 * (1.0 - peso_balde), 0.38, 1.0)
	var ao_bot: float = clampf(lerpf(0.28, 0.74, t_c), 0.26, 0.78)
	var det_v: float = clampf(0.32 * crista1 * env_v1 + 0.24 * crista2 * env_v2 + 0.34 * t_c, 0.0, 0.65)
	return {
		"dx": dx,
		"dy": dy,
		"dz": dz,
		"esp": esp,
		"ao_top": ao_top,
		"ao_bot": ao_bot,
		"det": det_v,
		"canto": t_c,
	}

func _tapete_topo_mundo(p_w: Vector3) -> float:
	var xf: Transform3D = _tapete_xf()
	var pl: Vector3 = xf.affine_inverse() * p_w
	var hx: float = TAPETE_LARG * 0.5
	var hz: float = TAPETE_PROF * 0.5
	if absf(pl.x) > hx + 0.02 or absf(pl.z) > hz + 0.02:
		return 0.0
	var df: Dictionary = _tapete_deform_local(clampf(pl.x, -hx, hx), clampf(pl.z, -hz, hz))
	return 0.0015 + float(df["dy"]) + float(df["esp"])

func _construir_tapete() -> void:
	var xf: Transform3D = _tapete_xf()
	var hx: float = TAPETE_LARG * 0.5
	var hz: float = TAPETE_PROF * 0.5
	var nx: int = 22
	var nz: int = 16
	var cor_tap: Color = _d_cor("ffffff", MAT_TAPETE, 1.0)
	var cor_tap_in: Color = _d_cor("d8ccb8", MAT_TAPETE, 0.90)
	var cor_franja: Color = _d_cor("b7a68a", MAT_TAPETE, 1.0)

	var top_p: Array = []
	var bot_p: Array = []
	var cors_top: Array = []
	var cors_bot: Array = []
	var uvs_tap: Array = []
	var uv2_top: Array = []
	var uv2_bot: Array = []

	for r: int in range(nz + 1):
		var vr: float = float(r) / float(nz)
		var lz: float = lerpf(-hz, hz, vr)
		var rp_t: Array = []
		var rp_b: Array = []
		var rc_t: Array = []
		var rc_b: Array = []
		var ruv: Array = []
		var ru2_t: Array = []
		var ru2_b: Array = []
		for c: int in range(nx + 1):
			var uc: float = float(c) / float(nx)
			var lx: float = lerpf(-hx, hx, uc)
			var df: Dictionary = _tapete_deform_local(lx, lz)
			var px: float = lx + float(df["dx"])
			var pz: float = lz + float(df["dz"])
			var yb: float = 0.0015 + float(df["dy"])
			var yt: float = yb + float(df["esp"])
			rp_t.append(xf * Vector3(px, yt, pz))
			rp_b.append(xf * Vector3(px, yb, pz))
			rc_t.append(cor_tap)
			rc_b.append(cor_tap_in)
			ruv.append(Vector2(uc, vr))
			ru2_t.append(Vector2(float(df["ao_top"]), float(df["det"])))
			ru2_b.append(Vector2(float(df["ao_bot"]), float(df["det"])))
		top_p.append(rp_t)
		bot_p.append(rp_b)
		cors_top.append(rc_t)
		cors_bot.append(rc_b)
		uvs_tap.append(ruv)
		uv2_top.append(ru2_t)
		uv2_bot.append(ru2_b)

	var top_n: Array = _d_normais_folha(top_p, Vector3.UP)
	_d_emitir_grade(top_p, top_n, cors_top, uvs_tap, uv2_top)

	# Face inferior apenas no canto frente-direita levantado (economiza ~1.200 tris colados no chao).
	var sub_bp: Array = []
	var sub_bc: Array = []
	var sub_uv: Array = []
	var sub_u2: Array = []
	for r: int in range(10, nz + 1):
		var rp: Array = []
		var rc: Array = []
		var ruv: Array = []
		var ru2: Array = []
		for c: int in range(14, nx + 1):
			rp.append((bot_p[r] as Array)[c])
			rc.append((cors_bot[r] as Array)[c])
			ruv.append((uvs_tap[r] as Array)[c])
			ru2.append((uv2_bot[r] as Array)[c])
		sub_bp.append(rp)
		sub_bc.append(rc)
		sub_uv.append(ruv)
		sub_u2.append(ru2)
	var sub_bn: Array = _d_normais_folha(sub_bp, Vector3.DOWN)
	_d_emitir_grade(sub_bp, sub_bn, sub_bc, sub_uv, sub_u2)

	# Costura fechada das 4 bordas de espessura do tapete.
	var n_esq: Vector3 = -xf.basis.x.normalized()
	var n_dir: Vector3 = xf.basis.x.normalized()
	var n_tras: Vector3 = -xf.basis.z.normalized()
	var n_frente: Vector3 = xf.basis.z.normalized()
	_d_costura_borda_pano(top_p, bot_p, uvs_tap, uv2_top, cor_tap, n_esq, true, 0)
	_d_costura_borda_pano(top_p, bot_p, uvs_tap, uv2_top, cor_tap, n_dir, true, nx)
	_d_costura_borda_pano(top_p, bot_p, uvs_tap, uv2_top, cor_tap, n_tras, false, 0)
	_d_costura_borda_pano(top_p, bot_p, uvs_tap, uv2_top, cor_tap, n_frente, false, nz)

	# Franjas macias de linho gasto nas duas pontas curtas (-X e +X).
	var n_franjas: int = 24
	for lado_x: float in [-1.0, 1.0]:
		for k: int in range(n_franjas):
			var frac: float = (float(k) + 0.5) / float(n_franjas)
			var lz_f: float = lerpf(-hz + 0.032, hz - 0.032, frac) + _rng_sala.randf_range(-0.015, 0.015)
			var lx_b: float = lado_x * hx
			var df_f: Dictionary = _tapete_deform_local(lx_b, lz_f)
			var p_raiz_loc: Vector3 = Vector3(
				lx_b + float(df_f["dx"]) - lado_x * 0.005,
				0.0015 + float(df_f["dy"]) + float(df_f["esp"]) * 0.44,
				lz_f + float(df_f["dz"])
			)
			var sob_balde: bool = (lado_x > 0.0 and absf(lz_f - 0.151) < 0.23)
			var comp_f: float = _rng_sala.randf_range(0.032, 0.042) if sob_balde else _rng_sala.randf_range(0.058, 0.094)
			var par_desv: float = 0.015 if (k % 2 == 0) else -0.015
			var desvio_z: float = par_desv + _rng_sala.randf_range(-0.022, 0.022)
			if sob_balde:
				desvio_z = (0.024 if lz_f > 0.151 else -0.024)
			var tom_f: float = _rng_sala.randf_range(0.84, 1.08)
			var cor_f: Color = Color(cor_franja.r * tom_f, cor_franja.g * tom_f, cor_franja.b * tom_f, cor_franja.a)
			_d_franja_tapete(xf, p_raiz_loc, lado_x, comp_f, desvio_z, float(df_f["canto"]), cor_f)

func _d_franja_tapete(xf: Transform3D, p_raiz_loc: Vector3, lado_x: float, comp: float,
		desvio_z: float, canto_f: float, cor: Color) -> void:
	# Secao triangular macia em 2 segmentos (15 tris/tufo em vez de 28).
	var n_seg: int = 2
	var hw0: float = 0.0102
	var hw1: float = 0.0132
	var hh0: float = 0.0030
	var hh1: float = 0.0020

	var pts: Array = []
	var cent: Array = []
	var cors: Array = []
	var uvs: Array = []
	var uv2s: Array = []

	var p_ult_loc: Vector3 = p_raiz_loc
	var dir_ult_loc: Vector3 = Vector3(lado_x, 0.0, 0.0)
	for i: int in range(n_seg + 1):
		var u: float = float(i) / float(n_seg)
		var px: float = p_raiz_loc.x + lado_x * comp * u
		var pz: float = p_raiz_loc.z + desvio_z * pow(u, 1.4) + 0.006 * sin(u * PI) * signf(desvio_z)
		var y_alvo: float = maxf(0.0036, p_raiz_loc.y * lerpf(1.0, 0.68, canto_f) - 0.0038 * u)
		var py: float = lerpf(p_raiz_loc.y, y_alvo, smoothstep(0.0, 1.0, u))
		var c_loc: Vector3 = Vector3(px, py, pz)
		if i == n_seg:
			dir_ult_loc = (c_loc - p_ult_loc).normalized()
		p_ult_loc = c_loc

		var hw: float = lerpf(hw0, hw1, u)
		var hh: float = lerpf(hh0, hh1, u)
		var c_w: Vector3 = xf * c_loc
		var row_p: Array = []
		var row_c: Array = []
		var row_uv: Array = []
		var row_uv2: Array = []
		var offs: Array[Vector3] = [
			Vector3(0.0, hh, 0.0),
			Vector3(0.0, -hh * 0.6, hw),
			Vector3(0.0, -hh * 0.6, -hw),
			Vector3(0.0, hh, 0.0),
		]
		var aos_s: PackedFloat32Array = PackedFloat32Array([0.98, 0.78, 0.78, 0.98])
		var ao_u: float = lerpf(0.70, 1.0, smoothstep(0.0, 0.5, u))
		for j: int in range(4):
			row_p.append(xf * (c_loc + offs[j]))
			row_c.append(cor)
			row_uv.append(Vector2(u, float(j) / 3.0))
			row_uv2.append(Vector2(ao_u * aos_s[j], 0.92))
		pts.append(row_p)
		cent.append(c_w)
		cors.append(row_c)
		uvs.append(row_uv)
		uv2s.append(row_uv2)

	var nrms: Array = _d_normais_grade(pts, false, true, false, cent)
	_d_emitir_grade(pts, nrms, cors, uvs, uv2s)

	var n_ponta: Vector3 = (xf.basis * dir_ult_loc).normalized()
	var p_ap: Vector3 = xf * (p_ult_loc + dir_ult_loc * 0.005)
	_d_leque(
		p_ap, n_ponta, cor, Vector2(1.0, 0.5), Vector2(0.80, 0.92),
		pts[n_seg] as Array, nrms[n_seg] as Array, cors[n_seg] as Array, uvs[n_seg] as Array, uv2s[n_seg] as Array,
		n_ponta
	)

# ==============================================================================
# Sala 2. Livros encadernados (fechados com lombada redonda e abertos arqueados)
# ==============================================================================

func _construir_livros() -> void:
	# Mesmas 7 posicoes, rotacoes, cores e estados do original.
	var livros_def: Array = [
		[Vector3(-0.45, 0.0, 0.45), 0.42, "7c2f29", true,  "a2947f", 0,  1],
		[Vector3(-0.15, 0.0, 0.15), -0.85, "2a4468", false, "c2ae90", 0,  0],
		[Vector3(0.55, 0.0, 0.28), 1.12, "8e6234", true,  "bea98b", 2, -1],
		[Vector3(-1.35, 0.0, 1.55), 0.24, "5c4333", false, "c0ac8e", 0,  0],
		[Vector3(-1.28, 0.052, 1.58), 0.58, "7c2f29", false, "c0ac8e", 0,  0],
		[Vector3(0.75, 0.0, -0.78), -0.35, "3a5642", false, "c4b194", 0,  0],
		[Vector3(-0.62, 0.0, -0.35), 2.10, "9a6d38", true,  "c2ae90", 4,  1],
	]
	for idx: int in range(livros_def.size()):
		var lv: Array = livros_def[idx] as Array
		var lp: Vector3 = lv[0] as Vector3
		var la: float = float(lv[1])
		var lc: String = str(lv[2])
		var aberto: bool = bool(lv[3])
		var cor_pag: String = str(lv[4])
		var pag_base: int = int(lv[5])
		var lado_nod: int = int(lv[6])

		var y_base: float = lp.y
		if y_base < 0.01:
			y_base = _tapete_topo_mundo(lp)
		var xf: Transform3D = Transform3D(Basis(Vector3.UP, la), Vector3(lp.x, y_base, lp.z))
		var sem: float = 13.7 + float(idx) * 5.3
		if aberto:
			var larg_a: float = 0.44 + _rng_sala.randf_range(-0.012, 0.014)
			var comp_a: float = 0.30 + _rng_sala.randf_range(-0.010, 0.012)
			_d_livro_aberto(xf, larg_a, comp_a, lc, cor_pag, pag_base, lado_nod, sem)
		else:
			var larg_f: float = 0.24 + _rng_sala.randf_range(-0.008, 0.010)
			var alt_f: float = 0.052 if idx == 3 else (0.050 + _rng_sala.randf_range(-0.004, 0.005))
			var comp_f: float = 0.32 + _rng_sala.randf_range(-0.010, 0.012)
			_d_livro_fechado(xf, larg_f, alt_f, comp_f, lc, cor_pag, sem)

func _d_livro_fechado(xf: Transform3D, larg: float, alt: float, comp: float,
		cor_capa_hex: String, cor_papel_hex: String, semente: float) -> void:
	var cor_capa: Color = _d_cor(cor_capa_hex, MAT_COURO, 1.0)
	var cor_capa_in: Color = _d_cor(cor_capa_hex, MAT_COURO, 0.78)
	var cor_miolo: Color = _d_cor(cor_papel_hex, MAT_MIOLO_FOLHAS, 0.96)

	var hx: float = larg * 0.5
	var hz: float = comp * 0.5
	var e_capa: float = 0.0056
	var r_lomb: float = alt * 0.5
	var x_lomb_c: float = -hx + r_lomb
	var x_tampa0: float = x_lomb_c - 0.002

	# 1. Tampas inferior (y = 0..e_capa) e superior (y = alt-e_capa..alt) com cantos chanfrados gastos.
	for eh_topo: int in [0, 1]:
		var y0: float = (alt - e_capa) if eh_topo == 1 else 0.0
		var y1: float = alt if eh_topo == 1 else e_capa
		_d_tampa_livro(xf, x_tampa0, hx, -hz, hz, y0, y1, eh_topo == 1, cor_capa, cor_capa_in, semente + float(eh_topo) * 3.1)

	# 2. Lombada redonda com 4 nervuras elevadas e desgaste nos cantos/nervuras (enxuta: 13x6).
	var z_est: PackedFloat32Array = PackedFloat32Array([
		-hz, -hz * 0.64, -hz * 0.52, -hz * 0.40,
		-hz * 0.24, -hz * 0.14, -hz * 0.04,
		hz * 0.04, hz * 0.14, hz * 0.24,
		hz * 0.40, hz * 0.52, hz * 0.64, hz
	])
	var nerv_h: PackedFloat32Array = PackedFloat32Array([
		0.0, 0.0, 0.0040, 0.0,
		0.0, 0.0040, 0.0,
		0.0, 0.0040, 0.0,
		0.0, 0.0040, 0.0, 0.0
	])
	var n_arco: int = 6
	var pts_l: Array = []
	var cent_l: Array = []
	var cors_l: Array = []
	var uvs_l: Array = []
	var uv2s_l: Array = []

	for zi: int in range(z_est.size()):
		var zl: float = z_est[zi]
		var nh: float = nerv_h[zi]
		var eh_ponta: float = 1.0 if (zi == 0 or zi == z_est.size() - 1) else 0.0
		var r_cur: float = r_lomb + nh - eh_ponta * 0.0018
		var row_p: Array = []
		var row_c: Array = []
		var row_uv: Array = []
		var row_uv2: Array = []
		for j: int in range(n_arco + 1):
			var vf: float = float(j) / float(n_arco)
			var ang: float = lerpf(PI * 0.5, PI * 1.5, vf)
			var ca: float = cos(ang)
			var sa: float = sin(ang)
			# Vinco discreto de dobradica perto de j == 0 e j == n_arco.
			var px: float = x_lomb_c + ca * r_cur
			var py: float = alt * 0.5 + sa * r_cur
			row_p.append(xf * Vector3(px, py, zl))
			row_c.append(cor_capa)
			row_uv.append(Vector2(-0.5, vf))
			var cima_f: float = clampf(0.55 + 0.45 * sa, 0.0, 1.0)
			var ao_l: float = lerpf(0.68, 1.0, cima_f) * (0.86 if (zi > 0 and zi < z_est.size() - 1 and (nerv_h[zi - 1] > 0.0 or nerv_h[zi + 1] > 0.0)) else 1.0)
			var det_l: float = clampf((0.82 if nh > 0.001 else 0.22) + eh_ponta * 0.55, 0.0, 0.92)
			row_uv2.append(Vector2(ao_l, det_l))
		pts_l.append(row_p)
		cent_l.append(xf * Vector3(x_lomb_c + 0.006, alt * 0.5, zl))
		cors_l.append(row_c)
		uvs_l.append(row_uv)
		uv2s_l.append(row_uv2)

	var nrms_l: Array = _d_normais_grade(pts_l, false, false, false, cent_l)
	_d_emitir_grade(pts_l, nrms_l, cors_l, uvs_l, uv2s_l)

	# Fechamento dos dois topos da lombada (cabecotes em -hz e +hz).
	var n_cab_tras: Vector3 = -xf.basis.z.normalized()
	var n_cab_frente: Vector3 = xf.basis.z.normalized()
	var n_anel_t: Array = []
	var n_anel_f: Array = []
	for j: int in range(n_arco + 1):
		n_anel_t.append(n_cab_tras)
		n_anel_f.append(n_cab_frente)
	_d_leque(
		xf * Vector3(x_lomb_c, alt * 0.5, -hz), n_cab_tras, cor_capa_in, Vector2(-0.5, 0.5), Vector2(0.56, 0.35),
		pts_l[0] as Array, n_anel_t, cors_l[0] as Array, uvs_l[0] as Array, uv2s_l[0] as Array, n_cab_tras
	)
	var ul_z: int = z_est.size() - 1
	_d_leque(
		xf * Vector3(x_lomb_c, alt * 0.5, hz), n_cab_frente, cor_capa_in, Vector2(-0.5, 0.5), Vector2(0.56, 0.35),
		pts_l[ul_z] as Array, n_anel_f, cors_l[ul_z] as Array, uvs_l[ul_z] as Array, uv2s_l[ul_z] as Array, n_cab_frente
	)

	# 3. Miolo de folhas com corte frontal concavo (+X) e cortes topo/base (-Z, +Z).
	var xm_max: float = hx - 0.008
	var xm_min: float = x_lomb_c - 0.004
	var zm_lim: float = hz - 0.0085
	var ym0: float = e_capa - 0.0012
	var ym1: float = alt - e_capa + 0.0012
	var ny_m: int = 4
	var nz_m: int = 2
	var nx_m: int = 1

	# Corte frontal (+X) concavo acompanhando a curva da lombada.
	var mf_p: Array = []
	var mf_c: Array = []
	var mf_uv: Array = []
	var mf_uv2: Array = []
	for ry: int in range(ny_m + 1):
		var uy: float = float(ry) / float(ny_m)
		var yl: float = lerpf(ym0, ym1, uy)
		var conc: float = 0.0115 * sin(uy * PI)
		var ao_y: float = lerpf(0.42, 0.98, sin(uy * PI))
		var rp: Array = []
		var rc: Array = []
		var ruv: Array = []
		var ru2: Array = []
		for cz: int in range(nz_m + 1):
			var uz: float = float(cz) / float(nz_m)
			var zl: float = lerpf(-zm_lim, zm_lim, uz)
			var ond_f: float = 0.0012 * sin(zl * 22.0 + semente)
			rp.append(xf * Vector3(xm_max - conc + ond_f, yl, zl))
			rc.append(cor_miolo)
			ruv.append(Vector2(uz, yl * 3.8))
			ru2.append(Vector2(ao_y, 0.15))
		mf_p.append(rp)
		mf_c.append(rc)
		mf_uv.append(ruv)
		mf_uv2.append(ru2)
	var mf_n: Array = _d_normais_folha(mf_p, xf.basis.x)
	_d_emitir_grade(mf_p, mf_n, mf_c, mf_uv, mf_uv2)

	# Cortes superior (-Z) e inferior (+Z) do miolo seguindo a curva concava.
	for sz: float in [-1.0, 1.0]:
		var ms_p: Array = []
		var ms_c: Array = []
		var ms_uv: Array = []
		var ms_uv2: Array = []
		var zl_s: float = sz * zm_lim
		for ry: int in range(ny_m + 1):
			var uy: float = float(ry) / float(ny_m)
			var yl: float = lerpf(ym0, ym1, uy)
			var x_fim: float = xm_max - 0.0115 * sin(uy * PI)
			var ao_y: float = lerpf(0.42, 0.96, sin(uy * PI))
			var rp: Array = []
			var rc: Array = []
			var ruv: Array = []
			var ru2: Array = []
			for cx: int in range(nx_m + 1):
				var ux: float = float(cx) / float(nx_m)
				var xl: float = lerpf(xm_min, x_fim, ux)
				rp.append(xf * Vector3(xl, yl, zl_s))
				rc.append(cor_miolo)
				ruv.append(Vector2(ux, yl * 3.8))
				ru2.append(Vector2(ao_y * lerpf(0.62, 1.0, ux), 0.15))
			ms_p.append(rp)
			ms_c.append(rc)
			ms_uv.append(ruv)
			ms_uv2.append(ru2)
		var ms_n: Array = _d_normais_folha(ms_p, xf.basis.z * sz)
		_d_emitir_grade(ms_p, ms_n, ms_c, ms_uv, ms_uv2)

func _d_tampa_livro(xf: Transform3D, x0: float, x1: float, z0: float, z1: float,
		y0: float, y1: float, eh_topo: bool, cor_ext: Color, cor_int: Color, semente: float) -> void:
	var nx: int = 2
	var nz: int = 2
	var chanfro: float = 0.0085

	var tp_p: Array = []
	var bt_p: Array = []
	var tp_c: Array = []
	var bt_c: Array = []
	var tp_uv: Array = []
	var bt_uv: Array = []
	var tp_u2: Array = []
	var bt_u2: Array = []

	for r: int in range(nz + 1):
		var uz: float = float(r) / float(nz)
		var rp_t: Array = []
		var rp_b: Array = []
		var rc_t: Array = []
		var rc_b: Array = []
		var ruv_t: Array = []
		var ruv_b: Array = []
		var ru2_t: Array = []
		var ru2_b: Array = []
		for c: int in range(nx + 1):
			var ux: float = float(c) / float(nx)
			var xl: float = lerpf(x0, x1, ux)
			var zl: float = lerpf(z0, z1, uz)
			# Cantos externos (+X, +-Z) chanfrados/arredondados e gastos.
			var eh_canto_ext: bool = (c == nx and (r == 0 or r == nz))
			if eh_canto_ext:
				xl -= chanfro
				zl -= signf(zl) * chanfro
			var empeno: float = 0.0012 * sin(ux * PI) * sin(uz * PI) + (0.0015 if eh_canto_ext else 0.0) * (1.0 if eh_topo else -1.0)
			var desg_borda: float = 0.88 if eh_canto_ext else (0.52 if (c == nx or r == 0 or r == nz) else 0.14)
			var yt: float = y1 + empeno + 0.0006 * sin(xl * 18.0 + semente)
			var yb: float = y0 + empeno * 0.5
			rp_t.append(xf * Vector3(xl, yt, zl))
			rp_b.append(xf * Vector3(xl, yb, zl))
			rc_t.append(cor_ext if eh_topo else cor_int)
			rc_b.append(cor_int if eh_topo else cor_ext)
			var uv_e: Vector2 = Vector2(lerpf(0.03, 0.97, ux), lerpf(0.03, 0.97, uz))
			var uv_i: Vector2 = Vector2(-0.5, -0.5)
			ruv_t.append(uv_e if eh_topo else uv_i)
			ruv_b.append(uv_i if eh_topo else uv_e)
			ru2_t.append(Vector2(0.98 if eh_topo else 0.58, desg_borda))
			ru2_b.append(Vector2(0.58 if eh_topo else 0.84, desg_borda))
		tp_p.append(rp_t)
		bt_p.append(rp_b)
		tp_c.append(rc_t)
		bt_c.append(rc_b)
		tp_uv.append(ruv_t)
		bt_uv.append(ruv_b)
		tp_u2.append(ru2_t)
		bt_u2.append(ru2_b)

	var tp_n: Array = _d_normais_folha(tp_p, Vector3.UP)
	_d_emitir_grade(tp_p, tp_n, tp_c, tp_uv, tp_u2)
	if eh_topo:
		var bt_n: Array = _d_normais_folha(bt_p, Vector3.DOWN)
		_d_emitir_grade(bt_p, bt_n, bt_c, bt_uv, bt_u2)

	# Costura das 3 bordas abertas da tampa (+X, -Z, +Z) com desgaste de borda.
	var uvs_sem_friso: Array = []
	for r: int in range(nz + 1):
		var row_sf: Array = []
		for c: int in range(nx + 1):
			row_sf.append(Vector2(-0.5, -0.5))
		uvs_sem_friso.append(row_sf)
	_d_costura_borda_pano(tp_p, bt_p, uvs_sem_friso, tp_u2, cor_ext, xf.basis.x.normalized(), true, nx)
	_d_costura_borda_pano(tp_p, bt_p, uvs_sem_friso, tp_u2, cor_ext, -xf.basis.z.normalized(), false, 0)
	_d_costura_borda_pano(tp_p, bt_p, uvs_sem_friso, tp_u2, cor_ext, xf.basis.z.normalized(), false, nz)

func _d_livro_aberto(xf: Transform3D, larg: float, comp: float, cor_capa_hex: String,
		cor_papel_hex: String, pag_base: int, lado_nodoa: int, semente: float) -> void:
	var cor_capa: Color = _d_cor(cor_capa_hex, MAT_COURO, 1.0)
	var cor_papel: Color = _d_cor(cor_papel_hex, MAT_PAPEL, 1.0)
	var cor_miolo: Color = _d_cor(cor_papel_hex, MAT_MIOLO_FOLHAS, 0.94)

	var hx: float = larg * 0.5
	var hz: float = comp * 0.5

	# 1. Capa aberta com lombada central redonda, espessura real e cantos gastos (enxuta: 8x2, sem face colada no chao).
	var nx_c: int = 8
	var nz_c: int = 2
	var ct_p: Array = []
	var cb_p: Array = []
	var c_cor: Array = []
	var c_uv: Array = []
	var ct_u2: Array = []
	var cb_u2: Array = []

	for r: int in range(nz_c + 1):
		var uz: float = float(r) / float(nz_c)
		var rp_t: Array = []
		var rp_b: Array = []
		var rc: Array = []
		var ruv: Array = []
		var ru2_t: Array = []
		var ru2_b: Array = []
		for c: int in range(nx_c + 1):
			var ux: float = float(c) / float(nx_c)
			var u_sym: float = ux * 2.0 - 1.0
			var xl: float = u_sym * hx
			var zl: float = lerpf(-hz, hz, uz)
			var eh_canto: bool = ((c == 0 or c == nx_c) and (r == 0 or r == nz_c))
			if eh_canto:
				xl -= signf(xl) * 0.008
				zl -= signf(zl) * 0.008
			var lomb_f: float = exp(-pow(xl / 0.024, 2.0))
			var emp_canto: float = 0.0022 * pow(absf(u_sym), 2.5) * pow(absf(uz * 2.0 - 1.0), 2.0)
			var yb: float = 0.0008 + emp_canto * 0.6
			var yt: float = yb + 0.0056 + 0.0024 * lomb_f + emp_canto * 0.4
			rp_t.append(xf * Vector3(xl, yt, zl))
			rp_b.append(xf * Vector3(xl, yb, zl))
			rc.append(cor_capa)
			ruv.append(Vector2(-0.5, uz))
			var det_c: float = 0.88 if eh_canto else (0.58 if (c == 0 or c == nx_c or r == 0 or r == nz_c or lomb_f > 0.5) else 0.16)
			ru2_t.append(Vector2(lerpf(0.70, 0.96, absf(u_sym)), det_c))
			ru2_b.append(Vector2(0.42, det_c))
		ct_p.append(rp_t)
		cb_p.append(rp_b)
		c_cor.append(rc)
		c_uv.append(ruv)
		ct_u2.append(ru2_t)
		cb_u2.append(ru2_b)

	var ct_n: Array = _d_normais_folha(ct_p, Vector3.UP)
	_d_emitir_grade(ct_p, ct_n, c_cor, c_uv, ct_u2)
	_d_costura_borda_pano(ct_p, cb_p, c_uv, ct_u2, cor_capa, -xf.basis.x.normalized(), true, 0)
	_d_costura_borda_pano(ct_p, cb_p, c_uv, ct_u2, cor_capa, xf.basis.x.normalized(), true, nx_c)
	_d_costura_borda_pano(ct_p, cb_p, c_uv, ct_u2, cor_capa, -xf.basis.z.normalized(), false, 0)
	_d_costura_borda_pano(ct_p, cb_p, c_uv, ct_u2, cor_capa, xf.basis.z.normalized(), false, nz_c)

	# 2. Blocos de folhas esquerdo e direito com arco real de livro aberto, linhas de tinta e nodoa.
	var hz_p: float = hz - 0.011
	var w_pag: float = hx - 0.012
	var n_u: int = 7
	var n_v: int = 3
	var h_esq: float = 0.017 if lado_nodoa > 0 else 0.013
	var h_dir: float = 0.013 if lado_nodoa > 0 else 0.017

	for lado: int in [-1, 1]:
		var s_f: float = float(lado)
		var h_lado: float = h_esq if lado < 0 else h_dir
		var tem_nodoa: bool = (lado == lado_nodoa)
		var id_pag: float = float(pag_base + (0 if lado < 0 else 1))

		var pg_p: Array = []
		var pg_c: Array = []
		var pg_uv: Array = []
		var pg_u2: Array = []

		for rv: int in range(n_v + 1):
			var vf: float = float(rv) / float(n_v)
			var v_sym: float = vf * 2.0 - 1.0
			var zl: float = v_sym * hz_p
			var rp: Array = []
			var rc: Array = []
			var ruv: Array = []
			var ru2: Array = []
			for cu: int in range(n_u + 1):
				var u: float = float(cu) / float(n_u)
				var xl: float = s_f * u * w_pag
				var y_top: float = _livro_y_pagina(u, v_sym, h_lado, semente + s_f)
				rp.append(xf * Vector3(xl, y_top, zl))
				rc.append(cor_papel)
				var ux_p: float = lerpf(0.996, 0.004, u) if lado < 0 else lerpf(0.004, 0.996, u)
				ruv.append(Vector2(id_pag + ux_p, vf))
				var ao_p: float = lerpf(0.32, 1.0, smoothstep(0.0, 0.30, u)) * lerpf(1.0, 0.90, smoothstep(0.82, 1.0, u))
				var det_p: float = 0.86 if tem_nodoa else 0.0
				ru2.append(Vector2(ao_p, det_p))
			pg_p.append(rp)
			pg_c.append(rc)
			pg_uv.append(ruv)
			pg_u2.append(ru2)

		var pg_n: Array = _d_normais_folha(pg_p, Vector3.UP)
		_d_emitir_grade(pg_p, pg_n, pg_c, pg_uv, pg_u2)

		# Bordas frente (-Z) e tras (+Z) do bloco de folhas seguindo exatamente o arco.
		for sz: float in [-1.0, 1.0]:
			var zl_b: float = sz * hz_p
			var bf_p: Array = []
			var bf_c: Array = []
			var bf_uv: Array = []
			var bf_u2: Array = []
			for ry: int in range(2):
				var fy: float = float(ry)
				var rp: Array = []
				var rc: Array = []
				var ruv: Array = []
				var ru2: Array = []
				for cu: int in range(n_u + 1):
					var u: float = float(cu) / float(n_u)
					var xl: float = s_f * u * w_pag
					var yb_l: float = 0.0052
					var yt_l: float = _livro_y_pagina(u, sz, h_lado, semente + s_f)
					var yl: float = lerpf(yb_l, yt_l, fy)
					rp.append(xf * Vector3(xl, yl, zl_b))
					rc.append(cor_miolo)
					ruv.append(Vector2(u, yl * 4.5))
					ru2.append(Vector2(lerpf(0.45, 0.95, fy) * lerpf(0.42, 1.0, smoothstep(0.0, 0.25, u)), 0.12))
				bf_p.append(rp)
				bf_c.append(rc)
				bf_uv.append(ruv)
				bf_u2.append(ru2)
			var bf_n: Array = _d_normais_folha(bf_p, xf.basis.z * sz)
			_d_emitir_grade(bf_p, bf_n, bf_c, bf_uv, bf_u2)

		# Corte externo (+-X) do bloco de folhas com leve degrau de paginas abertas.
		var ce_p: Array = []
		var ce_c: Array = []
		var ce_uv: Array = []
		var ce_u2: Array = []
		for ry: int in range(2):
			var fy: float = float(ry)
			var rp: Array = []
			var rc: Array = []
			var ruv: Array = []
			var ru2: Array = []
			for rv: int in range(n_v + 1):
				var vf: float = float(rv) / float(n_v)
				var v_sym: float = vf * 2.0 - 1.0
				var zl: float = v_sym * hz_p
				var yb_e: float = 0.0052
				var yt_e: float = _livro_y_pagina(1.0, v_sym, h_lado, semente + s_f)
				var yl: float = lerpf(yb_e, yt_e, fy)
				var xl: float = s_f * (w_pag + 0.0045 * (1.0 - fy))
				rp.append(xf * Vector3(xl, yl, zl))
				rc.append(cor_miolo)
				ruv.append(Vector2(vf, yl * 4.5))
				ru2.append(Vector2(lerpf(0.48, 0.96, fy), 0.15))
			ce_p.append(rp)
			ce_c.append(rc)
			ce_uv.append(ruv)
			ce_u2.append(ru2)
		var ce_n: Array = _d_normais_folha(ce_p, xf.basis.x * s_f)
		_d_emitir_grade(ce_p, ce_n, ce_c, ce_uv, ce_u2)

	# 3. Folha solta arqueada/semi-virada no lado oposto a nodoa (quebra completamente a silhueta reta).
	var lado_folha: int = -lado_nodoa
	var h_ref: float = h_esq if lado_folha < 0 else h_dir
	_d_folha_levantada(xf, w_pag, hz_p, lado_folha, h_ref, cor_papel, pag_base + 10, semente)

static func _livro_y_pagina(u: float, v_sym: float, h_lado: float, semente: float) -> float:
	var arco: float = 0.024 * sin(pow(u, 0.68) * PI)
	var base_curva: float = lerpf(0.010, 0.0055 + h_lado, pow(u, 0.55))
	var levanta_canto: float = 0.0048 * pow(u, 1.65) * pow(absf(v_sym), 2.0)
	var ond: float = 0.0012 * sin(u * 6.5 + v_sym * 2.2 + semente) * sin(u * PI)
	return base_curva + arco + levanta_canto + ond

func _d_folha_levantada(xf: Transform3D, w_pag: float, hz_p: float, lado: int,
		h_ref: float, cor_papel: Color, pag_id_base: int, semente: float) -> void:
	var s_f: float = float(lado)
	var n_u: int = 5
	var n_v: int = 3
	var esp_f: float = 0.0026

	var ft_p: Array = []
	var fb_p: Array = []
	var f_c: Array = []
	var f_uv_t: Array = []
	var f_uv_b: Array = []
	var f_u2_t: Array = []
	var f_u2_b: Array = []

	for rv: int in range(n_v + 1):
		var vf: float = float(rv) / float(n_v)
		var v_sym: float = vf * 2.0 - 1.0
		var zl: float = v_sym * (hz_p - 0.002)
		var rp_t: Array = []
		var rp_b: Array = []
		var rc: Array = []
		var ruv_t: Array = []
		var ruv_b: Array = []
		var ru2_t: Array = []
		var ru2_b: Array = []
		for cu: int in range(n_u + 1):
			var u: float = float(cu) / float(n_u)
			# A folha curva-se um pouco para cima e retrai levemente em X para manter o comprimento.
			var xl: float = s_f * (u * w_pag * 0.90)
			var y_bloco: float = _livro_y_pagina(u, v_sym, h_ref, semente + s_f)
			var dobra_diag: float = smoothstep(-0.65, 1.0, v_sym * 0.65 + u * 0.85)
			var elev: float = 0.025 * sin(pow(u, 0.72) * PI) + 0.022 * pow(u, 1.7) * dobra_diag
			var ym: float = y_bloco + 0.0022 + elev
			rp_t.append(xf * Vector3(xl, ym + esp_f * 0.5, zl))
			rp_b.append(xf * Vector3(xl, ym - esp_f * 0.5, zl))
			rc.append(cor_papel)
			var ux_p: float = lerpf(0.996, 0.004, u) if lado < 0 else lerpf(0.004, 0.996, u)
			ruv_t.append(Vector2(float(pag_id_base) + ux_p, vf))
			ruv_b.append(Vector2(float(pag_id_base + 1) + ux_p, vf))
			var ao_t: float = lerpf(0.45, 1.0, smoothstep(0.0, 0.30, u))
			ru2_t.append(Vector2(ao_t, 0.0))
			ru2_b.append(Vector2(ao_t * 0.74, 0.0))
		ft_p.append(rp_t)
		fb_p.append(rp_b)
		f_c.append(rc)
		f_uv_t.append(ruv_t)
		f_uv_b.append(ruv_b)
		f_u2_t.append(ru2_t)
		f_u2_b.append(ru2_b)

	var ft_n: Array = _d_normais_folha(ft_p, Vector3.UP)
	var fb_n: Array = _d_normais_folha(fb_p, Vector3.DOWN)
	_d_emitir_grade(ft_p, ft_n, f_c, f_uv_t, f_u2_t)
	_d_emitir_grade(fb_p, fb_n, f_c, f_uv_b, f_u2_b)

	_d_costura_borda_pano(ft_p, fb_p, f_uv_t, f_u2_t, cor_papel, xf.basis.x * s_f, true, n_u)
	_d_costura_borda_pano(ft_p, fb_p, f_uv_t, f_u2_t, cor_papel, -xf.basis.z.normalized(), false, 0)
	_d_costura_borda_pano(ft_p, fb_p, f_uv_t, f_u2_t, cor_papel, xf.basis.z.normalized(), false, n_v)

# ==============================================================================
# Sala 3. Balde de aduelas curvas, bordo redondo, aros batidos, rebites e asa
# ==============================================================================

func _construir_balde() -> void:
	var centro: Vector3 = Vector3(1.48, 0.0, -0.42)
	var r_bot: float = 0.180
	var r_top: float = 0.240
	var alt: float = 0.380
	var esp: float = 0.022
	var n_aduelas: int = 14
	var d_ang: float = TAU / float(n_aduelas)

	var cores_aduela: Array[String] = ["895c3a", "7a5031", "936440", "6f482c", "825736", "8d603d"]
	var cor_ferro: Color = _d_cor(COR_FERRO_BASE, MAT_FERRO, 1.0)
	var cor_batido: Color = _d_cor(COR_FERRO_BATIDO, MAT_FERRO, 1.02)
	var cor_esc: Color = _d_cor(COR_FERRO_ESC, MAT_FERRO, 1.0)
	var cor_agua: Color = _d_cor("1a2422", MAT_AGUA_BALDE, 1.0)

	# 1. 14 aduelas individuais de madeira (8 estacoes verticais enxutas: 784 tris no total).
	var est_y: PackedFloat32Array = PackedFloat32Array([
		0.000, 0.190, 0.365, 0.381, 0.363, 0.265, 0.048
	])
	var est_roff: PackedFloat32Array = PackedFloat32Array([
		0.0, 0.0, 0.0, -0.011, -esp, -esp, -esp
	])
	var est_sulco: PackedFloat32Array = PackedFloat32Array([
		1.0, 1.0, 0.88, 0.35, 0.22, 0.14, 0.05
	])
	var est_ao: PackedFloat32Array = PackedFloat32Array([
		0.62, 0.94, 0.96, 1.0, 0.86, 0.66, 0.40
	])
	var est_molh: PackedFloat32Array = PackedFloat32Array([
		1.0, 1.0, 1.0, 1.0, 0.96, 0.68, 0.54
	])
	var est_det: PackedFloat32Array = PackedFloat32Array([
		0.30, 0.16, 0.45, 0.82, 0.30, 0.15, 0.12
	])
	var est_per: PackedFloat32Array = PackedFloat32Array([
		0.00, 0.19, 0.37, 0.395, 0.42, 0.52, 0.74
	])
	var col_fang: PackedFloat32Array = PackedFloat32Array([-0.50, -0.36, 0.0, 0.36, 0.50])
	var col_dr: PackedFloat32Array = PackedFloat32Array([-0.0068, 0.0018, 0.0052, 0.0018, -0.0068])
	var col_ao: PackedFloat32Array = PackedFloat32Array([0.36, 0.92, 1.0, 0.92, 0.36])
	var col_det: PackedFloat32Array = PackedFloat32Array([0.12, 0.58, 0.18, 0.58, 0.12])

	for i: int in range(n_aduelas):
		var a_mid: float = TAU * (float(i) + 0.5) / float(n_aduelas)
		var hex_a: String = cores_aduela[i % cores_aduela.size()]
		var k_tom: float = _rng_sala.randf_range(0.92, 1.08)
		var cor_ad: Color = _d_cor(hex_a, MAT_MADEIRA, k_tom)
		var dy_b: float = _rng_sala.randf_range(-0.0030, 0.0030)

		var pts_a: Array = []
		var cors_a: Array = []
		var uvs_a: Array = []
		var uv2s_a: Array = []

		for r: int in range(est_y.size()):
			var yk: float = est_y[r] + (dy_b if (r >= 2 and r <= 4) else 0.0)
			var rk_base: float = lerpf(r_bot, r_top, clampf(yk / alt, 0.0, 1.0)) + est_roff[r]
			var s_mul: float = est_sulco[r]
			var molh: float = est_molh[r]
			var cor_r: Color = Color(cor_ad.r * molh, cor_ad.g * molh, cor_ad.b * molh, cor_ad.a)
			var rp: Array = []
			var rc: Array = []
			var ruv: Array = []
			var ru2: Array = []
			for c: int in range(5):
				var ang: float = a_mid + col_fang[c] * d_ang
				var r_loc: float = rk_base + col_dr[c] * s_mul
				rp.append(centro + Vector3(cos(ang) * r_loc, yk, sin(ang) * r_loc))
				rc.append(cor_r)
				ruv.append(Vector2(est_per[r] * 2.4 + float(i) * 0.37, float(c) * 0.068 + float(i) * 0.41))
				var ao_col: float = lerpf(1.0, col_ao[c], s_mul)
				ru2.append(Vector2(est_ao[r] * ao_col, clampf(maxf(est_det[r], col_det[c] * s_mul), 0.0, 0.95)))
			pts_a.append(rp)
			cors_a.append(rc)
			uvs_a.append(ruv)
			uv2s_a.append(ru2)

		var nrms_a: Array = _d_normais_grade(pts_a, false, false, true)
		_d_emitir_grade(pts_a, nrms_a, cors_a, uvs_a, uv2s_a)

	# 2. Fundo interno de tabuas (y=0.048) -> zero buracos!
	var cor_fundo: Color = _d_cor("5a371e", MAT_MADEIRA, 0.72)
	_d_disco_balde(centro + Vector3(0.0, 0.048, 0.0), r_bot - 0.012, 14, Vector3.UP, cor_fundo, 0.42, 0.15)

	# 3. Agua parada escura no balde (y = 0.268, raio entrando na parede interna para zero fresta).
	var y_agua: float = 0.268
	var r_agua: float = lerpf(r_bot, r_top, y_agua / alt) - esp + 0.012
	var segs_ag: int = 16
	var ag_p: Array = []
	var ag_c: Array = []
	var ag_uv: Array = []
	var ag_u2: Array = []
	var r_fracs: PackedFloat32Array = PackedFloat32Array([0.48, 1.0])
	var y_men: PackedFloat32Array = PackedFloat32Array([0.0, 0.0032])
	var ao_men: PackedFloat32Array = PackedFloat32Array([0.96, 0.44])
	for k: int in range(2):
		var rp: Array = []
		var rc: Array = []
		var ruv: Array = []
		var ru2: Array = []
		var rk: float = r_agua * r_fracs[k]
		for j: int in range(segs_ag + 1):
			var vf: float = float(j) / float(segs_ag)
			var ang: float = TAU * vf
			rp.append(centro + Vector3(cos(ang) * rk, y_agua + y_men[k], sin(ang) * rk))
			rc.append(cor_agua)
			ruv.append(Vector2(0.5 + cos(ang) * 0.5 * r_fracs[k], 0.5 + sin(ang) * 0.5 * r_fracs[k]))
			ru2.append(Vector2(ao_men[k], 0.15))
		ag_p.append(rp)
		ag_c.append(rc)
		ag_uv.append(ruv)
		ag_u2.append(ru2)
	var ag_n: Array = _d_normais_folha(ag_p, Vector3.UP)
	_d_emitir_grade(ag_p, ag_n, ag_c, ag_uv, ag_u2)
	_d_leque(
		centro + Vector3(0.0, y_agua, 0.0), Vector3.UP, cor_agua, Vector2(0.5, 0.5), Vector2(1.0, 0.10),
		ag_p[0] as Array, ag_n[0] as Array, ag_c[0] as Array, ag_uv[0] as Array, ag_u2[0] as Array, Vector3.UP
	)

	# 4. Dois aros de ferro batido com sobreposicao de emenda e rebites 3D.
	_d_balde_aro(centro, r_bot, r_top, alt, 0.098, 0.042, 0.0072, 1.92, cor_ferro, cor_batido)
	_d_balde_aro(centro, r_bot, r_top, alt, 0.304, 0.044, 0.0075, 1.62, cor_ferro, cor_batido)

	# 5. Duas orelhas de ferro forjado rebitadas + asa de ferro redonda e lisa.
	var ang_or: float = 0.22
	var dir_or: Vector3 = Vector3(cos(ang_or), 0.0, sin(ang_or))
	var tang_or: Vector3 = Vector3(-sin(ang_or), 0.0, cos(ang_or))
	var r_or_topo: float = r_top + 0.011
	var y_pino: float = alt + 0.028

	for s_or: float in [-1.0, 1.0]:
		var a_i: float = ang_or if s_or > 0.0 else (ang_or + PI)
		_d_balde_orelha(centro, r_bot, r_top, alt, a_i, r_or_topo, y_pino, cor_batido, cor_esc)

	# Arco da asa redonda (inclinado ~22 graus para -tang_or para leitura natural e linda silhueta).
	var incl_asa: float = 0.38
	var eixo_arco_y: Vector3 = (Vector3.UP * cos(incl_asa) - tang_or * sin(incl_asa)).normalized()
	var n_asa: int = 16
	var r_asa: float = r_or_topo + 0.014
	var pts_asa: Array[Vector3] = []
	var rs_asa: PackedFloat32Array = PackedFloat32Array()
	var aos_asa: PackedFloat32Array = PackedFloat32Array()
	var dets_asa: PackedFloat32Array = PackedFloat32Array()

	# Pequeno gancho saindo do olhal direito (+dir_or) ate o olhal esquerdo (-dir_or).
	var p_olhal_d: Vector3 = centro + dir_or * (r_or_topo - 0.006) + Vector3.UP * y_pino
	var p_olhal_e: Vector3 = centro - dir_or * (r_or_topo - 0.006) + Vector3.UP * y_pino
	pts_asa.append(p_olhal_d)
	rs_asa.append(0.0085)
	aos_asa.append(0.62)
	dets_asa.append(0.72)

	for k: int in range(n_asa + 1):
		var u: float = float(k) / float(n_asa)
		var th: float = lerpf(0.0, PI, u)
		var p_arco: Vector3 = centro + Vector3.UP * y_pino + dir_or * (cos(th) * r_asa) + eixo_arco_y * (sin(th) * (r_asa * 0.96))
		pts_asa.append(p_arco)
		# Engrossa suavemente no centro da empunhadura.
		var punho: float = exp(-pow((u - 0.5) / 0.16, 2.0))
		rs_asa.append(lerpf(0.0096, 0.0138, punho))
		aos_asa.append(lerpf(0.84, 1.0, sin(th)))
		dets_asa.append(lerpf(0.55, 0.16, sin(th)))

	pts_asa.append(p_olhal_e)
	rs_asa.append(0.0085)
	aos_asa.append(0.62)
	dets_asa.append(0.72)

	_d_tubo_curvo(pts_asa, rs_asa, 6, cor_ferro, aos_asa, dets_asa, false)

func _d_disco_balde(c: Vector3, raio: float, segs: int, n_dir: Vector3, cor: Color, ao_v: float, det_v: float) -> void:
	var anel_p: Array = []
	var anel_n: Array = []
	var anel_c: Array = []
	var anel_uv: Array = []
	var anel_u2: Array = []
	for j: int in range(segs + 1):
		var vf: float = float(j) / float(segs)
		var ang: float = TAU * vf
		anel_p.append(c + Vector3(cos(ang) * raio, 0.0, sin(ang) * raio))
		anel_n.append(n_dir)
		anel_c.append(cor)
		anel_uv.append(Vector2(cos(ang) * 0.25, sin(ang) * 0.25))
		anel_u2.append(Vector2(ao_v, det_v))
	_d_leque(c, n_dir, cor, Vector2.ZERO, Vector2(ao_v * 1.05, det_v),
		anel_p, anel_n, anel_c, anel_uv, anel_u2, n_dir)

func _d_balde_aro(centro: Vector3, r_bot: float, r_top: float, alt: float,
		y_c: float, h_aro: float, esp_r: float, ang_emenda: float,
		cor_aro: Color, cor_reb: Color) -> void:
	var segs_a: int = 24
	var segs_p: int = 4
	var hh: float = h_aro * 0.5
	var hr: float = esp_r * 0.5
	var r_cone_c: float = lerpf(r_bot, r_top, y_c / alt) + 0.0052
	var incl_r: float = (r_top - r_bot) / alt

	var pts: Array = []
	var cent: Array = []
	var cors: Array = []
	var uvs: Array = []
	var uv2s: Array = []

	for i: int in range(segs_a + 1):
		var uf: float = float(i) / float(segs_a)
		var ang: float = TAU * uf
		var dr: Vector3 = Vector3(cos(ang), 0.0, sin(ang))
		# Irregularidade de ferro batido + pequena sobreposicao na emenda.
		var batido: float = 0.0014 * sin(ang * 5.0 + y_c * 14.0) + 0.0009 * sin(ang * 9.0 - 1.1)
		var da_em: float = absf(wrapf(ang - ang_emenda, -PI, PI))
		var sobrep: float = 1.0 - smoothstep(0.11, 0.22, da_em)
		var r_est: float = r_cone_c + hr + batido + sobrep * 0.0042
		var c_est: Vector3 = centro + Vector3(dr.x * r_est, y_c, dr.z * r_est)
		var row_p: Array = []
		var row_c: Array = []
		var row_uv: Array = []
		var row_uv2: Array = []
		for j: int in range(segs_p + 1):
			var vf: float = float(j) / float(segs_p)
			var phi: float = TAU * vf
			var pf: Vector2 = _perfil_aro(phi, hr, hh)
			var r_inc: float = pf.y * incl_r
			row_p.append(c_est + dr * (pf.x + r_inc) + Vector3.UP * pf.y)
			row_c.append(cor_aro)
			row_uv.append(Vector2(uf * 4.0, vf))
			var cima_f: float = clampf(0.55 + 0.45 * sin(phi), 0.0, 1.0)
			var ao_v: float = lerpf(0.60, 1.0, cima_f) * lerpf(1.0, 0.80, sobrep)
			var fer_v: float = lerpf(0.24, 0.78, sobrep)
			row_uv2.append(Vector2(ao_v, fer_v))
		pts.append(row_p)
		cent.append(c_est)
		cors.append(row_c)
		uvs.append(row_uv)
		uv2s.append(row_uv2)

	var nrms: Array = _d_normais_grade(pts, true, true, false, cent)
	_d_emitir_grade(pts, nrms, cors, uvs, uv2s)

	# Dois rebites na emenda sobreposta + 3 rebites distribuidos ao redor do aro.
	var angs_reb: PackedFloat32Array = PackedFloat32Array([
		ang_emenda - 0.055, ang_emenda + 0.055,
		ang_emenda + 1.57, ang_emenda + 3.14, ang_emenda + 4.71
	])
	for k: int in range(angs_reb.size()):
		var ar: float = angs_reb[k]
		var dr_r: Vector3 = Vector3(cos(ar), 0.0, sin(ar))
		var eh_em: bool = (k < 2)
		var r_reb: float = r_cone_c + esp_r + (0.0040 if eh_em else 0.0005)
		var dy_r: float = (0.007 if k == 0 else -0.007) if eh_em else 0.0
		var p_reb: Vector3 = centro + Vector3(dr_r.x * r_reb, y_c + dy_r, dr_r.z * r_reb)
		_d_rebite(p_reb, dr_r, 0.0095, 0.0065, cor_reb, 4)

func _d_balde_orelha(centro: Vector3, r_bot: float, r_top: float, alt: float,
		ang_o: float, r_or_topo: float, y_pino: float, cor_batido: Color, cor_esc: Color) -> void:
	var dr: Vector3 = Vector3(cos(ang_o), 0.0, sin(ang_o))
	var dt: Vector3 = Vector3(-sin(ang_o), 0.0, cos(ang_o))

	# Chapinha forjada subindo do aro superior (y=0.285) ate acima do bordo (y=0.422).
	var est_y: PackedFloat32Array = PackedFloat32Array([0.284, 0.376, 0.422])
	var est_hw: PackedFloat32Array = PackedFloat32Array([0.022, 0.017, 0.011])
	var est_hr: PackedFloat32Array = PackedFloat32Array([0.0055, 0.0052, 0.0045])
	var n_perf: int = 4
	var pts: Array = []
	var cent: Array = []
	var cors: Array = []
	var uvs: Array = []
	var uv2s: Array = []

	for k: int in range(est_y.size()):
		var yk: float = est_y[k]
		var rk: float = lerpf(r_bot, r_top, minf(yk / alt, 1.0)) + 0.0115
		if yk > alt:
			rk = r_or_topo
		var c_est: Vector3 = centro + Vector3(dr.x * rk, yk, dr.z * rk)
		var rp: Array = []
		var rc: Array = []
		var ruv: Array = []
		var ru2: Array = []
		var uf: float = float(k) / float(est_y.size() - 1)
		for j: int in range(n_perf + 1):
			var vf: float = float(j) / float(n_perf)
			var phi: float = TAU * vf
			var pf: Vector2 = _perfil_aro(phi, est_hr[k], est_hw[k])
			rp.append(c_est + dr * pf.x + dt * pf.y)
			rc.append(cor_batido)
			ruv.append(Vector2(uf, vf))
			ru2.append(Vector2(lerpf(0.72, 0.98, uf), lerpf(0.65, 0.30, uf)))
		pts.append(rp)
		cent.append(c_est)
		cors.append(rc)
		uvs.append(ruv)
		uv2s.append(ru2)

	var nrms: Array = _d_normais_grade(pts, false, true, false, cent)
	_d_emitir_grade(pts, nrms, cors, uvs, uv2s)
	var ul: int = est_y.size() - 1
	_d_leque(
		centro + Vector3(dr.x * r_or_topo, 0.427, dr.z * r_or_topo), Vector3.UP, cor_batido,
		Vector2(1.0, 0.5), Vector2(0.98, 0.32),
		pts[ul] as Array, nrms[ul] as Array, cors[ul] as Array, uvs[ul] as Array, uv2s[ul] as Array, Vector3.UP
	)

	# Rebites prendendo a orelha e o pino da asa.
	var r_reb_o: float = lerpf(r_bot, r_top, 0.304 / alt) + 0.017
	_d_rebite(centro + Vector3(dr.x * r_reb_o, 0.304, dr.z * r_reb_o), dr, 0.0095, 0.0065, cor_esc, 4)
	_d_rebite(centro + Vector3(dr.x * (r_or_topo + 0.005), y_pino, dr.z * (r_or_topo + 0.005)), dr, 0.0095, 0.0065, cor_esc, 4)

# ==============================================================================
# Helper de torno em Transform3D (madeira torneada em qualquer eixo)
# ==============================================================================

func _d_torno_xf(xf: Transform3D, perfil: Array, segs: int, cor: Color,
		ao_vals: PackedFloat32Array, det_vals: PackedFloat32Array,
		uv_escala_x: float = 2.2, uv_escala_y: float = 0.45) -> void:
	var m: int = perfil.size()
	if m < 2:
		return
	var tem_polo_ini: bool = (perfil[0] as Vector2).y < 0.006
	var tem_polo_fim: bool = (perfil[m - 1] as Vector2).y < 0.006
	var r_ini: int = 1 if tem_polo_ini else 0
	var r_fim: int = (m - 2) if tem_polo_fim else (m - 1)
	if r_fim < r_ini:
		return

	var pts: Array = []
	var cors: Array = []
	var uvs: Array = []
	var uv2s: Array = []
	for r: int in range(r_ini, r_fim + 1):
		var pf: Vector2 = perfil[r] as Vector2
		var row_p: Array = []
		var row_c: Array = []
		var row_uv: Array = []
		var row_uv2: Array = []
		var ao_v: float = ao_vals[r] if r < ao_vals.size() else 0.90
		var det_v: float = det_vals[r] if r < det_vals.size() else 0.18
		for j: int in range(segs + 1):
			var u_f: float = float(j) / float(segs)
			var ang: float = TAU * u_f
			var p_loc: Vector3 = Vector3(cos(ang) * pf.y, pf.x, sin(ang) * pf.y)
			row_p.append(xf * p_loc)
			row_c.append(cor)
			row_uv.append(Vector2(pf.x * uv_escala_x, u_f * uv_escala_y))
			row_uv2.append(Vector2(ao_v, det_v))
		pts.append(row_p)
		cors.append(row_c)
		uvs.append(row_uv)
		uv2s.append(row_uv2)

	var nrms: Array = _d_normais_grade(pts, false, true, true)
	if pts.size() >= 2:
		_d_emitir_grade(pts, nrms, cors, uvs, uv2s)

	if tem_polo_ini:
		var pf0: Vector2 = perfil[0] as Vector2
		var ao0: float = ao_vals[0] if ao_vals.size() > 0 else 0.72
		var det0: float = det_vals[0] if det_vals.size() > 0 else 0.25
		var n0: Vector3 = -xf.basis.y.normalized()
		var n_anel0: Array = []
		for j: int in range(segs + 1):
			n_anel0.append(n0)
		_d_leque(
			xf * Vector3(0.0, pf0.x, 0.0), n0, cor, Vector2(pf0.x * uv_escala_x, 0.0), Vector2(ao0, det0),
			pts[0] as Array, n_anel0, cors[0] as Array, uvs[0] as Array, uv2s[0] as Array, n0
		)
	if tem_polo_fim:
		var pff: Vector2 = perfil[m - 1] as Vector2
		var aof: float = ao_vals[m - 1] if m - 1 < ao_vals.size() else 0.90
		var detf: float = det_vals[m - 1] if m - 1 < det_vals.size() else 0.20
		var nf: Vector3 = xf.basis.y.normalized()
		var n_anelf: Array = []
		for j: int in range(segs + 1):
			n_anelf.append(nf)
		var ul: int = pts.size() - 1
		_d_leque(
			xf * Vector3(0.0, pff.x, 0.0), nf, cor, Vector2(pff.x * uv_escala_x, 0.0), Vector2(aof, detf),
			pts[ul] as Array, n_anelf, cors[ul] as Array, uvs[ul] as Array, uv2s[ul] as Array, nf
		)

func _d_travessa_curva(xf: Transform3D, larg_x: float, alt_y: float, esp_z: float,
		flecha_z: float, arco_topo_y: float, segs_x: int, cor: Color, semente: float) -> void:
	var hx: float = larg_x * 0.5
	var hy: float = alt_y * 0.5
	var hz: float = esp_z * 0.5
	var ch: float = minf(0.008, minf(hy, hz) * 0.42)
	var base_zy: Array[Vector2] = [
		Vector2(-hz + ch, -hy), Vector2(hz - ch, -hy),
		Vector2(hz, -hy + ch), Vector2(hz, hy - ch),
		Vector2(hz - ch, hy), Vector2(-hz + ch, hy),
		Vector2(-hz, hy - ch), Vector2(-hz, -hy + ch),
	]
	var perim: PackedFloat32Array = PackedFloat32Array([0.0])
	for j: int in range(8):
		perim.append(perim[j] + base_zy[j].distance_to(base_zy[(j + 1) % 8]))

	var pts: Array = []
	var cent: Array = []
	var cors: Array = []
	var uvs: Array = []
	var uv2s: Array = []

	for i: int in range(segs_x + 1):
		var uf: float = float(i) / float(segs_x)
		var xl: float = lerpf(-hx, hx, uf)
		var s_arc: float = sin(uf * PI)
		var cz: float = -flecha_z * s_arc
		var cy_top: float = arco_topo_y * s_arc
		var c_loc: Vector3 = Vector3(xl, cy_top * 0.35, cz)
		var row_p: Array = []
		var row_c: Array = []
		var row_uv: Array = []
		var row_uv2: Array = []
		for j_raw: int in range(9):
			var j: int = j_raw % 8
			var p2: Vector2 = base_zy[j]
			var y_loc: float = p2.y + (cy_top if p2.y > 0.0 else cy_top * 0.22)
			var z_loc: float = cz + p2.x
			var w: float = 0.0014 * sin(xl * 11.0 + semente + float(j))
			row_p.append(xf * Vector3(xl, y_loc + w, z_loc + w * 0.5))
			row_c.append(cor)
			row_uv.append(Vector2(xl * 1.8 + semente * 0.3, perim[j_raw] * 1.6))
			var cima_f: float = clampf((p2.y / maxf(hy, 0.005)) * 0.5 + 0.5, 0.0, 1.0)
			var borda_x: float = minf(smoothstep(0.0, 0.16, uf), smoothstep(0.0, 0.16, 1.0 - uf))
			row_uv2.append(Vector2(lerpf(0.58, 0.98, cima_f) * lerpf(0.68, 1.0, borda_x), 0.72 if (j == 4 or j == 5) else 0.28))
		pts.append(row_p)
		cent.append(xf * c_loc)
		cors.append(row_c)
		uvs.append(row_uv)
		uv2s.append(row_uv2)

	var nrms: Array = _d_normais_grade(pts, false, true, false, cent)
	_d_emitir_grade(pts, nrms, cors, uvs, uv2s)

func _d_madeira_leve(xform: Transform3D, comp: float, alt: float, larg: float,
		n_seg_x: int, chanfro: float, wobble: float, cor_corpo: Color, cor_topo: Color,
		fechar_esq: bool, fechar_dir: bool, semente: float) -> void:
	var hx: float = comp * 0.5
	var hy: float = alt * 0.5
	var hz: float = larg * 0.5
	var ch: float = minf(chanfro, minf(hy, hz) * 0.44)
	var base_zy: Array[Vector2] = [
		Vector2(-hz + ch, -hy), Vector2(hz - ch, -hy),
		Vector2(hz, -hy + ch), Vector2(hz, hy - ch),
		Vector2(hz - ch, hy), Vector2(-hz + ch, hy),
		Vector2(-hz, hy - ch), Vector2(-hz, -hy + ch),
	]
	var perim: PackedFloat32Array = PackedFloat32Array([0.0])
	for j: int in range(8):
		perim.append(perim[j] + base_zy[j].distance_to(base_zy[(j + 1) % 8]))

	var pts: Array = []
	var cent: Array = []
	var cors: Array = []
	var uvs: Array = []
	var uv2s: Array = []

	for i: int in range(n_seg_x + 1):
		var uf: float = float(i) / float(n_seg_x)
		var xl: float = lerpf(-hx, hx, uf)
		var row_p: Array = []
		var row_c: Array = []
		var row_uv: Array = []
		var row_uv2: Array = []
		for j_raw: int in range(9):
			var j: int = j_raw % 8
			var p2: Vector2 = base_zy[j]
			var ent: float = sin(xl * 2.8 + semente + float(j) * 1.45) * wobble
			var z_loc: float = p2.x + signf(p2.x) * ent
			var y_loc: float = p2.y + signf(p2.y) * ent * 0.65
			row_p.append(xform * Vector3(xl, y_loc, z_loc))
			row_c.append(cor_corpo)
			row_uv.append(Vector2(xl + semente * 0.31, perim[j_raw]))
			var cima_f: float = clampf((p2.y / maxf(hy, 0.005)) * 0.5 + 0.5, 0.0, 1.0)
			row_uv2.append(Vector2(lerpf(0.56, 0.98, cima_f), 0.72))
		pts.append(row_p)
		cent.append(xform * Vector3(xl, 0.0, 0.0))
		cors.append(row_c)
		uvs.append(row_uv)
		uv2s.append(row_uv2)

	var nrms: Array = _d_normais_grade(pts, false, true, false, cent)
	_d_emitir_grade(pts, nrms, cors, uvs, uv2s)

	if fechar_esq:
		var n_e: Vector3 = -xform.basis.x.normalized()
		var anel_p: Array = pts[0] as Array
		var anel_n: Array = []
		var anel_c: Array = []
		var anel_uv: Array = []
		var anel_u2: Array = []
		for j_raw: int in range(9):
			var p2: Vector2 = base_zy[j_raw % 8]
			anel_n.append(n_e)
			anel_c.append(cor_topo)
			anel_uv.append(Vector2(p2.x, p2.y))
			anel_u2.append(Vector2(0.84, 0.55))
		_d_leque(xform * Vector3(-hx, 0.0, 0.0), n_e, cor_topo, Vector2.ZERO, Vector2(0.76, 0.25),
			anel_p, anel_n, anel_c, anel_uv, anel_u2, n_e)
	if fechar_dir:
		var n_d: Vector3 = xform.basis.x.normalized()
		var anel_p: Array = pts[n_seg_x] as Array
		var anel_n: Array = []
		var anel_c: Array = []
		var anel_uv: Array = []
		var anel_u2: Array = []
		for j_raw: int in range(9):
			var p2: Vector2 = base_zy[j_raw % 8]
			anel_n.append(n_d)
			anel_c.append(cor_topo)
			anel_uv.append(Vector2(p2.x, p2.y))
			anel_u2.append(Vector2(0.84, 0.55))
		_d_leque(xform * Vector3(hx, 0.0, 0.0), n_d, cor_topo, Vector2.ZERO, Vector2(0.76, 0.25),
			anel_p, anel_n, anel_c, anel_uv, anel_u2, n_d)

func _d_trave_leve(pa: Vector3, pb: Vector3, larg: float, prof: float, cor: Color, semente: float, n_segs: int = 2) -> void:
	var d: Vector3 = pb - pa
	var comp: float = d.length()
	if comp < 0.04:
		return
	var ux: Vector3 = d / comp
	var ref_v: Vector3 = Vector3.UP if absf(ux.y) < 0.92 else Vector3.RIGHT
	var uz: Vector3 = ux.cross(ref_v).normalized()
	var uy: Vector3 = uz.cross(ux).normalized()
	var xf: Transform3D = Transform3D(Basis(ux, uy, uz), (pa + pb) * 0.5)
	_d_madeira_leve(xf, comp, prof, larg, n_segs, minf(larg, prof) * 0.24, 0.003, cor, cor, false, false, semente)

func _d_cavilha_leve(pos: Vector3, eixo: Vector3, raio: float, saliencia: float, cor: Color) -> void:
	var n_ax: Vector3 = eixo.normalized()
	var ref_v: Vector3 = Vector3.UP if absf(n_ax.y) < 0.88 else Vector3.RIGHT
	var u_ax: Vector3 = ref_v.cross(n_ax).normalized()
	var v_ax: Vector3 = n_ax.cross(u_ax).normalized()
	var segs: int = 4
	var p_base: Array = []
	var n_base: Array = []
	var p_topo: Array = []
	var n_topo: Array = []
	var c_row: Array = []
	var uv_row: Array = []
	var u2_b: Array = []
	var u2_t: Array = []
	for j: int in range(segs + 1):
		var vf: float = float(j) / float(segs)
		var ang: float = TAU * vf
		var dr: Vector3 = u_ax * cos(ang) + v_ax * sin(ang)
		p_base.append(pos + dr * raio - n_ax * 0.004)
		n_base.append((dr * 0.92 + n_ax * 0.25).normalized())
		p_topo.append(pos + dr * (raio * 0.80) + n_ax * (saliencia * 0.78))
		n_topo.append((dr * 0.65 + n_ax * 0.76).normalized())
		c_row.append(cor)
		uv_row.append(Vector2(0.08, vf * 0.12))
		u2_b.append(Vector2(0.45, 0.25))
		u2_t.append(Vector2(0.95, 0.82))
	_d_emitir_grade([p_base, p_topo], [n_base, n_topo], [c_row, c_row], [uv_row, uv_row], [u2_b, u2_t])
	_d_leque(pos + n_ax * saliencia, n_ax, cor, Vector2(0.10, 0.06), Vector2(0.98, 0.85),
		p_topo, n_topo, c_row, uv_row, u2_t, n_ax)

# ==============================================================================
# Sala 4. Cadeira de madeira torneada e talhada com encaixes e cavilhas
# ==============================================================================

func _construir_cadeira() -> void:
	var xf: Transform3D = Transform3D(Basis(Vector3.UP, -0.52), Vector3(-0.95, 0.0, -0.95))
	var cor_est: Color = _d_cor("815233", MAT_MADEIRA, 1.0)
	var cor_est_esc: Color = _d_cor("6f462b", MAT_MADEIRA, 1.0)
	var cor_ass: Color = _d_cor("9a6842", MAT_MADEIRA, 1.0)
	var cor_topo: Color = _d_cor(COR_TOPO_CORTADO, MAT_TOPO_MADEIRA, 1.0)
	var cor_cav_e: Color = _d_cor(COR_CAVILHA_ESC, MAT_MADEIRA, 1.0)
	var cor_cav_c: Color = _d_cor(COR_CAVILHA_CLARA, MAT_MADEIRA, 1.0)

	# 1. Quatro pernas torneadas (8 lados, 8 estacoes: super enxutas e redondas).
	var perf_perna: Array = [
		Vector2(0.000, 0.021),
		Vector2(0.060, 0.026),
		Vector2(0.125, 0.021),
		Vector2(0.160, 0.031),
		Vector2(0.205, 0.022),
		Vector2(0.295, 0.028),
		Vector2(0.355, 0.023),
		Vector2(0.375, 0.031),
		Vector2(0.438, 0.031),
	]
	var ao_perna: PackedFloat32Array = PackedFloat32Array([0.60, 0.80, 0.86, 0.95, 0.84, 0.96, 0.88, 0.92, 0.72])
	var det_perna: PackedFloat32Array = PackedFloat32Array([0.45, 0.25, 0.20, 0.55, 0.22, 0.30, 0.22, 0.50, 0.35])

	for sx: float in [-0.20, 0.20]:
		for sz: float in [-0.20, 0.20]:
			var xf_p: Transform3D = xf * Transform3D(Basis.IDENTITY, Vector3(sx, 0.0, sz))
			_d_torno_xf(xf_p, perf_perna, 8, cor_est if sz > 0.0 else cor_est_esc, ao_perna, det_perna, 2.2, 0.38)

	# 2. Montantes traseiros inclinados + pinaculos torneados.
	var perf_pin: Array = [
		Vector2(0.004, 0.026),
		Vector2(0.018, 0.018),
		Vector2(0.040, 0.030),
		Vector2(0.064, 0.014),
		Vector2(0.072, 0.0),
	]
	var ao_pin: PackedFloat32Array = PackedFloat32Array([0.80, 0.74, 0.96, 1.0, 1.0])
	var det_pin: PackedFloat32Array = PackedFloat32Array([0.35, 0.25, 0.60, 0.75, 0.85])
	for sx: float in [-0.20, 0.20]:
		var pa_m: Vector3 = xf * Vector3(sx, 0.425, -0.200)
		var pb_m: Vector3 = xf * Vector3(sx, 0.942, -0.242)
		_d_trave_leve(pa_m, pb_m, 0.054, 0.054, cor_est_esc, 21.0 + sx * 13.0, 2)
		var xf_pin: Transform3D = xf * Transform3D(Basis(Vector3.RIGHT, -0.08), Vector3(sx, 0.938, -0.242))
		_d_torno_xf(xf_pin, perf_pin, 8, cor_est, ao_pin, det_pin, 2.4, 0.35)

	# 3. Quatro estirantes inferiores torneados (6 lados, visiveis em 19-perto.jpg).
	var perf_estir: Array = [
		Vector2(-0.192, 0.015),
		Vector2(-0.050, 0.015),
		Vector2(0.000, 0.023),
		Vector2(0.050, 0.015),
		Vector2(0.192, 0.015),
	]
	var ao_estir: PackedFloat32Array = PackedFloat32Array([0.62, 0.88, 0.98, 0.88, 0.62])
	var det_estir: PackedFloat32Array = PackedFloat32Array([0.25, 0.22, 0.62, 0.22, 0.25])
	for sx: float in [-0.20, 0.20]:
		var xf_el: Transform3D = xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(sx, 0.160, 0.0))
		_d_torno_xf(xf_el, perf_estir, 6, cor_est, ao_estir, det_estir, 2.4, 0.30)
	for sz: float in [-0.20, 0.20]:
		var xf_ef: Transform3D = xf * Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(0.0, 0.190, sz))
		_d_torno_xf(xf_ef, perf_estir, 6, cor_est_esc, ao_estir, det_estir, 2.4, 0.30)

	# 4. Saia de encaixe sob o assento (y = 0.402) + cavilhas.
	for sz: float in [-0.20, 0.20]:
		var xf_sf: Transform3D = xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.402, sz))
		_d_madeira_leve(xf_sf, 0.38, 0.068, 0.036, 2, 0.008, 0.003, cor_est_esc, cor_topo, false, false, 31.0 + sz * 9.0)
	for sx: float in [-0.20, 0.20]:
		var xf_sl: Transform3D = xf * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(sx, 0.402, 0.0))
		_d_madeira_leve(xf_sl, 0.38, 0.068, 0.036, 2, 0.008, 0.003, cor_est, cor_topo, false, false, 37.0 + sx * 9.0)
	for sx: float in [-0.20, 0.20]:
		for sz: float in [-0.20, 0.20]:
			var sgn_z: float = signf(sz)
			_d_cavilha_leve(xf * Vector3(sx, 0.402, sz + sgn_z * 0.028), (xf.basis.z * sgn_z).normalized(), 0.0095, 0.005, cor_cav_c)

	# 5. Assento em 3 tabuas encaixadas quentes com bordas gastas e cavilhas no topo.
	var largs_ass: PackedFloat32Array = PackedFloat32Array([0.154, 0.168, 0.152])
	var z_ass_cur: float = -0.242
	for ti: int in range(3):
		var fatia: float = largs_ass[ti]
		var zc_a: float = z_ass_cur + fatia * 0.5
		z_ass_cur += fatia + 0.005
		var k_a: float = 0.96 if ti == 1 else (1.05 if ti == 0 else 0.90)
		var cor_t: Color = Color(cor_ass.r * k_a, cor_ass.g * k_a, cor_ass.b * k_a, cor_ass.a)
		var xf_a: Transform3D = xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.458, zc_a))
		_d_madeira_leve(xf_a, 0.495, 0.044, fatia, 2, 0.011, 0.003, cor_t, cor_topo, true, true, 43.0 + float(ti) * 7.1)
	for sx: float in [-0.195, 0.195]:
		for sz: float in [-0.195, 0.195]:
			_d_cavilha_leve(xf * Vector3(sx, 0.479, sz), Vector3.UP, 0.010, 0.004, cor_cav_e)

	# 6. Encosto arqueado (2 travessas curvas + 3 ripas verticais + cavilhas).
	var xf_e1: Transform3D = xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.695, -0.221))
	_d_travessa_curva(xf_e1, 0.39, 0.072, 0.032, 0.026, 0.006, 4, cor_est, 51.2)
	var xf_e2: Transform3D = xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.880, -0.236))
	_d_travessa_curva(xf_e2, 0.39, 0.094, 0.034, 0.030, 0.018, 4, cor_est, 57.8)
	for rx: float in [-0.095, 0.0, 0.095]:
		var f_arc: float = cos(rx * PI / 0.39)
		var pa_r: Vector3 = xf * Vector3(rx, 0.715, -0.221 - 0.024 * f_arc)
		var pb_r: Vector3 = xf * Vector3(rx, 0.865, -0.236 - 0.028 * f_arc)
		_d_trave_leve(pa_r, pb_r, 0.028, 0.024, cor_est_esc, 63.0 + rx * 17.0, 1)
	for sx: float in [-0.20, 0.20]:
		var sgn_x: float = signf(sx)
		_d_cavilha_leve(xf * Vector3(sx + sgn_x * 0.026, 0.880, -0.236), (xf.basis.x * sgn_x).normalized(), 0.0095, 0.005, cor_cav_c)

# ==============================================================================
# Sala 5. Mesa tombada (tabuas talhadas, travessas, pernas torneadas e cavilhas)
# ==============================================================================

func _construir_mesa_tombada() -> void:
	# Mesma pose e dimensoes externas exatas da colisao (1.50 x 0.88 x 0.78).
	var xf: Transform3D = Transform3D(Basis(Vector3.UP, 0.56) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(-2.05, 0.44, 0.72)) * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.39, 0.0))
	var cores_tampo: Array[String] = ["8b5f3d", "7c5335", "936541", "734c30", "855a39"]
	var cor_est: Color = _d_cor("6f472c", MAT_MADEIRA, 1.0)
	var cor_est_cla: Color = _d_cor("7e5335", MAT_MADEIRA, 1.0)
	var cor_topo: Color = _d_cor(COR_TOPO_CORTADO, MAT_TOPO_MADEIRA, 1.0)
	var cor_cav_e: Color = _d_cor(COR_CAVILHA_ESC, MAT_MADEIRA, 1.0)
	var cor_cav_c: Color = _d_cor(COR_CAVILHA_CLARA, MAT_MADEIRA, 1.0)

	var comp: float = 1.50
	var prof: float = 0.88
	var alt: float = 0.78

	# 1. Tampo em 5 tabuas de larguras variadas, juntas marcadas e cavilhas visiveis.
	var pesos_t: PackedFloat32Array = PackedFloat32Array([0.165, 0.185, 0.175, 0.188, 0.167])
	var soma_t: float = 0.0
	for pt: float in pesos_t:
		soma_t += pt
	var z_cur: float = -prof * 0.5
	var h_tampo: float = 0.068
	var y_tampo_c: float = alt - h_tampo * 0.5
	var n_up_mesa: Vector3 = xf.basis.y.normalized()

	for ti: int in range(5):
		var fatia: float = prof * (pesos_t[ti] / soma_t)
		var zc: float = z_cur + fatia * 0.5
		z_cur += fatia
		var larg_t: float = fatia - 0.008
		var comp_t: float = comp + _rng_sala.randf_range(-0.008, 0.008)
		var cor_tab: Color = _d_cor(cores_tampo[ti], MAT_MADEIRA, _rng_sala.randf_range(0.95, 1.05))
		var xf_t: Transform3D = xf * Transform3D(Basis.IDENTITY, Vector3(0.0, y_tampo_c, zc))
		_d_madeira_leve(xf_t, comp_t, h_tampo, larg_t, 4, 0.013, 0.005,
			cor_tab, cor_topo, true, true, 71.0 + float(ti) * 8.3)
		for xc: float in [-0.52, 0.52]:
			var p_cav: Vector3 = xf * Vector3(xc + _rng_sala.randf_range(-0.006, 0.006), alt - 0.001, zc + _rng_sala.randf_range(-0.010, 0.010))
			_d_cavilha_leve(p_cav, n_up_mesa, 0.012, 0.0045, cor_cav_e)

	# 2. Duas travessas de reforco sob o tampo (x = +-0.52, y = 0.686).
	for xt: float in [-0.52, 0.52]:
		var xf_tr: Transform3D = xf * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(xt, 0.686, 0.0))
		_d_madeira_leve(xf_tr, 0.78, 0.056, 0.074, 2, 0.011, 0.004, cor_est, cor_topo, true, true, 91.0 + xt * 5.0)

	# 3. Saia estrutural sob o tampo (y = 0.646).
	var px_p: float = 0.615
	var pz_p: float = 0.310
	for sz: float in [-pz_p, pz_p]:
		var xf_sa: Transform3D = xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.646, sz))
		_d_madeira_leve(xf_sa, px_p * 2.0 - 0.05, 0.118, 0.044, 3, 0.010, 0.004, cor_est_cla, cor_topo, false, false, 103.0 + sz * 7.0)
	for sx: float in [-px_p, px_p]:
		var xf_sb: Transform3D = xf * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(sx, 0.646, 0.0))
		_d_madeira_leve(xf_sb, pz_p * 2.0 - 0.05, 0.118, 0.044, 2, 0.010, 0.004, cor_est, cor_topo, false, false, 111.0 + sx * 7.0)

	# 4. Quatro pernas torneadas robustas (8 lados, 9 estacoes + bloco superior de encaixe).
	var perf_pm: Array = [
		Vector2(0.000, 0.0),
		Vector2(0.006, 0.036),
		Vector2(0.060, 0.044),
		Vector2(0.110, 0.036),
		Vector2(0.155, 0.052),
		Vector2(0.220, 0.052),
		Vector2(0.255, 0.038),
		Vector2(0.405, 0.054),
		Vector2(0.500, 0.040),
		Vector2(0.578, 0.052),
	]
	var ao_pm: PackedFloat32Array = PackedFloat32Array([0.56, 0.64, 0.84, 0.80, 0.96, 0.96, 0.82, 1.0, 0.86, 0.78])
	var det_pm: PackedFloat32Array = PackedFloat32Array([0.35, 0.45, 0.30, 0.22, 0.55, 0.55, 0.22, 0.45, 0.24, 0.35])
	var b_vert: Basis = Basis(Vector3.FORWARD, PI * 0.5)

	for sx: float in [-px_p, px_p]:
		for sz: float in [-pz_p, pz_p]:
			var xf_pt: Transform3D = xf * Transform3D(Basis.IDENTITY, Vector3(sx, 0.0, sz))
			_d_torno_xf(xf_pt, perf_pm, 8, cor_est, ao_pm, det_pm, 2.0, 0.42)
			var xf_bl: Transform3D = xf * Transform3D(b_vert, Vector3(sx, 0.645, sz))
			_d_madeira_leve(xf_bl, 0.150, 0.106, 0.106, 1, 0.012, 0.003, cor_est_cla, cor_topo, false, false, 121.0 + sx * 4.0 + sz * 9.0)
			var sgn_x: float = signf(sx)
			_d_cavilha_leve(xf * Vector3(sx + sgn_x * 0.051, 0.646, sz), (xf.basis.x * sgn_x).normalized(), 0.012, 0.006, cor_cav_c)
			_d_cavilha_leve(xf * Vector3(sx + sgn_x * 0.049, 0.186, sz), (xf.basis.x * sgn_x).normalized(), 0.011, 0.006, cor_cav_c)

	# 5. Estirantes inferiores em H (y = 0.186) ligando as pernas.
	for sx: float in [-px_p, px_p]:
		var xf_el: Transform3D = xf * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(sx, 0.186, 0.0))
		_d_madeira_leve(xf_el, pz_p * 2.0 - 0.04, 0.058, 0.054, 2, 0.010, 0.004, cor_est, cor_topo, false, false, 131.0 + sx * 6.0)
	var xf_ec: Transform3D = xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.186, 0.0))
	_d_madeira_leve(xf_ec, px_p * 2.0 - 0.02, 0.062, 0.056, 3, 0.010, 0.004, cor_est_cla, cor_topo, false, false, 141.0)

# ==============================================================================
# Sala 6. Cama de lona (pernas em X com pinos, varais, lona com caimento e costura)
# ==============================================================================

static func _cama_lona_y(lx: float, lz: float) -> float:
	var u_x: float = clampf(lx / 0.370, -1.0, 1.0)
	var u_z: float = clampf(lz / 0.900, -1.0, 1.0)
	var estica_ponta: float = 1.0 - 0.50 * pow(absf(u_z), 2.3)
	var peso_corpo: float = 1.0 + 0.26 * exp(-pow((lz + 0.06) / 0.52, 2.0))
	var caimento: float = 0.072 * (1.0 - u_x * u_x) * estica_ponta * peso_corpo
	var vincos: float = (0.0042 * sin(lz * 7.2 + lx * 4.5) + 0.0028 * sin(lz * 13.5 - lx * 6.2)) * (1.0 - u_x * u_x)
	return 0.532 - caimento + vincos

func _construir_cama_lona() -> void:
	var xf: Transform3D = Transform3D(Basis(Vector3.UP, 0.38), Vector3(-3.35, 0.0, -1.85))
	var cor_mad: Color = _d_cor("7d5234", MAT_MADEIRA, 1.0)
	var cor_var: Color = _d_cor("93643e", MAT_MADEIRA, 1.0)
	var cor_topo: Color = _d_cor(COR_TOPO_CORTADO, MAT_TOPO_MADEIRA, 1.0)
	var cor_cav: Color = _d_cor(COR_CAVILHA_ESC, MAT_MADEIRA, 1.0)
	var cor_ferro: Color = _d_cor(COR_FERRO_BATIDO, MAT_FERRO, 1.0)
	var cor_lona: Color = _d_cor("d4c09a", MAT_LONA, 1.0)
	var cor_lona_in: Color = _d_cor("b4a17e", MAT_LONA, 0.90)
	var cor_trav: Color = _d_cor("876045", MAT_LONA, 1.0)

	# 1. Dois pares de pernas em X encostadas face-a-face + pino de ferro no cruzamento + travessao inferior.
	for sz: float in [-0.82, 0.82]:
		var pa1: Vector3 = xf * Vector3(-0.38, 0.012, sz - 0.025)
		var pb1: Vector3 = xf * Vector3(0.39, 0.495, sz - 0.025)
		_d_trave_leve(pa1, pb1, 0.052, 0.064, cor_mad, 151.0 + sz * 7.0, 2)
		var pa2: Vector3 = xf * Vector3(0.38, 0.012, sz + 0.025)
		var pb2: Vector3 = xf * Vector3(-0.39, 0.495, sz + 0.025)
		_d_trave_leve(pa2, pb2, 0.052, 0.064, cor_mad, 159.0 + sz * 7.0, 2)
		var n_zf: Vector3 = xf.basis.z.normalized()
		_d_rebite(xf * Vector3(0.0, 0.248, sz + 0.052), n_zf, 0.015, 0.009, cor_ferro, 4)
		_d_rebite(xf * Vector3(0.0, 0.248, sz - 0.052), -n_zf, 0.015, 0.009, cor_ferro, 4)

	var xf_ti: Transform3D = xf * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0.0, 0.248, 0.0))
	_d_madeira_leve(xf_ti, 1.66, 0.056, 0.050, 2, 0.010, 0.004, cor_mad, cor_topo, false, false, 165.0)

	# 2. Dois varais longitudinais talhados + 2 travessoes de cabeceira/pe + cavilhas.
	for sx: float in [-0.40, 0.40]:
		var xf_v: Transform3D = xf * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(sx, 0.498, 0.0))
		_d_madeira_leve(xf_v, 1.98, 0.068, 0.068, 4, 0.016, 0.004, cor_var, cor_topo, true, true, 171.0 + sx * 11.0)
		var sgn_x: float = signf(sx)
		for sz: float in [-0.82, 0.82]:
			_d_cavilha_leve(xf * Vector3(sx + sgn_x * 0.032, 0.498, sz), (xf.basis.x * sgn_x).normalized(), 0.011, 0.0055, cor_cav)
	for sz: float in [-0.88, 0.88]:
		var xf_tc: Transform3D = xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.486, sz))
		_d_madeira_leve(xf_tc, 0.78, 0.052, 0.050, 2, 0.010, 0.003, cor_mad, cor_topo, false, false, 181.0 + sz * 5.0)

	# 3. Lona pesada com caimento real, bainha abracando os varais e costura dupla (12x12 enxuta).
	var nx_l: int = 12
	var nz_l: int = 12
	var hz_l: float = 0.90
	var esp_l: float = 0.0105

	var lt_p: Array = []
	var lb_p: Array = []
	var lc_t: Array = []
	var lc_b: Array = []
	var l_uv: Array = []
	var lu2_t: Array = []
	var lu2_b: Array = []

	for r: int in range(nz_l + 1):
		var vr: float = float(r) / float(nz_l)
		var lz: float = lerpf(-hz_l, hz_l, vr)
		var rp_t: Array = []
		var rp_b: Array = []
		var rc_t: Array = []
		var rc_b: Array = []
		var ruv: Array = []
		var ru2_t: Array = []
		var ru2_b: Array = []
		for c: int in range(nx_l + 1):
			var uc: float = float(c) / float(nx_l)
			var u_sym: float = uc * 2.0 - 1.0
			var au: float = absf(u_sym)
			var sgn_u: float = signf(u_sym)
			var lx: float
			var ly: float
			var n_off: Vector3 = Vector3.UP

			if au <= 0.76:
				var u_in: float = u_sym / 0.76
				lx = u_in * 0.370
				ly = _cama_lona_y(lx, lz)
			elif au <= 0.90:
				var t_v: float = (au - 0.76) / 0.14
				lx = sgn_u * lerpf(0.370, 0.432, t_v)
				ly = lerpf(0.532, 0.539, sin(t_v * PI * 0.75)) - 0.010 * t_v * t_v
				n_off = Vector3(sgn_u * t_v * 0.55, 1.0 - t_v * 0.25, 0.0).normalized()
			else:
				var t_a: float = (au - 0.90) / 0.10
				lx = sgn_u * lerpf(0.432, 0.440, t_a)
				ly = lerpf(0.524, 0.474, t_a)
				n_off = Vector3(sgn_u * 0.94, 0.34 * (1.0 - t_a), 0.0).normalized()

			var p_mid: Vector3 = Vector3(lx, ly, lz)
			rp_t.append(xf * (p_mid + n_off * (esp_l * 0.5)))
			rp_b.append(xf * (p_mid - n_off * (esp_l * 0.5)))
			rc_t.append(cor_lona)
			rc_b.append(cor_lona_in)
			ruv.append(Vector2(uc, vr * 2.0))

			var em_costura: float = 0.0
			if (au > 0.64 and au < 0.84) or absf(lz) > 0.82:
				em_costura = 0.90
			var fundo_f: float = 1.0 - clampf((0.535 - ly) / 0.085, 0.0, 1.0)
			var ao_t: float = clampf(lerpf(0.76, 1.0, fundo_f) * (0.86 if au > 0.90 else 1.0), 0.62, 1.0)
			ru2_t.append(Vector2(ao_t, em_costura))
			ru2_b.append(Vector2(0.52, em_costura * 0.5))
		lt_p.append(rp_t)
		lb_p.append(rp_b)
		lc_t.append(rc_t)
		lc_b.append(rc_b)
		l_uv.append(ruv)
		lu2_t.append(ru2_t)
		lu2_b.append(ru2_b)

	var lt_n: Array = _d_normais_grade(lt_p, false, false, false)
	var up_w: Vector3 = xf.basis.y.normalized()
	for r: int in range(nz_l + 1):
		var nr: Array = lt_n[r] as Array
		for c: int in range(nx_l + 1):
			var n_cur: Vector3 = nr[c] as Vector3
			var u_sym: float = (float(c) / float(nx_l)) * 2.0 - 1.0
			var ref_v: Vector3 = up_w if absf(u_sym) < 0.88 else (xf.basis.x * signf(u_sym)).normalized()
			if n_cur.dot(ref_v) < 0.0:
				nr[c] = -n_cur
	var lb_n: Array = []
	for r: int in range(nz_l + 1):
		var row_in: Array = []
		var nr: Array = lt_n[r] as Array
		for c: int in range(nx_l + 1):
			row_in.append(-(nr[c] as Vector3))
		lb_n.append(row_in)

	_d_emitir_grade(lt_p, lt_n, lc_t, l_uv, lu2_t)
	_d_emitir_grade(lb_p, lb_n, lc_b, l_uv, lu2_b)
	_d_costura_borda_pano(lt_p, lb_p, l_uv, lu2_t, cor_lona, -xf.basis.y.normalized(), true, 0)
	_d_costura_borda_pano(lt_p, lb_p, l_uv, lu2_t, cor_lona, -xf.basis.y.normalized(), true, nx_l)
	_d_costura_borda_pano(lt_p, lb_p, l_uv, lu2_t, cor_lona, -xf.basis.z.normalized(), false, 0)
	_d_costura_borda_pano(lt_p, lb_p, l_uv, lu2_t, cor_lona, xf.basis.z.normalized(), false, nz_l)

	# 4. Travesseiro/rolo de lona parda amassado pousado no caimento (8x8 enxuto).
	var n_px: int = 8
	var n_pp: int = 8
	var z_trav: float = -0.66
	var hx_tr: float = 0.315
	var pts_tr: Array = []
	var cent_tr: Array = []
	var cors_tr: Array = []
	var uvs_tr: Array = []
	var uv2s_tr: Array = []

	for i: int in range(n_px + 1):
		var uf: float = float(i) / float(n_px)
		var u_sym: float = uf * 2.0 - 1.0
		var xl: float = u_sym * hx_tr
		var ponta_f: float = pow(clampf(1.0 - absf(u_sym), 0.0, 1.0), 0.38)
		var amassa_cab: float = 1.0 - 0.24 * exp(-pow(u_sym / 0.38, 2.0))
		var ry_k: float = maxf(0.015, 0.072 * ponta_f * amassa_cab)
		var rz_k: float = maxf(0.018, 0.114 * ponta_f * (1.0 + 0.08 * (1.0 - amassa_cab)))
		var y_base_t: float = _cama_lona_y(xl, z_trav) + 0.004
		var c_loc: Vector3 = Vector3(xl, y_base_t + ry_k * 0.86, z_trav)
		var row_p: Array = []
		var row_c: Array = []
		var row_uv: Array = []
		var row_uv2: Array = []
		for j: int in range(n_pp + 1):
			var vf: float = float(j) / float(n_pp)
			var phi: float = TAU * vf
			var sp: float = sin(phi)
			var cp: float = cos(phi)
			var dy_p: float = sp * ry_k * (0.82 if sp < 0.0 else 1.0)
			var dz_p: float = cp * rz_k
			var vinco_p: float = 0.003 * sin(phi * 3.0 + u_sym * 5.0) * ponta_f
			row_p.append(xf * Vector3(xl, c_loc.y + dy_p + vinco_p, c_loc.z + dz_p))
			row_c.append(cor_trav)
			row_uv.append(Vector2(uf, vf))
			var ao_p: float = lerpf(0.46, 1.0, clampf(0.55 + 0.45 * sp, 0.0, 1.0))
			var det_p: float = 0.85 if (absf(u_sym) > 0.82 or absf(sp) < 0.16) else 0.12
			row_uv2.append(Vector2(ao_p, det_p))
		pts_tr.append(row_p)
		cent_tr.append(xf * c_loc)
		cors_tr.append(row_c)
		uvs_tr.append(row_uv)
		uv2s_tr.append(row_uv2)

	var nrms_tr: Array = _d_normais_grade(pts_tr, false, true, false, cent_tr)
	_d_emitir_grade(pts_tr, nrms_tr, cors_tr, uvs_tr, uv2s_tr)
	var n_tl: Vector3 = -xf.basis.x.normalized()
	var n_tr: Vector3 = xf.basis.x.normalized()
	var c0_tr: Vector3 = (cent_tr[0] as Vector3) + n_tl * 0.010
	var c1_tr: Vector3 = (cent_tr[n_px] as Vector3) + n_tr * 0.010
	_d_leque(c0_tr, n_tl, cor_trav, Vector2(0.0, 0.5), Vector2(0.66, 0.85),
		pts_tr[0] as Array, nrms_tr[0] as Array, cors_tr[0] as Array, uvs_tr[0] as Array, uv2s_tr[0] as Array, n_tl)
	_d_leque(c1_tr, n_tr, cor_trav, Vector2(1.0, 0.5), Vector2(0.66, 0.85),
		pts_tr[n_px] as Array, nrms_tr[n_px] as Array, cors_tr[n_px] as Array, uvs_tr[n_px] as Array, uv2s_tr[n_px] as Array, n_tr)

# ==============================================================================
# Sala 7. Candeia de latao tombada (redonda e lisa, rebordo e asa redonda)
# ==============================================================================

func _construir_candeia_latao() -> void:
	# Mesma pose exata do original para alinhar com ChamaCandeia e LuzCandeia.
	var xf: Transform3D = Transform3D(Basis(Vector3.UP, 0.65) * Basis(Vector3.BACK, 1.32), POS_CANDEIA + Vector3(0.0, 0.07, 0.0))
	var xf_c: Transform3D = xf * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.14, 0.0))
	var cor_lat: Color = _d_cor("d29c46", MAT_LATAO, 1.0)
	var cor_esc: Color = _d_cor("b37d32", MAT_LATAO, 0.92)

	# Corpo de latao torneado redondo e liso (16 lados) com base, bojo, gargalo e rebordo.
	var perf: Array = [
		Vector2(0.000, 0.0),
		Vector2(0.004, 0.088),
		Vector2(0.018, 0.094),
		Vector2(0.032, 0.080),
		Vector2(0.068, 0.106),
		Vector2(0.118, 0.098),
		Vector2(0.158, 0.062),
		Vector2(0.184, 0.068),
		Vector2(0.228, 0.088),
		Vector2(0.246, 0.092),
		Vector2(0.254, 0.074),
		Vector2(0.278, 0.048),
		Vector2(0.300, 0.036),
		Vector2(0.296, 0.0),
	]
	var ao_c: PackedFloat32Array = PackedFloat32Array([0.56, 0.70, 0.92, 0.72, 0.98, 1.0, 0.72, 0.88, 0.96, 1.0, 0.80, 0.92, 0.96, 0.42])
	var det_c: PackedFloat32Array = PackedFloat32Array([0.45, 0.40, 0.25, 0.65, 0.14, 0.16, 0.62, 0.35, 0.18, 0.22, 0.55, 0.38, 0.45, 0.78])
	_d_torno_xf(xf_c, perf, 16, cor_lat, ao_c, det_c, 3.0, 1.0)

	# Asa curva redonda de latao presa do bojo ao gargalo/bocal.
	var pts_asa: Array[Vector3] = [
		xf_c * Vector3(0.084, 0.078, 0.0),
		xf_c * Vector3(0.132, 0.088, 0.0),
		xf_c * Vector3(0.160, 0.128, 0.0),
		xf_c * Vector3(0.154, 0.178, 0.0),
		xf_c * Vector3(0.122, 0.214, 0.0),
		xf_c * Vector3(0.078, 0.226, 0.0),
	]
	var rs_asa: PackedFloat32Array = PackedFloat32Array([0.011, 0.010, 0.0105, 0.0105, 0.010, 0.011])
	var aos_asa: PackedFloat32Array = PackedFloat32Array([0.65, 0.90, 1.0, 1.0, 0.90, 0.65])
	var dets_asa: PackedFloat32Array = PackedFloat32Array([0.60, 0.24, 0.18, 0.18, 0.26, 0.60])
	_d_tubo_curvo(pts_asa, rs_asa, 6, cor_esc, aos_asa, dets_asa, false)

# ==============================================================================
# Sala 8. Corda enrolada no chao (fibra torcida em espiral + ponta desfiada)
# ==============================================================================

func _construir_corda_enrolada() -> void:
	var centro: Vector3 = Vector3(1.95, 0.0, 1.35)
	var cor_c: Color = _d_cor(COR_CORDA_BASE, MAT_CORDA, 0.95)
	var cor_n: Color = _d_cor(COR_CORDA_NO, MAT_CORDA, 0.94)

	var pts: Array[Vector3] = []
	var rs: PackedFloat32Array = PackedFloat32Array()
	var aos: PackedFloat32Array = PackedFloat32Array()
	var dets: PackedFloat32Array = PackedFloat32Array()

	# 4 voltas helicoidais organicas em 2 camadas assentadas no chao + ponta solta estendida.
	var n_espiral: int = 38
	for i: int in range(n_espiral):
		var u: float = float(i) / float(n_espiral - 1)
		var volta: float = u * 4.0
		var ang: float = volta * TAU + 0.4
		var camada_f: float = floor(volta * 0.5)
		var rad_base: float
		var y_c: float
		if volta < 2.0:
			rad_base = lerpf(0.355, 0.265, volta * 0.5)
			y_c = 0.029 + 0.003 * sin(ang * 2.0)
		else:
			var v2: float = (volta - 2.0) * 0.5
			rad_base = lerpf(0.335, 0.265, v2)
			y_c = lerpf(0.076, 0.122, v2) + 0.004 * sin(ang * 3.0)
		var ond_r: float = 0.011 * sin(ang * 2.0 + camada_f * 1.4)
		var r_cur: float = rad_base + ond_r
		pts.append(centro + Vector3(cos(ang) * r_cur, y_c, sin(ang) * r_cur))
		rs.append(0.030)
		aos.append(lerpf(0.68, 0.98, clampf(y_c / 0.12, 0.0, 1.0)))
		dets.append(0.14)

	# Ponta solta descendo da ultima volta e escorregando pelo chao em direcao a sala.
	var p_ult: Vector3 = pts[pts.size() - 1]
	var pts_cauda: Array[Vector3] = [
		p_ult.lerp(centro + Vector3(-0.34, 0.075, 0.22), 0.55),
		centro + Vector3(-0.42, 0.030, 0.28),
		centro + Vector3(-0.56, 0.028, 0.20),
		centro + Vector3(-0.68, 0.027, 0.08),
	]
	for k: int in range(pts_cauda.size()):
		pts.append(pts_cauda[k])
		rs.append(lerpf(0.029, 0.024, float(k) / 3.0))
		aos.append(0.92)
		dets.append(lerpf(0.18, 0.65, float(k) / 3.0))

	_d_corda_torcida(pts, rs, 6, 0.18, cor_c, aos, dets, false)

	# 3 mechas desfiadas na ponta solta no chao.
	var p_fim: Vector3 = pts[pts.size() - 1]
	var dir_fim: Vector3 = (p_fim - pts[pts.size() - 2]).normalized()
	var lat_fim: Vector3 = Vector3(-dir_fim.z, 0.0, dir_fim.x)
	for m_i: int in range(3):
		var off_l: float = (float(m_i) - 1.0) * 0.042
		var pm: Array[Vector3] = [
			p_fim,
			p_fim + dir_fim * 0.055 + lat_fim * (off_l * 0.45) + Vector3.UP * 0.004,
			p_fim + dir_fim * 0.115 + lat_fim * off_l - Vector3.UP * 0.008,
		]
		_d_corda_torcida(pm, PackedFloat32Array([0.013, 0.009, 0.005]), 4, 0.08, cor_n if m_i == 1 else cor_c,
			PackedFloat32Array([0.75, 0.90, 0.96]), PackedFloat32Array([0.45, 0.80, 1.0]), true)

# ==============================================================================
# Sala 9. Fogareiro frio de ferro fundido com pes curvos, portinhola e chamine
# ==============================================================================

func _construir_fogareiro() -> void:
	var xf: Transform3D = Transform3D(Basis(Vector3.UP, 0.32), Vector3(-2.15, 0.0, -3.55))
	var cor_f: Color = _d_cor(COR_FERRO_ESC, MAT_FERRO, 0.92)
	var cor_f2: Color = _d_cor(COR_FERRO_BASE, MAT_FERRO, 1.0)
	var cor_bat: Color = _d_cor(COR_FERRO_BATIDO, MAT_FERRO, 1.02)
	var cor_carv: Color = _d_cor(COR_PAVIO, MAT_PAVIO, 1.0)

	# 1. Quatro pes curvos de ferro fundido apoiados sobre a laje de pedra (y = 0.04).
	for i: int in range(4):
		var a: float = float(i) * PI * 0.5 + PI * 0.25
		var dr: Vector3 = Vector3(cos(a), 0.0, sin(a))
		var pts_pe: Array[Vector3] = [
			xf * (dr * 0.36 + Vector3.UP * 0.040),
			xf * (dr * 0.38 + Vector3.UP * 0.095),
			xf * (dr * 0.34 + Vector3.UP * 0.175),
			xf * (dr * 0.28 + Vector3.UP * 0.255),
		]
		_d_tubo_curvo(pts_pe, PackedFloat32Array([0.036, 0.028, 0.026, 0.034]), 6, cor_f,
			PackedFloat32Array([0.55, 0.80, 0.88, 0.65]), PackedFloat32Array([0.65, 0.35, 0.30, 0.72]), false)

	# 2. Corpo cilindrico abaulado com molduras batidas e tampo com rebordo (14 lados).
	var perf_fog: Array = [
		Vector2(0.215, 0.0),
		Vector2(0.220, 0.335),
		Vector2(0.258, 0.425),
		Vector2(0.295, 0.405),
		Vector2(0.540, 0.420),
		Vector2(0.790, 0.395),
		Vector2(0.845, 0.442),
		Vector2(0.885, 0.442),
		Vector2(0.892, 0.355),
		Vector2(0.886, 0.0),
	]
	var ao_fog: PackedFloat32Array = PackedFloat32Array([0.45, 0.56, 0.86, 0.76, 0.96, 0.86, 0.98, 1.0, 0.84, 0.65])
	var det_fog: PackedFloat32Array = PackedFloat32Array([0.55, 0.62, 0.40, 0.58, 0.24, 0.32, 0.48, 0.35, 0.52, 0.68])
	_d_torno_xf(xf, perf_fog, 14, cor_f, ao_fog, det_fog, 2.0, 1.0)

	# 3. Portinhola frontal da fornalha em relevo com dobradicas, trinco e rebites.
	var xf_port: Transform3D = xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.535, 0.408))
	_d_madeira_leve(xf_port, 0.29, 0.25, 0.045, 1, 0.012, 0.002, cor_f2, cor_f2, true, true, 201.0)
	var n_zf: Vector3 = xf.basis.z.normalized()
	for sy: float in [-0.075, 0.075]:
		_d_rebite(xf * Vector3(-0.125, 0.535 + sy, 0.432), n_zf, 0.014, 0.010, cor_bat, 4)
		_d_rebite(xf * Vector3(0.110, 0.535 + sy, 0.432), n_zf, 0.010, 0.007, cor_bat, 4)
	# Puxador/trinco da portinhola.
	_d_rebite(xf * Vector3(0.095, 0.535, 0.436), n_zf, 0.016, 0.018, cor_bat, 4)

	# 4. Cinco carvoes frios no topo (sem chama!).
	var perf_c: Array = [Vector2(-0.025, 0.0), Vector2(-0.010, 0.048), Vector2(0.018, 0.040), Vector2(0.036, 0.0)]
	var ao_cv: PackedFloat32Array = PackedFloat32Array([0.5, 0.8, 0.95, 1.0])
	var det_cv: PackedFloat32Array = PackedFloat32Array([0.2, 0.5, 0.8, 0.95])
	for ci: int in range(5):
		var cx: float = _rng_sala.randf_range(-0.16, 0.16)
		var cz: float = _rng_sala.randf_range(-0.16, 0.16)
		var xf_cv: Transform3D = xf * Transform3D(Basis(Vector3.UP, float(ci) * 1.3), Vector3(cx, 0.905, cz))
		_d_torno_xf(xf_cv, perf_c, 5, cor_carv, ao_cv, det_cv, 2.0, 1.0)

	# 5. Chamine redonda lisa com 2 abracadeiras e joelho suave entrando na parede.
	var pts_ch: Array[Vector3] = [
		xf * Vector3(0.0, 0.86, -0.14),
		xf * Vector3(0.0, 1.55, -0.14),
		xf * Vector3(0.0, 2.25, -0.14),
		xf * Vector3(0.0, 2.72, -0.14),
		xf * Vector3(-0.06, 2.88, -0.26),
		xf * Vector3(-0.16, 2.96, -0.52),
		xf * Vector3(-0.35, 3.05, -1.15),
	]
	var rs_ch: PackedFloat32Array = PackedFloat32Array([0.112, 0.098, 0.098, 0.098, 0.100, 0.098, 0.098])
	var aos_ch: PackedFloat32Array = PackedFloat32Array([0.62, 0.92, 0.95, 0.94, 0.90, 0.88, 0.80])
	var dets_ch: PackedFloat32Array = PackedFloat32Array([0.75, 0.30, 0.28, 0.38, 0.45, 0.35, 0.45])
	_d_tubo_curvo(pts_ch, rs_ch, 10, cor_f, aos_ch, dets_ch, false)
	# Duas abracadeiras/anéis de emenda da chamine.
	for y_an: float in [1.55, 2.28]:
		var xf_an: Transform3D = xf * Transform3D(Basis.IDENTITY, Vector3(0.0, y_an, -0.14))
		var perf_an: Array = [Vector2(-0.025, 0.098), Vector2(-0.022, 0.112), Vector2(0.022, 0.112), Vector2(0.025, 0.098)]
		_d_torno_xf(xf_an, perf_an, 10, cor_bat, PackedFloat32Array([0.65, 0.95, 0.95, 0.65]), PackedFloat32Array([0.75, 0.42, 0.42, 0.75]), 1.0, 1.0)

# ==============================================================================
# Sala 10. Prateleira de madeira talhada com 8 frascos e jarras variados
# ==============================================================================

func _construir_prateleira_e_frascos() -> void:
	var xf: Transform3D = Transform3D(Basis(Vector3.UP, -0.48), Vector3(2.25, 0.0, -3.95))
	var cor_mont: Color = _d_cor("754b2e", MAT_MADEIRA, 1.0)
	var cor_prat: Color = _d_cor("8e5e3b", MAT_MADEIRA, 1.0)
	var cor_topo: Color = _d_cor(COR_TOPO_CORTADO, MAT_TOPO_MADEIRA, 1.0)
	var cor_cav: Color = _d_cor(COR_CAVILHA_CLARA, MAT_MADEIRA, 1.0)
	var b_vert: Basis = Basis(Vector3.FORWARD, PI * 0.5)

	# 1. Dois montantes laterais talhados (y = 0.0..2.30; -hx e o topo em b_vert).
	for sx: float in [-0.72, 0.72]:
		var xf_m: Transform3D = xf * Transform3D(b_vert, Vector3(sx, 1.15, 0.0))
		_d_madeira_leve(xf_m, 2.30, 0.078, 0.42, 3, 0.014, 0.004, cor_mont, cor_topo, true, false, 221.0 + sx * 9.0)

	# 2. Quatro prateleiras com bordas gastas, maos-francesas e cavilhas.
	var ys_p: PackedFloat32Array = PackedFloat32Array([0.12, 0.76, 1.40, 2.04])
	for pi: int in range(ys_p.size()):
		var py: float = ys_p[pi]
		var xf_pr: Transform3D = xf * Transform3D(Basis.IDENTITY, Vector3(0.0, py, 0.0))
		_d_madeira_leve(xf_pr, 1.52, 0.056, 0.44, 3, 0.011, 0.004, cor_prat, cor_topo, true, true, 231.0 + float(pi) * 7.3)
		for sx: float in [-0.72, 0.72]:
			var sgn_x: float = signf(sx)
			_d_cavilha_leve(xf * Vector3(sx + sgn_x * 0.038, py, 0.14), (xf.basis.x * sgn_x).normalized(), 0.011, 0.005, cor_cav)
			if pi == 1 or pi == 2:
				var pa_mf: Vector3 = xf * Vector3(sx, py - 0.18, 0.10)
				var pb_mf: Vector3 = xf * Vector3(sx - sgn_x * 0.18, py - 0.025, 0.10)
				_d_trave_leve(pa_mf, pb_mf, 0.036, 0.038, cor_mont, 245.0 + float(pi) * 5.0 + sx * 3.0, 1)

	# 3. Duas travessas traseiras em X estabilizando a estante.
	_d_trave_leve(xf * Vector3(-0.70, 0.18, -0.19), xf * Vector3(0.70, 2.00, -0.19), 0.032, 0.055, cor_mont, 261.0, 2)
	_d_trave_leve(xf * Vector3(0.70, 0.18, -0.19), xf * Vector3(-0.70, 2.00, -0.19), 0.032, 0.055, cor_mont, 267.0, 2)

	# 4. Oito frascos e jarras variados (mesmas posicoes e paleta; formas distintas + rolhas + asas).
	# [pos_local, escala, hex, tipo (0=jarra_asa, 1=garrafa_rolha, 2=pote_largo, 3=frasco_botica)]
	var frascos: Array = [
		[Vector3(-0.46, 0.788, 0.00), 0.58, "b85c36", 0],
		[Vector3(0.10, 0.788, 0.04),  0.48, "4a6c6f", 1],
		[Vector3(0.48, 0.788, -0.02), 0.52, "8e6e48", 2],
		[Vector3(-0.38, 1.428, 0.02), 0.46, "5c7a52", 3],
		[Vector3(0.02, 1.428, -0.03), 0.62, "b37b42", 0],
		[Vector3(0.45, 1.428, 0.03),  0.44, "3d5d75", 1],
		[Vector3(-0.22, 2.068, 0.00), 0.50, "c56033", 2],
		[Vector3(0.32, 2.068, -0.02), 0.44, "6c5b74", 3],
	]
	var cor_rolha: Color = _d_cor("9a764c", MAT_MADEIRA, 0.95)
	for fi: int in range(frascos.size()):
		var fr: Array = frascos[fi] as Array
		var fp: Vector3 = fr[0] as Vector3
		var esc: float = float(fr[1])
		var cor_fr: Color = _d_cor(str(fr[2]), MAT_CERAMICA, 1.0)
		var tipo_f: int = int(fr[3])
		var xf_f: Transform3D = xf * Transform3D(Basis(Vector3.UP, float(fi) * 0.95), fp)
		_d_frasco(xf_f, esc, cor_fr, cor_rolha, tipo_f)

func _d_frasco(xf: Transform3D, esc: float, cor_fr: Color, cor_rolha: Color, tipo_f: int) -> void:
	var perf: Array
	var ao_f: PackedFloat32Array
	var det_f: PackedFloat32Array
	if tipo_f == 0:
		# Jarra bojuda com boca acentuada e asa lateral.
		perf = [
			Vector2(0.0, 0.145 * esc), Vector2(0.22 * esc, 0.255 * esc),
			Vector2(0.42 * esc, 0.135 * esc), Vector2(0.50 * esc, 0.175 * esc),
			Vector2(0.56 * esc, 0.155 * esc), Vector2(0.52 * esc, 0.0),
		]
		ao_f = PackedFloat32Array([0.58, 0.96, 0.78, 0.98, 0.94, 0.40])
		det_f = PackedFloat32Array([0.20, 0.65, 0.45, 0.85, 0.70, 0.15])
	elif tipo_f == 1:
		# Garrafao de gargalo estreito com rolha de cortica.
		perf = [
			Vector2(0.0, 0.170 * esc), Vector2(0.24 * esc, 0.215 * esc),
			Vector2(0.38 * esc, 0.190 * esc), Vector2(0.48 * esc, 0.078 * esc),
			Vector2(0.62 * esc, 0.088 * esc), Vector2(0.60 * esc, 0.0),
		]
		ao_f = PackedFloat32Array([0.58, 0.94, 0.98, 0.82, 0.96, 0.45])
		det_f = PackedFloat32Array([0.30, 0.78, 0.85, 0.65, 0.82, 0.20])
	elif tipo_f == 2:
		# Pote largo de barro com rebordo grosso.
		perf = [
			Vector2(0.0, 0.175 * esc), Vector2(0.24 * esc, 0.260 * esc),
			Vector2(0.43 * esc, 0.210 * esc), Vector2(0.51 * esc, 0.235 * esc),
			Vector2(0.54 * esc, 0.195 * esc), Vector2(0.49 * esc, 0.0),
		]
		ao_f = PackedFloat32Array([0.55, 0.94, 0.88, 1.0, 0.92, 0.36])
		det_f = PackedFloat32Array([0.18, 0.50, 0.40, 0.72, 0.60, 0.12])
	else:
		# Frasco de botica de ombro marcado com rolha.
		perf = [
			Vector2(0.0, 0.165 * esc), Vector2(0.34 * esc, 0.175 * esc),
			Vector2(0.44 * esc, 0.085 * esc), Vector2(0.58 * esc, 0.095 * esc),
			Vector2(0.56 * esc, 0.0),
		]
		ao_f = PackedFloat32Array([0.58, 0.96, 0.82, 0.96, 0.45])
		det_f = PackedFloat32Array([0.35, 0.82, 0.65, 0.88, 0.20])

	_d_torno_xf(xf, perf, 8, cor_fr, ao_f, det_f, 2.2, 1.0)

	if tipo_f == 0:
		# Asa lateral curva da jarra.
		var pts_a: Array[Vector3] = [
			xf * Vector3(0.21 * esc, 0.23 * esc, 0.0),
			xf * Vector3(0.33 * esc, 0.31 * esc, 0.0),
			xf * Vector3(0.29 * esc, 0.45 * esc, 0.0),
			xf * Vector3(0.15 * esc, 0.49 * esc, 0.0),
		]
		_d_tubo_curvo(pts_a, PackedFloat32Array([0.026 * esc, 0.022 * esc, 0.022 * esc, 0.025 * esc]), 5, cor_fr,
			PackedFloat32Array([0.70, 0.96, 0.96, 0.72]), PackedFloat32Array([0.4, 0.6, 0.6, 0.4]), false)
	elif tipo_f == 1 or tipo_f == 3:
		# Rolha de cortica no gargalo.
		var y_r: float = (0.59 if tipo_f == 1 else 0.55) * esc
		var perf_r: Array = [
			Vector2(y_r, 0.056 * esc), Vector2(y_r + 0.08 * esc, 0.068 * esc), Vector2(y_r + 0.085 * esc, 0.0),
		]
		_d_torno_xf(xf, perf_r, 6, cor_rolha, PackedFloat32Array([0.72, 0.96, 1.0]), PackedFloat32Array([0.45, 0.65, 0.70]), 2.0, 0.5)

# ==============================================================================
# Sala 11. Casaco de marinheiro no gancho de ferro (pregas, gola, mangas e botoes)
# ==============================================================================

func _construir_casaco_gancho() -> void:
	var xf: Transform3D = Transform3D(Basis(Vector3.UP, 0.08), Vector3(0.35, 1.88, -(RAIO - 0.22)))
	var cor_ferro: Color = _d_cor(COR_FERRO_BATIDO, MAT_FERRO, 1.0)
	var cor_cas: Color = _d_cor("263952", MAT_LONA, 1.0)
	var cor_gola: Color = _d_cor("344b68", MAT_LONA, 1.0)
	var cor_bot: Color = _d_cor("cfa04e", MAT_LATAO, 1.0)

	# 1. Chapa de ferro na parede com 2 rebites + gancho curvo forjado.
	var xf_ch: Transform3D = xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -0.155))
	_d_madeira_leve(xf_ch, 0.065, 0.16, 0.024, 1, 0.008, 0.001, cor_ferro, cor_ferro, true, true, 271.0)
	var n_zf: Vector3 = xf.basis.z.normalized()
	_d_rebite(xf * Vector3(0.0, 0.052, -0.142), n_zf, 0.011, 0.007, cor_ferro, 4)
	_d_rebite(xf * Vector3(0.0, -0.052, -0.142), n_zf, 0.011, 0.007, cor_ferro, 4)

	var pts_g: Array[Vector3] = [
		xf * Vector3(0.0, 0.00, -0.145),
		xf * Vector3(0.0, -0.01, 0.02),
		xf * Vector3(0.0, 0.01, 0.095),
		xf * Vector3(0.0, 0.065, 0.125),
		xf * Vector3(0.0, 0.098, 0.112),
	]
	_d_tubo_curvo(pts_g, PackedFloat32Array([0.018, 0.016, 0.015, 0.014, 0.010]), 6, cor_ferro,
		PackedFloat32Array([0.60, 0.85, 0.92, 0.96, 1.0]), PackedFloat32Array([0.65, 0.32, 0.28, 0.35, 0.55]), true)

	# 2. Corpo do casaco pendurado pelo colarinho com pregas verticais pesadas (12 lados x 5 passos).
	var est_y: PackedFloat32Array = PackedFloat32Array([-1.03, -0.78, -0.48, -0.22, -0.06, 0.03])
	var est_rx: PackedFloat32Array = PackedFloat32Array([0.245, 0.225, 0.205, 0.175, 0.105, 0.044])
	var est_rz: PackedFloat32Array = PackedFloat32Array([0.130, 0.120, 0.112, 0.098, 0.072, 0.038])
	var est_cz: PackedFloat32Array = PackedFloat32Array([0.055, 0.060, 0.065, 0.070, 0.075, 0.088])
	var est_pr: PackedFloat32Array = PackedFloat32Array([0.024, 0.022, 0.018, 0.012, 0.005, 0.0])
	var segs_c: int = 12

	var pts_c: Array = []
	var cent_c: Array = []
	var cors_c: Array = []
	var uvs_c: Array = []
	var uv2s_c: Array = []

	for k: int in range(est_y.size()):
		var yk: float = est_y[k]
		var rxk: float = est_rx[k]
		var rzk: float = est_rz[k]
		var czk: float = est_cz[k]
		var prk: float = est_pr[k]
		var uf: float = float(k) / float(est_y.size() - 1)
		var rp: Array = []
		var rc: Array = []
		var ruv: Array = []
		var ru2: Array = []
		for j: int in range(segs_c + 1):
			var vf: float = float(j) / float(segs_c)
			var ang: float = TAU * vf
			var prega: float = sin(ang * 5.0 + 0.7) * 0.65 + sin(ang * 3.0 - 0.5) * 0.35
			var px: float = cos(ang) * (rxk + prk * prega)
			var pz: float = czk + sin(ang) * (rzk + prk * prega * 0.8)
			var dy_b: float = (0.016 * sin(ang * 3.0 + 0.4)) if k == 0 else 0.0
			rp.append(xf * Vector3(px, yk + dy_b, pz))
			rc.append(cor_cas)
			ruv.append(Vector2(vf, uf * 1.4))
			var ao_p: float = clampf(lerpf(0.60, 1.0, 0.5 + 0.5 * prega) * lerpf(0.84, 1.0, uf), 0.45, 1.0)
			ru2.append(Vector2(ao_p, 0.08))
		pts_c.append(rp)
		cent_c.append(xf * Vector3(0.0, yk, czk))
		cors_c.append(rc)
		uvs_c.append(ruv)
		uv2s_c.append(ru2)

	var nrms_c: Array = _d_normais_grade(pts_c, false, true, true)
	_d_emitir_grade(pts_c, nrms_c, cors_c, uvs_c, uv2s_c)
	# Fecha o topo (dobra sobre o gancho) e a bainha inferior escura.
	var n_top_c: Array = []
	var n_bot_c: Array = []
	for j: int in range(segs_c + 1):
		n_top_c.append(Vector3.UP)
		n_bot_c.append(Vector3.DOWN)
	_d_leque(xf * Vector3(0.0, 0.042, 0.092), Vector3.UP, cor_gola, Vector2(0.5, 1.0), Vector2(0.95, 0.15),
		pts_c[5] as Array, n_top_c, cors_c[5] as Array, uvs_c[5] as Array, uv2s_c[5] as Array, Vector3.UP)
	_d_leque(xf * Vector3(0.0, -0.96, 0.055), Vector3.DOWN, cor_cas, Vector2(0.5, 0.0), Vector2(0.32, 0.10),
		pts_c[0] as Array, n_bot_c, cors_c[0] as Array, uvs_c[0] as Array, uv2s_c[0] as Array, Vector3.DOWN)

	# 3. Gola dobrada caindo na frente do casaco.
	var perf_gol: Array = [Vector2(-0.18, 0.125), Vector2(-0.07, 0.118), Vector2(0.00, 0.070)]
	_d_torno_xf(xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.082)), perf_gol, 8, cor_gola,
		PackedFloat32Array([0.82, 0.98, 0.92]), PackedFloat32Array([0.75, 0.15, 0.15]), 1.5, 0.8)

	# 4. Duas mangas moles pendendo com dobra natural de cotovelo e punho.
	for sx: float in [-1.0, 1.0]:
		var pts_m: Array[Vector3] = [
			xf * Vector3(sx * 0.135, -0.15, 0.075),
			xf * Vector3(sx * 0.195, -0.36, 0.092),
			xf * Vector3(sx * 0.235, -0.58, 0.112),
			xf * Vector3(sx * 0.252, -0.78, 0.098),
			xf * Vector3(sx * 0.256, -0.84, 0.094),
		]
		var rs_m: PackedFloat32Array = PackedFloat32Array([0.074, 0.068, 0.062, 0.056, 0.060])
		_d_tubo_curvo(pts_m, rs_m, 6, cor_cas, PackedFloat32Array([0.75, 0.92, 0.96, 0.90, 0.82]),
			PackedFloat32Array([0.10, 0.10, 0.12, 0.15, 0.78]), true)

	# 5. Tres botoes de latao na aba frontal do casaco (acompanhando a silhueta).
	var bots: Array = [Vector2(-0.30, 0.178), Vector2(-0.48, 0.186), Vector2(-0.66, 0.192)]
	for bp: Vector2 in bots:
		_d_rebite(xf * Vector3(0.028, bp.x, bp.y), n_zf, 0.015, 0.008, cor_bot, 4)

# ==============================================================================
# Sala 12. Chao de tabuas com larguras variadas, juntas gastas e pregos de ferro
# ==============================================================================

func _construir_chao() -> void:
	var rng_ch: RandomNumberGenerator = RandomNumberGenerator.new()
	rng_ch.seed = 4421
	var xf_tap_inv: Transform3D = _tapete_xf().affine_inverse()
	var cores_chao: Array[String] = ["846144", "74543a", "906c4b", "6b4d35", "7e5c3f", "8b6747"]
	var cor_prego: Color = _d_cor(COR_FERRO_ESC, MAT_FERRO, 0.85)
	var pad_w: PackedFloat32Array = PackedFloat32Array([0.34, 0.24, 0.44, 0.28, 0.39, 0.23, 0.46, 0.31, 0.26, 0.41])

	var z_cur: float = RAIO + 0.04
	var z_min: float = -(RAIO + 0.04)
	var fila_i: int = 0
	var pregos_colocados: int = 0

	# Percorre da frente (mais perto da camera) para o fundo, priorizando os pregos visiveis.
	while z_cur > z_min + 0.14:
		var w_base: float = pad_w[fila_i % pad_w.size()] + rng_ch.randf_range(-0.022, 0.022)
		var z_prox: float = maxf(z_min, z_cur - w_base)
		if z_prox - z_min < 0.16:
			z_prox = z_min
		var w_fila: float = z_cur - z_prox
		var zc: float = (z_cur + z_prox) * 0.5
		var x_lim: float = sqrt(maxf(0.0, (RAIO + 0.08) * (RAIO + 0.08) - zc * zc))
		fila_i += 1
		z_cur = z_prox
		if x_lim < 0.36:
			continue

		# Divide a fileira em 2 a 4 tabuas com juntas transversais alternadas entre fileiras.
		var n_cortes: int = 4 if x_lim > 4.2 else (3 if x_lim > 2.6 else 2)
		var desv_fila: float = 0.48 if (fila_i % 2 == 0) else -0.42
		var x0: float = -x_lim
		for c_i: int in range(n_cortes):
			var frac: float = float(c_i + 1) / float(n_cortes)
			var x1: float
			if c_i == n_cortes - 1:
				x1 = x_lim
			else:
				x1 = clampf(lerpf(-x_lim, x_lim, frac) + desv_fila + rng_ch.randf_range(-0.34, 0.34), x0 + 0.48, x_lim - 0.48)
			var junta_x: float = rng_ch.randf_range(0.0018, 0.0028)
			var junta_z: float = rng_ch.randf_range(0.0020, 0.0030)
			var tx0: float = x0 + junta_x
			var tx1: float = x1 - junta_x
			var tz0: float = (zc - w_fila * 0.5) + junta_z
			var tz1: float = (zc + w_fila * 0.5) - junta_z
			if tx1 - tx0 > 0.32 and tz1 - tz0 > 0.16:
				var hex_t: String = cores_chao[(fila_i * 3 + c_i) % cores_chao.size()]
				var cor_tab: Color = _d_cor(hex_t, MAT_CHAO, rng_ch.randf_range(0.91, 1.09))
				var y_top: float = rng_ch.randf_range(-0.0024, -0.0005)
				var sem_t: float = float(fila_i) * 4.37 + float(c_i) * 1.91
				_d_tabua_chao(tx0, tx1, tz0, tz1, y_top, cor_tab, sem_t)

				# Pregos de ferro forjado em pares junto as juntas transversais e barrotes (fora do tapete).
				var xs_prego: PackedFloat32Array = PackedFloat32Array()
				if c_i > 0:
					xs_prego.append(tx0 + 0.050)
				if c_i < n_cortes - 1:
					xs_prego.append(tx1 - 0.050)
				# Barrotes intermediarios na zona visivel em 19-perto.jpg e 12-dentro.jpg.
				if zc > -0.20 and zc < 2.40:
					if tx0 < -0.95 and tx1 > -0.60:
						xs_prego.append(-0.78)
					if tx0 < 0.72 and tx1 > 1.08:
						xs_prego.append(0.90)
				var larg_eff: float = tz1 - tz0
				for xp: float in xs_prego:
					if pregos_colocados >= 144:
						break
					for sz_p: float in [-0.28, 0.28]:
						if pregos_colocados >= 144:
							break
						var zp: float = zc + sz_p * larg_eff + rng_ch.randf_range(-0.008, 0.008)
						var p_cand: Vector3 = Vector3(xp + rng_ch.randf_range(-0.008, 0.008), y_top, zp)
						if p_cand.x * p_cand.x + p_cand.z * p_cand.z > 4.88 * 4.88:
							continue
						var pl_t: Vector3 = xf_tap_inv * p_cand
						if absf(pl_t.x) < 1.24 and absf(pl_t.z) < 0.88:
							continue
						_d_prego_chao(p_cand, rng_ch.randf_range(0.0, TAU), cor_prego)
						pregos_colocados += 1
			x0 = x1

func _d_tabua_chao(x0: float, x1: float, z0: float, z1: float, y_top: float, cor_tab: Color, sem: float) -> void:
	var comp: float = x1 - x0
	var larg: float = z1 - z0
	var ch_z: float = minf(0.0065, larg * 0.08)
	var ch_x: float = minf(0.0055, comp * 0.06)
	var y_j: float = -0.0065
	var z_mid: float = (z0 + z1) * 0.5

	var zs: PackedFloat32Array = PackedFloat32Array([z0, z0 + ch_z, z_mid, z1 - ch_z, z1])
	var ys_z: PackedFloat32Array = PackedFloat32Array([y_j, y_top, y_top, y_top, y_j])
	var aos_z: PackedFloat32Array = PackedFloat32Array([0.48, 0.94, 0.98, 0.94, 0.48])
	var dets_z: PackedFloat32Array = PackedFloat32Array([0.12, 0.58, 0.14, 0.58, 0.12])

	var xq0: float = x0 + ch_x
	var xq1: float = x1 - ch_x

	# Corpo principal com chanfro em meia-esquadria nos 4 cantos (topo + 2 chanfros longitudinais, 8 tris).
	var pts: Array = []
	var cors: Array = []
	var uvs: Array = []
	var uv2s: Array = []
	for rz: int in range(5):
		var zr: float = zs[rz]
		var yr: float = ys_z[rz]
		var eh_borda_ext: bool = (rz == 0 or rz == 4)
		var xr0: float = x0 if eh_borda_ext else xq0
		var xr1: float = x1 if eh_borda_ext else xq1
		var rp: Array = [Vector3(xr0, yr, zr), Vector3(xr1, yr, zr)]
		var rc: Array = [cor_tab, cor_tab]
		var ruv: Array = [
			Vector2((xr0 - x0) + sem, (zr - z0) + sem * 0.37),
			Vector2((xr1 - x0) + sem, (zr - z0) + sem * 0.37),
		]
		var ru2: Array = [Vector2(aos_z[rz], dets_z[rz]), Vector2(aos_z[rz], dets_z[rz])]
		pts.append(rp)
		cors.append(rc)
		uvs.append(ruv)
		uv2s.append(ru2)

	var nrms: Array = _d_normais_folha(pts, Vector3.UP)
	_d_emitir_grade(pts, nrms, cors, uvs, uv2s)

	# Dois chanfros transversais em meia-esquadria nas pontas x0 e x1 (fecham os 4 cantos sem frestas, 4 tris).
	var za: float = z0 + ch_z
	var zb: float = z1 - ch_z
	for lado: int in [0, 1]:
		var x_in: float = xq0 if lado == 0 else xq1
		var x_out: float = x0 if lado == 0 else x1
		var n_ch: Vector3 = Vector3(-0.62 if lado == 0 else 0.62, 0.78, 0.0).normalized()
		var r0_p: Array = [Vector3(x_in, y_top, za), Vector3(x_in, y_top, zb)]
		var r1_p: Array = [Vector3(x_out, y_j, z0), Vector3(x_out, y_j, z1)]
		var r_n: Array = [n_ch, n_ch]
		var r_c: Array = [cor_tab, cor_tab]
		var r0_uv: Array = [Vector2((x_in - x0) + sem, ch_z + sem * 0.37), Vector2((x_in - x0) + sem, (larg - ch_z) + sem * 0.37)]
		var r1_uv: Array = [Vector2((x_out - x0) + sem, sem * 0.37), Vector2((x_out - x0) + sem, larg + sem * 0.37)]
		var r0_u2: Array = [Vector2(0.94, 0.58), Vector2(0.94, 0.58)]
		var r1_u2: Array = [Vector2(0.48, 0.12), Vector2(0.48, 0.12)]
		_d_emitir_grade([r0_p, r1_p], [r_n, r_n], [r_c, r_c], [r0_uv, r1_uv], [r0_u2, r1_u2])

func _d_prego_chao(pos: Vector3, ang: float, cor: Color) -> void:
	# Cabeca de prego forjado em piramide achatada de 4 tris (area > 4e-5 m2).
	var hw: float = 0.0062
	var h: float = 0.0032
	var ca: float = cos(ang)
	var sa: float = sin(ang)
	var ux: Vector3 = Vector3(ca, 0.0, sa) * hw
	var uz: Vector3 = Vector3(-sa, 0.0, ca) * hw
	var anel_p: Array = [
		pos - ux - uz - Vector3.UP * 0.0006,
		pos + ux - uz - Vector3.UP * 0.0006,
		pos + ux + uz - Vector3.UP * 0.0006,
		pos - ux + uz - Vector3.UP * 0.0006,
		pos - ux - uz - Vector3.UP * 0.0006,
	]
	var anel_n: Array = [
		(-ux - uz + Vector3.UP * 0.012).normalized(),
		(ux - uz + Vector3.UP * 0.012).normalized(),
		(ux + uz + Vector3.UP * 0.012).normalized(),
		(-ux + uz + Vector3.UP * 0.012).normalized(),
		(-ux - uz + Vector3.UP * 0.012).normalized(),
	]
	var anel_c: Array = [cor, cor, cor, cor, cor]
	var anel_uv: Array = [Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0), Vector2(0.0, 0.0)]
	var anel_u2: Array = [Vector2(0.48, 0.65), Vector2(0.48, 0.65), Vector2(0.48, 0.65), Vector2(0.48, 0.65), Vector2(0.48, 0.65)]
	_d_leque(pos + Vector3.UP * h, Vector3.UP, cor, Vector2(0.5, 0.5), Vector2(1.0, 0.25),
		anel_p, anel_n, anel_c, anel_uv, anel_u2, Vector3.UP)

# ==============================================================================
# Escada em caracol e restos de degraus detalhados (no EscadaEVigas, SHADER_TORRE)
# ==============================================================================

func _construir_escada_detalhada(pai: Node3D) -> void:
	_dv.clear()
	_dn.clear()
	_dc.clear()
	_duv.clear()
	_duv2.clear()
	_dix.clear()

	_rng_escada.seed = 7719
	var cores_deg: Array[String] = ["926640", "825937", "9b6e46", "785132", "8a603b"]
	var cor_mf: Color = _d_cor("613c24", MAT_MADEIRA, 1.0)
	var cor_mf_topo: Color = _d_cor("593a22", MAT_TOPO_MADEIRA, 0.96)
	var cor_poste: Color = _d_cor("7c4e2f", MAT_MADEIRA, 1.0)
	var cor_corr: Color = _d_cor("ae7a47", MAT_MADEIRA, 1.0)
	var cor_topo: Color = _d_cor("6d4b30", MAT_TOPO_MADEIRA, 0.95)
	var cor_frat: Color = _d_cor("b68d5c", MAT_TOPO_MADEIRA, 1.0)
	var cor_cav: Color = _d_cor(COR_CAVILHA_ESC, MAT_MADEIRA, 1.0)

	# 1. 24 degraus intactos (ate 6,0 m): pranchas gastas no meio, arestas lascadas, maos-francesas talhadas e postes.
	var pts_cor: Array[Vector3] = []
	var rs_cor: PackedFloat32Array = PackedFloat32Array()
	var aos_cor: PackedFloat32Array = PackedFloat32Array()
	var dets_cor: PackedFloat32Array = PackedFloat32Array()
	var pts_banzo: Array[Vector3] = []

	var perf_poste: Array = [
		Vector2(-0.03, 0.040),
		Vector2(0.84, 0.036),
		Vector2(0.92, 0.043),
		Vector2(0.955, 0.026),
		Vector2(0.968, 0.0),
	]
	var ao_poste: PackedFloat32Array = PackedFloat32Array([0.56, 0.94, 0.98, 1.0, 1.0])
	var det_poste: PackedFloat32Array = PackedFloat32Array([0.36, 0.25, 0.55, 0.72, 0.80])

	var ang_ant: float = 0.0
	var y_ant: float = 0.0
	for i: int in range(24):
		var d: Dictionary = degrau_info(i)
		var pos: Vector3 = d["pos"] as Vector3
		var ang: float = float(d["ang"])
		var eh_patamar: bool = (i == 23)
		var larg_x: float = 1.15 if eh_patamar else 0.94
		var xf_d: Transform3D = Transform3D(Basis(Vector3.UP, ang), pos)

		var n_pr: int = 3 if eh_patamar else 2
		var x_cur: float = -larg_x * 0.5
		for p_i: int in range(n_pr):
			var w_p: float = (larg_x / float(n_pr)) * (1.06 if p_i == 1 else (0.94 if n_pr == 3 else (1.05 if p_i == 0 else 0.95)))
			if p_i == n_pr - 1:
				w_p = larg_x * 0.5 - x_cur
			var xc_p: float = x_cur + w_p * 0.5
			x_cur += w_p
			var cor_d: Color = _d_cor(cores_deg[(i + p_i * 2) % cores_deg.size()], MAT_TABUA_TOPO, _rng_escada.randf_range(0.93, 1.07))
			var z0_p: float = -0.80 + _rng_escada.randf_range(-0.012, 0.012)
			_d_prancha_degrau(xf_d, xc_p, w_p - 0.012, z0_p, 1.12, 0.105, 0.0055, cor_d, cor_topo, float(i) * 5.7 + float(p_i) * 2.3)
			if eh_patamar:
				_d_cavilha_leve(xf_d * Vector3(xc_p, 0.0, -0.58), Vector3.UP, 0.012, 0.0038, cor_cav)
				_d_cavilha_leve(xf_d * Vector3(xc_p, 0.0, 0.42), Vector3.UP, 0.012, 0.0038, cor_cav)

		# Mao-francesa talhada com recorte curvo sob cada degrau.
		_d_mao_francesa_talhada(xf_d, 0.98, -0.68, -0.58, -0.095, 0.12, 0.135, cor_mf, cor_mf_topo, float(i) * 3.1)

		# Postes torneados/chanfrados do corrimao.
		if i % 2 == 0 or eh_patamar:
			var xf_pt: Transform3D = xf_d * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -0.74))
			_d_torno_xf(xf_pt, perf_poste, 6, cor_poste, ao_poste, det_poste, 2.0, 0.35)

		# Pontos do corrimao helicoidal redondo liso (com ponto medio por degrau para curva suave).
		var r_cor: float = 4.35 - 0.74
		var p_cor: Vector3 = Vector3(sin(ang) * r_cor, pos.y + 0.92, cos(ang) * r_cor)
		if i == 0:
			var ang_pre: float = ang - 0.08
			pts_cor.append(Vector3(sin(ang_pre) * r_cor, pos.y + 0.85, cos(ang_pre) * r_cor))
			rs_cor.append(0.038)
			aos_cor.append(0.84)
			dets_cor.append(0.55)
		else:
			var ang_mid: float = (ang_ant + ang) * 0.5
			var y_mid: float = (y_ant + pos.y) * 0.5 + 0.92
			pts_cor.append(Vector3(sin(ang_mid) * r_cor, y_mid, cos(ang_mid) * r_cor))
			rs_cor.append(0.044)
			aos_cor.append(0.96)
			dets_cor.append(0.45)
		pts_cor.append(p_cor)
		rs_cor.append(0.044)
		aos_cor.append(0.96)
		dets_cor.append(0.45)
		ang_ant = ang
		y_ant = pos.y

		var r_par: float = 5.02
		pts_banzo.append(Vector3(sin(ang) * r_par, pos.y - 0.11, cos(ang) * r_par))

	# Corrimao helicoidal continuo redondo e liso (8 lados circulares).
	_d_tubo_curvo(pts_cor, rs_cor, 8, cor_corr, aos_cor, dets_cor, true)

	# Longarina continua junto a parede (secao retangular de 4 faces visiveis).
	_d_longarina_escada(pts_banzo, 0.14, 0.22, cor_mf)

	# 2. Tres restos de degraus partidos acima dos 6 m (pranchas quebradas em farpa + mao-francesa talhada).
	var restos: Array = [27, 32, 37]
	for ri: int in range(restos.size()):
		var idx_r: int = int(restos[ri])
		var dr: Dictionary = degrau_info(idx_r)
		var pr: Vector3 = dr["pos"] as Vector3
		var ar: float = float(dr["ang"])
		var xf_r: Transform3D = Transform3D(Basis(Vector3.UP, ar), pr)
		var w_tot: float = 0.78
		for p_i: int in range(2):
			var xc_r: float = -0.195 if p_i == 0 else 0.195
			var z_q: float = (0.02 if p_i == 0 else 0.18) + _rng_escada.randf_range(-0.06, 0.06)
			var cor_r: Color = _d_cor(cores_deg[(ri * 2 + p_i) % cores_deg.size()], MAT_TABUA_TOPO, _rng_escada.randf_range(0.90, 1.06))
			_d_prancha_quebrada(xf_r, xc_r, w_tot * 0.5 - 0.012, z_q, 1.12, 0.105, cor_r, cor_frat, float(idx_r) * 4.1 + float(p_i) * 7.3)
		_d_mao_francesa_talhada(xf_r, 1.02, -0.62, 0.16, -0.095, 0.12, 0.135, cor_mf, cor_mf_topo, float(idx_r) * 2.9)

	if _dix.is_empty():
		return
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _dv
	arrays[Mesh.ARRAY_NORMAL] = _dn
	arrays[Mesh.ARRAY_COLOR] = _dc
	arrays[Mesh.ARRAY_TEX_UV] = _duv
	arrays[Mesh.ARRAY_TEX_UV2] = _duv2
	arrays[Mesh.ARRAY_INDEX] = _dix

	var malha_esc: ArrayMesh = ArrayMesh.new()
	malha_esc.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mat_esc: ShaderMaterial = ShaderMaterial.new()
	mat_esc.shader = SHADER_TORRE
	malha_esc.surface_set_material(0, mat_esc)

	var inst: MeshInstance3D = MeshInstance3D.new()
	inst.name = "EscadaEVigas"
	inst.mesh = malha_esc
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	pai.add_child(inst)

	_dv.clear()
	_dn.clear()
	_dc.clear()
	_duv.clear()
	_duv2.clear()
	_dix.clear()

func _d_prancha_degrau(xf: Transform3D, x_c: float, larg_x: float, z0: float, z1: float,
		esp: float, gasto_meio: float, cor_tab: Color, cor_topo: Color, sem: float) -> void:
	var hx: float = larg_x * 0.5
	var ch: float = minf(0.018, hx * 0.25)
	# Secao de 6 pontos chanfrados (quinas superiores bem gastas, 30 tris por prancha).
	var base_xy: Array[Vector2] = [
		Vector2(-hx, -esp),
		Vector2(hx, -esp),
		Vector2(hx, -ch),
		Vector2(hx - ch, 0.0),
		Vector2(-hx + ch, 0.0),
		Vector2(-hx, -ch),
	]
	var perim: PackedFloat32Array = PackedFloat32Array([0.0])
	for j: int in range(6):
		perim.append(perim[j] + base_xy[j].distance_to(base_xy[(j + 1) % 6]))

	var zs: PackedFloat32Array = PackedFloat32Array([z0, lerpf(z0, z1, 0.42), z1])
	var pts: Array = []
	var cent: Array = []
	var cors: Array = []
	var uvs: Array = []
	var uv2s: Array = []

	for k: int in range(3):
		var zk: float = zs[k]
		var eh_frente: bool = (k == 0)
		var eh_meio: bool = (k == 1)
		var row_p: Array = []
		var row_c: Array = []
		var row_uv: Array = []
		var row_uv2: Array = []
		for j_raw: int in range(7):
			var j: int = j_raw % 6
			var p2: Vector2 = base_xy[j]
			var lx: float = x_c + p2.x
			var ly: float = p2.y
			var lz: float = zk
			var eh_topo_j: bool = (j == 3 or j == 4)
			if eh_meio and eh_topo_j:
				# Leve concavidade de pisada gasta no meio do degrau (dentro de +-1 cm).
				ly -= gasto_meio
			if eh_frente:
				# Aresta frontal ligeiramente lascada/irregular.
				var lasca: float = 0.011 * sin(sem * 1.7 + float(j) * 2.1)
				lz += lasca
				if eh_topo_j:
					ly -= 0.003 * absf(sin(sem + float(j)))
			row_p.append(xf * Vector3(lx, ly, lz))
			row_c.append(cor_tab)
			row_uv.append(Vector2(lz + sem * 0.29, perim[j_raw]))
			var ao_v: float = 0.98 if eh_topo_j else (0.76 if (j == 2 or j == 5) else 0.48)
			var det_v: float = (1.0 if eh_meio else 0.58) if eh_topo_j else 0.14
			row_uv2.append(Vector2(ao_v, det_v))
		pts.append(row_p)
		cent.append(xf * Vector3(x_c, -esp * 0.5, zk))
		cors.append(row_c)
		uvs.append(row_uv)
		uv2s.append(row_uv2)

	var nrms: Array = _d_normais_grade(pts, false, true, false, cent)
	_d_emitir_grade(pts, nrms, cors, uvs, uv2s)

	# Tampa frontal (-Z) em veio de topo de madeira.
	var n_fr: Vector3 = -xf.basis.z.normalized()
	var anel_n: Array = []
	var anel_c: Array = []
	var anel_uv: Array = []
	var anel_u2: Array = []
	for j_raw: int in range(7):
		var p2: Vector2 = base_xy[j_raw % 6]
		anel_n.append(n_fr)
		anel_c.append(cor_topo)
		anel_uv.append(Vector2(p2.x, p2.y + esp * 0.5))
		anel_u2.append(Vector2(0.84, 0.55))
	_d_leque(xf * Vector3(x_c, -esp * 0.5, z0), n_fr, cor_topo, Vector2.ZERO, Vector2(0.76, 0.25),
		pts[0] as Array, anel_n, anel_c, anel_uv, anel_u2, n_fr)

func _d_prancha_quebrada(xf: Transform3D, x_c: float, larg_x: float, z_quebra: float, z_parede: float,
		esp: float, cor_tab: Color, cor_frat: Color, sem: float) -> void:
	# Prancha partida em farpas/lascas na ponta livre para os restos de degraus acima dos 6 m.
	var hx: float = larg_x * 0.5
	var ch: float = minf(0.016, hx * 0.24)
	var base_xy: Array[Vector2] = [
		Vector2(-hx, -esp),
		Vector2(hx, -esp),
		Vector2(hx, -ch),
		Vector2(hx - ch, 0.0),
		Vector2(-hx + ch, 0.0),
		Vector2(-hx, -ch),
	]
	var perim: PackedFloat32Array = PackedFloat32Array([0.0])
	for j: int in range(6):
		perim.append(perim[j] + base_xy[j].distance_to(base_xy[(j + 1) % 6]))

	var f_esq_b: float = -0.065 * sin(sem + 0.5)
	var f_dir_b: float = 0.065 * cos(sem * 1.3)
	var f_dir_t: float = 0.055 * sin(sem * 2.1 + 1.0)
	var f_esq_t: float = -0.075 * cos(sem * 0.9 + 0.4)
	var fratura_z: PackedFloat32Array = PackedFloat32Array([
		f_esq_b,
		f_dir_b,
		lerpf(f_dir_b, f_dir_t, 0.80),
		f_dir_t,
		f_esq_t,
		lerpf(f_esq_b, f_esq_t, 0.80),
	])
	var fratura_media: float = (f_esq_b + f_dir_b + f_dir_t + f_esq_t) * 0.25
	var zs: PackedFloat32Array = PackedFloat32Array([z_quebra, lerpf(z_quebra, z_parede, 0.45), z_parede])
	var pts: Array = []
	var cent: Array = []
	var cors: Array = []
	var uvs: Array = []
	var uv2s: Array = []

	for k: int in range(3):
		var zk: float = zs[k]
		var row_p: Array = []
		var row_c: Array = []
		var row_uv: Array = []
		var row_uv2: Array = []
		for j_raw: int in range(7):
			var j: int = j_raw % 6
			var p2: Vector2 = base_xy[j]
			var lx: float = x_c + p2.x
			var ly: float = p2.y
			var lz: float = zk + (fratura_z[j] if k == 0 else (fratura_z[j] * 0.22 if k == 1 else 0.0))
			if k == 0 and (j == 3 or j == 4):
				ly -= 0.006 * absf(sin(sem + float(j)))
			row_p.append(xf * Vector3(lx, ly, lz))
			row_c.append(cor_tab)
			row_uv.append(Vector2(lz + sem * 0.31, perim[j_raw]))
			var eh_topo_j: bool = (j == 3 or j == 4)
			row_uv2.append(Vector2(0.95 if eh_topo_j else 0.56, 0.85 if (k == 0 or eh_topo_j) else 0.16))
		pts.append(row_p)
		cent.append(xf * Vector3(x_c, -esp * 0.5, zk))
		cors.append(row_c)
		uvs.append(row_uv)
		uv2s.append(row_uv2)

	var nrms: Array = _d_normais_grade(pts, false, true, false, cent)
	_d_emitir_grade(pts, nrms, cors, uvs, uv2s)

	# Ponta da madeira partida (fratura irregular clara em farpa).
	var n_fr: Vector3 = -xf.basis.z.normalized()
	var anel_n: Array = []
	var anel_c: Array = []
	var anel_uv: Array = []
	var anel_u2: Array = []
	for j_raw: int in range(7):
		var p2: Vector2 = base_xy[j_raw % 6]
		anel_n.append(n_fr)
		anel_c.append(cor_frat)
		anel_uv.append(Vector2(p2.x, p2.y + esp * 0.5))
		anel_u2.append(Vector2(0.88, 0.72))
	_d_leque(xf * Vector3(x_c, -esp * 0.5, z_quebra + fratura_media - 0.045), n_fr, cor_frat, Vector2.ZERO, Vector2(0.92, 0.45),
		pts[0] as Array, anel_n, anel_c, anel_uv, anel_u2, n_fr)

func _d_mao_francesa_talhada(xf: Transform3D, z_par: float, y_par: float, z_fre: float, y_fre: float,
		larg: float, prof: float, cor_mad: Color, cor_topo: Color, sem: float) -> void:
	# Mao-francesa talhada com arco concavo na face inferior e tampa frontal fechada (42 tris).
	var pa: Vector3 = Vector3(0.0, y_par, z_par)
	var pb: Vector3 = Vector3(0.0, y_fre, z_fre)
	var d: Vector3 = pb - pa
	var comp: float = d.length()
	if comp < 0.08:
		return
	var u_dir: Vector3 = d / comp
	# Normal no plano YZ apontando para cima-frente (perpendicular a u_dir).
	var n_up: Vector3 = Vector3(0.0, -u_dir.z, u_dir.y).normalized()
	if n_up.y < 0.0:
		n_up = -n_up

	var ts: PackedFloat32Array = PackedFloat32Array([0.0, 0.32, 0.66, 1.0])
	var prof_f: PackedFloat32Array = PackedFloat32Array([1.22, 0.64, 0.66, 0.98])
	var hx: float = larg * 0.5
	var ch: float = 0.018

	var pts: Array = []
	var cent: Array = []
	var cors: Array = []
	var uvs: Array = []
	var uv2s: Array = []

	for k: int in range(4):
		var t: float = ts[k]
		var c_topo: Vector3 = pa.lerp(pb, t)
		var h_loc: float = prof * prof_f[k]
		var c_mid: Vector3 = c_topo - n_up * (h_loc * 0.5)
		var sec: Array[Vector2] = [
			Vector2(-hx + ch, -h_loc),
			Vector2(hx - ch, -h_loc),
			Vector2(hx, -h_loc + ch),
			Vector2(hx, 0.0),
			Vector2(-hx, 0.0),
			Vector2(-hx, -h_loc + ch),
		]
		var rp: Array = []
		var rc: Array = []
		var ruv: Array = []
		var ru2: Array = []
		for j_raw: int in range(7):
			var j: int = j_raw % 6
			var s2: Vector2 = sec[j]
			var p_loc: Vector3 = c_topo + Vector3(s2.x, 0.0, 0.0) + n_up * s2.y
			rp.append(xf * p_loc)
			rc.append(cor_mad)
			ruv.append(Vector2(t * comp + sem * 0.25, float(j_raw) * 0.08))
			var baixo_f: float = 1.0 if (j == 0 or j == 1) else 0.0
			ru2.append(Vector2(lerpf(0.86, 0.52, baixo_f), 0.72 if (j == 0 or j == 1 or j == 2 or j == 5) else 0.20))
		pts.append(rp)
		cent.append(xf * c_mid)
		cors.append(rc)
		uvs.append(ruv)
		uv2s.append(ru2)

	var nrms: Array = _d_normais_grade(pts, false, true, false, cent)
	_d_emitir_grade(pts, nrms, cors, uvs, uv2s)

	# Fecha a ponta frontal da mao-francesa para nao parecer oca quando vista de baixo.
	var n_tip: Vector3 = (xf.basis * u_dir).normalized()
	var h_tip: float = prof * prof_f[3]
	var c_tip: Vector3 = xf * (pb - n_up * (h_tip * 0.5))
	var tip_n: Array = []
	var tip_c: Array = []
	var tip_uv: Array = []
	var tip_u2: Array = []
	for j_raw: int in range(7):
		var ang_u: float = TAU * float(j_raw) / 6.0
		tip_n.append(n_tip)
		tip_c.append(cor_topo)
		tip_uv.append(Vector2(cos(ang_u) * hx, sin(ang_u) * h_tip * 0.5))
		tip_u2.append(Vector2(0.76, 0.40))
	_d_leque(c_tip, n_tip, cor_topo, Vector2.ZERO, Vector2(0.72, 0.22),
		pts[3] as Array, tip_n, tip_c, tip_uv, tip_u2, n_tip)

func _d_longarina_escada(pts_c: Array[Vector3], larg_r: float, alt_y: float, cor_mad: Color) -> void:
	var m: int = pts_c.size()
	if m < 2:
		return
	var hr: float = larg_r * 0.5
	var hy: float = alt_y * 0.5
	var pts: Array = []
	var cent: Array = []
	var cors: Array = []
	var uvs: Array = []
	var uv2s: Array = []

	for i: int in range(m):
		var pc: Vector3 = pts_c[i]
		var dr: Vector3 = Vector3(pc.x, 0.0, pc.z).normalized()
		var rp: Array = []
		var rc: Array = []
		var ruv: Array = []
		var ru2: Array = []
		var offs: Array[Vector3] = [
			-dr * hr - Vector3.UP * hy,
			dr * hr - Vector3.UP * hy,
			dr * hr + Vector3.UP * hy,
			-dr * hr + Vector3.UP * hy,
			-dr * hr - Vector3.UP * hy,
		]
		var aos: PackedFloat32Array = PackedFloat32Array([0.55, 0.50, 0.88, 0.94, 0.55])
		for j: int in range(5):
			rp.append(pc + offs[j])
			rc.append(cor_mad)
			ruv.append(Vector2(float(i) * 0.65, float(j) * 0.14))
			ru2.append(Vector2(aos[j], 0.45))
		pts.append(rp)
		cent.append(pc)
		cors.append(rc)
		uvs.append(ruv)
		uv2s.append(ru2)

	var nrms: Array = _d_normais_grade(pts, false, true, false, cent)
	_d_emitir_grade(pts, nrms, cors, uvs, uv2s)
