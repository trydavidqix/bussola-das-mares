extends "res://world/dad_workshop/build_uv.gd"
## As duas pistas da forja: a bussola quebrada (agulha presa num so rumo) e o mapa com a faca e o brasao.

const SHADER_PISTAS: Shader = preload("res://story/clues.gdshader")
const SHADER_VIDRO: Shader = preload("res://story/compass_glass.gdshader")
const ORIGEM_MAPA: Vector3 = Vector3(2.18, 0.496, -2.62)
const ORIGEM_BUSSOLA: Vector3 = Vector3(-3.06, 0.0, 0.49)

const MAT_PERGAMINHO: float = 0.0
const MAT_ACO: float = 1.0
const MAT_LATAO: float = 2.0
const MAT_COURO: float = 3.0
const MAT_MOSTRADOR: float = 4.0
const MAT_TINTA: float = 5.0
const MAT_FERRO: float = 6.0

const ANG_MAPA: float = -0.12
const POS_FACA_RAIZ: Vector3 = Vector3(-0.15, 0.004, -0.03)
const MAPA_ESCALA_X: float = 0.9349
const MAPA_ESCALA_Z: float = 0.54
const MAPA_ESPESSURA: float = 0.0026

var mat_id: float = MAT_PERGAMINHO
var mat_seed: float = 0.0
var mat_ao: float = 1.0
var _uvs_face: Array[Vector2] = []
var _aos_face: PackedFloat32Array = PackedFloat32Array()


func _criar_material(origem_s: Vector3, faca_uv: Vector2 = Vector2(0.337, 0.478)) -> ShaderMaterial:
	var sm: ShaderMaterial = ShaderMaterial.new()
	sm.shader = SHADER_PISTAS
	sm.set_shader_parameter("fria", 1.0)
	sm.set_shader_parameter("origem_sala", origem_s)
	sm.set_shader_parameter("pos_faca_uv", faca_uv)
	return sm


func _criar_material_vidro(origem_s: Vector3) -> ShaderMaterial:
	var sm: ShaderMaterial = ShaderMaterial.new()
	sm.shader = SHADER_VIDRO
	sm.set_shader_parameter("fria", 1.0)
	sm.set_shader_parameter("origem_sala", origem_s)
	return sm


func face(pts: Array, c: Variant, guia: Vector3 = O) -> void:
	var j: int = v.size()
	super.face(pts, c, guia)
	var n_novos: int = v.size() - j
	if n_novos <= 0:
		return
	var usa_uv: bool = _uvs_face.size() == n_novos
	var usa_ao: bool = _aos_face.size() == n_novos
	var p0: Vector3 = pts[0] as Vector3
	var p1: Vector3 = pts[1] as Vector3
	var p2: Vector3 = pts[2] as Vector3
	var nl: Vector3 = ((p1 - p0).cross(p2 - p0)).abs()
	for i: int in n_novos:
		if usa_uv:
			uv1.append(_uvs_face[i])
		else:
			var q: Vector3 = pts[i] as Vector3
			if nl.y >= nl.x and nl.y >= nl.z:
				uv1.append(Vector2(q.x, q.z))
			elif nl.x >= nl.z:
				uv1.append(Vector2(q.z, q.y))
			else:
				uv1.append(Vector2(q.x, q.y))
		uv2.append(Vector2(mat_id, mat_seed))
		var ao_i: float = _aos_face[i] if usa_ao else mat_ao
		if ao_i < 0.999:
			var col_i: Color = col[j + i]
			col_i.a = ao_i
			col[j + i] = col_i


func bussola() -> Node3D:
	var era_redondo: bool = redondo
	var era_torto: float = torto
	redondo = false
	torto = 0.0
	var era_mat: Material = mat
	mat = _criar_material(ORIGEM_BUSSOLA)

	var n: Node3D = Node3D.new()
	n.name = "BussolaQuebrada"

	# --- 1. Caixa principal de latao gasto, mostrador, aro amassado, agulha e pino ---
	local(O, Basis(Y, 0.35) * Basis(Z, 0.1))
	_caixa_bussola()
	_aro_amassado_bussola()
	_ferragens_caixa_bussola()

	# Mostrador de papel/esmalte elevado com folga limpa (+12 mm acima do fundo interno).
	mat_id = MAT_MOSTRADOR
	mat_seed = 2.0
	mat_ao = 1.0
	_disco_polar(0.106, 0.139, "f6e6c2", 36, Y)

	# Agulha metalica esculpida torta (mesmo rumo) + pivo torneado + pino de ferro forjado.
	_agulha_e_pino_bussola()
	volta()

	# --- 2. Tampa solta ao lado com dobradica partida e gravacao simples ---
	_tampa_solta_bussola()

	# 1a chamada de desenho (opaca, com sombra).
	juntar(n, "Peca")

	# --- 3. Vidro rachado transparente (lente convexa quebrada) + 7 cacos pousados na laje ---
	mat = _criar_material_vidro(ORIGEM_BUSSOLA)
	local(O, Basis(Y, 0.35) * Basis(Z, 0.1))
	_vidro_lente_bussola()
	volta()
	_cacos_vidro_laje()

	# 2a chamada de desenho (vidro transparente, sem sombra opaca sobre o mostrador).
	juntar(n, "Vidro", 0.0, false)

	mat = era_mat
	redondo = era_redondo
	torto = era_torto
	return n


func _d_buraco_vidro(p: Vector2) -> float:
	# Recorte quebrado da lente entre o pino de ferro (+0.036, +0.054) e o amassado do aro (+0.125, +0.072).
	var d: Vector2 = p - Vector2(0.095, 0.095)
	var ang: float = atan2(d.y, d.x)
	var r_lim: float = 0.079 + 0.011 * sin(ang * 4.0 + 0.6) + 0.007 * cos(ang * 7.0 - 0.9)
	return d.length() - r_lim


func _projetar_buraco_vidro(p: Vector2, raio_max: float) -> Vector2:
	var c_imp: Vector2 = Vector2(0.095, 0.095)
	var d: Vector2 = p - c_imp
	var ang: float = atan2(d.y, d.x)
	var r_lim: float = 0.079 + 0.011 * sin(ang * 4.0 + 0.6) + 0.007 * cos(ang * 7.0 - 0.9)
	var q: Vector2 = c_imp + d.normalized() * r_lim if d.length_squared() > 1e-8 else c_imp + Vector2(-r_lim, 0.0)
	if q.length() > raio_max:
		q = q.normalized() * raio_max
	return q


func _pos_lente(p: Vector2, raio_max: float) -> Vector3:
	var rn: float = clampf(p.length() / raio_max, 0.0, 1.0)
	var y_s: float = 0.1275 + 0.0112 * (1.0 - rn * rn)
	return Vector3(p.x, y_s, p.y)


func _nrm_lente(p: Vector2, raio_max: float) -> Vector3:
	var k: float = 2.0 * 0.0112 / (raio_max * raio_max)
	return Vector3(p.x * k, 1.0, p.y * k).normalized()


