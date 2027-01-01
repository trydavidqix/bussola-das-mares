extends "res://world/dad_workshop/build_uv.gd"
## Base de matéria e geometria tátil para `oficina_pai/`.
## Grava UV (alinhado ao grão local), UV2 (x = tipo de matéria, y = semente por peça)
## e COLOR.a (oclusão/fuligem local) via `_canais_extras`, sem criar chamadas de desenho extras.

const MAT_AUTO := -1.0
const MAT_CAL := 0.0
const MAT_MADEIRA := 1.0
const MAT_PEDRA := 2.0
const MAT_FERRO := 3.0
const MAT_OURO := 4.0
const MAT_COURO := 5.0
const MAT_BARRO := 6.0
const MAT_CARVAO := 7.0
const MAT_FORJADO := 8.0

const _CORES_CAL := [CAL, CAL2, "e4b587", "f1d4aa", "e9c79b"]
const _CORES_PEDRA := [
	"958176", "ad9281", "846f68", "72666b", "c1a590", "998376", "736571",
	"bb8b66", "ae7651", "c59065", "c9946f", "b38364", "aa7357",
	"917268", "6b4a40", "d5b18a", "533c36", "7d6f6a", "6f6266", "877879", "a8968a",
]
const _CORES_MADEIRA := [
	MEL, P, ESC, AZ, ANIL, "99512c", "a3402c", "b96636", "e69853",
	"a95627", "d59243", "e7af63", "d6964c", "d1934c", "294953", "d9a066",
]
const _CORES_FERRO := [
	FERRO, "56526a", "b3c2c7", "474153", "484455", "9b8790",
	"888395", "797381", "768597", "928994", "504757", "736770", "605764", "161927", "180f19",
	"565254", "5c5450", "9ea3aa", "202124", "333539", "494c51", "63676e", "7e838b", "8c9199", "9da2aa", "aeb3ba",
]
const _CORES_OURO := [
	OURO, "c97c37", "e79d52", "ffd37b", "c48331", "c58332", "d08c38", "f6c361", "ffc55b",
]
const _CORES_COURO := [
	"9d4730", "93412b", "a44c33", "96422c", "9f4931", "913f2a",
	"58251d", "4c1f18", "461d17", "46201a", "743020", "9c4630",
]
const _CORES_BARRO := [
	"c44d28", "db6031", "e2793c", "ce5526", "c74725", "ea793a",
	"692b20", "873621", "a85231", "93472e", "aa5533", "b55c37",
	"c56033", "c69271", "e6ac79", "b37d6e", "ad795b", "7a3428", "5c241b",
]
const _CORES_CARVAO := [
	"231f2d", "342d3b", "281f26", "474453", "301d24", "47212a",
	"76281d", "291e26", "372830", "4a464e", "261b21", "3a2328", "5e261c",
]

var mat_id: float = MAT_AUTO
var mat_seed: float = 0.0
var mat_ao: float = 1.0
var eixo_grao: int = 1
var auto_seed: bool = true
var forcar_pedra: bool = false
var _cor_para_mat := {}

func _seed_pos(q: Vector3) -> float:
	var h: float = fposmod(sin(q.dot(Vector3(17.13, 43.71, 29.37))) * 43758.5453, 1.0)
	return h * 64.0

func _classificar_string(s: String) -> float:
	if s in _CORES_CAL: return MAT_CAL
	if s in _CORES_PEDRA: return MAT_PEDRA
	if s in _CORES_MADEIRA: return MAT_MADEIRA
	if s in _CORES_FERRO: return MAT_FERRO
	if s in _CORES_OURO: return MAT_OURO
	if s in _CORES_COURO: return MAT_COURO
	if s in _CORES_BARRO: return MAT_BARRO
	if s in _CORES_CARVAO: return MAT_CARVAO
	return MAT_MADEIRA

func _mat_de_cor(c: Variant) -> float:
	if c is String:
		return _classificar_string(c as String)
	if c is Color:
		var col_c: Color = c
		var chave: int = col_c.to_rgba32()
		if _cor_para_mat.has(chave):
			return float(_cor_para_mat[chave])
	return MAT_MADEIRA

func variar(c: Variant, k: float) -> Color:
	var res: Color = super.variar(c, k)
	var id: float = mat_id if mat_id >= 0.0 else _mat_de_cor(c)
	_cor_para_mat[res.to_rgba32()] = id
	return res

func _e_pedra(c: Variant) -> bool:
	if forcar_pedra: return true
	return super._e_pedra(c)

func caixa(p: Vector3, t: Vector3, c: Variant, h := 0.0) -> void:
	var era_g: int = eixo_grao
	var era_s: float = mat_seed
	eixo_grao = t.max_axis_index()
	if auto_seed:
		mat_seed = _seed_pos(origem * p)
	super.caixa(p, t, c, h)
	eixo_grao = era_g
	mat_seed = era_s

