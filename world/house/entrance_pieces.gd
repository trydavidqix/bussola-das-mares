extends RefCounted
## Construtor das pecas da entrada da casa: dois casacos distintos, chapeu de palha,
## e regua + pinos de madeira torneada. Usa RNG proprio com semente fixa.

const SHADER_TECIDO: Shader = preload("cloth.gdshader")
const MAT_TECIDO: float = 0.05
const MAT_PALHA: float = 0.25
const MAT_FITA: float = 0.50
const MAT_BOTAO: float = 0.80

const PINO_0: float = -0.33
const PINO_1: float = -0.09
const PINO_2: float = 0.15
const PINO_3: float = 0.39

var _v: PackedVector3Array = PackedVector3Array()
var _ns: PackedVector3Array = PackedVector3Array()
var _col: PackedColorArray = PackedColorArray()
var _uv: PackedVector2Array = PackedVector2Array()
var _uv2: PackedVector2Array = PackedVector2Array()
var _ix: PackedInt32Array = PackedInt32Array()
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _xf: Transform3D = Transform3D.IDENTITY
var _xf_n: Basis = Basis.IDENTITY

func _init() -> void:
	_rng.seed = 41209

func _cor_linear(hex: String, mat_id: float, fator: float = 1.0) -> Color:
	var c: Color = Color(hex).srgb_to_linear()
	return Color(c.r * fator, c.g * fator, c.b * fator, mat_id)

func _definir_xf(xf: Transform3D) -> void:
	_xf = xf
	_xf_n = xf.basis.inverse().transposed()

func _add_v(p: Vector3, n: Vector3, c: Color, uv: Vector2, ao: float = 1.0, detalhe: float = 0.0) -> int:
	var idx: int = _v.size()
	_v.append(_xf * p)
	var nw: Vector3 = _xf_n * n
	_ns.append(nw.normalized() if nw.length_squared() > 1e-12 else Vector3.UP)
	_col.append(c)
	_uv.append(uv)
	_uv2.append(Vector2(clampf(ao, 0.14, 1.0), clampf(detalhe, 0.0, 1.0)))
	return idx

func _tri(i0: int, i1: int, i2: int) -> void:
	if i0 == i1 or i1 == i2 or i2 == i0:
		return
	var a: Vector3 = _v[i0]
	var b: Vector3 = _v[i1]
	var c: Vector3 = _v[i2]
	if (b - a).cross(c - a).length_squared() < 1e-11:
		return
	_ix.append(i0)
	_ix.append(i1)
	_ix.append(i2)

## Grade (a, b, c, d): inverter=false -> normal externa = (b - a) x (d - a).
## inverter=true -> normal externa = (d - a) x (b - a).
func _quad(i00: int, i01: int, i11: int, i10: int, inverter: bool = false) -> void:
	if inverter:
		_tri(i00, i01, i11)
		_tri(i00, i11, i10)
	else:
		_tri(i00, i11, i01)
		_tri(i00, i10, i11)

func _recalcular_normais(v_ini: int, v_fim: int, ix_ini: int) -> void:
	for i: int in range(v_ini, v_fim):
		_ns[i] = Vector3.ZERO
	var k: int = ix_ini
	var lim: int = _ix.size()
	while k + 2 < lim:
		var i0: int = _ix[k]
		var i1: int = _ix[k + 1]
		var i2: int = _ix[k + 2]
		var n: Vector3 = (_v[i2] - _v[i0]).cross(_v[i1] - _v[i0])
		if i0 >= v_ini and i0 < v_fim:
			_ns[i0] += n
		if i1 >= v_ini and i1 < v_fim:
			_ns[i1] += n
		if i2 >= v_ini and i2 < v_fim:
			_ns[i2] += n
		k += 3
	for i: int in range(v_ini, v_fim):
		if _ns[i].length_squared() > 1e-12:
			_ns[i] = _ns[i].normalized()
		else:
			_ns[i] = Vector3.UP

func _suavizar_costura(grade: Array, nu: int) -> void:
	for r: int in range(grade.size()):
		var linha: PackedInt32Array = grade[r]
		var a: int = linha[0]
		var b: int = linha[nu]
		var m: Vector3 = _ns[a] + _ns[b]
		if m.length_squared() > 1e-12:
			m = m.normalized()
			_ns[a] = m
			_ns[b] = m

# ==============================================================================
# REGUA E 4 PINOS TORNEADOS (NO MESMO MESH "Pertences" — +0 CHAMADAS DE DESENHO)
# ==============================================================================

func construir_regua_e_pinos(p: Object) -> void:
	# Chamado ja dentro de local(base) em furniture.gd.
	# Parede de cal fica em z = -0.040; recuamos a traseira ate -0.044 para nunca flutuar.
	var cor_regua: Color = p.cor("854122")
	var cor_moldura: Color = p.variar("854122", 0.86)
	var cor_gasto: Color = p.variar("b56a36", 1.06)
	var cor_esc: Color = p.variar("552c21", 0.88)
	var cor_ferro: Color = p.cor("353343")

	# Corpo principal da regua com chanfros suaves e frisos superior/inferior.
	p.caixa(Vector3(0.016, 1.770, -0.008), Vector3(0.972, 0.168, 0.072), cor_regua, 0.010)
	# Frisos moldurados superior e inferior (bordas mais gastas na quina da frente).
	p.caixa(Vector3(0.016, 1.856, -0.004), Vector3(0.976, 0.022, 0.082), cor_moldura, 0.007)
	p.caixa(Vector3(0.016, 1.684, -0.004), Vector3(0.976, 0.022, 0.082), cor_moldura, 0.007)
	# Sulcos decorativos finos e sombra sob o friso superior.
	p.caixa(Vector3(0.016, 1.838, 0.030), Vector3(0.960, 0.008, 0.008), cor_esc, 0.002)
	p.caixa(Vector3(0.016, 1.702, 0.030), Vector3(0.960, 0.008, 0.008), cor_esc, 0.002)
	# Faixa central levemente desgastada onde os casacos encostam.
	p.caixa(Vector3(-0.08, 1.758, 0.029), Vector3(0.68, 0.048, 0.005), cor_gasto, 0.002)

	# Dois pregos/parafusos de ferro forjado fixando a regua perto das pontas.
	p.camada = 5
	for x_fix: float in [-0.435, 0.475]:
		p.caixa(Vector3(x_fix, 1.770, 0.032), Vector3(0.020, 0.020, 0.010), cor_ferro, 0.004)
	p.camada = -1

	# 4 pinos de madeira torneada com rosetas na base, sulcos escurecidos e ponta polida pelo uso.
	var pinos: Array[float] = [PINO_0, PINO_1, PINO_2, PINO_3]
	for idx: int in range(pinos.size()):
		var xp: float = pinos[idx]
		_construir_pino_torneado(p, Vector3(xp, 1.758, 0.026), Vector3(xp, 1.800, 0.180), idx)

	p._lisos = []
	p.fibra = 2
	p.camada = -1
	p.metade = Vector3.ZERO

func _construir_pino_torneado(p: Object, a: Vector3, b: Vector3, idx: int) -> void:
	# Perfil torneado ao longo do eixo a -> b (comprimento ~0.156 m).
	# Cada ponto: Vector4(fracao_t, raio, fator_cor, eh_metal)
	var perfil: Array[Vector4] = [
		Vector4(-0.03, 0.036, 0.72, 0.0), # base da roseta embutida na regua
		Vector4(0.04, 0.036, 0.90, 0.0),  # quina externa da roseta
		Vector4(0.09, 0.027, 0.80, 0.0),  # degrau torneado
		Vector4(0.14, 0.022, 0.96, 0.0),  # anel da base
		Vector4(0.24, 0.018, 0.86, 0.0),  # pescoco
		Vector4(0.46, 0.0215, 1.06, 0.0), # bojo suave da haste
		Vector4(0.68, 0.0165, 1.15, 0.0), # sulco polido onde a gola/alca repousa
		Vector4(0.77, 0.021, 0.92, 0.0),  # colarinho antes do botao
		Vector4(0.84, 0.0265, 1.16, 0.0), # botao torneado (crista gasta pelo toque)
		Vector4(0.93, 0.0245, 1.22, 0.0), # frente do botao polida
		Vector4(0.985, 0.014, 1.02, 1.0), # arremate de latao na ponta
		Vector4(1.015, 0.004, 1.08, 1.0), # centro do tampo de latao
	]

	var eixo_d: Vector3 = b - a
	var comp: float = eixo_d.length()
	var basis_pino: Basis = p.eixo(eixo_d)
	p.local(a, basis_pino)
	p.fibra = 14 # veio da madeira ao longo do pino

	var nu: int = 12
	var c_dir: Array[Vector2] = []
	for i: int in range(nu + 1):
		var ang: float = TAU * float(i) / float(nu)
		c_dir.append(Vector2(cos(ang), sin(ang)))

	var nt: Array[Vector2] = []
	var n_seg: int = perfil.size() - 1
	for j: int in range(n_seg):
		var y0: float = perfil[j].x * comp
		var r0: float = perfil[j].y
		var y1: float = perfil[j + 1].x * comp
		var r1: float = perfil[j + 1].y
		var nv2: Vector2 = Vector2(y1 - y0, -(r1 - r0))
		nt.append(nv2.normalized() if nv2.length_squared() > 1e-10 else Vector2.RIGHT)

	var desgaste_idx: float = 1.0 + 0.04 * float((idx % 2) * 2 - 1)
	for j: int in range(n_seg):
		var y0: float = perfil[j].x * comp
		var r0: float = perfil[j].y
		var y1: float = perfil[j + 1].x * comp
		var r1: float = perfil[j + 1].y

		var n0: Vector2 = nt[j]
		var n1: Vector2 = nt[j]
		if j > 0 and n0.dot(nt[j - 1]) > 0.35:
			n0 = (n0 + nt[j - 1]).normalized()
		if j < n_seg - 1 and n1.dot(nt[j + 1]) > 0.35:
			n1 = (n1 + nt[j + 1]).normalized()

		var eh_metal: bool = perfil[j].w > 0.5 or perfil[j + 1].w > 0.5
		p.camada = 5 if eh_metal else -1
		var cor_seg: Color
		if eh_metal:
			cor_seg = p.variar("e7a545", 0.92 * desgaste_idx)
		else:
			var f_cor: float = 0.5 * (perfil[j].z + perfil[j + 1].z) * desgaste_idx
			var base_hex: String = "854122" if j < 3 else "b56a36"
			cor_seg = p.variar(base_hex, f_cor)

		for i: int in range(nu):
			var da: Vector2 = c_dir[i]
			var db: Vector2 = c_dir[i + 1]
			var p0: Vector3 = Vector3(da.x * r0, y0, da.y * r0)
			var p1: Vector3 = Vector3(db.x * r0, y0, db.y * r0)
			var p2: Vector3 = Vector3(db.x * r1, y1, db.y * r1)
			var p3: Vector3 = Vector3(da.x * r1, y1, da.y * r1)
			var ns0: Vector3 = Vector3(da.x * n0.x, n0.y, da.y * n0.x).normalized()
			var ns1: Vector3 = Vector3(db.x * n0.x, n0.y, db.y * n0.x).normalized()
			var ns2: Vector3 = Vector3(db.x * n1.x, n1.y, db.y * n1.x).normalized()
			var ns3: Vector3 = Vector3(da.x * n1.x, n1.y, da.y * n1.x).normalized()
			p._lisos = [ns0, ns1, ns2, ns3]
			var guia: Vector3 = Vector3((da.x + db.x) * nt[j].x, nt[j].y * 2.0, (da.y + db.y) * nt[j].x)
			p.face([p0, p1, p2, p3], cor_seg, guia)

	# Tampinha da ponta de latao.
	p._lisos = []
	p.camada = 5
	var y_fim: float = perfil[n_seg].x * comp
	var r_fim: float = perfil[n_seg].y
	var tampa: Array = []
	for i: int in range(nu):
		tampa.append(Vector3(c_dir[i].x * r_fim, y_fim, c_dir[i].y * r_fim))
	p.face(tampa, p.variar("e7a545", 1.05), Vector3.UP)
	p.camada = -1
	p.volta()

# ==============================================================================
# CONSTRUCAO DOS TECIDOS E PALHA (1 UNICO MeshInstance3D: "EntradaTecidos")
# ==============================================================================