func _vidro_lente_bussola() -> void:
	# Lente convexa de vidro (2.4 mm de espessura) com pedaco estilhacado faltando junto ao amassado e ao pino.
	var na: int = 36
	var nr: int = 7
	var raio: float = 0.144
	var esp: float = 0.0024
	var cols: int = na + 1
	var total: int = cols * (nr + 1)

	var pts2: PackedVector2Array = PackedVector2Array()
	var sup: PackedVector3Array = PackedVector3Array()
	var inf: PackedVector3Array = PackedVector3Array()
	var nrm: PackedVector3Array = PackedVector3Array()
	var cort: PackedByteArray = PackedByteArray()
	pts2.resize(total)
	sup.resize(total)
	inf.resize(total)
	nrm.resize(total)
	cort.resize(total)

	for ir: int in nr + 1:
		var r_cur: float = raio * float(ir) / float(nr)
		for ia: int in cols:
			var ang: float = TAU * float(ia % na) / float(na)
			var p2: Vector2 = Vector2(cos(ang) * r_cur, sin(ang) * r_cur)
			var idx: int = ir * cols + ia
			if _d_buraco_vidro(p2) < 0.0:
				cort[idx] = 1
				p2 = _projetar_buraco_vidro(p2, raio)
			else:
				cort[idx] = 0
			pts2[idx] = p2
			var ps: Vector3 = _pos_lente(p2, raio)
			var ns_v: Vector3 = _nrm_lente(p2, raio)
			sup[idx] = ps
			inf[idx] = ps - ns_v * esp
			nrm[idx] = ns_v

	var ativo: PackedByteArray = PackedByteArray()
	ativo.resize(na * nr)
	for ir: int in nr:
		for ia: int in na:
			var i00: int = ir * cols + ia
			var i10: int = i00 + 1
			var i11: int = i00 + cols + 1
			var i01: int = i00 + cols
			var c_sum: int = int(cort[i00]) + int(cort[i10]) + int(cort[i11]) + int(cort[i01])
			ativo[ir * na + ia] = 0 if c_sum == 4 else 1

	# 1. Face superior da lente (tipo = 0.0 em UV2.x -> transparencia, Fresnel, reflexo da janela e rachas).
	mat_id = 0.0
	mat_seed = 0.0
	mat_ao = 1.0
	for ir: int in nr:
		for ia: int in na:
			if ativo[ir * na + ia] == 0:
				continue
			var i00: int = ir * cols + ia
			var i10: int = i00 + 1
			var i11: int = i00 + cols + 1
			var i01: int = i00 + cols
			_tri_vidro(sup[i00], sup[i01], sup[i11], nrm[i00], nrm[i01], nrm[i11], pts2[i00] / raio, pts2[i01] / raio, pts2[i11] / raio)
			if ir > 0:
				_tri_vidro(sup[i00], sup[i11], sup[i10], nrm[i00], nrm[i11], nrm[i10], pts2[i00] / raio, pts2[i11] / raio, pts2[i10] / raio)

	# 2. Parede lateral brilhante de vidro partido ao longo da borda da quebra (tipo = 1.0).
	mat_id = 1.0
	mat_seed = 1.0
	for ir: int in nr:
		for ia: int in na:
			if ativo[ir * na + ia] == 0:
				continue
			var i00: int = ir * cols + ia
			var i10: int = i00 + 1
			var i11: int = i00 + cols + 1
			var i01: int = i00 + cols
			# Borda externa do buraco voltada para o proximo anel (ir + 1).
			if ir < nr - 1 and ativo[(ir + 1) * na + ia] == 0:
				_borda_vidro(sup[i01], sup[i11], inf[i11], inf[i01], pts2[i01] / raio, pts2[i11] / raio)
			# Borda interna voltada para anel anterior (ir - 1).
			if ir > 0 and ativo[(ir - 1) * na + ia] == 0:
				_borda_vidro(sup[i10], sup[i00], inf[i00], inf[i10], pts2[i10] / raio, pts2[i00] / raio)
			# Bordas laterais angulares adjacentes ao buraco.
			var ia_prev: int = (ia - 1 + na) % na
			if ativo[ir * na + ia_prev] == 0:
				_borda_vidro(sup[i00], sup[i01], inf[i01], inf[i00], pts2[i00] / raio, pts2[i01] / raio)
			var ia_next: int = (ia + 1) % na
			if ativo[ir * na + ia_next] == 0:
				_borda_vidro(sup[i11], sup[i10], inf[i10], inf[i11], pts2[i11] / raio, pts2[i10] / raio)

	_lisos = []
	_uvs_face.clear()
	mat_ao = 1.0


func _tri_vidro(a: Vector3, b: Vector3, c_p: Vector3, na_v: Vector3, nb_v: Vector3, nc_v: Vector3, uva: Vector2, uvb: Vector2, uvc: Vector2) -> void:
	if (b - a).cross(c_p - a).length_squared() < 1e-11:
		return
	var g: Vector3 = (na_v + nb_v + nc_v).normalized()
	_lisos = [na_v, nb_v, nc_v]
	_uvs_face = [uva, uvb, uvc]
	face([a, b, c_p], "ffffff", g)
	_lisos = []
	_uvs_face.clear()


func _borda_vidro(sa: Vector3, sb: Vector3, ib: Vector3, ia: Vector3, uva: Vector2, uvb: Vector2) -> void:
	if sa.distance_squared_to(sb) < 1e-9:
		return
	var n_b: Vector3 = (sb - sa).cross(ia - sa)
	if n_b.length_squared() < 1e-12:
		return
	_uvs_face = [uva, uvb, uvb, uva]
	face([sa, sb, ib, ia], "ffffff", n_b)
	_uvs_face.clear()


func _cacos_vidro_laje() -> void:
	# 7 cacos lapidados de vidro com espessura real (2.2..3.0 mm) pousados rentes a laje perto do amassado.
	var cacos: Array = [
		# [pos_x, pos_z, rot_y, esc, esp, forma] — todos fora da caixa (r >= 0.19) e dentro do envelope original (+-1 cm).
		[0.202, 0.100, 0.45, 1.10, 0.0028, [Vector2(-0.017, -0.010), Vector2(0.015, -0.013), Vector2(0.020, 0.008), Vector2(-0.004, 0.018)]],
		[0.226, 0.062, 1.85, 0.96, 0.0026, [Vector2(-0.015, -0.008), Vector2(0.017, -0.004), Vector2(0.006, 0.017)]],
		[0.178, 0.155, -0.75, 0.90, 0.0025, [Vector2(-0.014, -0.010), Vector2(0.015, -0.006), Vector2(0.011, 0.014), Vector2(-0.011, 0.010)]],
		[0.224, 0.138, 2.40, 0.84, 0.0024, [Vector2(-0.013, -0.006), Vector2(0.016, 0.000), Vector2(-0.002, 0.015)]],
		[0.210, 0.216, 0.95, 0.78, 0.0024, [Vector2(-0.012, -0.008), Vector2(0.014, -0.002), Vector2(0.004, 0.014)]],
		[0.196, 0.038, -1.50, 0.66, 0.0022, [Vector2(-0.010, -0.005), Vector2(0.013, -0.003), Vector2(0.002, 0.011)]],
		[0.152, 0.210, 3.10, 0.64, 0.0022, [Vector2(-0.011, -0.004), Vector2(0.012, -0.005), Vector2(0.005, 0.010)]],
	]
	for idx: int in cacos.size():
		var info: Array = cacos[idx] as Array
		var cx: float = float(info[0])
		var cz: float = float(info[1])
		var ang: float = float(info[2])
		var esc: float = float(info[3])
		var esp: float = float(info[4])
		var forma: Array = info[5] as Array
		local(Vector3(cx, 0.0018, cz), Basis(Y, ang) * Basis(X, 0.04 * sin(float(idx) * 2.1)) * Basis(Z, 0.04 * cos(float(idx) * 1.7)))
		var pts_b: Array[Vector3] = []
		var pts_t: Array[Vector3] = []
		for q_var: Variant in forma:
			var q: Vector2 = (q_var as Vector2) * esc
			pts_b.append(Vector3(q.x, 0.0, q.y))
			pts_t.append(Vector3(q.x * 0.94, esp, q.y * 0.94))
		# Face superior cristalina do caco (tipo = 2.0).
		mat_id = 2.0
		mat_seed = float(idx)
		face(pts_t, "ffffff", Y)
		# Bordas laterais chanfradas brilhantes (tipo = 3.0 -> se leem como arestas de vidro partido!).
		mat_id = 3.0
		var np: int = pts_b.size()
		for k: int in np:
			var kn: int = (k + 1) % np
			var p0: Vector3 = pts_b[k]
			var p1: Vector3 = pts_b[kn]
			var p2: Vector3 = pts_t[kn]
			var p3: Vector3 = pts_t[k]
			var g_out: Vector3 = Vector3(p0.x + p1.x, 0.0, p0.z + p1.z).normalized() + Y * 0.25
			face([p0, p1, p2, p3], "ffffff", g_out)
		volta()
	mat_ao = 1.0


