extends RefCounted
## Gerador procedural das 5 rochas costeiras da vila (5 modelos distintos x 2 LODs)
## e do paredao esculpido de falesia(), partilhando o mesmo shader pintado.

const Pintor = preload("res://world/village/painter.gd")
const SHADER_ROCHEDO: Shader = preload("res://world/village/crag.gdshader")

static var PALETA_BASE: Array[String] = [
	"a88e7e", "9c8276", "b49a88", "8f7975", "a0877a", "877372"
]

static var _cache_mat: ShaderMaterial = null
static var _cache_modelos: Array = []

static func material() -> ShaderMaterial:
	if _cache_mat == null:
		_cache_mat = Pintor.pintar(SHADER_ROCHEDO)
	return _cache_mat

static func lotes(vla: Node3D, kit: Variant, casario: Variant, penedos: Dictionary) -> void:
	var mat: ShaderMaterial = material()
	var malhas: Array = modelos(mat)
	var tom0: Variant = casario.tom(0)
	for chave: String in penedos:
		var nome: String = "Penedos_" + chave
		if chave.begins_with("n"):
			var idx: int = clampi(int(chave[1]) - 1, 0, malhas.size() - 1)
			var m: ArrayMesh = malhas[idx] as ArrayMesh
			var antes: int = vla.get_child_count()
			casario.lote(vla, nome, m, penedos[chave], true, tom0)
			var no: Node = vla.get_node_or_null(nome)
			if no == null and vla.get_child_count() > antes:
				no = vla.get_child(vla.get_child_count() - 1)
			if no is GeometryInstance3D:
				(no as GeometryInstance3D).material_override = mat
			elif no != null:
				for filho: Node in no.get_children():
					if filho is GeometryInstance3D:
						(filho as GeometryInstance3D).material_override = mat
		else:
			casario.lote(vla, nome, kit.ler("rocha_grande_" + chave[0])[int(chave[1])], penedos[chave], true, tom0)

static func modelos(mat: ShaderMaterial) -> Array:
	if not _cache_modelos.is_empty():
		return _cache_modelos
	var lista: Array = []
	for i: int in range(5):
		var cfg: Dictionary = _config_rocha(i)
		lista.append(_gerar_rocha(cfg, false, mat))
	_cache_modelos = lista
	return _cache_modelos

static func _config_rocha(indice: int) -> Dictionary:
	# Cinco arquetipos geologicos bem distintos entre si e assimetricos de todos os lados.
	if indice == 0:
		# 1. Escarpa laminada inclinada: camadas diagonais fundas, degraus em escada e lascas.
		return {
			"arquetipo": 0,
			"seed": 41017,
			"inc": Vector2(0.17, -0.09),
			"dip": Vector3(0.62, 1.0, -0.34).normalized(),
			"freq_est": 2.45,
			"amp_est": 0.068,
			"n_blocos": 9,
			"n_fendas": 3,
			"n_cortes": 4,
			"h1": 0.075, "h2": 0.120, "h3": 0.045,
			"saia_amp": 0.15, "saia_m": 3.0,
			"cleft": false,
			"terraco_h": -1.0,
			"tom": Color(1.03, 0.97, 0.96, 1.0),
		}
	if indice == 1:
		# 2. Macico partido em dois blocos desnivelados: grande diaclase reta de borda a borda.
		return {
			"arquetipo": 1,
			"seed": 52733,
			"inc": Vector2(-0.11, 0.13),
			"dip": Vector3(-0.46, 1.0, 0.48).normalized(),
			"freq_est": 2.15,
			"amp_est": 0.056,
			"n_blocos": 8,
			"n_fendas": 3,
			"n_cortes": 4,
			"h1": 0.055, "h2": 0.095, "h3": 0.060,
			"saia_amp": 0.14, "saia_m": 4.0,
			"cleft": true,
			"terraco_h": -1.0,
			"tom": Color(0.97, 0.92, 0.96, 1.0),
		}
	if indice == 2:
		# 3. Esporao angular com contrafortes: faces cortadas a plano e base larga recortada.
		return {
			"arquetipo": 2,
			"seed": 64921,
			"inc": Vector2(0.09, 0.16),
			"dip": Vector3(0.32, 1.0, 0.58).normalized(),
			"freq_est": 2.50,
			"amp_est": 0.062,
			"n_blocos": 8,
			"n_fendas": 3,
			"n_cortes": 5,
			"h1": 0.065, "h2": 0.055, "h3": 0.125,
			"saia_amp": 0.18, "saia_m": 3.0,
			"cleft": false,
			"terraco_h": -1.0,
			"tom": Color(1.05, 0.97, 0.94, 1.0),
		}
	if indice == 3:
		# 4. Lajes empilhadas em terracos: degraus firmes e prateleira lateral pronunciada.
		return {
			"arquetipo": 3,
			"seed": 78157,
			"inc": Vector2(-0.10, -0.12),
			"dip": Vector3(-0.30, 1.0, -0.24).normalized(),
			"freq_est": 2.60,
			"amp_est": 0.072,
			"n_blocos": 10,
			"n_fendas": 2,
			"n_cortes": 4,
			"h1": 0.060, "h2": 0.090, "h3": 0.055,
			"saia_amp": 0.16, "saia_m": 4.0,
			"cleft": false,
			"terraco_h": 0.54,
			"tom": Color(1.01, 0.96, 0.97, 1.0),
		}
	# 5. Cunha costeira erodida: flanco escarpado partido e flanco oposto em rampa escalonada.
	return {
		"arquetipo": 4,
		"seed": 89413,
		"inc": Vector2(-0.18, 0.12),
		"dip": Vector3(-0.64, 1.0, -0.22).normalized(),
		"freq_est": 2.30,
		"amp_est": 0.060,
		"n_blocos": 9,
		"n_fendas": 4,
		"n_cortes": 5,
		"h1": 0.110, "h2": 0.075, "h3": 0.065,
		"saia_amp": 0.17, "saia_m": 3.0,
		"cleft": false,
		"terraco_h": 0.62,
		"tom": Color(0.99, 0.94, 0.95, 1.0),
	}