func construir_entrada(pai: Node3D, base_entrada: Vector3) -> MeshInstance3D:
	# 1) Casaco marrom ("834932") no pino 0: mais curto (0.97 m), caimento mais aberto, bolso remendado.
	var pos_marrom: Vector3 = base_entrada + Vector3(PINO_0, 1.766, 0.122)
	_definir_xf(Transform3D(Basis.IDENTITY, pos_marrom))
	_construir_casaco(0)

	# 2) Casaco azul marinho ("325062") no pino 1: mais comprido (1.14 m), dobras profundas, lapelas classicas.
	var pos_azul: Vector3 = base_entrada + Vector3(PINO_1, 1.766, 0.138)
	_definir_xf(Transform3D(Basis.IDENTITY, pos_azul))
	_construir_casaco(1)

	# 3) Chapeu de palha no pino 3 (x = +0.39), folga limpa da moldura azul da porta.
	var pos_chapeu: Vector3 = base_entrada + Vector3(PINO_3, 1.718, 0.176)
	var rot_chapeu: Basis = Basis(Vector3.RIGHT, 1.43) * Basis(Vector3.BACK, -0.06)
	_definir_xf(Transform3D(rot_chapeu, pos_chapeu))
	_construir_chapeu_palha()

	return _finalizar(pai, "EntradaTecidos")

func _finalizar(pai: Node3D, nome: String) -> MeshInstance3D:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _v
	arrays[Mesh.ARRAY_NORMAL] = _ns
	arrays[Mesh.ARRAY_COLOR] = _col
	arrays[Mesh.ARRAY_TEX_UV] = _uv
	arrays[Mesh.ARRAY_TEX_UV2] = _uv2
	arrays[Mesh.ARRAY_INDEX] = _ix

	var malha: ArrayMesh = ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = SHADER_TECIDO
	malha.surface_set_material(0, mat)

	var inst: MeshInstance3D = MeshInstance3D.new()
	inst.name = nome
	inst.mesh = malha
	pai.add_child(inst)
	return inst

# ==============================================================================
# CASACOS (estilo 0 = marrom curto com bolso remendado; estilo 1 = azul longo)
# ==============================================================================

func _casaco_dobra(estilo: int, theta: float, v: float) -> float:
	var amp: float = pow(clampf(v, 0.0, 1.0), 0.66)
	if estilo == 1:
		# Casaco azul: dobras profundas e ritmadas abrindo bastante na bainha.
		var d1: float = 0.92 * cos(3.0 * (theta - 0.22 + 0.16 * v))
		var d2: float = 0.78 * cos(5.0 * (theta + 0.58 - 0.13 * v))
		var d3: float = 0.52 * sin(7.0 * (theta - 1.08 + 0.09 * v))
		var d4: float = 0.42 * cos(2.0 * (theta + 0.40))
		return amp * (d1 + d2 + d3 + d4) / 2.64
	else:
		# Casaco marrom: dobras mais largas e pesadas com fase diferente e queda para a esquerda.
		var d1: float = 0.95 * cos(2.0 * (theta + 0.55 - 0.15 * v))
		var d2: float = 0.82 * sin(4.0 * (theta - 0.48 + 0.12 * v))
		var d3: float = 0.48 * cos(6.0 * (theta + 0.95 - 0.08 * v))
		return amp * (d1 + d2 + d3) / 2.25

func _casaco_ponto(estilo: int, u: float, v: float) -> Dictionary:
	var comp: float = 1.14 if estilo == 1 else 0.97
	var v_gola: float = 0.22 if estilo == 1 else 0.25
	var abrir_topo: float = pow(1.0 - clampf(v / v_gola, 0.0, 1.0), 1.35)
	var abrir_baixo: float = smoothstep(0.68 if estilo == 0 else 0.74, 1.0, v)

	# Marrom abre um pouco mais na barra inferior; azul tem sobreposicao mais fechada.
	var th_ini: float = lerpf(-0.22, 0.58, abrir_topo) + (0.14 if estilo == 0 else 0.07) * abrir_baixo
	var th_fim: float = TAU + lerpf(0.20, -0.58, abrir_topo) - (0.11 if estilo == 0 else 0.05) * abrir_baixo
	var theta: float = lerpf(th_ini, th_fim, u)

	# Ombros caidos cedo a partir do pino e saia abrindo em dobras largas ate a bainha.
	var ombro: float = smoothstep(0.0, 0.17, v)
	var saia: float = smoothstep(0.17, 1.0, v)
	var rx: float
	var rz: float
	if estilo == 1:
		rx = 0.044 + 0.088 * pow(ombro, 0.68) + 0.046 * pow(saia, 1.08)
		rz = 0.036 + 0.044 * ombro + 0.036 * saia
	else:
		# Marrom um pouco mais compacto na largura para nao invadir o poste esquerdo nem o casaco azul.
		rx = 0.044 + 0.076 * pow(ombro, 0.72) + 0.038 * pow(saia, 1.05)
		rz = 0.035 + 0.042 * ombro + 0.032 * saia

	var desvio_x: float = (0.010 if estilo == 1 else -0.006) * sin(v * PI * 0.85)
	var desvio_z: float = (0.014 if estilo == 1 else 0.011) * pow(v, 1.1)

	var dobra: float = _casaco_dobra(estilo, theta, v)
	var frente_fator: float = 1.0 - 0.36 * exp(-pow(sin(theta * 0.5), 2.0) * 14.0) * (1.0 - smoothstep(0.50, 0.92, v))
	var dr: float = dobra * (0.040 if estilo == 1 else 0.032) * frente_fator

	var passo_sobre: float = 0.013 * (1.0 - smoothstep(0.0, 0.14, u)) * (1.0 - abrir_topo * 0.85)
	var passo_sob: float = -0.013 * smoothstep(0.86, 1.0, u) * (1.0 - abrir_topo * 0.85)
	var r_extra: float = dr + passo_sobre + passo_sob

	var x: float = -(rx + r_extra) * sin(theta) + desvio_x
	var z: float = (rz + r_extra) * cos(theta) + desvio_z

	# Evitar que o casaco marrom entre no poste de canto (local x = -0.454 -> casaco x = -0.124).
	if estilo == 0 and x < -0.118 and z < 0.045:
		x = -0.118 + (x + 0.118) * 0.18
		z += 0.016

	# Costas achatam suavemente perto da regua/parede sem entrar nela.
	var z_min: float = lerpf(-0.076, -0.110, smoothstep(0.08, 0.28, v))
	if z < z_min:
		z = z_min + (z - z_min) * 0.22

	var curva_gola: float = (1.0 - smoothstep(0.0, 0.11, v)) * (0.010 * (-cos(theta)) - 0.010)
	var bainha_onda: float = smoothstep(0.48, 1.0, v) * (0.030 * dobra + 0.014 * cos(theta * 2.0 + (0.8 if estilo == 0 else -0.6)))
	var y: float = -v * comp + curva_gola + bainha_onda

	var ao: float = clampf(0.84 + dobra * 0.38, 0.38, 1.0)
	if u > 0.88:
		ao *= lerpf(1.0, 0.56, smoothstep(0.88, 0.98, u))
	var crista: float = clampf(dobra * 0.75 + 0.25, 0.0, 1.0)

	return {
		"p": Vector3(x, y, z),
		"theta": theta,
		"dobra": dobra,
		"ao": ao,
		"crista": crista,
	}

func _construir_casaco(estilo: int) -> void:
	var cor_base: Color = _cor_linear("325062" if estilo == 1 else "834932", MAT_TECIDO, 1.0)
	var cor_forro: Color = _cor_linear("243b49" if estilo == 1 else "5f3322", MAT_TECIDO, 0.82)
	var cor_gola: Color = _cor_linear("2b4555" if estilo == 1 else "743f2a", MAT_TECIDO, 0.96)
	# Costura mais sutil e natural (sem parecer giz branco).
	var cor_costura: Color = _cor_linear("4f6e80" if estilo == 1 else "a67252", MAT_FITA, 0.95)
	var cor_casa: Color = _cor_linear("182833" if estilo == 1 else "472317", MAT_FITA, 0.92)
	var cor_botao: Color = _cor_linear("e7a545" if estilo == 1 else "d89640", MAT_BOTAO, 0.96)
	var comp: float = 1.14 if estilo == 1 else 0.97

	var nu: int = 30
	var nv: int = 15
	var espessura: float = 0.0080

	# 1) Casca externa.
	var v_ini_ext: int = _v.size()
	var ix_ini_ext: int = _ix.size()
	var grade_ext: Array = []
	for j: int in range(nv + 1):
		var v_t: float = float(j) / float(nv)
		var linha: PackedInt32Array = PackedInt32Array()
		for i: int in range(nu + 1):
			var u_t: float = float(i) / float(nu)
			var info: Dictionary = _casaco_ponto(estilo, u_t, v_t)
			var p: Vector3 = info["p"]
			var ao: float = info["ao"]
			var crista: float = info["crista"]
			var desg: float = clampf(crista * 0.45 + smoothstep(0.91, 1.0, v_t) * 0.55 + (1.0 - smoothstep(0.0, 0.06, u_t)) * 0.42, 0.0, 1.0)
			var uv: Vector2 = Vector2(u_t * 0.95, v_t * comp)
			linha.append(_add_v(p, Vector3.BACK, cor_base, uv, ao, desg))
		grade_ext.append(linha)

	for j: int in range(nv):
		var l0: PackedInt32Array = grade_ext[j]
		var l1: PackedInt32Array = grade_ext[j + 1]
		for i: int in range(nu):
			_quad(l0[i], l0[i + 1], l1[i + 1], l1[i], false)
	_recalcular_normais(v_ini_ext, _v.size(), ix_ini_ext)

	# 2) Casca interna (economiza ~360 tris pulando o miolo traseiro totalmente oculto).
	var v_ini_int: int = _v.size()
	var ix_ini_int: int = _ix.size()
	var inv_xf: Transform3D = _xf.affine_inverse()
	var inv_n: Basis = _xf.basis.transposed()
	var grade_int: Array = []
	for j: int in range(nv + 1):
		var v_t: float = float(j) / float(nv)
		var l_ext: PackedInt32Array = grade_ext[j]
		var linha: PackedInt32Array = PackedInt32Array()
		for i: int in range(nu + 1):
			var u_t: float = float(i) / float(nu)
			var idx_e: int = l_ext[i]
			var p_local: Vector3 = inv_xf * _v[idx_e]
			var n_local: Vector3 = (inv_n * _ns[idx_e]).normalized()
			var p_in: Vector3 = p_local - n_local * espessura
			var ao_in: float = lerpf(0.56, 0.28, sin(v_t * PI))
			var uv: Vector2 = Vector2(u_t * 0.95, v_t * comp)
			linha.append(_add_v(p_in, -n_local, cor_forro, uv, ao_in, 0.1))
		grade_int.append(linha)

	for j: int in range(nv):
		var l0: PackedInt32Array = grade_int[j]
		var l1: PackedInt32Array = grade_int[j + 1]
		for i: int in range(nu):
			if j >= 4 and j <= nv - 4 and i >= 3 and i <= nu - 4:
				continue
			_quad(l0[i], l0[i + 1], l1[i + 1], l1[i], true)
	_recalcular_normais(v_ini_int, _v.size(), ix_ini_int)

	# 3) Bordas com espessura real (bainha, gola, frente sobreposta e sobposta).
	var v_ini_borda: int = _v.size()
	var ix_ini_borda: int = _ix.size()
	_fechar_faixa_borda(grade_ext[nv], grade_int[nv], cor_base, false, 0.72)
	_fechar_faixa_borda(grade_ext[0], grade_int[0], cor_gola, true, 0.35)
	var col_e0: PackedInt32Array = PackedInt32Array()
	var col_i0: PackedInt32Array = PackedInt32Array()
	var col_e1: PackedInt32Array = PackedInt32Array()
	var col_i1: PackedInt32Array = PackedInt32Array()
	for j: int in range(nv + 1):
		var le: PackedInt32Array = grade_ext[j]
		var li: PackedInt32Array = grade_int[j]
		col_e0.append(le[0])
		col_i0.append(li[0])
		col_e1.append(le[nu])
		col_i1.append(li[nu])
	_fechar_faixa_borda(col_e0, col_i0, cor_base, false, 0.75)
	_fechar_faixa_borda(col_e1, col_i1, cor_forro, true, 0.45)
	_recalcular_normais(v_ini_borda, _v.size(), ix_ini_borda)

	# 4) Alca costurada abracando o sulco do pino torneado.
	_construir_alca_pino(cor_gola, estilo)

	# 5) Gola caida sobre os ombros e lapelas naturais.
	_construir_gola_e_lapelas(estilo, cor_gola, cor_base, cor_costura, cor_casa)

	# 6) Mangas ocas com peso e curva natural.
	_construir_manga_oca(estilo, 1.0, cor_base, cor_forro, cor_costura)
	_construir_manga_oca(estilo, -1.0, cor_base, cor_forro, cor_costura)

	# 7) Botoes, casas de botao e costuras finas.
	_construir_botoes_e_costuras(estilo, cor_botao, cor_casa, cor_costura)

	# 8) Bolso remendado no casaco azul (frente inferior direita 100% aberta e iluminada em 2-escada1/2.jpg).
	if estilo == 1:
		_construir_bolso_remendado(cor_forro)