func _caixa_bussola() -> void:
	# Corpo torneado de relojoaria (36 lados) com base sombreada, frisos escurecidos e copo interno.
	var lados: int = 36
	mat_id = MAT_LATAO
	mat_seed = 1.0
	# Perfil externo com base arredondada, cintura com 2 frisos/juntas escurecidas e ombro.
	var perf_ext: Array = [
		[0.012, 0.144, "784514", 0.45],
		[0.018, 0.155, "9d5c1e", 0.68],
		[0.032, 0.165, "c47f2d", 0.94],
		[0.044, 0.165, "c88430", 0.98],
		[0.049, 0.161, "703e12", 0.44], # junta/friso inferior escurecido
		[0.054, 0.164, "c98530", 0.96],
		[0.074, 0.162, "cc8933", 0.98],
		[0.080, 0.158, "6c3b11", 0.42], # junta/friso superior escurecido
		[0.086, 0.159, "d89638", 1.00],
		[0.104, 0.157, "d69336", 0.96],
		[0.114, 0.154, "bf7b28", 0.88],
	]
	_torno_perfil(perf_ext, lados, true, false)

	# Fundo interno rebaixado em y = 0.094 (12 mm abaixo do mostrador -> zero z-fighting!).
	mat_ao = 0.50
	_disco_polar(0.094, 0.142, "6b3b12", lados, Y)

	# Parede interna concava + anel chanfrado (chapter ring) abraçando o mostrador.
	var an_int: Array = [
		[0.094, 0.138, "5e3310", 0.42],
		[0.106, 0.138, "7c4918", 0.55],
		[0.118, 0.143, "c6862e", 0.88],
		[0.125, 0.146, "dda244", 0.96],
		[0.125, 0.153, "cc8c32", 0.90],
		[0.114, 0.154, "bf7b28", 0.82],
	]
	_faixa_interna(an_int, lados)
	mat_ao = 1.0


func _aro_amassado_bussola() -> void:
	# Aro (bezel) moldurado de 48 segmentos, aberto e amassado organicamente nos setores originais (i = 3, 4 -> a = 45..75 deg).
	# Em coordenadas (sin(a), cos(a)): 45 deg = 0.785 rad, 75 deg = 1.309 rad.
	var n_seg: int = 48
	var a_ini: float = 1.36 # logo apos o amassado (78 deg)
	var a_fim: float = TAU + 0.73 # ate logo antes do amassado (42 deg)
	mat_id = MAT_LATAO
	mat_seed = 3.0

	# Secao transversal chanfrada do aro (6 pontos fechados): [dr_radial, dy_vertical, cor, ao]
	var sec: Array = [
		[-0.011, -0.006, "854d18", 0.55],
		[-0.009,  0.006, "d99a3a", 0.92],
		[-0.002,  0.012, "f2b84c", 1.00],
		[ 0.007,  0.011, "ebae43", 0.98],
		[ 0.012,  0.002, "cf8d2f", 0.88],
		[ 0.009, -0.008, "8e531b", 0.62],
	]
	var n_p: int = sec.size()
	var aneis: Array = []
	var centros_an: Array[Vector3] = []
	for k: int in n_seg + 1:
		var t: float = float(k) / float(n_seg)
		var ang: float = lerpf(a_ini, a_fim, t)
		# Quanto perto esta de uma das duas pontas amassadas (t perto de 0 ou 1).
		var d_ponta: float = minf(t, 1.0 - t)
		var amassa: float = 1.0 - smoothstep(0.0, 0.13, d_ponta)
		var r_c: float = 0.150 - 0.013 * amassa * amassa
		var y_c: float = 0.123 - 0.0075 * amassa + 0.0014 * sin(ang * 3.0)
		var dx: float = sin(ang)
		var dz: float = cos(ang)
		var c_an: Vector3 = Vector3(dx * r_c, y_c, dz * r_c)
		centros_an.append(c_an)
		var an_pts: Array[Vector3] = []
		for j: int in n_p:
			var s_info: Array = sec[j] as Array
			var dr: float = float(s_info[0]) * (1.0 - 0.22 * amassa)
			var dy: float = float(s_info[1]) * (1.0 - 0.28 * amassa)
			an_pts.append(Vector3(dx * (r_c + dr), y_c + dy, dz * (r_c + dr)))
		aneis.append(an_pts)

	for k: int in n_seg:
		var a0: Array = aneis[k] as Array
		var a1: Array = aneis[k + 1] as Array
		var c_mid: Vector3 = (centros_an[k] + centros_an[k + 1]) * 0.5
		var t_mid: float = (float(k) + 0.5) / float(n_seg)
		var am_mid: float = 1.0 - smoothstep(0.0, 0.12, minf(t_mid, 1.0 - t_mid))
		for j: int in n_p:
			var jn: int = (j + 1) % n_p
			var s0: Array = sec[j] as Array
			var s1: Array = sec[jn] as Array
			var p00: Vector3 = a0[j] as Vector3
			var p10: Vector3 = a1[j] as Vector3
			var p11: Vector3 = a1[jn] as Vector3
			var p01: Vector3 = a0[jn] as Vector3
			var g_out: Vector3 = ((p00 + p10 + p11 + p01) * 0.25) - c_mid
			var ao_j: float = lerpf(float(s0[3]), float(s1[3]), 0.5) * (1.0 - 0.34 * am_mid)
			mat_ao = ao_j
			face([p00, p10, p11, p01], s0[2] as String, g_out)

	# Tampas das duas pontas amassadas do aro (escurecidas como metal dobrado/partido).
	mat_ao = 0.45
	var ini_pts: Array = aneis[0] as Array
	var fim_pts: Array = aneis[n_seg] as Array
	face(ini_pts, "6e3d12", Vector3(-cos(a_ini), 0.0, sin(a_ini)))
	face(fim_pts, "6e3d12", Vector3(cos(a_fim), 0.0, -sin(a_fim)))

	# Pequenos rebites/parafusos de fixacao do aro (longe da zona amassada).
	mat_ao = 0.92
	var angs_reb: PackedFloat32Array = PackedFloat32Array([2.25, 3.85, 5.45])
	for ar: float in angs_reb:
		var pr: Vector3 = Vector3(sin(ar) * 0.151, 0.135, cos(ar) * 0.151)
		bola(pr, Vector3(0.0065, 0.0032, 0.0065), "f4c566", 6)
	mat_ao = 1.0


func _ferragens_caixa_bussola() -> void:
	# Dobradica partida no lado -X (voltado para a tampa solta em 6h) — saliencia <= 8 mm!
	mat_id = MAT_LATAO
	mat_seed = 4.0
	for sz: float in [-1.0, 1.0]:
		mat_ao = 0.78
		local(Vector3(-0.163, 0.096, sz * 0.026), Basis(X, PI * 0.5))
		torno(O, [-0.011, 0.0095, 0.011, 0.0095], "b57224", 10)
		volta()
		# Sombra na junta da dobradica com a caixa.
		mat_ao = 0.45
		caixa(Vector3(-0.158, 0.096, sz * 0.026), Vector3(0.012, 0.016, 0.020), "6c3b11", 0.002)
	# Pino de ferro torto sobrando dentro de um lado da dobradica partida.
	mat_id = MAT_FERRO
	mat_seed = 4.5
	mat_ao = 0.85
	tubo(Vector3(-0.164, 0.096, -0.039), Vector3(-0.167, 0.099, 0.006), 0.0042, FERRO, 8)
	# Pequeno fecho/botao de abrir no lado Norte (+X), bem rente a caixa (saliencia <= 7 mm).
	mat_id = MAT_LATAO
	mat_seed = 4.8
	mat_ao = 0.85
	caixa(Vector3(0.162, 0.094, 0.0), Vector3(0.014, 0.018, 0.028), "d69538", 0.003)
	mat_ao = 0.48
	caixa(Vector3(0.166, 0.094, 0.0), Vector3(0.008, 0.005, 0.018), "693910", 0.001)
	mat_ao = 1.0