static func _ruido(q: Vector3) -> float:
	var a: float = sin(q.x * 1.43 + q.y * 1.87 - q.z * 1.31) * cos(q.z * 1.59 - q.x * 1.23 + q.y * 1.11)
	var b: float = sin(q.x * 2.91 - q.y * 2.53 + q.z * 2.77 + 1.3) * cos(q.x * 2.19 + q.z * 2.43 - q.y * 1.97)
	return clampf(a * 0.66 + b * 0.34, -1.0, 1.0)

static func _estrato(q: Vector3, dip: Vector3, fase: float, freq: float) -> Vector2:
	# Degrau firme e continuo (rampa 0.24 abrange >= 1.5 aneis em LOD 0: zero espinhos, degrau nitido).
	var u: float = q.dot(dip) * freq + fase + 0.14 * _ruido(q * 0.85)
	var f: float = fposmod(u, 1.0)
	var val: float = 0.0
	if f < 0.24:
		val = lerpf(-1.0, 0.95, smoothstep(0.0, 0.24, f))
	elif f < 0.54:
		val = lerpf(0.95, 0.50, smoothstep(0.24, 0.54, f))
	else:
		val = lerpf(0.50, -1.0, smoothstep(0.54, 1.0, f))
	var junta: float = 1.0 - smoothstep(0.0, 0.22, minf(f, 1.0 - f))
	return Vector2(val, junta)

static func _perfil_colisao(t: float) -> float:
	var topo_c: float = smoothstep(0.84, 1.0, t)
	return 1.09 - 0.29 * t * t - 0.10 * topo_c

static func _avaliar_blocos(q_warp: Vector3, b_dirs: Array[Vector3], b_alts: Array[float],
		b_incls: Array[Vector3], b_tons: Array[float]) -> Array:
	var n_b: int = b_dirs.size()
	var id1: int = 0
	var id2: int = 1
	var d1: float = 1e9
	var d2: float = 1e9
	for bi: int in range(n_b):
		var d: float = q_warp.distance_squared_to(b_dirs[bi])
		if d < d1:
			d2 = d1
			id2 = id1
			d1 = d
			id1 = bi
		elif d < d2:
			d2 = d
			id2 = bi
	var dist1: float = sqrt(d1)
	var dist2: float = sqrt(d2)
	var borda: float = dist2 - dist1
	var plano1: float = b_alts[id1] + (q_warp - b_dirs[id1]).dot(b_incls[id1])
	var plano2: float = b_alts[id2] + (q_warp - b_dirs[id2]).dot(b_incls[id2])
	var w_trans: float = smoothstep(0.0, 0.18, borda)
	var h_bloco: float = lerpf((plano1 + plano2) * 0.5, plano1, w_trans)
	var fenda_b: float = 1.0 - smoothstep(0.0, 0.17, borda)
	var w_cor: float = smoothstep(0.0, 0.30, borda)
	var tom_b: float = lerpf((b_tons[id1] + b_tons[id2]) * 0.5, b_tons[id1], w_cor)
	return [id1, h_bloco, fenda_b * fenda_b, tom_b]