func torno(p: Vector3, ar: Array, c: Variant, n := 10) -> void:
	var era_g: int = eixo_grao
	var era_s: float = mat_seed
	eixo_grao = 1
	if auto_seed:
		mat_seed = _seed_pos(origem * p)
	super.torno(p, ar, c, n)
	eixo_grao = era_g
	mat_seed = era_s

func face(pts: Array, c: Variant, guia := O) -> void:
	var j: int = v.size()
	super.face(pts, c, guia)
	var n_novos: int = v.size() - j
	if n_novos <= 0:
		return
	var p0: Vector3 = pts[0]
	var p1: Vector3 = pts[1]
	var p2: Vector3 = pts[2]
	var nl: Vector3 = ((p1 - p0).cross(p2 - p0)).abs()
	var g: int = clampi(eixo_grao, 0, 2)
	var a_ax: int = (g + 1) % 3
	var b_ax: int = (g + 2) % 3
	var topo: bool = nl[g] > maxf(nl[a_ax], nl[b_ax]) * 1.15
	var usa_b: bool = nl[a_ax] >= nl[b_ax]
	var id: float = mat_id if mat_id >= 0.0 else _mat_de_cor(c)
	var sd: float = mat_seed
	var ao: float = mat_ao
	for i in n_novos:
		var q: Vector3 = pts[i]
		var u: float = q[a_ax] if topo else q[g]
		var vv: float = q[b_ax] if (topo or usa_b) else q[a_ax]
		uv1.append(Vector2(u, vv))
		uv2.append(Vector2(id, sd))
		if ao < 0.999:
			var col_i: Color = col[j + i]
			col_i.a = ao
			col[j + i] = col_i


## Bloco de pedra talhada irregular com quinas limpas (sem dobrar triângulos de canto).
func pedra_bloco(p: Vector3, t: Vector3, c: Variant, h := 0.018, ao := 1.0) -> void:
	var era_m: float = mat_id
	var era_s: float = mat_seed
	var era_ao: float = mat_ao
	mat_id = MAT_PEDRA
	var centro_m: Vector3 = origem * p
	mat_seed = _seed_pos(centro_m)
	var s: Vector3 = t * .5
	var m: float = minf(s.x, minf(s.y, s.z))
	var ch: float = clampf(h, .008, m * .34)
	# Deslocamento suave e limitado nos 8 cantos (nunca inverte as faces!).
	var j_lim: float = minf(m * .14, .016)
	var d_cantos: Array[Vector3] = []
	for k in 8:
		var q_h: Vector3 = centro_m + Vector3(float(k & 1) * 2.3, float((k >> 1) & 1) * 3.7, float(k >> 2) * 5.1)
		d_cantos.append(Vector3(_acaso(q_h), _acaso(q_h + X * 3.1), _acaso(q_h + Y * 5.7)) * j_lim)
	local(p)
	# 6 faces principais ligeiramente recuadas nas bordas + chanfros limpos entre elas.
	var e: Vector3 = s - Vector3.ONE * ch
	var c_claro: Color = variar(c, 1.08)
	var c_esc: Color = variar(c, .84)
	for k in 3:
		var u: int = (k + 1) % 3
		var w: int = (k + 2) % 3
		for g: float in [-1.0, 1.0]:
			var nr := O
			nr[k] = g
			var pts := []
			for d: Array in [[-1.0, -1.0], [1.0, -1.0], [1.0, 1.0], [-1.0, 1.0]]:
				var q := O
				q[k] = g * s[k]
				q[u] = float(d[0]) * e[u]
				q[w] = float(d[1]) * e[w]
				pts.append(_talha_limpa(q, s, d_cantos))
			mat_ao = ao * (.92 if nr.y < -.5 else 1.0)
			face(pts, c_claro if nr.y > .5 else (c_esc if nr.y < -.5 else c), nr)
		for g1: float in [-1.0, 1.0]:
			for g2: float in [-1.0, 1.0]:
				var na := O
				na[u] = g1
				var nb := O
				nb[w] = g2
				var nm: Vector3 = (na + nb).normalized()
				var p00 := O
				p00[k] = -e[k]; p00[u] = g1 * s[u]; p00[w] = g2 * e[w]
				var p10 := O
				p10[k] = e[k]; p10[u] = g1 * s[u]; p10[w] = g2 * e[w]
				var p11 := O
				p11[k] = e[k]; p11[u] = g1 * e[u]; p11[w] = g2 * s[w]
				var p01 := O
				p01[k] = -e[k]; p01[u] = g1 * e[u]; p01[w] = g2 * s[w]
				var cima: float = nm.y
				mat_ao = ao * (.85 if cima < -.3 else 1.0)
				_lisos = [na, na, nb, nb]
				face([
					_talha_limpa(p00, s, d_cantos),
					_talha_limpa(p10, s, d_cantos),
					_talha_limpa(p11, s, d_cantos),
					_talha_limpa(p01, s, d_cantos),
				], c_claro if cima > .4 else (c_esc if cima < -.4 else c), nm)
				_lisos = []
	for k in 8:
		var sg := Vector3(1.0 if (k & 1) != 0 else -1.0, 1.0 if (k & 2) != 0 else -1.0, 1.0 if (k & 4) != 0 else -1.0)
		var qx := Vector3(sg.x * s.x, sg.y * e.y, sg.z * e.z)
		var qy := Vector3(sg.x * e.x, sg.y * s.y, sg.z * e.z)
		var qz := Vector3(sg.x * e.x, sg.y * e.y, sg.z * s.z)
		mat_ao = ao * (.90 if sg.y < 0.0 else 1.0)
		_lisos = [X * sg.x, Y * sg.y, Z * sg.z]
		face([_talha_limpa(qx, s, d_cantos), _talha_limpa(qy, s, d_cantos), _talha_limpa(qz, s, d_cantos)], c, sg)
		_lisos = []
	volta()
	mat_id = era_m
	mat_seed = era_s
	mat_ao = era_ao