func _fechar_faixa_borda(linha_ext: PackedInt32Array, linha_int: PackedInt32Array, c: Color, inverter: bool, desgaste: float) -> void:
	var n: int = linha_ext.size()
	var inv_xf: Transform3D = _xf.affine_inverse()
	var faixa_e: PackedInt32Array = PackedInt32Array()
	var faixa_i: PackedInt32Array = PackedInt32Array()
	for k: int in range(n):
		var pe: Vector3 = inv_xf * _v[linha_ext[k]]
		var pi: Vector3 = inv_xf * _v[linha_int[k]]
		var t: float = float(k) / float(maxi(1, n - 1))
		faixa_e.append(_add_v(pe, Vector3.UP, c, Vector2(t * 0.6, 0.0), 0.92, desgaste))
		faixa_i.append(_add_v(pi, Vector3.UP, c, Vector2(t * 0.6, 0.01), 0.72, desgaste * 0.5))
	for k: int in range(n - 1):
		_quad(faixa_e[k], faixa_e[k + 1], faixa_i[k + 1], faixa_i[k], inverter)

func _construir_alca_pino(cor_alca: Color, estilo: int) -> void:
	# Envolve firmemente o sulco torneado do pino (y = +0.022, z = -0.008 no casaco azul / +0.005 no marrom).
	var v_ini: int = _v.size()
	var ix_ini: int = _ix.size()
	var passos: int = 10
	var largura: float = 0.011
	var esp: float = 0.0038
	var z_pino: float = -0.008 if estilo == 1 else 0.006
	var aneis: Array = []
	for i: int in range(passos + 1):
		var t: float = float(i) / float(passos)
		var ang: float = lerpf(-0.35, PI + 0.35, t)
		var cx: float = cos(ang) * 0.021
		var cy: float = 0.022 + sin(ang) * 0.022
		var cz: float = z_pino - 0.004 * cos(ang * 0.5)
		var centro: Vector3 = Vector3(cx, cy, cz)
		var radial: Vector3 = Vector3(cos(ang), sin(ang), 0.0).normalized()
		var anel: PackedInt32Array = PackedInt32Array()
		for s: int in range(4):
			var off: Vector3 = Vector3.ZERO
			if s == 0:
				off = radial * esp + Vector3(0.0, 0.0, largura * 0.5)
			elif s == 1:
				off = radial * esp - Vector3(0.0, 0.0, largura * 0.5)
			elif s == 2:
				off = -Vector3(0.0, 0.0, largura * 0.5)
			else:
				off = Vector3(0.0, 0.0, largura * 0.5)
			anel.append(_add_v(centro + off, radial, cor_alca, Vector2(t * 0.12, float(s) * 0.02), 0.86, 0.3))
		aneis.append(anel)
	for i: int in range(passos):
		var a0: PackedInt32Array = aneis[i]
		var a1: PackedInt32Array = aneis[i + 1]
		for s: int in range(4):
			var sn: int = (s + 1) % 4
			_quad(a0[s], a0[sn], a1[sn], a1[s], false)
	_recalcular_normais(v_ini, _v.size(), ix_ini)

func _construir_gola_e_lapelas(estilo: int, cor_gola: Color, cor_lapela: Color, cor_costura: Color, cor_casa: Color) -> void:
	# Gola baixa e assentada, dobrando suavemente para fora e para baixo sobre os ombros caidos.
	var v_ini: int = _v.size()
	var ix_ini: int = _ix.size()
	var nu: int = 16
	var perfil_gola: Array[Vector2]
	if estilo == 1:
		perfil_gola = [
			Vector2(-0.002, -0.006),
			Vector2(0.002, 0.015),
			Vector2(0.012, 0.020),
			Vector2(0.028, 0.002),
			Vector2(0.036, -0.040),
			Vector2(0.026, -0.044),
			Vector2(0.012, 0.004),
		]
	else:
		# Gola xale mais larga e macia no casaco marrom.
		perfil_gola = [
			Vector2(-0.002, -0.006),
			Vector2(0.003, 0.014),
			Vector2(0.015, 0.018),
			Vector2(0.034, -0.004),
			Vector2(0.042, -0.048),
			Vector2(0.030, -0.052),
			Vector2(0.014, 0.002),
		]

	var grade: Array = []
	for j: int in range(perfil_gola.size()):
		var pf: Vector2 = perfil_gola[j]
		var linha: PackedInt32Array = PackedInt32Array()
		for i: int in range(nu + 1):
			var t: float = float(i) / float(nu)
			var info: Dictionary = _casaco_ponto(estilo, lerpf(0.04, 0.96, t), 0.015)
			var base_p: Vector3 = info["p"]
			var theta: float = info["theta"]
			var atras: float = clampf((-cos(theta) - 0.25) / 0.75, 0.0, 1.0)
			var altura_f: float = lerpf(1.0, 0.48, atras * atras)
			var fora: Vector3 = Vector3(-sin(theta), 0.0, cos(theta)).normalized()
			var p: Vector3 = base_p + fora * (pf.x * lerpf(1.0, 0.80, atras)) + Vector3(0.0, pf.y * altura_f, 0.0)
			if p.z < -0.084:
				p.z = -0.084
			var ao: float = 0.66 if j == 0 or j == 5 or j == 6 else 0.96
			var desg: float = 0.55 if j == 2 or j == 4 else 0.15
			linha.append(_add_v(p, fora, cor_gola, Vector2(t * 0.34, float(j) * 0.025), ao, desg))
		grade.append(linha)

	for j: int in range(perfil_gola.size() - 1):
		var l0: PackedInt32Array = grade[j]
		var l1: PackedInt32Array = grade[j + 1]
		for i: int in range(nu):
			_quad(l0[i], l0[i + 1], l1[i + 1], l1[i], false)

	for ponta_i: int in [0, nu]:
		var inv_p: bool = ponta_i == 0
		for j: int in range(1, 5):
			var p_top: PackedInt32Array = grade[j]
			var p_nxt: PackedInt32Array = grade[j + 1]
			var p_base: PackedInt32Array = grade[0]
			if inv_p:
				_tri(p_base[ponta_i], p_nxt[ponta_i], p_top[ponta_i])
			else:
				_tri(p_base[ponta_i], p_top[ponta_i], p_nxt[ponta_i])

	_recalcular_normais(v_ini, _v.size(), ix_ini)

	for lado: float in [-1.0, 1.0]:
		_construir_lapela(estilo, lado, cor_lapela, cor_costura, cor_casa)

func _construir_lapela(estilo: int, lado: float, cor_lapela: Color, cor_costura: Color, cor_casa: Color) -> void:
	# Lapelas deitadas de forma natural sobre o peito (sem arrebitar perto do pino).
	var v_ini: int = _v.size()
	var ix_ini: int = _ix.size()
	var passos: int = 7
	var esp: float = 0.0052
	var v_fim: float = 0.23 if estilo == 1 else 0.27

	var bordo_in_f: PackedInt32Array = PackedInt32Array()
	var bordo_out_f: PackedInt32Array = PackedInt32Array()
	var bordo_in_t: PackedInt32Array = PackedInt32Array()
	var bordo_out_t: PackedInt32Array = PackedInt32Array()
	var pts_costura: Array[Vector3] = []
	var nrm_costura: Array[Vector3] = []

	for k: int in range(passos + 1):
		var t: float = float(k) / float(passos)
		var v_pos: float = lerpf(0.03, v_fim, t)
		var u_borda: float = 0.015 if lado < 0.0 else 0.985
		var info: Dictionary = _casaco_ponto(estilo, u_borda, v_pos)
		var p_dobra: Vector3 = info["p"]

		var max_larg: float = 0.056 if estilo == 1 else 0.062
		var larg: float = max_larg * sin(pow(t, 0.72) * PI)
		if estilo == 1 and t > 0.14 and t < 0.28:
			# Entalhe classico na lapela do casaco azul.
			larg *= lerpf(0.74, 1.0, absf(t - 0.21) / 0.07)
		larg = maxf(larg, 0.007)

		# A borda externa da lapela acompanha a curvatura do peito em Z e cai ligeiro em Y.
		var p_in: Vector3 = p_dobra + Vector3(0.0, 0.0, 0.005)
		var recuo_z: float = 0.008 - 0.020 * (larg / max_larg)
		var p_out: Vector3 = p_dobra + Vector3(lado * larg, -0.016 * (larg / max_larg), recuo_z)
		var nf: Vector3 = Vector3(lado * 0.36, 0.04, 0.93).normalized()

		var inv_face: bool = lado > 0.0
		bordo_in_f.append(_add_v(p_in + nf * esp, nf, cor_lapela, Vector2(0.0, t * 0.25), 0.94, 0.25))
		bordo_out_f.append(_add_v(p_out + nf * esp, nf, cor_lapela, Vector2(larg, t * 0.25), 1.0, 0.58))
		bordo_in_t.append(_add_v(p_in, -nf, cor_lapela, Vector2(0.0, t * 0.25), 0.48, 0.10))
		bordo_out_t.append(_add_v(p_out, -nf, cor_lapela, Vector2(larg, t * 0.25), 0.54, 0.20))

		if k >= 1 and k <= passos - 1:
			pts_costura.append(p_in.lerp(p_out, 0.80) + nf * (esp + 0.0012))
			nrm_costura.append(nf)

		if k > 0:
			_quad(bordo_in_f[k - 1], bordo_out_f[k - 1], bordo_out_f[k], bordo_in_f[k], inv_face)
			_quad(bordo_in_t[k - 1], bordo_out_t[k - 1], bordo_out_t[k], bordo_in_t[k], not inv_face)
			_quad(bordo_out_f[k - 1], bordo_out_t[k - 1], bordo_out_t[k], bordo_out_f[k], inv_face)
			_quad(bordo_in_t[k - 1], bordo_in_f[k - 1], bordo_in_f[k], bordo_in_t[k], inv_face)

	_quad(bordo_in_f[0], bordo_out_f[0], bordo_out_t[0], bordo_in_t[0], lado < 0.0)
	_quad(bordo_in_f[passos], bordo_out_f[passos], bordo_out_t[passos], bordo_in_t[passos], lado > 0.0)
	_recalcular_normais(v_ini, _v.size(), ix_ini)

	_construir_fita_costura(pts_costura, nrm_costura, 0.0020, cor_costura)

	if estilo == 1 and lado > 0.0 and pts_costura.size() >= 3:
		var centro_casa: Vector3 = pts_costura[2] + Vector3(-0.013, 0.0, 0.0008)
		var dir_casa: Vector3 = Vector3(0.90, -0.32, -0.28).normalized()
		_construir_casa_botao(centro_casa, dir_casa, nrm_costura[2], 0.020, cor_casa, cor_costura)