static func _gerar_rocha(cfg: Dictionary, longe: bool, mat: ShaderMaterial) -> ArrayMesh:
	var r_loc := RandomNumberGenerator.new()
	r_loc.seed = int(cfg["seed"])

	# LOD 0: 851 tris, LOD 1: 375 tris -> ~228k tris nos 10 lotes (folga ~22k para paredao).
	var n_seg: int = 15 if longe else 23
	var n_vert: int = 11 if longe else 16
	var n_cap: int = 2 if longe else 3

	var arq: int = int(cfg["arquetipo"])
	var inc: Vector2 = cfg["inc"] as Vector2
	var dip: Vector3 = cfg["dip"] as Vector3
	var freq_est: float = float(cfg["freq_est"])
	var amp_est: float = float(cfg["amp_est"])
	var n_blocos: int = int(cfg["n_blocos"])
	var n_fendas: int = int(cfg["n_fendas"])
	var n_cortes: int = int(cfg["n_cortes"])
	var h1: float = float(cfg["h1"])
	var h2: float = float(cfg["h2"])
	var h3: float = float(cfg["h3"])
	var saia_amp: float = float(cfg["saia_amp"])
	var saia_m: float = float(cfg["saia_m"])
	var tem_cleft: bool = bool(cfg["cleft"])
	var terraco_h: float = float(cfg["terraco_h"])
	var tom_rocha: Color = cfg["tom"] as Color

	var fase_est: float = r_loc.randf() * 6.0
	var fase_ruido := Vector3(r_loc.randf_range(-8.0, 8.0), r_loc.randf_range(-4.0, 4.0), r_loc.randf_range(-8.0, 8.0))
	var f_planta1: float = r_loc.randf() * TAU
	var f_planta2: float = r_loc.randf() * TAU
	var f_planta3: float = r_loc.randf() * TAU
	var f_saia1: float = r_loc.randf() * TAU
	var f_saia2: float = r_loc.randf() * TAU
	var cume_ang: float = r_loc.randf() * TAU
	var topo_dir := Vector2(cos(cume_ang), sin(cume_ang))
	var topo_perp := Vector2(-topo_dir.y, topo_dir.x)
	var cume_desvio := Vector3(topo_dir.x * 0.13, 0.0, topo_dir.y * 0.13)
	var ang_terraco: float = r_loc.randf() * TAU
	var dir_terraco := Vector2(cos(ang_terraco), sin(ang_terraco))

	var estica_y: float = 1.65 if arq == 3 else 1.28
	var b_dirs: Array[Vector3] = []
	var b_alts: Array[float] = []
	var b_incls: Array[Vector3] = []
	var b_tons: Array[float] = []
	var ang_b0: float = r_loc.randf() * TAU
	for bi: int in range(n_blocos):
		var u_b: float = (float(bi) + 0.5) / float(n_blocos)
		var by: float = lerpf(-0.72, 0.90, u_b) + r_loc.randf_range(-0.10, 0.10)
		var ba: float = ang_b0 + float(bi) * 2.39996 + r_loc.randf_range(-0.30, 0.30)
		var br: float = sqrt(maxf(0.10, 1.0 - clampf(by * by, 0.0, 0.90)))
		b_dirs.append(Vector3(cos(ba) * br, by * estica_y, sin(ba) * br))
		b_alts.append(r_loc.randf_range(-0.095, 0.095))
		b_incls.append(Vector3(r_loc.randf_range(-0.18, 0.18), r_loc.randf_range(-0.12, 0.12), r_loc.randf_range(-0.18, 0.18)))
		b_tons.append(r_loc.randf_range(0.91, 1.09))

	var fendas_ang: Array[float] = []
	var fendas_larg: Array[float] = []
	var fendas_prof: Array[float] = []
	var fendas_deriva: Array[float] = []
	for fi: int in range(n_fendas):
		fendas_ang.append(TAU * float(fi) / float(n_fendas) + r_loc.randf_range(-0.42, 0.42))
		fendas_larg.append(r_loc.randf_range(0.28, 0.40))
		fendas_prof.append(r_loc.randf_range(0.12, 0.18))
		fendas_deriva.append(r_loc.randf_range(-0.34, 0.34))
	if tem_cleft:
		# Diaclase mestra atravessando os dois lados opostos em linha reta obliqua.
		fendas_ang[0] = cume_ang + PI * 0.5
		fendas_larg[0] = 0.42
		fendas_prof[0] = 0.21
		fendas_deriva[0] = 0.12
		fendas_ang[1] = cume_ang - PI * 0.5
		fendas_larg[1] = 0.40
		fendas_prof[1] = 0.19
		fendas_deriva[1] = -0.12

	# Planos reais de fratura/lasca (aplainam faces inclinadas com quina gasta -> fim do aspecto de almofada).
	var cortes_dir: Array[Vector3] = []
	var cortes_dist: Array[float] = []
	var cortes_peso: Array[float] = []
	for ci: int in range(n_cortes):
		var ca: float = (TAU * float(ci) / float(n_cortes)) + r_loc.randf_range(-0.45, 0.45)
		var cy: float = r_loc.randf_range(-0.08, 0.58)
		cortes_dir.append(Vector3(cos(ca), cy, sin(ca)).normalized())
		cortes_dist.append(r_loc.randf_range(0.76, 0.94))
		cortes_peso.append(r_loc.randf_range(0.58, 0.85))

	var cores_setor: Array[Color] = []
	for _si: int in range(8):
		var hex: String = PALETA_BASE[r_loc.randi_range(0, PALETA_BASE.size() - 1)]
		cores_setor.append(Color(hex).srgb_to_linear())

	var pts: Array[Vector3] = []
	var fendas_v: Array[float] = []
	var relevos_v: Array[float] = []
	var estratos_v: Array[float] = []
	var alt_v: Array[float] = []
	var angs_v: Array[float] = []
	var bloco_v: Array[int] = []
	var tom_bloco_v: Array[float] = []

	# 1. Vertices das paredes laterais.
	for r_idx: int in range(n_vert + 1):
		var t_frac: float = float(r_idx) / float(n_vert)
		var r_col: float = _perfil_colisao(t_frac)
		var centro_h := Vector3(inc.x * t_frac, 0.0, inc.y * t_frac)

		for a_idx: int in range(n_seg):
			var ang_frac: float = float(a_idx) / float(n_seg)
			var a_rad: float = TAU * ang_frac
			var rad_out := Vector3(cos(a_rad), 0.0, sin(a_rad))

			var forma_ang: float = 1.0 + h1 * cos(a_rad + f_planta1) + h2 * cos(2.0 * a_rad + f_planta2) + h3 * cos(3.0 * a_rad + f_planta3)
			var w_saia: float = pow(1.0 - smoothstep(0.0, 0.56, t_frac), 1.35)
			var contraforte: float = w_saia * (0.055 + saia_amp * maxf(0.0, sin(saia_m * a_rad + f_saia1) + 0.48 * cos((saia_m + 2.0) * a_rad + f_saia2)))
			var r_base: float = r_col * forma_ang + contraforte

			if terraco_h > 0.0:
				var alinha_t: float = smoothstep(0.05, 0.72, rad_out.x * dir_terraco.x + rad_out.z * dir_terraco.y)
				var passo_t: float = smoothstep(terraco_h - 0.13, terraco_h + 0.11, t_frac)
				r_base -= alinha_t * passo_t * 0.17

			if arq == 4:
				var lado_w: float = rad_out.x * topo_dir.x + rad_out.z * topo_dir.y
				r_base += (lado_w * 0.075 - maxf(0.0, -lado_w) * t_frac * 0.14)

			var q_ref := Vector3(rad_out.x * r_base, t_frac, rad_out.z * r_base) + centro_h
			var dir_esf: Vector3 = Vector3(rad_out.x, (t_frac - 0.48) * 1.42, rad_out.z).normalized()
			var r_org: float = _ruido(q_ref * 0.95 + fase_ruido)
			var q_warp := Vector3(
				dir_esf.x + r_org * 0.06,
				dir_esf.y * estica_y + (dir_esf.x * dip.x + dir_esf.z * dip.z) * 0.60 + r_org * 0.05,
				dir_esf.z - r_org * 0.06
			)

			var res_b: Array = _avaliar_blocos(q_warp, b_dirs, b_alts, b_incls, b_tons)
			var id_b: int = int(res_b[0])
			var h_b: float = float(res_b[1])
			var fenda_b: float = float(res_b[2])
			var tom_b: float = float(res_b[3])

			var est_par: Vector2 = _estrato(q_ref, dip, fase_est, freq_est)
			var est: float = est_par.x
			var est_junta: float = est_par.y
			var disp: float = h_b * 0.72 - fenda_b * 0.060 + est * amp_est + r_org * 0.020

			# Fendas fundas obliquas (largas o suficiente para ficarem limpas na malha).
			var fenda_w: float = maxf(fenda_b * 0.68, est_junta * 0.42)
			for fi: int in range(n_fendas):
				var af: float = fendas_ang[fi] + fendas_deriva[fi] * (t_frac - 0.5) + 0.06 * sin(t_frac * 5.0 + fendas_ang[fi])
				var da: float = absf(atan2(sin(a_rad - af), cos(a_rad - af)))
				if da < fendas_larg[fi]:
					var wf: float = smoothstep(0.0, 1.0, 1.0 - da / fendas_larg[fi])
					var wf2: float = wf * wf
					disp -= wf2 * fendas_prof[fi]
					fenda_w = maxf(fenda_w, wf2)

			var dy_borda: float = 0.0
			if r_idx >= n_vert - 1:
				var w_borda: float = 1.0 if r_idx == n_vert else 0.45
				var proj_rim: float = rad_out.x * topo_dir.x + rad_out.z * topo_dir.y
				var entalhe: float = 0.55 * sin(2.0 * a_rad + f_planta2) + 0.45 * cos(3.0 * a_rad + f_planta3)
				disp += (proj_rim * 0.045 + entalhe * 0.036 - 0.022) * w_borda
				var degrau_rim: float = (smoothstep(-0.10, 0.10, proj_rim) * 2.0 - 1.0) * (0.030 if tem_cleft else 0.016)
				dy_borda = (degrau_rim + proj_rim * 0.022 + entalhe * 0.016 + est * 0.014 - fenda_w * 0.032) * w_borda

			var r_cand: float = r_base + disp
			var r_max: float = lerpf(1.26, r_col + 0.09, smoothstep(0.0, 0.44, t_frac))
			var r_min: float = r_col * 0.72
			var r_final: float = clampf(r_cand, r_min, r_max)
			var y_final: float = t_frac + dy_borda
			if r_idx == 0:
				y_final = 0.0
			elif r_idx == n_vert:
				y_final = clampf(y_final, 0.91, 1.035)

			var p_final := Vector3(centro_h.x + rad_out.x * r_final, y_final, centro_h.z + rad_out.z * r_final)
			pts.append(p_final)
			fendas_v.append(clampf(fenda_w, 0.0, 1.0))
			relevos_v.append(r_final - r_base)
			estratos_v.append(clampf(est * 0.5 + 0.5, 0.0, 1.0))
			alt_v.append(t_frac)
			angs_v.append(ang_frac)
			bloco_v.append(id_b)
			tom_bloco_v.append(tom_b)

	# 1b. Suavizacao leve da base ANTES dos cortes planos: elimina dentes de 1 vertice sem derreter faces partidas.
	var pts_suave: Array[Vector3] = []
	pts_suave.resize(pts.size())
	for i: int in range(pts.size()):
		pts_suave[i] = pts[i]
	for r_idx: int in range(1, n_vert):
		var base_r: int = r_idx * n_seg
		for a_idx: int in range(n_seg):
			var vi: int = base_r + a_idx
			var a_prev: int = (a_idx - 1 + n_seg) % n_seg
			var a_next: int = (a_idx + 1) % n_seg
			var viz: Vector3 = (pts[base_r + a_prev] + pts[base_r + a_next] + pts[vi - n_seg] + pts[vi + n_seg]) * 0.25
			var peso_s: float = lerpf(0.18, 0.06, fendas_v[vi])
			pts_suave[vi] = pts[vi].lerp(viz, peso_s)
	var base_top: int = n_vert * n_seg
	for a_idx: int in range(n_seg):
		var vi: int = base_top + a_idx
		var a_prev: int = (a_idx - 1 + n_seg) % n_seg
		var a_next: int = (a_idx + 1) % n_seg
		var viz_t: Vector3 = (pts[base_top + a_prev] + pts[base_top + a_next]) * 0.5
		pts_suave[vi] = pts[vi].lerp(viz_t, lerpf(0.14, 0.04, fendas_v[vi]))
	pts = pts_suave

	# 1c. Cortes planos reais de lasca/fratura aplicados APOS a suavizacao (criam faces planas limpas e quinas gastas).
	for r_idx: int in range(1, n_vert + 1):
		var t_frac: float = float(r_idx) / float(n_vert)
		var r_col: float = _perfil_colisao(t_frac)
		var centro_h := Vector3(inc.x * t_frac, 0.0, inc.y * t_frac)
		var w_corte_base: float = smoothstep(0.10, 0.34, t_frac)
		var r_min_c: float = r_col * 0.72
		var base_r: int = r_idx * n_seg
		for a_idx: int in range(n_seg):
			var vi: int = base_r + a_idx
			var pv: Vector3 = pts[vi]
			var loc_xz := Vector2(pv.x - centro_h.x, pv.z - centro_h.z)
			var r_cur: float = loc_xz.length()
			if r_cur < 1e-4:
				continue
			var dir_xz: Vector2 = loc_xz / r_cur
			var p_cand := Vector3(loc_xz.x, (t_frac - 0.45) * 1.15, loc_xz.y)
			var corte_tot: float = 0.0
			for ci: int in range(n_cortes):
				var exc: float = p_cand.dot(cortes_dir[ci]) - cortes_dist[ci]
				if exc > 0.0:
					var suave: float = exc * exc / (exc + 0.055)
					corte_tot += suave * cortes_peso[ci] * w_corte_base
			if corte_tot > 0.0:
				var r_novo: float = maxf(r_min_c, r_cur - corte_tot)
				pts[vi] = Vector3(centro_h.x + dir_xz.x * r_novo, pv.y, centro_h.z + dir_xz.y * r_novo)

	# 2. Vertices do topo escalonado em lajes planas/inclinadas (ZERO cratera no centro).
	var idx_borda: int = n_vert * n_seg
	var idx_cap_ini: int = pts.size()
	var centro_topo_base := Vector3(inc.x, 1.0, inc.y)

	for c_idx: int in range(1, n_cap):
		var rho_base: float = 1.0 - float(c_idx) / float(n_cap)
		for a_idx: int in range(n_seg):
			var ang_frac: float = float(a_idx) / float(n_seg)
			var a_rad_t: float = TAU * ang_frac
			var rho: float = clampf(rho_base * (1.0 + 0.10 * sin(2.0 * a_rad_t + f_planta3)), 0.14, 0.88)
			var p_rim: Vector3 = pts[idx_borda + a_idx]
			var centro_alvo: Vector3 = centro_topo_base + cume_desvio * (1.0 - rho)
			var p_t: Vector3 = centro_alvo.lerp(p_rim, rho)

			var rx_n: float = p_t.x - centro_topo_base.x
			var rz_n: float = p_t.z - centro_topo_base.z
			var r_t: float = _ruido(Vector3(p_t.x, 1.0, p_t.z) * 1.15 + fase_ruido)
			var dir_t: Vector3 = Vector3(rx_n, 0.82, rz_n).normalized()
			var q_warp_t := Vector3(
				dir_t.x + r_t * 0.06,
				dir_t.y * estica_y + (dir_t.x * dip.x + dir_t.z * dip.z) * 0.60 + r_t * 0.05,
				dir_t.z - r_t * 0.06
			)
			var res_bt: Array = _avaliar_blocos(q_warp_t, b_dirs, b_alts, b_incls, b_tons)
			var id_bt: int = int(res_bt[0])
			var h_bt: float = float(res_bt[1])
			var fenda_bt: float = float(res_bt[2])
			var tom_bt: float = float(res_bt[3])

			var proj_t: float = rx_n * topo_dir.x + rz_n * topo_dir.y
			var perp_t: float = rx_n * topo_perp.x + rz_n * topo_perp.y
			var degrau_amp: float = 0.036 if tem_cleft else 0.026
			var degrau_t: float = (smoothstep(-0.08, 0.10, proj_t + 0.08 * r_t) * 2.0 - 1.0) * degrau_amp
			var canal_cleft: float = (1.0 - smoothstep(0.0, 0.16, absf(proj_t + 0.06 * r_t))) * (0.026 if tem_cleft else 0.0)
			var crista_t: float = (1.0 - smoothstep(0.0, 0.58, absf(perp_t - 0.10 * sin(proj_t * 3.0 + f_planta1)))) * (0.0 if tem_cleft else 0.018)
			var est_t_par: Vector2 = _estrato(Vector3(p_t.x, 1.0, p_t.z), dip, fase_est, freq_est * 0.9)
			var dy_t: float = degrau_t + crista_t - canal_cleft + h_bt * 0.10 + est_t_par.x * 0.014 - fenda_bt * 0.020
			var y_t: float = clampf(lerpf(1.0, p_rim.y, rho * 0.55) + dy_t, 0.93, 1.038)

			pts.append(Vector3(p_t.x, y_t, p_t.z))
			fendas_v.append(clampf(maxf(fenda_bt * 0.72, (0.82 if canal_cleft > 0.012 else 0.0)), 0.0, 1.0))
			relevos_v.append(dy_t * 2.6)
			estratos_v.append(clampf(est_t_par.x * 0.5 + 0.5, 0.0, 1.0))
			alt_v.append(1.0)
			angs_v.append(ang_frac)
			bloco_v.append(id_bt)
			tom_bloco_v.append(tom_bt)

	# Ponto central do topo (no mesmo plano do degrau, sem buraco).
	var idx_centro: int = pts.size()
	var p_c: Vector3 = centro_topo_base + cume_desvio
	var r_c: float = _ruido(p_c * 1.15 + fase_ruido)
	var dir_c: Vector3 = Vector3(cume_desvio.x, 0.92, cume_desvio.z).normalized()
	var q_warp_c := Vector3(dir_c.x + r_c * 0.05, dir_c.y * estica_y + (dir_c.x * dip.x + dir_c.z * dip.z) * 0.60, dir_c.z - r_c * 0.05)
	var res_bc: Array = _avaliar_blocos(q_warp_c, b_dirs, b_alts, b_incls, b_tons)
	var est_c_par: Vector2 = _estrato(p_c, dip, fase_est, freq_est * 0.9)
	var dy_c: float = (0.010 if tem_cleft else 0.024) + float(res_bc[1]) * 0.09 + est_c_par.x * 0.012
	pts.append(Vector3(p_c.x, clampf(1.0 + dy_c, 0.95, 1.04), p_c.z))
	fendas_v.append(clampf(float(res_bc[2]) * 0.50, 0.0, 1.0))
	relevos_v.append(dy_c * 2.6)
	estratos_v.append(clampf(est_c_par.x * 0.5 + 0.5, 0.0, 1.0))
	alt_v.append(1.0)
	angs_v.append(0.0)
	bloco_v.append(int(res_bc[0]))
	tom_bloco_v.append(float(res_bc[3]))

	# 3. Triangulacao alinhada as fendas e fronteiras de bloco.
	var tris: Array[Vector3i] = []
	for r_idx: int in range(n_vert):
		var base0: int = r_idx * n_seg
		var base1: int = (r_idx + 1) * n_seg
		for a_idx: int in range(n_seg):
			var a_next: int = (a_idx + 1) % n_seg
			var ang_m: float = TAU * (float(a_idx) + 0.5) / float(n_seg)
			var guia_y: float = 0.30 if r_idx == n_vert - 1 else 0.15
			var guia := Vector3(cos(ang_m), guia_y, sin(ang_m)).normalized()
			_add_quad(tris, pts, bloco_v, fendas_v, relevos_v, base0 + a_idx, base0 + a_next, base1 + a_idx, base1 + a_next, guia)

	var anel_ext: int = idx_borda
	for c_idx: int in range(1, n_cap):
		var anel_int: int = idx_cap_ini + (c_idx - 1) * n_seg
		for a_idx: int in range(n_seg):
			var a_next: int = (a_idx + 1) % n_seg
			_add_quad(tris, pts, bloco_v, fendas_v, relevos_v, anel_ext + a_idx, anel_ext + a_next, anel_int + a_idx, anel_int + a_next, Vector3.UP)
		anel_ext = anel_int

	for a_idx: int in range(n_seg):
		var a_next: int = (a_idx + 1) % n_seg
		_add_tri(tris, pts, anel_ext + a_idx, anel_ext + a_next, idx_centro, Vector3.UP)

	return _compilar_malha(pts, tris, fendas_v, relevos_v, estratos_v, alt_v, angs_v, tom_bloco_v, cores_setor, tom_rocha, mat)