func _talha_limpa(q: Vector3, s: Vector3, d_cantos: Array[Vector3]) -> Vector3:
	var u := Vector3(clampf((q.x / s.x + 1.0) * .5, 0.0, 1.0), clampf((q.y / s.y + 1.0) * .5, 0.0, 1.0), clampf((q.z / s.z + 1.0) * .5, 0.0, 1.0))
	var a: Vector3 = d_cantos[0].lerp(d_cantos[1], u.x).lerp(d_cantos[2].lerp(d_cantos[3], u.x), u.y)
	var b: Vector3 = d_cantos[4].lerp(d_cantos[5], u.x).lerp(d_cantos[6].lerp(d_cantos[7], u.x), u.y)
	return q + a.lerp(b, u.z)

## Ponta de madeira partida irregularmente com múltiplos dentes/farpas no miolo mais claro.
func quebra_madeira(p_base: Vector3, dir: Vector3, l: float, prof: float, c_fora: Variant, c_miolo: Variant = "d9a066", n_farpas := 5) -> void:
	var era_m: float = mat_id
	var era_g: int = eixo_grao
	var era_r: bool = redondo
	mat_id = MAT_MADEIRA
	eixo_grao = 1
	redondo = false
	local(p_base, eixo(dir))
	var ao_longo_z: bool = prof > l * 1.15
	var faixa_l: float = prof if ao_longo_z else l
	var faixa_e: float = l if ao_longo_z else prof
	for i in n_farpas:
		var u: float = (float(i) + .5) / float(n_farpas) - .5
		var off_l: float = u * faixa_l * .82
		var off_e: float = sin(float(i) * 2.7 + p_base.x * 5.0) * faixa_e * .22
		var comp: float = (.11 + .13 * fposmod(sin(float(i) * 4.3 + p_base.z * 7.0) * 19.3, 1.0)) * clampf(faixa_l * 1.8, .75, 1.5)
		var wl: float = faixa_l / float(n_farpas) * .58
		var we: float = faixa_e * (.36 + .20 * fposmod(float(i) * .618, 1.0))
		var ox: float = off_e if ao_longo_z else off_l
		var oz: float = off_l if ao_longo_z else off_e
		var wx: float = we if ao_longo_z else wl
		var wz: float = wl if ao_longo_z else we
		var b0 := Vector3(ox - wx, -.02, oz - wz)
		var b1 := Vector3(ox + wx, -.02, oz - wz)
		var b2 := Vector3(ox + wx, -.02, oz + wz)
		var b3 := Vector3(ox - wx, -.02, oz + wz)
		var ponta := Vector3(ox + sin(float(i) * 3.1) * wx * .40, comp, oz + cos(float(i) * 2.3) * wz * .40)
		var tom_f: Variant = c_miolo if i % 2 == 0 else variar(c_fora, 1.18)
		face([b0, b1, ponta], tom_f, -Z + Y * .2)
		face([b1, b2, ponta], c_miolo, X + Y * .2)
		face([b2, b3, ponta], tom_f, Z + Y * .2)
		face([b3, b0, ponta], c_miolo, -X + Y * .2)
	volta()
	redondo = era_r
	eixo_grao = era_g
	mat_id = era_m