func _construir_manga_oca(estilo: int, lado: float, cor_base: Color, cor_forro: Color, cor_costura: Color) -> void:
	# Manga nasce do ombro caido com curva pesada, dobras de cotovelo e punho oco visivel.
	var v_ini: int = _v.size()
	var ix_ini: int = _ix.size()
	var nu: int = 12
	var n_ext: int = 11
	var n_int: int = 3

	var eixos: Array[Vector3] = []
	var tangs: Array[Vector3] = []
	var rx_arr: Array[float] = []
	var rz_arr: Array[float] = []
	var s_arr: Array[float] = []

	var s_acum: float = 0.0
	for j: int in range(n_ext + 1):
		var t: float = float(j) / float(n_ext)
		var x: float
		var y: float
		var z: float
		if estilo == 1:
			if lado > 0.0:
				# Manga direita do azul: nasce larga no ombro e cai mais solta com curva de peso.
				x = 0.092 + 0.068 * pow(sin(minf(t * 2.0, PI * 0.5)), 0.75) + 0.022 * t - 0.016 * sin(t * PI)
				y = -0.118 - 0.595 * pow(t, 0.95)
				z = -0.004 + 0.020 * sin(t * PI * 0.85) + 0.044 * pow(t, 1.35)
			else:
				# Manga esquerda do azul: cai a frente, separada da barra, cobrindo de leve o canto do marrom.
				x = -0.090 - 0.052 * pow(sin(minf(t * 2.1, PI * 0.5)), 0.78) - 0.012 * t
				y = -0.124 - 0.605 * pow(t, 0.97)
				z = 0.010 + 0.022 * sin(t * PI * 0.9) + 0.048 * pow(t, 1.25)
		else:
			if lado > 0.0:
				# Manga direita do marrom: ligeiramente recuada atras da manga do azul.
				x = 0.080 + 0.040 * pow(sin(minf(t * 2.2, PI * 0.5)), 0.8) + 0.008 * t
				y = -0.125 - 0.525 * pow(t, 0.96)
				z = -0.008 + 0.012 * sin(t * PI) + 0.018 * pow(t, 1.2)
			else:
				# Manga esquerda do marrom: nasce do ombro e curva um pouco a frente para escapar do poste.
				x = -0.080 - 0.042 * pow(sin(minf(t * 2.1, PI * 0.5)), 0.82) - 0.006 * t
				y = -0.122 - 0.535 * pow(t, 0.95)
				z = 0.014 + 0.024 * sin(t * PI * 0.85) + 0.050 * pow(t, 1.2)

		var pt: Vector3 = Vector3(x, y, z)
		if j > 0:
			s_acum += pt.distance_to(eixos[j - 1])
		eixos.append(pt)
		s_arr.append(s_acum)

		# Punho virado largo + boca suavemente aberta para revelar o interior oco.
		var punho_borda: float = smoothstep(0.84, 0.91, t)
		var boca_abre: float = smoothstep(0.92, 1.0, t) * 0.004
		var rx: float = lerpf(0.058, 0.043, pow(t, 0.65)) + 0.0045 * punho_borda + boca_abre
		var rz: float = lerpf(0.074, 0.054, pow(t, 0.60)) + 0.0045 * punho_borda + boca_abre
		rx_arr.append(rx)
		rz_arr.append(rz)

	for j: int in range(n_ext + 1):
		var d: Vector3
		if j == 0:
			d = (eixos[1] - eixos[0]).normalized()
		elif j == n_ext:
			# Inclina levemente a boca do punho para a frente (+Z) para o oco ser legivel.
			d = ((eixos[n_ext] - eixos[n_ext - 1]).normalized() + Vector3(lado * 0.10, 0.0, 0.22)).normalized()
		else:
			d = (eixos[j + 1] - eixos[j - 1]).normalized()
		tangs.append(d)

	var grade: Array = []
	var pts_costura_punho: Array[Vector3] = []
	var nrm_costura_punho: Array[Vector3] = []

	for j: int in range(n_ext + 1):
		var t: float = float(j) / float(n_ext)
		var c_pt: Vector3 = eixos[j]
		var tang: Vector3 = tangs[j]
		var eixo_x: Vector3 = Vector3.BACK.cross(tang).normalized()
		if eixo_x.x < 0.0:
			eixo_x = -eixo_x
		var eixo_z: Vector3 = tang.cross(eixo_x).normalized()

		var linha: PackedInt32Array = PackedInt32Array()
		for i: int in range(nu + 1):
			var u: float = float(i) / float(nu)
			var ang: float = u * TAU
			var vinco: float = (0.0060 * cos(3.0 * ang + 0.7 * lado) + 0.0038 * sin(2.0 * ang - 1.4 * t)) * smoothstep(0.08, 0.85, t)
			# Tres rugas de dobra perto do cotovelo (t ~ 0.45..0.58).
			var cotovelo: float = (
				0.0058 * exp(-pow((t - 0.48) / 0.09, 2.0)) * cos(ang * 2.0 + 0.4)
				+ 0.0042 * sin(t * 22.0 + ang) * exp(-pow((t - 0.52) / 0.14, 2.0))
			)
			var rx_i: float = rx_arr[j] + vinco + cotovelo
			var rz_i: float = rz_arr[j] + vinco * 0.85 - cotovelo * 0.45

			var p: Vector3 = c_pt + eixo_x * (-sin(ang) * rx_i) + eixo_z * (cos(ang) * rz_i)
			if j == 0:
				p.x -= lado * 0.025 * maxf(0.0, -lado * (-sin(ang)))
				p.y += 0.026 * maxf(0.0, cos(ang) * 0.4 + 0.6)
			elif j >= n_ext - 1:
				# Borda do punho levemente ondulada pelo peso do pano vazio.
				p.y -= (0.0075 * cos(ang * 2.0 + 0.6 * lado) + 0.004 * sin(ang)) * smoothstep(float(n_ext - 2), float(n_ext), float(j))

			var ao: float = clampf(0.84 + vinco * 30.0, 0.58, 1.0)
			if -lado * (-sin(ang)) > 0.30 and t < 0.48:
				ao *= 0.64
			var desg: float = 0.58 if t > 0.86 else clampf(0.25 + vinco * 38.0, 0.0, 0.7)
			linha.append(_add_v(p, eixo_x * (-sin(ang)) + eixo_z * cos(ang), cor_base, Vector2(u * 0.32, s_arr[j]), ao, desg))

			if j == n_ext - 1:
				var fora_p: Vector3 = (eixo_x * (-sin(ang)) + eixo_z * cos(ang)).normalized()
				pts_costura_punho.append(p + fora_p * 0.0012)
				nrm_costura_punho.append(fora_p)
		grade.append(linha)

	# Dobra o labio espesso do punho para dentro e sobe 13 cm (oco escuro real).
	var c_boca: Vector3 = eixos[n_ext]
	var t_boca: Vector3 = tangs[n_ext]
	var bx: Vector3 = Vector3.BACK.cross(t_boca).normalized()
	if bx.x < 0.0:
		bx = -bx
	var bz: Vector3 = t_boca.cross(bx).normalized()

	var passos_oco: Array[Vector3] = [
		Vector3(0.0045, 0.90, 0.66),
		Vector3(-0.010, 0.80, 0.34),
		Vector3(-0.130, 0.72, 0.14),
	]
	for k: int in range(n_int):
		var cfg: Vector3 = passos_oco[k]
		var linha: PackedInt32Array = PackedInt32Array()
		var c_in: Vector3 = c_boca + t_boca * cfg.x
		var esc: float = cfg.y
		var ao_in: float = cfg.z
		for i: int in range(nu + 1):
			var u: float = float(i) / float(nu)
			var ang: float = u * TAU
			var p: Vector3 = c_in + bx * (-sin(ang) * rx_arr[n_ext] * esc) + bz * (cos(ang) * rz_arr[n_ext] * esc)
			if k == 0:
				p.y -= 0.0075 * cos(ang * 2.0 + 0.6 * lado) + 0.004 * sin(ang)
			var col_v: Color = cor_base if k == 0 else cor_forro
			linha.append(_add_v(p, -bx * (-sin(ang)) - bz * cos(ang), col_v, Vector2(u * 0.30, s_acum + absf(cfg.x)), ao_in, 0.15))
		grade.append(linha)

	var total_linhas: int = grade.size() - 1
	for j: int in range(total_linhas):
		var l0: PackedInt32Array = grade[j]
		var l1: PackedInt32Array = grade[j + 1]
		for i: int in range(nu):
			_quad(l0[i], l0[i + 1], l1[i + 1], l1[i], false)

	_recalcular_normais(v_ini, _v.size(), ix_ini)
	_suavizar_costura(grade, nu)

	_construir_fita_costura(pts_costura_punho, nrm_costura_punho, 0.0020, cor_costura)

func _construir_botoes_e_costuras(estilo: int, cor_botao: Color, cor_casa: Color, cor_costura: Color) -> void:
	var v_botoes: Array[float] = [0.24, 0.365, 0.49, 0.615]
	if estilo == 0:
		v_botoes = [0.28, 0.42, 0.56, 0.70]
	var raio_b: float = 0.0145 if estilo == 1 else 0.0138
	for idx: int in range(v_botoes.size()):
		var vb: float = v_botoes[idx]
		var ub: float = 0.036
		var p_c: Vector3 = _casaco_ponto(estilo, ub, vb)["p"]
		var p_u: Vector3 = _casaco_ponto(estilo, ub + 0.02, vb)["p"]
		var p_v: Vector3 = _casaco_ponto(estilo, ub, vb + 0.02)["p"]
		var n_sup: Vector3 = (p_u - p_c).cross(p_v - p_c).normalized()
		var tang_x: Vector3 = (p_c - p_u).normalized()

		_construir_botao(p_c + n_sup * 0.0018, n_sup, raio_b, cor_botao, cor_casa)
		_construir_casa_botao(p_c + tang_x * 0.012 + n_sup * 0.0014, tang_x, n_sup, 0.023, cor_casa, cor_costura)

	# Costura pontilhada sutil descendo a frente sobreposta.
	var pts_frente: Array[Vector3] = []
	var nrm_frente: Array[Vector3] = []
	var v_ini_f: float = 0.22 if estilo == 1 else 0.26
	for k: int in range(13):
		var vf: float = lerpf(v_ini_f, 0.97, float(k) / 12.0)
		var pf: Vector3 = _casaco_ponto(estilo, 0.018, vf)["p"]
		var pu: Vector3 = _casaco_ponto(estilo, 0.042, vf)["p"]
		var pv: Vector3 = _casaco_ponto(estilo, 0.018, minf(1.0, vf + 0.02))["p"]
		var nf: Vector3 = (pu - pf).cross(pv - pf).normalized()
		pts_frente.append(pf + nf * 0.0013)
		nrm_frente.append(nf)
	_construir_fita_costura(pts_frente, nrm_frente, 0.0022, cor_costura)

	# Costura acompanhando a bainha irregular.
	var pts_bainha: Array[Vector3] = []
	var nrm_bainha: Array[Vector3] = []
	for k: int in range(21):
		var ub: float = lerpf(0.02, 0.96, float(k) / 20.0)
		var pb: Vector3 = _casaco_ponto(estilo, ub, 0.962)["p"]
		var pu: Vector3 = _casaco_ponto(estilo, minf(1.0, ub + 0.02), 0.962)["p"]
		var pv: Vector3 = _casaco_ponto(estilo, ub, 0.99)["p"]
		var nb: Vector3 = (pu - pb).cross(pv - pb).normalized()
		pts_bainha.append(pb + nb * 0.0013)
		nrm_bainha.append(nb)
	_construir_fita_costura(pts_bainha, nrm_bainha, 0.0022, cor_costura)