static func _add_quad(tris: Array[Vector3i], pts: Array[Vector3], bloco_v: Array[int],
		fendas_v: Array[float], relevos_v: Array[float], i00: int, i10: int, i01: int, i11: int, guia: Vector3) -> void:
	var usa_diag_a: bool = false
	var f_max: float = maxf(maxf(fendas_v[i00], fendas_v[i10]), maxf(fendas_v[i01], fendas_v[i11]))
	if f_max > 0.32:
		# Alinha a aresta ao longo do fundo da fenda (evita triangulos escuros cruzados).
		var df_a: float = absf(fendas_v[i00] - fendas_v[i11])
		var df_b: float = absf(fendas_v[i10] - fendas_v[i01])
		usa_diag_a = df_a <= df_b
	else:
		var diag_a_mesmo: bool = bloco_v[i00] == bloco_v[i11]
		var diag_b_mesmo: bool = bloco_v[i10] == bloco_v[i01]
		if diag_a_mesmo != diag_b_mesmo:
			usa_diag_a = diag_a_mesmo
		else:
			usa_diag_a = absf(relevos_v[i00] - relevos_v[i11]) <= absf(relevos_v[i10] - relevos_v[i01])
	if usa_diag_a:
		_add_tri(tris, pts, i00, i10, i11, guia)
		_add_tri(tris, pts, i00, i11, i01, guia)
	else:
		_add_tri(tris, pts, i00, i10, i01, guia)
		_add_tri(tris, pts, i01, i10, i11, guia)

