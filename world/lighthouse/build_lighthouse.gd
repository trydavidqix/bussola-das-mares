extends "res://world/village/painter.gd"
## Construtor geometrico da ilha do farol (versao completa e versao distante).

const TORRE_POS := Vector3(-5.0, 7.80, -4.2)
const TORRE_ALT_VARANDA := 13.40
const TORRE_ALT_LANTERNA := 15.15

const CASINHA_POS := Vector3(6.2, 6.15, -6.2)
const CASINHA_ANG := -0.24

const ATRACADOURO_X := 5.5
const ATRACADOURO_Y := 1.15
const ATRACADOURO_Z0 := 9.0
const ATRACADOURO_Z1 := 15.0
const ATRACADOURO_LARG := 2.4

const PRAIA_XZ := Vector2(-4.5, 12.2)

const ROCHA_CLARA := ["9c9581", "8e8a78", "a69c84", "868779", "98917d", "7d8174"]
const ROCHA_MOLHADA := ["4d544f", "555c55", "454c49", "5b6057"]
const PEDRA_TORRE := ["b6a892", "a89882", "9a8a76", "c1b198", "8f816f"]
const CAL_FAROL := "e7dcc7"
const CAL_SOMBRA := "d8ccb5"
const OCRE_FAROL := "c79558"
const OCRE_DESBOTADO := "ba8950"
const COBRE := ["568574", "658572", "4b7566", "739f8c"]
const MADEIRA_VELHA := ["8c6648", "7c583f", "9b7352", "6f4f3b", "a37b58"]
const MATA_TOPO := ["4a6f33", "597d38", "3f622f", "678a3d"]

# Espinha do caminho em degraus do atracadouro ate a porta do farol.
# static var (nunca const PackedArray).
static var CAMINHO_PONTOS: Array[Vector3] = [
	Vector3(5.5, 1.15, 9.0),
	Vector3(7.2, 2.50, 5.2),
	Vector3(6.8, 4.15, 0.8),
	Vector3(4.0, 5.75, -1.8),
	Vector3(0.0, 7.00, 0.2),
	Vector3(-3.6, 7.80, 2.5),
	Vector3(-5.0, 7.80, 1.9),
	Vector3(-5.0, 8.80, -0.35),
]

static var ROTA_COMPLETA: Array[Vector3] = [
	Vector3(5.5, 1.15, 14.6),
	Vector3(5.5, 1.15, 9.0),
	Vector3(7.2, 2.50, 5.2),
	Vector3(6.8, 4.15, 0.8),
	Vector3(4.0, 5.75, -1.8),
	Vector3(0.0, 7.00, 0.2),
	Vector3(-3.6, 7.80, 2.5),
	Vector3(-5.0, 7.80, 1.9),
	Vector3(-5.0, 8.80, -0.35),
]

static func _ponto_mais_proximo_caminho(x: float, z: float, ate_indice: int = 6) -> Vector2:
	# Retorna Vector2(distancia_horizontal, altura_y_no_caminho).
	var melhor_d2: float = 1e9
	var melhor_y: float = 0.0
	var p_xz := Vector2(x, z)
	for i: int in range(ate_indice):
		var a3: Vector3 = CAMINHO_PONTOS[i]
		var b3: Vector3 = CAMINHO_PONTOS[i + 1]
		var a := Vector2(a3.x, a3.z)
		var b := Vector2(b3.x, b3.z)
		var ab := b - a
		var len2: float = ab.length_squared()
		var t: float = 0.0
		if len2 > 1e-6:
			t = clampf((p_xz - a).dot(ab) / len2, 0.0, 1.0)
		var q := a + ab * t
		var d2: float = p_xz.distance_squared_to(q)
		if d2 < melhor_d2:
			melhor_d2 = d2
			melhor_y = lerpf(a3.y, b3.y, t)
	return Vector2(sqrt(melhor_d2), melhor_y)

static func distancia_caminho(x: float, z: float) -> float:
	var c := _ponto_mais_proximo_caminho(x, z, 7)
	# Inclui a faixa do atracadouro.
	var dx_doca: float = maxf(0.0, absf(x - ATRACADOURO_X) - ATRACADOURO_LARG * 0.5)
	var dz_doca: float = maxf(0.0, maxf(ATRACADOURO_Z0 - z, z - ATRACADOURO_Z1))
	var d_doca: float = sqrt(dx_doca * dx_doca + dz_doca * dz_doca)
	return minf(c.x, d_doca)

static func relevo_ilha(x: float, z: float) -> float:
	var u: float = x / 22.5
	var v: float = z / 16.5
	var ang: float = atan2(z, x)
	var bordo: float = 1.0 + 0.10 * sin(ang * 2.0 + 0.5) + 0.07 * cos(ang * 3.0 - 0.8) + 0.04 * sin(ang * 5.0 + 1.2)
	var r: float = Vector2(u, v).length() / bordo
	var costa: float = 1.0 - smoothstep(0.68, 1.03, r)
	var base: float = lerpf(-3.4, 5.4, costa)
	var onda: float = 0.45 * sin(x * 0.21 + z * 0.17) + 0.35 * cos(x * 0.13 - z * 0.27) + 0.22 * sin(x * 0.43 - z * 0.31)
	base += onda * costa
	# Ponto mais alto da rocha: 9,0 m no esporao noroeste atras do farol.
	var d_pico: float = Vector2((x + 11.2) * 0.85, (z + 6.4) * 1.05).length()
	base = lerpf(base, 9.0, smoothstep(7.6, 1.4, d_pico))
	# Patamar do farol em 7,80 m.
	var d_torre: float = Vector2(x - TORRE_POS.x, z - TORRE_POS.z).length()
	base = lerpf(base, TORRE_POS.y, smoothstep(8.2, 4.4, d_torre))
	# Patamar da casinha do faroleiro em 6,15 m.
	var d_casa: float = Vector2((x - CASINHA_POS.x) * 0.9, (z - CASINHA_POS.z) * 1.05).length()
	base = lerpf(base, CASINHA_POS.y, smoothstep(7.0, 3.6, d_casa))
	# Prainha de areia a sul.
	var dx_p: float = (x - PRAIA_XZ.x) / 7.2
	var dz_p: float = (z - 12.0) / 5.4
	var d_praia: float = Vector2(dx_p, dz_p).length()
	var y_praia: float = clampf((14.2 - z) * 0.24 - 0.12 * dx_p * dx_p, -1.6, 2.2)
	base = lerpf(base, y_praia, smoothstep(1.25, 0.55, d_praia))
	# Bacia de agua sob o atracadouro para o barco encostar.
	var dx_d: float = (x - ATRACADOURO_X) / 3.8
	var dz_d: float = (z - 13.5) / 4.2
	var d_doca: float = Vector2(dx_d, dz_d).length()
	var y_doca: float = lerpf(0.6, -2.6, smoothstep(8.6, 11.6, z))
	base = lerpf(base, minf(base, y_doca), smoothstep(1.3, 0.55, d_doca) * smoothstep(8.2, 9.8, z))
	# Passagem suave da prainha para o atracadouro.
	var s0 := Vector2(-2.5, 10.7); var s1 := Vector2(5.2, 9.3); var ds := s1 - s0
	var u_p: float = clampf((Vector2(x, z) - s0).dot(ds) / ds.length_squared(), 0.0, 1.0)
	base = lerpf(base, lerpf(0.9, 1.1, u_p), smoothstep(2.4, 1.0, Vector2(x, z).distance_to(s0 + ds * u_p)))
	# Rebaixo suave para o caminho em degraus (do atracadouro ate o pe da escada da torre).
	var cam := _ponto_mais_proximo_caminho(x, z, 6)
	if cam.x < 3.2:
		var w_cam: float = smoothstep(3.2, 1.35, cam.x)
		base = lerpf(base, cam.y - 0.08, w_cam)
	return minf(base, 9.0)

static func normal_ilha(x: float, z: float) -> Vector3:
	var e: float = 0.45
	var dx: float = relevo_ilha(x - e, z) - relevo_ilha(x + e, z)
	var dz: float = relevo_ilha(x, z - e) - relevo_ilha(x, z + e)
	return Vector3(dx, 2.0 * e, dz).normalized()

static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n_guia: Vector3,
		na: Vector3, nb: Vector3, nc: Vector3,
		ca: Color, cb: Color, cc: Color,
		uva: Vector2, uvb: Vector2, uvc: Vector2) -> void:
	if (b - a).cross(c - a).length_squared() < 1e-10:
		return
	# Em Godot, face frontal e horaria vista de fora: (c - a) x (b - a) aponta para n_guia.
	var invertido: bool = (c - a).cross(b - a).dot(n_guia) < 0.0
	if invertido:
		st.set_normal(na); st.set_color(ca); st.set_uv(uva); st.add_vertex(a)
		st.set_normal(nc); st.set_color(cc); st.set_uv(uvc); st.add_vertex(c)
		st.set_normal(nb); st.set_color(cb); st.set_uv(uvb); st.add_vertex(b)
	else:
		st.set_normal(na); st.set_color(ca); st.set_uv(uva); st.add_vertex(a)
		st.set_normal(nb); st.set_color(cb); st.set_uv(uvb); st.add_vertex(b)
		st.set_normal(nc); st.set_color(cc); st.set_uv(uvc); st.add_vertex(c)

func montar(pai: Node3D, porta_no: Node3D, longe: bool) -> Dictionary:
	rng.seed = 7391
	var resultado: Dictionary = {}
	_construir_terreno(pai, longe)
	_construir_penhascos_e_lenho(pai, longe)
	_construir_caminho_e_porto(pai, longe)
	_construir_farol(pai, porta_no, longe)
	_construir_casinha_e_muro(pai, longe)
	if not longe:
		_construir_folhagem(pai)
	resultado["vidro"] = _construir_vidro_lanterna(pai, longe)
	return resultado

func _construir_terreno(pai: Node3D, longe: bool) -> void:
	var nx: int = 16 if longe else 84
	var nz: int = 12 if longe else 64
	var e_n: float = 0.45 if longe else 0.25
	var x0: float = -24.5
	var x1: float = 24.5
	var z0: float = -18.5
	var z1: float = 18.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var grades: Array[Vector3] = []
	var normais: Array[Vector3] = []
	var cols: int = nx + 1
	for j: int in range(nz + 1):
		var vz: float = lerpf(z0, z1, float(j) / float(nz))
		for i: int in range(nx + 1):
			var vx: float = lerpf(x0, x1, float(i) / float(nx))
			var vy: float = relevo_ilha(vx, vz)
			grades.append(Vector3(vx, vy, vz))
			var ndx: float = relevo_ilha(vx - e_n, vz) - relevo_ilha(vx + e_n, vz)
			var ndz: float = relevo_ilha(vx, vz - e_n) - relevo_ilha(vx, vz + e_n)
			normais.append(Vector3(ndx, 2.0 * e_n, ndz).normalized())
	for j: int in range(nz):
		for i: int in range(nx):
			var k: int = j * cols + i
			var p00: Vector3 = grades[k]
			var p10: Vector3 = grades[k + 1]
			var p01: Vector3 = grades[k + cols]
			var p11: Vector3 = grades[k + cols + 1]
			# Descarta celulas totalmente submersas longe da ilha.
			if maxf(maxf(p00.y, p10.y), maxf(p01.y, p11.y)) < -2.7:
				continue
			var n00: Vector3 = normais[k]
			var n10: Vector3 = normais[k + 1]
			var n01: Vector3 = normais[k + cols]
			var n11: Vector3 = normais[k + cols + 1]
			var da: float = absf(p00.y - p11.y) + absf(n00.y - n11.y) * 0.4
			var db: float = absf(p10.y - p01.y) + absf(n10.y - n01.y) * 0.4
			if da <= db:
				_tri(st, p00, p10, p11, Y, n00, n10, n11, Color.WHITE, Color.WHITE, Color.WHITE, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)
				_tri(st, p00, p11, p01, Y, n00, n11, n01, Color.WHITE, Color.WHITE, Color.WHITE, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)
			else:
				_tri(st, p00, p10, p01, Y, n00, n10, n01, Color.WHITE, Color.WHITE, Color.WHITE, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)
				_tri(st, p10, p11, p01, Y, n10, n11, n01, Color.WHITE, Color.WHITE, Color.WHITE, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)
	var m := MeshInstance3D.new()
	m.name = "Terreno"
	m.mesh = st.commit()
	m.material_override = pintar(preload("res://world/lighthouse/lighthouse_ground.gdshader"))
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if not longe else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(m)

func _rocha_camadas(p: Vector3, rx: float, rz: float, h: float, niveis: int, verde: bool, lados: int = 8, longe: bool = false) -> void:
	# Preserva exatamente o numero e a ordem de sorteios de rng.
	var rot_y: float = rng.randf() * TAU
	local(p, rot_y)
	var inclina := Vector3(rng.randf_range(-0.18, 0.18) * rx, 0.0, rng.randf_range(-0.18, 0.18) * rz)
	var fatores: Array[float] = []
	for i: int in range(lados):
		fatores.append(rng.randf_range(0.82, 1.18))
	var cores_lado: Array[String] = []
	for i: int in range(lados):
		cores_lado.append(str(sorte(ROCHA_CLARA)))
	var aneis: Array = []
	for s: int in range(niveis + 1):
		var t: float = float(s) / float(niveis)
		var afina: float = 1.08 - 0.30 * t * t - (0.14 if s == niveis else 0.0)
		var ressalto: float = 1.0 + (0.09 if s > 0 and s < niveis and s % 2 == 1 else -0.05)
		var anel_pts: Array = []
		for i: int in range(lados):
			var a: float = TAU * float(i) / float(lados)
			var rr: float = afina * ressalto * fatores[i]
			var vy: float = h * t + (0.0 if s == 0 else rng.randf_range(-0.08, 0.08) * (h / float(niveis)))
			if s == niveis:
				vy = maxf(vy, h * 0.88)
			anel_pts.append(Vector3(cos(a) * rx * rr, vy, sin(a) * rz * rr) + inclina * t)
		aneis.append(anel_pts)
	var cores_nivel: Array = []
	for s: int in range(niveis):
		var y_mundo_med: float = p.y + h * (float(s) + 0.5) / float(niveis)
		var linha_cores: Array[String] = []
		for i: int in range(lados):
			var base_cor: String = str(sorte(ROCHA_MOLHADA)) if y_mundo_med < 0.75 else cores_lado[i]
			linha_cores.append(base_cor)
		cores_nivel.append(linha_cores)
	var cor_topo_str: String = ""
	if verde:
		cor_topo_str = str(sorte(MATA_TOPO))
	else:
		cor_topo_str = str(sorte(ROCHA_MOLHADA)) if p.y + h < 0.85 else str(sorte(ROCHA_CLARA))

	if longe:
		camada = 8
		for s: int in range(niveis):
			var baixo: Array = aneis[s]
			var alto: Array = aneis[s + 1]
			var brilho: float = 0.72 if s % 2 == 1 and niveis >= 3 else 1.05
			var linha_cores: Array = cores_nivel[s]
			for i: int in range(lados):
				var j: int = (i + 1) % lados
				var ang_m: float = TAU * (float(i) + 0.5) / float(lados)
				var guia := Vector3(cos(ang_m), 0.15, sin(ang_m)).normalized()
				var tom: Color = variar(str(linha_cores[i]), brilho)
				face([baixo[i], baixo[j], alto[i]], tom, guia)
				face([alto[i], baixo[j], alto[j]], variar(tom, 1.04), guia)
		var topo: Array = aneis[niveis]
		if verde:
			camada = 9
			face(topo, cor_topo_str, Y)
		else:
			camada = 8
			face(topo, variar(cor_topo_str, 1.08), Y)
		camada = -1
		volta()
		return

	_rocha_esculpida(p, rx, rz, h, niveis, verde, lados, inclina, aneis, cores_lado, cor_topo_str)
	camada = -1
	volta()