func _agulha_e_pino_bussola() -> void:
	# Agulha esculpida em perfil losangular 3D (y = 0.118..0.126, folga limpa de 12 mm sobre o mostrador).
	# Mantem o EXATO mesmo rumo original: ponta vermelha (+0.05, +0.10) com leve dobra, cauda branca (-0.045, -0.085).
	var y_mid: float = 0.120
	var y_top: float = 0.1255
	var y_bot: float = 0.1175

	# --- 1. Ponta vermelha torta (dobrada no meio junto ao pino que a trava!) ---
	mat_id = MAT_TINTA
	mat_seed = 5.0
	mat_ao = 1.0
	# Trecho 1: pivo (0, 0) ate o ponto de dobra (0.027, 0.050).
	_trecho_agulha(Vector2(0.0, 0.0), Vector2(0.027, 0.050), 0.0145, 0.0105, y_bot, y_mid, y_top, "df2a20", "a81a14")
	# Trecho 2: dobra (0.027, 0.050) ate ponta afiada (0.054, 0.105) (levemente mais inclinada para baixo).
	_trecho_agulha(Vector2(0.027, 0.050), Vector2(0.054, 0.105), 0.0105, 0.0006, y_bot - 0.0012, y_mid - 0.0015, y_top - 0.0022, "e63024", "aa1b14")

	# --- 2. Cauda branca/marfim (de (0, 0) ate (-0.046, -0.088)) ---
	_trecho_agulha(Vector2(0.0, 0.0), Vector2(-0.046, -0.088), 0.0135, 0.0012, y_bot - 0.0008, y_mid - 0.0010, y_top - 0.0018, "f6f1e6", "cbc3b2")

	# --- 3. Cupula central de pivo em latao torneado ---
	mat_id = MAT_LATAO
	mat_seed = 5.5
	mat_ao = 0.72
	torno(Y * 0.107, [0.0, 0.014, 0.010, 0.015], "8b521a", 14)
	mat_ao = 1.0
	torno(Y * 0.118, [0.0, 0.0185, 0.003, 0.0190, 0.008, 0.0155, 0.012, 0.0090, 0.014, 0.0032], "f0b84e", 16)
	# Pequena fenda escura no topo do parafuso do pivo.
	mat_id = MAT_FERRO
	mat_ao = 0.55
	caixa(Vector3(0.0, 0.1322, 0.0), Vector3(0.011, 0.0018, 0.0024), "353240", 0.0004)

	# --- 4. Pino de ferro forjado torto prendendo/travando a agulha ---
	mat_id = MAT_FERRO
	mat_seed = 5.8
	var p_base: Vector3 = Vector3(0.030, 0.105, 0.045)
	var p_meio: Vector3 = Vector3(0.035, 0.134, 0.052)
	var p_topo: Vector3 = Vector3(0.042, 0.156, 0.062)
	mat_ao = 0.65
	tubo(p_base, p_meio, 0.0052, "3e3c4c", 8, 0.0046)
	mat_ao = 0.95
	tubo(p_meio, p_topo, 0.0046, "525163", 8, 0.0042)
	# Cabeca forjada achatada no topo do pino.
	local(p_topo, eixo(p_topo - p_meio))
	torno(O, [-0.001, 0.0050, 0.002, 0.0095, 0.0055, 0.0090, 0.0075, 0.0050], "5c5b6e", 8)
	volta()
	mat_ao = 1.0


func _trecho_agulha(a: Vector2, b: Vector2, la: float, lb: float, y_bot: float, y_mid: float, y_top: float, c_claro: String, c_escuro: String) -> void:
	var d: Vector2 = (b - a)
	if d.length_squared() < 1e-8:
		return
	var perp: Vector2 = Vector2(-d.y, d.x).normalized()
	var a_c_top: Vector3 = Vector3(a.x, y_top, a.y)
	var b_c_top: Vector3 = Vector3(b.x, y_top, b.y)
	var a_c_bot: Vector3 = Vector3(a.x, y_bot, a.y)
	var b_c_bot: Vector3 = Vector3(b.x, y_bot, b.y)
	var a_e: Vector3 = Vector3(a.x - perp.x * la, y_mid, a.y - perp.y * la)
	var a_d: Vector3 = Vector3(a.x + perp.x * la, y_mid, a.y + perp.y * la)
	var b_e: Vector3 = Vector3(b.x - perp.x * lb, y_mid, b.y - perp.y * lb)
	var b_d: Vector3 = Vector3(b.x + perp.x * lb, y_mid, b.y + perp.y * lb)

	# Duas facetas superiores (esquerda iluminada, direita sombreada) dando relevo metalico a agulha!
	mat_ao = 1.0
	face([a_c_top, b_c_top, b_e, a_e], c_claro, Vector3(-perp.x * 0.4, 0.92, -perp.y * 0.4))
	mat_ao = 0.88
	face([a_c_top, a_d, b_d, b_c_top], c_escuro, Vector3(perp.x * 0.4, 0.92, perp.y * 0.4))
	# Duas facetas inferiores sombreadas.
	mat_ao = 0.55
	face([a_c_bot, a_e, b_e, b_c_bot], c_escuro, -Y)
	face([a_c_bot, b_c_bot, b_d, a_d], c_escuro, -Y)
	mat_ao = 1.0


func _tampa_solta_bussola() -> void:
	# Tampa solta na posicao e tamanho exatos originais (r = 0.150), com borda moldurada,
	# face gravada em baixo-relevo e a outra metade da dobradica partida voltada para a caixa!
	var lados: int = 36
	local(Vector3(-0.27, 0.012, 0.1), Basis(Y, 0.7) * Basis(X, 0.12))

	mat_id = MAT_LATAO
	mat_seed = 6.0
	# Parede externa moldurada com friso escuro na junta.
	var perf_t: Array = [
		[0.000, 0.145, "7c4916", 0.45],
		[0.005, 0.151, "c4812d", 0.82],
		[0.013, 0.152, "da993a", 0.96],
		[0.017, 0.149, "734214", 0.48], # friso/junta de encaixe
		[0.022, 0.150, "ebb047", 1.00],
		[0.025, 0.146, "e4a53d", 0.96],
	]
	_torno_perfil(perf_t, lados, true, false)

	# Degrau interno da borda da tampa descendo ate a placa gravada (y = 0.019).
	var an_t: Array = [
		[0.019, 0.130, "87511b", 0.52],
		[0.024, 0.136, "c98830", 0.86],
		[0.025, 0.146, "e4a53d", 0.96],
	]
	_faixa_interna(an_t, lados)

	# Placa central da tampa com gravacao simples a buril (mat_seed = 10.0 ativa gravacao no shader!).
	mat_id = MAT_LATAO
	mat_seed = 10.0
	mat_ao = 0.94
	_disco_polar(0.019, 0.131, "c78531", lados, Y)

	# Metade partida da dobradica na borda voltada para a caixa (+20 deg de +X para +Z).
	mat_id = MAT_LATAO
	mat_seed = 6.5
	local(O, -0.34)
	mat_ao = 0.78
	local(Vector3(0.154, 0.014, 0.0), Basis(X, PI * 0.5))
	torno(O, [-0.014, 0.0085, 0.014, 0.0085], "bd7928", 10)
	volta()
	mat_ao = 0.45
	caixa(Vector3(0.148, 0.014, 0.0), Vector3(0.012, 0.014, 0.026), "6b3b12", 0.002)
	# Pontinha rasgada de metal partido no lado da dobradica.
	mat_id = MAT_FERRO
	mat_ao = 0.65
	tubo(Vector3(0.154, 0.014, -0.014), Vector3(0.158, 0.017, -0.024), 0.0036, FERRO, 6)
	volta()

	mat_ao = 1.0
	volta()


func _torno_perfil(perf: Array, lados: int, tampa_base: bool, tampa_topo: bool) -> void:
	var aneis: Array = []
	for p_var: Variant in perf:
		var p_info: Array = p_var as Array
		var y_a: float = float(p_info[0])
		var r_a: float = float(p_info[1])
		var an: Array[Vector3] = []
		for i: int in lados:
			var u: float = TAU * float(i) / float(lados)
			an.append(Vector3(cos(u) * r_a, y_a, sin(u) * r_a))
		aneis.append(an)
	for k: int in perf.size() - 1:
		var p0: Array = perf[k] as Array
		var p1: Array = perf[k + 1] as Array
		var a0: Array = aneis[k] as Array
		var a1: Array = aneis[k + 1] as Array
		var ao0: float = float(p0[3])
		var ao1: float = float(p1[3])
		var c_seg: String = p1[2] as String
		for i: int in lados:
			var j: int = (i + 1) % lados
			var v00: Vector3 = a0[i] as Vector3
			var v10: Vector3 = a0[j] as Vector3
			var v11: Vector3 = a1[j] as Vector3
			var v01: Vector3 = a1[i] as Vector3
			var g_out: Vector3 = Vector3(v00.x + v10.x, 0.0, v00.z + v10.z)
			var n0: Vector3 = Vector3(v00.x, 0.0, v00.z).normalized()
			var n1: Vector3 = Vector3(v10.x, 0.0, v10.z).normalized()
			_lisos = [n0, n1, n1, n0]
			_aos_face = PackedFloat32Array([ao0, ao0, ao1, ao1])
			face([v00, v10, v11, v01], c_seg, g_out)
	_lisos = []
	_aos_face = PackedFloat32Array()
	if tampa_base:
		var pb: Array = perf[0] as Array
		mat_ao = float(pb[3])
		_disco_polar(float(pb[0]), float(pb[1]), pb[2] as String, lados, -Y)
	if tampa_topo:
		var pt: Array = perf[perf.size() - 1] as Array
		mat_ao = float(pt[3])
		_disco_polar(float(pt[0]), float(pt[1]), pt[2] as String, lados, Y)
	mat_ao = 1.0