static func _add_tri(tris: Array[Vector3i], pts: Array[Vector3], ia: int, ib: int, ic: int, guia: Vector3) -> void:
	var a: Vector3 = pts[ia]
	var b: Vector3 = pts[ib]
	var c: Vector3 = pts[ic]
	var cr: Vector3 = (c - a).cross(b - a)
	if cr.length_squared() < 1e-10:
		return
	if cr.dot(guia) < 0.0:
		tris.append(Vector3i(ia, ic, ib))
	else:
		tris.append(Vector3i(ia, ib, ic))

static func _compilar_malha(pts: Array[Vector3], tris: Array[Vector3i], fendas_v: Array[float],
		relevos_v: Array[float], estratos_v: Array[float], alt_v: Array[float], angs_v: Array[float],
		tom_bloco_v: Array[float], cores_setor: Array[Color], tom_rocha: Color, mat: ShaderMaterial) -> ArrayMesh:
	var n_pts: int = pts.size()
	var n_tris: int = tris.size()

	var fn: Array[Vector3] = []
	var fn_unit: Array[Vector3] = []
	var f_centro: Array[Vector3] = []
	fn.resize(n_tris)
	fn_unit.resize(n_tris)
	f_centro.resize(n_tris)

	var adj: Array = []
	adj.resize(n_pts)
	for i: int in range(n_pts):
		adj[i] = []

	for ti: int in range(n_tris):
		var tri: Vector3i = tris[ti]
		var a: Vector3 = pts[tri.x]
		var b: Vector3 = pts[tri.y]
		var c: Vector3 = pts[tri.z]
		var n_area: Vector3 = (c - a).cross(b - a)
		fn[ti] = n_area
		fn_unit[ti] = n_area.normalized() if n_area.length_squared() > 1e-12 else Vector3.UP
		f_centro[ti] = (a + b + c) / 3.0
		(adj[tri.x] as Array).append(ti)
		(adj[tri.y] as Array).append(ti)
		(adj[tri.z] as Array).append(ti)

	var cristas_raw: Array[float] = []
	cristas_raw.resize(n_pts)
	for vi: int in range(n_pts):
		var lista_v: Array = adj[vi] as Array
		var n_med := Vector3.ZERO
		for ki: int in range(lista_v.size()):
			n_med += fn[int(lista_v[ki])]
		if n_med.length_squared() > 1e-10:
			n_med = n_med.normalized()
		else:
			n_med = Vector3.UP
		var soma_curv: float = 0.0
		var pv: Vector3 = pts[vi]
		for ki: int in range(lista_v.size()):
			var d_c: Vector3 = f_centro[int(lista_v[ki])] - pv
			var l_c: float = d_c.length()
			if l_c > 1e-5:
				soma_curv += -(d_c / l_c).dot(n_med)
		var curv: float = soma_curv / float(maxi(1, lista_v.size()))
		cristas_raw[vi] = clampf(0.5 + curv * 1.55 + relevos_v[vi] * 0.55, 0.0, 1.0)

	var cristas_v: Array[float] = []
	cristas_v.resize(n_pts)
	for vi: int in range(n_pts):
		var lista_s: Array = adj[vi] as Array
		var soma_v: float = 0.0
		var cnt: int = 0
		for ki: int in range(lista_s.size()):
			var tr: Vector3i = tris[int(lista_s[ki])]
			soma_v += (cristas_raw[tr.x] + cristas_raw[tr.y] + cristas_raw[tr.z]) / 3.0
			cnt += 1
		var med_v: float = soma_v / float(maxi(1, cnt))
		cristas_v[vi] = clampf(cristas_raw[vi] * 0.65 + med_v * 0.35, 0.0, 1.0)

	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var idxs := PackedInt32Array()

	var n_cores: int = cores_setor.size()
	verts.resize(n_tris * 3)
	norms.resize(n_tris * 3)
	cols.resize(n_tris * 3)
	uvs.resize(n_tris * 3)
	uv2s.resize(n_tris * 3)
	idxs.resize(n_tris * 3)

	var out_i: int = 0
	for ti: int in range(n_tris):
		var tri: Vector3i = tris[ti]
		var n_ref: Vector3 = fn_unit[ti]
		var cantos: Array[int] = [tri.x, tri.y, tri.z]
		for ci: int in range(3):
			var vi: int = cantos[ci]
			# Planos de laje limpos; quinas reais (> ~50 graus) mantem vinco firme de rocha partida.
			var soma_n := Vector3.ZERO
			var lista: Array = adj[vi] as Array
			for ki: int in range(lista.size()):
				var t2: int = int(lista[ki])
				var dot_n: float = n_ref.dot(fn_unit[t2])
				if dot_n > 0.52:
					var wn: float = smoothstep(0.52, 0.90, dot_n)
					soma_n += fn[t2] * (wn * wn)
			var n_loc: Vector3 = soma_n.normalized() if soma_n.length_squared() > 1e-10 else n_ref

			var u_c: float = angs_v[vi] * float(n_cores)
			var ic0: int = int(floor(u_c)) % n_cores
			var ic1: int = (ic0 + 1) % n_cores
			var fc: float = u_c - floor(u_c)
			var c_base: Color = cores_setor[ic0].lerp(cores_setor[ic1], fc)
			var tb: float = tom_bloco_v[vi]
			var fenda_val: float = clampf(fendas_v[vi] + maxf(0.0, 0.36 - cristas_v[vi]) * 0.45, 0.0, 1.0)
			var c_out := Color(
				c_base.r * tom_rocha.r * tb,
				c_base.g * tom_rocha.g * tb,
				c_base.b * tom_rocha.b * tb,
				fenda_val
			)

			verts[out_i] = pts[vi]
			norms[out_i] = n_loc
			cols[out_i] = c_out
			uvs[out_i] = Vector2(cristas_v[vi], estratos_v[vi])
			uv2s[out_i] = Vector2(alt_v[vi], 0.0)
			idxs[out_i] = out_i
			out_i += 1

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = uv2s
	arrays[Mesh.ARRAY_INDEX] = idxs

	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, mat)
	return mesh