func _construir_bolso_remendado(cor_forro: Color) -> void:
	# Bolso grande de tecido grosso com boca dobrada/sombreada e contorno pespontado
	# na frente inferior direita do casaco azul (u=0.825..0.925, v=0.63..0.81),
	# com um remendo menor (~45% do bolso) costurado inclinado sobre o canto inferior!
	var cor_bolso: Color = _cor_linear("284353", MAT_TECIDO, 0.94)
	var cor_boca: Color = _cor_linear("1b2f3b", MAT_TECIDO, 0.78)
	var cor_remendo: Color = _cor_linear("4a6573", MAT_TECIDO, 1.12)
	var cor_linha_bolso: Color = _cor_linear("4f6e80", MAT_FITA, 0.96)
	var cor_linha_rem: Color = _cor_linear("bfa582", MAT_FITA, 0.98)

	var u0: float = 0.825
	var u1: float = 0.925
	var v0: float = 0.63
	var v1: float = 0.81
	var nu: int = 5
	var nv: int = 5

	var v_ini: int = _v.size()
	var ix_ini: int = _ix.size()
	var g_f: Array = []
	var g_c: Array = []
	var pts_b_esq: Array[Vector3] = []
	var nrm_b_esq: Array[Vector3] = []
	var pts_b_dir: Array[Vector3] = []
	var nrm_b_dir: Array[Vector3] = []
	var pts_b_bot: Array[Vector3] = []
	var nrm_b_bot: Array[Vector3] = []
	var pts_b_top: Array[Vector3] = []
	var nrm_b_top: Array[Vector3] = []

	for j: int in range(nv + 1):
		var vt: float = float(j) / float(nv)
		var v_pos: float = lerpf(v0, v1, vt)
		var lf: PackedInt32Array = PackedInt32Array()
		var lc: PackedInt32Array = PackedInt32Array()
		for i: int in range(nu + 1):
			var ut: float = float(i) / float(nu)
			var u_pos: float = lerpf(u0, u1, ut)
			var pc: Vector3 = _casaco_ponto(1, u_pos, v_pos)["p"]
			var pu: Vector3 = _casaco_ponto(1, u_pos + 0.015, v_pos)["p"]
			var pv: Vector3 = _casaco_ponto(1, u_pos, v_pos + 0.015)["p"]
			var n: Vector3 = (pu - pc).cross(pv - pc).normalized()
			# Bojo de tecido grosso + dobra espessa na boca superior do bolso.
			var bojo: float = 0.0095 + 0.0065 * sin(ut * PI) * sin(pow(vt, 0.72) * PI)
			if j == 0:
				bojo += 0.0055 * sin(ut * PI)
			var queda_boca: float = -0.007 * sin(ut * PI) if j == 0 else 0.0
			var pf: Vector3 = pc + n * bojo + Vector3(0.0, queda_boca, 0.0)
			var ao_b: float = 0.74 if (j == nv or i == 0 or i == nu) else 0.98
			var desg: float = 0.80 if j == 0 else 0.25
			lf.append(_add_v(pf, n, cor_bolso, Vector2(ut * 0.14, vt * 0.18), ao_b, desg))
			lc.append(_add_v(pc + n * 0.0005, n, cor_boca if j == 0 else cor_forro, Vector2(ut * 0.14, vt * 0.18), 0.24 if j == 0 else 0.34, 0.0))

			var ps: Vector3 = pf + n * 0.0014
			if i == 0:
				pts_b_esq.append(ps)
				nrm_b_esq.append(n)
			if i == nu:
				pts_b_dir.append(ps)
				nrm_b_dir.append(n)
			if j == nv:
				pts_b_bot.append(ps)
				nrm_b_bot.append(n)
			if j == 1:
				pts_b_top.append(ps)
				nrm_b_top.append(n)
		g_f.append(lf)
		g_c.append(lc)

	# Face frontal do bolso (Tu x Tv = +n -> inverter=false).
	for j: int in range(nv):
		var l0: PackedInt32Array = g_f[j]
		var l1: PackedInt32Array = g_f[j + 1]
		for i: int in range(nu):
			_quad(l0[i], l0[i + 1], l1[i + 1], l1[i], false)

	# Bordas espessas do bolso (base, laterais e boca superior aberta com sombra funda).
	var lf_top: PackedInt32Array = g_f[0]
	var lc_top: PackedInt32Array = g_c[0]
	var lf_bot: PackedInt32Array = g_f[nv]
	var lc_bot: PackedInt32Array = g_c[nv]
	for i: int in range(nu):
		_quad(lf_bot[i], lf_bot[i + 1], lc_bot[i + 1], lc_bot[i], false)
		_quad(lf_top[i], lf_top[i + 1], lc_top[i + 1], lc_top[i], true)
	for j: int in range(nv):
		var lf0: PackedInt32Array = g_f[j]
		var lf1: PackedInt32Array = g_f[j + 1]
		var lc0: PackedInt32Array = g_c[j]
		var lc1: PackedInt32Array = g_c[j + 1]
		_quad(lf0[0], lf1[0], lc1[0], lc0[0], false)
		_quad(lf0[nu], lf1[nu], lc1[nu], lc0[nu], true)

	_recalcular_normais(v_ini, _v.size(), ix_ini)

	# Pesponto do contorno e barra dobrada da boca do bolso para leitura nitida em 3D.
	_construir_fita_costura(pts_b_esq, nrm_b_esq, 0.0022, cor_linha_bolso)
	_construir_fita_costura(pts_b_dir, nrm_b_dir, 0.0022, cor_linha_bolso)
	_construir_fita_costura(pts_b_bot, nrm_b_bot, 0.0022, cor_linha_bolso)
	_construir_fita_costura(pts_b_top, nrm_b_top, 0.0022, cor_linha_bolso)

	# Remendo menor (~45% da area) costurado torto (~14 graus) sobre o canto inferior-externo do bolso!
	var vr_ini: int = _v.size()
	var ixr_ini: int = _ix.size()
	var nr: int = 3
	var gr_f: Array = []
	var gr_b: Array = []
	var pts_rem_top: Array[Vector3] = []
	var nrm_rem_top: Array[Vector3] = []
	var pts_rem_bot: Array[Vector3] = []
	var nrm_rem_bot: Array[Vector3] = []
	var pts_rem_esq: Array[Vector3] = []
	var nrm_rem_esq: Array[Vector3] = []
	var pts_rem_dir: Array[Vector3] = []
	var nrm_rem_dir: Array[Vector3] = []

	for j: int in range(nr + 1):
		var vt: float = float(j) / float(nr)
		var lrf: PackedInt32Array = PackedInt32Array()
		var lrb: PackedInt32Array = PackedInt32Array()
		for i: int in range(nr + 1):
			var ut: float = float(i) / float(nr)
			# Remendo compacto inclinado sobre o canto inferior direito (externo) do bolso.
			var u_pos: float = lerpf(u0 - 0.006, u0 + 0.052, ut) + (vt - 0.5) * 0.015
			var v_pos: float = lerpf(v0 + 0.102, v1 + 0.014, vt) + (ut - 0.5) * 0.020
			var pc: Vector3 = _casaco_ponto(1, u_pos, v_pos)["p"]
			var pu: Vector3 = _casaco_ponto(1, u_pos + 0.015, v_pos)["p"]
			var pv: Vector3 = _casaco_ponto(1, u_pos, v_pos + 0.015)["p"]
			var n: Vector3 = (pu - pc).cross(pv - pc).normalized()
			var dentro_bolso: bool = u_pos >= u0 and u_pos <= u1 and v_pos <= v1
			var h_bolso: float = 0.0120 if dentro_bolso else 0.0048
			var p_base: Vector3 = pc + n * h_bolso
			var p_top: Vector3 = pc + n * (h_bolso + 0.0042)
			lrf.append(_add_v(p_top, n, cor_remendo, Vector2(ut * 0.07, vt * 0.07), 0.96, 0.58))
			lrb.append(_add_v(p_base, n, cor_bolso, Vector2(ut * 0.07, vt * 0.07), 0.48, 0.15))

			var ps: Vector3 = p_top + n * 0.0014
			if j == 0:
				pts_rem_top.append(ps)
				nrm_rem_top.append(n)
			if j == nr:
				pts_rem_bot.append(ps)
				nrm_rem_bot.append(n)
			if i == 0:
				pts_rem_esq.append(ps)
				nrm_rem_esq.append(n)
			if i == nr:
				pts_rem_dir.append(ps)
				nrm_rem_dir.append(n)
		gr_f.append(lrf)
		gr_b.append(lrb)

	for j: int in range(nr):
		var l0: PackedInt32Array = gr_f[j]
		var l1: PackedInt32Array = gr_f[j + 1]
		for i: int in range(nr):
			_quad(l0[i], l0[i + 1], l1[i + 1], l1[i], false)

	var rft: PackedInt32Array = gr_f[0]
	var rbt: PackedInt32Array = gr_b[0]
	var rfb: PackedInt32Array = gr_f[nr]
	var rbb: PackedInt32Array = gr_b[nr]
	for i: int in range(nr):
		_quad(rfb[i], rfb[i + 1], rbb[i + 1], rbb[i], false)
		_quad(rft[i], rft[i + 1], rbt[i + 1], rbt[i], true)
	for j: int in range(nr):
		var rf0: PackedInt32Array = gr_f[j]
		var rf1: PackedInt32Array = gr_f[j + 1]
		var rb0: PackedInt32Array = gr_b[j]
		var rb1: PackedInt32Array = gr_b[j + 1]
		_quad(rf0[0], rf1[0], rb1[0], rb0[0], false)
		_quad(rf0[nr], rf1[nr], rb1[nr], rb0[nr], true)

	_recalcular_normais(vr_ini, _v.size(), ixr_ini)

	# Pontos rusticos de linha prendendo o remendo ao redor das 4 bordas.
	_construir_fita_costura(pts_rem_top, nrm_rem_top, 0.0028, cor_linha_rem)
	_construir_fita_costura(pts_rem_bot, nrm_rem_bot, 0.0028, cor_linha_rem)
	_construir_fita_costura(pts_rem_esq, nrm_rem_esq, 0.0028, cor_linha_rem)
	_construir_fita_costura(pts_rem_dir, nrm_rem_dir, 0.0028, cor_linha_rem)

func _construir_botao(centro: Vector3, normal: Vector3, raio: float, cor_botao: Color, cor_linha: Color) -> void:
	var v_ini: int = _v.size()
	var ix_ini: int = _ix.size()
	var n_lados: int = 10
	var u_dir: Vector3 = (Vector3.UP if absf(normal.y) < 0.9 else Vector3.RIGHT).cross(normal).normalized()
	var v_dir: Vector3 = normal.cross(u_dir).normalized()

	var perfis: Array[Vector3] = [
		Vector3(raio * 0.88, 0.0, 0.65),
		Vector3(raio * 1.00, 0.0032, 0.92),
		Vector3(raio * 0.82, 0.0062, 1.00),
		Vector3(raio * 0.45, 0.0046, 0.85),
	]
	var aneis: Array = []
	for p_idx: int in range(perfis.size()):
		var pf: Vector3 = perfis[p_idx]
		var anel: PackedInt32Array = PackedInt32Array()
		for i: int in range(n_lados):
			var ang: float = TAU * float(i) / float(n_lados)
			var dir_r: Vector3 = u_dir * cos(ang) + v_dir * sin(ang)
			var pt: Vector3 = centro + dir_r * pf.x + normal * pf.y
			var desg: float = 0.85 if p_idx == 2 else 0.35
			anel.append(_add_v(pt, normal, cor_botao, Vector2(cos(ang) * pf.x * 8.0, sin(ang) * pf.x * 8.0), pf.z, desg))
		aneis.append(anel)

	var i_centro: int = _add_v(centro + normal * 0.0048, normal, cor_linha, Vector2.ZERO, 0.65, 0.2)

	for p_idx: int in range(perfis.size() - 1):
		var a0: PackedInt32Array = aneis[p_idx]
		var a1: PackedInt32Array = aneis[p_idx + 1]
		for i: int in range(n_lados):
			var inext: int = (i + 1) % n_lados
			_quad(a0[i], a0[inext], a1[inext], a1[i], false)

	var a_ult: PackedInt32Array = aneis[perfis.size() - 1]
	for i: int in range(n_lados):
		var inext: int = (i + 1) % n_lados
		_tri(i_centro, a_ult[inext], a_ult[i])

	_recalcular_normais(v_ini, _v.size(), ix_ini)