func _faixa_interna(perf: Array, lados: int) -> void:
	var aneis: Array = []
	for p_var: Variant in perf:
		var p_info: Array = p_var as Array
		var y_a: float = float(p_info[0])
		var r_a: float = float(p_info[1])
		var an: Array[Vector3] = []
		for i: int in lados:
			var u: float = TAU * float(i) / float(lados)
			an.append(Vector3(cos(u) * r_a, y_a, sin(u) * r_a))
		aneis.append(an)
	for k: int in perf.size() - 1:
		var p0: Array = perf[k] as Array
		var p1: Array = perf[k + 1] as Array
		var a0: Array = aneis[k] as Array
		var a1: Array = aneis[k + 1] as Array
		var ao0: float = float(p0[3])
		var ao1: float = float(p1[3])
		var c_seg: String = p1[2] as String
		var dy: float = float(p1[0]) - float(p0[0])
		var dr: float = float(p1[1]) - float(p0[1])
		for i: int in lados:
			var j: int = (i + 1) % lados
			var v00: Vector3 = a0[i] as Vector3
			var v10: Vector3 = a0[j] as Vector3
			var v11: Vector3 = a1[j] as Vector3
			var v01: Vector3 = a1[i] as Vector3
			var rad: Vector3 = Vector3(v00.x + v10.x, 0.0, v00.z + v10.z).normalized()
			# Normal apontando para dentro/cima do copo.
			var guia_in: Vector3 = (-rad * dy + Y * dr).normalized()
			if guia_in.length_squared() < 1e-6:
				guia_in = Y
			_aos_face = PackedFloat32Array([ao0, ao0, ao1, ao1])
			face([v00, v10, v11, v01], c_seg, guia_in)
	_aos_face = PackedFloat32Array()
	mat_ao = 1.0


func _disco_polar(y_topo: float, raio: float, c: String, lados: int, dir_n: Vector3) -> void:
	var centro: Vector3 = Vector3(0.0, y_topo, 0.0)
	for i: int in lados:
		var a0: float = TAU * float(i) / float(lados)
		var a1: float = TAU * float(i + 1) / float(lados)
		var p0: Vector3 = Vector3(cos(a0) * raio, y_topo, sin(a0) * raio)
		var p1: Vector3 = Vector3(cos(a1) * raio, y_topo, sin(a1) * raio)
		if dir_n.y >= 0.0:
			_uvs_face = [Vector2.ZERO, Vector2(cos(a1), sin(a1)), Vector2(cos(a0), sin(a0))]
			face([centro, p1, p0], c, dir_n)
		else:
			_uvs_face = [Vector2.ZERO, Vector2(cos(a0), sin(a0)), Vector2(cos(a1), sin(a1))]
			face([centro, p0, p1], c, dir_n)
	_uvs_face.clear()


func mapa() -> Node3D:
	var era_redondo: bool = redondo
	var era_torto: float = torto
	redondo = false
	torto = 0.0

	var p_faca_folha: Vector3 = Basis(Y, -ANG_MAPA) * Vector3(POS_FACA_RAIZ.x, 0.0, POS_FACA_RAIZ.z)
	var faca_uv: Vector2 = Vector2(
		p_faca_folha.x / MAPA_ESCALA_X + 0.5,
		p_faca_folha.z / MAPA_ESCALA_Z + 0.5
	)

	var era_mat: Material = mat
	mat = _criar_material(ORIGEM_MAPA, faca_uv)

	var n: Node3D = Node3D.new()
	n.name = "MapaDoBrasao"

	# Pergaminho fino e esculpido assentado na bancada (base minima em y = 0.001).
	local(O, ANG_MAPA)
	_pergaminho_mapa(faca_uv)
	_rasgo_faca(Vector2(p_faca_folha.x, p_faca_folha.z), faca_uv)
	volta()

	# Faca forjada cravada no reino (lamina com fio/dorso, guarda/pomo de latao, couro enrolado).
	_faca_mapa()

	juntar(n, "Peca")
	mat = era_mat
	redondo = era_redondo
	torto = era_torto
	return n


func _d_canto_queimado(uv: Vector2) -> float:
	var qc: Vector2 = Vector2((uv.x - 1.03) * 1.12, (uv.y + 0.06) * 0.92)
	var ang_q: float = atan2(qc.y, qc.x)
	var r_q: float = qc.length()
	var r_cut: float = 0.225 + 0.024 * sin(ang_q * 5.0 + 0.8) + 0.014 * cos(ang_q * 9.0 - 1.2) + 0.008 * sin(ang_q * 15.0 + 2.1)
	return r_q - r_cut


func _projetar_borda_queimada(uv: Vector2) -> Vector2:
	var qc: Vector2 = Vector2((uv.x - 1.03) * 1.12, (uv.y + 0.06) * 0.92)
	var ang_q: float = atan2(qc.y, qc.x)
	var r_q: float = maxf(qc.length(), 0.0001)
	var r_cut: float = 0.225 + 0.024 * sin(ang_q * 5.0 + 0.8) + 0.014 * cos(ang_q * 9.0 - 1.2) + 0.008 * sin(ang_q * 15.0 + 2.1)
	var qc_n: Vector2 = qc * (r_cut / r_q)
	return Vector2(
		clampf(1.03 + qc_n.x / 1.12, 0.0, 1.0),
		clampf(-0.06 + qc_n.y / 0.92, 0.0, 1.0)
	)