static func paredao(vla: Node3D, blocos: Array) -> void:
	# Substitui as tiras planas antigas de falesia() por contrafortes esculpidos em camadas e fendas
	# usando o mesmo crag.gdshader (1 unica chamada de desenho, ~5.6k triangulos).
	if blocos.is_empty():
		return
	var mat: ShaderMaterial = material()
	var pts: Array[Vector3] = []
	var fendas_v: Array[float] = []
	var relevos_v: Array[float] = []
	var estratos_v: Array[float] = []
	var alt_v: Array[float] = []
	var cores_v: Array[Color] = []
	var tris: Array[Vector3i] = []

	var dip_fal := Vector3(0.45, 1.0, -0.25).normalized()
	var cor_quente: Color = Color("9c8277").srgb_to_linear()
	var n_u: int = 5
	var n_v: int = 8

	for bi: int in range(blocos.size()):
		var item: Array = blocos[bi] as Array
		var pe: Vector3 = item[0] as Vector3
		var dobra: Vector3 = item[1] as Vector3
		var alto: Vector3 = item[2] as Vector3
		var largura: float = float(item[3])
		var tom_hex: String = str(item[4])
		var idx_f: int = int(item[5])
		var lado: int = int(item[6])

		var r_f := RandomNumberGenerator.new()
		r_f.seed = 91807 + idx_f * 3571 + (131 if lado > 0 else 17)

		var c_base: Color = Color(tom_hex).srgb_to_linear().lerp(cor_quente, 0.78)
		var fase_e: float = r_f.randf() * 6.0
		var freq_e: float = r_f.randf_range(0.38, 0.56)
		var fenda_u: float = r_f.randf_range(0.28, 0.72)
		var fenda_deriva: float = r_f.randf_range(-0.22, 0.22)
		var fase_r := Vector3(r_f.randf_range(-6.0, 6.0), r_f.randf_range(-4.0, 4.0), r_f.randf_range(-6.0, 6.0))
		var base_idx: int = pts.size()

		for j: int in range(n_v + 1):
			var tv: float = float(j) / float(n_v)
			# Curva quadratica pe -> dobra -> alto, acompanhando exatamente o volume original.
			var p01: Vector3 = pe.lerp(dobra, tv)
			var p12: Vector3 = dobra.lerp(alto, tv)
			var eixo_p: Vector3 = p01.lerp(p12, tv)
			var meia_l: float = lerpf(0.95, 0.56, tv) * clampf(largura * 0.54, 0.85, 1.38)
			var proj_z: float = lerpf(0.84, 0.34, tv)

			for i: int in range(n_u + 1):
				var tu: float = float(i) / float(n_u)
				var s: float = tu * 2.0 - 1.0 # -1 .. +1
				# Perfil curvo em arco fechando para tras nas bordas laterais (sem frestas laterais).
				var arco_z: float = (1.0 - s * s * 0.92) * proj_z - (0.48 if i == 0 or i == n_u else 0.0)
				var pos := Vector3(eixo_p.x + s * meia_l, eixo_p.y, eixo_p.z + arco_z)

				var est_p: Vector2 = _estrato(pos, dip_fal, fase_e, freq_e)
				var est: float = est_p.x
				var junta: float = est_p.y
				var r_n: float = _ruido(pos * 0.38 + fase_r)

				# Fenda obliqua funda cortando o contraforte.
				var u_f: float = fenda_u + fenda_deriva * (tv - 0.5)
				var du: float = absf(tu - u_f)
				var wf: float = 0.0
				if du < 0.24:
					var w0: float = smoothstep(0.0, 1.0, 1.0 - du / 0.24)
					wf = w0 * w0

				var borda_mascara: float = 1.0 - smoothstep(0.75, 1.0, absf(s))
				var dz: float = (est * 0.34 + r_n * 0.22 - wf * 0.42) * borda_mascara
				var dx: float = r_n * 0.14 * borda_mascara
				var dy: float = (est * 0.16 + r_n * 0.18) * (1.0 - smoothstep(0.85, 1.0, tv))
				pos += Vector3(dx, dy, dz)

				var tom_loc: float = lerpf(0.90, 1.09, clampf(0.5 + 0.4 * r_n + (0.06 if tu < u_f else -0.05), 0.0, 1.0))
				pts.append(pos)
				fendas_v.append(clampf(maxf(wf * 0.92, junta * 0.52), 0.0, 1.0))
				relevos_v.append(dz * 1.4)
				estratos_v.append(clampf(est * 0.5 + 0.5, 0.0, 1.0))
				alt_v.append(pow(tv, 2.2))
				cores_v.append(Color(c_base.r * tom_loc, c_base.g * tom_loc, c_base.b * tom_loc, 1.0))

		var stride: int = n_u + 1
		for j: int in range(n_v):
			for i: int in range(n_u):
				var s_med: float = ((float(i) + 0.5) / float(n_u)) * 2.0 - 1.0
				var guia_f := Vector3(s_med * 0.55, 0.10, 1.0).normalized()
				var i00: int = base_idx + j * stride + i
				var i10: int = i00 + 1
				var i01: int = i00 + stride
				var i11: int = i01 + 1
				var df_a: float = absf(fendas_v[i00] - fendas_v[i11])
				var df_b: float = absf(fendas_v[i10] - fendas_v[i01])
				if df_a <= df_b:
					_add_tri(tris, pts, i00, i10, i11, guia_f)
					_add_tri(tris, pts, i00, i11, i01, guia_f)
				else:
					_add_tri(tris, pts, i00, i10, i01, guia_f)
					_add_tri(tris, pts, i01, i10, i11, guia_f)

	var m_par: ArrayMesh = _compilar_paredao(pts, tris, fendas_v, relevos_v, estratos_v, alt_v, cores_v, mat)
	var inst := MeshInstance3D.new()
	inst.name = "Paredao"
	inst.mesh = m_par
	inst.material_override = mat
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	inst.visibility_range_end = 140.0
	vla.add_child(inst)