func _construir_casa_botao(centro: Vector3, dir_eixo: Vector3, normal: Vector3, comp: float, cor_fenda: Color, cor_orla: Color) -> void:
	var eixo: Vector3 = dir_eixo.normalized()
	var perp: Vector3 = normal.cross(eixo).normalized()
	var meio: float = comp * 0.5
	var larg_orla: float = 0.0045
	var larg_fenda: float = 0.0016

	var f0: int = _add_v(centro - eixo * (meio * 0.85) - perp * larg_fenda + normal * 0.0014, normal, cor_fenda, Vector2(0.0, 0.5), 0.26, 0.0)
	var f1: int = _add_v(centro + eixo * (meio * 0.85) - perp * larg_fenda + normal * 0.0014, normal, cor_fenda, Vector2(0.1, 0.5), 0.26, 0.0)
	var f2: int = _add_v(centro + eixo * (meio * 0.85) + perp * larg_fenda + normal * 0.0014, normal, cor_fenda, Vector2(0.1, 0.5), 0.26, 0.0)
	var f3: int = _add_v(centro - eixo * (meio * 0.85) + perp * larg_fenda + normal * 0.0014, normal, cor_fenda, Vector2(0.0, 0.5), 0.26, 0.0)
	_quad(f0, f1, f2, f3, false)

	for s: float in [-1.0, 1.0]:
		var o0: int = _add_v(centro - eixo * meio + perp * (s * larg_fenda) + normal * 0.0018, normal, cor_orla, Vector2(0.0, 0.2), 0.90, 0.0)
		var o1: int = _add_v(centro + eixo * meio + perp * (s * larg_fenda) + normal * 0.0018, normal, cor_orla, Vector2(comp * 2.5, 0.2), 0.90, 0.0)
		var o2: int = _add_v(centro + eixo * meio + perp * (s * larg_orla) + normal * 0.0005, normal, cor_orla, Vector2(comp * 2.5, 0.8), 0.78, 0.0)
		var o3: int = _add_v(centro - eixo * meio + perp * (s * larg_orla) + normal * 0.0005, normal, cor_orla, Vector2(0.0, 0.8), 0.78, 0.0)
		_quad(o0, o1, o2, o3, s < 0.0)

func _construir_fita_costura(pts: Array[Vector3], nrms: Array[Vector3], larg: float, cor_costura: Color) -> void:
	if pts.size() < 2:
		return
	var meia: float = larg * 0.5
	var s_acum: float = 0.0
	var esq: PackedInt32Array = PackedInt32Array()
	var dir: PackedInt32Array = PackedInt32Array()
	for i: int in range(pts.size()):
		var p: Vector3 = pts[i]
		var n: Vector3 = nrms[i].normalized()
		var tang: Vector3
		if i == 0:
			tang = (pts[1] - pts[0]).normalized()
		elif i == pts.size() - 1:
			tang = (pts[i] - pts[i - 1]).normalized()
		else:
			tang = (pts[i + 1] - pts[i - 1]).normalized()
		if i > 0:
			s_acum += p.distance_to(pts[i - 1])
		var lado: Vector3 = n.cross(tang).normalized()
		esq.append(_add_v(p - lado * meia, n, cor_costura, Vector2(s_acum, 0.0), 0.94, 1.0))
		dir.append(_add_v(p + lado * meia, n, cor_costura, Vector2(s_acum, 1.0), 0.94, 1.0))
	for i: int in range(pts.size() - 1):
		_quad(esq[i], dir[i], dir[i + 1], esq[i + 1], true)

# ==============================================================================
# CHAPEU DE PALHA ("dcab5b") + FITA COM NO E PONTAS ("ac4832")
# ==============================================================================

func _chapeu_aba_deformar(r: float, ang: float) -> Vector2:
	var peso_aba: float = smoothstep(0.130, 0.222, r)
	var onda_y: float = peso_aba * (
		0.015 * cos(2.0 * ang - 0.55)
		+ 0.010 * sin(ang + 0.35)
		+ 0.005 * cos(3.0 * ang + 1.1)
	)
	var peso_ponta: float = smoothstep(0.188, 0.224, r)
	var gasto1: float = -0.0068 * exp(-pow(wrapf(ang - 0.58, -PI, PI) / 0.16, 2.0))
	var gasto2: float = -0.0052 * exp(-pow(wrapf(ang + 2.15, -PI, PI) / 0.20, 2.0))
	var dr: float = peso_ponta * (0.0044 * sin(5.0 * ang + 0.8) + 0.0030 * cos(9.0 * ang - 0.4) + gasto1 + gasto2)
	return Vector2(dr, onda_y)

func _construir_chapeu_palha() -> void:
	var cor_palha: Color = _cor_linear("dcab5b", MAT_PALHA, 1.0)
	var cor_palha_in: Color = _cor_linear("c49248", MAT_PALHA, 0.88)
	var cor_fita: Color = _cor_linear("ac4832", MAT_FITA, 1.0)

	var perfil: Array[Vector4] = [
		Vector4(0.000, 0.122, 0.98, 0.00),
		Vector4(0.036, 0.120, 0.99, 0.00),
		Vector4(0.072, 0.116, 1.00, 0.00),
		Vector4(0.098, 0.106, 1.00, 0.04),
		Vector4(0.112, 0.088, 0.98, 0.06),
		Vector4(0.118, 0.056, 0.95, 0.05),
		Vector4(0.126, 0.022, 0.84, 0.04),
		Vector4(0.142, 0.008, 0.88, 0.08),
		Vector4(0.172, 0.001, 0.96, 0.25),
		Vector4(0.204, -0.008, 0.98, 0.65),
		Vector4(0.223, -0.015, 0.96, 1.00),
		Vector4(0.221, -0.022, 0.82, 1.00),
		Vector4(0.184, -0.013, 0.72, 0.45),
		Vector4(0.132, -0.001, 0.56, 0.10),
		Vector4(0.112, 0.012, 0.44, 0.05),
		Vector4(0.104, 0.072, 0.30, 0.00),
		Vector4(0.082, 0.104, 0.24, 0.00),
		Vector4(0.000, 0.110, 0.20, 0.00),
	]

	var nu: int = 40
	var v_ini: int = _v.size()
	var ix_ini: int = _ix.size()

	var s_perfil: Array[float] = []
	var s_acc: float = 0.0
	for j: int in range(perfil.size()):
		if j > 0:
			var a: Vector2 = Vector2(perfil[j - 1].x, perfil[j - 1].y)
			var b: Vector2 = Vector2(perfil[j].x, perfil[j].y)
			s_acc += a.distance_to(b)
		s_perfil.append(s_acc)

	var aneis: Array = []
	var idx_topo: int = -1
	var idx_fundo: int = -1

	for j: int in range(perfil.size()):
		var pf: Vector4 = perfil[j]
		var r0: float = pf.x
		var y0: float = pf.y
		var ao: float = pf.z
		var desg: float = pf.w
		var eh_interno: bool = j >= 12
		var cor_v: Color = cor_palha_in if eh_interno else cor_palha
		var s_uv: float = s_perfil[j]

		if j == 0:
			idx_topo = _add_v(Vector3(0.0, y0, 0.0), Vector3.UP, cor_v, Vector2.ZERO, ao, desg)
			aneis.append(PackedInt32Array())
			continue
		if j == perfil.size() - 1:
			idx_fundo = _add_v(Vector3(0.0, y0, 0.0), Vector3.DOWN, cor_v, Vector2.ZERO, ao, desg)
			aneis.append(PackedInt32Array())
			continue

		var anel: PackedInt32Array = PackedInt32Array()
		for i: int in range(nu):
			var ang: float = TAU * float(i) / float(nu)
			var def: Vector2 = _chapeu_aba_deformar(r0, ang)
			var r_final: float = r0 + def.x
			var amassado_copa: float = 0.0
			if j <= 5:
				amassado_copa = 0.0032 * sin(2.0 * ang - 0.8) * smoothstep(0.02, 0.10, r0)
			var y_final: float = y0 + def.y + amassado_copa
			var p: Vector3 = Vector3(cos(ang) * r_final, y_final, sin(ang) * r_final)
			var s_eff: float = s_uv if j <= 10 else maxf(0.02, s_perfil[10] - (s_uv - s_perfil[10]) * 0.85)
			var uv: Vector2 = Vector2(cos(ang) * s_eff, sin(ang) * s_eff)
			anel.append(_add_v(p, Vector3.UP, cor_v, uv, ao, desg))
		aneis.append(anel)

	var anel1: PackedInt32Array = aneis[1]
	for i: int in range(nu):
		var inext: int = (i + 1) % nu
		_tri(idx_topo, anel1[i], anel1[inext])

	for j: int in range(1, perfil.size() - 2):
		var a0: PackedInt32Array = aneis[j]
		var a1: PackedInt32Array = aneis[j + 1]
		for i: int in range(nu):
			var inext: int = (i + 1) % nu
			_quad(a0[i], a0[inext], a1[inext], a1[i], false)

	var anel_ult: PackedInt32Array = aneis[perfil.size() - 2]
	for i: int in range(nu):
		var inext: int = (i + 1) % nu
		_tri(idx_fundo, anel_ult[inext], anel_ult[i])

	_recalcular_normais(v_ini, _v.size(), ix_ini)

	_construir_fita_chapeu(cor_fita)

func _construir_fita_chapeu(cor_fita: Color) -> void:
	var v_ini: int = _v.size()
	var ix_ini: int = _ix.size()
	var nu: int = 40
	var perfil_f: Array[Vector3] = [
		Vector3(0.125, 0.014, 0.65),
		Vector3(0.130, 0.018, 0.94),
		Vector3(0.126, 0.036, 1.00),
		Vector3(0.123, 0.054, 0.95),
		Vector3(0.118, 0.057, 0.68),
	]
	var aneis: Array = []
	for j: int in range(perfil_f.size()):
		var pf: Vector3 = perfil_f[j]
		var anel: PackedInt32Array = PackedInt32Array()
		for i: int in range(nu + 1):
			var u: float = float(i) / float(nu)
			var ang: float = u * TAU
			var ruga: float = 0.0014 * sin(ang * 5.0 + float(j) * 0.9)
			var r: float = pf.x + ruga
			var y: float = pf.y + 0.0016 * cos(ang * 2.0 - 0.5)
			var p: Vector3 = Vector3(cos(ang) * r, y, sin(ang) * r)
			anel.append(_add_v(p, Vector3(cos(ang), 0.0, sin(ang)), cor_fita, Vector2(u * 0.80, float(j) * 0.012), pf.z, 0.0))
		aneis.append(anel)

	for j: int in range(perfil_f.size() - 1):
		var a0: PackedInt32Array = aneis[j]
		var a1: PackedInt32Array = aneis[j + 1]
		for i: int in range(nu):
			_quad(a0[i], a0[i + 1], a1[i + 1], a1[i], true)

	_recalcular_normais(v_ini, _v.size(), ix_ini)
	_suavizar_costura(aneis, nu)

	var ang_no: float = 0.72
	var dir_r: Vector3 = Vector3(cos(ang_no), 0.0, sin(ang_no))
	var dir_t: Vector3 = Vector3(-sin(ang_no), 0.0, cos(ang_no))
	var centro_no: Vector3 = dir_r * 0.133 + Vector3(0.0, 0.036, 0.0)

	# No central apertado + duas alcinhas laterais franzidas + duas pontas caindo.
	_construir_no_fita(centro_no, dir_r, dir_t, cor_fita)
	_construir_no_fita(centro_no - dir_t * 0.018 + Vector3(0.0, 0.003, 0.0), dir_r, dir_t, _cor_linear("9a3f2b", MAT_FITA, 0.96), 0.65)
	_construir_no_fita(centro_no + dir_t * 0.018 - Vector3(0.0, 0.002, 0.0), dir_r, dir_t, _cor_linear("9a3f2b", MAT_FITA, 0.96), 0.65)
	_construir_ponta_fita(ang_no + 0.07, 0.084, 0.023, 0.44, cor_fita)
	_construir_ponta_fita(ang_no - 0.06, 0.066, 0.021, 0.20, cor_fita)

func _construir_no_fita(centro: Vector3, dir_r: Vector3, dir_t: Vector3, cor_fita: Color, escala: float = 1.0) -> void:
	var v_ini: int = _v.size()
	var ix_ini: int = _ix.size()
	var nu: int = 8
	var nv: int = 5
	var grade: Array = []
	for j: int in range(nv + 1):
		var vt: float = float(j) / float(nv)
		var b: float = (vt - 0.5) * PI
		var cy: float = sin(b) * 0.024 * escala
		var r_b: float = maxf(0.004, cos(b))
		var linha: PackedInt32Array = PackedInt32Array()
		for i: int in range(nu + 1):
			var ut: float = float(i) / float(nu)
			var a: float = ut * TAU
			var aperta: float = 1.0 - 0.22 * cos(2.0 * a)
			var p: Vector3 = centro + dir_t * (cos(a) * 0.018 * r_b * aperta * escala) + dir_r * (sin(a) * 0.015 * r_b * escala + 0.004) + Vector3(0.0, cy, 0.0)
			var ao: float = 0.66 if sin(a) < -0.2 else 0.98
			linha.append(_add_v(p, dir_r, cor_fita, Vector2(ut * 0.09, vt * 0.05), ao, 0.0))
		grade.append(linha)
	for j: int in range(nv):
		var l0: PackedInt32Array = grade[j]
		var l1: PackedInt32Array = grade[j + 1]
		for i: int in range(nu):
			_quad(l0[i], l0[i + 1], l1[i + 1], l1[i], false)
	_recalcular_normais(v_ini, _v.size(), ix_ini)
	_suavizar_costura(grade, nu)