func _pos_pergaminho(uv: Vector2, faca_uv: Vector2) -> Vector3:
	var u: float = uv.x
	var v_c: float = uv.y

	# Irregularidade suave nas margens gastas do pergaminho.
	var bordo_u: float = 1.0 - smoothstep(0.0, 0.09, minf(u, 1.0 - u))
	var bordo_v: float = 1.0 - smoothstep(0.0, 0.11, minf(v_c, 1.0 - v_c))
	var dx_gasto: float = bordo_u * (0.0032 * sin(v_c * 23.0 + 0.7) + 0.0018 * cos(v_c * 47.0 - 1.3))
	var dz_gasto: float = bordo_v * (0.0036 * sin(u * 29.0 + 1.1) + 0.0020 * cos(u * 53.0 + 0.4))

	var z: float = (v_c - 0.5) * MAPA_ESCALA_Z + dz_gasto
	var x: float = 0.0
	var y_curl: float = 0.0

	# Corpo aberto u in [0.07, 0.93] + pontas enroladas expressivas mantendo largura externa ~0.84 m.
	if u < 0.07:
		var t_e: float = (0.07 - u) / 0.07
		var r_e: float = 0.0182 + 0.0016 * sin(v_c * 5.6 + 0.5)
		var ang_e: float = t_e * 2.78
		x = -0.402 - r_e * sin(ang_e) + dx_gasto * 0.5
		y_curl = r_e * (1.0 - cos(ang_e))
	elif u > 0.93:
		var t_d: float = (u - 0.93) / 0.07
		var k_q: float = smoothstep(0.15, 0.36, v_c)
		var r_d: float = 0.0164 + 0.0014 * cos(v_c * 6.2 - 0.3)
		var ang_d: float = t_d * lerpf(0.82, 2.55, k_q)
		x = 0.402 + r_d * sin(ang_d) + dx_gasto * 0.5
		y_curl = r_d * (1.0 - cos(ang_d))
	else:
		x = (u - 0.5) * MAPA_ESCALA_X

	# Altura base acima da bancada (y_inf >= 0.0010, nunca afunda nem flutua).
	var y: float = 0.0036 + y_curl

	# Ondulacao organica de pergaminho velho (sempre >= 0).
	var ond: float = 0.5 + 0.5 * sin(u * 9.4 + v_c * 3.8 + 0.4) * cos(v_c * 7.2 - u * 2.9)
	y += 0.0022 * ond * (1.0 - bordo_u * 0.7)

	# Vincos de dobra reais em 3D (u = 0.35, u = 0.67, v = 0.50).
	y += 0.0022 * exp(-absf(u - 0.35) / 0.016)
	y += 0.0020 * exp(-absf(u - 0.67) / 0.016)
	y += 0.0024 * exp(-absf(v_c - 0.50) / 0.020)

	# Margens superior e inferior ligeiramente levantadas nas pontas.
	var bv: float = clampf((absf(v_c - 0.5) - 0.35) / 0.15, 0.0, 1.0)
	y += bv * bv * (0.0042 + 0.0028 * sin(u * 8.4 + 0.7))

	# Canto superior direito queimado enruga e levanta levemente pelo calor.
	var db: float = maxf(_d_canto_queimado(uv), 0.0)
	y += 0.0112 * exp(-db / 0.088) * smoothstep(0.55, 0.85, u) * smoothstep(0.45, 0.12, v_c)

	# Sutil relevo fisico sob o brasao pintado.
	var q_m: Vector2 = Vector2((u - 0.5) * MAPA_ESCALA_X, (v_c - 0.5) * MAPA_ESCALA_Z)
	var d_br: float = (q_m - Vector2(0.275, 0.06)).length()
	y += 0.0011 * (1.0 - smoothstep(0.075, 0.115, d_br))

	# Pequeno repuxo do papel ao redor da ponta da faca cravada.
	var d_fc: Vector2 = Vector2((u - faca_uv.x) * MAPA_ESCALA_X, (v_c - faca_uv.y) * MAPA_ESCALA_Z)
	y += 0.0028 * exp(-d_fc.length_squared() / 0.00055)

	return Vector3(x, y, z)


func _normal_pergaminho(uv: Vector2, faca_uv: Vector2) -> Vector3:
	var du: float = 0.004
	var dv: float = 0.004
	var u0: float = clampf(uv.x - du, 0.0, 1.0)
	var u1: float = clampf(uv.x + du, 0.0, 1.0)
	var v0: float = clampf(uv.y - dv, 0.0, 1.0)
	var v1: float = clampf(uv.y + dv, 0.0, 1.0)
	var pu: Vector3 = _pos_pergaminho(Vector2(u1, uv.y), faca_uv) - _pos_pergaminho(Vector2(u0, uv.y), faca_uv)
	var pv: Vector3 = _pos_pergaminho(Vector2(uv.x, v1), faca_uv) - _pos_pergaminho(Vector2(uv.x, v0), faca_uv)
	var n_v: Vector3 = pv.cross(pu)
	if n_v.length_squared() < 1e-12:
		return Y
	return n_v.normalized()


func _pergaminho_mapa(faca_uv: Vector2) -> void:
	var nx: int = 44
	var nz: int = 30
	var cols: int = nx + 1
	var total_v: int = cols * (nz + 1)

	var uvs: PackedVector2Array = PackedVector2Array()
	var sup: PackedVector3Array = PackedVector3Array()
	var inf: PackedVector3Array = PackedVector3Array()
	var nrm: PackedVector3Array = PackedVector3Array()
	var cortado: PackedByteArray = PackedByteArray()
	uvs.resize(total_v)
	sup.resize(total_v)
	inf.resize(total_v)
	nrm.resize(total_v)
	cortado.resize(total_v)

	for iz: int in nz + 1:
		var v_base: float = float(iz) / float(nz)
		for ix: int in nx + 1:
			var u_base: float = float(ix) / float(nx)
			var idx: int = iz * cols + ix
			var uv_p: Vector2 = Vector2(u_base, v_base)
			if _d_canto_queimado(uv_p) < 0.0:
				cortado[idx] = 1
				uv_p = _projetar_borda_queimada(uv_p)
			else:
				cortado[idx] = 0
			uvs[idx] = uv_p
			var ps: Vector3 = _pos_pergaminho(uv_p, faca_uv)
			var ns_v: Vector3 = _normal_pergaminho(uv_p, faca_uv)
			var pi: Vector3 = ps - ns_v * MAPA_ESPESSURA
			if uv_p.x >= 0.07 and uv_p.x <= 0.93:
				pi.y = maxf(pi.y, 0.0006)
			sup[idx] = ps
			inf[idx] = pi
			nrm[idx] = ns_v

	# Determina quais celulas da grade permanecem (nao foram totalmente comidas pelo fogo).
	var ativo: PackedByteArray = PackedByteArray()
	ativo.resize(nx * nz)
	for iz: int in nz:
		for ix: int in nx:
			var i00: int = iz * cols + ix
			var i10: int = i00 + 1
			var i11: int = i00 + cols + 1
			var i01: int = i00 + cols
			var c_sum: int = int(cortado[i00]) + int(cortado[i10]) + int(cortado[i11]) + int(cortado[i01])
			ativo[iz * nx + ix] = 0 if c_sum == 4 else 1

	mat_id = MAT_PERGAMINHO
	mat_ao = 1.0

	# 1. Face superior (frente cartografica, mat_seed = 0.0).
	mat_seed = 0.0
	for iz: int in nz:
		for ix: int in nx:
			if ativo[iz * nx + ix] == 0:
				continue
			var i00: int = iz * cols + ix
			var i10: int = i00 + 1
			var i11: int = i00 + cols + 1
			var i01: int = i00 + cols
			_tri_pergaminho(sup[i00], sup[i10], sup[i11], nrm[i00], nrm[i10], nrm[i11], uvs[i00], uvs[i10], uvs[i11], 1.0)
			_tri_pergaminho(sup[i00], sup[i11], sup[i01], nrm[i00], nrm[i11], nrm[i01], uvs[i00], uvs[i11], uvs[i01], 1.0)

	# 2. Face inferior (verso escurecido sob os cantos enrolados, mat_seed = 1.0).
	mat_seed = 1.0
	for iz: int in nz:
		for ix: int in nx:
			if ativo[iz * nx + ix] == 0:
				continue
			var i00: int = iz * cols + ix
			var i10: int = i00 + 1
			var i11: int = i00 + cols + 1
			var i01: int = i00 + cols
			_tri_pergaminho(inf[i00], inf[i11], inf[i10], -nrm[i00], -nrm[i11], -nrm[i10], uvs[i00], uvs[i11], uvs[i10], 0.48)
			_tri_pergaminho(inf[i00], inf[i01], inf[i11], -nrm[i00], -nrm[i01], -nrm[i11], uvs[i00], uvs[i01], uvs[i11], 0.48)

	# 3. Borda lateral fechada em todo o contorno (incluindo o arco irregular queimado, mat_seed = 2.0).
	mat_seed = 2.0
	mat_ao = 0.72
	for iz: int in nz:
		for ix: int in nx:
			if ativo[iz * nx + ix] == 0:
				continue
			var i00: int = iz * cols + ix
			var i10: int = i00 + 1
			var i11: int = i00 + cols + 1
			var i01: int = i00 + cols
			# Topo (-Z)
			if iz == 0 or ativo[(iz - 1) * nx + ix] == 0:
				_quad_borda(sup[i00], sup[i10], inf[i10], inf[i00], uvs[i00], uvs[i10], -Z)
			# Base (+Z)
			if iz == nz - 1 or ativo[(iz + 1) * nx + ix] == 0:
				_quad_borda(sup[i11], sup[i01], inf[i01], inf[i11], uvs[i11], uvs[i01], Z)
			# Esquerda (-X)
			if ix == 0 or ativo[iz * nx + (ix - 1)] == 0:
				_quad_borda(sup[i01], sup[i00], inf[i00], inf[i01], uvs[i01], uvs[i00], -X)
			# Direita (+X)
			if ix == nx - 1 or ativo[iz * nx + (ix + 1)] == 0:
				_quad_borda(sup[i10], sup[i11], inf[i11], inf[i10], uvs[i10], uvs[i11], X)

	_lisos = []
	_uvs_face.clear()
	_aos_face.clear()
	mat_ao = 1.0