static func _compilar_paredao(pts: Array[Vector3], tris: Array[Vector3i], fendas_v: Array[float],
		relevos_v: Array[float], estratos_v: Array[float], alt_v: Array[float],
		cores_v: Array[Color], mat: ShaderMaterial) -> ArrayMesh:
	var n_pts: int = pts.size()
	var n_tris: int = tris.size()

	var fn: Array[Vector3] = []
	var fn_unit: Array[Vector3] = []
	var f_centro: Array[Vector3] = []
	fn.resize(n_tris)
	fn_unit.resize(n_tris)
	f_centro.resize(n_tris)

	var adj: Array = []
	adj.resize(n_pts)
	for i: int in range(n_pts):
		adj[i] = []

	for ti: int in range(n_tris):
		var tri: Vector3i = tris[ti]
		var a: Vector3 = pts[tri.x]
		var b: Vector3 = pts[tri.y]
		var c: Vector3 = pts[tri.z]
		var n_area: Vector3 = (c - a).cross(b - a)
		fn[ti] = n_area
		fn_unit[ti] = n_area.normalized() if n_area.length_squared() > 1e-12 else Vector3.BACK
		f_centro[ti] = (a + b + c) / 3.0
		(adj[tri.x] as Array).append(ti)
		(adj[tri.y] as Array).append(ti)
		(adj[tri.z] as Array).append(ti)

	var cristas_v: Array[float] = []
	cristas_v.resize(n_pts)
	for vi: int in range(n_pts):
		var lista_v: Array = adj[vi] as Array
		var n_med := Vector3.ZERO
		for ki: int in range(lista_v.size()):
			n_med += fn[int(lista_v[ki])]
		n_med = n_med.normalized() if n_med.length_squared() > 1e-10 else Vector3.BACK
		var soma_curv: float = 0.0
		var pv: Vector3 = pts[vi]
		for ki: int in range(lista_v.size()):
			var d_c: Vector3 = f_centro[int(lista_v[ki])] - pv
			var l_c: float = d_c.length()
			if l_c > 1e-5:
				soma_curv += -(d_c / l_c).dot(n_med)
		var curv: float = soma_curv / float(maxi(1, lista_v.size()))
		cristas_v[vi] = clampf(0.5 + curv * 1.40 + relevos_v[vi] * 0.45, 0.0, 1.0)

	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var idxs := PackedInt32Array()

	verts.resize(n_tris * 3)
	norms.resize(n_tris * 3)
	cols.resize(n_tris * 3)
	uvs.resize(n_tris * 3)
	uv2s.resize(n_tris * 3)
	idxs.resize(n_tris * 3)

	var out_i: int = 0
	for ti: int in range(n_tris):
		var tri: Vector3i = tris[ti]
		var n_ref: Vector3 = fn_unit[ti]
		var cantos: Array[int] = [tri.x, tri.y, tri.z]
		for ci: int in range(3):
			var vi: int = cantos[ci]
			var soma_n := Vector3.ZERO
			var lista: Array = adj[vi] as Array
			for ki: int in range(lista.size()):
				var t2: int = int(lista[ki])
				var dot_n: float = n_ref.dot(fn_unit[t2])
				if dot_n > 0.52:
					var wn: float = smoothstep(0.52, 0.90, dot_n)
					soma_n += fn[t2] * (wn * wn)
			var n_loc: Vector3 = soma_n.normalized() if soma_n.length_squared() > 1e-10 else n_ref

			var cb: Color = cores_v[vi]
			var fenda_val: float = clampf(fendas_v[vi] + maxf(0.0, 0.36 - cristas_v[vi]) * 0.40, 0.0, 1.0)
			verts[out_i] = pts[vi]
			norms[out_i] = n_loc
			cols[out_i] = Color(cb.r, cb.g, cb.b, fenda_val)
			uvs[out_i] = Vector2(cristas_v[vi], estratos_v[vi])
			uv2s[out_i] = Vector2(alt_v[vi], 0.0)
			idxs[out_i] = out_i
			out_i += 1

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = uv2s
	arrays[Mesh.ARRAY_INDEX] = idxs

	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, mat)
	return mesh