func _construir_ponta_fita(ang_ini: float, comp: float, larg: float, queda_ang: float, cor_fita: Color) -> void:
	var v_ini: int = _v.size()
	var ix_ini: int = _ix.size()
	var passos: int = 7
	var esp: float = 0.0032
	var cima_e: PackedInt32Array = PackedInt32Array()
	var cima_d: PackedInt32Array = PackedInt32Array()
	var baixo_e: PackedInt32Array = PackedInt32Array()
	var baixo_d: PackedInt32Array = PackedInt32Array()

	var centros: Array[Vector3] = []
	for k: int in range(passos + 1):
		var t: float = float(k) / float(passos)
		var r: float = 0.132 + comp * t
		var ang: float = ang_ini + queda_ang * (0.55 * t + 0.45 * t * t)
		var def: Vector2 = _chapeu_aba_deformar(r, ang)
		var y_aba: float = lerpf(0.012, -0.010, smoothstep(0.132, 0.215, r)) + def.y
		var y: float = lerpf(0.026, y_aba + 0.006, pow(t, 0.65)) + 0.005 * sin(t * PI)
		centros.append(Vector3(cos(ang) * r, y, sin(ang) * r))

	for k: int in range(passos + 1):
		var t: float = float(k) / float(passos)
		var centro: Vector3 = centros[k]
		var tang: Vector3
		if k == 0:
			tang = (centros[1] - centros[0]).normalized()
		elif k == passos:
			tang = (centros[passos] - centros[passos - 1]).normalized()
		else:
			tang = (centros[k + 1] - centros[k - 1]).normalized()
		var n_up: Vector3 = Vector3.UP
		var perp: Vector3 = tang.cross(n_up).normalized()
		if perp.cross(tang).y < 0.0:
			perp = -perp
		var meia: float = larg * 0.5 * lerpf(0.55, 1.05, smoothstep(0.0, 0.35, t))
		var corte: float = 0.008 * t if k == passos else 0.0

		var pe: Vector3 = centro - perp * meia + tang * corte
		var pd: Vector3 = centro + perp * meia - tang * corte
		var ao_t: float = lerpf(0.68, 0.98, smoothstep(0.0, 0.30, t))

		cima_e.append(_add_v(pe + n_up * esp, n_up, cor_fita, Vector2(t * comp, 0.0), ao_t, 0.0))
		cima_d.append(_add_v(pd + n_up * esp, n_up, cor_fita, Vector2(t * comp, larg), ao_t, 0.0))
		baixo_e.append(_add_v(pe, -n_up, cor_fita, Vector2(t * comp, 0.0), 0.52, 0.0))
		baixo_d.append(_add_v(pd, -n_up, cor_fita, Vector2(t * comp, larg), 0.52, 0.0))

	for k: int in range(passos):
		_quad(cima_e[k], cima_d[k], cima_d[k + 1], cima_e[k + 1], false)
		_quad(baixo_e[k], baixo_d[k], baixo_d[k + 1], baixo_e[k + 1], true)
		_quad(cima_e[k], baixo_e[k], baixo_e[k + 1], cima_e[k + 1], true)
		_quad(cima_d[k], baixo_d[k], baixo_d[k + 1], cima_d[k + 1], false)
	_quad(cima_e[passos], cima_d[passos], baixo_d[passos], baixo_e[passos], false)
	_recalcular_normais(v_ini, _v.size(), ix_ini)

# ==============================================================================
# FERRAGENS DA PORTA (_folha em wood.gd) — NO MESMO MESH "Tabuas" (+0 DRAW CALLS)
# ==============================================================================

func construir_ferragens_porta(p: Object) -> void:
	# Chamado dentro de _folha em wood.gd sem consumir nenhum sorteio de p.rng!
	p.camada = 5 # camada de metal no harbour.gdshader
	p.metade = Vector3.ZERO

	# 1) 16 pregos forjados com arruela e cabeca chanfrada nas duas travessas horizontais.
	var alturas_trav: Array[float] = [0.172, 1.91]
	for h: float in alturas_trav:
		for j: int in range(8):
			var rot_z: float = _rng.randf_range(0.0, TAU)
			var tom: float = _rng.randf_range(0.92, 1.08)
			_porta_prego_forjado(
				p,
				Vector3(0.08 + float(j) * 0.166, h, 0.107),
				0.0165,
				0.0145,
				rot_z,
				p.variar("353343", 0.95),
				p.variar("e7a545", 0.80 * tom),
				p.variar("e7a545", 1.12 * tom)
			)

	# 2) Duas dobradicas forjadas com no cilindrico, lamina chanfrada/quebrada e 4 cravos cada.
	var alturas_dob: Array[float] = [0.32, 1.71]
	for h: float in alturas_dob:
		_porta_dobradica(p, h)

	# 3) Espelho redondo continuo, pino/olhal forjado e argola continua em latao gasto.
	_porta_espelho_e_argola(p)

	p._lisos = []
	p.camada = -1
	p.metade = Vector3.ZERO
	p.fibra = 2

func _porta_prego_forjado(p: Object, centro: Vector3, r_base: float, altura: float, rot_z: float, cor_arruela: Color, cor_cabeca: Color, cor_topo: Color) -> void:
	# Cabeca de prego forjada a martelo (8 lados chanfrados com pequenas irregularidades e bordas quebradas).
	p._lisos = []
	var n: int = 8
	var r_arr_out: float = r_base * 1.24
	var r_arr_in: float = r_base * 1.05
	var r_mid: float = r_base * 0.88
	var r_top: float = r_base * 0.50

	var anel_a0: Array[Vector3] = []
	var anel_a1: Array[Vector3] = []
	var anel_b0: Array[Vector3] = []
	var anel_b1: Array[Vector3] = []
	var anel_t: Array[Vector3] = []

	for i: int in range(n):
		var ang: float = rot_z + TAU * float(i) / float(n)
		var ca: float = cos(ang)
		var sa: float = sin(ang)
		# Leve irregularidade de martelo nas arestas quebradas.
		var martelo: float = 1.0 + _rng.randf_range(-0.07, 0.07)
		var z_martelo: float = _rng.randf_range(-0.0008, 0.0008)
		anel_a0.append(centro + Vector3(ca * r_arr_out, sa * r_arr_out, -0.0025))
		anel_a1.append(centro + Vector3(ca * r_arr_in, sa * r_arr_in, 0.0022))
		anel_b0.append(centro + Vector3(ca * r_base * martelo, sa * r_base * martelo, 0.0020))
		anel_b1.append(centro + Vector3(ca * r_mid * martelo, sa * r_mid * martelo, altura * 0.62 + z_martelo))
		anel_t.append(centro + Vector3(ca * r_top * martelo, sa * r_top * martelo, altura + z_martelo))

	for i: int in range(n):
		var j: int = (i + 1) % n
		var dir_r: Vector3 = ((anel_a0[i] + anel_a0[j]) * 0.5 - centro)
		dir_r.z = 0.0
		var guia_r: Vector3 = (dir_r.normalized() + Vector3(0.0, 0.0, 0.55)).normalized()
		# Arruela escura assentada na madeira/ferro.
		p.face([anel_a0[i], anel_a0[j], anel_a1[j], anel_a1[i]], cor_arruela, guia_r)
		# Base chanfrada do prego.
		p.face([anel_b0[i], anel_b0[j], anel_b1[j], anel_b1[i]], cor_cabeca, guia_r)
		# Chanfro superior quebrado (captura brilho metalico).
		var guia_c: Vector3 = (dir_r.normalized() * 0.55 + Vector3(0.0, 0.0, 0.85)).normalized()
		p.face([anel_b1[i], anel_b1[j], anel_t[j], anel_t[i]], p.variar("e7a545", 0.96), guia_c)

	# Topo martelado do prego.
	var topo_pts: Array = []
	for i: int in range(n):
		topo_pts.append(anel_t[i])
	p.face(topo_pts, cor_topo, Vector3.BACK)

func _porta_dobradica(p: Object, h: float) -> void:
	var cor_ferro: Color = p.variar("353343", 0.92)
	var cor_ferro_esc: Color = p.variar("353343", 0.72)
	var cor_ferro_borda: Color = p.variar("353343", 1.32)

	# 1) No cilindrico vertical da dobradica junto a aresta esquerda da porta (x=0.015).
	_torno_metal_liso(
		p,
		Vector3(0.015, h - 0.048, 0.064),
		Basis.IDENTITY,
		[
			Vector3(0.000, 0.006, 0.85),
			Vector3(0.008, 0.014, 1.05),
			Vector3(0.014, 0.019, 0.85),
			Vector3(0.022, 0.022, 1.18),
			Vector3(0.032, 0.019, 0.92),
			Vector3(0.048, 0.020, 0.98),
			Vector3(0.064, 0.019, 0.92),
			Vector3(0.074, 0.022, 1.18),
			Vector3(0.082, 0.019, 0.85),
			Vector3(0.088, 0.014, 1.05),
			Vector3(0.096, 0.006, 0.85),
		],
		"353343",
		10,
		true
	)

	# 2) Lamina forjada afunilada com ponta alargada (lanca/espada), espinha central e bordas quebradas.
	# Secoes ao longo de X: Vector3(x, meia_largura_base, z_espinha)
	var secoes: Array[Vector3] = [
		Vector3(0.020, 0.034, 0.076),
		Vector3(0.075, 0.032, 0.075),
		Vector3(0.180, 0.029, 0.074),
		Vector3(0.295, 0.026, 0.073),
		Vector3(0.405, 0.024, 0.073),
		Vector3(0.440, 0.035, 0.074), # alargamento forjado antes da ponta
		Vector3(0.468, 0.028, 0.071),
		Vector3(0.490, 0.009, 0.064), # ponta quebrada arredondada
	]
	p._lisos = []
	var z_enc: float = 0.041 # embutido 2.5 mm nas tabuas (nada flutua!)
	var linhas: Array = []
	for k: int in range(secoes.size()):
		var sc: Vector3 = secoes[k]
		var xk: float = sc.x
		var wb: float = sc.y
		var wt: float = maxf(0.004, wb - 0.0075)
		var zb: float = sc.z - 0.006
		var zc: float = sc.z
		# Pequena marca de forja na largura para quebrar a linha reta.
		var q_up: float = _rng.randf_range(-0.0012, 0.0012) if k > 0 and k < secoes.size() - 1 else 0.0
		var q_dn: float = _rng.randf_range(-0.0012, 0.0012) if k > 0 and k < secoes.size() - 1 else 0.0
		var linha: PackedVector3Array = PackedVector3Array([
			Vector3(xk, h - wb + q_dn, z_enc),
			Vector3(xk, h - wt + q_dn, zb),
			Vector3(xk, h, zc),
			Vector3(xk, h + wt + q_up, zb),
			Vector3(xk, h + wb + q_up, z_enc),
		])
		linhas.append(linha)

	for k: int in range(secoes.size() - 1):
		var a: PackedVector3Array = linhas[k]
		var b: PackedVector3Array = linhas[k + 1]
		# Chanfro inferior (borda quebrada em destaque).
		p.face([a[0], b[0], b[1], a[1]], cor_ferro_esc, Vector3(0.0, -0.85, 0.52))
		# Face inferior inclinada ate a espinha central.
		p.face([a[1], b[1], b[2], a[2]], cor_ferro, Vector3(0.0, -0.22, 0.97))
		# Face superior inclinada (pega luz fria/quente na borda).
		p.face([a[2], b[2], b[3], a[3]], cor_ferro, Vector3(0.0, 0.22, 0.97))
		# Chanfro superior com brilho gasto de ferro martelado.
		p.face([a[3], b[3], b[4], a[4]], cor_ferro_borda, Vector3(0.0, 0.85, 0.52))

	# Fechar a ponta final da dobradica (+X).
	var ult: PackedVector3Array = linhas[secoes.size() - 1]
	p.face([ult[0], ult[1], ult[2], ult[3], ult[4]], cor_ferro_borda, Vector3(0.92, 0.0, 0.38))

	# 3) 4 cravos forjados de latao/bronze sobre a lamina da dobradica.
	var x_cravos: Array[float] = [0.068, 0.178, 0.292, 0.408]
	for idx: int in range(x_cravos.size()):
		var xc: float = x_cravos[idx]
		var tom: float = _rng.randf_range(0.90, 1.08)
		_porta_prego_forjado(
			p,
			Vector3(xc, h, 0.072),
			0.0128,
			0.0120,
			_rng.randf_range(0.0, TAU),
			cor_ferro_esc,
			p.variar("e7a545", 0.78 * tom),
			p.variar("e7a545", 1.10 * tom)
		)