func _tri_pergaminho(a: Vector3, b: Vector3, c_p: Vector3, na: Vector3, nb: Vector3, nc: Vector3, uva: Vector2, uvb: Vector2, uvc: Vector2, ao: float) -> void:
	var cr: Vector3 = (b - a).cross(c_p - a)
	if cr.length_squared() < 1e-12:
		return
	var guia: Vector3 = (na + nb + nc).normalized()
	_lisos = [na, nb, nc]
	_uvs_face = [uva, uvb, uvc]
	mat_ao = ao
	face([a, b, c_p], "ffffff", guia)
	_lisos = []
	_uvs_face.clear()


func _quad_borda(sa: Vector3, sb: Vector3, ib: Vector3, ia: Vector3, uva: Vector2, uvb: Vector2, _guia_fb: Vector3) -> void:
	if sa.distance_squared_to(sb) < 1e-9:
		return
	var n_b: Vector3 = (sb - sa).cross(ia - sa)
	if n_b.length_squared() < 1e-12:
		return
	_uvs_face = [uva, uvb, uvb, uva]
	face([sa, sb, ib, ia], "ffffff", n_b)
	_uvs_face.clear()


func _rasgo_faca(p_folha: Vector2, faca_uv: Vector2) -> void:
	# 6 abas curvadas de pergaminho rasgado abracando a fenda da lamina cravada (2 segmentos).
	var p_base: Vector3 = _pos_pergaminho(faca_uv, faca_uv)
	mat_id = MAT_PERGAMINHO
	mat_seed = 2.0
	var angs: PackedFloat32Array = PackedFloat32Array([0.12, 1.08, 2.02, 3.16, 4.22, 5.20])
	var comps: PackedFloat32Array = PackedFloat32Array([0.020, 0.022, 0.019, 0.022, 0.018, 0.020])
	var alts: PackedFloat32Array = PackedFloat32Array([0.011, 0.015, 0.013, 0.012, 0.014, 0.011])
	for i: int in 6:
		var a: float = angs[i]
		var dx: float = cos(a)
		var dz: float = sin(a)
		var px: float = -dz * 0.0068
		var pz: float = dx * 0.0068
		var bx_in: float = dx * 0.0135
		var bz_in: float = dz * 0.0052
		var bx_mid: float = bx_in + dx * comps[i] * 0.52
		var bz_mid: float = bz_in + dz * comps[i] * 0.52
		var bx_out: float = bx_in + dx * comps[i]
		var bz_out: float = bz_in + dz * comps[i]
		var b0: Vector3 = Vector3(p_folha.x + bx_in - px, p_base.y - 0.0008, p_folha.y + bz_in - pz)
		var b1: Vector3 = Vector3(p_folha.x + bx_in + px, p_base.y - 0.0008, p_folha.y + bz_in + pz)
		var m0: Vector3 = Vector3(p_folha.x + bx_mid - px * 0.72, p_base.y + alts[i] * 0.78, p_folha.y + bz_mid - pz * 0.72)
		var m1: Vector3 = Vector3(p_folha.x + bx_mid + px * 0.72, p_base.y + alts[i] * 0.78, p_folha.y + bz_mid + pz * 0.72)
		var ponta: Vector3 = Vector3(p_folha.x + bx_out, p_base.y + alts[i] * 0.92, p_folha.y + bz_out)
		var n1: Vector3 = ((b1 - b0).cross(m0 - b0)).normalized()
		if n1.y < 0.0:
			n1 = -n1
		var n2: Vector3 = ((m1 - m0).cross(ponta - m0)).normalized()
		if n2.y < 0.0:
			n2 = -n2
		# Face interna (fibra de pergaminho rasgado integrada ao tom da ilha).
		_uvs_face = [faca_uv, faca_uv, faca_uv, faca_uv]
		mat_ao = 0.78
		face([b0, b1, m1, m0], "ffffff", n1)
		_uvs_face = [faca_uv, faca_uv, faca_uv]
		face([m0, m1, ponta], "ffffff", n2)
		# Face externa (sombreada pelo rasgo).
		_uvs_face = [faca_uv, faca_uv, faca_uv, faca_uv]
		mat_ao = 0.52
		face([b1, b0, m0 - n1 * 0.0014, m1 - n1 * 0.0014], "ffffff", -n1)
		_uvs_face = [faca_uv, faca_uv, faca_uv]
		face([m1 - n1 * 0.0014, m0 - n1 * 0.0014, ponta - n2 * 0.0012], "ffffff", -n2)
		_uvs_face.clear()
	mat_ao = 1.0