static func _catmull_v3(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: float) -> Vector3:
	var t2: float = t * t
	var t3: float = t2 * t
	return 0.5 * (
		(2.0 * p1) +
		(-p0 + p2) * t +
		(2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 +
		(-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3
	)

static func _ruido_rocha(q: Vector3) -> float:
	var a: float = sin(q.x * 0.73 + q.y * 1.17 - q.z * 0.61) * cos(q.z * 0.89 - q.x * 0.53 + q.y * 0.41)
	var b: float = sin(q.x * 1.91 - q.y * 1.43 + q.z * 1.67 + 1.3) * cos(q.x * 1.29 + q.z * 1.73 - q.y * 0.97)
	var c: float = sin(q.x * 3.71 + q.y * 2.83 + q.z * 3.19 + 2.7)
	return clampf(a * 0.55 + b * 0.30 + c * 0.15, -1.0, 1.0)

static func _estratos_rocha(wp: Vector3, dip: Vector3, fase: float, freq: float) -> float:
	var u: float = wp.dot(dip) * freq + fase + 0.22 * _ruido_rocha(wp * 0.44)
	var f: float = fposmod(u, 1.0)
	if f < 0.15:
		return lerpf(-1.0, 0.92, smoothstep(0.0, 0.15, f))
	if f < 0.38:
		return lerpf(0.92, 0.58, (f - 0.15) / 0.23)
	return lerpf(0.58, -1.0, pow((f - 0.38) / 0.62, 1.12))

static func _ponto_anel_suave(aneis: Array, s: int, lados: int, u_ang: float) -> Vector3:
	var anel: Array = aneis[s]
	var i0: int = int(floor(u_ang)) % lados
	if i0 < 0:
		i0 += lados
	var fa: float = u_ang - floor(u_ang)
	var im1: int = (i0 - 1 + lados) % lados
	var i1: int = (i0 + 1) % lados
	var i2: int = (i0 + 2) % lados
	return _catmull_v3(anel[im1] as Vector3, anel[i0] as Vector3, anel[i1] as Vector3, anel[i2] as Vector3, fa)

static func _ponto_casca_suave(aneis: Array, niveis: int, lados: int, u_ang: float, t_frac: float) -> Vector3:
	var v_niv: float = clampf(t_frac, 0.0, 1.0) * float(niveis)
	var s0: int = mini(int(floor(v_niv)), niveis - 1)
	var s1: int = s0 + 1
	var fs: float = clampf(v_niv - float(s0), 0.0, 1.0)
	var sm1: int = maxi(s0 - 1, 0)
	var s2: int = mini(s1 + 1, niveis)
	var q1: Vector3 = _ponto_anel_suave(aneis, s0, lados, u_ang)
	var q2: Vector3 = _ponto_anel_suave(aneis, s1, lados, u_ang)
	var q0: Vector3 = _ponto_anel_suave(aneis, sm1, lados, u_ang) if s0 > 0 else q1 + (q1 - q2)
	var q3: Vector3 = _ponto_anel_suave(aneis, s2, lados, u_ang) if s1 < niveis else q2 + (q2 - q1)
	return _catmull_v3(q0, q1, q2, q3, fs)

static func _avaliar_blocos(q_warp: Vector3, b_dirs: Array[Vector3], b_alts: Array[float],
		b_incls: Array[Vector3], b_tons: Array[float]) -> Array:
	# Retorna [id_bloco: int, deslocamento: float, peso_fenda: float, tom_bloco: float].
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
	var w_trans: float = smoothstep(0.0, 0.16, borda)
	var h_bloco: float = lerpf((plano1 + plano2) * 0.5, plano1, w_trans)
	var fenda_b: float = 1.0 - smoothstep(0.0, 0.15, borda)
	var w_cor: float = smoothstep(0.0, 0.32, borda)
	var tom_b: float = lerpf((b_tons[id1] + b_tons[id2]) * 0.5, b_tons[id1], w_cor)
	return [id1, h_bloco, fenda_b * fenda_b, tom_b]

func _rocha_esculpida(p: Vector3, rx: float, rz: float, h: float, niveis: int, verde: bool, lados: int,
		inclina: Vector3, aneis: Array, cores_lado: Array[String], cor_topo_str: String) -> void:
	# Gerador proprio para a pedra, deterministico a partir da posicao.
	var r_loc := RandomNumberGenerator.new()
	var semente: int = (int(round(p.x * 100.0)) * 73856093) ^ (int(round(p.y * 100.0)) * 19349663) ^ (int(round(p.z * 100.0)) * 83492791) ^ 1597334677
	r_loc.seed = semente

	# Resolucoes co-primas com 8/7/6 e 4/3/2 (meta ~220 mil triangulos, bem abaixo do teto 232.634).
	var n_seg: int = 19 if lados >= 8 else (15 if lados == 7 else 13)
	var n_vert: int = 10 if niveis >= 4 else (7 if niveis == 3 else 6)
	var n_cap: int = 3 if lados >= 7 else 2
	var r_med: float = (rx + rz) * 0.5
	var pequena: bool = lados <= 7
	var sagitta_frac: float = 1.0 - cos(PI / float(lados))
	var vies_interno: float = minf(0.135, r_med * sagitta_frac * 0.62)
	var min_in: float = -minf(0.225, r_med * 0.30)
	var max_out: float = minf(0.10, r_med * 0.16)
	var min_in_topo: float = -minf(0.225, h * 0.25)
	var max_out_topo: float = minf(0.10, h * 0.14)

	# Parametros geologicos proprios desta pedra (estratos inclinados, lajes partidas e fendas).
	var dip_ang: float = r_loc.randf() * TAU
	var dip_inc: float = r_loc.randf_range(0.24, 0.48)
	var dip := Vector3(cos(dip_ang) * dip_inc, 1.0, sin(dip_ang) * dip_inc).normalized()
	var fase_est: float = r_loc.randf() * 6.0
	var freq_est: float = r_loc.randf_range(0.35, 0.52) if lados >= 8 else r_loc.randf_range(0.46, 0.68)
	var fase_ruido := Vector3(r_loc.randf_range(-12.0, 12.0), r_loc.randf_range(-6.0, 6.0), r_loc.randf_range(-12.0, 12.0))
	var arquetipo: int = r_loc.randi_range(0, 3)

	# Lajes/planos irregulares de rocha (Voronoi 3D esticado ao longo dos estratos).
	var n_blocos: int = 9 if lados >= 8 else (7 if lados == 7 else 6)
	var b_dirs: Array[Vector3] = []
	var b_alts: Array[float] = []
	var b_incls: Array[Vector3] = []
	var b_tons: Array[float] = []
	var ang_b0: float = r_loc.randf() * TAU
	for bi: int in range(n_blocos):
		var u_b: float = (float(bi) + 0.5) / float(n_blocos)
		var by: float = lerpf(-0.68, 0.90, u_b) + r_loc.randf_range(-0.14, 0.14)
		var ba: float = ang_b0 + float(bi) * 2.39996 + r_loc.randf_range(-0.35, 0.35)
		var br: float = sqrt(maxf(0.08, 1.0 - clampf(by * by, 0.0, 0.92)))
		var bd := Vector3(cos(ba) * br, by * 1.35, sin(ba) * br)
		b_dirs.append(bd)
		b_alts.append(r_loc.randf_range(-0.16, 0.10))
		b_incls.append(Vector3(r_loc.randf_range(-0.16, 0.16), r_loc.randf_range(-0.11, 0.11), r_loc.randf_range(-0.16, 0.16)))
		b_tons.append(r_loc.randf_range(0.95, 1.05))

	# Cortes diagonais firmes para cantos partidos e massa inclinada (mais fortes em pedras menores).
	var n_cortes: int = 4 if pequena else 3
	var cortes_dir: Array[Vector3] = []
	var cortes_lim: Array[float] = []
	var cortes_forca: Array[float] = []
	for _ci: int in range(n_cortes):
		var ca: float = r_loc.randf() * TAU
		var cy: float = r_loc.randf_range(-0.05, 0.88)
		cortes_dir.append(Vector3(cos(ca), cy, sin(ca)).normalized())
		cortes_lim.append(r_loc.randf_range(0.30, 0.60) if pequena else r_loc.randf_range(0.36, 0.64))
		cortes_forca.append(r_loc.randf_range(0.32, 0.56) if pequena else r_loc.randf_range(0.24, 0.44))

	# Fendas verticais/obliquas marcantes cortando o paredao.
	var n_fendas: int = 3 if r_med > 1.5 else 2
	var fendas_ang: Array[float] = []
	var fendas_larg: Array[float] = []
	var fendas_prof: Array[float] = []
	var fendas_deriva: Array[float] = []
	for fi: int in range(n_fendas):
		fendas_ang.append((TAU * float(fi) / float(n_fendas)) + r_loc.randf_range(-0.55, 0.55))
		fendas_larg.append(r_loc.randf_range(0.16, 0.28))
		fendas_prof.append(minf(0.135, r_med * r_loc.randf_range(0.055, 0.095)))
		fendas_deriva.append(r_loc.randf_range(-0.42, 0.42))

	# Personalidade mineral distinta entre pedras vizinhas (quente/fria/clara dentro da paleta da ilha).
	var estilo_cor: int = r_loc.randi_range(0, 3)
	var tom_pedra := Color(1.0, 1.0, 1.0, 1.0)
	if estilo_cor == 0:
		# Calcario quente ao sol.
		tom_pedra = Color(r_loc.randf_range(1.03, 1.13), r_loc.randf_range(1.00, 1.07), r_loc.randf_range(0.89, 0.96), 1.0)
	elif estilo_cor == 1:
		# Granito costeiro mais frio e cinzento.
		tom_pedra = Color(r_loc.randf_range(0.84, 0.93), r_loc.randf_range(0.89, 0.96), r_loc.randf_range(0.93, 1.03), 1.0)
	elif estilo_cor == 2:
		# Arenito ocre suave.
		tom_pedra = Color(r_loc.randf_range(0.99, 1.09), r_loc.randf_range(0.91, 0.99), r_loc.randf_range(0.80, 0.89), 1.0)
	else:
		# Pedra lavada clara.
		tom_pedra = Color(r_loc.randf_range(0.96, 1.06), r_loc.randf_range(0.97, 1.06), r_loc.randf_range(0.94, 1.03), 1.0)

	var cores_lin: Array[Color] = []
	for cs: String in cores_lado:
		cores_lin.append(cor(cs))
	var cor_musgo: Color = cor(cor_topo_str if verde else MATA_TOPO[0])
	var cor_molh_a: Color = cor(ROCHA_MOLHADA[0])
	var cor_molh_b: Color = cor(ROCHA_MOLHADA[2])
	var cor_alga: Color = Color("24302c").srgb_to_linear()

	# Centro, crista obliqua e entalhes de borda para eliminar topos planos e linhas retas de tampo.
	var anel_topo_orig: Array = aneis[niveis]
	var centro_topo_orig := Vector3.ZERO
	for i: int in range(lados):
		centro_topo_orig += anel_topo_orig[i] as Vector3
	centro_topo_orig /= float(lados)
	var cume_ang: float = r_loc.randf() * TAU
	var topo_dir := Vector2(cos(cume_ang), sin(cume_ang))
	var topo_perp := Vector2(-topo_dir.y, topo_dir.x)
	var fase_borda1: float = r_loc.randf() * TAU
	var fase_borda2: float = r_loc.randf() * TAU
	var cume_desvio := Vector3(topo_dir.x * rx * r_loc.randf_range(0.12, 0.22), 0.0, topo_dir.y * rz * r_loc.randf_range(0.12, 0.22))

	var pts: Array[Vector3] = []
	var fendas_v: Array[float] = []
	var relevos_v: Array[float] = []
	var estratos_v: Array[float] = []
	var angs_v: Array[float] = []
	var bloco_v: Array[int] = []
	var tom_bloco_v: Array[float] = []

	# 1. Vertices das paredes laterais (n_vert + 1 aneis x n_seg colunas).
	for r_idx: int in range(n_vert + 1):
		var t_frac: float = float(r_idx) / float(n_vert)
		var v_niv: float = t_frac * float(niveis)
		var s0: int = mini(int(floor(v_niv)), niveis - 1)
		var s1: int = s0 + 1
		var fs: float = clampf(v_niv - float(s0), 0.0, 1.0)
		var anel_s0: Array = aneis[s0]
		var anel_s1: Array = aneis[s1]

		for a_idx: int in range(n_seg):
			var ang_frac: float = float(a_idx) / float(n_seg)
			var u_ang: float = ang_frac * float(lados)
			var i0: int = int(floor(u_ang)) % lados
			var i1: int = (i0 + 1) % lados
			var fa: float = u_ang - floor(u_ang)
			var a_rad: float = TAU * ang_frac

			# Ponto exato na malha original (referencia para margem -25/+12 cm).
			var p00: Vector3 = anel_s0[i0] as Vector3
			var p10: Vector3 = anel_s0[i1] as Vector3
			var p01: Vector3 = anel_s1[i0] as Vector3
			var p11: Vector3 = anel_s1[i1] as Vector3
			var p_orig: Vector3 = p00.lerp(p10, fa).lerp(p01.lerp(p11, fa), fs)

			# Normal externa da face original (para o clamp exato na casca de colisao).
			var eixo_h: Vector3 = Vector3(p_orig.x - inclina.x * t_frac, 0.0, p_orig.z - inclina.z * t_frac)
			var rad_out: Vector3 = eixo_h.normalized() if eixo_h.length_squared() > 1e-6 else Vector3(cos(a_rad), 0.0, sin(a_rad))
			var tu: Vector3 = p10.lerp(p11, fs) - p00.lerp(p01, fs)
			var tv: Vector3 = p01.lerp(p11, fa) - p00.lerp(p10, fa)
			var n_orig: Vector3 = tv.cross(tu)
			if n_orig.length_squared() > 1e-8:
				n_orig = n_orig.normalized()
				if n_orig.dot(rad_out) < 0.0:
					n_orig = -n_orig
			else:
				n_orig = rad_out

			# Superficie e normal continuas (Catmull-Rom): elimina a dobra horizontal em s=1 e o vinco na base de 4-oeste.
			var p_suave: Vector3 = _ponto_casca_suave(aneis, niveis, lados, u_ang, t_frac)
			var tu_s: Vector3 = _ponto_casca_suave(aneis, niveis, lados, u_ang + 0.04, t_frac) - _ponto_casca_suave(aneis, niveis, lados, u_ang - 0.04, t_frac)
			var tv_s: Vector3 = _ponto_casca_suave(aneis, niveis, lados, u_ang, minf(1.0, t_frac + 0.02)) - _ponto_casca_suave(aneis, niveis, lados, u_ang, maxf(0.0, t_frac - 0.02))
			var n_disp: Vector3 = tv_s.cross(tu_s)
			if n_disp.length_squared() > 1e-8:
				n_disp = n_disp.normalized()
				if n_disp.dot(rad_out) < 0.0:
					n_disp = -n_disp
			else:
				n_disp = rad_out
			# Evita empurrar para baixo na saia inferior; na borda superior chanfra 45 graus para quebrar a quina do tampo.
			if n_disp.y < -0.10:
				n_disp = Vector3(n_disp.x, -0.10, n_disp.z).normalized()
			if r_idx == n_vert:
				n_disp = (rad_out * 0.68 + Y * 0.73).normalized()
			elif r_idx == n_vert - 1:
				n_disp = n_disp.lerp((rad_out * 0.80 + Y * 0.60).normalized(), 0.35).normalized()

			var wp_ref: Vector3 = origem * p_orig
			var d_chao_ref: float = wp_ref.y - relevo_ilha(wp_ref.x, wp_ref.z)

			# Coordenada normalizada na rocha + deformacao organica para lajes Voronoi.
			var q_loc := Vector3(eixo_h.x / maxf(rx, 0.25), (t_frac - 0.5) * 1.45, eixo_h.z / maxf(rz, 0.25))
			var dir_esf: Vector3 = q_loc.normalized() if q_loc.length_squared() > 1e-6 else rad_out
			var r_org: float = _ruido_rocha(wp_ref * 0.55 + fase_ruido)
			var q_warp := Vector3(
				dir_esf.x + r_org * 0.07,
				dir_esf.y * 1.35 + (dir_esf.x * dip.x + dir_esf.z * dip.z) * 0.65 + r_org * 0.06,
				dir_esf.z - r_org * 0.07
			)
			var res_b: Array = _avaliar_blocos(q_warp, b_dirs, b_alts, b_incls, b_tons)
			var id_b: int = int(res_b[0])
			var h_b: float = float(res_b[1])
			var fenda_b: float = float(res_b[2])
			var tom_b: float = float(res_b[3])

			# Degraus de estratos inclinados mais limpos + planos de laje + textura mineral leve.
			var est: float = _estratos_rocha(wp_ref, dip, fase_est, freq_est)
			var amp_est: float = minf(0.125, r_med * 0.090)
			var amp_bloco: float = minf(1.05, r_med * 0.92)
			var disp: float = h_b * amp_bloco - fenda_b * minf(0.072, r_med * 0.055) + est * amp_est + r_org * minf(0.022, r_med * 0.018)

			# Cortes diagonais firmes para cantos partidos (mais pronunciados nas lascas/pedras de mar).
			var esc_corte: float = minf(0.62, r_med * (0.58 if pequena else 0.40))
			for ci: int in range(n_cortes):
				var alinha: float = dir_esf.dot(cortes_dir[ci]) - cortes_lim[ci]
				if alinha > 0.0:
					disp -= alinha * cortes_forca[ci] * esc_corte

			# Arquetipo de silhueta propria para pedras pequenas/medias (evita formato de dome/bolinho).
			if pequena:
				var px_n: float = eixo_h.x / maxf(rx, 0.25)
				var pz_n: float = eixo_h.z / maxf(rz, 0.25)
				var s_dir: float = px_n * topo_dir.x + pz_n * topo_dir.y
				var s_perp: float = px_n * topo_perp.x + pz_n * topo_perp.y
				if arquetipo == 0:
					disp += (s_dir * 0.08 - maxf(0.0, -s_dir) * t_frac * 0.14)
				elif arquetipo == 1:
					var calha: float = 1.0 - smoothstep(0.0, 0.42, absf(s_perp))
					disp -= calha * (0.04 + 0.12 * t_frac)
				elif arquetipo == 2:
					disp += (0.07 if s_dir > 0.05 else -0.09) * smoothstep(0.25, 0.85, t_frac)
				else:
					disp += (s_dir * 0.065 + s_perp * 0.045) * (0.4 + 0.6 * t_frac)

			# Fendas verticais/obliquas profundas.
			var fenda_w: float = fenda_b * 0.72
			for fi: int in range(n_fendas):
				var af: float = fendas_ang[fi] + fendas_deriva[fi] * (t_frac - 0.5) + 0.08 * sin(t_frac * 5.8 + fendas_ang[fi])
				var da: float = absf(atan2(sin(a_rad - af), cos(a_rad - af)))
				if da < fendas_larg[fi]:
					var wf: float = 1.0 - da / fendas_larg[fi]
					var wf2: float = wf * wf
					disp -= wf2 * fendas_prof[fi]
					fenda_w = maxf(fenda_w, wf2)

			# Borda superior chanfrada com entalhes assimetricos (quebra a quina de tampo plano em 4-oeste).
			if r_idx >= n_vert - 1:
				var w_borda: float = 1.0 if r_idx == n_vert else 0.42
				var proj_rim: float = ((p_orig.x - centro_topo_orig.x) / maxf(rx, 0.4)) * topo_dir.x + ((p_orig.z - centro_topo_orig.z) / maxf(rz, 0.4)) * topo_dir.y
				var entalhe: float = 0.55 * sin(a_rad * 2.0 + fase_borda1) + 0.45 * cos(a_rad * 3.0 + fase_borda2)
				disp += (proj_rim * 0.12 + entalhe * 0.105 - 0.105) * w_borda

			# Deslocamento continuo + contraforte horizontal suave no encontro com o terreno (sem dobra invertida).
			var v_desl: Vector3 = (p_suave - p_orig) + n_disp * (disp - vies_interno)
			var w_base: float = (1.0 - smoothstep(-0.30, 0.85, d_chao_ref)) * (1.0 - smoothstep(0.16, 0.48, t_frac))
			if w_base > 0.001:
				var contraforte: float = (0.055 + 0.035 * sin(a_rad * 3.0 + dip_ang)) * w_base
				v_desl += rad_out * contraforte

			# Clamp rigoroso em relacao a casca original (-22,5 cm para dentro, +10 cm para fora).
			var min_in_loc: float = lerpf(min_in, -0.08, w_base * 0.70)
			var dn_orig: float = v_desl.dot(n_orig)
			var tang: Vector3 = v_desl - n_orig * dn_orig
			var max_tang: float = minf(0.13, r_med * 0.16)
			if tang.length() > max_tang:
				tang = tang.normalized() * max_tang
			var dn_clamped: float = clampf(dn_orig, min_in_loc, max_out)
			var v_final: Vector3 = n_orig * dn_clamped + tang
			var lim_len: float = (max_out + 0.01) if dn_clamped > 0.02 else (absf(min_in_loc) + 0.01)
			if v_final.length() > lim_len:
				v_final = v_final.normalized() * lim_len

			var p_final: Vector3 = p_orig + v_final
			pts.append(p_final)
			fendas_v.append(clampf(fenda_w, 0.0, 1.0))
			relevos_v.append(disp)
			estratos_v.append(est)
			angs_v.append(ang_frac)
			bloco_v.append(id_b)
			tom_bloco_v.append(tom_b)

	# 2. Vertices do topo irregular (crista quebrada + degrau de fratura com declives reais de 15-24 graus).
	var idx_borda: int = n_vert * n_seg
	var idx_cap_ini: int = pts.size()
	for c_idx: int in range(1, n_cap):
		var rho_base: float = 1.0 - float(c_idx) / float(n_cap)
		for a_idx: int in range(n_seg):
			var ang_frac: float = float(a_idx) / float(n_seg)
			var a_rad_t: float = TAU * ang_frac
			# Quebra a circularidade dos aneis do topo.
			var rho: float = clampf(rho_base * (1.0 + 0.12 * sin(a_rad_t * 2.0 + fase_borda2)), 0.12, 0.90)
			var u_ang: float = ang_frac * float(lados)
			var i0: int = int(floor(u_ang)) % lados
			var i1: int = (i0 + 1) % lados
			var fa: float = u_ang - floor(u_ang)
			var p_rim_orig: Vector3 = (anel_topo_orig[i0] as Vector3).lerp(anel_topo_orig[i1] as Vector3, fa)
			var p_rim_real: Vector3 = pts[idx_borda + a_idx]
			var centro_alvo: Vector3 = centro_topo_orig + cume_desvio * (1.0 - rho)
			var p_base_t: Vector3 = centro_alvo.lerp(p_rim_real, rho)
			var y_orig_t: float = lerpf(centro_topo_orig.y, p_rim_orig.y, rho)

			var wp_t: Vector3 = origem * Vector3(p_base_t.x, y_orig_t, p_base_t.z)
			var r_t: float = _ruido_rocha(wp_t * 0.68 + fase_ruido)
			var rx_n: float = (p_base_t.x - centro_topo_orig.x) / maxf(rx, 0.25)
			var rz_n: float = (p_base_t.z - centro_topo_orig.z) / maxf(rz, 0.25)
			var q_loc_t := Vector3(rx_n, 0.78, rz_n)
			var dir_t: Vector3 = q_loc_t.normalized()
			var q_warp_t := Vector3(
				dir_t.x + r_t * 0.07,
				dir_t.y * 1.35 + (dir_t.x * dip.x + dir_t.z * dip.z) * 0.65 + r_t * 0.06,
				dir_t.z - r_t * 0.07
			)
			var res_bt: Array = _avaliar_blocos(q_warp_t, b_dirs, b_alts, b_incls, b_tons)
			var id_bt: int = int(res_bt[0])
			var h_bt: float = float(res_bt[1])
			var fenda_bt: float = float(res_bt[2])
			var tom_bt: float = float(res_bt[3])

			# Topografia partida: crista alta de um lado, degrau de fratura acentuado e bacia rebaixada do outro.
			var proj_t: float = rx_n * topo_dir.x + rz_n * topo_dir.y
			var perp_t: float = rx_n * topo_perp.x + rz_n * topo_perp.y
			var degrau_t: float = (smoothstep(-0.12, 0.14, proj_t + 0.16 * r_t) * 2.0 - 1.0) * minf(0.145, h * 0.095)
			var crista_t: float = (1.0 - smoothstep(0.0, 0.52, absf(perp_t - 0.12 * sin(proj_t * 3.0 + fase_borda1)))) * minf(0.115, h * 0.085)
			var fenda_cume: float = 0.0
			if pequena and arquetipo == 1:
				fenda_cume = (1.0 - smoothstep(0.0, 0.35, absf(perp_t))) * 0.16
			var est_t_val: float = _estratos_rocha(wp_t, dip, fase_est, freq_est * 0.95)
			var est_t: float = est_t_val * minf(0.090, h * 0.05)
			var rel_t: float = degrau_t + crista_t - fenda_cume + proj_t * minf(0.125, h * 0.08) + h_bt * minf(0.95, h * 0.42) + est_t - fenda_bt * 0.075 - 0.060
			var dy_t: float = clampf(rel_t, min_in_topo, max_out_topo)

			pts.append(Vector3(p_base_t.x, y_orig_t + dy_t, p_base_t.z))
			fendas_v.append(clampf(fenda_bt * 0.85 + (0.65 if fenda_cume > 0.04 else 0.0) + clampf(-est_t * 3.2, 0.0, 0.35), 0.0, 1.0))
			relevos_v.append(rel_t)
			estratos_v.append(est_t_val)
			angs_v.append(ang_frac)
			bloco_v.append(id_bt)
			tom_bloco_v.append(tom_bt)

	# Ponto central do topo (crista deslocada ou rebaixo em fenda).
	var idx_centro: int = pts.size()
	var p_c_alvo: Vector3 = centro_topo_orig + cume_desvio
	var wp_c: Vector3 = origem * p_c_alvo
	var r_c: float = _ruido_rocha(wp_c * 0.68 + fase_ruido)
	var dir_c := Vector3(cume_desvio.x / maxf(rx, 0.25), 0.92, cume_desvio.z / maxf(rz, 0.25)).normalized()
	var q_warp_c := Vector3(dir_c.x + r_c * 0.06, dir_c.y * 1.35 + (dir_c.x * dip.x + dir_c.z * dip.z) * 0.65, dir_c.z - r_c * 0.06)
	var res_bc: Array = _avaliar_blocos(q_warp_c, b_dirs, b_alts, b_incls, b_tons)
	var cume_sinal: float = -0.09 if (pequena and arquetipo == 1) else 0.090
	var est_c_val: float = _estratos_rocha(wp_c, dip, fase_est, freq_est * 0.95)
	var est_c: float = est_c_val * minf(0.090, h * 0.05)
	var rel_c: float = cume_sinal + float(res_bc[1]) * minf(0.85, h * 0.38) + est_c
	var dy_c: float = clampf(rel_c, min_in_topo, max_out_topo)
	pts.append(Vector3(p_c_alvo.x, centro_topo_orig.y + dy_c, p_c_alvo.z))
	fendas_v.append(0.55 if (pequena and arquetipo == 1) else float(res_bc[2]) * 0.60)
	relevos_v.append(rel_c)
	estratos_v.append(est_c_val)
	angs_v.append(0.0)
	bloco_v.append(int(res_bc[0]))
	tom_bloco_v.append(float(res_bc[3]))

	# 3. Triangulacao adaptada as fronteiras dos blocos de rocha.
	var tris: Array[Vector3i] = []
	for r_idx: int in range(n_vert):
		var base0: int = r_idx * n_seg
		var base1: int = (r_idx + 1) * n_seg
		for a_idx: int in range(n_seg):
			var a_next: int = (a_idx + 1) % n_seg
			var i00: int = base0 + a_idx
			var i10: int = base0 + a_next
			var i01: int = base1 + a_idx
			var i11: int = base1 + a_next
			var ang_m: float = TAU * (float(a_idx) + 0.5) / float(n_seg)
			var guia := Vector3(cos(ang_m), 0.15, sin(ang_m)).normalized()
			_add_quad_rocha(tris, pts, bloco_v, relevos_v, i00, i10, i01, i11, guia)

	# Faixas concentricas do topo.
	var anel_ext: int = idx_borda
	for c_idx: int in range(1, n_cap):
		var anel_int: int = idx_cap_ini + (c_idx - 1) * n_seg
		for a_idx: int in range(n_seg):
			var a_next: int = (a_idx + 1) % n_seg
			_add_quad_rocha(tris, pts, bloco_v, relevos_v, anel_ext + a_idx, anel_ext + a_next, anel_int + a_idx, anel_int + a_next, Y)
		anel_ext = anel_int

	# Leque final ate o centro do topo.
	for a_idx: int in range(n_seg):
		var a_next: int = (a_idx + 1) % n_seg
		_add_tri_rocha(tris, pts, anel_ext + a_idx, anel_ext + a_next, idx_centro, Y)

	_apoio_pedra(pts, aneis, idx_cap_ini, tris)
	_emitir_rocha_malha(pts, tris, fendas_v, relevos_v, estratos_v, angs_v, tom_bloco_v,
		verde, lados, cores_lin, tom_pedra, cor_musgo, cor_molh_a, cor_molh_b, cor_alga)

static func _add_quad_rocha(tris: Array[Vector3i], pts: Array[Vector3], bloco_v: Array[int],
		relevos_v: Array[float], i00: int, i10: int, i01: int, i11: int, guia: Vector3) -> void:
	var diag_a_mesmo: bool = bloco_v[i00] == bloco_v[i11]
	var diag_b_mesmo: bool = bloco_v[i10] == bloco_v[i01]
	var usa_diag_a: bool = false
	if diag_a_mesmo != diag_b_mesmo:
		usa_diag_a = diag_a_mesmo
	else:
		usa_diag_a = absf(relevos_v[i00] - relevos_v[i11]) <= absf(relevos_v[i10] - relevos_v[i01])
	if usa_diag_a:
		_add_tri_rocha(tris, pts, i00, i10, i11, guia)
		_add_tri_rocha(tris, pts, i00, i11, i01, guia)
	else:
		_add_tri_rocha(tris, pts, i00, i10, i01, guia)
		_add_tri_rocha(tris, pts, i01, i10, i11, guia)

static func _add_tri_rocha(tris: Array[Vector3i], pts: Array[Vector3], ia: int, ib: int, ic: int, guia: Vector3) -> void:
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

func _emitir_rocha_malha(pts: Array[Vector3], tris: Array[Vector3i], fendas_v: Array[float],
		relevos_v: Array[float], estratos_v: Array[float], angs_v: Array[float], tom_bloco_v: Array[float],
		verde: bool, lados: int, cores_lin: Array[Color], tom_pedra: Color, cor_musgo: Color,
		cor_molh_a: Color, cor_molh_b: Color, cor_alga: Color) -> void:
	var n_pts: int = pts.size()
	var n_tris: int = tris.size()
	var fn: Array[Vector3] = []
	var fn_unit: Array[Vector3] = []
	fn.resize(n_tris)
	fn_unit.resize(n_tris)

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
		fn_unit[ti] = n_area.normalized() if n_area.length_squared() > 1e-12 else Y
		(adj[tri.x] as Array).append(ti)
		(adj[tri.y] as Array).append(ti)
		(adj[tri.z] as Array).append(ti)

	var inv_basis: Basis = origem.basis
	var alpha_rocha: float = 8.0 / 255.0

	for ti: int in range(n_tris):
		var tri: Vector3i = tris[ti]
		var n_ref: Vector3 = fn_unit[ti]
		var idx_base: int = v.size()
		var cantos: Array[int] = [tri.x, tri.y, tri.z]
		for ci: int in range(3):
			var vi: int = cantos[ci]
			# Pondera continuamente pelo angulo: planos amplos ficam limpos (sem triangulo isolado estourando),
			# enquanto quinas reais > 38 graus mantem vinco firme de rocha partida.
			var soma_n := Vector3.ZERO
			var lista: Array = adj[vi] as Array
			for ki: int in range(lista.size()):
				var t2: int = int(lista[ki])
				var dot_n: float = n_ref.dot(fn_unit[t2])
				if _na_praia:
					soma_n += fn_unit[t2] * smoothstep(-.82,.38,dot_n)
				elif dot_n > 0.56:
					var wn: float = smoothstep(0.56, 0.93, dot_n)
					soma_n += fn[t2] * (wn * wn)
			var n_loc: Vector3 = soma_n.normalized() if soma_n.length_squared() > 1e-10 else n_ref
			var wp: Vector3 = origem * pts[vi]
			var nw: Vector3 = (inv_basis * n_loc).normalized()

			# Cor mineral interpolada + variacao suave por laje.
			var u_c: float = angs_v[vi] * float(lados)
			var ic0: int = int(floor(u_c)) % lados
			var ic1: int = (ic0 + 1) % lados
			var fc: float = u_c - floor(u_c)
			var c_base: Color = cores_lin[ic0].lerp(cores_lin[ic1], fc)
			var tb: float = tom_bloco_v[vi]
			c_base = Color(c_base.r * tom_pedra.r * tb, c_base.g * tom_pedra.g * tb, c_base.b * tom_pedra.b * tb, alpha_rocha)

			# Sombra em fendas, sob degraus de estrato, desgaste claro em cristas/quinas e contato com o solo.
			var fenda_i: float = fendas_v[vi]
			var rel_i: float = relevos_v[vi]
			var est_i: float = estratos_v[vi]
			var ao_fenda: float = 1.0 - 0.38 * fenda_i
			var ao_rel: float = clampf(1.0 + rel_i * 0.72, 0.80, 1.14)
			var ao_est: float = lerpf(0.89, 1.06, smoothstep(-0.65, 0.65, est_i))
			var ao_sub: float = lerpf(0.74, 1.0, smoothstep(-0.35, 0.16, nw.y))
			var d_chao: float = wp.y - relevo_ilha(wp.x, wp.z)
			var ao_base: float = lerpf(0.72, 1.0, smoothstep(-0.08, 0.62, d_chao))
			var mult_luz: float = ao_fenda * ao_rel * ao_est * ao_sub * ao_base
			var c_final := Color(c_base.r * mult_luz, c_base.g * mult_luz, c_base.b * mult_luz, alpha_rocha)

			# Encontro suave com a relva no pe da pedra em terra alta.
			if wp.y > 1.8 and d_chao < 0.38:
				var w_solo: float = (1.0 - smoothstep(-0.05, 0.38, d_chao)) * smoothstep(1.8, 2.8, wp.y) * 0.34
				c_final = c_final.lerp(cor_musgo * 0.72, w_solo)

			# Musgo apenas onde assenta: planos horizontais altos, fora de cristas salientes e quinas.
			if nw.y > 0.72 and wp.y > 2.25:
				var m_ang: float = smoothstep(0.72, 0.92, nw.y)
				var m_alt: float = smoothstep(2.25, 3.55, wp.y)
				var m_oco: float = 1.0 - smoothstep(0.01, 0.11, rel_i)
				var m_ruido: float = smoothstep(-0.08, 0.50, _ruido_rocha(wp * 0.50 + Vector3(3.1, 0.0, -2.4)) + (0.24 if verde else -0.32))
				var m_forca: float = 0.78 if verde else 0.22
				var m_peso: float = clampf(m_ang * m_alt * (0.28 + 0.72 * m_oco) * m_ruido * m_forca, 0.0, 0.80)
				c_final = c_final.lerp(cor_musgo, m_peso)

			# Faixa molhada bem legivel e ondulada junto ao mar (sobe nas fendas, seca mais baixo nas cristas).
			var onda_mar: float = 1.62 + 0.38 * sin(wp.x * 0.42 + wp.z * 0.36) + 0.24 * cos(wp.x * 1.12 - wp.z * 0.94) + 0.22 * _ruido_rocha(wp * 0.68) + 0.48 * fenda_i - 0.25 * maxf(0.0, rel_i * 4.0)
			var molhado: float = 1.0 - smoothstep(onda_mar - 0.44, onda_mar + 0.22, wp.y)
			if _na_praia:
				# Na enseada a espuma só alcança o pé dos blocos baixos.
				var marca := .13+.07*sin(5.*wp.x+wp.z)+.09*fenda_i+.06*_ruido_rocha(wp*3.)
				molhado = 1.-smoothstep(marca-.14,marca+.16,wp.y)
			if molhado > 0.001:
				var c_molh: Color = cor_molh_a.lerp(cor_molh_b, 0.5 + 0.5 * _ruido_rocha(wp * 0.85))
				var zona_mare: float = 1.0 - smoothstep(0.25, 1.25, wp.y - 0.22 * _ruido_rocha(wp * 0.9))
				c_molh = c_molh.lerp(cor_alga, zona_mare * 0.62)
				var esc_mar: float = lerpf(0.48, 0.76, smoothstep(-0.10, 1.35, wp.y))
				c_molh = Color(c_molh.r * esc_mar, c_molh.g * esc_mar, c_molh.b * esc_mar, alpha_rocha)
				c_final = c_final.lerp(c_molh, molhado * 0.92)

			c_final.a = alpha_rocha
			v.append(wp)
			ns.append(nw)
			col.append(c_final)
			bordas.append(Vector2.ZERO)

		ix.append(idx_base)
		ix.append(idx_base + 1)
		ix.append(idx_base + 2)

var _ilha_pedras: Node3D
var _na_praia := false
var _numero_pedra := 0

func _apoio_pedra(pts: Array[Vector3], aneis: Array, inicio_topo: int, tris: Array[Vector3i]) -> void:
	if _ilha_pedras == null or relevo_ilha(origem.origin.x, origem.origin.z) < 0.0:
		return
	var caixa := AABB(origem * pts[0], Vector3.ZERO)
	for v in pts:
		caixa = caixa.expand(origem * v)
	# Reservar a enseada inteira e a faixa do casco, da arca e da escada.
	if caixa.end.z > 7.5 and caixa.position.x < 8.5 and caixa.end.x > -10.0:
		return
	if caixa.end.z > 5.5 and caixa.position.x < 4.0 and caixa.end.x > -9.0:
		return
	var c := caixa.get_center()
	var raio := Vector2(caixa.size.x, caixa.size.z).length() * 0.5
	if distancia_caminho(c.x, c.z) < raio + 1.05 + 1.5:
		return
	if absf(c.x - TORRE_POS.x) < raio + 2.9 and absf(c.z - 1.0) < raio + 3.5:
		return
	var corpo := StaticBody3D.new()
	_numero_pedra += 1
	corpo.name = "PedraFarol%d" % _numero_pedra
	corpo.collision_mask = 0
	corpo.transform = origem
	var forma := CollisionShape3D.new()
	if _numero_pedra in [3, 4]:
		var faces := PackedVector3Array()
		for tri in tris:
			faces.append(pts[tri.x])
			faces.append(pts[tri.y])
			faces.append(pts[tri.z])
		var crista := ConcavePolygonShape3D.new()
		crista.set_faces(faces)
		forma.shape = crista
	else:
		var casco := ConvexPolygonShape3D.new()
		# A envoltória das saliências fecha os sulcos como uma parede.
		# Usar os perfis anteriores à escultura, recuados pela profundidade
		# das fendas. Manter a altura dos pontos de apoio do cume.
		var apoio := PackedVector3Array()
		for anel: Array in aneis:
			for v: Vector3 in anel:
				var radial := Vector3(v.x, 0.0, v.z)
				apoio.append(v - radial * minf(0.10, 0.135 / maxf(radial.length(), 0.01)))
		for i in range(inicio_topo, pts.size()):
			apoio.append(pts[i])
		casco.points = apoio
		forma.shape = casco
	corpo.add_child(forma)
	_ilha_pedras.add_child(corpo)

func _construir_penhascos_e_lenho(pai: Node3D, longe: bool) -> void:
	# Penhascos costeiros em camadas facetadas ao redor da ilha (exceto enseada da praia).
	var passos_borda: int = 10 if longe else 32
	for i: int in range(passos_borda):
		var ang: float = TAU * float(i) / float(passos_borda) + rng.randf_range(-0.04, 0.04)
		var px: float = cos(ang) * 20.5
		var pz: float = sin(ang) * 14.8
		# Deixa livre a enseada de areia a sul e a frente do atracadouro.
		if pz > 7.5 and px > -10.0 and px < 8.5:
			continue
		if distancia_caminho(px, pz) < 2.6:
			continue
		var h_solo: float = relevo_ilha(px * 0.78, pz * 0.78)
		var alt: float = clampf(h_solo + rng.randf_range(1.6, 3.0), 3.4, 9.2)
		var rx: float = rng.randf_range(2.6, 4.4)
		var rz: float = rng.randf_range(2.2, 3.8)
		var niv: int = 1 if longe else 4
		_rocha_camadas(Vector3(px, -2.5, pz), rx, rz, alt, niv, alt > 5.0, 5 if longe else 8, longe)

	_ilha_pedras = null if longe else pai
	# Esporao rochoso atras do farol atingindo 9,0 m.
	var cristas: Array = [
		[Vector3(-11.8, 3.2, -6.8), 3.6, 3.2, 5.8, true],
		[Vector3(-14.6, 1.8, -3.5), 3.3, 2.9, 6.2, true],
		[Vector3(-9.5, 4.2, -9.8), 3.2, 2.8, 4.6, true],
		[Vector3(-1.2, 3.4, -11.4), 3.5, 2.6, 4.4, true],
		[Vector3(12.2, 2.2, -7.8), 3.2, 2.8, 5.0, true],
		[Vector3(14.5, 0.8, 1.2), 3.4, 2.9, 5.1, true],
		[Vector3(-13.8, 1.4, 4.8), 3.1, 2.8, 4.5, true],
		[Vector3(-11.2, -1.2, 10.6), 2.8, 2.4, 3.4, false],
	]
	var max_cristas: int = 5 if longe else cristas.size()
	for ci: int in range(max_cristas):
		var q: Array = cristas[ci]
		_rocha_camadas(q[0] as Vector3, float(q[1]), float(q[2]), float(q[3]), 1 if longe else 4, bool(q[4]), 5 if longe else 8, longe)

	_ilha_pedras = null
	# Pedras caidas na agua ao redor da ilha e junto a praia/atracadouro.
	var pedras_mar: Array = [
		[Vector3(-14.5, -1.8, 13.8), 2.1, 1.7, 3.2],
		[Vector3(-17.8, -1.9, 10.5), 1.6, 1.4, 2.6],
		[Vector3(-10.8, -1.4, 15.8), 1.4, 1.2, 2.1],
		[Vector3(0.8, -1.3, 15.2), 1.3, 1.1, 1.9],
		[Vector3(11.6, -1.7, 13.4), 2.2, 1.8, 3.4],
		[Vector3(14.8, -1.6, 9.8), 1.7, 1.5, 2.7],
		[Vector3(21.5, -2.0, -4.5), 2.4, 1.9, 3.8],
		[Vector3(17.5, -1.9, -13.2), 2.0, 1.7, 3.1],
		[Vector3(-2.5, -2.0, -17.5), 2.3, 1.8, 3.4],
		[Vector3(-18.2, -2.0, -12.4), 2.5, 2.0, 3.9],
		[Vector3(-22.8, -1.9, -1.2), 2.1, 1.7, 3.3],
		[Vector3(9.4, -1.2, 15.8), 1.1, 0.9, 1.8],
	]
	var max_pedras: int = 4 if longe else pedras_mar.size()
	for idx: int in range(max_pedras):
		var pm: Array = pedras_mar[idx]
		_na_praia = not longe and idx in [0,1,2,3,4,5,11]
		_rocha_camadas(pm[0] as Vector3, float(pm[1]), float(pm[2]), float(pm[3]), 1 if longe else 3, false, 5 if longe else 7, longe)
	_na_praia = false

	if not longe:
		# Lascas menores na margem da praia e encosta.
		for k: int in range(18):
			var ang: float = rng.randf() * TAU
			var dist: float = rng.randf_range(11.0, 20.5)
			var rx_p: float = cos(ang) * dist
			var rz_p: float = sin(ang) * dist * 0.76
			if distancia_caminho(rx_p, rz_p) < 2.2:
				continue
			if Vector2(rx_p - TORRE_POS.x, rz_p - TORRE_POS.z).length() < 4.5:
				continue
			if Vector2(rx_p - CASINHA_POS.x, rz_p - CASINHA_POS.z).length() < 4.0:
				continue
			var y_p: float = relevo_ilha(rx_p, rz_p)
			if y_p < -0.5 or y_p > 7.8:
				continue
			# Como na borda, reservar a enseada para o casco e a escada.
			# Distribuir as lascas na margem oeste sem sortear de novo.
			if rz_p > 7.5 and rx_p > -10.0 and rx_p < 8.5:
				rx_p = -10.0 - (rx_p + 10.0) * 0.08
				y_p = relevo_ilha(rx_p, rz_p)
			_ilha_pedras = pai
			_rocha_camadas(Vector3(rx_p, y_p - 0.5, rz_p), rng.randf_range(0.55, 1.25), rng.randf_range(0.45, 1.1), rng.randf_range(0.8, 1.65), 2, false, 6)

		_ilha_pedras = null
		# Arvore seca no topo oeste, inclinada pelo vento do mar.
		_arvore_seca(Vector3(-11.8, relevo_ilha(-11.8, -1.4), -1.4))
		# Troncos e galhos lenhosos dos tres arbustos vergados pelo vento.
		for pos_arb: Vector3 in _posicoes_arbustos():
			_tronco_arbusto(pos_arb)

	juntar(pai, "Penhascos", 0, not longe)

static func _posicoes_arbustos() -> Array[Vector3]:
	return [
		Vector3(-9.6, relevo_ilha(-9.6, 2.2), 2.2),
		Vector3(10.6, relevo_ilha(10.6, -2.2), -2.2),
		Vector3(-8.8, relevo_ilha(-8.8, -8.2), -8.2),
	]

static func _amostrar_curva_lenho(ctrl: PackedVector3Array, raios_c: PackedFloat32Array, passos: int) -> Array:
	var n_c: int = ctrl.size()
	var pts := PackedVector3Array()
	var rs := PackedFloat32Array()
	var ts := PackedFloat32Array()
	for k: int in range(passos + 1):
		var u_tot: float = float(k) / float(passos)
		var seg_f: float = u_tot * float(n_c - 1)
		var i1: int = mini(int(floor(seg_f)), n_c - 2)
		var i2: int = i1 + 1
		var lt: float = clampf(seg_f - float(i1), 0.0, 1.0)
		var p1: Vector3 = ctrl[i1]
		var p2: Vector3 = ctrl[i2]
		var p0: Vector3 = ctrl[i1 - 1] if i1 > 0 else p1 + (p1 - p2)
		var p3: Vector3 = ctrl[i2 + 1] if i2 < n_c - 1 else p2 + (p2 - p1)
		pts.append(_catmull_v3(p0, p1, p2, p3, lt))
		rs.append(lerpf(raios_c[i1], raios_c[i2], lt))
		ts.append(u_tot)
	return [pts, rs, ts]

static func _desviar_rocha_raiz(wx: float, wz: float) -> Vector2:
	# Afasta suavemente pontas de raiz das pedras vizinhas a oeste/noroeste da arvore.
	var p := Vector2(wx, wz)
	var rochas: Array = [
		[Vector2(-14.6, -3.5), Vector2(3.45, 3.05)],
		[Vector2(-11.8, -6.8), Vector2(3.75, 3.35)],
	]
	for q: Array in rochas:
		var c: Vector2 = q[0] as Vector2
		var rr: Vector2 = q[1] as Vector2
		var rel := Vector2((p.x - c.x) / rr.x, (p.y - c.y) / rr.y)
		var d: float = rel.length()
		if d < 1.04 and d > 1e-4:
			var push: Vector2 = rel / d * 1.04
			p = Vector2(c.x + push.x * rr.x, c.y + push.y * rr.y)
	return p

func _emitir_tubo_lenho(pts: PackedVector3Array, rs: PackedFloat32Array, ts: PackedFloat32Array, n_rad: int,
		torcao: float, n_sulcos: float, prof_sulco: float, fase_casca: float,
		raizes_angs: PackedFloat32Array, nos: Array,
		cor_base: Color, cor_topo: Color, cor_fenda: Color, cor_musgo: Color,
		fechar_ponta: bool, r_max_extra: float) -> void:
	var n_aneis: int = pts.size()
	if n_aneis < 2 or n_rad < 3:
		return

	# Direcao predominante do ramo para alinhar o veio da madeira no shader (2=Y, 13=X, 14=Z).
	var dir_geral: Vector3 = pts[n_aneis - 1] - pts[0]
	var eixo_dom: int = dir_geral.abs().max_axis_index()
	var tipo_fibra: float = 13.0 if eixo_dom == 0 else (14.0 if eixo_dom == 2 else 2.0)
	var alpha_lenho: float = tipo_fibra / 255.0

	# Tangentes suaves e quadro de transporte paralelo (sem torcao brusca nas curvas).
	var tangs: Array[Vector3] = []
	for i: int in range(n_aneis):
		var d_t: Vector3 = Y
		if i == 0:
			d_t = pts[1] - pts[0]
		elif i == n_aneis - 1:
			d_t = pts[n_aneis - 1] - pts[n_aneis - 2]
		else:
			d_t = pts[i + 1] - pts[i - 1]
		if d_t.length_squared() > 1e-10:
			tangs.append(d_t.normalized())
		else:
			tangs.append(tangs[i - 1] if i > 0 else Y)

	var ref0: Vector3 = X if absf(tangs[0].x) < 0.85 else Z
	var u_frame: Vector3 = tangs[0].cross(ref0).normalized()
	var v_frame: Vector3 = tangs[0].cross(u_frame).normalized()

	var verts: Array[Vector3] = []
	var rads_v: Array[Vector3] = []
	var ts_v: Array[float] = []
	var sulcos_v: Array[float] = []
	var nos_v: Array[float] = []

	for i: int in range(n_aneis):
		if i > 0:
			var u_proj: Vector3 = u_frame - tangs[i] * u_frame.dot(tangs[i])
			if u_proj.length_squared() < 1e-8:
				var ref_i: Vector3 = X if absf(tangs[i].x) < 0.85 else Z
				u_proj = tangs[i].cross(ref_i)
			u_frame = u_proj.normalized()
			v_frame = tangs[i].cross(u_frame).normalized()

		var p_c: Vector3 = pts[i]
		var r_b: float = rs[i]
		var t_i: float = ts[i]
		var w_raiz: float = 0.0
		if not raizes_angs.is_empty():
			w_raiz = 1.0 - smoothstep(0.02, 0.28, t_i)

		for j: int in range(n_rad):
			var ang: float = TAU * float(j) / float(n_rad)
			var rad_dir: Vector3 = (u_frame * cos(ang) + v_frame * sin(ang)).normalized()

			# Sulcos espiralados de casca torcida pelo vento.
			var a_tw: float = ang + t_i * torcao + fase_casca
			var s1: float = sin(a_tw * n_sulcos + 0.42 * sin(t_i * 8.5 + fase_casca))
			var s2: float = sin(a_tw * (n_sulcos * 1.65 + 1.0) - t_i * 6.0 + fase_casca * 1.9)
			var fibra_h: float = s1 * 0.65 + s2 * 0.35
			var oval: float = 0.05 * sin(ang * 2.0 + t_i * torcao * 0.55 + fase_casca)

			# Contrafortes das raizes na base do tronco.
			var flauta_r: float = 0.0
			if w_raiz > 0.001:
				var ang_h: float = atan2(rad_dir.z, rad_dir.x)
				for a_r: float in raizes_angs:
					var da_r: float = atan2(sin(ang_h - a_r), cos(ang_h - a_r))
					flauta_r += exp(-(da_r * da_r) / 0.16)
				flauta_r = (flauta_r - 0.35) * 0.13 * w_raiz

			# Nos da casca e colares onde nascem os galhos.
			var extra_no: float = 0.0
			var esc_no: float = 0.0
			for no_info: Array in nos:
				var t_n: float = float(no_info[0])
				var dir_n: Vector3 = no_info[1] as Vector3
				var lt_n: float = float(no_info[2])
				var la_n: float = float(no_info[3])
				var alt_n: float = float(no_info[4])
				var cav_n: float = float(no_info[5])
				var dt_n: float = (t_i - t_n) / lt_n
				if absf(dt_n) > 2.4:
					continue
				var alin_n: float = clampf(rad_dir.dot(dir_n), -1.0, 1.0)
				var d_ang2: float = 2.0 * (1.0 - alin_n) / (la_n * la_n)
				var d2_n: float = dt_n * dt_n + d_ang2
				if d2_n < 4.5:
					var g_no: float = exp(-d2_n)
					var anel_no: float = g_no * (1.0 - cav_n * exp(-d2_n * 3.8))
					extra_no += anel_no * alt_n
					esc_no = maxf(esc_no, g_no * (0.38 + 0.62 * exp(-d2_n * 3.2)))

			var dr: float = r_b * (fibra_h * prof_sulco + oval + flauta_r) + extra_no
			if r_max_extra > 0.0:
				dr = clampf(dr, -r_b * 0.20, r_max_extra)
			var r_fin: float = maxf(0.0035, r_b + dr)
			verts.append(p_c + rad_dir * r_fin)
			rads_v.append(rad_dir)
			ts_v.append(t_i)
			sulcos_v.append(fibra_h)
			nos_v.append(esc_no)

	var idx_ponta: int = -1
	if fechar_ponta:
		idx_ponta = verts.size()
		var tang_f: Vector3 = tangs[n_aneis - 1]
		var comp_ponta: float = maxf(rs[n_aneis - 1] * 2.0, 0.015)
		verts.append(pts[n_aneis - 1] + tang_f * comp_ponta)
		rads_v.append(tang_f)
		ts_v.append(1.0)
		sulcos_v.append(0.15)
		nos_v.append(0.0)

	# Triangulacao com orientacao garantida para fora.
	var tris: Array[Vector3i] = []
	for i: int in range(n_aneis - 1):
		var b0: int = i * n_rad
		var b1: int = (i + 1) * n_rad
		for j: int in range(n_rad):
			var jn: int = (j + 1) % n_rad
			var i00: int = b0 + j
			var i10: int = b0 + jn
			var i01: int = b1 + j
			var i11: int = b1 + jn
			var guia: Vector3 = (rads_v[i00] + rads_v[i10] + rads_v[i01] + rads_v[i11]).normalized()
			_add_tri_rocha(tris, verts, i00, i10, i11, guia)
			_add_tri_rocha(tris, verts, i00, i11, i01, guia)

	if fechar_ponta and idx_ponta >= 0:
		var b_ult: int = (n_aneis - 1) * n_rad
		var tang_f: Vector3 = tangs[n_aneis - 1]
		for j: int in range(n_rad):
			var jn: int = (j + 1) % n_rad
			var guia_p: Vector3 = (rads_v[b_ult + j] + rads_v[b_ult + jn] + tang_f).normalized()
			_add_tri_rocha(tris, verts, b_ult + j, b_ult + jn, idx_ponta, guia_p)

	# Normais lisas ponderadas pela area (sem facetas planas nem emenda longitudinal).
	var n_v: int = verts.size()
	var n_soma: Array[Vector3] = []
	n_soma.resize(n_v)
	for vi: int in range(n_v):
		n_soma[vi] = Vector3.ZERO
	for ti: int in range(tris.size()):
		var tri: Vector3i = tris[ti]
		var pa: Vector3 = verts[tri.x]
		var pb: Vector3 = verts[tri.y]
		var pc: Vector3 = verts[tri.z]
		var nf: Vector3 = (pc - pa).cross(pb - pa)
		n_soma[tri.x] += nf
		n_soma[tri.y] += nf
		n_soma[tri.z] += nf

	var idx_off: int = v.size()
	var rot_b: Basis = origem.basis
	for vi: int in range(n_v):
		var n_loc: Vector3 = n_soma[vi].normalized() if n_soma[vi].length_squared() > 1e-12 else rads_v[vi]
		var wp: Vector3 = origem * verts[vi]
		var nw: Vector3 = (rot_b * n_loc).normalized()

		var c_v: Color = cor_base.lerp(cor_topo, smoothstep(0.05, 0.90, ts_v[vi]))
		var s_val: float = sulcos_v[vi]
		var w_fenda: float = clampf(-s_val, 0.0, 1.0) * 0.42
		c_v = c_v.lerp(cor_fenda, w_fenda)
		var luz_sulco: float = lerpf(0.78, 1.07, smoothstep(-0.85, 0.85, s_val))
		var luz_no: float = lerpf(1.0, 0.64, nos_v[vi])
		var luz_sol: float = lerpf(0.80, 1.08, smoothstep(-0.45, 0.55, nw.y))
		var d_chao: float = wp.y - relevo_ilha(wp.x, wp.z)
		var ao_chao: float = lerpf(0.68, 1.0, smoothstep(-0.08, 0.55, d_chao))
		var mult: float = luz_sulco * luz_no * luz_sol * ao_chao
		c_v = Color(c_v.r * mult, c_v.g * mult, c_v.b * mult, alpha_lenho)

		if d_chao < 0.48:
			var w_m: float = (1.0 - smoothstep(-0.04, 0.48, d_chao)) * smoothstep(-0.12, 0.55, nw.y) * 0.34
			c_v = c_v.lerp(cor_musgo, w_m)
		c_v.a = alpha_lenho

		v.append(wp)
		ns.append(nw)
		col.append(c_v)
		bordas.append(Vector2.ZERO)

	for ti: int in range(tris.size()):
		var tri: Vector3i = tris[ti]
		ix.append(idx_off + tri.x)
		ix.append(idx_off + tri.y)
		ix.append(idx_off + tri.z)

func _arvore_seca(base: Vector3) -> void:
	# Preserva exatamente os 5 sorteios originais de rng.
	var comp_raizes := PackedFloat32Array()
	for i: int in range(5):
		comp_raizes.append(rng.randf_range(0.85, 1.35))

	local(base)
	var r_loc := RandomNumberGenerator.new()
	var semente: int = (int(round(base.x * 100.0)) * 73856093) ^ (int(round(base.y * 100.0)) * 19349663) ^ (int(round(base.z * 100.0)) * 83492791) ^ 918273645
	r_loc.seed = semente

	var cor_raiz: Color = Color("524b43").srgb_to_linear()
	var cor_tronco: Color = Color("7b7266").srgb_to_linear()
	var cor_sol: Color = Color("9c9385").srgb_to_linear()
	var cor_fenda: Color = Color("3e3832").srgb_to_linear()
	var cor_musgo: Color = Color("4f6033").srgb_to_linear()
	var angs_raiz := PackedFloat32Array()
	var vazio_f := PackedFloat32Array()

	# 1. Raizes curvas que saem dos contrafortes do tronco e mergulham na terra (sem furar a pedra vizinha).
	for i: int in range(5):
		var a: float = float(i) * TAU / 5.0 + 0.3
		angs_raiz.append(a)
		var d := Vector3(cos(a), 0.0, sin(a))
		var lat := Vector3(-d.z, 0.0, d.x)
		var comp: float = comp_raizes[i]
		var curva_lat: float = r_loc.randf_range(-0.15, 0.15)
		var y_meio_ref: float = relevo_ilha(base.x + d.x * 0.65, base.z + d.z * 0.65) - base.y
		var subida: bool = y_meio_ref > 0.06
		var comp_ef: float = minf(comp, 0.78) if subida else comp

		var ctrl_r := PackedVector3Array()
		var raios_r := PackedFloat32Array([0.145, 0.115, 0.080, 0.045, 0.016])
		var fracs: Array[float] = [0.12, 0.34, 0.64, 0.90, 1.06]
		var ly0: float = minf(0.12, y_meio_ref * 0.16 + 0.06) if subida else 0.40
		for k: int in range(5):
			var fk: float = fracs[k]
			var s_lat: float = sin(fk * PI) * curva_lat
			var lx: float = d.x * comp_ef * fk + lat.x * s_lat
			var lz: float = d.z * comp_ef * fk + lat.z * s_lat
			if k >= 1:
				var aj: Vector2 = _desviar_rocha_raiz(base.x + lx, base.z + lz)
				lx = aj.x - base.x
				lz = aj.y - base.z
			var y_solo: float = relevo_ilha(base.x + lx, base.z + lz) - base.y
			var ly: float = ly0
			if subida:
				if k == 1:
					ly = minf(ly0 - 0.08, y_solo - 0.12)
				elif k == 2:
					ly = y_solo - 0.24
				elif k == 3:
					ly = y_solo - 0.36
				elif k == 4:
					ly = y_solo - 0.48
			else:
				if k == 1:
					ly = maxf(y_solo + 0.10, 0.09)
				elif k == 2:
					ly = y_solo + 0.02
				elif k == 3:
					ly = y_solo - 0.12
				elif k == 4:
					ly = y_solo - 0.34
			ctrl_r.append(Vector3(lx, ly, lz))

		var am_r: Array = _amostrar_curva_lenho(ctrl_r, raios_r, 6)
		_emitir_tubo_lenho(am_r[0] as PackedVector3Array, am_r[1] as PackedFloat32Array, am_r[2] as PackedFloat32Array,
			6, 1.05, 4.0, 0.065, r_loc.randf() * TAU, vazio_f, [],
			cor_raiz, cor_tronco * 0.90, cor_fenda, cor_musgo, true, 0.020)

		# Sub-raiz apenas no lado em declive, entrando fundo no solo sem parecer garra no ar.
		if not subida and (i == 1 or i == 2):
			var p_div: Vector3 = ctrl_r[1].lerp(ctrl_r[2], 0.65)
			var s_dir: float = 1.0 if i == 1 else -1.0
			var d_sub: Vector3 = (d * 0.72 + lat * (0.68 * s_dir)).normalized()
			var p_s1 := Vector3(p_div.x + d_sub.x * 0.22, 0.0, p_div.z + d_sub.z * 0.22)
			var p_s2 := Vector3(p_div.x + d_sub.x * 0.44, 0.0, p_div.z + d_sub.z * 0.44)
			var aj1: Vector2 = _desviar_rocha_raiz(base.x + p_s1.x, base.z + p_s1.z)
			var aj2: Vector2 = _desviar_rocha_raiz(base.x + p_s2.x, base.z + p_s2.z)
			p_s1 = Vector3(aj1.x - base.x, relevo_ilha(aj1.x, aj1.y) - base.y - 0.03, aj1.y - base.z)
			p_s2 = Vector3(aj2.x - base.x, relevo_ilha(aj2.x, aj2.y) - base.y - 0.26, aj2.y - base.z)
			var ctrl_sr := PackedVector3Array([p_div, p_s1, p_s2])
			var raios_sr := PackedFloat32Array([0.056, 0.034, 0.012])
			var am_sr: Array = _amostrar_curva_lenho(ctrl_sr, raios_sr, 4)
			_emitir_tubo_lenho(am_sr[0] as PackedVector3Array, am_sr[1] as PackedFloat32Array, am_sr[2] as PackedFloat32Array,
				4, 0.7, 3.0, 0.04, r_loc.randf() * TAU, vazio_f, [],
				cor_raiz, cor_raiz, cor_fenda, cor_musgo, true, 0.010)

	# 2. Tronco principal redondo, curvo e torcido pelo vento (respeitando limite <= +8 cm).
	var t1 := Vector3(0.28, 1.15, 0.12)
	var t2 := Vector3(0.82, 2.35, 0.25)
	var t3 := Vector3(1.48, 3.25, 0.42)
	var t4 := Vector3(2.25, 3.72, 0.55)
	var ctrl_tronco := PackedVector3Array([
		Vector3(-0.04, -0.62, -0.02),
		Vector3(0.02, 0.16, 0.01),
		t1,
		t2,
		t3,
		t4,
		Vector3(2.64, 3.86, 0.64),
	])
	var raios_tronco := PackedFloat32Array([0.34, 0.312, 0.262, 0.204, 0.134, 0.052, 0.011])

	# Nos da casca e colares nas insercoes dos galhos + cicatrizes visiveis no tronco.
	var nos_tronco: Array = [
		[0.33, Vector3(0.82, 0.0, -0.57).normalized(), 0.065, 0.55, 0.024, 0.0],
		[0.50, Vector3(0.86, 0.0, 0.51).normalized(), 0.065, 0.55, 0.022, 0.0],
		[0.51, Vector3(-0.78, 0.0, -0.62).normalized(), 0.060, 0.52, 0.020, 0.0],
		[0.67, Vector3(0.86, 0.0, -0.51).normalized(), 0.055, 0.50, 0.018, 0.0],
		[0.24, Vector3(0.32, 0.0, 0.95).normalized(), 0.050, 0.44, 0.028, 0.90],
		[0.42, Vector3(-0.38, 0.0, 0.92).normalized(), 0.046, 0.42, 0.026, 0.92],
		[0.58, Vector3(0.25, 0.0, 0.97).normalized(), 0.042, 0.38, 0.022, 0.85],
	]
	var am_t: Array = _amostrar_curva_lenho(ctrl_tronco, raios_tronco, 12)
	_emitir_tubo_lenho(am_t[0] as PackedVector3Array, am_t[1] as PackedFloat32Array, am_t[2] as PackedFloat32Array,
		12, 2.55, 6.0, 0.092, 0.45, angs_raiz, nos_tronco,
		cor_raiz, cor_sol, cor_fenda, cor_musgo, true, 0.028)

	# 3. Galhos secos assimetricos varridos pelo vento, tortuosos e afinando ate a ponta.
	var galhos: Array = [
		[t1, t1 + Vector3(1.15, 0.85, -0.65), 0.128, 0.013, Vector3(0.10, 0.24, -0.08), Vector3(-0.06, -0.05, 0.08)],
		[t2, t2 + Vector3(1.55, 0.65, 0.72), 0.116, 0.012, Vector3(0.12, 0.24, 0.04), Vector3(0.05, -0.07, 0.09)],
		[t2, t2 + Vector3(-0.75, 0.92, -0.58), 0.108, 0.012, Vector3(-0.08, 0.22, -0.05), Vector3(0.08, 0.06, 0.06)],
		[t3, t3 + Vector3(1.25, 0.48, -0.62), 0.090, 0.011, Vector3(0.10, 0.18, -0.06), Vector3(-0.04, 0.07, 0.06)],
		[t3, t3 + Vector3(0.45, 0.95, 0.78), 0.084, 0.010, Vector3(0.07, 0.20, 0.04), Vector3(0.06, -0.04, -0.06)],
		[t4, t4 + Vector3(0.85, 0.18, 0.32), 0.050, 0.009, Vector3(0.08, 0.10, 0.04), Vector3(0.04, -0.04, -0.03)],
	]
	var vento_dir := Vector3(0.86, 0.28, 0.42).normalized()

	for gi: int in range(galhos.size()):
		var g: Array = galhos[gi]
		var a_g: Vector3 = g[0] as Vector3
		var b_g: Vector3 = g[1] as Vector3
		var r_ini: float = float(g[2])
		var r_fim: float = float(g[3])
		var arco_g: Vector3 = g[4] as Vector3
		var dobra_g: Vector3 = g[5] as Vector3
		var dir_g: Vector3 = (b_g - a_g).normalized()

		# Recua a base para dentro do tronco com dobra organica de madeira seca e ponta varrida pelo vento.
		var p_in: Vector3 = a_g - dir_g * (r_ini * 0.85)
		var p_m1: Vector3 = a_g.lerp(b_g, 0.28) + arco_g * 0.55 - dobra_g * 0.55
		var p_m2: Vector3 = a_g.lerp(b_g, 0.62) + arco_g * 0.82 + dobra_g * 0.75
		var p_m3: Vector3 = a_g.lerp(b_g, 0.86) + arco_g * 0.42 + vento_dir * 0.10
		var p_tip: Vector3 = b_g + vento_dir * 0.16 + Vector3(0.0, 0.03, 0.0)
		var ctrl_g := PackedVector3Array([p_in, p_m1, p_m2, p_m3, p_tip])
		var raios_g := PackedFloat32Array([r_ini * 1.06, r_ini * 0.78, r_ini * 0.50, r_ini * 0.24, r_fim])
		var am_g: Array = _amostrar_curva_lenho(ctrl_g, raios_g, 7)
		var pts_g: PackedVector3Array = am_g[0] as PackedVector3Array
		var rs_g: PackedFloat32Array = am_g[1] as PackedFloat32Array
		var t_alt_g: float = clampf((a_g.y - 0.5) / 3.2, 0.15, 0.85)
		var cor_g_base: Color = cor_raiz.lerp(cor_tronco, 0.45 + 0.45 * t_alt_g)
		_emitir_tubo_lenho(pts_g, rs_g, am_g[2] as PackedFloat32Array,
			6, 1.65, 5.0, 0.072, r_loc.randf() * TAU, vazio_f, [],
			cor_g_base, cor_sol, cor_fenda, cor_musgo, true, 0.016)

		# Dois sub-galhos bifurcados por galho principal, afinando ate pontas delicadas.
		var n_sub: int = 2 if gi < 5 else 1
		for si: int in range(n_sub):
			var idx_s: int = 2 if si == 0 else 5
			var o_s: Vector3 = pts_g[idx_s]
			var r_s0: float = rs_g[idx_s] * 0.76
			var sinal: float = 1.0 if (gi + si) % 2 == 0 else -1.0
			var lat_g: Vector3 = dir_g.cross(Y)
			if lat_g.length_squared() < 1e-4:
				lat_g = Z
			else:
				lat_g = lat_g.normalized()
			var dir_sub: Vector3 = (dir_g * 0.55 + vento_dir * 0.46 + lat_g * (0.44 * sinal) + Y * r_loc.randf_range(0.22, 0.46)).normalized()
			var comp_s: float = r_loc.randf_range(0.52, 0.84) * (0.85 if si == 1 else 1.0)
			var s_m: Vector3 = o_s + dir_sub * (comp_s * 0.50) + Vector3(0.05, 0.10, -0.04 * sinal)
			var s_f: Vector3 = o_s + dir_sub * comp_s + vento_dir * 0.13
			var ctrl_s := PackedVector3Array([o_s - dir_sub * (r_s0 * 0.5), s_m, s_f])
			var raios_s := PackedFloat32Array([r_s0, r_s0 * 0.48, 0.008])
			var am_s: Array = _amostrar_curva_lenho(ctrl_s, raios_s, 5)
			var pts_s: PackedVector3Array = am_s[0] as PackedVector3Array
			var rs_s: PackedFloat32Array = am_s[1] as PackedFloat32Array
			_emitir_tubo_lenho(pts_s, rs_s, am_s[2] as PackedFloat32Array,
				5, 1.1, 4.0, 0.052, r_loc.randf() * TAU, vazio_f, [],
				cor_tronco, cor_sol * 1.02, cor_fenda, cor_musgo, true, 0.009)

			# Raminho fino na ponta do sub-galho.
			var o_tw: Vector3 = pts_s[3]
			var dir_tw: Vector3 = (dir_sub * 0.48 + vento_dir * 0.65 - lat_g * (0.34 * sinal) + Y * r_loc.randf_range(0.10, 0.34)).normalized()
			var comp_tw: float = r_loc.randf_range(0.24, 0.40)
			var tw_m: Vector3 = o_tw + dir_tw * (comp_tw * 0.52) + Y * 0.04
			var tw_f: Vector3 = o_tw + dir_tw * comp_tw + vento_dir * 0.06
			var ctrl_tw := PackedVector3Array([o_tw, tw_m, tw_f])
			var raios_tw := PackedFloat32Array([rs_s[3] * 0.70, rs_s[3] * 0.36, 0.005])
			var am_tw: Array = _amostrar_curva_lenho(ctrl_tw, raios_tw, 3)
			_emitir_tubo_lenho(am_tw[0] as PackedVector3Array, am_tw[1] as PackedFloat32Array, am_tw[2] as PackedFloat32Array,
				4, 0.6, 3.0, 0.035, r_loc.randf() * TAU, vazio_f, [],
				cor_sol * 0.94, cor_sol * 1.04, cor_fenda, cor_musgo, true, 0.005)

	camada = -1
	volta()

static func _estrutura_arbusto(base: Vector3) -> Dictionary:
	# Esqueleto deterministico compartilhado entre o lenho (_tronco_arbusto) e a copa (_construir_folhagem).
	var r_arb := RandomNumberGenerator.new()
	var semente: int = (int(round(base.x * 100.0)) * 73856093) ^ (int(round(base.y * 100.0)) * 19349663) ^ (int(round(base.z * 100.0)) * 83492791) ^ 42197351
	r_arb.seed = semente

	var giro_b: float = r_arb.randf_range(-0.14, 0.14)
	var ang_v: float = atan2(0.39, 0.92) + giro_b
	var vento_h := Vector3(cos(ang_v), 0.0, sin(ang_v))
	var lat_v := Vector3(-vento_h.z, 0.0, vento_h.x)

	# 1. Tronco base curto e enraizado com curva organica saindo vertical da terra antes de vergar.
	var p_b0: Vector3 = -vento_h * 0.05 - Y * 0.34
	var p_b1: Vector3 = vento_h * 0.01 + Y * 0.02
	var p_b2: Vector3 = vento_h * 0.14 + Y * 0.24 + lat_v * r_arb.randf_range(-0.04, 0.04)
	var p_b3: Vector3 = vento_h * 0.36 + Y * 0.44 + lat_v * r_arb.randf_range(-0.04, 0.04)
	var ctrl_tr := PackedVector3Array([p_b0, p_b1, p_b2, p_b3])
	var raios_tr := PackedFloat32Array([0.092, 0.078, 0.064, 0.042])
	var am_tr: Array = _amostrar_curva_lenho(ctrl_tr, raios_tr, 4)
	var pts_tr: PackedVector3Array = am_tr[0] as PackedVector3Array

	# 2. Tres contrafortes curtos entrando rente ao colo da base (sem pontas soltas sobre a relva).
	var raizes: Array = []
	var angs_r: Array[float] = [-2.55, 0.55, 2.25]
	for ri: int in range(3):
		var ar: float = ang_v + angs_r[ri] + r_arb.randf_range(-0.20, 0.20)
		var dr := Vector3(cos(ar), 0.0, sin(ar))
		var comp_r: float = r_arb.randf_range(0.17, 0.23)
		var rp0: Vector3 = p_b1 + dr * 0.03 + Y * 0.04
		var rp1_xz := Vector3(dr.x * comp_r * 0.52, 0.0, dr.z * comp_r * 0.52)
		var rp2_xz := Vector3(dr.x * comp_r, 0.0, dr.z * comp_r)
		var ys1: float = relevo_ilha(base.x + rp1_xz.x, base.z + rp1_xz.z) - base.y
		var ys2: float = relevo_ilha(base.x + rp2_xz.x, base.z + rp2_xz.z) - base.y
		var rp1 := Vector3(rp1_xz.x, minf(0.01, ys1 - 0.01), rp1_xz.z)
		var rp2 := Vector3(rp2_xz.x, ys2 - 0.18, rp2_xz.z)
		raizes.append(_amostrar_curva_lenho(PackedVector3Array([rp0, rp1, rp2]), PackedFloat32Array([0.040, 0.024, 0.008]), 3))

	# 3. Quatro ramos principais com abertura natural em leque e arco vergado pelo vento.
	# [idx_origem_tronco, alcance_vento, desvio_lateral, alt_fim, raio_ini, arco_y]
	var specs_p: Array = [
		[2, 1.06, 0.46, 0.58, 0.044, 0.14],
		[2, 1.02, -0.46, 0.66, 0.043, 0.18],
		[3, 1.46, 0.14, 1.04, 0.048, 0.28],
		[4, 1.24, -0.24, 0.94, 0.042, 0.24],
	]
	var primarios: Array = []
	var secundarios: Array = []
	var nos_folha: Array = []
	var soma_copa := Vector3.ZERO

	for pi: int in range(specs_p.size()):
		var sp: Array = specs_p[pi]
		var o_p: Vector3 = pts_tr[int(sp[0])]
		var alc: float = float(sp[1]) * r_arb.randf_range(0.93, 1.07)
		var des_l: float = float(sp[2]) + r_arb.randf_range(-0.08, 0.08)
		var alt_f: float = float(sp[3]) + r_arb.randf_range(-0.06, 0.08)
		var r0: float = float(sp[4])
		var arco_y: float = float(sp[5])

		var p_fim: Vector3 = vento_h * alc + lat_v * des_l + Y * alt_f
		var p_m1: Vector3 = o_p.lerp(p_fim, 0.32) + Y * arco_y + lat_v * (des_l * 0.28)
		var p_m2: Vector3 = o_p.lerp(p_fim, 0.68) + Y * (arco_y * 0.82) - lat_v * (des_l * 0.06)

		# Garante altura minima sobre o terreno em encostas.
		for p_chk_idx: int in range(3):
			var pc: Vector3 = p_m1 if p_chk_idx == 0 else (p_m2 if p_chk_idx == 1 else p_fim)
			var y_min_s: float = relevo_ilha(base.x + pc.x, base.z + pc.z) - base.y + 0.20
			if pc.y < y_min_s:
				pc.y = y_min_s
			if p_chk_idx == 0:
				p_m1 = pc
			elif p_chk_idx == 1:
				p_m2 = pc
			else:
				p_fim = pc

		var dir_p0: Vector3 = (p_m1 - o_p).normalized()
		var ctrl_p := PackedVector3Array([o_p - dir_p0 * 0.05, p_m1, p_m2, p_fim])
		var raios_p := PackedFloat32Array([r0, r0 * 0.72, r0 * 0.44, 0.010])
		var am_p: Array = _amostrar_curva_lenho(ctrl_p, raios_p, 5)
		var pts_p: PackedVector3Array = am_p[0] as PackedVector3Array
		var rs_p: PackedFloat32Array = am_p[1] as PackedFloat32Array
		primarios.append(am_p)

		# Nos de folhagem desde a porcao media ate a ponta de cada ramo principal.
		var idxs_nf: Array[int] = [2, 3, 4, 5]
		for ni: int in idxs_nf:
			var np_loc: Vector3 = pts_p[ni]
			var d_np: Vector3 = (pts_p[mini(ni + 1, 5)] - pts_p[maxi(ni - 1, 0)]).normalized()
			nos_folha.append([base + np_loc, d_np, rs_p[ni], float(ni) / 5.0, 0])
			soma_copa += base + np_loc

		# 2 a 3 raminhos secundarios bifurcados de cada ramo principal (10 ao todo).
		var n_sec: int = 3 if pi >= 2 else 2
		for si: int in range(n_sec):
			var idx_o: int = 2 if si == 0 else (3 if si == 1 else 4)
			var o_s: Vector3 = pts_p[idx_o]
			var tang_p: Vector3 = (pts_p[mini(idx_o + 1, 5)] - pts_p[maxi(idx_o - 1, 0)]).normalized()
			var lado_s: float = 1.0 if (pi + si) % 2 == 0 else -1.0
			var elev_s: float = r_arb.randf_range(0.22, 0.56) if si != 0 else r_arb.randf_range(0.08, 0.36)
			var dir_s: Vector3 = (tang_p * 0.45 + vento_h * 0.52 + lat_v * (0.52 * lado_s) + Y * elev_s).normalized()
			var comp_s: float = r_arb.randf_range(0.28, 0.48) * (0.85 if si == 2 else 1.0)
			var s_m: Vector3 = o_s + dir_s * (comp_s * 0.52) + Y * 0.06
			var s_f: Vector3 = o_s + dir_s * comp_s + vento_h * 0.07
			var y_min_f: float = relevo_ilha(base.x + s_f.x, base.z + s_f.z) - base.y + 0.22
			if s_f.y < y_min_f:
				s_f.y = y_min_f
				s_m.y = maxf(s_m.y, (o_s.y + s_f.y) * 0.5 + 0.04)
			var rs0: float = rs_p[idx_o] * 0.70
			var ctrl_s := PackedVector3Array([o_s - dir_s * 0.025, s_m, s_f])
			var raios_s := PackedFloat32Array([rs0, rs0 * 0.50, 0.006])
			var am_s: Array = _amostrar_curva_lenho(ctrl_s, raios_s, 3)
			var pts_s: PackedVector3Array = am_s[0] as PackedVector3Array
			var rs_s: PackedFloat32Array = am_s[1] as PackedFloat32Array
			secundarios.append(am_s)

			# Nos de folhagem presos ao raminho secundario.
			var idxs_s: PackedInt32Array = PackedInt32Array([2, 3]) if si == 0 else PackedInt32Array([1, 2, 3])
			for ki: int in idxs_s:
				var sp_loc: Vector3 = pts_s[ki]
				var d_sp: Vector3 = (pts_s[mini(ki + 1, 3)] - pts_s[maxi(ki - 1, 0)]).normalized()
				nos_folha.append([base + sp_loc, d_sp, rs_s[ki], 0.45 + 0.55 * (float(ki) / 3.0), 1])
				soma_copa += base + sp_loc

	var centro_copa: Vector3 = soma_copa / float(maxi(1, nos_folha.size()))
	return {
		"tronco": am_tr,
		"raizes": raizes,
		"primarios": primarios,
		"secundarios": secundarios,
		"nos_folha": nos_folha,
		"centro_copa": centro_copa,
		"vento_h": vento_h,
	}

func _tronco_arbusto(base: Vector3) -> void:
	# Preserva exatamente os 8 sorteios originais de rng por arbusto.
	for _i: int in range(4):
		var _a_orig: float = rng.randf_range(-0.2, 0.2)
		var _y_orig: float = rng.randf_range(-0.1, 0.18)

	local(base)
	var est: Dictionary = _estrutura_arbusto(base)
	var r_loc := RandomNumberGenerator.new()
	var semente: int = (int(round(base.x * 100.0)) * 19349663) ^ (int(round(base.z * 100.0)) * 83492791) ^ 7139241
	r_loc.seed = semente

	var cor_raiz: Color = Color("4b3526").srgb_to_linear()
	var cor_ramo: Color = Color("6b4d37").srgb_to_linear()
	var cor_ponta: Color = Color("7b5e46").srgb_to_linear()
	var cor_fenda: Color = Color("36241a").srgb_to_linear()
	var cor_musgo: Color = Color("455c2b").srgb_to_linear()
	var vazio_f := PackedFloat32Array()

	# Tronco base enraizado.
	var am_tr: Array = est["tronco"] as Array
	_emitir_tubo_lenho(am_tr[0] as PackedVector3Array, am_tr[1] as PackedFloat32Array, am_tr[2] as PackedFloat32Array,
		6, 1.3, 5.0, 0.075, r_loc.randf() * TAU, vazio_f, [],
		cor_raiz, cor_ramo, cor_fenda, cor_musgo, true, 0.012)

	# Raizes curtas agarradas ao chao.
	var raizes: Array = est["raizes"] as Array
	for am_r: Array in raizes:
		_emitir_tubo_lenho(am_r[0] as PackedVector3Array, am_r[1] as PackedFloat32Array, am_r[2] as PackedFloat32Array,
			4, 0.6, 3.0, 0.05, r_loc.randf() * TAU, vazio_f, [],
			cor_raiz, cor_raiz * 1.05, cor_fenda, cor_musgo, true, 0.008)

	# Ramos principais vergados pelo vento.
	var primarios: Array = est["primarios"] as Array
	for am_p: Array in primarios:
		_emitir_tubo_lenho(am_p[0] as PackedVector3Array, am_p[1] as PackedFloat32Array, am_p[2] as PackedFloat32Array,
			5, 1.1, 4.0, 0.058, r_loc.randf() * TAU, vazio_f, [],
			cor_ramo * 0.92, cor_ponta, cor_fenda, cor_musgo, true, 0.008)

	# Raminhos secundarios bifurcados onde nascem os cachos de folhas.
	var secundarios: Array = est["secundarios"] as Array
	for am_s: Array in secundarios:
		_emitir_tubo_lenho(am_s[0] as PackedVector3Array, am_s[1] as PackedFloat32Array, am_s[2] as PackedFloat32Array,
			4, 0.8, 3.0, 0.04, r_loc.randf() * TAU, vazio_f, [],
			cor_ramo, cor_ponta * 1.06, cor_fenda, cor_musgo, true, 0.005)

	camada = -1
	volta()

func _construir_caminho_e_porto(pai: Node3D, longe: bool) -> void:
	var pier := _construir_atracadouro(longe)
	_construir_caminho_pedra(longe)
	if not longe:
		_construir_barco_virado(Vector3(-6.6, relevo_ilha(-6.6, 8.8), 8.8))
		_construir_caixotes()
	var porto := juntar(pai, "CaminhoEPorto", 0, not longe)
	if pier:
		var lote := porto.mesh as ArrayMesh
		lote.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,pier.surface_get_arrays(0))
		lote.surface_set_material(1,pier.surface_get_material(0))

func _construir_atracadouro(longe: bool) -> ArrayMesh:
	# Cabeceira de pedra onde o atracadouro encontra a rocha (z = 8,2 .. 9,4).
	camada = 1
	caixa(Vector3(ATRACADOURO_X, ATRACADOURO_Y - 1.25, 8.65), Vector3(2.9, 2.5, 1.5), "8a7c6b", 0.0 if longe else 0.04)
	if not longe:
		for k: int in range(5):
			caixa(Vector3(ATRACADOURO_X - 1.1 + float(k) * 0.55, ATRACADOURO_Y - 0.04, 8.85), Vector3(0.52, 0.16, 0.62), sorte(ROCHA_CLARA), 0.02)
	camada = -1

	if longe:
		caixa(Vector3(ATRACADOURO_X, ATRACADOURO_Y - 0.05, 12.0), Vector3(ATRACADOURO_LARG, 0.14, 6.0), MADEIRA_VELHA[0])
		for zp_l: float in [10.0, 14.5]:
			for lado_l: int in [-1, 1]:
				tubo(Vector3(ATRACADOURO_X + float(lado_l) * 1.04, -3.0, zp_l), Vector3(ATRACADOURO_X + float(lado_l) * 1.04, ATRACADOURO_Y + 0.08, zp_l), 0.13, P, 5)
		tubo(Vector3(ATRACADOURO_X - 1.16, -3.0, 14.75), Vector3(ATRACADOURO_X - 1.48, ATRACADOURO_Y + 1.38, 15.05), 0.16, P, 5)
		tubo(Vector3(ATRACADOURO_X + 1.18, -3.0, 11.45), Vector3(ATRACADOURO_X + 1.46, ATRACADOURO_Y + 1.18, 11.22), 0.15, ESC, 5)
		return null

	# Longarinas sob o deque (comprimento 6,0 m: z = 9,0 ate 15,0).
	for lado: int in [-1, 1]:
		caixa(Vector3(ATRACADOURO_X + float(lado) * 0.88, ATRACADOURO_Y - 0.19, 12.0), Vector3(0.18, 0.22, 6.2), ESC, 0.015)
	var pier := preload("build_pier.gd").new()
	# Estacas na agua.
	for j: int in range(4):
		var zp: float = 9.3 + float(j) * 1.85
		for lado: int in [-1, 1]:
			var xp: float = ATRACADOURO_X + float(lado) * 1.04
			var topo_y: float = ATRACADOURO_Y + (0.14 if j < 3 else 0.06)
			pier.poste(Vector3(xp, -3.2, zp), Vector3(xp, topo_y, zp), 0.13, 0.115, P)

	# Tabuas do atracadouro com 2 falhas (tabuas em falta / quebradas).
	var num_tabuas: int = 20
	var passo_z: float = 6.0 / float(num_tabuas)
	for i: int in range(num_tabuas):
		var zt: float = ATRACADOURO_Z0 + (float(i) + 0.5) * passo_z
		var centro := ATRACADOURO_X
		var comprimento := ATRACADOURO_LARG
		if i == 7 or i == 14:
			centro += -.78 if i == 7 else .82
			comprimento = .76 if i == 7 else .68
		else:
			comprimento += rng.randf_range(-.08,.08)
			# Mesmo consumo de sorteios da ilha. Altura de apoio fixa.
			rng.randf_range(-.012,.012)
			rng.randf_range(-.025,.025)
			centro += rng.randf_range(-.04,.04)
		pier.prancha(Vector3(centro,ATRACADOURO_Y,zt), comprimento, i, sorte(MADEIRA_VELHA))

	# Dois postes tortos de amarracao (um no fim a oeste, outro no meio a leste).
	var p1_base := Vector3(ATRACADOURO_X - 1.16, -3.2, 14.75)
	var p1_topo := Vector3(ATRACADOURO_X - 1.48, ATRACADOURO_Y + 1.38, 15.05)
	pier.poste(p1_base, p1_topo, 0.16, 0.13, P)
	var p2_base := Vector3(ATRACADOURO_X + 1.18, -3.2, 11.45)
	var p2_topo := Vector3(ATRACADOURO_X + 1.46, ATRACADOURO_Y + 1.18, 11.22)
	pier.poste(p2_base, p2_topo, 0.15, 0.12, ESC)
	# Cordas enroladas nos postes tortos e rede pendurada.
	pier.amarra(p1_base, p1_topo, .13, .34)
	pier.amarra(p2_base, p2_topo, .12, .28)
	pier.rolo(Vector3(4.85, 1.175, 13.85))
	pier.arrasto()
	return pier.malha()

func _construir_caminho_pedra(longe: bool) -> void:
	# Degraus de pedra ao longo dos segmentos P0..P6 (sempre >= 1,8 m de largura util).
	camada = 1
	var largura_degrau: float = 1.95
	for seg: int in range(6):
		var a: Vector3 = CAMINHO_PONTOS[seg]
		var b: Vector3 = CAMINHO_PONTOS[seg + 1]
		var dir_h := Vector3(b.x - a.x, 0.0, b.z - a.z)
		var comp: float = dir_h.length()
		if comp < 0.05:
			continue
		var frente := dir_h / comp
		var ang_y: float = atan2(frente.x, frente.z)
		var passos: int = 1 if longe else maxi(2, int(round(comp / 0.56)))
		var prof: float = maxf(0.18, comp / float(passos) - 0.016)
		for k: int in range(passos):
			var t: float = (float(k) + 0.5) / float(passos)
			var pos: Vector3 = a.lerp(b, t)
			local(pos, ang_y)
			if longe:
				caixa(Vector3(0.0, -0.10, 0.0), Vector3(largura_degrau, 0.20, prof), sorte(ROCHA_CLARA))
			else:
				# Tres lajes irregulares por degrau + mureta lateral baixa nas curvas.
				var pedras_larg: Array[float] = [0.64, 0.68, 0.64]
				var cur_x: float = -largura_degrau * 0.5
				for m_idx: int in range(3):
					var l_p: float = pedras_larg[m_idx] + rng.randf_range(-0.04, 0.04)
					var cx: float = cur_x + l_p * 0.5
					var esp_y: float = 0.26
					caixa(Vector3(cx, -esp_y * 0.5 + rng.randf_range(-0.012, 0.012), rng.randf_range(-0.02, 0.02)),
						Vector3(l_p - 0.025, esp_y, prof + rng.randf_range(-0.03, 0.04)),
						sorte(ROCHA_CLARA), 0.024)
					cur_x += l_p
				# Pedras de contencao nas bordas, fora da faixa livre de 1,4 m (em +/- 1,10 m).
				if k % 2 == 0:
					for lado: int in [-1, 1]:
						caixa(Vector3(float(lado) * 1.12, -0.14, 0.0),
							Vector3(0.28, 0.34, prof * 0.9),
							variar(sorte(ROCHA_CLARA), 0.86), 0.028)
			volta()
	camada = -1

func _casco_barco(t: float, k: float) -> Vector3:
	var u: float = t * 2.0 - 1.0
	var x: float = u * (1.28 + 0.52 * k) + 0.08 * k * k
	var z: float = (0.30 + 0.42 * sin(k * 1.50)) * (0.05 + 0.95 * pow(maxf(0.0, 1.0 - u * u), 0.68))
	var y: float = -0.30 + k * 0.86 + u * u * (0.24 + (0.10 if u > 0.0 else 0.0))
	return Vector3(x, y, z)

func _construir_barco_virado(pos: Vector3) -> void:
	# Barco pequeno virado sobre a areia alta, apoiado em dormentes de madeira.
	local(pos + Vector3(0.0, 0.52, 0.0), Basis(Y, 0.48) * Basis(Z, PI + 0.14) * Basis(X, 0.08))
	# Dois calcos sob as bordas do casco para apoiar firme na areia.
	caixa(Vector3(-0.75, 0.62, 0.0), Vector3(0.22, 0.22, 1.45), ESC, 0.02)
	caixa(Vector3(0.75, 0.62, 0.0), Vector3(0.22, 0.22, 1.45), ESC, 0.02)
	var n: int = 12
	fibra = 13
	var faixas_cor: Array[String] = ["4c3b36", "5f483b", "765944", "86674c", "5d7470", "6c5342"]
	for lado: int in [-1, 1]:
		local(O, Basis.from_scale(Vector3(1.0, 1.0, float(lado))))
		for i: int in range(n):
			var u: float = float(i) / float(n)
			var w: float = float(i + 1) / float(n)
			for j: int in range(6):
				var k0: float = float(j) / 6.0
				var k1: float = float(j + 1) / 6.0
				var a := _casco_barco(u, k0)
				var b := _casco_barco(w, k0)
				var c := _casco_barco(w, k1)
				var d := _casco_barco(u, k1)
				face([a, b, c, d], faixas_cor[j], Z)
				var e := -Z * 0.032
				face([a + e, b + e, c + e, d + e], P, -Z)
			tubo(_casco_barco(u, 1.0), _casco_barco(w, 1.0), 0.048, MEL, 5)
		volta()
	fibra = 2
	# Quilha proeminente voltada para cima.
	viga(_casco_barco(0.0, 0.0), _casco_barco(1.0, 0.0), 0.11, ESC, 0.14, 0.015)
	volta()
	# Dois remos apoiados junto ao barco virado.
	var r_y: float = relevo_ilha(pos.x + 1.1, pos.z + 0.9)
	remo(Vector3(pos.x + 0.4, pos.y + 0.18, pos.z + 0.9), Vector3(pos.x + 1.9, r_y + 0.12, pos.z + 1.5))
	remo(Vector3(pos.x + 0.2, pos.y + 0.16, pos.z + 1.15), Vector3(pos.x + 1.7, r_y + 0.10, pos.z + 1.75))

func _caixote(p: Vector3, tam: Vector3, ang: float) -> void:
	local(p + Y * (tam.y * 0.5), ang)
	caixa(O, tam, sorte(MADEIRA_VELHA), 0.016)
	var mx: float = tam.x * 0.5 + 0.018
	var my: float = tam.y * 0.5 - 0.04
	var mz: float = tam.z * 0.5 + 0.018
	for s: int in [-1, 1]:
		caixa(Vector3(0.0, float(s) * my, mz), Vector3(tam.x + 0.04, 0.07, 0.03), P, 0.008)
		caixa(Vector3(0.0, float(s) * my, -mz), Vector3(tam.x + 0.04, 0.07, 0.03), P, 0.008)
		caixa(Vector3(mx, float(s) * my, 0.0), Vector3(0.03, 0.07, tam.z + 0.04), P, 0.008)
		caixa(Vector3(-mx, float(s) * my, 0.0), Vector3(0.03, 0.07, tam.z + 0.04), P, 0.008)
	viga(Vector3(-tam.x * 0.44, -tam.y * 0.42, mz), Vector3(tam.x * 0.44, tam.y * 0.42, mz), 0.055, MEL, 0.03)
	volta()

func _construir_caixotes() -> void:
	# Grupo junto a casinha do faroleiro.
	var p2 := Vector3(3.2, relevo_ilha(3.2, -5.0) - 0.05, -5.0)
	_caixote(p2, Vector3(0.72, 0.62, 0.68), -0.18)
	_caixote(p2 + Vector3(0.78, -0.04, -0.22), Vector3(0.62, 0.54, 0.60), 0.42)

func _anel_torre(y_loc: float, r: float, segs: int) -> Array[Vector3]:
	var pts: Array[Vector3] = []
	for i: int in range(segs):
		# Angulo com face centrada em +Z (sin=0, cos=1 no indice 0/meio).
		var a: float = TAU * (float(i) + 0.5) / float(segs)
		pts.append(Vector3(sin(a) * r, y_loc, cos(a) * r))
	return pts

func _construir_farol(pai: Node3D, porta_no: Node3D, longe: bool) -> void:
	local(TORRE_POS)
	var segs: int = 10 if longe else 16

	# 1. Fundacao de pedra embutida na rocha (h = -2,2 ate 1,0).
	camada = 1
	torno(O, [-2.2, 3.68, 0.0, 3.58, 0.92, 3.45, 1.00, 3.36], PEDRA_TORRE[1], segs)
	camada = -1

	# 2. Corpo conico principal com faixa ocre desbotada (h = 1,0 ate 12,6).
	# Em versao completa, abre vao real da porta no lado +Z entre h = 1,0 e h = 3,05.
	var faixas_torre: Array = [
		[1.0, 3.05, 3.36, 3.12, CAL_FAROL, true],
		[3.05, 6.2, 3.12, 2.75, CAL_FAROL, false],
		[6.2, 8.8, 2.75, 2.48, OCRE_FAROL, false],
		[8.8, 12.6, 2.48, 2.15, CAL_FAROL, false],
	]
	camada = 0
	for fx: Array in faixas_torre:
		var y0: float = float(fx[0])
		var y1: float = float(fx[1])
		var r0: float = float(fx[2])
		var r1: float = float(fx[3])
		var c_fx: String = str(fx[4])
		var abre_porta: bool = bool(fx[5]) and not longe
		var a0 := _anel_torre(y0, r0, segs)
		var a1 := _anel_torre(y1, r1, segs)
		for i: int in range(segs):
			var j: int = (i + 1) % segs
			# Face i = segs - 1 cruza diretamente o eixo +Z (porta!).
			if abre_porta and i == segs - 1:
				continue
			var ang_m: float = TAU * (float(i) + 1.0) / float(segs)
			var guia := Vector3(sin(ang_m), 0.05, cos(ang_m)).normalized()
			var tom := variar(c_fx, 0.97 + 0.05 * sin(float(i) * 1.7 + y0))
			face([a0[i], a0[j], a1[j], a1[i]], tom, guia)
	camada = -1

	# Interior oco da torre na base (visivel se a porta abrir).
	if not longe:
		var r_in: float = 2.45
		var in0 := _anel_torre(0.0, r_in, segs)
		var in1 := _anel_torre(4.8, r_in, segs)
		camada = 1
		for i: int in range(segs):
			var j: int = (i + 1) % segs
			var ang_m: float = TAU * (float(i) + 1.0) / float(segs)
			var guia_in := Vector3(-sin(ang_m), 0.0, -cos(ang_m)).normalized()
			face([in0[j], in0[i], in1[i], in1[j]], "5c554c", guia_in)
		face(in0, "655c50", Y)
		face(in1, "423c36", -Y)
		camada = -1

		# Aneis sutis de reboco delimitando a faixa ocre.
		camada = 1
		tubo(Y * 6.16, Y * 6.26, 2.77, CAL_SOMBRA, segs, 2.76)
		tubo(Y * 8.76, Y * 8.86, 2.50, OCRE_DESBOTADO, segs, 2.49)
		camada = -1

		# 3. Reboco caido a mostrar pedra (manchas 3D com blocos salientes, sem z-fighting).
		var manchas: Array = [
			[0.35, 2.2, 4, 3],
			[-0.55, 4.3, 5, 3],
			[1.85, 5.4, 4, 3],
			[-1.75, 7.3, 5, 4],
			[0.95, 9.8, 4, 3],
			[2.85, 3.2, 5, 3],
		]
		camada = 1
		for m_info: Array in manchas:
			var ang_c: float = float(m_info[0])
			var y_c: float = float(m_info[1])
			var cols_p: int = int(m_info[2])
			var rows_p: int = int(m_info[3])
			for ry: int in range(rows_p):
				var py: float = y_c + (float(ry) - float(rows_p) * 0.5) * 0.29
				var r_torre: float = lerpf(3.36, 2.15, clampf((py - 1.0) / 11.6, 0.0, 1.0))
				for rx_i: int in range(cols_p):
					if (rx_i == 0 or rx_i == cols_p - 1) and (ry == 0 or ry == rows_p - 1) and (rx_i + ry) % 2 == 0:
						continue
					var da: float = (float(rx_i) - float(cols_p - 1) * 0.5 + (0.28 if ry % 2 == 1 else 0.0)) * 0.145
					var a_b: float = ang_c + da
					var pos_b := Vector3(sin(a_b) * (r_torre + 0.03), py, cos(a_b) * (r_torre + 0.03))
					local(pos_b, a_b)
					caixa(O, Vector3(rng.randf_range(0.32, 0.44), rng.randf_range(0.22, 0.27), 0.09), sorte(PEDRA_TORRE), 0.018)
					volta()
		camada = -1

		# 4. Tres janelinhas em espiral ao longo da torre.
		var janelas: Array = [
			[0.92, 4.1],
			[-0.82, 7.45],
			[0.34, 10.65],
		]
		for jn: Array in janelas:
			var ang_j: float = float(jn[0])
			var y_j: float = float(jn[1])
			var r_j: float = lerpf(3.36, 2.15, clampf((y_j - 1.0) / 11.6, 0.0, 1.0))
			local(Vector3(sin(ang_j) * r_j, y_j, cos(ang_j) * r_j), ang_j)
			camada = 1
			caixa(Vector3(0.0, -0.46, 0.08), Vector3(0.84, 0.14, 0.30), PEDRA_TORRE[0], 0.02)
			caixa(Vector3(0.0, 0.48, 0.06), Vector3(0.82, 0.15, 0.26), PEDRA_TORRE[2], 0.02)
			for lado: int in [-1, 1]:
				caixa(Vector3(float(lado) * 0.36, 0.0, 0.05), Vector3(0.14, 0.86, 0.22), PEDRA_TORRE[1], 0.015)
			camada = -1
			caixa(Vector3(0.0, 0.0, 0.055), Vector3(0.56, 0.78, 0.06), "242a34")
			caixa(Vector3(0.0, 0.0, 0.095), Vector3(0.56, 0.055, 0.045), FERRO, 0.008)
			caixa(Vector3(0.0, 0.0, 0.095), Vector3(0.055, 0.78, 0.045), FERRO, 0.008)
			volta()

	# 5. Degraus externos (1,0 m de altura) e portal arqueado da porta no lado +Z.
	_construir_entrada_torre(longe)

	# 6. Cornija em balanco e varanda (h = 12,6 .. 13,44).
	camada = 1
	torno(O, [12.60, 2.15, 12.88, 2.48, 13.18, 2.86, 13.40, 2.90, 13.44, 2.82], PEDRA_TORRE[0], segs)
	# Piso da varanda 1 cm acima da borda do torno para evitar z-fighting caso torno tampe o topo.
	var deck_ring := _anel_torre(13.45, 2.78, segs)
	face(deck_ring, PEDRA_TORRE[1], Y)
	if not longe:
		# 16 misulas de pedra sob a varanda.
		for i: int in range(16):
			var a: float = TAU * float(i) / 16.0
			local(Vector3(sin(a) * 2.38, 12.78, cos(a) * 2.38), a)
			viga(Vector3(0.0, -0.34, -0.22), Vector3(0.0, 0.32, 0.36), 0.18, PEDRA_TORRE[2], 0.22, 0.02)
			volta()
	camada = -1

	# 7. Grade de ferro da varanda (h = 13,45 .. 14,48).
	camada = 5
	var n_grade: int = 8 if longe else 16
	for i: int in range(n_grade):
		var a: float = TAU * float(i) / float(n_grade)
		var d := Vector3(sin(a), 0.0, cos(a))
		tubo(d * 2.74 + Y * 13.45, d * 2.74 + Y * 14.48, 0.042, FERRO, 4 if longe else 6)
		if not longe:
			var a2: float = TAU * (float(i) + 0.5) / float(n_grade)
			var d2 := Vector3(sin(a2), 0.0, cos(a2))
			tubo(d2 * 2.74 + Y * 13.48, d2 * 2.74 + Y * 14.42, 0.024, FERRO, 5)
	var aneis_grade: Array = [14.46] if longe else [13.54, 13.98, 14.46]
	for h_an: float in aneis_grade:
		local(Y * h_an, Basis(X, PI * 0.5))
		argola(O, 2.74, 0.044 if h_an > 14.2 else 0.028, FERRO, 10 if longe else 20)
		volta()
	camada = -1

	# 8. Mureta octogonal e armacao da lanterna em 8 faces (h = 13,45 .. 16,08).
	camada = 1
	torno(O, [13.45, 1.86, 14.22, 1.82, 14.28, 1.88], PEDRA_TORRE[2], 8)
	camada = 5
	var n_mont: int = 4 if longe else 8
	for i: int in range(n_mont):
		var a: float = TAU * float(i) / float(n_mont) + PI / 8.0
		var d := Vector3(sin(a), 0.0, cos(a))
		tubo(d * 1.74 + Y * 14.24, d * 1.74 + Y * 16.08, 0.055, FERRO, 4 if longe else 6)
	var aneis_lanterna: Array = [16.06] if longe else [14.28, 15.16, 16.06]
	for h_l: float in aneis_lanterna:
		local(Y * h_l, Basis(X, PI * 0.5))
		argola(O, 1.74, 0.048, FERRO, 8)
		volta()
	if not longe:
		tubo(Y * 13.46, Y * 14.55, 0.58, FERRO, 8, 0.42)
	camada = -1

	# 9. Cupula de cobre esverdeado (h = 16,06 .. 17,55) com nervuras e catavento.
	camada = 5
	torno(O, [16.06, 1.98, 16.20, 1.94, 16.60, 1.66, 17.02, 1.18, 17.36, 0.58, 17.55, 0.14], COBRE[0], 8 if longe else 16)
	if not longe:
		# Nervuras radiais da cupula de cobre.
		for i: int in range(8):
			var a: float = TAU * float(i) / 8.0 + PI / 8.0
			var d := Vector3(sin(a), 0.0, cos(a))
			fio([d * 1.95 + Y * 16.18, d * 1.68 + Y * 16.60, d * 1.20 + Y * 17.02, d * 0.60 + Y * 17.36, d * 0.14 + Y * 17.56], 0.036, COBRE[3])
	# Catavento no topo (h = 17,52 .. 19,02).
	bola(Y * 17.64, Vector3(0.20, 0.20, 0.20), OURO, 5 if longe else 6)
	tubo(Y * 17.55, Y * 19.02, 0.036, FERRO, 4 if longe else 6, 0.022)
	if not longe:
		tubo(Vector3(-0.62, 18.28, 0.0), Vector3(0.62, 18.28, 0.0), 0.022, FERRO, 5)
		tubo(Vector3(0.0, 18.28, -0.62), Vector3(0.0, 18.28, 0.62), 0.022, FERRO, 5)
	local(Y * 18.68, 0.42)
	tubo(Vector3(-0.78, 0.0, 0.0), Vector3(0.72, 0.0, 0.0), 0.024, OURO, 4 if longe else 5)
	dupla([Vector3(0.45, 0.16, 0.0), Vector3(0.86, 0.0, 0.0), Vector3(0.45, -0.16, 0.0)], OURO)
	dupla([Vector3(-0.84, 0.24, 0.0), Vector3(-0.42, 0.08, 0.0), Vector3(-0.42, -0.08, 0.0), Vector3(-0.84, -0.24, 0.0)], COBRE[3])
	volta()
	camada = -1

	volta()
	juntar(pai, "Farol", 0, not longe)

	# 10. Folha arqueada de madeira da porta com ferragens, filha do corpo `porta`.
	if not longe and porta_no != null:
		_construir_folha_porta(porta_no)

func _construir_entrada_torre(longe: bool) -> void:
	# Degraus de pedra (5 degraus de 0,20 m cada, de z = 5,80 ate z = 4,05 em coords locais da torre).
	# Em coords globais: TORRE_POS.z = -4,2 -> z_local 4,05 = z_global -0,15; z_local 5,80 = z_global +1,60.
	camada = 1
	if longe:
		caixa(Vector3(0.0, 0.45, 4.55), Vector3(2.10, 1.00, 2.30), PEDRA_TORRE[1])
		camada = 2
		caixa(Vector3(0.0, 1.95, 3.44), Vector3(1.16, 1.92, 0.14), P)
		camada = -1
		return
	# Patamar diante da porta (h = 1,0 m, z_local = 3,32 .. 4,04).
	caixa(Vector3(0.0, 0.45, 3.68), Vector3(2.24, 1.10, 0.72), PEDRA_TORRE[1], 0.025)
	for i: int in range(5):
		var h_deg: float = 0.20 * float(i + 1)
		var z_deg: float = 5.62 - float(i) * 0.35
		caixa(Vector3(0.0, h_deg * 0.5 - 0.08, z_deg), Vector3(2.06, h_deg + 0.16, 0.345), sorte(PEDRA_TORRE), 0.02)
	# Muretas baixas laterais da escadinha (fora dos 1,4 m livres, em +/- 1,08 m).
	for lado: int in [-1, 1]:
		viga(Vector3(float(lado) * 1.12, 0.12, 5.75), Vector3(float(lado) * 1.12, 1.14, 3.85), 0.26, PEDRA_TORRE[2], 0.44, 0.02)

	# Moldura arqueada saliente de pedra da porta (h = 1,0 .. 3,15, z_local = 3,42).
	var z_porta: float = 3.42
	for lado: int in [-1, 1]:
		caixa(Vector3(float(lado) * 0.72, 1.82, z_porta), Vector3(0.28, 1.66, 0.54), PEDRA_TORRE[0], 0.02)
	arco(Vector3(0.0, 2.55, z_porta + 0.02), 0.60, 0.52, 0.62, 0.54, PEDRA_TORRE[0], true)
	# Aduelas do arco da porta.
	for k: int in range(9):
		var u0: float = PI * float(k) / 9.0
		var u1: float = PI * float(k + 1) / 9.0
		var um: float = (u0 + u1) * 0.5
		local(Vector3(cos(um) * 0.72, 2.55 + sin(um) * 0.62, z_porta + 0.26), Basis(Z, um - PI * 0.5))
		caixa(O, Vector3(0.20, 0.26, 0.14), sorte(PEDRA_TORRE), 0.015)
		volta()
	camada = -1

func _construir_folha_porta(porta_no: Node3D) -> void:
	# Construida no sistema local do no `porta`, centrado na abertura da porta.
	# Abertura: largura 1,18 m, base em y = -1,00 ate arco no topo y = +1,05.
	camada = 2
	for i: int in range(5):
		var tx: float = -0.46 + float(i) * 0.23
		var alt_b: float = 1.54 + 0.44 * sqrt(maxf(0.0, 1.0 - (tx / 0.62) * (tx / 0.62)))
		caixa(Vector3(tx, -1.0 + alt_b * 0.5, 0.0), Vector3(0.215, alt_b, 0.11), P if i % 2 == 0 else MEL, 0.012)
	# Ferragens: duas dobradicas em faixa horizontal de ferro, rebites e argola.
	camada = 5
	for hy: float in [-0.46, 0.34]:
		caixa(Vector3(-0.08, hy, 0.068), Vector3(0.96, 0.095, 0.032), FERRO, 0.008)
		for rx_r: int in range(4):
			bola(Vector3(-0.46 + float(rx_r) * 0.26, hy, 0.088), Vector3.ONE * 0.026, OURO, 5)
	argola(Vector3(0.36, -0.06, 0.10), 0.095, 0.022, FERRO, 8)
	bola(Vector3(0.36, 0.02, 0.075), Vector3.ONE * 0.042, FERRO, 6)
	camada = -1
	juntar(porta_no, "PortaFolha", 0, true)

func _construir_casinha_e_muro(pai: Node3D, longe: bool) -> void:
	# 1. Casinha do faroleiro com telhado meio caido.
	local(CASINHA_POS, CASINHA_ANG)
	var h_par: float = 2.65
	if longe:
		camada = 1
		caixa(Vector3(0.0, -0.95, 0.0), Vector3(5.65, 2.10, 4.45), PEDRA_TORRE[2])
		camada = -1
		caixa(Vector3(0.0, h_par * 0.5, 0.0), Vector3(5.50, h_par, 4.20), CAL_FAROL)
		caixa(Vector3(-1.75, 3.65, -1.25), Vector3(0.76, 2.20, 0.76), PEDRA_TORRE[1])
		var cume_l: float = h_par + 1.58
		for lado_zl: int in [-1, 1]:
			var szl: float = float(lado_zl)
			var b_l := Vector3(0.0, h_par - 0.14, szl * 2.52)
			var t_l := Vector3(0.0, cume_l, 0.0)
			var ang_xl: float = atan2(t_l.y - b_l.y, absf(b_l.z)) * (-szl)
			local(Vector3(-1.30, (b_l.y + t_l.y) * 0.5, (b_l.z + t_l.z) * 0.5), Basis(X, ang_xl))
			caixa(O, Vector3(3.38, 0.14, b_l.distance_to(t_l)), BARRO[0])
			volta()
		volta()
		camada = 1
		caixa(Vector3(0.85, relevo_ilha(0.85, -5.2) + 0.35, -5.2), Vector3(4.5, 1.1, 0.50), PEDRA_TORRE[1])
		camada = -1
		juntar(pai, "Casinha", 0, false)
		return

	# Fundacao de pedra funda na encosta (nunca flutua).
	camada = 1
	caixa(Vector3(0.0, -0.95, 0.0), Vector3(5.65, 2.10, 4.45), PEDRA_TORRE[2], 0.04)
	fundacao(Vector3(0.0, -0.35, 2.22), 5.6, 0.72, 2)
	fundacao(Vector3(0.0, -0.35, -2.22), 5.6, 0.72, 2)
	camada = -1
	# Parede oeste (intacta) e leste (meio arruinada), encaixadas entre frente e fundos (z = -1,79 .. +1,79).
	caixa(Vector3(-2.60, h_par * 0.5, 0.0), Vector3(0.34, h_par, 3.58), CAL_FAROL)
	caixa(Vector3(0.0, h_par * 0.5, -1.96), Vector3(5.54, h_par, 0.34), CAL_FAROL)
	# Frente com vao limpo da porta (-1,70 .. -0,70, altura 2,00) e janela (+0,95).
	caixa(Vector3(-2.235, h_par * 0.5, 1.96), Vector3(1.07, h_par, 0.34), CAL_FAROL)
	caixa(Vector3(1.035, h_par * 0.5, 1.96), Vector3(3.47, h_par, 0.34), CAL_FAROL)
	caixa(Vector3(-1.20, 2.325, 1.96), Vector3(1.00, 0.65, 0.34), CAL_FAROL)
	# Parede leste mais baixa/quebrada onde o telhado cedeu.
	caixa(Vector3(2.60, 1.05, 0.0), Vector3(0.34, 2.10, 3.58), CAL_SOMBRA)
	caixa(Vector3(2.60, 2.34, -0.78), Vector3(0.34, 0.48, 2.02), PEDRA_TORRE[1])
	# Piso interior escuro.
	caixa(Vector3(0.0, 0.06, 0.0), Vector3(4.84, 0.14, 3.56), "483e36")

	# Empena oeste (intacta).
	dupla([Vector3(-2.60, h_par, -2.10), Vector3(-2.60, h_par, 2.10), Vector3(-2.60, h_par + 1.55, 0.0)], CAL_FAROL)
	# Cunhais de pedra.
	if not longe:
		camada = 1
		for sx: int in [-1, 1]:
			for sz: int in [-1, 1]:
				for fi: int in range(6):
					if sx == 1 and fi >= 5:
						continue
					caixa(Vector3(float(sx) * 2.74, 0.25 + float(fi) * 0.42, float(sz) * 2.08),
						Vector3(0.34 if fi % 2 == 0 else 0.24, 0.36, 0.24 if fi % 2 == 0 else 0.34),
						sorte(PEDRA_TORRE), 0.018)
		camada = -1

	# Porta de madeira e janelas com venezianas (uma torta!).
	caixa(Vector3(-1.20, 1.00, 1.92), Vector3(0.98, 1.98, 0.10), P, 0.012)
	caixa(Vector3(-1.20, 2.04, 2.14), Vector3(1.26, 0.16, 0.16), MEL, 0.014)
	# Janela frontal com veneziana azul desbotada.
	caixa(Vector3(0.95, 1.48, 2.08), Vector3(0.92, 1.04, 0.10), "272d36")
	caixa(Vector3(0.95, 0.92, 2.14), Vector3(1.12, 0.12, 0.22), PEDRA_TORRE[0], 0.015)
	if not longe:
		caixa(Vector3(0.36, 1.48, 2.15), Vector3(0.28, 0.98, 0.06), AZ, 0.01)
		local(Vector3(1.56, 1.44, 2.17), Basis(Z, -0.22))
		caixa(O, Vector3(0.28, 0.98, 0.06), AZ, 0.01)
		volta()

	# Chamine de pedra no canto noroeste.
	camada = 1
	caixa(Vector3(-1.75, 3.65, -1.25), Vector3(0.76, 2.20, 0.76), PEDRA_TORRE[1], 0.025)
	caixa(Vector3(-1.75, 4.78, -1.25), Vector3(0.92, 0.18, 0.92), BARRO[1], 0.02)
	camada = -1

	# TELHADO MEIO CAIDO:
	# Metade oeste (-2,95 .. +0,35): telhado inteiro com caibros e telhas de barro.
	var cume_y: float = h_par + 1.58
	viga(Vector3(-2.95, cume_y, 0.0), Vector3(0.45, cume_y, 0.0), 0.18, ESC, 0.18, 0.014)
	# Cumeeira quebrada caida para o lado leste!
	viga(Vector3(0.45, cume_y, 0.0), Vector3(2.45, h_par + 0.18, 0.35), 0.16, ESC, 0.16, 0.012)
	for lado_z: int in [-1, 1]:
		var s_z: float = float(lado_z)
		var beiral := Vector3(0.0, h_par - 0.14, s_z * 2.52)
		var topo_c := Vector3(0.0, cume_y, 0.0)
		var meio_ab := (beiral + topo_c) * 0.5
		var comp_ab: float = beiral.distance_to(topo_c)
		var ang_x: float = atan2(topo_c.y - beiral.y, absf(beiral.z)) * (-s_z)
		# Prancha de base da metade intacta.
		local(Vector3(-1.30, meio_ab.y - 0.04, meio_ab.z), Basis(X, ang_x))
		caixa(O, Vector3(3.38, 0.12, comp_ab), "9b4628" if longe else ESC, 0.014)
		volta()
		if not longe:
			# Telhas na metade intacta (x = -2,85 .. +0,25).
			for t_i: int in range(11):
				var tx: float = -2.85 + float(t_i) * 0.31
				if t_i >= 9 and lado_z == 1:
					continue
				telha(Vector3(tx, beiral.y + 0.08, beiral.z), Vector3(tx, topo_c.y + 0.06, s_z * 0.08), 0.155, sorte(BARRO), 4)
			# Caibros quebrados / tortos na metade leste desabada!
			for c_i: int in range(4):
				var cx: float = 0.65 + float(c_i) * 0.55
				var queda: float = float(c_i + 1) * 0.34
				viga(Vector3(cx, cume_y - queda, 0.05 * s_z), Vector3(cx + 0.18, h_par - 0.35 - queda * 0.45, s_z * 2.15), 0.11, P, 0.12, 0.01)
	if not longe:
		cumeeira(Vector3(-2.95, cume_y + 0.10, 0.0), Vector3(0.28, cume_y + 0.08, 0.0), 0.14)
		# Entulho de telhas e madeira caidas apoiadas sobre o piso interno do lado leste.
		for d_i: int in range(12):
			var dx: float = rng.randf_range(0.45, 2.20)
			var dz: float = rng.randf_range(-1.55, 1.55)
			local(Vector3(dx, 0.16, dz), rng.randf() * TAU)
			caixa(O, Vector3(rng.randf_range(0.22, 0.42), 0.08, rng.randf_range(0.18, 0.32)), sorte(BARRO), 0.012)
			volta()
		viga(Vector3(1.1, 0.20, -1.2), Vector3(2.3, 0.88, 0.9), 0.13, P, 0.13)
	volta()

	# 2. Muro baixo de pedra entre a casinha e o patamar do farol (com abrigo para as flores!).
	var nos_muro: Array[Vector2] = [
		Vector2(3.1, -5.6),
		Vector2(1.5, -5.2),
		Vector2(-0.1, -5.0),
		Vector2(-1.4, -5.6),
	]
	camada = 1
	for s_m: int in range(nos_muro.size() - 1):
		var a2: Vector2 = nos_muro[s_m]
		var b2: Vector2 = nos_muro[s_m + 1]
		var comp_m: float = a2.distance_to(b2)
		var passos_m: int = 3 if longe else maxi(3, int(round(comp_m / 0.55)))
		var ang_m: float = atan2(b2.x - a2.x, b2.y - a2.y)
		for k: int in range(passos_m):
			var t: float = (float(k) + 0.5) / float(passos_m)
			var p2: Vector2 = a2.lerp(b2, t)
			var ym: float = relevo_ilha(p2.x, p2.y)
			# Pequena brecha rustica no meio do muro.
			var alt_m: float = 0.55 if (s_m == 1 and k == 1) else rng.randf_range(0.82, 1.02)
			local(Vector3(p2.x, ym + alt_m * 0.5 - 0.18, p2.y), ang_m)
			var bloco_comp: float = maxf(0.18, comp_m / float(passos_m) - 0.018)
			caixa(O, Vector3(0.48, alt_m + 0.36, bloco_comp), sorte(PEDRA_TORRE), 0.026)
			if not longe:
				caixa(Vector3(0.0, alt_m * 0.5 + 0.23, 0.0), Vector3(0.56, 0.12, bloco_comp - 0.02), sorte(ROCHA_CLARA), 0.02)
			volta()
	camada = -1
	if not longe:
		# Rede velha estendida sobre o trecho leste do muro baixo.
		var r_a := Vector3(2.9, relevo_ilha(2.9, -5.5) + 0.88, -5.5)
		var r_b := Vector3(1.1, relevo_ilha(1.1, -5.1) + 0.84, -5.1)
		rede(r_a, r_b, 0.52, false)

	juntar(pai, "Casinha", 0, not longe)

func _add_folha(st: SurfaceTool, base: Vector3, dir_h: Vector3, alt: float, larg: float, cor_base: Color, cor_ponta: Color) -> void:
	var d_len: float = dir_h.length()
	var dir_n: Vector3 = dir_h / maxf(d_len, 0.001)
	var lat: Vector3 = dir_n.cross(Y)
	if lat.length_squared() < 1e-4:
		lat = X
	else:
		lat = lat.normalized()
	var lado := lat * larg
	var meio := base + dir_h * 0.38 + Y * (alt * 0.70 + d_len * 0.12)
	var ponta := base + dir_h + Y * alt
	var pts: Array[Vector3] = [base - lado * 0.65, base + lado * 0.65, meio - lado, meio + lado, ponta]
	var fs: Array[float] = [0.0, 0.0, 0.58, 0.58, 1.0]
	var us: Array[float] = [-1.0, 1.0, -1.0, 1.0, 0.0]
	var idx_tris: Array[int] = [0, 1, 2, 2, 1, 3, 2, 3, 4]
	for t_k: int in range(0, idx_tris.size(), 3):
		var i0: int = idx_tris[t_k]
		var i1: int = idx_tris[t_k + 1]
		var i2: int = idx_tris[t_k + 2]
		var c0 := cor_base.lerp(cor_ponta, fs[i0]); c0.a = fs[i0] * fs[i0]
		var c1 := cor_base.lerp(cor_ponta, fs[i1]); c1.a = fs[i1] * fs[i1]
		var c2 := cor_base.lerp(cor_ponta, fs[i2]); c2.a = fs[i2] * fs[i2]
		var n0 := (Y + dir_n * 0.9 + lat * (0.2 if i0 % 2 == 1 else -0.2)).normalized()
		var n1 := (Y + dir_n * 0.9 + lat * (0.2 if i1 % 2 == 1 else -0.2)).normalized()
		var n2 := (Y + dir_n * 0.9 + lat * (0.2 if i2 % 2 == 1 else -0.2)).normalized()
		_tri(st, pts[i0], pts[i1], pts[i2], n0, n0, n1, n2, c0, c1, c2,
			Vector2(us[i0], fs[i0]), Vector2(us[i1], fs[i1]), Vector2(us[i2], fs[i2]))

func _add_folha_arbusto(st: SurfaceTool, base_f: Vector3, eixo_f: Vector3, up_f: Vector3,
		comp: float, meia_larg: float, curva_queda: float, dobra_v: float,
		cor_base: Color, cor_ponta: Color, n_copa: Vector3,
		flex_base: float, flex_ponta: float, detalhada: bool) -> void:
	# Folha botanica curva e dobrada em V na nervura central (6 tris externas, 4 tris miolo).
	var fwd: Vector3 = eixo_f.normalized()
	var lat: Vector3 = fwd.cross(up_f)
	if lat.length_squared() < 1e-5:
		lat = fwd.cross(Y if absf(fwd.y) < 0.9 else X)
	lat = lat.normalized()
	var up: Vector3 = lat.cross(fwd).normalized()
	if up.dot(up_f) < 0.0:
		up = -up

	var n_mid: Vector3 = (n_copa * 0.65 + up * 0.35).normalized()
	var n_esq: Vector3 = (n_copa * 0.56 + (up + lat * 0.38).normalized() * 0.44).normalized()
	var n_dir: Vector3 = (n_copa * 0.56 + (up - lat * 0.38).normalized() * 0.44).normalized()

	if not detalhada:
		var q0: Vector3 = base_f
		var qm: Vector3 = base_f + fwd * (comp * 0.46) + up * (comp * 0.09 - curva_queda * 0.22)
		var q3: Vector3 = base_f + fwd * comp + up * (-curva_queda)
		var lm: Vector3 = lat * meia_larg
		var pts4: Array[Vector3] = [q0, qm - lm + up * dobra_v, qm, qm + lm + up * dobra_v, q3]
		var ts4 := PackedFloat32Array([0.0, 0.46, 0.46, 0.46, 1.0])
		var us4 := PackedFloat32Array([0.0, -1.0, 0.0, 1.0, 0.0])
		var ns4: Array[Vector3] = [n_mid, n_esq, n_mid, n_dir, n_mid]
		var cs4: Array[Color] = []
		for i: int in range(5):
			var tf4: float = ts4[i]
			var cv4: Color = cor_base.lerp(cor_ponta, tf4)
			cv4.a = lerpf(flex_base, flex_ponta, tf4 * tf4)
			cs4.append(cv4)
		var idx4 := PackedInt32Array([0, 1, 2, 0, 2, 3, 1, 4, 2, 2, 4, 3])
		for t_k: int in range(0, idx4.size(), 3):
			var i0: int = idx4[t_k]
			var i1: int = idx4[t_k + 1]
			var i2: int = idx4[t_k + 2]
			_tri(st, pts4[i0], pts4[i1], pts4[i2], up, ns4[i0], ns4[i1], ns4[i2],
				cs4[i0], cs4[i1], cs4[i2],
				Vector2(us4[i0], ts4[i0]), Vector2(us4[i1], ts4[i1]), Vector2(us4[i2], ts4[i2]))
		return

	var p0: Vector3 = base_f
	var p1_c: Vector3 = base_f + fwd * (comp * 0.34) + up * (comp * 0.09 - curva_queda * 0.10)
	var pm_c: Vector3 = base_f + fwd * (comp * 0.48) + up * (comp * 0.08 - curva_queda * 0.24)
	var p2_c: Vector3 = base_f + fwd * (comp * 0.70) + up * (comp * 0.04 - curva_queda * 0.48)
	var p3: Vector3 = base_f + fwd * comp + up * (-curva_queda)

	var l1: Vector3 = lat * (meia_larg * 0.96)
	var l2: Vector3 = lat * (meia_larg * 0.74)
	var pts: Array[Vector3] = [
		p0,
		p1_c - l1 + up * dobra_v,
		pm_c,
		p1_c + l1 + up * dobra_v,
		p2_c - l2 + up * (dobra_v * 0.78),
		p2_c + l2 + up * (dobra_v * 0.78),
		p3,
	]
	var ts_f := PackedFloat32Array([0.0, 0.34, 0.48, 0.34, 0.70, 0.70, 1.0])
	var us_f := PackedFloat32Array([0.0, -1.0, 0.0, 1.0, -1.0, 1.0, 0.0])
	var ns_f: Array[Vector3] = [n_mid, n_esq, n_mid, n_dir, n_esq, n_dir, n_mid]

	var cs_f: Array[Color] = []
	for i: int in range(7):
		var tf: float = ts_f[i]
		var cv: Color = cor_base.lerp(cor_ponta, tf)
		cv.a = lerpf(flex_base, flex_ponta, tf * tf)
		cs_f.append(cv)

	var idx_tris := PackedInt32Array([
		0, 1, 2,
		0, 2, 3,
		1, 4, 2,
		2, 5, 3,
		4, 6, 2,
		2, 6, 5,
	])
	for t_k: int in range(0, idx_tris.size(), 3):
		var i0: int = idx_tris[t_k]
		var i1: int = idx_tris[t_k + 1]
		var i2: int = idx_tris[t_k + 2]
		_tri(st, pts[i0], pts[i1], pts[i2], up, ns_f[i0], ns_f[i1], ns_f[i2],
			cs_f[i0], cs_f[i1], cs_f[i2],
			Vector2(us_f[i0], ts_f[i0]), Vector2(us_f[i1], ts_f[i1]), Vector2(us_f[i2], ts_f[i2]))

func _construir_copa_arbusto(st: SurfaceTool, pos_arb: Vector3) -> void:
	var est: Dictionary = _estrutura_arbusto(pos_arb)
	var nos_folha: Array = est["nos_folha"] as Array
	var centro_copa: Vector3 = est["centro_copa"] as Vector3
	var vento_h: Vector3 = est["vento_h"] as Vector3

	var r_f := RandomNumberGenerator.new()
	var semente: int = (int(round(pos_arb.x * 100.0)) * 83492791) ^ (int(round(pos_arb.z * 100.0)) * 73856093) ^ 61829417
	r_f.seed = semente

	# Paleta de restinga costeira: interior fundo para volume e folhas externas luminosas ao sol.
	var c_int_base: Color = Color("1f3f1c").srgb_to_linear()
	var c_int_ponta: Color = Color("3a6227").srgb_to_linear()
	var c_med_base: Color = Color("315823").srgb_to_linear()
	var c_med_ponta: Color = Color("618c32").srgb_to_linear()
	var c_sol_base: Color = Color("49732b").srgb_to_linear()
	var c_sol_ponta: Color = Color("8cb13e").srgb_to_linear()
	var c_broto: Color = Color("a6c24a").srgb_to_linear()

	for no: Array in nos_folha:
		var p_no: Vector3 = no[0] as Vector3
		var d_ramo: Vector3 = no[1] as Vector3
		var r_ramo: float = float(no[2])
		var pos_t: float = float(no[3])
		var ordem: int = int(no[4])

		var lat_r: Vector3 = d_ramo.cross(Y)
		if lat_r.length_squared() < 1e-4:
			lat_r = X
		else:
			lat_r = lat_r.normalized()
		var up_r: Vector3 = lat_r.cross(d_ramo).normalized()

		# Roseta cheia de 6 a 8 folhas verdadeiras em angulos 3D variados presas diretamente ao ramo.
		var n_folhas: int = r_f.randi_range(6, 8) if ordem == 1 else r_f.randi_range(6, 7)
		var fase_no: float = r_f.randf() * TAU
		for fi: int in range(n_folhas):
			var ang_f: float = fase_no + float(fi) * 2.39996 + r_f.randf_range(-0.28, 0.28)
			var radial: Vector3 = (lat_r * cos(ang_f) + up_r * sin(ang_f)).normalized()
			var desl_eixo: float = r_f.randf_range(-0.09, 0.09)
			var p_raiz: Vector3 = p_no + d_ramo * desl_eixo + radial * (r_ramo * 0.85)

			# Abre em roseta 3D (evita parecer chapa fina de perfil) mantendo o caimento no vento.
			var peso_v: float = r_f.randf_range(0.28, 0.62)
			var elev_f: float = r_f.randf_range(-0.32, 0.56) + (0.14 if pos_t > 0.65 else 0.0)
			var eixo_f: Vector3 = (radial * 0.86 + d_ramo * 0.34 + vento_h * peso_v + Y * elev_f).normalized()
			var incl_up: Vector3 = radial * r_f.randf_range(0.25, 0.72) + Y * r_f.randf_range(0.45, 0.92) + Vector3(r_f.randf_range(-0.35, 0.35), 0.0, r_f.randf_range(-0.35, 0.35))
			var up_f: Vector3 = incl_up.normalized() if incl_up.length_squared() > 1e-4 else Y

			var esc_f: float = lerpf(1.12, 0.84, pos_t) * r_f.randf_range(0.82, 1.24)
			var comp: float = 0.228 * esc_f
			var meia_larg: float = 0.068 * esc_f * r_f.randf_range(0.84, 1.18)
			var queda: float = comp * r_f.randf_range(0.20, 0.42)
			var dobra: float = meia_larg * r_f.randf_range(0.22, 0.38)

			# Volume luminoso de copa (interior escuro, topo e bordas externas ensolarados).
			var v_copa: Vector3 = p_raiz - centro_copa
			var d_copa: float = v_copa.length()
			var n_copa: Vector3 = (v_copa.normalized() * 0.56 + Y * 0.68).normalized() if d_copa > 0.04 else Y
			var h_copa: float = clampf((p_raiz.y - pos_arb.y - 0.22) / 0.88, 0.0, 1.0)
			var exp_sol: float = clampf(h_copa * 0.56 + clampf(d_copa / 0.65, 0.0, 1.0) * 0.34 + r_f.randf_range(-0.12, 0.14), 0.0, 1.0)

			var c_b: Color = c_int_base.lerp(c_med_base, smoothstep(0.08, 0.55, exp_sol)).lerp(c_sol_base, smoothstep(0.55, 0.96, exp_sol))
			var c_p: Color = c_int_ponta.lerp(c_med_ponta, smoothstep(0.08, 0.55, exp_sol)).lerp(c_sol_ponta, smoothstep(0.55, 0.96, exp_sol))
			if exp_sol > 0.76 and pos_t > 0.68 and r_f.randf() < 0.35:
				c_p = c_p.lerp(c_broto, 0.55)
			var tom_jit: float = r_f.randf_range(0.90, 1.10)
			c_b = Color(c_b.r * tom_jit, c_b.g * tom_jit, c_b.b * tom_jit, 1.0)
			c_p = Color(c_p.r * tom_jit, c_p.g * tom_jit, c_p.b * tom_jit, 1.0)

			# Base ancorada no raminho (balanco minimo na raiz, folha vibra na ponta com o vento).
			var flex_p: float = lerpf(0.42, 0.78, pos_t) * r_f.randf_range(0.88, 1.12)
			var e_ext: bool = exp_sol > 0.50 or fi % 2 == 0
			_add_folha_arbusto(st, p_raiz, eixo_f, up_f, comp, meia_larg, queda, dobra, c_b, c_p, n_copa, 0.04, flex_p, e_ext)

	# Pequena coroa de brotos/erva baixa abracando o pe do tronco para fundir a base no terreno.
	var c_pe_base: Color = Color("4f6823").srgb_to_linear()
	var c_pe_ponta: Color = Color("8ca63b").srgb_to_linear()
	for bi: int in range(7):
		var ba: float = float(bi) * 2.39996 + r_f.randf_range(-0.25, 0.25)
		var br: float = r_f.randf_range(0.06, 0.21)
		var bx: float = pos_arb.x + cos(ba) * br
		var bz: float = pos_arb.z + sin(ba) * br
		var by: float = relevo_ilha(bx, bz)
		var n_s: Vector3 = normal_ilha(bx, bz)
		var dir_b := Vector3(cos(ba) * 0.72 + vento_h.x * 0.42, 0.0, sin(ba) * 0.72 + vento_h.z * 0.42).normalized()
		_add_lamina_erva(st, Vector3(bx, by - 0.03, bz), dir_b, r_f.randf_range(0.16, 0.28),
			r_f.randf_range(0.015, 0.022), r_f.randf_range(0.10, 0.20), r_f.randf_range(0.02, 0.06),
			n_s, c_pe_base, c_pe_ponta, 0.55, false)

static func _dentro_rocha_crista(bx: float, by: float, bz: float) -> bool:
	# Evita que laminas de erva atravessem ou furem o topo das rochas cristas da ilha.
	var cristas: Array = [
		[Vector3(-11.8, 3.2, -6.8), 3.6, 3.2, 5.8],
		[Vector3(-14.6, 1.8, -3.5), 3.3, 2.9, 6.2],
		[Vector3(-9.5, 4.2, -9.8), 3.2, 2.8, 4.6],
		[Vector3(-1.2, 3.4, -11.4), 3.5, 2.6, 4.4],
		[Vector3(12.2, 2.2, -7.8), 3.2, 2.8, 5.0],
		[Vector3(14.5, 0.8, 1.2), 3.4, 2.9, 5.1],
		[Vector3(-13.8, 1.4, 4.8), 3.1, 2.8, 4.5],
		[Vector3(-11.2, -1.2, 10.6), 2.8, 2.4, 3.4],
	]
	for q: Array in cristas:
		var c: Vector3 = q[0] as Vector3
		var rx: float = float(q[1])
		var rz: float = float(q[2])
		var h: float = float(q[3])
		if by < c.y - 0.5 or by > c.y + h + 0.15:
			continue
		var t_r: float = clampf((by - c.y) / h, 0.0, 1.0)
		var r_med: float = (rx + rz) * 0.5 * lerpf(1.06, 0.82, t_r * t_r)
		var d_h: float = Vector2(bx - c.x, bz - c.z).length()
		if d_h < r_med and by < c.y + h * 0.98:
			return true
	return false

func _add_lamina_erva(st: SurfaceTool, base_p: Vector3, dir_h: Vector3, alt: float, meia_larg: float,
		alcance_h: float, queda_ponta: float, n_solo: Vector3,
		cor_base: Color, cor_ponta: Color, flex: float, alta: bool) -> void:
	# Folha fina e curva de erva (5 tris para medias/curtas, 7 tris para folhas altas arqueadas).
	var dir_n: Vector3 = Vector3(dir_h.x, 0.0, dir_h.z)
	if dir_n.length_squared() < 1e-5:
		dir_n = X
	else:
		dir_n = dir_n.normalized()
	var lat: Vector3 = dir_n.cross(Y).normalized()

	var ts_s: PackedFloat32Array = PackedFloat32Array([0.0, 0.34, 0.68, 1.0]) if alta else PackedFloat32Array([0.0, 0.50, 1.0])
	var ls_s: PackedFloat32Array = PackedFloat32Array([1.0, 0.78, 0.44, 0.0]) if alta else PackedFloat32Array([1.0, 0.58, 0.0])
	var n_est: int = ts_s.size()

	var esq_pts: Array[Vector3] = []
	var dir_pts: Array[Vector3] = []
	var esq_ns: Array[Vector3] = []
	var dir_ns: Array[Vector3] = []
	var cs_est: Array[Color] = []

	for k: int in range(n_est):
		var t: float = ts_s[k]
		var curv_h: float = pow(t, 1.72) * alcance_h
		var curv_y: float = alt * (t * (1.16 - 0.16 * t)) - queda_ponta * (t * t * t)
		var pc: Vector3 = base_p + dir_n * curv_h + Y * curv_y
		var w_k: Vector3 = lat * (meia_larg * ls_s[k])
		esq_pts.append(pc - w_k)
		dir_pts.append(pc + w_k)

		# Normal fundida ao solo na raiz (elimina linha dura no chao) e suave ao sol no topo.
		var n_up: Vector3 = (Y * 0.78 + dir_n * 0.30).normalized()
		var n_base_k: Vector3 = n_solo.lerp(n_up, smoothstep(0.0, 0.55, t)).normalized()
		esq_ns.append((n_base_k - lat * (0.20 * ls_s[k])).normalized())
		dir_ns.append((n_base_k + lat * (0.20 * ls_s[k])).normalized())

		var ck: Color = cor_base.lerp(cor_ponta, pow(t, 0.85))
		ck.a = t * t * flex
		cs_est.append(ck)

	var n_guia: Vector3 = (Y * 0.8 + dir_n * 0.4).normalized()
	for k: int in range(n_est - 2):
		var t0: float = ts_s[k]
		var t1: float = ts_s[k + 1]
		_tri(st, esq_pts[k], dir_pts[k], esq_pts[k + 1], n_guia,
			esq_ns[k], dir_ns[k], esq_ns[k + 1],
			cs_est[k], cs_est[k], cs_est[k + 1],
			Vector2(-1.0, t0), Vector2(1.0, t0), Vector2(-1.0, t1))
		_tri(st, esq_pts[k + 1], dir_pts[k], dir_pts[k + 1], n_guia,
			esq_ns[k + 1], dir_ns[k], dir_ns[k + 1],
			cs_est[k + 1], cs_est[k], cs_est[k + 1],
			Vector2(-1.0, t1), Vector2(1.0, t0), Vector2(1.0, t1))

	var u_idx: int = n_est - 2
	var tip_idx: int = n_est - 1
	var tu: float = ts_s[u_idx]
	_tri(st, esq_pts[u_idx], dir_pts[u_idx], esq_pts[tip_idx], n_guia,
		esq_ns[u_idx], dir_ns[u_idx], esq_ns[tip_idx],
		cs_est[u_idx], cs_est[u_idx], cs_est[tip_idx],
		Vector2(-1.0, tu), Vector2(1.0, tu), Vector2(0.0, 1.0))

func _construir_tufo_erva(st: SurfaceTool, gx: float, gy: float, gz: float, k_alt: float, indice_tufo: int) -> void:
	if _dentro_rocha_crista(gx, gy, gz):
		return

	var r_t := RandomNumberGenerator.new()
	var semente: int = (int(round(gx * 100.0)) * 73856093) ^ (int(round(gz * 100.0)) * 83492791) ^ (indice_tufo * 19349663) ^ 314159265
	r_t.seed = semente

	# Quatro arquetipos distintos para que dois tufos vizinhos nunca parecam copias.
	var arq: int = r_t.randi_range(0, 3)
	var vento_h := Vector3(0.92, 0.0, 0.39).normalized()

	# Harmonizacao espacial com os tons de aquarela do terreno (coastal_scrub.gdshader).
	var onda_terreno: float = clampf(0.5 + 0.5 * sin(gx * 0.29 + gz * 0.23 + 0.6) * cos(gx * 0.17 - gz * 0.31), 0.0, 1.0)
	var calor_tufo: float = clampf(onda_terreno * 0.65 + r_t.randf_range(0.0, 0.35), 0.0, 1.0)
	var raiz_fria: Color = Color("4d6722").srgb_to_linear()
	var raiz_quente: Color = Color("627c2b").srgb_to_linear()
	var cor_raiz_tufo: Color = raiz_fria.lerp(raiz_quente, calor_tufo)

	var ponta_oliva: Color = Color("84a137").srgb_to_linear()
	var ponta_sol: Color = Color("acc248").srgb_to_linear()
	var ponta_clara: Color = Color("bcc953").srgb_to_linear()
	var ponta_palha: Color = Color("c5ba56").srgb_to_linear()

	var n_laminas: int = 16
	var raio_tufo: float = 0.16
	var peso_vento_tufo: float = 0.42
	var tem_par: bool = false
	var off_par := Vector2.ZERO

	if arq == 0:
		# Tufo cheio em leque aberto.
		n_laminas = r_t.randi_range(15, 18)
		raio_tufo = r_t.randf_range(0.15, 0.22)
		peso_vento_tufo = r_t.randf_range(0.32, 0.52)
	elif arq == 1:
		# Tufo mais varrido pelo vento com pontas longas arqueadas.
		n_laminas = r_t.randi_range(14, 17)
		raio_tufo = r_t.randf_range(0.14, 0.20)
		peso_vento_tufo = r_t.randf_range(0.58, 0.85)
	elif arq == 2:
		# Base baixa fechada com algumas hastes finas bem altas e douradas.
		n_laminas = r_t.randi_range(14, 17)
		raio_tufo = r_t.randf_range(0.13, 0.19)
		peso_vento_tufo = r_t.randf_range(0.38, 0.62)
	else:
		# Par organico assimetrico (tufo principal + broto lateral colado).
		n_laminas = r_t.randi_range(15, 18)
		raio_tufo = r_t.randf_range(0.12, 0.17)
		peso_vento_tufo = r_t.randf_range(0.36, 0.64)
		tem_par = true
		var a_par: float = r_t.randf() * TAU
		var d_par: float = r_t.randf_range(0.17, 0.27)
		off_par = Vector2(cos(a_par) * d_par, sin(a_par) * d_par)

	var fase_t: float = r_t.randf() * TAU
	var prob_palha: float = r_t.randf_range(0.12, 0.28) if arq != 2 else r_t.randf_range(0.24, 0.38)
	var lim_par: int = int(float(n_laminas) * 0.66)

	for bi: int in range(n_laminas):
		var em_par: bool = tem_par and bi >= lim_par
		var cx: float = gx + (off_par.x if em_par else 0.0)
		var cz: float = gz + (off_par.y if em_par else 0.0)
		var ang_b: float = fase_t + float(bi) * 2.39996 + r_t.randf_range(-0.32, 0.32)
		var u_r: float = sqrt(r_t.randf())
		var dist_b: float = u_r * (raio_tufo * (0.68 if em_par else 1.0))
		var bx: float = cx + cos(ang_b) * dist_b
		var bz: float = cz + sin(ang_b) * dist_b
		var by: float = relevo_ilha(bx, bz)
		var n_s: Vector3 = normal_ilha(bx, bz)

		# Recua para o centro do tufo se a borda cair em barranco/degrau ou pedra.
		if n_s.y < 0.65 or absf(by - gy) > 0.22 or _dentro_rocha_crista(bx, by, bz):
			bx = lerpf(gx, bx, 0.30)
			bz = lerpf(gz, bz, 0.30)
			by = relevo_ilha(bx, bz)
			n_s = normal_ilha(bx, bz)
			if n_s.y < 0.65 or _dentro_rocha_crista(bx, by, bz):
				continue

		# Mistura de alturas: folhas curtas na saia do tufo e hastes altas arqueadas no miolo.
		var frac_alt: float = 0.0
		var e_alta: bool = false
		if arq == 2:
			if bi % 4 == 0:
				frac_alt = r_t.randf_range(0.84, 1.18)
				e_alta = true
			else:
				frac_alt = r_t.randf_range(0.28, 0.56)
		else:
			if bi % 3 == 0:
				frac_alt = r_t.randf_range(0.80, 1.15)
				e_alta = true
			elif bi % 3 == 1:
				frac_alt = r_t.randf_range(0.52, 0.82)
			else:
				frac_alt = r_t.randf_range(0.28, 0.55)
		if em_par:
			frac_alt *= 0.82

		var alt_b: float = k_alt * frac_alt
		var meia_larg_b: float = r_t.randf_range(0.017, 0.026) * (0.88 if e_alta else 1.04)

		# Direcao radial para fora do miolo + curvatura organica acompanhando o vento do mar.
		var dir_out := Vector3(cos(ang_b), 0.0, sin(ang_b))
		var dir_b: Vector3 = (dir_out * lerpf(0.55, 1.0, u_r) + vento_h * (peso_vento_tufo * (1.25 if e_alta else 0.78))).normalized()
		var alcance_b: float = alt_b * r_t.randf_range(0.36, 0.68) * (1.18 if e_alta else 0.90)
		var queda_b: float = alt_b * r_t.randf_range(0.14, 0.34) if e_alta else alt_b * r_t.randf_range(0.05, 0.16)

		var c_ponta: Color = ponta_oliva.lerp(ponta_sol, calor_tufo)
		var sort_c: float = r_t.randf()
		if e_alta and sort_c < prob_palha:
			c_ponta = ponta_palha
		elif sort_c < 0.55:
			c_ponta = c_ponta.lerp(ponta_clara, r_t.randf_range(0.20, 0.65))
		else:
			c_ponta = c_ponta.lerp(ponta_oliva, r_t.randf_range(0.25, 0.55))

		var jit: float = r_t.randf_range(0.91, 1.09)
		var c_base_b := Color(cor_raiz_tufo.r * jit, cor_raiz_tufo.g * jit, cor_raiz_tufo.b * jit, 1.0)
		var c_ponta_b := Color(c_ponta.r * jit, c_ponta.g * jit, c_ponta.b * jit, 1.0)
		var flex_b: float = lerpf(0.65, 1.15, clampf(frac_alt, 0.25, 1.15))

		_add_lamina_erva(st, Vector3(bx, by - 0.04, bz), dir_b, alt_b, meia_larg_b,
			alcance_b, queda_b, n_s, c_base_b, c_ponta_b, flex_b, e_alta)

func _construir_folhagem(pai: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var verde_esc := Color("2e4a22").srgb_to_linear()
	var verde_sol := Color("9bb843").srgb_to_linear()

	# 1. Relva alta espalhada no topo e encostas verdes (preserva exatamente todos os sorteios de rng).
	var tufos_colocados: int = 0
	for _tent: int in range(420):
		if tufos_colocados >= 170:
			break
		var gx: float = rng.randf_range(-17.5, 16.5)
		var gz: float = rng.randf_range(-13.0, 9.5)
		var gy: float = relevo_ilha(gx, gz)
		if gy < 2.2 or normal_ilha(gx, gz).y < 0.72:
			continue
		if distancia_caminho(gx, gz) < 1.75:
			continue
		if Vector2(gx - TORRE_POS.x, gz - TORRE_POS.z).length() < 4.2:
			continue
		if Vector2(gx - CASINHA_POS.x, gz - CASINHA_POS.z).length() < 3.6:
			continue
		tufos_colocados += 1
		var laminas: int = rng.randi_range(5, 7)
		var k_alt: float = rng.randf_range(0.45, 0.92)
		for _l_i: int in range(laminas):
			var _da_orig: float = rng.randf_range(-0.3, 0.3)
			var _fa_orig: float = rng.randf_range(0.75, 1.15)
			var _lg_orig: float = rng.randf_range(0.045, 0.072)
		_construir_tufo_erva(st, gx, gy, gz, k_alt, tufos_colocados)

	# 2. Copas dos tres arbustos vergados pelo vento (preserva exatamente os sorteios de rng).
	for pos_arb: Vector3 in _posicoes_arbustos():
		for _m_i: int in range(42):
			var _u_orig: float = rng.randf()
			var _ang_orig: float = rng.randf()
			var _dy_orig: float = rng.randf_range(-0.12, 0.22)
			var _alt_orig: float = rng.randf_range(0.18, 0.36)
			var _larg_orig: float = rng.randf_range(0.11, 0.18)
		_construir_copa_arbusto(st, pos_arb)

	# 3. Flores pequenas no abrigo do muro baixo (lado sul do muro, protegidas do vento norte).
	var cores_flor: Array[Color] = [
		Color("f2cf57").srgb_to_linear(),
		Color("e87a64").srgb_to_linear(),
		Color("f7efe0").srgb_to_linear(),
		Color("d69ce6").srgb_to_linear(),
	]
	var nos_abrigo: Array[Vector2] = [
		Vector2(2.7, -5.05), Vector2(1.9, -4.85), Vector2(1.1, -4.65),
		Vector2(0.3, -4.58), Vector2(-0.5, -4.75), Vector2(-1.2, -5.15),
	]
	for p_ab: Vector2 in nos_abrigo:
		for f_i: int in range(8):
			var fx: float = p_ab.x + rng.randf_range(-0.42, 0.42)
			var fz: float = p_ab.y + rng.randf_range(-0.22, 0.36)
			var fy: float = relevo_ilha(fx, fz) - 0.03
			var p_f := Vector3(fx, fy, fz)
			var cor_pet: Color = cores_flor[rng.randi_range(0, cores_flor.size() - 1)]
			# Haste verde curta + 3 petalas pequenas.
			for k_l: int in range(2):
				var al: float = float(k_l) * 3.1 + rng.randf()
				_add_folha(st, p_f, Vector3(cos(al), 0.0, sin(al)) * 0.10, 0.20, 0.032, verde_esc, verde_sol)
			var h_flor: float = rng.randf_range(0.22, 0.36)
			for pet: int in range(3):
				var ap: float = float(pet) * TAU / 3.0 + rng.randf() * 0.5
				var dp := Vector3(cos(ap), 0.0, sin(ap)) * 0.085
				_add_folha(st, p_f + Y * (h_flor * 0.55), dp, h_flor * 0.45, 0.052, cor_pet * 0.72, cor_pet)

	var mat_folha := ShaderMaterial.new()
	mat_folha.shader = preload("res://world/village/village_leaves.gdshader")
	var m_folha := MeshInstance3D.new()
	m_folha.name = "Folhagem"
	m_folha.mesh = st.commit()
	m_folha.material_override = mat_folha
	m_folha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(m_folha)

func _construir_vidro_lanterna(pai: Node3D, longe: bool) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var y0: float = TORRE_POS.y + 14.26
	var y1: float = TORRE_POS.y + 16.06
	var r: float = 1.70
	var cx: float = TORRE_POS.x
	var cz: float = TORRE_POS.z
	for i: int in range(8):
		var a0: float = TAU * float(i) / 8.0 + PI / 8.0
		var a1: float = TAU * float(i + 1) / 8.0 + PI / 8.0
		var am: float = (a0 + a1) * 0.5
		var n_out := Vector3(sin(am), 0.0, cos(am)).normalized()
		var p0 := Vector3(cx + sin(a0) * r, y0, cz + cos(a0) * r)
		var p1 := Vector3(cx + sin(a1) * r, y0, cz + cos(a1) * r)
		var p2 := Vector3(cx + sin(a1) * r, y1, cz + cos(a1) * r)
		var p3 := Vector3(cx + sin(a0) * r, y1, cz + cos(a0) * r)
		_tri(st, p0, p1, p2, n_out, n_out, n_out, n_out, Color.WHITE, Color.WHITE, Color.WHITE, Vector2(0, 0), Vector2(1, 0), Vector2(1, 1))
		_tri(st, p0, p2, p3, n_out, n_out, n_out, n_out, Color.WHITE, Color.WHITE, Color.WHITE, Vector2(0, 0), Vector2(1, 1), Vector2(0, 1))
	var mat_vidro := StandardMaterial3D.new()
	mat_vidro.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_vidro.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat_vidro.albedo_color = Color(0.76, 0.89, 0.92, 0.34)
	mat_vidro.roughness = 0.14
	mat_vidro.metallic = 0.08
	mat_vidro.emission_enabled = true
	mat_vidro.emission = Color("ffd27d")
	mat_vidro.emission_energy_multiplier = 0.45 if not longe else 0.75
	var m := MeshInstance3D.new()
	m.name = "VidroFarol"
	m.mesh = st.commit()
	m.material_override = mat_vidro
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(m)
	return m