## Lasca/estilhaço solto de madeira caído no tampo ou no piso.
func lasca_madeira(p: Vector3, ang_y: float, comp: float, larg: float, c_cor: Variant = "d9a066") -> void:
	var era_m: float = mat_id
	var era_r: bool = redondo
	mat_id = MAT_MADEIRA
	redondo = false
	local(p, Basis(Y, ang_y))
	var h: float = maxf(.006, larg * .32)
	var p0 := Vector3(-comp * .5, 0.0, 0.0)
	var p1 := Vector3(-comp * .12, h, -larg * .5)
	var p2 := Vector3(comp * .5, h * .35, 0.0)
	var p3 := Vector3(comp * .10, h, larg * .5)
	var pb := Vector3(0.0, 0.0, 0.0)
	face([p0, p1, p2], c_cor, Y)
	face([p0, p2, p3], variar(c_cor, .92), Y)
	face([p0, p1, pb], variar(c_cor, .78), -Z)
	face([p1, p2, pb], variar(c_cor, .76), X)
	face([p2, p3, pb], variar(c_cor, .80), Z)
	face([p3, p0, pb], variar(c_cor, .74), -X)
	volta()
	redondo = era_r
	mat_id = era_m

## Laje de piso com bordas irregulares chanfradas, mantendo o topo plano (y ≈ topo_y)
## para o caminhar, as pegadas e a bússola pousarem sem flutuar nem afundar.
func laje_piso(p: Vector3, t: Vector3, c: Variant, ao_borda := 0.86) -> void:
	var era_m: float = mat_id
	var era_s: float = mat_seed
	var era_ao: float = mat_ao
	mat_id = MAT_PEDRA
	var centro_m: Vector3 = origem * p
	mat_seed = _seed_pos(centro_m)
	var sx: float = t.x * .5
	var sy: float = t.y * .5
	var sz: float = t.z * .5
	var ch: float = minf(.024, minf(sx, sz) * .22)
	var jy: float = _acaso(centro_m + Vector3(2.1, 0.0, 5.7)) * .0022
	var y_top: float = sy + jy
	var y_ch: float = y_top - .015
	var y_bot: float = -sy
	# 8 pontos em torno do perímetro da laje com leve irregularidade orgânica em X/Z.
	var base_2d: Array[Vector2] = [
		Vector2(-sx + ch, -sz),
		Vector2(sx - ch, -sz),
		Vector2(sx, -sz + ch),
		Vector2(sx, sz - ch),
		Vector2(sx - ch, sz),
		Vector2(-sx + ch, sz),
		Vector2(-sx, sz - ch),
		Vector2(-sx, -sz + ch),
	]
	var fora_an := []
	var topo_an := []
	var base_an := []
	var j_xz: float = minf(.013, minf(sx, sz) * .08)
	for i in 8:
		var b2: Vector2 = base_2d[i]
		var q_h: Vector3 = centro_m + Vector3(b2.x * 3.7, float(i) * 1.9, b2.y * 4.3)
		var dx: float = _acaso(q_h) * j_xz
		var dz: float = _acaso(q_h + Vector3(7.3, 1.1, 3.9)) * j_xz
		var fx: float = b2.x + dx
		var fz: float = b2.y + dz
		fora_an.append(Vector3(fx, y_ch, fz))
		base_an.append(Vector3(fx * .99, y_bot, fz * .99))
		# Topo ligeiramente recuado para formar o chanfro gasto ao redor da laje.
		var tx: float = fx - signf(fx) * .016
		var tz: float = fz - signf(fz) * .016
		topo_an.append(Vector3(tx, y_top, tz))
	local(p)
	# Face superior plana e gasta.
	mat_ao = 1.0
	face(topo_an, c, Y)
	# Chanfro ao redor da borda (captura a luz da janela e define a junta!).
	var c_chanfro: Color = variar(c, 1.05)
	var c_lado: Color = variar(c, .76)
	for i in 8:
		var k: int = (i + 1) % 8
		var p0: Vector3 = fora_an[i]
		var p1: Vector3 = fora_an[k]
		var p2: Vector3 = topo_an[k]
		var p3: Vector3 = topo_an[i]
		var d_out: Vector3 = Vector3(p0.x + p1.x, 0.0, p0.z + p1.z).normalized()
		var n_ch: Vector3 = (d_out * .72 + Y * .69).normalized()
		_lisos = [d_out, d_out, Y, Y]
		mat_ao = lerpf(ao_borda, 1.0, .6)
		face([p0, p1, p2, p3], c_chanfro, n_ch)
		_lisos = []
		mat_ao = ao_borda * .82
		face([base_an[i], base_an[k], p1, p0], c_lado, d_out)
	volta()
	mat_id = era_m
	mat_seed = era_s
	mat_ao = era_ao