func _faca_mapa() -> void:
	# Faca de ferreiro forjada cravada no mapa: lamina com fio polido (-X), flanco forjado,
	# dorso escurecido (+X) e ricasso; guarda de latao em S; cabo oval com couro enrolado em
	# espiral 3D e virolas de latao; pomo torneado de latao com rebite da espiga.
	local(POS_FACA_RAIZ, Basis(Z, 0.26) * Basis(X, -0.2))

	# --- 1. Lamina forjada (y = -0.014 ate 0.172) ---
	# [y, x_fio (-X, voltado para a luz da janela), x_bisel, x_dorso (+X), e_centro, e_dorso]
	var perf: Array = [
		[-0.014, -0.0010,  0.0000,  0.0010, 0.0008, 0.0005],
		[ 0.004, -0.0125, -0.0030,  0.0110, 0.0044, 0.0026],
		[ 0.028, -0.0165, -0.0052,  0.0142, 0.0054, 0.0034],
		[ 0.062, -0.0185, -0.0062,  0.0155, 0.0058, 0.0038],
		[ 0.105, -0.0185, -0.0062,  0.0160, 0.0060, 0.0040],
		[ 0.142, -0.0175, -0.0052,  0.0160, 0.0062, 0.0042],
		[ 0.150, -0.0135, -0.0050,  0.0160, 0.0058, 0.0042],
		[ 0.172, -0.0145, -0.0050,  0.0155, 0.0062, 0.0048],
	]
	for k: int in perf.size() - 1:
		var a: Array = perf[k] as Array
		var b: Array = perf[k + 1] as Array
		var ya: float = float(a[0]); var yb: float = float(b[0])
		var xfa: float = float(a[1]); var xfb: float = float(b[1])
		var xba: float = float(a[2]); var xbb: float = float(b[2])
		var xda: float = float(a[3]); var xdb: float = float(b[3])
		var eca: float = float(a[4]); var ecb: float = float(b[4])
		var eda: float = float(a[5]); var edb: float = float(b[5])
		var e_ricasso: bool = k >= 6
		var ao_base: float = 0.62 if k == 0 else (0.72 if k == perf.size() - 2 else 1.0)

		var fa: Vector3 = Vector3(xfa, ya, 0.0)
		var fb: Vector3 = Vector3(xfb, yb, 0.0)
		var bfa: Vector3 = Vector3(xba, ya, eca)
		var bfb: Vector3 = Vector3(xbb, yb, ecb)
		var dfa: Vector3 = Vector3(xda, ya, eda)
		var dfb: Vector3 = Vector3(xdb, yb, edb)
		var bta: Vector3 = Vector3(xba, ya, -eca)
		var btb: Vector3 = Vector3(xbb, yb, -ecb)
		var dta: Vector3 = Vector3(xda, ya, -eda)
		var dtb: Vector3 = Vector3(xdb, yb, -edb)

		# Bisel do fio (frente +Z e verso -Z): aco polido brilhante (mat_seed = 2.0).
		mat_id = MAT_ACO
		mat_seed = 0.0 if e_ricasso else 2.0
		mat_ao = ao_base
		var c_fio_f: String = "647082" if e_ricasso else "d8e6f0"
		var c_fio_t: String = "525d6e" if e_ricasso else "b9cad8"
		face([fa, bfa, bfb, fb], c_fio_f, Vector3(-0.65, 0.0, 0.76))
		face([fb, btb, bta, fa], c_fio_t, Vector3(-0.65, 0.0, -0.76))

		# Flanco forjado principal (frente +Z e verso -Z): aco cinza-azulado forjado.
		mat_seed = 0.0
		var c_fl_f: String = "5a6578" if e_ricasso else "8292a8"
		var c_fl_t: String = "4a5466" if e_ricasso else "66758a"
		face([bfa, dfa, dfb, bfb], c_fl_f, Vector3(0.15, 0.0, 0.98))
		face([btb, dtb, dta, bta], c_fl_t, Vector3(0.15, 0.0, -0.98))

		# Dorso forjado escurecido (+X).
		mat_id = MAT_FERRO
		mat_seed = 1.0
		face([dfa, dta, dtb, dfb], "3d3e4f", X)

	# --- 2. Guarda de latao trabalhada (y = 0.168 ate 0.190) ---
	mat_id = MAT_LATAO
	mat_seed = 16.0
	mat_ao = 0.72
	# Colarinho central abracando o ricasso.
	local(Vector3(0.0, 0.168, 0.0), Basis.from_scale(Vector3(1.45, 1.0, 0.95)))
	torno(O, [0.0, 0.0155, 0.004, 0.0185, 0.016, 0.0188, 0.021, 0.0158], "c9842c", 14)
	volta()
	mat_ao = 1.0
	# Corpo central chanfrado da guarda com friso central.
	caixa(Vector3(0.0, 0.178, 0.0), Vector3(0.044, 0.017, 0.025), "e4a442", 0.004)
	# Braco esquerdo (-X, lado do fio, curvando levemente para baixo) + botao torneado.
	tubo(Vector3(-0.018, 0.178, 0.0), Vector3(-0.038, 0.174, 0.0), 0.0095, "dea03e", 10, 0.0076)
	tubo(Vector3(-0.038, 0.174, 0.0), Vector3(-0.052, 0.167, 0.0), 0.0076, "cf8d30", 10, 0.0064)
	bola(Vector3(-0.055, 0.165, 0.0), Vector3(0.0105, 0.0105, 0.0095), "f0b954", 10)
	# Braco direito (+X, lado do dorso, curvando levemente para cima) + botao torneado.
	tubo(Vector3(0.018, 0.178, 0.0), Vector3(0.038, 0.180, 0.0), 0.0095, "dea03e", 10, 0.0076)
	tubo(Vector3(0.038, 0.180, 0.0), Vector3(0.051, 0.185, 0.0), 0.0076, "cf8d30", 10, 0.0064)
	bola(Vector3(0.054, 0.186, 0.0), Vector3(0.0105, 0.0105, 0.0095), "f0b954", 10)
	# Rebite lateral decorativo no centro da guarda.
	for sz: float in [-1.0, 1.0]:
		bola(Vector3(0.0, 0.178, sz * 0.0128), Vector3(0.0045, 0.0045, 0.0025), "f5c96e", 6)

	# --- 3. Cabo oval ergonomico com virolas de latao e couro enrolado em espiral 3D ---
	# Virola inferior de latao junto a guarda.
	mat_id = MAT_LATAO
	mat_seed = 17.0
	mat_ao = 0.85
	local(Vector3(0.0, 0.186, 0.0), Basis.from_scale(Vector3(1.12, 1.0, 0.90)))
	torno(O, [0.0, 0.0168, 0.003, 0.0176, 0.009, 0.0164], "d29134", 14)
	volta()

	# Nucleo escuro do punho (aparece nos sulcos profundos entre as voltas do couro).
	mat_id = MAT_COURO
	mat_seed = 18.0
	mat_ao = 0.50
	local(Vector3(0.0, 0.192, 0.0), Basis.from_scale(Vector3(1.12, 1.0, 0.90)))
	torno(O, [0.0, 0.0145, 0.022, 0.0166, 0.045, 0.0176, 0.068, 0.0165, 0.090, 0.0146], "3b1912", 14)
	volta()

	# Tira de couro fosco enrolada em helice 3D continua (6.5 voltas, perfil abaulado).
	_couro_enrolado(0.193, 0.282, 6.5, 78)

	# Virola superior de latao antes do pomo.
	mat_id = MAT_LATAO
	mat_seed = 19.0
	mat_ao = 0.85
	local(Vector3(0.0, 0.280, 0.0), Basis.from_scale(Vector3(1.12, 1.0, 0.90)))
	torno(O, [0.0, 0.0162, 0.005, 0.0176, 0.009, 0.0158], "d29134", 14)
	volta()

	# --- 4. Pomo de latao torneado/facetado com rebite da espiga no topo ---
	mat_id = MAT_LATAO
	mat_seed = 20.0
	mat_ao = 1.0
	local(Vector3(0.0, 0.287, 0.0), Basis.from_scale(Vector3(1.06, 1.0, 0.94)))
	torno(O, [
		0.000, 0.0140,
		0.005, 0.0185,
		0.013, 0.0238,
		0.020, 0.0242,
		0.027, 0.0205,
		0.032, 0.0135,
		0.035, 0.0085,
	], "e4a442", 10)
	# Friso escurecido na cintura do pomo.
	mat_ao = 0.62
	torno(Y * 0.014, [0.0, 0.0243, 0.0035, 0.0243], "a6671f", 10)
	volta()
	# Botao de rebite da espiga em ferro/aco no topo do pomo.
	mat_id = MAT_FERRO
	mat_seed = 21.0
	mat_ao = 0.90
	torno(Y * 0.321, [0.0, 0.0082, 0.004, 0.0068, 0.007, 0.0030], "535568", 8)

	mat_ao = 1.0
	volta()


func _couro_enrolado(y0: float, y1: float, voltas: float, passos: int) -> void:
	mat_id = MAT_COURO
	mat_seed = 18.5
	var h_tira: float = (y1 - y0) / voltas
	var perf_dy: PackedFloat32Array = PackedFloat32Array([-0.46, -0.18, 0.18, 0.46])
	var perf_dr: PackedFloat32Array = PackedFloat32Array([0.0004, 0.0028, 0.0030, 0.0005])
	var perf_ao: PackedFloat32Array = PackedFloat32Array([0.52, 0.95, 1.00, 0.56])
	var perf_ny: PackedFloat32Array = PackedFloat32Array([-0.55, -0.18, 0.18, 0.55])
	var cores_tira: Array[String] = ["6b2a1b", "7d3422", "732e1e"]

	var ant_p: Array[Vector3] = []
	var ant_n: Array[Vector3] = []
	for k: int in passos + 1:
		var t: float = float(k) / float(passos)
		var ang: float = t * voltas * TAU
		var ca: float = cos(ang)
		var sa: float = sin(ang)
		var yc: float = lerpf(y0, y1, t)
		var r_base: float = 0.0145 + 0.0032 * sin(PI * t)
		var cur_p: Array[Vector3] = []
		var cur_n: Array[Vector3] = []
		var nr_xz: Vector3 = Vector3(ca / 1.12, 0.0, sa / 0.90).normalized()
		for j: int in 4:
			var r_j: float = r_base + perf_dr[j]
			var py: float = clampf(yc + perf_dy[j] * h_tira, y0 - 0.002, y1 + 0.002)
			cur_p.append(Vector3(ca * r_j * 1.12, py, sa * r_j * 0.90))
			cur_n.append((nr_xz + Vector3(0.0, perf_ny[j], 0.0)).normalized())
		if k > 0:
			var volta_idx: int = floori(t * voltas)
			var cor_v: String = cores_tira[volta_idx % cores_tira.size()]
			for j: int in 3:
				var p00: Vector3 = ant_p[j]
				var p10: Vector3 = cur_p[j]
				var p11: Vector3 = cur_p[j + 1]
				var p01: Vector3 = ant_p[j + 1]
				var n00: Vector3 = ant_n[j]
				var n10: Vector3 = cur_n[j]
				var n11: Vector3 = cur_n[j + 1]
				var n01: Vector3 = ant_n[j + 1]
				var guia_f: Vector3 = (n00 + n10 + n11 + n01).normalized()
				_lisos = [n00, n10, n11, n01]
				_aos_face = PackedFloat32Array([perf_ao[j], perf_ao[j], perf_ao[j + 1], perf_ao[j + 1]])
				face([p00, p10, p11, p01], cor_v, guia_f)
		ant_p = cur_p
		ant_n = cur_n
	_lisos = []
	_aos_face = PackedFloat32Array()
	mat_ao = 1.0