func _porta_espelho_e_argola(p: Object) -> void:
	# 1) Espelho redondo e continuo em latao gasto (28 lados lisos + 4 rebites na borda).
	var centro_esp: Vector3 = Vector3(1.16, 1.04, 0.041)
	var rot_z_out: Basis = Basis(Vector3.RIGHT, PI * 0.5)
	_torno_metal_liso(
		p,
		centro_esp,
		rot_z_out,
		[
			Vector3(0.000, 0.072, 0.62), # base embutida 2.5 mm nas tabuas
			Vector3(0.007, 0.071, 0.80), # degrau externo escurecido
			Vector3(0.013, 0.065, 1.08), # friso arredondado gasto (brilho quente)
			Vector3(0.015, 0.058, 0.96), # descida para o rebaixo
			Vector3(0.010, 0.050, 0.64), # prato concavo oxidado
			Vector3(0.012, 0.036, 0.76), # fundo do prato
			Vector3(0.023, 0.029, 1.06), # ressalto central torneado
			Vector3(0.028, 0.021, 1.14), # coroa central polida
		],
		"e7a545",
		28,
		true
	)

	# 4 rebites pequenos assentados no friso do espelho (45, 135, 225, 315 graus).
	for k: int in range(4):
		var a_reb: float = PI * 0.25 + float(k) * PI * 0.5
		var pos_reb: Vector3 = Vector3(1.16 + cos(a_reb) * 0.056, 1.04 + sin(a_reb) * 0.056, 0.052)
		_porta_prego_forjado(
			p,
			pos_reb,
			0.0062,
			0.0055,
			a_reb,
			p.variar("e7a545", 0.58),
			p.variar("e7a545", 0.82),
			p.variar("e7a545", 1.12)
		)

	# 2) Pino/bucha central de ferro torneado + olhal que abraca o topo da argola (nada flutua!).
	_torno_metal_liso(
		p,
		Vector3(1.16, 1.04, 0.066),
		rot_z_out,
		[
			Vector3(0.000, 0.021, 0.82),
			Vector3(0.012, 0.017, 0.92),
			Vector3(0.026, 0.0155, 0.85),
			Vector3(0.034, 0.020, 1.20), # cabeca saliente polida na borda
			Vector3(0.041, 0.016, 1.28),
			Vector3(0.044, 0.006, 1.10),
		],
		"353343",
		16,
		true
	)

	# Olhal de ferro forjado descendo do pino e envolvendo o topo da argola (y=1.049, z=0.0915).
	var nu_olho: int = 12
	var nv_olho: int = 6
	var r_olho_maj: float = 0.0165
	var r_olho_tub: float = 0.0058
	var centro_olho: Vector3 = Vector3(1.16, 1.049, 0.0915)
	var cor_olho: Color = p.variar("353343", 1.18)
	for i: int in range(nu_olho):
		var u0: float = TAU * float(i) / float(nu_olho)
		var u1: float = TAU * float(i + 1) / float(nu_olho)
		var d0: Vector3 = Vector3(0.0, sin(u0), cos(u0))
		var d1: Vector3 = Vector3(0.0, sin(u1), cos(u1))
		var c0: Vector3 = centro_olho + d0 * r_olho_maj
		var c1: Vector3 = centro_olho + d1 * r_olho_maj
		for j: int in range(nv_olho):
			var v0: float = TAU * float(j) / float(nv_olho)
			var v1: float = TAU * float(j + 1) / float(nv_olho)
			var n00: Vector3 = (d0 * cos(v0) + Vector3(sin(v0), 0.0, 0.0)).normalized()
			var n10: Vector3 = (d1 * cos(v0) + Vector3(sin(v0), 0.0, 0.0)).normalized()
			var n11: Vector3 = (d1 * cos(v1) + Vector3(sin(v1), 0.0, 0.0)).normalized()
			var n01: Vector3 = (d0 * cos(v1) + Vector3(sin(v1), 0.0, 0.0)).normalized()
			p._lisos = [n00, n10, n11, n01]
			p.face(
				[c0 + n00 * r_olho_tub, c1 + n10 * r_olho_tub, c1 + n11 * r_olho_tub, c0 + n01 * r_olho_tub],
				cor_olho,
				n00 + n10 + n11 + n01
			)

	# 3) Argola redonda e continua (toro 32x10 liso) em latao gasto, mais encorpada na pega inferior.
	var centro_arg: Vector3 = Vector3(1.16, 0.980, 0.095)
	var r_maj: float = 0.072
	var nu_arg: int = 32
	var nv_arg: int = 10

	var u_dirs: Array[Vector3] = []
	var u_centros: Array[Vector3] = []
	var u_raios: Array[float] = []
	for i: int in range(nu_arg + 1):
		var u: float = TAU * float(i) / float(nu_arg)
		var dir_r: Vector3 = Vector3(cos(u), sin(u), 0.0)
		# Pende suavemente 3.5 mm para frente na parte inferior (folga limpa das tabuas).
		var z_incl: float = -0.0035 * sin(u)
		u_dirs.append(dir_r)
		u_centros.append(centro_arg + dir_r * r_maj + Vector3(0.0, 0.0, z_incl))

		# Engrossa suavemente na pega inferior + dois pequenos aneis decorativos perto do olhal.
		var pega: float = pow(maxf(0.0, -sin(u)), 1.45)
		var anel_a: float = exp(-pow(wrapf(u - (PI * 0.5 - 0.30), -PI, PI) / 0.075, 2.0))
		var anel_b: float = exp(-pow(wrapf(u - (PI * 0.5 + 0.30), -PI, PI) / 0.075, 2.0))
		u_raios.append(0.0112 + 0.0035 * pega + 0.0022 * (anel_a + anel_b))

	for i: int in range(nu_arg):
		var d0: Vector3 = u_dirs[i]
		var d1: Vector3 = u_dirs[i + 1]
		var c0: Vector3 = u_centros[i]
		var c1: Vector3 = u_centros[i + 1]
		var r0: float = u_raios[i]
		var r1: float = u_raios[i + 1]
		var u_med: float = TAU * (float(i) + 0.5) / float(nu_arg)
		var desgaste_pega: float = clampf(-sin(u_med) * 0.5 + 0.5, 0.0, 1.0)
		var sombra_topo: float = smoothstep(0.65, 0.98, sin(u_med))

		for j: int in range(nv_arg):
			var v0: float = TAU * float(j) / float(nv_arg)
			var v1: float = TAU * float(j + 1) / float(nv_arg)
			var v_med: float = 0.5 * (v0 + v1)

			var n00: Vector3 = (d0 * cos(v0) + Vector3(0.0, 0.0, sin(v0))).normalized()
			var n10: Vector3 = (d1 * cos(v0) + Vector3(0.0, 0.0, sin(v0))).normalized()
			var n11: Vector3 = (d1 * cos(v1) + Vector3(0.0, 0.0, sin(v1))).normalized()
			var n01: Vector3 = (d0 * cos(v1) + Vector3(0.0, 0.0, sin(v1))).normalized()

			# Latao gasto: brilho quente polido na pega dianteira, patina escura atras e junto ao pino.
			var frente_polida: float = clampf(sin(v_med) * 0.5 + 0.5, 0.0, 1.0)
			var fator_latao: float = lerpf(0.66, 1.15, desgaste_pega * 0.55 + frente_polida * 0.45)
			fator_latao *= lerpf(1.0, 0.72, sombra_topo)
			var cor_seg: Color = p.variar("e7a545", fator_latao)

			p._lisos = [n00, n10, n11, n01]
			p.face(
				[c0 + n00 * r0, c1 + n10 * r1, c1 + n11 * r1, c0 + n01 * r0],
				cor_seg,
				n00 + n10 + n11 + n01
			)

	p._lisos = []

func _torno_metal_liso(p: Object, pos: Vector3, rot: Basis, perfil: Array, hex_cor: String, nu: int, fechar_topo: bool) -> void:
	# Perfil de revolucao suave em torno de +Y local (cada item: Vector3(y, raio, fator_cor)).
	p.local(pos, rot)
	var c_dir: Array[Vector2] = []
	for i: int in range(nu + 1):
		var ang: float = TAU * float(i) / float(nu)
		c_dir.append(Vector2(cos(ang), sin(ang)))

	var n_seg: int = perfil.size() - 1
	var nt: Array[Vector2] = []
	for j: int in range(n_seg):
		var pf0: Vector3 = perfil[j]
		var pf1: Vector3 = perfil[j + 1]
		var dy: float = pf1.x - pf0.x
		var dr: float = pf1.y - pf0.y
		var nv2: Vector2 = Vector2(dy, -dr)
		nt.append(nv2.normalized() if nv2.length_squared() > 1e-10 else Vector2.RIGHT)

	for j: int in range(n_seg):
		var pf0: Vector3 = perfil[j]
		var pf1: Vector3 = perfil[j + 1]
		var y0: float = pf0.x
		var r0: float = pf0.y
		var y1: float = pf1.x
		var r1: float = pf1.y
		var n0: Vector2 = nt[j]
		var n1: Vector2 = nt[j]
		if j > 0 and n0.dot(nt[j - 1]) > 0.35:
			n0 = (n0 + nt[j - 1]).normalized()
		if j < n_seg - 1 and n1.dot(nt[j + 1]) > 0.35:
			n1 = (n1 + nt[j + 1]).normalized()

		var f_cor: float = 0.5 * (pf0.z + pf1.z)
		var cor_seg: Color = p.variar(hex_cor, f_cor)

		for i: int in range(nu):
			var da: Vector2 = c_dir[i]
			var db: Vector2 = c_dir[i + 1]
			var p0: Vector3 = Vector3(da.x * r0, y0, da.y * r0)
			var p1: Vector3 = Vector3(db.x * r0, y0, db.y * r0)
			var p2: Vector3 = Vector3(db.x * r1, y1, db.y * r1)
			var p3: Vector3 = Vector3(da.x * r1, y1, da.y * r1)
			var ns0: Vector3 = Vector3(da.x * n0.x, n0.y, da.y * n0.x).normalized()
			var ns1: Vector3 = Vector3(db.x * n0.x, n0.y, db.y * n0.x).normalized()
			var ns2: Vector3 = Vector3(db.x * n1.x, n1.y, db.y * n1.x).normalized()
			var ns3: Vector3 = Vector3(da.x * n1.x, n1.y, da.y * n1.x).normalized()
			p._lisos = [ns0, ns1, ns2, ns3]
			var guia: Vector3 = Vector3((da.x + db.x) * nt[j].x, nt[j].y * 2.0, (da.y + db.y) * nt[j].x)
			p.face([p0, p1, p2, p3], cor_seg, guia)

	p._lisos = []
	var pf_ult: Vector3 = perfil[n_seg]
	if fechar_topo and pf_ult.y > 0.002:
		var y_fim: float = pf_ult.x
		var r_fim: float = pf_ult.y
		var tampa: Array = []
		for i: int in range(nu):
			tampa.append(Vector3(c_dir[i].x * r_fim, y_fim, c_dir[i].y * r_fim))
		p.face(tampa, p.variar(hex_cor, pf_ult.z), Vector3.UP)
	p.volta()
