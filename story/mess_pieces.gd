extends RefCounted
## Pecas detalhadas da bagunca do quarto no estilo pintado, sem dependencias externas.
const Pintor = preload("res://world/village/painter.gd")


class MalhaSuave:
	var pts: PackedVector3Array = PackedVector3Array()
	var cols: PackedColorArray = PackedColorArray()
	var n_fixa: PackedVector3Array = PackedVector3Array()
	var tris: PackedInt32Array = PackedInt32Array()

	func vert(p: Vector3, c: Color, n: Vector3 = Vector3.ZERO) -> int:
		var id: int = pts.size()
		pts.append(p)
		cols.append(c)
		n_fixa.append(n)
		return id

	func tri(a: int, b: int, c: int) -> void:
		if a == b or b == c or a == c:
			return
		var fn: Vector3 = (pts[c] - pts[a]).cross(pts[b] - pts[a])
		if fn.length_squared() < 1e-14:
			return
		tris.append(a)
		tris.append(b)
		tris.append(c)

	func quad(a: int, b: int, c: int, d: int) -> void:
		tri(a, b, c)
		tri(a, c, d)

	func gravar(o: Pintor, camada_alvo: int, sincronizar_bordas: bool = false) -> void:
		var nv: int = pts.size()
		if nv == 0 or tris.is_empty():
			return
		var n_acc: PackedVector3Array = PackedVector3Array()
		n_acc.resize(nv)
		for i: int in range(nv):
			n_acc[i] = Vector3.ZERO
		for t: int in range(0, tris.size(), 3):
			var a: int = tris[t]
			var b: int = tris[t + 1]
			var c: int = tris[t + 2]
			# Frente em Godot e CW vista de fora -> (C - A) x (B - A) aponta para fora.
			var fn: Vector3 = (pts[c] - pts[a]).cross(pts[b] - pts[a])
			n_acc[a] += fn
			n_acc[b] += fn
			n_acc[c] += fn
		var base: int = o.v.size()
		var alfa: float = float(camada_alvo) / 255.0
		var bn: Basis = o.origem.basis.inverse().transposed()
		var espelho: bool = o.origem.basis.determinant() < 0.0
		for i: int in range(nv):
			o.v.append(o.origem * pts[i])
			var nl: Vector3 = n_fixa[i] if n_fixa[i].length_squared() > 1e-8 else n_acc[i]
			var nw: Vector3 = (bn * nl).normalized() if nl.length_squared() > 1e-12 else Vector3.UP
			o.ns.append(nw)
			var cc: Color = cols[i]
			cc.a = alfa
			o.col.append(cc)
			if sincronizar_bordas:
				o.bordas.append(Vector2.ZERO)
		for t: int in range(0, tris.size(), 3):
			var a: int = base + tris[t]
			var b: int = base + tris[t + 1]
			var c: int = base + tris[t + 2]
			if espelho:
				o.ix.append(a)
				o.ix.append(c)
				o.ix.append(b)
			else:
				o.ix.append(a)
				o.ix.append(b)
				o.ix.append(c)


## Cor pintada com leve desvio frio nas sombras e quente nos realces (espaco linear).
static func _tom(base: Color, k: float) -> Color:
	if k < 1.0:
		var s: float = clampf(1.0 - k, 0.0, 1.0)
		return Color(
			base.r * k,
			base.g * k * (1.0 - 0.08 * s),
			base.b * k * (1.0 + 0.07 * s),
			base.a
		)
	var h: float = k - 1.0
	return Color(
		base.r * (k + 0.05 * h),
		base.g * (k + 0.01 * h),
		base.b * (k - 0.03 * h),
		base.a
	)


static func _pincel(x: float, z: float, fase: float) -> float:
	return 0.032 * sin(x * 18.3 + z * 12.1 + fase) + 0.018 * cos(x * 31.4 - z * 24.7 + fase * 1.7)


static func _catmull(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: float) -> Vector3:
	var t2: float = t * t
	var t3: float = t2 * t
	return 0.5 * (
		(2.0 * p1)
		+ (-p0 + p2) * t
		+ (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2
		+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3
	)


static func _amostrar_spline(ctrl: PackedVector3Array, n_out: int) -> PackedVector3Array:
	var nc: int = ctrl.size()
	var res: PackedVector3Array = PackedVector3Array()
	if nc < 2 or n_out < 2:
		return ctrl
	var segs: int = nc - 1
	for i: int in range(n_out):
		var u: float = float(i) / float(n_out - 1) * float(segs)
		var si: int = mini(int(floorf(u)), segs - 1)
		var lt: float = u - float(si)
		var p0: Vector3 = ctrl[maxi(si - 1, 0)]
		var p1: Vector3 = ctrl[si]
		var p2: Vector3 = ctrl[mini(si + 1, nc - 1)]
		var p3: Vector3 = ctrl[mini(si + 2, nc - 1)]
		res.append(_catmull(p0, p1, p2, p3, lt))
	return res


static func _amostrar_floats(vals: PackedFloat32Array, n_out: int) -> PackedFloat32Array:
	var nv: int = vals.size()
	var res: PackedFloat32Array = PackedFloat32Array()
	if nv < 2 or n_out < 2:
		return vals
	var segs: int = nv - 1
	for i: int in range(n_out):
		var u: float = float(i) / float(n_out - 1) * float(segs)
		var si: int = mini(int(floorf(u)), segs - 1)
		var lt: float = u - float(si)
		res.append(lerpf(vals[si], vals[si + 1], lt))
	return res


## Vincos de tecido fino: cristas estreitas e curvas com vales sombreados.
static func _dobras_camisa(x: float, z: float, borda: float, estilo: int, fase: float) -> Vector2:
	# Retorna Vector2(altura_y, intensidade_vinco_para_pintura).
	var cx: float = x + 0.035 * sin(z * 6.5 + fase)
	var cz: float = z + 0.025 * cos(x * 7.2 - fase)
	var soma: float = 0.0
	var sombra: float = 0.0
	if estilo == 1:
		# Camisa vermelha: 4 vincos curvos saindo do ombro direito rumo a barra esquerda.
		var d1: float = (cx * 0.76 + cz * 0.65 - 0.035) / 0.044
		var d2: float = (cx * 0.84 + cz * 0.54 + 0.085) / 0.040
		var d3: float = (cx * 0.42 - cz * 0.90 - 0.055) / 0.046
		var d4: float = (cx * 0.94 + cz * 0.34 - 0.140) / 0.038
		var f1: float = 0.024 * exp(-d1 * d1)
		var f2: float = 0.019 * exp(-d2 * d2)
		var f3: float = 0.017 * exp(-d3 * d3)
		var f4: float = 0.013 * exp(-d4 * d4)
		soma = f1 + f2 + f3 + f4
		# Vales logo ao lado das cristas dao leitura forte de tecido fino.
		sombra = 0.16 * (exp(-pow((d1 - 1.15), 2.0)) + exp(-pow((d2 + 1.1), 2.0)) + exp(-pow((d3 - 1.1), 2.0)))
	elif estilo == 2:
		# Camisa azul de botoes: vincos torcidos em S saindo da cintura direita.
		var d1: float = (cx * 0.64 - cz * 0.77 + 0.020) / 0.042
		var d2: float = (cx * 0.78 - cz * 0.62 - 0.095) / 0.040
		var d3: float = (cx * 0.45 + cz * 0.89 + 0.070) / 0.045
		var d4: float = (cx * 0.88 - cz * 0.47 + 0.140) / 0.036
		soma = 0.025 * exp(-d1 * d1) + 0.020 * exp(-d2 * d2) + 0.016 * exp(-d3 * d3) + 0.014 * exp(-d4 * d4)
		sombra = 0.17 * (exp(-pow((d1 + 1.1), 2.0)) + exp(-pow((d2 - 1.1), 2.0)) + exp(-pow((d3 + 1.1), 2.0)))
	else:
		# Camiseta verde amassada: vincos em leque convergindo para o canto dobrado.
		var d1: float = (cx * 0.86 + cz * 0.51 + 0.030) / 0.038
		var d2: float = (cx * 0.58 + cz * 0.81 - 0.060) / 0.042
		var d3: float = (cx * 0.28 - cz * 0.96 - 0.030) / 0.044
		var d4: float = (cx * 0.92 - cz * 0.38 - 0.110) / 0.036
		soma = 0.027 * exp(-d1 * d1) + 0.021 * exp(-d2 * d2) + 0.018 * exp(-d3 * d3) + 0.015 * exp(-d4 * d4)
		sombra = 0.18 * (exp(-pow((d1 - 1.1), 2.0)) + exp(-pow((d2 + 1.1), 2.0)) + exp(-pow((d3 - 1.1), 2.0)))
	var micro: float = 0.0032 * (0.5 + 0.5 * sin(cx * 26.0 - cz * 19.0 + fase))
	var miolo: float = lerpf(0.32, 1.0, smoothstep(0.0, 0.28, borda))
	var y: float = 0.0068 + (soma + micro) * miolo
	return Vector2(y, clampf(soma * 28.0 - sombra, -0.35, 1.0))


static func _ponto_camisa_2d(u: float, v: float, recorte_gola: float, estilo: int, fase: float) -> Vector2:
	var hw: float = 0.236
	if v < 0.42:
		hw = lerpf(0.244, 0.226, v / 0.42)
	elif v < 0.78:
		hw = lerpf(0.226, 0.248, (v - 0.42) / 0.36)
	else:
		hw = lerpf(0.248, 0.214, (v - 0.78) / 0.22)
	# Arredonda os cantos da bainha e dos ombros para eliminar pontas duras.
	var au: float = absf(u)
	var canto_bainha: float = (1.0 - smoothstep(0.0, 0.20, v)) * pow(au, 2.8)
	var canto_ombro: float = smoothstep(0.82, 1.0, v) * pow(au, 2.4)
	hw -= 0.044 * canto_bainha + 0.022 * canto_ombro
	if estilo == 3:
		hw *= 0.96
	var sinal_torcao: float = -1.0 if estilo == 2 else 1.0
	var torcao: float = sinal_torcao * (0.028 * sin(v * PI * 1.15 - 0.3 + fase * 0.25) + 0.016 * (v - 0.5))
	var x: float = u * hw + torcao
	var z_bainha: float = -0.298 + 0.019 * sin(u * 3.1 + 0.5 + fase) - 0.012 * cos(u * 5.0 - 0.3) + 0.015 * u * sinal_torcao
	# Recuo macio nos cantos da barra inferior.
	z_bainha += 0.028 * pow(au, 3.0)
	var queda_ombro: float = -0.040 * u * u
	var gola: float = 0.0
	if au < 0.42:
		# Curva em U bem redonda e aberta no topo (sem bico triangular).
		var c_ang: float = cos((au / 0.42) * PI * 0.5)
		gola = recorte_gola * pow(c_ang, 0.85) * (1.0 + 0.04 * sin(u * 5.0 + fase))
	var z_topo: float = 0.285 + queda_ombro - gola
	var z: float = lerpf(z_bainha, z_topo, v)
	return Vector2(x, z)


## Manga/perna tubular achatada ao longo de spline suave, com cava obliqua e punho aberto.
static func _manga_suave(
	m: MalhaSuave,
	ctrl_pts: PackedVector3Array,
	ctrl_rx: PackedFloat32Array,
	ctrl_ry: PackedFloat32Array,
	cor_cava: Color,
	cor_manga: Color,
	cor_punho: Color,
	n_passos: int,
	n_anel: int,
	fase: float,
	cava_inclinacao: float,
	incluir_punho_oco: bool
) -> void:
	var pontos: PackedVector3Array = _amostrar_spline(ctrl_pts, n_passos)
	var raios_x: PackedFloat32Array = _amostrar_floats(ctrl_rx, n_passos)
	var raios_y: PackedFloat32Array = _amostrar_floats(ctrl_ry, n_passos)
	var ns: int = pontos.size()
	if ns < 2:
		return

	var aneis: Array[PackedInt32Array] = []
	var ult_r: Vector3 = Vector3.RIGHT
	var ult_u: Vector3 = Vector3.UP
	var ult_t: Vector3 = Vector3.BACK
	for s: int in range(ns):
		var p: Vector3 = pontos[s]
		var tang: Vector3
		if s == 0:
			tang = (pontos[1] - pontos[0]).normalized()
		elif s == ns - 1:
			tang = (pontos[ns - 1] - pontos[ns - 2]).normalized()
		else:
			tang = (pontos[s + 1] - pontos[s - 1]).normalized()
		if tang.length_squared() < 1e-8:
			tang = Vector3.BACK
		var up_ref: Vector3 = Vector3.UP if absf(tang.y) < 0.92 else Vector3.RIGHT
		var dir_r: Vector3 = up_ref.cross(tang).normalized()
		var dir_u: Vector3 = tang.cross(dir_r).normalized()
		if dir_u.y < 0.0:
			dir_u = -dir_u
			dir_r = -dir_r
		ult_r = dir_r
		ult_u = dir_u
		ult_t = tang

		# Curvatura local para criar franzido e alargamento natural na dobra do cotovelo!
		var curv: float = 0.0
		if s > 0 and s < ns - 1:
			var t_ant: Vector3 = (pontos[s] - pontos[s - 1]).normalized()
			var t_dep: Vector3 = (pontos[s + 1] - pontos[s]).normalized()
			curv = clampf(1.0 - t_ant.dot(t_dep), 0.0, 1.0)
		var frac: float = float(s) / float(ns - 1)
		var rx: float = raios_x[s] * (1.0 + 0.35 * curv)
		var ry: float = raios_y[s] * (1.0 + 0.20 * curv)
		var prega: float = (0.0045 + 0.007 * curv) * (0.5 + 0.5 * sin(frac * TAU * 3.5 + fase)) * sin(frac * PI)
		# Mistura suave de cor na cava (s = 0..2) para integrar ao ombro sem corte duro.
		var k_cor: float = smoothstep(0.0, 0.24, frac)
		var c_seg: Color = cor_cava.lerp(cor_manga, k_cor)
		if frac > 0.87:
			c_seg = cor_punho
		# Cava obliqua e afilada em s = 0..2 para fundir no tronco sem degrau quadrado.
		var k_cava: float = 1.0 - smoothstep(0.0, 0.22, frac)
		var anel: PackedInt32Array = PackedInt32Array()
		for k: int in range(n_anel):
			var ang: float = TAU * float(k) / float(n_anel)
			var ca: float = cos(ang)
			var sa: float = sin(ang)
			var ay: float = sa * ry if sa >= 0.0 else sa * ry * 0.36
			var ond_ponta: float = 0.008 * sin(ang * 2.0 + fase) * smoothstep(0.75, 1.0, frac)
			var avanco_cava: float = k_cava * (ca * cava_inclinacao - maxf(0.0, sa) * 0.014)
			var vinco_topo: float = prega * maxf(0.0, sa) * (0.65 + 0.35 * cos(ang * 2.0 + fase))
			var pt: Vector3 = p + tang * (avanco_cava + ond_ponta) + dir_r * (ca * rx) + dir_u * (ay + vinco_topo)
			if k_cava > 0.01 and s == 0:
				# Funde suavemente a borda inicial dentro da superficie do ombro.
				pt.y = maxf(0.001, pt.y - 0.004 * k_cava)
			if pt.y < 0.001:
				pt.y = 0.001
			var luz: float = lerpf(0.68, 1.08, clampf(0.5 + 0.5 * sa, 0.0, 1.0))
			luz += 0.07 * sin(frac * TAU * 3.5 + fase) * maxf(0.0, sa) + _pincel(pt.x, pt.z, fase)
			# Sombra sutil da dobra interna no cotovelo.
			if curv > 0.05:
				luz *= lerpf(1.0, 0.84, curv * clampf(0.5 - 0.5 * sa, 0.0, 1.0))
			# Leve sombra de costura exatamente na linha da cava.
			if frac > 0.04 and frac < 0.16:
				luz *= 0.90
			anel.append(m.vert(pt, _tom(c_seg, luz)))
		aneis.append(anel)

	for s: int in range(ns - 1):
		var a0: PackedInt32Array = aneis[s]
		var a1: PackedInt32Array = aneis[s + 1]
		for k: int in range(n_anel):
			var k1: int = (k + 1) % n_anel
			m.quad(a0[k], a1[k], a1[k1], a0[k1])

	# Fecha o inicio interno na cava (escondido dentro do ombro).
	var centro_ini: int = m.vert(pontos[0], _tom(cor_cava, 0.72))
	var a_ini: PackedInt32Array = aneis[0]
	for k: int in range(n_anel):
		var k1: int = (k + 1) % n_anel
		m.tri(centro_ini, a_ini[k], a_ini[k1])

	if incluir_punho_oco:
		var p_fim: Vector3 = pontos[ns - 1]
		var rx_fim: float = raios_x[ns - 1]
		var ry_fim: float = raios_y[ns - 1]
		var anel_borda: PackedInt32Array = PackedInt32Array()
		var anel_fundo: PackedInt32Array = PackedInt32Array()
		var cor_dentro: Color = _tom(cor_manga, 0.30)
		for k: int in range(n_anel):
			var ang: float = TAU * float(k) / float(n_anel)
			var ca: float = cos(ang)
			var sa: float = sin(ang)
			var ay: float = sa * ry_fim if sa >= 0.0 else sa * ry_fim * 0.36
			var ond_ponta: float = 0.008 * sin(ang * 2.0 + fase)
			var pb: Vector3 = p_fim + ult_t * (0.005 + ond_ponta) + ult_r * (ca * rx_fim * 0.86) + ult_u * (ay * 0.76)
			var pf: Vector3 = p_fim - ult_t * 0.048 + ult_r * (ca * rx_fim * 0.58) + ult_u * (ay * 0.44)
			if pb.y < 0.0015:
				pb.y = 0.0015
			if pf.y < 0.0015:
				pf.y = 0.0015
			anel_borda.append(m.vert(pb, _tom(cor_punho, 0.66)))
			anel_fundo.append(m.vert(pf, cor_dentro))
		var a_ult: PackedInt32Array = aneis[ns - 1]
		for k: int in range(n_anel):
			var k1: int = (k + 1) % n_anel
			m.quad(a_ult[k], anel_borda[k], anel_borda[k1], a_ult[k1])
			m.quad(anel_borda[k], anel_fundo[k], anel_fundo[k1], anel_borda[k1])
		var centro_fundo: int = m.vert(p_fim - ult_t * 0.052, _tom(cor_manga, 0.25))
		for k: int in range(n_anel):
			var k1: int = (k + 1) % n_anel
			m.tri(centro_fundo, anel_fundo[k1], anel_fundo[k])


## Base de tronco drapeado com gola redonda, costas internas e etiqueta (reusada nas 3 camisas).
static func _tronco_camisa(
	m: MalhaSuave,
	o: Pintor,
	cor_corpo: Color,
	cor_gola: Color,
	estilo: int,
	fase: float
) -> void:
	var nu: int = 24
	var nv: int = 20
	var rec_frente: float = 0.115 if estilo == 2 else 0.095
	var topo_ids: Array[PackedInt32Array] = []
	var topo_pos: Array[PackedVector3Array] = []
	for iv: int in range(nv + 1):
		var v: float = float(iv) / float(nv)
		var linha_ids: PackedInt32Array = PackedInt32Array()
		var linha_pos: PackedVector3Array = PackedVector3Array()
		for iu: int in range(nu + 1):
			var u: float = lerpf(-1.0, 1.0, float(iu) / float(nu))
			var xz: Vector2 = _ponto_camisa_2d(u, v, rec_frente, estilo, fase)
			var dist_borda: float = minf(1.0 - absf(u), minf(v, 1.0 - v))
			var dy: Vector2 = _dobras_camisa(xz.x, xz.y, dist_borda, estilo, fase)
			var y: float = dy.x
			# Canto da bainha levemente levantado/ondulado conforme o estilo.
			if estilo == 1 and v < 0.18 and u > 0.20:
				var tb: float = (1.0 - v / 0.18) * clampf((u - 0.20) / 0.80, 0.0, 1.0)
				y += 0.011 * tb * tb
			elif estilo == 2 and v < 0.16 and u < -0.15:
				var tb2: float = (1.0 - v / 0.16) * clampf((-0.15 - u) / 0.85, 0.0, 1.0)
				y += 0.010 * tb2 * tb2
			var na_gola: bool = (iv == nv and absf(u) < 0.42)
			if na_gola:
				y = maxf(0.009, y * 0.72)
			var p3: Vector3 = Vector3(xz.x, y, xz.y)
			# Sombreamento pintado forte nos vincos e na costura da barra.
			var luz: float = lerpf(0.68, 1.15, clampf(0.38 + 0.62 * dy.y, 0.0, 1.0)) + _pincel(xz.x, xz.y, fase)
			if v > 0.04 and v < 0.10:
				luz *= 0.88
			elif v < 0.04:
				luz *= 1.05
			if dist_borda < 0.04 and not na_gola:
				luz *= 0.85
			# Carcela vertical sutil na camisa de botoes (estilo 2).
			if estilo == 2 and absf(u) < 0.085 and v > 0.35:
				y += 0.0025
				p3.y = y
				luz *= 1.05 if absf(u) < 0.055 else 0.82
			linha_ids.append(m.vert(p3, _tom(cor_corpo, luz)))
			linha_pos.append(p3)
		topo_ids.append(linha_ids)
		topo_pos.append(linha_pos)

	for iv: int in range(nv):
		for iu: int in range(nu):
			m.quad(topo_ids[iv][iu], topo_ids[iv][iu + 1], topo_ids[iv + 1][iu + 1], topo_ids[iv + 1][iu])

	# Contorno fechado + base assentada em y = 0.
	var borda_top: PackedInt32Array = PackedInt32Array()
	var borda_pts: PackedVector3Array = PackedVector3Array()
	for iu: int in range(nu + 1):
		borda_top.append(topo_ids[0][iu])
		borda_pts.append(topo_pos[0][iu])
	for iv: int in range(1, nv + 1):
		borda_top.append(topo_ids[iv][nu])
		borda_pts.append(topo_pos[iv][nu])
	for iu: int in range(nu - 1, -1, -1):
		borda_top.append(topo_ids[nv][iu])
		borda_pts.append(topo_pos[nv][iu])
	for iv: int in range(nv - 1, 0, -1):
		borda_top.append(topo_ids[iv][0])
		borda_pts.append(topo_pos[iv][0])

	var nb: int = borda_top.size()
	var borda_meio: PackedInt32Array = PackedInt32Array()
	var borda_bot: PackedInt32Array = PackedInt32Array()
	var centro_bot_xz: Vector2 = Vector2.ZERO
	for i: int in range(nb):
		var pt: Vector3 = borda_pts[i]
		centro_bot_xz += Vector2(pt.x, pt.z)
		var pm: Vector3 = Vector3(pt.x * 1.006, maxf(0.002, pt.y * 0.45), pt.z * 1.006)
		var pb: Vector3 = Vector3(pt.x * 0.992, 0.0, pt.z * 0.992)
		borda_meio.append(m.vert(pm, _tom(cor_corpo, 0.70)))
		borda_bot.append(m.vert(pb, _tom(cor_corpo, 0.54), Vector3.DOWN))
	centro_bot_xz /= float(nb)
	var centro_bot: int = m.vert(Vector3(centro_bot_xz.x, 0.0, centro_bot_xz.y), _tom(cor_corpo, 0.50), Vector3.DOWN)
	for i: int in range(nb):
		var j: int = (i + 1) % nb
		m.quad(borda_top[i], borda_meio[i], borda_meio[j], borda_top[j])
		m.quad(borda_meio[i], borda_bot[i], borda_bot[j], borda_meio[j])
		m.tri(centro_bot, borda_bot[j], borda_bot[i])

	# Interior do decote (costas da camisa vistas por dentro) + etiqueta creme.
	var ng: int = 12
	var gola_frente: PackedVector3Array = PackedVector3Array()
	var gola_costas: PackedVector3Array = PackedVector3Array()
	for i: int in range(ng + 1):
		var u: float = lerpf(-0.42, 0.42, float(i) / float(ng))
		var pf2: Vector2 = _ponto_camisa_2d(u, 1.0, rec_frente, estilo, fase)
		var pc2: Vector2 = _ponto_camisa_2d(u, 1.0, 0.020, estilo, fase)
		var dyf: Vector2 = _dobras_camisa(pf2.x, pf2.y, 0.0, estilo, fase)
		var yf: float = maxf(0.009, dyf.x * 0.72)
		gola_frente.append(Vector3(pf2.x, yf, pf2.y))
		gola_costas.append(Vector3(pc2.x, 0.006, pc2.y))

	var in_frente: PackedInt32Array = PackedInt32Array()
	var in_costas: PackedInt32Array = PackedInt32Array()
	for i: int in range(ng + 1):
		var pf: Vector3 = gola_frente[i]
		var pc: Vector3 = gola_costas[i]
		in_frente.append(m.vert(Vector3(pf.x, 0.004, pf.z), _tom(cor_corpo, 0.40), Vector3.UP))
		in_costas.append(m.vert(Vector3(pc.x, 0.006, pc.z), _tom(cor_corpo, 0.54), Vector3.UP))
	for i: int in range(ng):
		m.quad(in_frente[i], in_frente[i + 1], in_costas[i + 1], in_costas[i])

	var e_meio: int = ng >> 1
	var e_p0: Vector3 = gola_costas[e_meio - 1]
	var e_p1: Vector3 = gola_costas[e_meio + 1]
	var e_dir: Vector3 = (e_p1 - e_p0) * 0.36
	var e_mid: Vector3 = (e_p0 + e_p1) * 0.5
	var cor_etiq: Color = _tom(o.cor(o.PANO), 0.74)
	var et0: int = m.vert(Vector3(e_mid.x - e_dir.x, 0.0075, e_mid.z - 0.023), cor_etiq, Vector3.UP)
	var et1: int = m.vert(Vector3(e_mid.x + e_dir.x, 0.0075, e_mid.z - 0.023), cor_etiq, Vector3.UP)
	var et2: int = m.vert(Vector3(e_mid.x + e_dir.x, 0.0075, e_mid.z - 0.004), cor_etiq, Vector3.UP)
	var et3: int = m.vert(Vector3(e_mid.x - e_dir.x, 0.0075, e_mid.z - 0.004), cor_etiq, Vector3.UP)
	m.quad(et0, et1, et2, et3)

	# Debrum/colarinho em faixa achatada ao redor da gola.
	var anel_gola: PackedVector3Array = PackedVector3Array()
	for i: int in range(ng + 1):
		var pg: Vector3 = gola_frente[i]
		anel_gola.append(Vector3(pg.x, pg.y + 0.0015, pg.z))
	for i: int in range(ng - 1, 0, -1):
		var pc: Vector3 = gola_costas[i]
		anel_gola.append(Vector3(pc.x, 0.010, pc.z))
	var ng_tot: int = anel_gola.size()
	var ns_gola: int = 6
	var gola_ids: Array[PackedInt32Array] = []
	var larg_gola: float = 0.016 if estilo == 2 else 0.013
	for i: int in range(ng_tot):
		var p_prev: Vector3 = anel_gola[(i - 1 + ng_tot) % ng_tot]
		var p_cur: Vector3 = anel_gola[i]
		var p_next: Vector3 = anel_gola[(i + 1) % ng_tot]
		var tang: Vector3 = (p_next - p_prev).normalized()
		var dir_r: Vector3 = Vector3.UP.cross(tang).normalized()
		var dir_u: Vector3 = tang.cross(dir_r).normalized()
		if dir_u.y < 0.0:
			dir_u = -dir_u
			dir_r = -dir_r
		var ring: PackedInt32Array = PackedInt32Array()
		for k: int in range(ns_gola):
			var ang: float = TAU * float(k) / float(ns_gola)
			var pt: Vector3 = p_cur + dir_r * (cos(ang) * larg_gola) + dir_u * (sin(ang) * 0.0052)
			if pt.y < 0.002:
				pt.y = 0.002
			var luz_g: float = lerpf(0.72, 1.08, 0.5 + 0.5 * sin(ang))
			ring.append(m.vert(pt, _tom(cor_gola, luz_g)))
		gola_ids.append(ring)
	for i: int in range(ng_tot):
		var j: int = (i + 1) % ng_tot
		for k: int in range(ns_gola):
			var k1: int = (k + 1) % ns_gola
			m.quad(gola_ids[i][k], gola_ids[j][k], gola_ids[j][k1], gola_ids[i][k1])


static func _botao_pequeno(m: MalhaSuave, centro: Vector3, raio: float, cor_b: Color) -> void:
	var n: int = 8
	var top_c: int = m.vert(centro + Vector3(0.0, 0.0045, 0.0), _tom(cor_b, 1.08), Vector3.UP)
	var anel_t: PackedInt32Array = PackedInt32Array()
	var anel_b: PackedInt32Array = PackedInt32Array()
	for k: int in range(n):
		var ang: float = TAU * float(k) / float(n)
		var dx: float = cos(ang) * raio
		var dz: float = sin(ang) * raio
		anel_t.append(m.vert(centro + Vector3(dx, 0.0038, dz), _tom(cor_b, 0.96), Vector3.UP))
		anel_b.append(m.vert(centro + Vector3(dx * 1.05, 0.0, dz * 1.05), _tom(cor_b, 0.65)))
	for k: int in range(n):
		var k1: int = (k + 1) % n
		m.tri(top_c, anel_t[k], anel_t[k1])
		m.quad(anel_t[k], anel_b[k], anel_b[k1], anel_t[k1])


## Roupa 1 (vermelha): camisa com dobras em leque, manga esquerda solta e manga direita virada sobre o tronco.
static func camisa(o: Pintor, c: String, c2: String, variante: int = 1) -> void:
	var m: MalhaSuave = MalhaSuave.new()
	var cor_corpo: Color = o.cor(c)
	var cor_manga: Color = cor_corpo.lerp(o.cor(c2), 0.78)
	var cor_gola: Color = cor_corpo.lerp(o.cor(c2), 0.55)
	var fase: float = float(variante) * 1.37
	_tronco_camisa(m, o, cor_corpo, cor_gola, 1, fase)

	# Manga esquerda solta e suavemente franzida no chao (cava encaixada no ombro sem degrau).
	var m_esq_ctrl: PackedVector3Array = PackedVector3Array([
		Vector3(-0.160, 0.011, 0.178),
		Vector3(-0.258, 0.012, 0.156),
		Vector3(-0.345, 0.011, 0.106),
		Vector3(-0.415, 0.010, 0.042),
		Vector3(-0.455, 0.009, -0.028),
	])
	var m_esq_rx: PackedFloat32Array = PackedFloat32Array([0.098, 0.086, 0.076, 0.068, 0.062])
	var m_esq_ry: PackedFloat32Array = PackedFloat32Array([0.012, 0.012, 0.011, 0.011, 0.009])
	_manga_suave(m, m_esq_ctrl, m_esq_rx, m_esq_ry, cor_corpo, cor_manga, _tom(cor_corpo, 1.03), 13, 12, fase + 0.7, 0.008, true)

	# Manga direita virada/dobrada com cotovelo bem arredondado pousando sobre o tronco.
	var m_dir_ctrl: PackedVector3Array = PackedVector3Array([
		Vector3(0.160, 0.011, 0.180),
		Vector3(0.272, 0.012, 0.172),
		Vector3(0.360, 0.016, 0.145),
		Vector3(0.398, 0.025, 0.092),
		Vector3(0.348, 0.032, 0.042),
		Vector3(0.258, 0.029, 0.018),
		Vector3(0.168, 0.025, -0.008),
	])
	var m_dir_rx: PackedFloat32Array = PackedFloat32Array([0.098, 0.086, 0.075, 0.070, 0.072, 0.066, 0.060])
	var m_dir_ry: PackedFloat32Array = PackedFloat32Array([0.012, 0.012, 0.011, 0.011, 0.011, 0.010, 0.009])
	_manga_suave(m, m_dir_ctrl, m_dir_rx, m_dir_ry, cor_corpo, cor_manga, _tom(cor_corpo, 1.03), 15, 12, fase + 2.1, -0.008, true)

	m.gravar(o, 6, false)


## Roupa 2 (azul): camisa de botoes torcida no tapete, colarinho com abas e mangas em posicoes opostas.
static func camisa_botoes(o: Pintor, c: String, c2: String, variante: int = 2) -> void:
	var m: MalhaSuave = MalhaSuave.new()
	var cor_corpo: Color = o.cor(c)
	var cor_manga: Color = cor_corpo.lerp(o.cor(c2), 0.78)
	var cor_gola: Color = cor_corpo.lerp(o.cor(c2), 0.65)
	var fase: float = float(variante) * 1.91
	_tronco_camisa(m, o, cor_corpo, cor_gola, 2, fase)

	# 3 botoezinhos claros na carcela frontal (destacam-se bem sobre o tecido azul).
	var cor_bot: Color = _tom(o.cor(o.PANO), 0.92)
	for b_idx: int in range(3):
		var vb: float = 0.44 + float(b_idx) * 0.16
		var pb2: Vector2 = _ponto_camisa_2d(0.0, vb, 0.115, 2, fase)
		var dyb: Vector2 = _dobras_camisa(pb2.x, pb2.y, 0.45, 2, fase)
		_botao_pequeno(m, Vector3(pb2.x, dyb.x + 0.0022, pb2.y), 0.011, cor_bot)

	# Duas abinhas de colarinho dobradas sobre o peito.
	for lado: float in [-1.0, 1.0]:
		var p_in: Vector2 = _ponto_camisa_2d(lado * 0.12, 0.96, 0.115, 2, fase)
		var p_out: Vector2 = _ponto_camisa_2d(lado * 0.44, 0.98, 0.115, 2, fase)
		var p_ponta: Vector2 = _ponto_camisa_2d(lado * 0.30, 0.76, 0.115, 2, fase)
		var y_in: float = _dobras_camisa(p_in.x, p_in.y, 0.1, 2, fase).x + 0.008
		var y_out: float = _dobras_camisa(p_out.x, p_out.y, 0.1, 2, fase).x + 0.007
		var y_pt: float = _dobras_camisa(p_ponta.x, p_ponta.y, 0.25, 2, fase).x + 0.006
		var v0: int = m.vert(Vector3(p_in.x, y_in, p_in.y), _tom(cor_gola, 1.06), Vector3.UP)
		var v1: int = m.vert(Vector3(p_out.x, y_out, p_out.y), _tom(cor_gola, 0.96), Vector3.UP)
		var v2: int = m.vert(Vector3(p_ponta.x, y_pt, p_ponta.y), _tom(cor_gola, 1.12), Vector3.UP)
		if lado > 0.0:
			m.tri(v0, v2, v1)
		else:
			m.tri(v0, v1, v2)

	# Manga direita esticada para frente/fora.
	var m_dir_ctrl: PackedVector3Array = PackedVector3Array([
		Vector3(0.180, 0.011, 0.172),
		Vector3(0.275, 0.011, 0.195),
		Vector3(0.365, 0.010, 0.215),
		Vector3(0.445, 0.009, 0.195),
	])
	var m_dir_rx: PackedFloat32Array = PackedFloat32Array([0.086, 0.078, 0.070, 0.062])
	var m_dir_ry: PackedFloat32Array = PackedFloat32Array([0.012, 0.011, 0.010, 0.009])
	_manga_suave(m, m_dir_ctrl, m_dir_rx, m_dir_ry, cor_corpo, cor_manga, _tom(cor_gola, 1.02), 12, 12, fase + 1.1, -0.022, true)

	# Manga esquerda dobrada para baixo junto ao quadril (quase paralela ao tronco).
	var m_esq_ctrl: PackedVector3Array = PackedVector3Array([
		Vector3(-0.182, 0.011, 0.175),
		Vector3(-0.285, 0.013, 0.135),
		Vector3(-0.335, 0.014, 0.035),
		Vector3(-0.312, 0.012, -0.085),
		Vector3(-0.265, 0.010, -0.175),
	])
	var m_esq_rx: PackedFloat32Array = PackedFloat32Array([0.086, 0.078, 0.074, 0.068, 0.060])
	var m_esq_ry: PackedFloat32Array = PackedFloat32Array([0.012, 0.012, 0.011, 0.010, 0.009])
	_manga_suave(m, m_esq_ctrl, m_esq_rx, m_esq_ry, cor_corpo, cor_manga, _tom(cor_gola, 1.02), 14, 12, fase + 2.5, 0.022, true)

	m.gravar(o, 6, false)


## Roupa 3 (mostarda): calcao/bermuda largado no chao, cos elastico com cordao e duas pernas assimetricas.
static func calcao(o: Pintor, c: String, c2: String, variante: int = 3) -> void:
	var m: MalhaSuave = MalhaSuave.new()
	var cor_base: Color = o.cor(c)
	var cor_det: Color = cor_base.lerp(o.cor(c2), 0.85)
	var fase: float = float(variante) * 2.13

	# 1. Quadril + cos elastico (z de -0.02 ate +0.23).
	var nu: int = 20
	var nv: int = 12
	var topo_ids: Array[PackedInt32Array] = []
	var topo_pos: Array[PackedVector3Array] = []
	for iv: int in range(nv + 1):
		var v: float = float(iv) / float(nv)
		var linha_ids: PackedInt32Array = PackedInt32Array()
		var linha_pos: PackedVector3Array = PackedVector3Array()
		for iu: int in range(nu + 1):
			var u: float = lerpf(-1.0, 1.0, float(iu) / float(nu))
			var hw: float = lerpf(0.245, 0.210, v)
			var torc: float = 0.018 * sin(v * PI + 0.4)
			var x: float = u * hw + torc
			var z_baixo: float = -0.025 - 0.032 * absf(u)
			var z_cos: float = 0.235 - 0.022 * (1.0 - u * u)
			var z: float = lerpf(z_baixo, z_cos, v)
			# Pregas longitudinais saindo do cos elastico franzido!
			var franzido: float = 0.012 * (0.5 + 0.5 * cos(u * TAU * 3.0 + fase)) * smoothstep(0.15, 0.95, v)
			var d_diag: float = (x * 0.65 + z * 0.75 - 0.05) / 0.055
			var dobra_q: float = 0.018 * exp(-d_diag * d_diag)
			var borda: float = minf(1.0 - absf(u), minf(v, 1.0 - v))
			var y: float = 0.008 + (franzido + dobra_q) * lerpf(0.45, 1.0, smoothstep(0.0, 0.25, borda))
			# Faixa do cos elastico (v > 0.80) levemente mais alta e marcada.
			var no_cos: bool = v > 0.80
			if no_cos:
				y += 0.0045 * sin((v - 0.80) / 0.20 * PI)
			var p3: Vector3 = Vector3(x, y, z)
			var luz: float = lerpf(0.74, 1.14, clampf((y - 0.008) / 0.026, 0.0, 1.0)) + _pincel(x, z, fase)
			if v > 0.77 and v < 0.84:
				luz *= 0.84
			var cor_v: Color = cor_det if no_cos else cor_base
			# Bolso sutil aplicado no lado direito (u > 0.35, v in 0.20..0.68).
			if u > 0.38 and u < 0.82 and v > 0.20 and v < 0.66:
				p3.y += 0.0022
				cor_v = cor_det
				if u < 0.46 or u > 0.74 or v < 0.28:
					luz *= 0.86
			linha_ids.append(m.vert(p3, _tom(cor_v, luz)))
			linha_pos.append(p3)
		topo_ids.append(linha_ids)
		topo_pos.append(linha_pos)

	for iv: int in range(nv):
		for iu: int in range(nu):
			m.quad(topo_ids[iv][iu], topo_ids[iv][iu + 1], topo_ids[iv + 1][iu + 1], topo_ids[iv + 1][iu])

	# Contorno fechado + base em y = 0.
	var borda_top: PackedInt32Array = PackedInt32Array()
	var borda_pts: PackedVector3Array = PackedVector3Array()
	for iu: int in range(nu + 1):
		borda_top.append(topo_ids[0][iu])
		borda_pts.append(topo_pos[0][iu])
	for iv: int in range(1, nv + 1):
		borda_top.append(topo_ids[iv][nu])
		borda_pts.append(topo_pos[iv][nu])
	for iu: int in range(nu - 1, -1, -1):
		borda_top.append(topo_ids[nv][iu])
		borda_pts.append(topo_pos[nv][iu])
	for iv: int in range(nv - 1, 0, -1):
		borda_top.append(topo_ids[iv][0])
		borda_pts.append(topo_pos[iv][0])
	var nb: int = borda_top.size()
	var b_meio: PackedInt32Array = PackedInt32Array()
	var b_bot: PackedInt32Array = PackedInt32Array()
	var c_xz: Vector2 = Vector2.ZERO
	for i: int in range(nb):
		var pt: Vector3 = borda_pts[i]
		c_xz += Vector2(pt.x, pt.z)
		b_meio.append(m.vert(Vector3(pt.x * 1.005, maxf(0.002, pt.y * 0.45), pt.z * 1.005), _tom(cor_base, 0.70)))
		b_bot.append(m.vert(Vector3(pt.x * 0.992, 0.0, pt.z * 0.992), _tom(cor_base, 0.54), Vector3.DOWN))
	c_xz /= float(nb)
	var c_bot: int = m.vert(Vector3(c_xz.x, 0.0, c_xz.y), _tom(cor_base, 0.50), Vector3.DOWN)
	for i: int in range(nb):
		var j: int = (i + 1) % nb
		m.quad(borda_top[i], b_meio[i], b_meio[j], borda_top[j])
		m.quad(b_meio[i], b_bot[i], b_bot[j], b_meio[j])
		m.tri(c_bot, b_bot[j], b_bot[i])

	# Abertura da cintura atras do cos (interior escuro da parte de tras do cos).
	var in_f: PackedInt32Array = PackedInt32Array()
	var in_t: PackedInt32Array = PackedInt32Array()
	for iu: int in range(1, nu):
		var u: float = lerpf(-1.0, 1.0, float(iu) / float(nu))
		var pf: Vector3 = topo_pos[nv][iu]
		var z_tras: float = 0.252 - 0.014 * u * u
		in_f.append(m.vert(Vector3(pf.x, 0.004, pf.z), _tom(cor_base, 0.36), Vector3.UP))
		in_t.append(m.vert(Vector3(pf.x * 0.98, 0.009, z_tras), _tom(cor_det, 0.62), Vector3.UP))
	for i: int in range(in_f.size() - 1):
		m.quad(in_f[i], in_f[i + 1], in_t[i + 1], in_t[i])

	# Dois cordoezinhos claros saindo do centro do cos elastico (apoiados acima das dobras).
	var cor_cord: Color = _tom(o.cor(o.PANO), 0.96)
	var c1: PackedVector3Array = PackedVector3Array([
		Vector3(-0.010, 0.034, 0.205),
		Vector3(-0.034, 0.034, 0.145),
		Vector3(-0.020, 0.029, 0.088),
		Vector3(-0.052, 0.023, 0.042),
	])
	var c2_pts: PackedVector3Array = PackedVector3Array([
		Vector3(0.012, 0.034, 0.205),
		Vector3(0.044, 0.033, 0.158),
		Vector3(0.082, 0.030, 0.125),
		Vector3(0.102, 0.025, 0.080),
	])
	var rc: PackedFloat32Array = PackedFloat32Array([0.0065, 0.006, 0.0055, 0.0055])
	_manga_suave(m, c1, rc, rc, cor_cord, cor_cord, cor_cord, 8, 6, fase, 0.0, false)
	_manga_suave(m, c2_pts, rc, rc, cor_cord, cor_cord, cor_cord, 8, 6, fase + 1.0, 0.0, false)

	# 2. Perna esquerda: aberta e esticada diagonalmente para tras-esquerda.
	var p_esq_ctrl: PackedVector3Array = PackedVector3Array([
		Vector3(-0.118, 0.013, 0.015),
		Vector3(-0.148, 0.013, -0.095),
		Vector3(-0.185, 0.012, -0.205),
		Vector3(-0.215, 0.010, -0.295),
	])
	var p_esq_rx: PackedFloat32Array = PackedFloat32Array([0.128, 0.122, 0.116, 0.112])
	var p_esq_ry: PackedFloat32Array = PackedFloat32Array([0.015, 0.014, 0.013, 0.012])
	_manga_suave(m, p_esq_ctrl, p_esq_rx, p_esq_ry, cor_base, cor_base, cor_det, 11, 12, fase + 0.5, 0.018, true)

	# 3. Perna direita: dobrada/amassada mais curta e virada para fora.
	var p_dir_ctrl: PackedVector3Array = PackedVector3Array([
		Vector3(0.115, 0.013, 0.010),
		Vector3(0.145, 0.016, -0.085),
		Vector3(0.205, 0.018, -0.175),
		Vector3(0.285, 0.013, -0.220),
	])
	var p_dir_rx: PackedFloat32Array = PackedFloat32Array([0.126, 0.120, 0.116, 0.110])
	var p_dir_ry: PackedFloat32Array = PackedFloat32Array([0.015, 0.015, 0.014, 0.012])
	_manga_suave(m, p_dir_ctrl, p_dir_rx, p_dir_ry, cor_base, cor_base, cor_det, 12, 12, fase + 1.8, -0.018, true)

	m.gravar(o, 6, false)


## Roupa 4 (verde): camiseta de manga curta amassada com canto da barra dobrado sobre o tronco.
static func camiseta_dobrada(o: Pintor, c: String, c2: String, variante: int = 4) -> void:
	var m: MalhaSuave = MalhaSuave.new()
	var cor_corpo: Color = o.cor(c)
	var cor_manga: Color = cor_corpo.lerp(o.cor(c2), 0.72)
	var cor_gola: Color = cor_corpo.lerp(o.cor(c2), 0.55)
	var fase: float = float(variante) * 2.47
	_tronco_camisa(m, o, cor_corpo, cor_gola, 3, fase)

	# Manga curta esquerda aberta e caida.
	var m_esq_ctrl: PackedVector3Array = PackedVector3Array([
		Vector3(-0.180, 0.011, 0.172),
		Vector3(-0.265, 0.012, 0.155),
		Vector3(-0.335, 0.010, 0.118),
	])
	var m_esq_rx: PackedFloat32Array = PackedFloat32Array([0.090, 0.084, 0.078])
	var m_esq_ry: PackedFloat32Array = PackedFloat32Array([0.013, 0.012, 0.011])
	_manga_suave(m, m_esq_ctrl, m_esq_rx, m_esq_ry, cor_corpo, cor_manga, _tom(cor_corpo, 1.04), 9, 12, fase + 0.4, 0.020, true)

	# Manga curta direita meio virada/torcida para tras.
	var m_dir_ctrl: PackedVector3Array = PackedVector3Array([
		Vector3(0.180, 0.011, 0.175),
		Vector3(0.265, 0.015, 0.195),
		Vector3(0.320, 0.020, 0.240),
		Vector3(0.285, 0.022, 0.285),
	])
	var m_dir_rx: PackedFloat32Array = PackedFloat32Array([0.088, 0.080, 0.076, 0.070])
	var m_dir_ry: PackedFloat32Array = PackedFloat32Array([0.013, 0.013, 0.012, 0.011])
	_manga_suave(m, m_dir_ctrl, m_dir_rx, m_dir_ry, cor_corpo, cor_manga, _tom(cor_corpo, 1.04), 10, 12, fase + 1.9, -0.020, true)

	# Aba da barra inferior dobrada por cima do lado esquerdo do tronco (mostrando o avesso!).
	var cor_avesso: Color = _tom(cor_corpo, 0.78)
	var aba_grid: Array[PackedInt32Array] = []
	var aba_n: int = 6
	for iz: int in range(aba_n + 1):
		var tz: float = float(iz) / float(aba_n)
		var row: PackedInt32Array = PackedInt32Array()
		for ix: int in range(aba_n + 1):
			var tx: float = float(ix) / float(aba_n)
			# Triangulo suave dobrado da barra esquerda (-0.21, -0.26) ate (-0.01, -0.09).
			var px: float = lerpf(-0.215, -0.015, tx * (1.0 - 0.55 * tz))
			var pz: float = lerpf(-0.265, -0.085, tz * (1.0 - 0.35 * tx))
			var base_h: float = _dobras_camisa(px, pz, 0.3, 3, fase).x
			var arqueo: float = 0.010 * sin(tz * PI) + 0.006
			var py: float = base_h + arqueo
			var luz_a: float = lerpf(0.84, 1.08, sin(tz * PI * 0.7 + 0.2)) + _pincel(px, pz, fase)
			row.append(m.vert(Vector3(px, py, pz), _tom(cor_avesso, luz_a)))
		aba_grid.append(row)
	for iz: int in range(aba_n):
		for ix: int in range(aba_n):
			m.quad(aba_grid[iz][ix], aba_grid[iz][ix + 1], aba_grid[iz + 1][ix + 1], aba_grid[iz + 1][ix])

	m.gravar(o, 6, false)


## Meia amassada de tecido (camada 6): punho sanfonado oco, cano amassado, bolsa de calcanhar e biqueira de outra cor.
static func meia(o: Pintor, c: String, variante: int = 1) -> void:
	var m: MalhaSuave = MalhaSuave.new()
	var cor_base: Color = o.cor(c)
	# Calcanhar e ponta em outra cor harmoniosa com a paleta do quarto.
	var hex_det: String = o.PANO
	if c == "e7a545":
		hex_det = "b84c2c"
	elif c == o.AZ:
		hex_det = "f4d692"
	var cor_det: Color = o.cor(hex_det)
	var cor_punho: Color = o.cor(o.PANO)
	var fase: float = float(variante) * 1.73

	# Espinha curva da boca (0, 0, 0) -> cano (+Z) -> calcanhar (0, 0, 0.19) -> ponta (+0.14, 0, 0.22).
	var curva_lat: float = 0.014 * sin(fase)
	var ang_pe: float = 0.014 * cos(fase * 1.3)
	var ctrl: PackedVector3Array = PackedVector3Array([
		Vector3(0.0, 0.017, 0.000),
		Vector3(curva_lat, 0.019, 0.065),
		Vector3(-curva_lat * 0.6, 0.018, 0.132),
		Vector3(0.002, 0.020, 0.196),
		Vector3(0.072, 0.018, 0.214 + ang_pe * 0.5),
		Vector3(0.135, 0.015, 0.222 + ang_pe),
	])
	var ns: int = 16
	var n_anel: int = 12
	var pontos: PackedVector3Array = _amostrar_spline(ctrl, ns)
	var aneis: Array[PackedInt32Array] = []
	var ini_r: Vector3 = Vector3.RIGHT
	var ini_u: Vector3 = Vector3.UP
	var ini_t: Vector3 = Vector3.BACK
	var fim_r: Vector3 = Vector3.RIGHT
	var fim_u: Vector3 = Vector3.UP
	var fim_t: Vector3 = Vector3.RIGHT

	for s: int in range(ns):
		var p: Vector3 = pontos[s]
		var tang: Vector3
		if s == 0:
			tang = (pontos[1] - pontos[0]).normalized()
		elif s == ns - 1:
			tang = (pontos[ns - 1] - pontos[ns - 2]).normalized()
		else:
			tang = (pontos[s + 1] - pontos[s - 1]).normalized()
		var up_ref: Vector3 = Vector3.UP if absf(tang.y) < 0.92 else Vector3.RIGHT
		var dir_r: Vector3 = up_ref.cross(tang).normalized()
		var dir_u: Vector3 = tang.cross(dir_r).normalized()
		if dir_u.y < 0.0:
			dir_u = -dir_u
			dir_r = -dir_r
		if s == 0:
			ini_r = dir_r
			ini_u = dir_u
			ini_t = tang
		if s == ns - 1:
			fim_r = dir_r
			fim_u = dir_u
			fim_t = tang

		var frac: float = float(s) / float(ns - 1)
		# Largura e espessura achatada com amassado sanfonado no cano (frac 0.14..0.52).
		var rx: float = 0.044
		var ry: float = 0.022
		if frac < 0.15:
			rx = 0.048
			ry = 0.025
		elif frac < 0.52:
			var sanf: float = sin((frac - 0.15) / 0.37 * TAU * 3.0 + fase)
			rx = 0.044 + 0.007 * sanf
			ry = 0.021 + 0.005 * cos((frac - 0.15) / 0.37 * TAU * 3.0 + fase)
		elif frac < 0.68:
			rx = 0.046
			ry = 0.023
		else:
			var tp: float = (frac - 0.68) / 0.32
			rx = lerpf(0.044, 0.036, tp)
			ry = lerpf(0.022, 0.017, tp)

		# Na curva de +Z para +X, dir_r = UP x tang aponta para dentro (+X,-Z); -dir_r aponta para o calcanhar (-X,+Z)!
		var peso_calc: float = exp(-pow((frac - 0.58) / 0.095, 2.0))
		var peso_ponta: float = smoothstep(0.76, 0.86, frac)
		var anel: PackedInt32Array = PackedInt32Array()
		for k: int in range(n_anel):
			var ang: float = TAU * float(k) / float(n_anel)
			var ca: float = cos(ang)
			var sa: float = sin(ang)
			var ay: float = sa * ry if sa >= 0.0 else sa * ry * 0.45
			# Bolsa do calcanhar saliente no lado externo (-dir_r) da curva.
			var bolsa: float = -peso_calc * maxf(0.0, -ca) * 0.026
			# Micro-canelado no punho da meia.
			var canel: float = 0.0022 * sin(ang * 6.0) if frac < 0.16 else 0.0
			var pt: Vector3 = p + dir_r * (ca * (rx + canel) + bolsa) + dir_u * (ay + canel * 0.5)
			if pt.y < 0.001:
				pt.y = 0.001
			# Escolha de cor: punho (com listrinha), corpo, calcanhar contrastante, ponta contrastante.
			var c_seg: Color = cor_base
			if frac < 0.14:
				c_seg = cor_punho
			elif frac < 0.21:
				c_seg = cor_det
			elif peso_calc > 0.34 and ca < 0.20:
				c_seg = cor_base.lerp(cor_det, clampf((peso_calc - 0.30) * 1.9, 0.0, 1.0))
			elif peso_ponta > 0.01:
				c_seg = cor_base.lerp(cor_det, peso_ponta)
			var luz: float = lerpf(0.70, 1.12, clampf(0.5 + 0.5 * sa, 0.0, 1.0)) + _pincel(pt.x, pt.z, fase)
			if frac >= 0.15 and frac <= 0.52:
				luz += 0.10 * sin((frac - 0.15) / 0.37 * TAU * 3.0 + fase)
			anel.append(m.vert(pt, _tom(c_seg, luz)))
		aneis.append(anel)

	for s: int in range(ns - 1):
		var a0: PackedInt32Array = aneis[s]
		var a1: PackedInt32Array = aneis[s + 1]
		for k: int in range(n_anel):
			var k1: int = (k + 1) % n_anel
			m.quad(a0[k], a1[k], a1[k1], a0[k1])

	# Abertura real oca do punho em s = 0 (normal da boca aponta para -ini_t).
	var p0: Vector3 = pontos[0]
	var anel_borda: PackedInt32Array = PackedInt32Array()
	var anel_fundo: PackedInt32Array = PackedInt32Array()
	for k: int in range(n_anel):
		var ang: float = TAU * float(k) / float(n_anel)
		var ca: float = cos(ang)
		var sa: float = sin(ang)
		var ay: float = sa * 0.025 if sa >= 0.0 else sa * 0.025 * 0.45
		var pb: Vector3 = p0 - ini_t * 0.005 + ini_r * (ca * 0.041) + ini_u * (ay * 0.78)
		var pf: Vector3 = p0 + ini_t * 0.042 + ini_r * (ca * 0.028) + ini_u * (ay * 0.46)
		if pb.y < 0.0015:
			pb.y = 0.0015
		if pf.y < 0.0015:
			pf.y = 0.0015
		anel_borda.append(m.vert(pb, _tom(cor_punho, 0.70)))
		anel_fundo.append(m.vert(pf, _tom(cor_base, 0.28)))
	var a_ini: PackedInt32Array = aneis[0]
	for k: int in range(n_anel):
		var k1: int = (k + 1) % n_anel
		m.quad(anel_borda[k], a_ini[k], a_ini[k1], anel_borda[k1])
		m.quad(anel_fundo[k], anel_borda[k], anel_borda[k1], anel_fundo[k1])
	var c_fundo: int = m.vert(p0 + ini_t * 0.046, _tom(cor_base, 0.22))
	for k: int in range(n_anel):
		var k1: int = (k + 1) % n_anel
		m.tri(c_fundo, anel_fundo[k], anel_fundo[k1])

	# Calota arredondada da biqueira/ponta em s = ns - 1 (cor contrastante).
	var p_fim: Vector3 = pontos[ns - 1]
	var a_prev: PackedInt32Array = aneis[ns - 1]
	var esc_b: PackedFloat32Array = PackedFloat32Array([0.82, 0.52, 0.22])
	var av_b: PackedFloat32Array = PackedFloat32Array([0.013, 0.023, 0.029])
	for bi: int in range(3):
		var a_next: PackedInt32Array = PackedInt32Array()
		var esc: float = esc_b[bi]
		var av: float = av_b[bi]
		for k: int in range(n_anel):
			var ang: float = TAU * float(k) / float(n_anel)
			var ca: float = cos(ang)
			var sa: float = sin(ang)
			var ay: float = sa * 0.017 if sa >= 0.0 else sa * 0.017 * 0.45
			var pt: Vector3 = p_fim + fim_t * av + fim_r * (ca * 0.036 * esc) + fim_u * (ay * esc)
			if pt.y < 0.001:
				pt.y = 0.001
			var luz_b: float = lerpf(0.74, 1.10, clampf(0.5 + 0.5 * sa, 0.0, 1.0))
			a_next.append(m.vert(pt, _tom(cor_det, luz_b)))
		for k: int in range(n_anel):
			var k1: int = (k + 1) % n_anel
			m.quad(a_prev[k], a_next[k], a_next[k1], a_prev[k1])
		a_prev = a_next
	var ponta_c: int = m.vert(p_fim + fim_t * 0.032, _tom(cor_det, 0.96))
	for k: int in range(n_anel):
		var k1: int = (k + 1) % n_anel
		m.tri(ponta_c, a_prev[k1], a_prev[k])

	m.gravar(o, 6, false)


## Gera uma placa de capa dura com cantos arredondados/gastos, vinco de dobradica e ornamento pintado.
static func _placa_capa(
	m: MalhaSuave,
	y0: float,
	y1: float,
	hx: float,
	hz: float,
	cor_capa: Color,
	cor_gasto: Color,
	eh_topo: bool,
	fase: float,
	estilo_capa: int = 0
) -> void:
	var xs: PackedFloat32Array = PackedFloat32Array([
		-hx,
		-hx + 0.020,
		-hx + 0.028,
		-hx + 0.036,
		-hx + 0.056,
		0.0,
		hx - 0.028,
		hx - 0.014,
		hx,
	])
	var zs: PackedFloat32Array = PackedFloat32Array([
		-hz,
		-hz + 0.014,
		-hz + 0.030,
		0.0,
		hz - 0.030,
		hz - 0.014,
		hz,
	])
	var nx: int = xs.size()
	var nz: int = zs.size()
	var top_grid: Array[PackedInt32Array] = []
	var bot_grid: Array[PackedInt32Array] = []
	for iz: int in range(nz):
		var z_raw: float = zs[iz]
		var lt: PackedInt32Array = PackedInt32Array()
		var lb: PackedInt32Array = PackedInt32Array()
		for ix: int in range(nx):
			var x_raw: float = xs[ix]
			var x: float = x_raw
			var z: float = z_raw
			var canto_frente: float = clampf((x - (hx - 0.028)) / 0.028, 0.0, 1.0) * clampf((absf(z) - (hz - 0.030)) / 0.030, 0.0, 1.0)
			var canto_tras: float = clampf(((-hx + 0.020) - x) / 0.020, 0.0, 1.0) * clampf((absf(z) - (hz - 0.024)) / 0.024, 0.0, 1.0)
			if ix == nx - 1 and (iz == 0 or iz == nz - 1):
				x -= 0.009
				z -= signf(z) * 0.009
			elif ix == 0 and (iz == 0 or iz == nz - 1):
				z -= signf(z) * 0.005
			var yt: float = y1
			var yb: float = y0
			var desgaste: float = canto_frente * 0.62 + canto_tras * 0.34
			if eh_topo and ix == 2 and iz > 0 and iz < nz - 1:
				yt -= 0.0028
			elif not eh_topo and ix == 2 and iz > 0 and iz < nz - 1:
				yb += 0.0028
			if canto_frente > 0.25:
				if eh_topo:
					yt -= 0.0016 * canto_frente
				else:
					yb += 0.0016 * canto_frente
			var luz: float = 1.0 + _pincel(x, z, fase)
			if ix == 2:
				luz *= 0.62
			elif eh_topo:
				var no_painel: bool = (ix >= 4 and ix <= 6 and iz >= 2 and iz <= 4)
				var na_moldura: bool = ((ix == 4 or ix == 6) and iz >= 2 and iz <= 4) or ((iz == 2 or iz == 4) and ix >= 4 and ix <= 6)
				if na_moldura:
					luz *= 0.78
				elif no_painel:
					luz *= 1.12 if (estilo_capa % 2 == 0) else 0.90
				if estilo_capa % 3 == 1 and ix == 5 and iz == 3:
					luz *= 1.24
			var cor_v: Color = _tom(cor_capa, luz).lerp(cor_gasto, clampf(desgaste, 0.0, 0.60))
			if eh_topo and estilo_capa % 3 == 2 and canto_frente > 0.20:
				cor_v = _tom(cor_capa, 0.56).lerp(cor_gasto, 0.25)
			var cor_b: Color = _tom(cor_capa, 0.72).lerp(cor_gasto, clampf(desgaste * 0.6, 0.0, 0.38))
			lt.append(m.vert(Vector3(x, yt, z), cor_v if eh_topo else cor_b))
			lb.append(m.vert(Vector3(x, yb, z), cor_b if eh_topo else cor_v))
		top_grid.append(lt)
		bot_grid.append(lb)

	for iz: int in range(nz - 1):
		for ix: int in range(nx - 1):
			m.quad(top_grid[iz][ix], top_grid[iz][ix + 1], top_grid[iz + 1][ix + 1], top_grid[iz + 1][ix])
			m.quad(bot_grid[iz][ix], bot_grid[iz + 1][ix], bot_grid[iz + 1][ix + 1], bot_grid[iz][ix + 1])

	var per_t: PackedInt32Array = PackedInt32Array()
	var per_b: PackedInt32Array = PackedInt32Array()
	for ix: int in range(nx):
		per_t.append(top_grid[0][ix])
		per_b.append(bot_grid[0][ix])
	for iz: int in range(1, nz):
		per_t.append(top_grid[iz][nx - 1])
		per_b.append(bot_grid[iz][nx - 1])
	for ix: int in range(nx - 2, -1, -1):
		per_t.append(top_grid[nz - 1][ix])
		per_b.append(bot_grid[nz - 1][ix])
	for iz: int in range(nz - 2, 0, -1):
		per_t.append(top_grid[iz][0])
		per_b.append(bot_grid[iz][0])
	var np: int = per_t.size()
	for i: int in range(np):
		var j: int = (i + 1) % np
		m.quad(per_t[i], per_b[i], per_b[j], per_t[j])


## Livro fechado com capa entelada, cantos gastos, lombada redonda com nervuras e miolo com folhas nitidas.
static func livro_fechado(o: Pintor, c: String, h: float = 0.07, variante: int = 1) -> void:
	var hx: float = 0.15
	var hz: float = 0.20
	var esp: float = clampf(h * 0.125, 0.006, 0.010)
	var fase: float = float(variante) * 1.93
	var cor_capa: Color = o.cor(c)
	var cor_gasto: Color = o.cor("e3c99a")
	var cor_nervura: Color = _tom(cor_capa, 0.65)

	# 1. Capas e lombada em camada 6 (tecido encadernado).
	var mc: MalhaSuave = MalhaSuave.new()
	_placa_capa(mc, 0.0, esp, hx, hz, cor_capa, cor_gasto, false, fase, variante)
	_placa_capa(mc, h - esp, h, hx, hz, cor_capa, cor_gasto, true, fase + 0.5, variante)

	var zs_lomb: PackedFloat32Array = PackedFloat32Array([
		-hz + 0.005,
		-0.132, -0.120, -0.108,
		-0.012, 0.0, 0.012,
		0.108, 0.120, 0.132,
		hz - 0.005,
	])
	var nerv_h: PackedFloat32Array = PackedFloat32Array([
		0.0,
		0.0, 0.0045, 0.0,
		0.0, 0.0045, 0.0,
		0.0, 0.0045, 0.0,
		0.0,
	])
	var na: int = 8
	var nz_l: int = zs_lomb.size()
	var y_mid: float = h * 0.5
	var ry_lomb: float = h * 0.5 - 0.0015
	var rx_lomb: float = clampf(h * 0.30, 0.016, 0.025)
	var lomb_ids: Array[PackedInt32Array] = []
	for iz: int in range(nz_l):
		var z: float = zs_lomb[iz]
		var nh: float = nerv_h[iz]
		var ponta_z: float = 1.0 if (iz == 0 or iz == nz_l - 1) else 0.0
		var linha: PackedInt32Array = PackedInt32Array()
		for ia: int in range(na + 1):
			var ang: float = lerpf(PI * 0.5, -PI * 0.5, float(ia) / float(na))
			var x: float = -hx - cos(ang) * (rx_lomb + nh)
			var y: float = clampf(y_mid + sin(ang) * ry_lomb, 0.001, h - 0.001)
			var luz: float = lerpf(0.74, 1.12, 0.5 + 0.5 * sin(ang)) + _pincel(x, z, fase)
			var cv: Color = _tom(cor_capa, luz)
			if nh > 0.001:
				cv = cor_nervura.lerp(cv, 0.25)
			if ponta_z > 0.5:
				cv = cv.lerp(cor_gasto, 0.42)
			linha.append(mc.vert(Vector3(x, y, z), cv))
		lomb_ids.append(linha)

	for iz: int in range(nz_l - 1):
		for ia: int in range(na):
			mc.quad(lomb_ids[iz][ia], lomb_ids[iz + 1][ia], lomb_ids[iz + 1][ia + 1], lomb_ids[iz][ia + 1])

	var cor_cab: Color = o.cor(o.PANO).lerp(cor_capa, 0.35)
	var c_norte: int = mc.vert(Vector3(-hx + 0.003, y_mid, -hz + 0.005), _tom(cor_cab, 0.72), Vector3(0.0, 0.0, -1.0))
	var c_sul: int = mc.vert(Vector3(-hx + 0.003, y_mid, hz - 0.005), _tom(cor_cab, 0.76), Vector3(0.0, 0.0, 1.0))
	for ia: int in range(na):
		mc.tri(c_norte, lomb_ids[0][ia], lomb_ids[0][ia + 1])
		mc.tri(c_sul, lomb_ids[nz_l - 1][ia + 1], lomb_ids[nz_l - 1][ia])
	mc.gravar(o, 6, false)

	# 2. Miolo com 10 camadas nitidas de folhas (camada 0, papel creme sem veio de madeira).
	var mp: MalhaSuave = MalhaSuave.new()
	var cor_papel: Color = o.cor("f7ecd2")
	var x0: float = -hx + 0.004
	var x1: float = hx - 0.011
	var z0: float = -hz + 0.010
	var z1: float = hz - 0.010
	var y_inf: float = esp - 0.001
	var y_sup: float = h - esp + 0.001
	var nf: int = 10
	var aneis_p: Array[PackedInt32Array] = []
	for iy: int in range(nf + 1):
		var fy: float = float(iy) / float(nf)
		var y: float = lerpf(y_inf, y_sup, fy)
		var arco_x: float = -0.0055 * sin(fy * PI)
		var sulco: float = -0.0022 if (iy % 2 == 1) else 0.0014
		var degrau: float = sulco + 0.0012 * sin(float(iy) * 2.3 + fase)
		var degrau_z: float = sulco * 0.85 + 0.0010 * cos(float(iy) * 2.9 + fase)
		var ao_capa: float = lerpf(0.68, 1.04, pow(sin(fy * PI), 0.55))
		var listra: float = 0.78 if (iy % 2 == 1) else 1.06
		var k_folha: float = ao_capa * listra
		var ring: PackedInt32Array = PackedInt32Array()
		ring.append(mp.vert(Vector3(x0, y, z0 - degrau_z), _tom(cor_papel, k_folha * 0.84)))
		ring.append(mp.vert(Vector3(x1 + arco_x + degrau, y, z0 - degrau_z), _tom(cor_papel, k_folha * 0.96)))
		ring.append(mp.vert(Vector3(x1 + arco_x + degrau * 0.85, y, 0.0), _tom(cor_papel, k_folha * 1.02)))
		ring.append(mp.vert(Vector3(x1 + arco_x + degrau, y, z1 + degrau_z), _tom(cor_papel, k_folha * 0.95)))
		ring.append(mp.vert(Vector3(x0, y, z1 + degrau_z), _tom(cor_papel, k_folha * 0.84)))
		aneis_p.append(ring)

	for iy: int in range(nf):
		var r_bot: PackedInt32Array = aneis_p[iy]
		var r_top: PackedInt32Array = aneis_p[iy + 1]
		for k: int in range(4):
			mp.quad(r_top[k], r_bot[k], r_bot[k + 1], r_top[k + 1])

	mp.gravar(o, 0, false)

	# 3. Fita marcadora sutil nos livros 3 (curta na pilha) e 4 (pousada no chao).
	if variante == 3 or variante == 4:
		var mf: MalhaSuave = MalhaSuave.new()
		var cor_fita: Color = o.cor("b43c28") if variante == 3 else o.cor(o.OURO)
		var f_pts: PackedVector3Array
		if variante == 3:
			f_pts = PackedVector3Array([
				Vector3(0.02, h * 0.50, z1 - 0.010),
				Vector3(0.028, h * 0.44, z1 + 0.014),
				Vector3(0.036, h * 0.28, z1 + 0.022),
			])
		else:
			f_pts = PackedVector3Array([
				Vector3(0.02, h * 0.50, z1 - 0.010),
				Vector3(0.030, h * 0.38, z1 + 0.022),
				Vector3(0.048, 0.012, z1 + 0.052),
				Vector3(0.068, 0.003, z1 + 0.088),
			])
		var l_fita: float = 0.010
		var nf_s: int = f_pts.size()
		var esq_ids: PackedInt32Array = PackedInt32Array()
		var dir_ids: PackedInt32Array = PackedInt32Array()
		for i: int in range(nf_s):
			var p: Vector3 = f_pts[i]
			var k_f: float = lerpf(0.74, 1.06, float(i) / float(nf_s - 1))
			esq_ids.append(mf.vert(p + Vector3(-l_fita, 0.0, 0.0), _tom(cor_fita, k_f)))
			dir_ids.append(mf.vert(p + Vector3(l_fita, 0.0, 0.0), _tom(cor_fita, k_f * 0.94)))
		for i: int in range(nf_s - 1):
			mf.quad(esq_ids[i], dir_ids[i], dir_ids[i + 1], esq_ids[i + 1])
			mf.quad(esq_ids[i], esq_ids[i + 1], dir_ids[i + 1], dir_ids[i])
		mf.gravar(o, 6, false)


## Altura arqueada de uma pagina do livro aberto em funcao de x (-0.292..+0.292) e z (-0.188..+0.188).
static func _y_pagina_aberta(x: float, z: float) -> float:
	var lado: float = 1.0 if x >= 0.0 else -1.0
	var u: float = clampf(absf(x) / 0.292, 0.0, 1.0)
	var h_base: float = 0.034 if lado < 0.0 else 0.030
	var h_pico: float = 0.023 if lado < 0.0 else 0.021
	var subida: float = smoothstep(0.0, 0.30, u)
	var arco: float = sin(pow(u, 0.72) * PI)
	var onda_z: float = 0.0020 * sin(z * 13.5 + lado * 1.1) * u
	return lerpf(0.013, h_base, subida) + h_pico * arco + onda_z


## Altura da folha solta erguida sobre o lado esquerdo (canto superior-esquerdo levantado).
static func _y_folha_solta(u: float, z: float) -> float:
	var x_ref: float = -u * 0.280
	var y_base: float = _y_pagina_aberta(x_ref, z)
	var levanta_arco: float = 0.016 * sin(pow(u, 0.78) * PI)
	var canto_sup: float = smoothstep(0.35, 1.0, u) * smoothstep(0.05, -0.185, z) * 0.015
	return y_base + 0.002 + levanta_arco + canto_sup


## Desenha uma faixa retangular pintada acompanhando exatamente a curva de uma pagina do livro aberto.
static func _faixa_pagina(
	m: MalhaSuave,
	x0: float,
	x1: float,
	z0: float,
	z1: float,
	cor_tinta: Color,
	nx: int = 4,
	folha_solta: bool = false,
	elev: float = 0.0014
) -> void:
	var grid: Array[PackedInt32Array] = []
	for iz: int in range(2):
		var z: float = z0 if iz == 0 else z1
		var row: PackedInt32Array = PackedInt32Array()
		for ix: int in range(nx + 1):
			var tx: float = float(ix) / float(nx)
			var x: float = lerpf(x0, x1, tx)
			var y: float
			if folha_solta:
				var u_s: float = clampf(-x / 0.280, 0.0, 1.0)
				var xr: float = -0.280 * u_s + 0.022 * pow(u_s, 2.2)
				y = _y_folha_solta(u_s, z) + elev
				x = xr
			else:
				y = _y_pagina_aberta(x, z) + elev
			var ao_v: float = lerpf(0.70, 1.02, smoothstep(0.0, 0.06, absf(x)))
			row.append(m.vert(Vector3(x, y, z), _tom(cor_tinta, ao_v), Vector3.UP))
		grid.append(row)
	for ix: int in range(nx):
		m.quad(grid[0][ix], grid[0][ix + 1], grid[1][ix + 1], grid[1][ix])


## Poligono convexo (em sentido horario visto de +Y) projetado sobre a pagina direita arqueada.
static func _poli_pagina_dir(m: MalhaSuave, pts2d: PackedVector2Array, cor_tinta: Color, elev: float) -> void:
	var n: int = pts2d.size()
	if n < 3:
		return
	var cx: float = 0.0
	var cz: float = 0.0
	for p: Vector2 in pts2d:
		cx += p.x
		cz += p.y
	cx /= float(n)
	cz /= float(n)
	var cid: int = m.vert(Vector3(cx, _y_pagina_aberta(cx, cz) + elev, cz), _tom(cor_tinta, 1.03), Vector3.UP)
	var ids: PackedInt32Array = PackedInt32Array()
	for p: Vector2 in pts2d:
		ids.append(m.vert(Vector3(p.x, _y_pagina_aberta(p.x, p.y) + elev, p.y), _tom(cor_tinta, 0.96), Vector3.UP))
	for i: int in range(n):
		var j: int = (i + 1) % n
		var p1: Vector2 = pts2d[i]
		var p2: Vector2 = pts2d[j]
		var area: float = (p1.x - cx) * (p2.y - cz) - (p1.y - cz) * (p2.x - cx)
		if area >= 0.0:
			m.tri(cid, ids[i], ids[j])
		else:
			m.tri(cid, ids[j], ids[i])


## Livro aberto com capa vermelha e lombada por baixo, miolos arqueados em camadas, folha solta e ilustracao.
static func livro_aberto(o: Pintor) -> void:
	var hx_c: float = 0.320
	var hz_c: float = 0.210
	var esp_c: float = 0.009
	var cor_capa: Color = o.cor("b43c28")
	var cor_gasto: Color = o.cor("e3c594")

	# 1. Capa aberta com lombada achatada por baixo e cantos gastos (camada 6).
	var mc: MalhaSuave = MalhaSuave.new()
	var xs_c: PackedFloat32Array = PackedFloat32Array([
		-hx_c, -hx_c + 0.015, -0.16, -0.032, 0.0, 0.032, 0.16, hx_c - 0.015, hx_c
	])
	var zs_c: PackedFloat32Array = PackedFloat32Array([
		-hz_c, -hz_c + 0.015, 0.0, hz_c - 0.015, hz_c
	])
	var nxc: int = xs_c.size()
	var nzc: int = zs_c.size()
	var ct_grid: Array[PackedInt32Array] = []
	var cb_grid: Array[PackedInt32Array] = []
	for iz: int in range(nzc):
		var zr: float = zs_c[iz]
		var lt: PackedInt32Array = PackedInt32Array()
		var lb: PackedInt32Array = PackedInt32Array()
		for ix: int in range(nxc):
			var x: float = xs_c[ix]
			var z: float = zr
			var canto: bool = (ix == 0 or ix == nxc - 1) and (iz == 0 or iz == nzc - 1)
			if canto:
				x -= signf(x) * 0.009
				z -= signf(z) * 0.009
			var dist_c: float = clampf((absf(x) - (hx_c - 0.025)) / 0.025, 0.0, 1.0) * clampf((absf(z) - (hz_c - 0.025)) / 0.025, 0.0, 1.0)
			# Leve abaulamento na lombada central (em y = 0.0) e capas subindo 2 mm nas pontas.
			var yb: float = 0.0022 * smoothstep(0.03, hx_c, absf(x))
			var yt: float = yb + (esp_c * 0.85 if absf(x) < 0.025 else esp_c)
			var luz: float = (0.72 if absf(x) < 0.035 else 1.0) + _pincel(x, z, 3.1)
			var cv: Color = _tom(cor_capa, luz).lerp(cor_gasto, clampf(dist_c * 0.55, 0.0, 0.55))
			lt.append(mc.vert(Vector3(x, yt, z), cv))
			lb.append(mc.vert(Vector3(x, yb, z), _tom(cor_capa, 0.62), Vector3.DOWN))
		ct_grid.append(lt)
		cb_grid.append(lb)

	for iz: int in range(nzc - 1):
		for ix: int in range(nxc - 1):
			mc.quad(ct_grid[iz][ix], ct_grid[iz][ix + 1], ct_grid[iz + 1][ix + 1], ct_grid[iz + 1][ix])
			mc.quad(cb_grid[iz][ix], cb_grid[iz + 1][ix], cb_grid[iz + 1][ix + 1], cb_grid[iz][ix + 1])

	var pt_c: PackedInt32Array = PackedInt32Array()
	var pb_c: PackedInt32Array = PackedInt32Array()
	for ix: int in range(nxc):
		pt_c.append(ct_grid[0][ix]); pb_c.append(cb_grid[0][ix])
	for iz: int in range(1, nzc):
		pt_c.append(ct_grid[iz][nxc - 1]); pb_c.append(cb_grid[iz][nxc - 1])
	for ix: int in range(nxc - 2, -1, -1):
		pt_c.append(ct_grid[nzc - 1][ix]); pb_c.append(cb_grid[nzc - 1][ix])
	for iz: int in range(nzc - 2, 0, -1):
		pt_c.append(ct_grid[iz][0]); pb_c.append(cb_grid[iz][0])
	var npc: int = pt_c.size()
	for i: int in range(npc):
		var j: int = (i + 1) % npc
		mc.quad(pt_c[i], pb_c[i], pb_c[j], pt_c[j])

	# Fita marcadora dourada saindo do centro para a base (+Z).
	var cor_fita: Color = o.cor(o.OURO)
	var f_pts: PackedVector3Array = PackedVector3Array([
		Vector3(0.0, 0.015, -0.02),
		Vector3(0.004, 0.015, 0.09),
		Vector3(0.014, 0.014, 0.19),
		Vector3(0.032, 0.008, 0.245),
		Vector3(0.056, 0.004, 0.285),
	])
	var fe_ids: PackedInt32Array = PackedInt32Array()
	var fd_ids: PackedInt32Array = PackedInt32Array()
	for i: int in range(f_pts.size()):
		var p: Vector3 = f_pts[i]
		var kf: float = lerpf(0.75, 1.08, float(i) / float(f_pts.size() - 1))
		fe_ids.append(mc.vert(p + Vector3(-0.008, 0.0, 0.0), _tom(cor_fita, kf), Vector3.UP))
		fd_ids.append(mc.vert(p + Vector3(0.008, 0.0, 0.0), _tom(cor_fita, kf * 0.94), Vector3.UP))
	for i: int in range(f_pts.size() - 1):
		mc.quad(fe_ids[i], fd_ids[i], fd_ids[i + 1], fe_ids[i + 1])
	mc.gravar(o, 6, false)

	# 2. Blocos de folhas esquerdo e direito arqueados (camada 0, papel creme sem veio de madeira).
	var mp: MalhaSuave = MalhaSuave.new()
	var cor_pag_esq: Color = o.cor("f7ecd2")
	var cor_pag_dir: Color = o.cor("fff5dc")
	var hx_p: float = 0.292
	var hz_p: float = 0.188
	var nu_p: int = 20
	var nz_p: int = 10
	var top_p: Array[PackedInt32Array] = []
	var top_xyz: Array[PackedVector3Array] = []
	for iz: int in range(nz_p + 1):
		var z: float = lerpf(-hz_p, hz_p, float(iz) / float(nz_p))
		var row: PackedInt32Array = PackedInt32Array()
		var rpos: PackedVector3Array = PackedVector3Array()
		for ix: int in range(nu_p + 1):
			var tx: float = lerpf(-1.0, 1.0, float(ix) / float(nu_p))
			var x: float = tx * hx_p
			var y: float = _y_pagina_aberta(x, z)
			var c_base: Color = cor_pag_esq if x < 0.0 else cor_pag_dir
			# Sombra forte no vale do vinco central (x perto de 0) e leve escurecimento nas bordas.
			var ao_vinco: float = lerpf(0.50, 1.04, smoothstep(0.0, 0.075, absf(x)))
			var ao_borda: float = lerpf(0.92, 1.0, smoothstep(0.0, 0.03, hz_p - absf(z)))
			# Sombra pintada projetada pela folha solta no lado esquerdo.
			var sombra_solta: float = 1.0
			if x < -0.02:
				sombra_solta = lerpf(0.76, 1.0, smoothstep(-0.27, -0.04, x) * 0.5 + 0.35)
			var luz: float = ao_vinco * ao_borda * sombra_solta + _pincel(x, z, 1.5) * 0.45
			var p3: Vector3 = Vector3(x, y, z)
			row.append(mp.vert(p3, _tom(c_base, luz)))
			rpos.append(p3)
		top_p.append(row)
		top_xyz.append(rpos)

	for iz: int in range(nz_p):
		for ix: int in range(nu_p):
			mp.quad(top_p[iz][ix], top_p[iz][ix + 1], top_p[iz + 1][ix + 1], top_p[iz + 1][ix])

	# Laterais em 7 camadas de folhas acompanhando o arco ate a capa embaixo.
	var per_xyz: PackedVector3Array = PackedVector3Array()
	for ix: int in range(nu_p + 1):
		per_xyz.append(top_xyz[0][ix])
	for iz: int in range(1, nz_p + 1):
		per_xyz.append(top_xyz[iz][nu_p])
	for ix: int in range(nu_p - 1, -1, -1):
		per_xyz.append(top_xyz[nz_p][ix])
	for iz: int in range(nz_p - 1, 0, -1):
		per_xyz.append(top_xyz[iz][0])
	var nper: int = per_xyz.size()
	var ncam: int = 7
	var aneis_lat: Array[PackedInt32Array] = []
	for ic: int in range(ncam + 1):
		var fc: float = float(ic) / float(ncam)
		var listra: float = 0.78 if (ic % 2 == 1) else 1.03
		var ao_bot: float = lerpf(0.72, 1.0, pow(fc, 0.45))
		var ring: PackedInt32Array = PackedInt32Array()
		for k: int in range(nper):
			var pt: Vector3 = per_xyz[k]
			var y_chao: float = 0.0085
			var y: float = lerpf(y_chao, pt.y, fc)
			# Leve escalonamento das folhas para fora conforme desce (efeito real de paginas abertas!).
			var recuo: float = (1.0 - fc) * 0.008 * smoothstep(0.05, hx_p, absf(pt.x))
			var sulco: float = (-0.0014 if (ic % 2 == 1) else 0.0010) * (1.0 if ic > 0 and ic < ncam else 0.0)
			var px: float = pt.x - signf(pt.x) * (recuo - sulco) if absf(pt.x) > 0.02 else pt.x
			var pz: float = pt.z + signf(pt.z) * sulco if absf(pt.z) > hz_p * 0.9 else pt.z
			var ao_v: float = lerpf(0.54, 1.0, smoothstep(0.0, 0.05, absf(pt.x)))
			ring.append(mp.vert(Vector3(px, y, pz), _tom(cor_pag_esq, listra * ao_bot * ao_v)))
		aneis_lat.append(ring)

	for ic: int in range(ncam):
		var r_bot: PackedInt32Array = aneis_lat[ic]
		var r_top: PackedInt32Array = aneis_lat[ic + 1]
		for k: int in range(nper):
			var k1: int = (k + 1) % nper
			mp.quad(r_top[k], r_bot[k], r_bot[k1], r_top[k1])

	# 3. Folha solta arqueada e com canto superior levantado sobre o lado esquerdo!
	var fs_nu: int = 12
	var fs_nz: int = 8
	var fs_top: Array[PackedInt32Array] = []
	var fs_bot: Array[PackedInt32Array] = []
	for iz: int in range(fs_nz + 1):
		var z: float = lerpf(-hz_p + 0.002, hz_p - 0.002, float(iz) / float(fs_nz))
		var rt: PackedInt32Array = PackedInt32Array()
		var rb: PackedInt32Array = PackedInt32Array()
		for ix: int in range(fs_nu + 1):
			# ix cresce de -X (u=1) ate 0 (u=0) para manter o mesmo winding (+X, +Z -> +Y)!
			var u: float = lerpf(1.0, 0.0, float(ix) / float(fs_nu))
			var x: float = -0.280 * u + 0.022 * pow(u, 2.2)
			var y: float = _y_folha_solta(u, z)
			var ao_v: float = lerpf(0.56, 1.07, smoothstep(0.0, 0.25, u))
			var p_t: Vector3 = Vector3(x, y, z)
			var p_b: Vector3 = Vector3(x, y - 0.0014, z)
			rt.append(mp.vert(p_t, _tom(cor_pag_dir, ao_v + _pincel(x, z, 2.2) * 0.35)))
			rb.append(mp.vert(p_b, _tom(cor_pag_esq, ao_v * 0.78)))
		fs_top.append(rt)
		fs_bot.append(rb)
	for iz: int in range(fs_nz):
		for ix: int in range(fs_nu):
			mp.quad(fs_top[iz][ix], fs_top[iz][ix + 1], fs_top[iz + 1][ix + 1], fs_top[iz + 1][ix])
			mp.quad(fs_bot[iz][ix], fs_bot[iz + 1][ix], fs_bot[iz + 1][ix + 1], fs_bot[iz][ix + 1])

	# 4. Linhas estilizadas na folha esquerda (sem letras) e ilustracao de barquinho na direita!
	var cor_tinta: Color = o.cor("6a5644")
	var cor_vinheta: Color = o.cor("c78a34")
	_faixa_pagina(mp, -0.225, -0.055, -0.140, -0.118, cor_vinheta, 8, true, 0.0024)
	var zs_lin: PackedFloat32Array = PackedFloat32Array([-0.088, -0.058, -0.028, 0.012, 0.042, 0.072, 0.102])
	var xs_fim: PackedFloat32Array = PackedFloat32Array([-0.060, -0.052, -0.095, -0.056, -0.052, -0.068, -0.118])
	for li: int in range(zs_lin.size()):
		var x_ini: float = -0.215 if (li == 0 or li == 3) else -0.232
		_faixa_pagina(mp, x_ini, xs_fim[li], zs_lin[li], zs_lin[li] + 0.008, cor_tinta, 8, true, 0.0024)

	# Ilustracao pintada na pagina direita (topo em -Z, base em +Z): ceu, sol redondo, mar e barquinho!
	# Camada 1 (elev 0.0012): ceu e faixas de mar sem sobreposicao (zero z-fighting).
	_faixa_pagina(mp, 0.048, 0.252, -0.148, 0.016, o.cor("d7e7ee"), 6, false, 0.0012)
	_faixa_pagina(mp, 0.048, 0.252, 0.016, 0.066, o.cor("4878a8"), 6, false, 0.0012)
	_faixa_pagina(mp, 0.048, 0.252, 0.066, 0.106, o.cor(o.AZ), 6, false, 0.0012)
	# Camada 2 (elev 0.0022): sol redondo de 10 lados e casco trapezio do barquinho.
	var sol_pts: PackedVector2Array = PackedVector2Array()
	for k: int in range(10):
		var ang: float = TAU * float(k) / 10.0
		sol_pts.append(Vector2(0.208 + cos(ang) * 0.021, -0.104 + sin(ang) * 0.021))
	_poli_pagina_dir(mp, sol_pts, o.cor(o.OURO), 0.0022)
	var casco_pts: PackedVector2Array = PackedVector2Array([
		Vector2(0.094, -0.002),
		Vector2(0.200, -0.002),
		Vector2(0.180, 0.032),
		Vector2(0.114, 0.032),
	])
	_poli_pagina_dir(mp, casco_pts, o.cor("b43c28"), 0.0022)
	# Camada 3 (elev 0.0031): mastro e duas velas triangulares creme.
	_faixa_pagina(mp, 0.144, 0.150, -0.104, 0.000, o.cor(o.ESC), 2, false, 0.0031)
	var vela_dir: PackedVector2Array = PackedVector2Array([
		Vector2(0.151, -0.098),
		Vector2(0.198, -0.012),
		Vector2(0.151, -0.012),
	])
	var vela_esq: PackedVector2Array = PackedVector2Array([
		Vector2(0.142, -0.080),
		Vector2(0.142, -0.014),
		Vector2(0.104, -0.014),
	])
	_poli_pagina_dir(mp, vela_dir, o.cor(o.PANO), 0.0031)
	_poli_pagina_dir(mp, vela_esq, o.cor("f2ddb0"), 0.0031)
	# Duas faixinhas de legenda abaixo do quadro (sem letras).
	_faixa_pagina(mp, 0.068, 0.232, 0.124, 0.132, cor_tinta, 5, false, 0.0014)
	_faixa_pagina(mp, 0.092, 0.206, 0.144, 0.152, cor_tinta, 4, false, 0.0014)

	mp.gravar(o, 0, false)


## Posicao 3D sobre uma folha fina com um canto levantado/enrolado (sempre y >= 0.0015).
static func _pos_papel(x: float, z: float, idx: int) -> Vector3:
	var hx: float = 0.12
	var hz: float = 0.16
	var cx: float = 1.0 if (idx % 2 == 0) else -1.0
	var cz: float = -1.0 if ((idx >> 1) % 2 == 0) else 1.0
	var ux: float = x / hx
	var uz: float = z / hz
	var diag: float = clampf((cx * ux + cz * uz - 0.45) / 1.55, 0.0, 1.0)
	var curva: float = pow(diag, 2.05)
	var h_canto: float = 0.024 + 0.005 * sin(float(idx) * 2.1)
	var onda: float = 0.0018 * (0.5 + 0.5 * sin(ux * 3.2 + uz * 2.5 + float(idx) * 1.4))
	# Pequeno puxao horizontal no canto que enrola.
	var px: float = x - cx * 0.009 * curva
	var pz: float = z - cz * 0.011 * curva
	var py: float = 0.0016 + onda * (1.0 - diag * 0.5) + h_canto * curva
	return Vector3(px, py, pz)


## Traço fino de lapis de cor seguindo a folha curva, com leve tremor manual e variacao de pressao.
static func _traco_lapis(
	m: MalhaSuave,
	pts2d: PackedVector2Array,
	larg: float,
	cor_lapis: Color,
	cor_papel: Color,
	idx: int,
	elev: float,
	seed_v: float
) -> void:
	var n: int = pts2d.size()
	if n < 2:
		return
	var hw: float = larg * 0.5
	for i: int in range(n - 1):
		var a2: Vector2 = pts2d[i]
		var b2: Vector2 = pts2d[i + 1]
		var dist: float = a2.distance_to(b2)
		if dist < 1e-5:
			continue
		var sub: int = clampi(int(ceilf(dist / 0.022)), 1, 6)
		var dir2: Vector2 = (b2 - a2) / dist
		var perp: Vector2 = Vector2(-dir2.y, dir2.x)
		var esq_prev: int = -1
		var dir_prev: int = -1
		for s: int in range(sub + 1):
			var t: float = float(s) / float(sub)
			var p_mid: Vector2 = a2.lerp(b2, t)
			var miolo_t: float = sin(t * PI)
			var tremor: float = 0.0014 * sin(float(i * 7 + s) * 2.9 + seed_v) * miolo_t
			p_mid += perp * tremor
			var p_esq: Vector2 = p_mid - perp * hw
			var p_dir: Vector2 = p_mid + perp * hw
			var v_esq: Vector3 = _pos_papel(p_esq.x, p_esq.y, idx) + Vector3(0.0, elev, 0.0)
			var v_dir: Vector3 = _pos_papel(p_dir.x, p_dir.y, idx) + Vector3(0.0, elev, 0.0)
			# Pressao irregular de lapis de cor (leve mistura com o papel).
			var pressao: float = clampf(0.76 + 0.22 * sin(float(i * 5 + s) * 3.7 + seed_v), 0.58, 1.0)
			var c_l: Color = cor_papel.lerp(cor_lapis, pressao)
			var e_id: int = m.vert(v_esq, _tom(c_l, 1.02), Vector3.UP)
			var d_id: int = m.vert(v_dir, _tom(c_l, 0.96), Vector3.UP)
			if s > 0:
				m.quad(esq_prev, e_id, d_id, dir_prev)
			esq_prev = e_id
			dir_prev = d_id


## Disco/oval suave a lapis de cor (para sol, olhos, bolhas, cabeca, miolo) sobre a folha curva.
static func _disco_papel(
	m: MalhaSuave,
	centro: Vector2,
	rx: float,
	rz: float,
	cor_tinta: Color,
	cor_papel: Color,
	idx: int,
	elev: float,
	lados: int = 10,
	transp: float = 0.78
) -> void:
	var c_mix: Color = cor_papel.lerp(cor_tinta, transp)
	var cid: int = m.vert(_pos_papel(centro.x, centro.y, idx) + Vector3(0.0, elev, 0.0), _tom(c_mix, 1.04), Vector3.UP)
	var ids: PackedInt32Array = PackedInt32Array()
	for k: int in range(lados):
		var ang: float = TAU * float(k) / float(lados)
		var jitter: float = 1.0 + 0.05 * sin(ang * 3.0 + float(idx))
		var p2: Vector2 = Vector2(centro.x + cos(ang) * rx * jitter, centro.y + sin(ang) * rz * jitter)
		ids.append(m.vert(_pos_papel(p2.x, p2.y, idx) + Vector3(0.0, elev, 0.0), _tom(c_mix, 0.94), Vector3.UP))
	for k: int in range(lados):
		var k1: int = (k + 1) % lados
		m.tri(cid, ids[k], ids[k1])


## Poligono preenchido leve a lapis de cor (sentido horario em 2D XZ) sobre a folha curva.
static func _poli_papel(
	m: MalhaSuave,
	pts2d: PackedVector2Array,
	cor_tinta: Color,
	cor_papel: Color,
	idx: int,
	elev: float,
	transp: float = 0.62
) -> void:
	var n: int = pts2d.size()
	if n < 3:
		return
	var cx: float = 0.0
	var cz: float = 0.0
	for p: Vector2 in pts2d:
		cx += p.x
		cz += p.y
	cx /= float(n)
	cz /= float(n)
	var c_mix: Color = cor_papel.lerp(cor_tinta, transp)
	var cid: int = m.vert(_pos_papel(cx, cz, idx) + Vector3(0.0, elev, 0.0), _tom(c_mix, 1.03), Vector3.UP)
	var ids: PackedInt32Array = PackedInt32Array()
	for p: Vector2 in pts2d:
		ids.append(m.vert(_pos_papel(p.x, p.y, idx) + Vector3(0.0, elev, 0.0), _tom(c_mix, 0.95), Vector3.UP))
	for i: int in range(n):
		var j: int = (i + 1) % n
		var p1: Vector2 = pts2d[i]
		var p2: Vector2 = pts2d[j]
		var area: float = (p1.x - cx) * (p2.y - cz) - (p1.y - cz) * (p2.x - cx)
		if area >= 0.0:
			m.tri(cid, ids[i], ids[j])
		else:
			m.tri(cid, ids[j], ids[i])


## Gera um anel 2D fechado (ou arco) para desenhar contornos infantis a lapis.
static func _arco_pts(centro: Vector2, rx: float, rz: float, ang0: float, ang1: float, passos: int) -> PackedVector2Array:
	var res: PackedVector2Array = PackedVector2Array()
	for i: int in range(passos + 1):
		var ang: float = lerpf(ang0, ang1, float(i) / float(passos))
		res.append(Vector2(centro.x + cos(ang) * rx, centro.y + sin(ang) * rz))
	return res


## Folha de papel fina (camada 0) com canto levantado e 9 desenhos infantis diferentes a lapis de cor.
static func papel_desenho(o: Pintor, idx: int) -> void:
	var m: MalhaSuave = MalhaSuave.new()
	var cor_papel: Color = o.cor("faf2dd") if (idx % 2 == 0) else o.cor("fff7e4")
	var hx: float = 0.12
	var hz: float = 0.16
	var nx: int = 8
	var nz: int = 10

	# 1. Malha fina de duas faces da folha curvada.
	var top_g: Array[PackedInt32Array] = []
	var bot_g: Array[PackedInt32Array] = []
	for iz: int in range(nz + 1):
		var z: float = lerpf(-hz, hz, float(iz) / float(nz))
		var rt: PackedInt32Array = PackedInt32Array()
		var rb: PackedInt32Array = PackedInt32Array()
		for ix: int in range(nx + 1):
			var x: float = lerpf(-hx, hx, float(ix) / float(nx))
			var pt: Vector3 = _pos_papel(x, z, idx)
			var borda: float = minf(hx - absf(x), hz - absf(z))
			var k_borda: float = lerpf(0.92, 1.03, smoothstep(0.0, 0.025, borda))
			var luz: float = k_borda + _pincel(x, z, float(idx) * 1.7) * 0.45
			# Canto levantado recebe um pouco mais de luz no topo e sombra suave por baixo.
			luz += clampf((pt.y - 0.004) * 2.5, 0.0, 0.08)
			rt.append(m.vert(pt, _tom(cor_papel, luz)))
			var pb: Vector3 = Vector3(pt.x, maxf(0.0, pt.y - 0.0014), pt.z)
			rb.append(m.vert(pb, _tom(cor_papel, 0.72)))
		top_g.append(rt)
		bot_g.append(rb)

	for iz: int in range(nz):
		for ix: int in range(nx):
			m.quad(top_g[iz][ix], top_g[iz][ix + 1], top_g[iz + 1][ix + 1], top_g[iz + 1][ix])
			m.quad(bot_g[iz][ix], bot_g[iz + 1][ix], bot_g[iz + 1][ix + 1], bot_g[iz][ix + 1])

	# 2. Paleta de lapis de cor infantil.
	var c_verm: Color = o.cor("d8413a")
	var c_azul: Color = o.cor("2c64a8")
	var c_azcl: Color = o.cor("6ea6cf")
	var c_amar: Color = o.cor("e9a838")
	var c_larj: Color = o.cor("dc6d30")
	var c_verd: Color = o.cor("4d8c48")
	var c_marr: Color = o.cor("7c4728")
	var c_esc: Color = o.cor("423128")
	var s0: float = float(idx) * 3.1

	match idx % 9:
		0:
			# BARCO A VELA NO MAR
			var onda1: PackedVector2Array = PackedVector2Array([
				Vector2(-0.088, 0.068), Vector2(-0.052, 0.056), Vector2(-0.015, 0.070),
				Vector2(0.024, 0.056), Vector2(0.060, 0.070), Vector2(0.090, 0.058),
			])
			var onda2: PackedVector2Array = PackedVector2Array([
				Vector2(-0.084, 0.098), Vector2(-0.044, 0.086), Vector2(-0.004, 0.100),
				Vector2(0.036, 0.088), Vector2(0.078, 0.098),
			])
			_traco_lapis(m, onda1, 0.008, c_azul, cor_papel, idx, 0.0018, s0 + 1.0)
			_traco_lapis(m, onda2, 0.007, c_azcl, cor_papel, idx, 0.0018, s0 + 2.0)
			var casco: PackedVector2Array = PackedVector2Array([
				Vector2(-0.066, 0.016), Vector2(0.068, 0.016), Vector2(0.048, 0.058), Vector2(-0.046, 0.058),
			])
			_poli_papel(m, casco, c_verm, cor_papel, idx, 0.0013, 0.62)
			var casco_c: PackedVector2Array = PackedVector2Array([
				casco[0], casco[1], casco[2], casco[3], casco[0]
			])
			_traco_lapis(m, casco_c, 0.007, c_marr, cor_papel, idx, 0.0022, s0 + 3.0)
			var vela: PackedVector2Array = PackedVector2Array([
				Vector2(0.002, -0.092), Vector2(0.062, 0.004), Vector2(0.002, 0.004),
			])
			_poli_papel(m, vela, c_amar, cor_papel, idx, 0.0013, 0.60)
			_traco_lapis(m, PackedVector2Array([vela[0], vela[1], vela[2], vela[0]]), 0.0065, c_larj, cor_papel, idx, 0.0022, s0 + 4.0)
			_traco_lapis(m, PackedVector2Array([Vector2(-0.002, -0.104), Vector2(-0.002, 0.018)]), 0.007, c_marr, cor_papel, idx, 0.0025, s0 + 5.0)
			var band: PackedVector2Array = PackedVector2Array([
				Vector2(-0.002, -0.104), Vector2(-0.002, -0.080), Vector2(-0.036, -0.092),
			])
			_poli_papel(m, band, c_verm, cor_papel, idx, 0.0022, 0.85)
			_disco_papel(m, Vector2(-0.062, -0.088), 0.022, 0.022, c_amar, cor_papel, idx, 0.0018, 10, 0.82)
		1:
			# SOL SORRIDENTE COM RAIOS, NUVEM E MORRINHOS
			var sc: Vector2 = Vector2(0.004, -0.024)
			_disco_papel(m, sc, 0.042, 0.042, c_amar, cor_papel, idx, 0.0013, 12, 0.72)
			_traco_lapis(m, _arco_pts(sc, 0.043, 0.043, 0.0, TAU, 12), 0.007, c_larj, cor_papel, idx, 0.0022, s0 + 1.0)
			for r: int in range(9):
				var ang: float = TAU * float(r) / 9.0 + 0.15
				var p_a: Vector2 = sc + Vector2(cos(ang), sin(ang)) * 0.052
				var p_b: Vector2 = sc + Vector2(cos(ang), sin(ang)) * (0.082 if r % 2 == 0 else 0.072)
				_traco_lapis(m, PackedVector2Array([p_a, p_b]), 0.007, c_larj if r % 2 == 0 else c_amar, cor_papel, idx, 0.0022, s0 + float(r))
			_disco_papel(m, sc + Vector2(-0.015, -0.008), 0.006, 0.006, c_esc, cor_papel, idx, 0.0029, 6, 0.92)
			_disco_papel(m, sc + Vector2(0.015, -0.008), 0.006, 0.006, c_esc, cor_papel, idx, 0.0029, 6, 0.92)
			_traco_lapis(m, _arco_pts(sc + Vector2(0.0, 0.004), 0.019, 0.014, 0.25, PI - 0.25, 6), 0.0055, c_marr, cor_papel, idx, 0.0029, s0 + 9.0)
			# Morrinhos verdes na base.
			var morro: PackedVector2Array = PackedVector2Array([
				Vector2(-0.092, 0.105), Vector2(-0.045, 0.072), Vector2(0.005, 0.096),
				Vector2(0.052, 0.070), Vector2(0.092, 0.104),
			])
			_traco_lapis(m, morro, 0.0085, c_verd, cor_papel, idx, 0.0020, s0 + 10.0)
			# Nuvenzinha azul-claro no canto superior.
			_traco_lapis(m, _arco_pts(Vector2(-0.064, -0.102), 0.022, 0.014, 0.0, TAU, 8), 0.006, c_azcl, cor_papel, idx, 0.0020, s0 + 11.0)
		2:
			# CASA COM TELHADO VERMELHO, CHAMINÉ, ARVORE E GRAMA
			var parede: PackedVector2Array = PackedVector2Array([
				Vector2(-0.064, -0.008), Vector2(0.028, -0.008), Vector2(0.028, 0.078), Vector2(-0.064, 0.078),
			])
			_poli_papel(m, parede, c_amar, cor_papel, idx, 0.0013, 0.36)
			_traco_lapis(m, PackedVector2Array([parede[0], parede[1], parede[2], parede[3], parede[0]]), 0.0065, c_marr, cor_papel, idx, 0.0022, s0 + 1.0)
			var telh: PackedVector2Array = PackedVector2Array([
				Vector2(-0.018, -0.072), Vector2(0.042, -0.006), Vector2(-0.076, -0.006),
			])
			_poli_papel(m, telh, c_verm, cor_papel, idx, 0.0014, 0.68)
			_traco_lapis(m, PackedVector2Array([telh[0], telh[1], telh[2], telh[0]]), 0.007, c_verm, cor_papel, idx, 0.0024, s0 + 2.0)
			# Chamine e fumacinha.
			_traco_lapis(m, PackedVector2Array([Vector2(0.008, -0.048), Vector2(0.008, -0.078)]), 0.011, c_marr, cor_papel, idx, 0.0020, s0 + 3.0)
			_traco_lapis(m, PackedVector2Array([
				Vector2(0.010, -0.086), Vector2(0.024, -0.102), Vector2(0.014, -0.118), Vector2(0.030, -0.128),
			]), 0.0055, c_azcl, cor_papel, idx, 0.0022, s0 + 4.0)
			# Porta azul e janelinha.
			var porta_p: PackedVector2Array = PackedVector2Array([
				Vector2(-0.050, 0.030), Vector2(-0.024, 0.030), Vector2(-0.024, 0.076), Vector2(-0.050, 0.076),
			])
			_poli_papel(m, porta_p, c_azul, cor_papel, idx, 0.0022, 0.78)
			var jan: PackedVector2Array = PackedVector2Array([
				Vector2(-0.008, 0.012), Vector2(0.016, 0.012), Vector2(0.016, 0.038), Vector2(-0.008, 0.038), Vector2(-0.008, 0.012),
			])
			_traco_lapis(m, jan, 0.0055, c_azul, cor_papel, idx, 0.0026, s0 + 5.0)
			# Arvore ao lado e graminha.
			_traco_lapis(m, PackedVector2Array([Vector2(0.064, 0.024), Vector2(0.064, 0.080)]), 0.011, c_marr, cor_papel, idx, 0.0020, s0 + 6.0)
			_disco_papel(m, Vector2(0.064, -0.004), 0.028, 0.032, c_verd, cor_papel, idx, 0.0024, 9, 0.76)
			_traco_lapis(m, PackedVector2Array([
				Vector2(-0.092, 0.082), Vector2(-0.040, 0.086), Vector2(0.020, 0.080), Vector2(0.090, 0.084),
			]), 0.008, c_verd, cor_papel, idx, 0.0024, s0 + 7.0)
		3:
			# PEIXE COLORIDO COM LISTRAS, BOLHAS E ALGAS
			var pc: Vector2 = Vector2(-0.012, 0.004)
			_disco_papel(m, pc, 0.062, 0.038, c_larj, cor_papel, idx, 0.0013, 12, 0.64)
			_traco_lapis(m, _arco_pts(pc, 0.063, 0.039, 0.0, TAU, 14), 0.0075, c_azul, cor_papel, idx, 0.0022, s0 + 1.0)
			# Listras amarelas/azuis no corpo do peixe.
			_traco_lapis(m, PackedVector2Array([Vector2(-0.014, -0.030), Vector2(-0.008, 0.034)]), 0.009, c_amar, cor_papel, idx, 0.0024, s0 + 2.0)
			_traco_lapis(m, PackedVector2Array([Vector2(0.014, -0.028), Vector2(0.020, 0.032)]), 0.009, c_azul, cor_papel, idx, 0.0024, s0 + 3.0)
			# Cauda triangular e barbatana dorsal.
			var cauda: PackedVector2Array = PackedVector2Array([
				Vector2(0.046, 0.004), Vector2(0.088, -0.034), Vector2(0.088, 0.042),
			])
			_poli_papel(m, cauda, c_verm, cor_papel, idx, 0.0014, 0.72)
			_traco_lapis(m, PackedVector2Array([cauda[0], cauda[1], cauda[2], cauda[0]]), 0.0065, c_azul, cor_papel, idx, 0.0023, s0 + 4.0)
			var dorsal: PackedVector2Array = PackedVector2Array([
				Vector2(-0.028, -0.034), Vector2(0.008, -0.062), Vector2(0.026, -0.032),
			])
			_poli_papel(m, dorsal, c_amar, cor_papel, idx, 0.0014, 0.75)
			# Olhinho e bolhas.
			_disco_papel(m, Vector2(-0.044, -0.006), 0.008, 0.008, c_esc, cor_papel, idx, 0.0030, 6, 0.94)
			_traco_lapis(m, _arco_pts(Vector2(-0.082, -0.034), 0.009, 0.009, 0.0, TAU, 7), 0.005, c_azcl, cor_papel, idx, 0.0022, s0 + 5.0)
			_traco_lapis(m, _arco_pts(Vector2(-0.072, -0.068), 0.012, 0.012, 0.0, TAU, 7), 0.005, c_azcl, cor_papel, idx, 0.0022, s0 + 6.0)
			_traco_lapis(m, _arco_pts(Vector2(-0.086, -0.104), 0.008, 0.008, 0.0, TAU, 7), 0.005, c_azcl, cor_papel, idx, 0.0022, s0 + 7.0)
			# Algas verdes onduladas embaixo.
			_traco_lapis(m, PackedVector2Array([Vector2(-0.056, 0.118), Vector2(-0.046, 0.092), Vector2(-0.058, 0.068)]), 0.007, c_verd, cor_papel, idx, 0.0020, s0 + 8.0)
			_traco_lapis(m, PackedVector2Array([Vector2(0.034, 0.118), Vector2(0.046, 0.094), Vector2(0.034, 0.070)]), 0.007, c_verd, cor_papel, idx, 0.0020, s0 + 9.0)
		4:
			# MICO / MACAQUINHO NO GALHO COM CAUDA EM ESPIRAL
			# Galho no topo-esquerda para direita.
			_traco_lapis(m, PackedVector2Array([
				Vector2(-0.092, -0.088), Vector2(-0.015, -0.078), Vector2(0.088, -0.094),
			]), 0.0085, c_marr, cor_papel, idx, 0.0018, s0 + 1.0)
			_disco_papel(m, Vector2(0.066, -0.104), 0.014, 0.009, c_verd, cor_papel, idx, 0.0022, 6, 0.80)
			_disco_papel(m, Vector2(-0.066, -0.102), 0.014, 0.009, c_verd, cor_papel, idx, 0.0022, 6, 0.80)
			# Corpo e barriguinha clara.
			_disco_papel(m, Vector2(-0.008, 0.030), 0.030, 0.042, c_marr, cor_papel, idx, 0.0014, 10, 0.78)
			_disco_papel(m, Vector2(-0.008, 0.034), 0.017, 0.024, c_amar, cor_papel, idx, 0.0022, 8, 0.65)
			# Cabeca redonda + duas orelhas grandes + focinho claro + olhos.
			var hc: Vector2 = Vector2(-0.008, -0.034)
			_disco_papel(m, hc + Vector2(-0.034, -0.004), 0.013, 0.014, c_marr, cor_papel, idx, 0.0016, 8, 0.82)
			_disco_papel(m, hc + Vector2(0.034, -0.004), 0.013, 0.014, c_marr, cor_papel, idx, 0.0016, 8, 0.82)
			_disco_papel(m, hc, 0.030, 0.028, c_marr, cor_papel, idx, 0.0020, 10, 0.84)
			_disco_papel(m, hc + Vector2(0.0, 0.006), 0.019, 0.014, c_amar, cor_papel, idx, 0.0026, 8, 0.70)
			_disco_papel(m, hc + Vector2(-0.010, -0.005), 0.005, 0.005, c_esc, cor_papel, idx, 0.0031, 6, 0.94)
			_disco_papel(m, hc + Vector2(0.010, -0.005), 0.005, 0.005, c_esc, cor_papel, idx, 0.0031, 6, 0.94)
			# Bracinhos segurando o galho e perninhas.
			_traco_lapis(m, PackedVector2Array([Vector2(-0.030, 0.006), Vector2(-0.048, -0.036), Vector2(-0.036, -0.080)]), 0.0075, c_marr, cor_papel, idx, 0.0022, s0 + 2.0)
			_traco_lapis(m, PackedVector2Array([Vector2(0.016, 0.006), Vector2(0.036, -0.036), Vector2(0.024, -0.082)]), 0.0075, c_marr, cor_papel, idx, 0.0022, s0 + 3.0)
			_traco_lapis(m, PackedVector2Array([Vector2(-0.022, 0.068), Vector2(-0.030, 0.104)]), 0.0075, c_marr, cor_papel, idx, 0.0022, s0 + 4.0)
			_traco_lapis(m, PackedVector2Array([Vector2(0.008, 0.068), Vector2(0.016, 0.104)]), 0.0075, c_marr, cor_papel, idx, 0.0022, s0 + 5.0)
			# Cauda longa enrolada em espiral para a direita!
			var cauda_m: PackedVector2Array = PackedVector2Array([
				Vector2(0.020, 0.054), Vector2(0.058, 0.064), Vector2(0.080, 0.040),
				Vector2(0.076, 0.008), Vector2(0.054, 0.002), Vector2(0.046, 0.022), Vector2(0.060, 0.028),
			])
			_traco_lapis(m, cauda_m, 0.007, c_marr, cor_papel, idx, 0.0024, s0 + 6.0)
		5:
			# FLOR GRANDE COM BORBOLETA
			_traco_lapis(m, PackedVector2Array([Vector2(-0.010, -0.012), Vector2(-0.004, 0.048), Vector2(-0.014, 0.108)]), 0.008, c_verd, cor_papel, idx, 0.0018, s0 + 1.0)
			_disco_papel(m, Vector2(-0.036, 0.052), 0.022, 0.011, c_verd, cor_papel, idx, 0.0018, 7, 0.78)
			_disco_papel(m, Vector2(0.024, 0.062), 0.022, 0.011, c_verd, cor_papel, idx, 0.0018, 7, 0.78)
			var fc: Vector2 = Vector2(-0.012, -0.034)
			for p_i: int in range(5):
				var ang: float = TAU * float(p_i) / 5.0 - PI * 0.5
				var pp: Vector2 = fc + Vector2(cos(ang), sin(ang)) * 0.034
				_disco_papel(m, pp, 0.022, 0.022, c_verm if p_i % 2 == 0 else c_larj, cor_papel, idx, 0.0016, 8, 0.75)
			_disco_papel(m, fc, 0.019, 0.019, c_amar, cor_papel, idx, 0.0026, 9, 0.90)
			# Borboletinha azul no canto superior direito.
			_disco_papel(m, Vector2(0.052, -0.088), 0.014, 0.011, c_azul, cor_papel, idx, 0.0020, 7, 0.78)
			_disco_papel(m, Vector2(0.074, -0.084), 0.014, 0.011, c_azcl, cor_papel, idx, 0.0020, 7, 0.78)
			_traco_lapis(m, PackedVector2Array([Vector2(0.063, -0.098), Vector2(0.063, -0.074)]), 0.005, c_esc, cor_papel, idx, 0.0026, s0 + 2.0)
		6:
			# FAROL LISTRADO NA ILHA COM GAIVOTAS
			_disco_papel(m, Vector2(0.0, 0.072), 0.076, 0.024, c_amar, cor_papel, idx, 0.0013, 10, 0.65)
			_traco_lapis(m, PackedVector2Array([
				Vector2(-0.092, 0.096), Vector2(-0.045, 0.084), Vector2(0.0, 0.098), Vector2(0.048, 0.084), Vector2(0.092, 0.096),
			]), 0.008, c_azul, cor_papel, idx, 0.0020, s0 + 1.0)
			var torre: PackedVector2Array = PackedVector2Array([
				Vector2(-0.020, -0.064), Vector2(0.020, -0.064), Vector2(0.030, 0.062), Vector2(-0.030, 0.062),
			])
			_poli_papel(m, torre, c_verm, cor_papel, idx, 0.0016, 0.72)
			_poli_papel(m, PackedVector2Array([
				Vector2(-0.024, -0.024), Vector2(0.024, -0.024), Vector2(0.026, 0.006), Vector2(-0.026, 0.006),
			]), cor_papel, cor_papel, idx, 0.0022, 0.95)
			_traco_lapis(m, PackedVector2Array([torre[0], torre[1], torre[2], torre[3], torre[0]]), 0.006, c_esc, cor_papel, idx, 0.0025, s0 + 2.0)
			_disco_papel(m, Vector2(0.0, -0.082), 0.020, 0.016, c_amar, cor_papel, idx, 0.0024, 8, 0.88)
			# Duas gaivotas em M no ceu.
			_traco_lapis(m, PackedVector2Array([Vector2(-0.078, -0.078), Vector2(-0.064, -0.090), Vector2(-0.054, -0.078), Vector2(-0.042, -0.090), Vector2(-0.030, -0.078)]), 0.005, c_azul, cor_papel, idx, 0.0022, s0 + 3.0)
			_traco_lapis(m, PackedVector2Array([Vector2(0.040, -0.098), Vector2(0.052, -0.108), Vector2(0.062, -0.098), Vector2(0.074, -0.108), Vector2(0.084, -0.098)]), 0.005, c_azul, cor_papel, idx, 0.0022, s0 + 4.0)
		7:
			# ESTRELA-DO-MAR NA PRAIA
			var ec: Vector2 = Vector2(0.0, -0.006)
			var est_pts: PackedVector2Array = PackedVector2Array()
			for k: int in range(11):
				var ang: float = TAU * float(k) / 10.0 - PI * 0.5
				var rr: float = 0.074 if (k % 2 == 0) else 0.030
				est_pts.append(ec + Vector2(cos(ang) * rr, sin(ang) * rr))
			_disco_papel(m, ec, 0.034, 0.034, c_larj, cor_papel, idx, 0.0014, 10, 0.65)
			_traco_lapis(m, est_pts, 0.008, c_verm, cor_papel, idx, 0.0022, s0 + 1.0)
			_disco_papel(m, ec + Vector2(-0.011, -0.006), 0.0055, 0.0055, c_esc, cor_papel, idx, 0.0029, 6, 0.92)
			_disco_papel(m, ec + Vector2(0.011, -0.006), 0.0055, 0.0055, c_esc, cor_papel, idx, 0.0029, 6, 0.92)
			_traco_lapis(m, PackedVector2Array([Vector2(-0.086, 0.096), Vector2(-0.030, 0.082), Vector2(0.030, 0.096), Vector2(0.086, 0.084)]), 0.0075, c_azcl, cor_papel, idx, 0.0020, s0 + 2.0)
		_:
			# TARTARUGA MARINHA
			var tc: Vector2 = Vector2(-0.006, 0.006)
			_disco_papel(m, tc, 0.052, 0.042, c_verd, cor_papel, idx, 0.0014, 10, 0.72)
			_traco_lapis(m, _arco_pts(tc, 0.053, 0.043, 0.0, TAU, 12), 0.007, c_marr, cor_papel, idx, 0.0022, s0 + 1.0)
			_traco_lapis(m, PackedVector2Array([tc + Vector2(-0.044, 0.0), tc + Vector2(0.044, 0.0)]), 0.0055, c_amar, cor_papel, idx, 0.0025, s0 + 2.0)
			_traco_lapis(m, PackedVector2Array([tc + Vector2(0.0, -0.036), tc + Vector2(0.0, 0.036)]), 0.0055, c_amar, cor_papel, idx, 0.0025, s0 + 3.0)
			_disco_papel(m, tc + Vector2(0.066, -0.004), 0.020, 0.016, c_verd, cor_papel, idx, 0.0018, 8, 0.80)
			_disco_papel(m, tc + Vector2(0.072, -0.009), 0.0045, 0.0045, c_esc, cor_papel, idx, 0.0028, 6, 0.94)
			_disco_papel(m, tc + Vector2(0.024, -0.050), 0.018, 0.012, c_verd, cor_papel, idx, 0.0016, 7, 0.76)
			_disco_papel(m, tc + Vector2(0.024, 0.052), 0.018, 0.012, c_verd, cor_papel, idx, 0.0016, 7, 0.76)
			_disco_papel(m, tc + Vector2(-0.038, -0.046), 0.014, 0.010, c_verd, cor_papel, idx, 0.0016, 7, 0.76)
			_disco_papel(m, tc + Vector2(-0.038, 0.046), 0.014, 0.010, c_verd, cor_papel, idx, 0.0016, 7, 0.76)
			_traco_lapis(m, PackedVector2Array([Vector2(-0.086, -0.096), Vector2(-0.030, -0.084), Vector2(0.030, -0.098), Vector2(0.086, -0.086)]), 0.007, c_azcl, cor_papel, idx, 0.0018, s0 + 4.0)

	m.gravar(o, 0, false)


## Lapis de cor sextavado ao longo de X (-0.09..+0.114), com madeira apontada e grafite colorido.
static func lapis(o: Pintor, c: String, idx: int) -> void:
	var cor_tinta: Color = o.cor(c)
	var cor_mad: Color = o.cor("dfb682")
	var r: float = 0.0115
	var n: int = 6
	var x0: float = -0.092
	var x1: float = 0.074
	var x2: float = 0.102
	var x3: float = 0.115

	# 1. Corpo pintado sextavado + ponta de grafite (camada 0, pintura lisa).
	var m: MalhaSuave = MalhaSuave.new()
	var a0: PackedInt32Array = PackedInt32Array()
	var a1: PackedInt32Array = PackedInt32Array()
	for k: int in range(n):
		var ang: float = TAU * float(k) / float(n) + float(idx) * 0.4
		var sy: float = sin(ang)
		var cz: float = -cos(ang)
		var luz: float = lerpf(0.74, 1.12, 0.5 + 0.5 * sy)
		a0.append(m.vert(Vector3(x0, r + sy * r, cz * r), _tom(cor_tinta, luz * 0.96)))
		a1.append(m.vert(Vector3(x1, r + sy * r, cz * r), _tom(cor_tinta, luz)))
	for k: int in range(n):
		var k1: int = (k + 1) % n
		m.quad(a0[k], a1[k], a1[k1], a0[k1])
	# Topo traseiro pintado na cor do lapis.
	var c_tras: int = m.vert(Vector3(x0, r, 0.0), _tom(cor_tinta, 0.78), Vector3(-1.0, 0.0, 0.0))
	for k: int in range(n):
		var k1: int = (k + 1) % n
		m.tri(c_tras, a0[k], a0[k1])

	# Ponta de grafite colorido (x2..x3).
	var g0: PackedInt32Array = PackedInt32Array()
	var g1: PackedInt32Array = PackedInt32Array()
	for k: int in range(n):
		var ang: float = TAU * float(k) / float(n) + float(idx) * 0.4
		var sy: float = sin(ang)
		var cz: float = -cos(ang)
		var luz: float = lerpf(0.72, 1.10, 0.5 + 0.5 * sy)
		g0.append(m.vert(Vector3(x2, r + sy * 0.0038, cz * 0.0038), _tom(cor_tinta, luz)))
		g1.append(m.vert(Vector3(x3, r + sy * 0.0012, cz * 0.0012), _tom(cor_tinta, luz * 0.92)))
	for k: int in range(n):
		var k1: int = (k + 1) % n
		m.quad(g0[k], g1[k], g1[k1], g0[k1])
	var c_ponta: int = m.vert(Vector3(x3 + 0.001, r, 0.0), _tom(cor_tinta, 0.85), Vector3(1.0, 0.0, 0.0))
	for k: int in range(n):
		var k1: int = (k + 1) % n
		m.tri(c_ponta, g1[k1], g1[k])
	m.gravar(o, 0, false)

	# 2. Cone de madeira apontada (x1..x2) em camada 13 (veio de madeira ao longo de X).
	var mm: MalhaSuave = MalhaSuave.new()
	var m0: PackedInt32Array = PackedInt32Array()
	var m1: PackedInt32Array = PackedInt32Array()
	for k: int in range(n):
		var ang: float = TAU * float(k) / float(n) + float(idx) * 0.4
		var sy: float = sin(ang)
		var cz: float = -cos(ang)
		var luz: float = lerpf(0.76, 1.10, 0.5 + 0.5 * sy)
		m0.append(mm.vert(Vector3(x1, r + sy * r, cz * r), _tom(cor_mad, luz)))
		m1.append(mm.vert(Vector3(x2, r + sy * 0.0038, cz * 0.0038), _tom(cor_mad, luz * 0.94)))
	for k: int in range(n):
		var k1: int = (k + 1) % n
		mm.quad(m0[k], m1[k], m1[k1], m0[k1])
	mm.gravar(o, 13, false)


## Bloco de madeira de brinquedo (0.135 exato): arestas arredondadas/gastas, veio de madeira e tinta falhada.
static func bloco_madeira(o: Pintor, c: String, idx: int) -> void:
	var m: MalhaSuave = MalhaSuave.new()
	var cor_tinta: Color = o.cor(c)
	# Bloco creme (PANO) mostra madeira caramelo mais quente nas lascas; os outros mostram madeira clara crua.
	var cor_crua: Color = o.cor("b98552") if c == o.PANO else o.cor("d9b27e")
	var H: float = 0.0675
	var R: float = 0.0155
	var E: float = H - R
	var fase: float = float(idx) * 2.17
	var marcas: PackedFloat32Array = PackedFloat32Array([-1.0, -0.78, -0.42, 0.0, 0.42, 0.78, 1.0])
	var nm: int = marcas.size()
	# 6 bases ortonormais dextrogiras (U x V = N).
	var bases: Array[Array] = [
		[Vector3.UP, Vector3.BACK, Vector3.RIGHT],
		[Vector3.DOWN, Vector3.RIGHT, Vector3.BACK],
		[Vector3.RIGHT, Vector3.UP, Vector3.BACK],
		[Vector3.LEFT, Vector3.BACK, Vector3.UP],
		[Vector3.BACK, Vector3.RIGHT, Vector3.UP],
		[Vector3.FORWARD, Vector3.UP, Vector3.RIGHT],
	]

	for fi: int in range(6):
		var bn: Vector3 = bases[fi][0]
		var bu: Vector3 = bases[fi][1]
		var bv: Vector3 = bases[fi][2]
		var grid: Array[PackedInt32Array] = []
		for iu: int in range(nm):
			var su: float = marcas[iu]
			var row: PackedInt32Array = PackedInt32Array()
			for iv: int in range(nm):
				var sv: float = marcas[iv]
				var raw: Vector3 = bn * H + bu * (su * H) + bv * (sv * H)
				var q: Vector3 = Vector3(clampf(raw.x, -E, E), clampf(raw.y, -E, E), clampf(raw.z, -E, E))
				var d: Vector3 = raw - q
				var dl: float = d.length()
				var dir_out: Vector3 = d / dl if dl > 1e-6 else bn
				# Quanto o ponto esta na aresta ou canto (0 no miolo da face, >0 nas quinas).
				var a_u: float = smoothstep(0.68, 1.0, absf(su))
				var a_v: float = smoothstep(0.68, 1.0, absf(sv))
				var na_aresta: float = maxf(a_u, a_v)
				var no_canto: float = a_u * a_v
				# Lascas e amassados sutis nas arestas e cantos (nunca ultrapassando +-H).
				var ruido: float = 0.5 + 0.5 * sin(raw.x * 58.0 + raw.y * 43.0 - raw.z * 51.0 + fase)
				var lasca: float = (0.0022 * na_aresta + 0.0026 * no_canto) * ruido
				var pos: Vector3 = q + dir_out * (R - lasca)
				# Rebaixo/moldura bem sutil no miolo das faces laterais (sem afetar o topo/base para empilhar).
				if absf(bn.y) < 0.5 and absf(su) < 0.50 and absf(sv) < 0.50:
					pos -= bn * 0.0012
				# Tinta falhada: forte nas arestas/cantos e manchas sutis de uso nas faces!
				var mancha: float = 0.5 + 0.5 * sin(raw.x * 37.0 - raw.z * 41.0 + raw.y * 29.0 + fase * 1.4)
				var falha_face: float = clampf((mancha - 0.62) * 1.4, 0.0, 0.36) * (1.0 - na_aresta)
				var falha_borda: float = clampf(na_aresta * (0.48 + 0.45 * ruido) + no_canto * 0.45, 0.0, 0.92)
				var falha: float = clampf(maxf(falha_borda, falha_face), 0.0, 0.94)
				var luz: float = lerpf(0.86, 1.08, 0.5 + 0.5 * dir_out.y) + _pincel(raw.x + raw.y, raw.z, fase)
				if absf(su) > 0.38 and absf(su) < 0.62 and absf(sv) < 0.62:
					luz *= 0.94
				elif absf(sv) > 0.38 and absf(sv) < 0.62 and absf(su) < 0.62:
					luz *= 0.94
				var c_v: Color = _tom(cor_tinta, luz).lerp(_tom(cor_crua, luz * 1.04), falha)
				row.append(m.vert(pos, c_v, dir_out))
			grid.append(row)
		for iu: int in range(nm - 1):
			for iv: int in range(nm - 1):
				m.quad(grid[iu][iv], grid[iu][iv + 1], grid[iu + 1][iv + 1], grid[iu + 1][iv])

	# Camada de madeira com veio em direcoes variadas (13=X, 14=Z, 2=Y) inclusive para o bloco creme!
	var cams: PackedInt32Array = PackedInt32Array([13, 14, 2])
	var cam_mad: int = cams[idx % 3]
	m.gravar(o, cam_mad, false)


## Espada de pau talhada a mao: lamina chanfrada, guarda azul com tinta falhada, cabo enrolado e pomo.
static func espada_pau(o: Pintor) -> void:
	var cor_lam: Color = o.cor(o.MEL)
	var cor_crua: Color = o.cor("dab482")
	var cor_guarda: Color = o.cor(o.AZ)
	var cor_cabo: Color = o.cor(o.P)
	var cor_pano: Color = o.cor(o.PANO)
	var y0: float = 0.022

	# 1. Lamina de madeira chanfrada ao longo de +Z (0.02..0.73), camada 14 (veio ao longo de Z).
	var ml: MalhaSuave = MalhaSuave.new()
	var zs_l: PackedFloat32Array = PackedFloat32Array([0.02, 0.14, 0.32, 0.50, 0.63, 0.70, 0.735])
	var ws_l: PackedFloat32Array = PackedFloat32Array([0.029, 0.030, 0.028, 0.025, 0.020, 0.011, 0.002])
	var hs_l: PackedFloat32Array = PackedFloat32Array([0.013, 0.013, 0.012, 0.011, 0.009, 0.006, 0.002])
	var nl_s: int = zs_l.size()
	var aneis_l: Array[PackedInt32Array] = []
	for iz: int in range(nl_s):
		var z: float = zs_l[iz]
		var w: float = ws_l[iz]
		var h: float = hs_l[iz]
		var falha_gume: float = 0.55 if iz >= 4 else 0.30
		var desgaste_ponta: float = smoothstep(0.50, 0.73, z) * 0.45
		# Secao hexagonal de lamina (6 pontos: gume dir, topo-dir, topo-esq, gume esq, baixo-esq, baixo-dir).
		var secao: PackedVector2Array = PackedVector2Array([
			Vector2(w, 0.0),
			Vector2(w * 0.38, h),
			Vector2(-w * 0.38, h),
			Vector2(-w, 0.0),
			Vector2(-w * 0.38, -h),
			Vector2(w * 0.38, -h),
		])
		var ring: PackedInt32Array = PackedInt32Array()
		for k: int in range(6):
			var p2: Vector2 = secao[k]
			var eh_gume: bool = (k == 0 or k == 3)
			var luz: float = lerpf(0.76, 1.12, clampf(0.5 + 0.5 * (p2.y / maxf(h, 0.001)), 0.0, 1.0))
			var mist: float = clampf((falha_gume if eh_gume else 0.08) + desgaste_ponta, 0.0, 0.78)
			var cv: Color = _tom(cor_lam, luz).lerp(_tom(cor_crua, luz * 1.05), mist)
			ring.append(ml.vert(Vector3(p2.x, y0 + p2.y, z), cv))
		aneis_l.append(ring)
	for iz: int in range(nl_s - 1):
		var a0: PackedInt32Array = aneis_l[iz]
		var a1: PackedInt32Array = aneis_l[iz + 1]
		for k: int in range(6):
			var k1: int = (k + 1) % 6
			# Base (R=+X, U=+Y, T=+Z) -> quad(a0[k], a1[k], a1[k1], a0[k1]) aponta para fora!
			ml.quad(a0[k], a1[k], a1[k1], a0[k1])
	var ponta_l: int = ml.vert(Vector3(0.0, y0, 0.742), _tom(cor_crua, 1.02), Vector3.BACK)
	var a_fim_l: PackedInt32Array = aneis_l[nl_s - 1]
	for k: int in range(6):
		var k1: int = (k + 1) % 6
		ml.tri(ponta_l, a_fim_l[k1], a_fim_l[k])

	# Cabo de madeira escura (-0.175..-0.01) + pomo arredondado (-0.20..-0.175), camada 14.
	var zs_c: PackedFloat32Array = PackedFloat32Array([-0.205, -0.194, -0.178, -0.165, -0.090, -0.010, 0.025])
	var rs_c: PackedFloat32Array = PackedFloat32Array([0.006, 0.024, 0.028, 0.018, 0.019, 0.020, 0.020])
	var nc_a: int = 10
	var aneis_c: Array[PackedInt32Array] = []
	for iz: int in range(zs_c.size()):
		var z: float = zs_c[iz]
		var r: float = rs_c[iz]
		var ring: PackedInt32Array = PackedInt32Array()
		for k: int in range(nc_a):
			var ang: float = TAU * float(k) / float(nc_a)
			var cx: float = cos(ang) * r
			var sy: float = sin(ang) * r
			var luz: float = lerpf(0.74, 1.12, 0.5 + 0.5 * sin(ang))
			var desg: float = 0.40 if iz <= 2 else 0.12
			var cv: Color = _tom(cor_cabo, luz).lerp(_tom(cor_crua, luz), desg)
			ring.append(ml.vert(Vector3(cx, y0 + sy, z), cv))
		aneis_c.append(ring)
	for iz: int in range(zs_c.size() - 1):
		var a0: PackedInt32Array = aneis_c[iz]
		var a1: PackedInt32Array = aneis_c[iz + 1]
		for k: int in range(nc_a):
			var k1: int = (k + 1) % nc_a
			ml.quad(a0[k], a1[k], a1[k1], a0[k1])
	var c_pomo: int = ml.vert(Vector3(0.0, y0, -0.208), _tom(cor_crua, 0.95), Vector3.FORWARD)
	for k: int in range(nc_a):
		var k1: int = (k + 1) % nc_a
		ml.tri(c_pomo, aneis_c[0][k], aneis_c[0][k1])
	ml.gravar(o, 14, false)

	# 2. Guarda (cruzeta) pintada de azul gasto ao longo de X (-0.135..+0.135), camada 13.
	var mg: MalhaSuave = MalhaSuave.new()
	var xs_g: PackedFloat32Array = PackedFloat32Array([-0.138, -0.122, -0.075, 0.0, 0.075, 0.122, 0.138])
	var rzg: PackedFloat32Array = PackedFloat32Array([0.011, 0.020, 0.023, 0.026, 0.023, 0.020, 0.011])
	var ryg: PackedFloat32Array = PackedFloat32Array([0.012, 0.018, 0.020, 0.022, 0.020, 0.018, 0.012])
	var ng_a: int = 8
	var aneis_g: Array[PackedInt32Array] = []
	for ix: int in range(xs_g.size()):
		var x: float = xs_g[ix]
		var rz: float = rzg[ix]
		var ry: float = ryg[ix]
		# Leve arco para frente (+Z) nas pontas da guarda.
		var zc: float = 0.020 + 0.014 * pow(absf(x) / 0.138, 1.8)
		var ponta_g: float = smoothstep(0.08, 0.138, absf(x))
		var ring: PackedInt32Array = PackedInt32Array()
		for k: int in range(ng_a):
			var ang: float = TAU * float(k) / float(ng_a)
			# Base ao longo de +X: dir_r = -Z, dir_u = +Y -> dir_r x dir_u = +X.
			var dz: float = -cos(ang) * rz
			var dy: float = sin(ang) * ry
			var luz: float = lerpf(0.74, 1.12, 0.5 + 0.5 * sin(ang))
			var quina: float = absf(sin(ang * 2.0))
			var falha: float = clampf(ponta_g * 0.65 + quina * 0.28, 0.0, 0.80)
			var cv: Color = _tom(cor_guarda, luz).lerp(_tom(cor_crua, luz * 1.04), falha)
			ring.append(mg.vert(Vector3(x, y0 + dy, zc + dz), cv))
		aneis_g.append(ring)
	for ix: int in range(xs_g.size() - 1):
		var a0: PackedInt32Array = aneis_g[ix]
		var a1: PackedInt32Array = aneis_g[ix + 1]
		for k: int in range(ng_a):
			var k1: int = (k + 1) % ng_a
			mg.quad(a0[k], a1[k], a1[k1], a0[k1])
	var cg_esq: int = mg.vert(Vector3(-0.141, y0, 0.034), _tom(cor_crua, 0.90), Vector3.LEFT)
	var cg_dir: int = mg.vert(Vector3(0.141, y0, 0.034), _tom(cor_crua, 0.92), Vector3.RIGHT)
	for k: int in range(ng_a):
		var k1: int = (k + 1) % ng_a
		mg.tri(cg_esq, aneis_g[0][k], aneis_g[0][k1])
		mg.tri(cg_dir, aneis_g[xs_g.size() - 1][k1], aneis_g[xs_g.size() - 1][k])
	mg.gravar(o, 13, false)

	# 3. Enrolamento de faixa de pano no punho (camada 6).
	var mp: MalhaSuave = MalhaSuave.new()
	for volta_i: int in range(4):
		var z_a: float = -0.145 + float(volta_i) * 0.030
		var z_b: float = z_a + 0.022
		var ra: PackedInt32Array = PackedInt32Array()
		var rb: PackedInt32Array = PackedInt32Array()
		for k: int in range(10):
			var ang: float = TAU * float(k) / 10.0
			var incl: float = 0.004 * sin(ang)
			var cx: float = cos(ang) * 0.0225
			var sy: float = sin(ang) * 0.0225
			var luz: float = lerpf(0.74, 1.08, 0.5 + 0.5 * sin(ang))
			ra.append(mp.vert(Vector3(cx, y0 + sy, z_a + incl), _tom(cor_pano, luz * 0.88)))
			rb.append(mp.vert(Vector3(cx, y0 + sy, z_b + incl), _tom(cor_pano, luz)))
		for k: int in range(10):
			var k1: int = (k + 1) % 10
			mp.quad(ra[k], rb[k], rb[k1], ra[k1])
	mp.gravar(o, 6, false)


## Bola de brinquedo bem redonda (24x14, camada 0) com 6 gomos suaves, faixa creme inclinada e marcas de uso.
static func bola_brinquedo(o: Pintor) -> void:
	var m: MalhaSuave = MalhaSuave.new()
	var cor_verm: Color = o.cor("d8413a")
	var cor_creme: Color = o.cor(o.PANO)
	var cor_gasto: Color = o.cor("e8b896")
	var R: float = 0.16
	var n_lat: int = 14
	var n_lon: int = 24
	# Inclinacao da bola (eixo dos gomos inclinado ~28 graus para parecer que rolou).
	var rot_bola: Basis = Basis(Vector3(0.42, 0.0, 0.90).normalized(), 0.48)
	var grade: Array[PackedInt32Array] = []
	for il: int in range(n_lat + 1):
		var lat: float = lerpf(-PI * 0.495, PI * 0.495, float(il) / float(n_lat))
		var cl: float = cos(lat)
		var sl: float = sin(lat)
		var row: PackedInt32Array = PackedInt32Array()
		for io: int in range(n_lon + 1):
			var lon: float = TAU * float(io) / float(n_lon)
			var dir_local: Vector3 = Vector3(cl * cos(lon), sl, cl * sin(lon))
			# Sulco finissimo nas 6 costuras dos gomos e na faixa equatorial.
			var sulco_gomo: float = pow(absf(cos(lon * 3.0)), 14.0) * cl * 0.0020
			var dist_faixa: float = absf(sl)
			var na_faixa: float = 1.0 - smoothstep(0.16, 0.24, dist_faixa)
			var na_calota: float = smoothstep(0.86, 0.93, dist_faixa)
			var costura_faixa: float = exp(-pow((dist_faixa - 0.20) / 0.028, 2.0))
			var rr: float = R - sulco_gomo - costura_faixa * 0.0014
			var dir_w: Vector3 = rot_bola * dir_local
			var p: Vector3 = Vector3(0.0, R, 0.0) + dir_w * rr
			var c_base: Color = cor_verm.lerp(cor_creme, maxf(na_faixa, na_calota))
			var uso: float = clampf((0.5 + 0.5 * sin(dir_w.x * 19.0 + dir_w.z * 23.0 - dir_w.y * 15.0) - 0.65) * 0.7, 0.0, 0.25)
			c_base = c_base.lerp(cor_gasto, uso)
			var luz: float = lerpf(0.82, 1.08, 0.5 + 0.5 * dir_w.y)
			luz *= (1.0 - 0.22 * sulco_gomo / 0.0020) * (1.0 - 0.16 * costura_faixa)
			row.append(m.vert(p, _tom(c_base, luz), dir_w.normalized()))
		grade.append(row)

	for il: int in range(n_lat):
		for io: int in range(n_lon):
			# Normal aponta para fora com quad(p00, p01, p11, p10).
			m.quad(grade[il][io], grade[il][io + 1], grade[il + 1][io + 1], grade[il + 1][io])

	m.gravar(o, 0, false)


## Barquinho de madeira (modelado em pe; a chamada em mess.gd inclina em Basis(Z, 1.9)).
static func barquinho_brinquedo(o: Pintor) -> void:
	var cor_casco: Color = o.cor("c9632f")
	var cor_faixa: Color = o.cor(o.AZ)
	var cor_borda: Color = o.cor(o.PANO)
	var cor_crua: Color = o.cor("dab482")
	var cor_banco: Color = o.cor(o.MEL)
	var cor_mastro: Color = o.cor(o.P)

	# 1. Casco oco esculpido de madeira (camada 14, veio ao longo de Z).
	var mc: MalhaSuave = MalhaSuave.new()
	var zs: PackedFloat32Array = PackedFloat32Array([-0.20, -0.14, -0.05, 0.04, 0.12, 0.185, 0.235])
	var ws: PackedFloat32Array = PackedFloat32Array([0.052, 0.074, 0.086, 0.086, 0.072, 0.040, 0.004])
	var y_fundo: PackedFloat32Array = PackedFloat32Array([0.006, 0.000, 0.000, 0.002, 0.010, 0.026, 0.068])
	var y_borda: PackedFloat32Array = PackedFloat32Array([0.082, 0.080, 0.078, 0.080, 0.086, 0.098, 0.114])
	var nz: int = zs.size()
	var ext_rows: Array[PackedInt32Array] = []
	var int_rows: Array[PackedInt32Array] = []
	# 7 pontos por secao transversal (esq-topo -> fundo -> dir-topo).
	var ts_u: PackedFloat32Array = PackedFloat32Array([-1.0, -0.92, -0.58, 0.0, 0.58, 0.92, 1.0])
	var ts_h: PackedFloat32Array = PackedFloat32Array([1.0, 0.55, 0.14, 0.0, 0.14, 0.55, 1.0])
	var n_sec: int = ts_u.size()

	for iz: int in range(nz):
		var z: float = zs[iz]
		var w: float = ws[iz]
		var yf: float = y_fundo[iz]
		var yb: float = y_borda[iz]
		var eh_ponta: float = 1.0 if (iz == 0 or iz >= nz - 2) else 0.0
		var re: PackedInt32Array = PackedInt32Array()
		var ri: PackedInt32Array = PackedInt32Array()
		for k: int in range(n_sec):
			var u: float = ts_u[k]
			var fh: float = ts_h[k]
			var xe: float = u * w
			var ye: float = lerpf(yf, yb, fh)
			# Cor externa: casco terracota, faixa azul no meio-alto, borda creme, tinta falhada na quilha e proa!
			var c_ext: Color = cor_casco
			if fh > 0.85:
				c_ext = cor_borda
			elif fh > 0.48:
				c_ext = cor_faixa
			var falha: float = clampf((0.48 if fh < 0.18 else 0.14) + eh_ponta * 0.32 + 0.15 * sin(z * 32.0 + float(k) * 2.1), 0.0, 0.78)
			c_ext = c_ext.lerp(cor_crua, falha)
			var luz_e: float = lerpf(0.76, 1.08, fh)
			re.append(mc.vert(Vector3(xe, ye, z), _tom(c_ext, luz_e)))
			# Parede interna (espessura ~1.3 cm; na popa recua +0.012 em Z).
			var wi: float = maxf(0.002, w - 0.013)
			var xi: float = u * wi
			var yi: float = lerpf(minf(yb - 0.004, yf + 0.018), yb, fh)
			var zi: float = z + 0.012 if iz == 0 else z
			var luz_i: float = lerpf(0.62, 0.94, fh)
			ri.append(mc.vert(Vector3(xi, yi, zi), _tom(cor_banco, luz_i)))
		ext_rows.append(re)
		int_rows.append(ri)

	for iz: int in range(nz - 1):
		for k: int in range(n_sec - 1):
			# Externo: aponta para fora.
			mc.quad(ext_rows[iz][k], ext_rows[iz + 1][k], ext_rows[iz + 1][k + 1], ext_rows[iz][k + 1])
			# Interno: aponta para dentro.
			mc.quad(int_rows[iz][k], int_rows[iz][k + 1], int_rows[iz + 1][k + 1], int_rows[iz + 1][k])
		# Amurada superior (esquerda k=0, direita k=n_sec-1) apontando para +Y.
		mc.quad(ext_rows[iz][0], int_rows[iz][0], int_rows[iz + 1][0], ext_rows[iz + 1][0])
		var ku: int = n_sec - 1
		mc.quad(int_rows[iz][ku], ext_rows[iz][ku], ext_rows[iz + 1][ku], int_rows[iz + 1][ku])

	# Espelho de popa externo (iz = 0, normal -Z) e interno (z0 + 0.012, normal +Z).
	var p_popa: int = mc.vert(Vector3(0.0, 0.048, zs[0]), _tom(cor_casco.lerp(cor_crua, 0.25), 0.84), Vector3.FORWARD)
	var p_popa_in: int = mc.vert(Vector3(0.0, 0.052, zs[0] + 0.012), _tom(cor_banco, 0.72), Vector3.BACK)
	for k: int in range(n_sec - 1):
		mc.tri(p_popa, ext_rows[0][k], ext_rows[0][k + 1])
		mc.tri(p_popa_in, int_rows[0][k + 1], int_rows[0][k])
	# Borda superior da popa (espessura 0.012 em Z, normal +Y).
	mc.quad(ext_rows[0][0], ext_rows[0][n_sec - 1], int_rows[0][n_sec - 1], int_rows[0][0])

	# Dois banquinhos transversais de madeira dentro do casco.
	for zb: float in [-0.08, 0.07]:
		var wb: float = 0.072 if zb < 0.0 else 0.068
		var yb_t: float = 0.066
		var yb_b: float = 0.056
		var t0: int = mc.vert(Vector3(-wb, yb_t, zb - 0.022), _tom(cor_banco, 1.02), Vector3.UP)
		var t1: int = mc.vert(Vector3(wb, yb_t, zb - 0.022), _tom(cor_banco, 1.04), Vector3.UP)
		var t2: int = mc.vert(Vector3(wb, yb_t, zb + 0.022), _tom(cor_banco, 0.96), Vector3.UP)
		var t3: int = mc.vert(Vector3(-wb, yb_t, zb + 0.022), _tom(cor_banco, 0.98), Vector3.UP)
		var b0: int = mc.vert(Vector3(-wb, yb_b, zb - 0.022), _tom(cor_banco, 0.72))
		var b1: int = mc.vert(Vector3(wb, yb_b, zb - 0.022), _tom(cor_banco, 0.72))
		var b2: int = mc.vert(Vector3(wb, yb_b, zb + 0.022), _tom(cor_banco, 0.72))
		var b3: int = mc.vert(Vector3(-wb, yb_b, zb + 0.022), _tom(cor_banco, 0.72))
		mc.quad(t0, t1, t2, t3)
		mc.quad(t0, b0, b1, t1)
		mc.quad(t2, b2, b3, t3)
	mc.gravar(o, 14, false)

	# 2. Mastro vertical (y=0.02..0.33) e retranca horizontal (z=-0.12..0.0), camada 2.
	var mm: MalhaSuave = MalhaSuave.new()
	var nm_a: int = 8
	var m_bot: PackedInt32Array = PackedInt32Array()
	var m_top: PackedInt32Array = PackedInt32Array()
	for k: int in range(nm_a):
		var ang: float = TAU * float(k) / float(nm_a)
		var dx: float = cos(ang) * 0.011
		var dz: float = sin(ang) * 0.011
		var luz: float = lerpf(0.76, 1.08, 0.5 + 0.5 * cos(ang))
		m_bot.append(mm.vert(Vector3(dx, 0.022, dz), _tom(cor_mastro, luz * 0.90)))
		m_top.append(mm.vert(Vector3(dx * 0.78, 0.330, dz * 0.78), _tom(cor_mastro.lerp(cor_crua, 0.25), luz)))
	for k: int in range(nm_a):
		var k1: int = (k + 1) % nm_a
		# Y sobe, ang cresce de +X para +Z (CW de cima): quad(bot[k], bot[k1], top[k1], top[k]) -> normal fora!
		mm.quad(m_bot[k], m_bot[k1], m_top[k1], m_top[k])
	var c_mtop: int = mm.vert(Vector3(0.0, 0.334, 0.0), _tom(cor_crua, 1.02), Vector3.UP)
	for k: int in range(nm_a):
		var k1: int = (k + 1) % nm_a
		mm.tri(c_mtop, m_top[k], m_top[k1])
	mm.gravar(o, 2, false)

	# 3. Velinha de pano triangular de duas faces separadas (camada 6, sem cancelamento de normais).
	var mv: MalhaSuave = MalhaSuave.new()
	var nv_g: int = 5
	var v_dir: Array[PackedInt32Array] = []
	var v_esq: Array[PackedInt32Array] = []
	for iy: int in range(nv_g + 1):
		var fy: float = float(iy) / float(nv_g)
		var y: float = lerpf(0.11, 0.305, fy)
		var z_tras: float = lerpf(-0.145, -0.012, fy)
		var rd: PackedInt32Array = PackedInt32Array()
		var re: PackedInt32Array = PackedInt32Array()
		for iz: int in range(nv_g + 1):
			var fz: float = float(iz) / float(nv_g)
			var z: float = lerpf(z_tras, -0.012, fz)
			var bojo: float = 0.018 * sin(fy * PI) * sin(fz * PI)
			var luz_v: float = lerpf(0.86, 1.08, sin(fy * PI * 0.7 + 0.2))
			rd.append(mv.vert(Vector3(bojo + 0.0012, y, z), _tom(cor_borda, luz_v)))
			re.append(mv.vert(Vector3(bojo - 0.0012, y, z), _tom(cor_borda, luz_v * 0.92)))
		v_dir.append(rd)
		v_esq.append(re)
	for iy: int in range(nv_g):
		for iz: int in range(nv_g):
			# Lado +X: (Y + Z) x Z = +X -> quad(p00, p01, p11, p10).
			mv.quad(v_dir[iy][iz], v_dir[iy][iz + 1], v_dir[iy + 1][iz + 1], v_dir[iy + 1][iz])
			# Lado -X: oposto -> quad(p00, p10, p11, p01).
			mv.quad(v_esq[iy][iz], v_esq[iy + 1][iz], v_esq[iy + 1][iz + 1], v_esq[iy][iz + 1])
	mv.gravar(o, 6, false)


## Rolo de roupa enrolada com pregas no corpo e espiral visivel nas duas pontas.
static func _rolo_tecido(
	m: MalhaSuave,
	centro: Vector3,
	eixo_t: Vector3,
	comp: float,
	rx: float,
	ry: float,
	cor_base: Color,
	cor_listra: Color,
	fase: float
) -> void:
	var tang: Vector3 = eixo_t.normalized()
	var up_ref: Vector3 = Vector3.UP if absf(tang.y) < 0.90 else Vector3.RIGHT
	var dir_r: Vector3 = up_ref.cross(tang).normalized()
	var dir_u: Vector3 = tang.cross(dir_r).normalized()
	if dir_u.y < 0.0:
		dir_u = -dir_u
		dir_r = -dir_r

	var ns: int = 10
	var na: int = 14
	var aneis: Array[PackedInt32Array] = []
	for s: int in range(ns):
		var fs: float = float(s) / float(ns - 1)
		var u_len: float = lerpf(-0.5, 0.5, fs)
		var curva_r: float = 0.016 * sin(fs * PI) * cos(fase)
		var curva_u: float = 0.014 * sin(fs * PI)
		var pc: Vector3 = centro + tang * (u_len * comp) + dir_r * curva_r + dir_u * curva_u
		var abaula: float = lerpf(0.88, 1.04, sin(fs * PI))
		var prega: float = 0.006 * sin(fs * TAU * 2.5 + fase) * sin(fs * PI)
		var ring: PackedInt32Array = PackedInt32Array()
		for k: int in range(na):
			var ang: float = TAU * float(k) / float(na)
			var ca: float = cos(ang)
			var sa: float = sin(ang)
			# Leve degrau/borda longitudinal onde a camada externa do rolo termina.
			var degrau: float = 0.008 * smoothstep(2.2, 3.0, ang) * (1.0 - smoothstep(3.0, 3.5, ang))
			var dobra_s: float = exp(-pow((ang - 3.05) / 0.22, 2.0))
			var p: Vector3 = pc + dir_r * (ca * (rx * abaula + prega + degrau)) + dir_u * (sa * (ry * abaula + prega * 0.8 + degrau))
			var na_faixa: float = 1.0 if (fs > 0.14 and fs < 0.24) or (fs > 0.76 and fs < 0.86) else 0.0
			var c_seg: Color = cor_base.lerp(cor_listra, na_faixa * 0.75)
			var luz: float = lerpf(0.68, 1.12, clampf(0.5 + 0.5 * sa, 0.0, 1.0)) + _pincel(p.x, p.z, fase)
			luz *= (1.0 - 0.30 * dobra_s)
			ring.append(m.vert(p, _tom(c_seg, luz)))
		aneis.append(ring)

	for s: int in range(ns - 1):
		var a0: PackedInt32Array = aneis[s]
		var a1: PackedInt32Array = aneis[s + 1]
		for k: int in range(na):
			var k1: int = (k + 1) % na
			m.quad(a0[k], a1[k], a1[k1], a0[k1])

	# Duas pontas em espiral de camadas de tecido (s = 0 aponta -tang, s = ns - 1 aponta +tang).
	var escalas_esp: PackedFloat32Array = PackedFloat32Array([0.78, 0.54, 0.30])
	var luzes_esp: PackedFloat32Array = PackedFloat32Array([0.52, 1.06, 0.46])
	var av_esp: PackedFloat32Array = PackedFloat32Array([-0.008, 0.004, -0.007])
	for lado_i: int in range(2):
		var eh_fim: bool = (lado_i == 1)
		var sinal_t: float = 1.0 if eh_fim else -1.0
		var p_ponta: Vector3 = centro + tang * (0.5 * comp * sinal_t)
		var prev_ring: PackedInt32Array = aneis[ns - 1] if eh_fim else aneis[0]
		for ei: int in range(3):
			var esc: float = escalas_esp[ei]
			var k_luz: float = luzes_esp[ei]
			var av: float = av_esp[ei] * sinal_t
			var next_ring: PackedInt32Array = PackedInt32Array()
			for k: int in range(na):
				var ang: float = TAU * float(k) / float(na)
				var esp_shift: float = 0.08 * (ang / TAU)
				var r_eff: float = maxf(0.08, esc - esp_shift)
				var p: Vector3 = p_ponta + tang * av + dir_r * (cos(ang) * rx * 0.88 * r_eff) + dir_u * (sin(ang) * ry * 0.88 * r_eff)
				var l_v: float = k_luz * lerpf(0.84, 1.08, 0.5 + 0.5 * sin(ang))
				next_ring.append(m.vert(p, _tom(cor_base, l_v)))
			for k: int in range(na):
				var k1: int = (k + 1) % na
				if eh_fim:
					m.quad(prev_ring[k], next_ring[k], next_ring[k1], prev_ring[k1])
				else:
					m.quad(prev_ring[k], prev_ring[k1], next_ring[k1], next_ring[k])
			prev_ring = next_ring
		var c_miolo: int = m.vert(p_ponta - tang * (0.012 * sinal_t), _tom(cor_base, 0.34), tang * sinal_t)
		for k: int in range(na):
			var k1: int = (k + 1) % na
			if eh_fim:
				m.tri(c_miolo, prev_ring[k1], prev_ring[k])
			else:
				m.tri(c_miolo, prev_ring[k], prev_ring[k1])


## Camada macia de pano dobrado (usada em pilha de 2-3 dobras dentro do cesto).
static func _dobra_pano(
	m: MalhaSuave,
	centro: Vector3,
	rot: Basis,
	hx: float,
	hy: float,
	hz: float,
	cor_base: Color,
	fase: float
) -> void:
	var nu: int = 8
	var nv: int = 8
	var top_g: Array[PackedInt32Array] = []
	var bot_g: Array[PackedInt32Array] = []
	var top_loc: Array[PackedVector3Array] = []
	var bot_loc: Array[PackedVector3Array] = []
	for iv: int in range(nv + 1):
		var v: float = lerpf(-1.0, 1.0, float(iv) / float(nv))
		var rt: PackedInt32Array = PackedInt32Array()
		var rb: PackedInt32Array = PackedInt32Array()
		var pt_r: PackedVector3Array = PackedVector3Array()
		var pb_r: PackedVector3Array = PackedVector3Array()
		for iu: int in range(nu + 1):
			var u: float = lerpf(-1.0, 1.0, float(iu) / float(nu))
			# Contorno macio arredondado nos cantos + leve ondulacao de pano dobrado.
			var r2: float = clampf(u * u * 0.55 + v * v * 0.55, 0.0, 1.0)
			var esc_c: float = 1.0 - 0.14 * pow(absf(u * v), 1.6)
			var x: float = u * hx * esc_c
			var z: float = v * hz * esc_c
			var fofo: float = sqrt(maxf(0.12, 1.0 - 0.72 * r2))
			var prega: float = 0.008 * sin(u * 4.5 + v * 2.8 + fase) * (1.0 - 0.4 * r2)
			var yt: float = hy * fofo + prega
			var yb: float = -hy * fofo * 0.72
			var pt: Vector3 = centro + rot * Vector3(x, yt, z)
			var pb: Vector3 = centro + rot * Vector3(x, yb, z)
			var luz_t: float = lerpf(0.76, 1.12, fofo) + 0.06 * sin(u * 4.5 + v * 2.8 + fase) + _pincel(pt.x, pt.z, fase)
			rt.append(m.vert(pt, _tom(cor_base, luz_t)))
			rb.append(m.vert(pb, _tom(cor_base, 0.54)))
			pt_r.append(pt)
			pb_r.append(pb)
		top_g.append(rt)
		bot_g.append(rb)
		top_loc.append(pt_r)
		bot_loc.append(pb_r)

	for iv: int in range(nv):
		for iu: int in range(nu):
			m.quad(top_g[iv][iu], top_g[iv][iu + 1], top_g[iv + 1][iu + 1], top_g[iv + 1][iu])
			m.quad(bot_g[iv][iu], bot_g[iv + 1][iu], bot_g[iv + 1][iu + 1], bot_g[iv][iu + 1])

	# Costura/dobra lateral arredondada fechando a camada de pano dobrado.
	var per_t: PackedInt32Array = PackedInt32Array()
	var per_b: PackedInt32Array = PackedInt32Array()
	var per_m: PackedInt32Array = PackedInt32Array()
	for iu: int in range(nu + 1):
		per_t.append(top_g[0][iu]); per_b.append(bot_g[0][iu])
		var pm: Vector3 = (top_loc[0][iu] + bot_loc[0][iu]) * 0.5 + rot * Vector3(0.0, 0.0, -0.008)
		per_m.append(m.vert(pm, _tom(cor_base, 0.72)))
	for iv: int in range(1, nv + 1):
		per_t.append(top_g[iv][nu]); per_b.append(bot_g[iv][nu])
		var pm: Vector3 = (top_loc[iv][nu] + bot_loc[iv][nu]) * 0.5 + rot * Vector3(0.008, 0.0, 0.0)
		per_m.append(m.vert(pm, _tom(cor_base, 0.74)))
	for iu: int in range(nu - 1, -1, -1):
		per_t.append(top_g[nv][iu]); per_b.append(bot_g[nv][iu])
		var pm: Vector3 = (top_loc[nv][iu] + bot_loc[nv][iu]) * 0.5 + rot * Vector3(0.0, 0.0, 0.008)
		per_m.append(m.vert(pm, _tom(cor_base, 0.72)))
	for iv: int in range(nv - 1, 0, -1):
		per_t.append(top_g[iv][0]); per_b.append(bot_g[iv][0])
		var pm: Vector3 = (top_loc[iv][0] + bot_loc[iv][0]) * 0.5 + rot * Vector3(-0.008, 0.0, 0.0)
		per_m.append(m.vert(pm, _tom(cor_base, 0.74)))
	var np: int = per_t.size()
	for i: int in range(np):
		var j: int = (i + 1) % np
		m.quad(per_t[i], per_m[i], per_m[j], per_t[j])
		m.quad(per_m[i], per_b[i], per_b[j], per_m[j])


## Aba/manga de tecido dobrando suavemente por cima do bordo do cesto e caindo por fora com pregas.
static func _aba_bordo(
	m: MalhaSuave,
	r_cesto: float,
	h_cesto: float,
	ang_centro: float,
	meia_abertura: float,
	queda: float,
	cor_base: Color,
	cor_bainha: Color,
	fase: float
) -> void:
	var na: int = 12
	var nw: int = 10
	# Perfil radial (r, y) saindo de dentro do cesto, passando acima do aro (r_cesto) e caindo livre por fora!
	var r_prof: PackedFloat32Array = PackedFloat32Array()
	var y_prof: PackedFloat32Array = PackedFloat32Array()
	for ia: int in range(na + 1):
		var t: float = float(ia) / float(na)
		var rp: float
		var yp: float
		if t < 0.42:
			var f1: float = t / 0.42
			rp = lerpf(r_cesto * 0.36, r_cesto + 0.014, f1)
			yp = lerpf(h_cesto + 0.055, h_cesto + 0.026, f1) + 0.018 * sin(f1 * PI)
		else:
			var f2: float = (t - 0.42) / 0.58
			rp = r_cesto + 0.014 + 0.024 * sin(minf(1.0, f2 * 1.45) * PI * 0.5)
			yp = h_cesto + 0.026 - queda * pow(f2, 1.15)
		r_prof.append(rp)
		y_prof.append(yp)

	var ext_g: Array[PackedInt32Array] = []
	var int_g: Array[PackedInt32Array] = []
	var esp: float = 0.0085
	for ia: int in range(na + 1):
		var t: float = float(ia) / float(na)
		var rp: float = r_prof[ia]
		var yp: float = y_prof[ia]
		# Tangente ao perfil (dr, dy) para calcular a normal externa do pano.
		var i0: int = maxi(ia - 1, 0)
		var i1: int = mini(ia + 1, na)
		var dr: float = r_prof[i1] - r_prof[i0]
		var dy: float = y_prof[i1] - y_prof[i0]
		var len_t: float = maxf(sqrt(dr * dr + dy * dy), 1e-5)
		# Normal externa no plano (r, y): para (dr=+1, dy=0) -> (0, +1); para (dr=0, dy=-1) -> (+1, 0).
		var nr: float = -dy / len_t
		var ny: float = dr / len_t
		# A largura angular estreita um pouquinho na ponta para dar caimento organico.
		var larg_ang: float = meia_abertura * lerpf(1.05, 0.78, pow(t, 1.3))
		var re: PackedInt32Array = PackedInt32Array()
		var ri: PackedInt32Array = PackedInt32Array()
		for iw: int in range(nw + 1):
			var u: float = lerpf(-1.0, 1.0, float(iw) / float(nw))
			var phi: float = ang_centro + u * larg_ang
			# Tres pregas verticais drapeadas crescendo na parte que cai por fora!
			var drape: float = 0.014 * sin(u * PI * 2.5 + fase) * smoothstep(0.25, 1.0, t) * (1.0 - 0.35 * u * u)
			var onda_borda: float = 0.010 * cos(u * PI * 2.0 + fase) * pow(t, 1.6)
			var r_e: float = rp + drape * nr
			var y_e: float = yp + drape * ny - onda_borda
			var p_ext: Vector3 = Vector3(cos(phi) * r_e, y_e, sin(phi) * r_e)
			var r_i: float = r_e - esp * nr
			var y_i: float = y_e - esp * ny
			var p_int: Vector3 = Vector3(cos(phi) * r_i, y_i, sin(phi) * r_i)
			var c_seg: Color = cor_bainha if t > 0.85 else cor_base
			var luz: float = lerpf(0.76, 1.12, clampf(0.5 + 0.5 * sin(u * PI * 2.5 + fase), 0.0, 1.0))
			luz *= lerpf(1.04, 0.86, t) + _pincel(p_ext.x, p_ext.z, fase)
			re.append(m.vert(p_ext, _tom(c_seg, luz)))
			ri.append(m.vert(p_int, _tom(c_seg, luz * 0.62)))
		ext_g.append(re)
		int_g.append(ri)

	for ia: int in range(na):
		for iw: int in range(nw):
			m.quad(ext_g[ia][iw], ext_g[ia + 1][iw], ext_g[ia + 1][iw + 1], ext_g[ia][iw + 1])
			m.quad(int_g[ia][iw], int_g[ia][iw + 1], int_g[ia + 1][iw + 1], int_g[ia + 1][iw])
	# Fecha a ponta inferior da barra e as laterais finas da aba.
	for iw: int in range(nw):
		m.quad(ext_g[na][iw], int_g[na][iw], int_g[na][iw + 1], ext_g[na][iw + 1])
	for ia: int in range(na):
		m.quad(ext_g[ia][0], int_g[ia][0], int_g[ia + 1][0], ext_g[ia + 1][0])
		m.quad(int_g[ia][nw], ext_g[ia][nw], ext_g[ia + 1][nw], int_g[ia + 1][nw])


## Roupas dobradas e enroladas dentro do cesto de vime (em attic.gd), saindo um pouco pelo bordo.
static func roupas_cesto(o: Pintor, centro: Vector3, r: float, h: float) -> void:
	o.local(centro)
	var m: MalhaSuave = MalhaSuave.new()
	var cor_creme: Color = o.cor(o.PANO)
	var cor_creme2: Color = o.cor("f4e0b8")
	var cor_salmao: Color = o.cor("fb9771")
	var cor_salmao2: Color = o.cor("e87d58")

	# 1. Forro/tecido amassado tampando a boca interna do cesto (para nao aparecer o tampao marrom).
	var nr_b: int = 4
	var na_b: int = 16
	var base_g: Array[PackedInt32Array] = []
	for ir: int in range(nr_b + 1):
		var fr: float = float(ir) / float(nr_b)
		var rr: float = r * 0.92 * fr
		var ring: PackedInt32Array = PackedInt32Array()
		for k: int in range(na_b):
			var ang: float = TAU * float(k) / float(na_b)
			var onda: float = 0.022 * sin(ang * 3.0 + fr * 4.0) * sin(fr * PI)
			var y: float = h + 0.014 + 0.036 * (1.0 - fr * fr) + onda
			var pt: Vector3 = Vector3(cos(ang) * rr, y, sin(ang) * rr)
			var luz: float = lerpf(0.62, 0.96, 1.0 - fr * 0.4) + 0.08 * sin(ang * 3.0 + fr * 4.0)
			ring.append(m.vert(pt, _tom(cor_creme2, luz)))
		base_g.append(ring)
	for ir: int in range(nr_b):
		for k: int in range(na_b):
			var k1: int = (k + 1) % na_b
			# r cresce (+R), ang cresce CW visto de cima (+Z no eixo +X): quad(r0[k], r1[k], r1[k1], r0[k1]) -> +Y!
			m.quad(base_g[ir][k], base_g[ir + 1][k], base_g[ir + 1][k1], base_g[ir][k1])

	# 2. Pilha de roupa creme dobrada em 3 camadas fofas no lado esquerdo-frente (-X, +Z).
	var rot_p1: Basis = Basis(Vector3.UP, 0.42) * Basis(Vector3.FORWARD, 0.14)
	_dobra_pano(m, Vector3(-0.115, h + 0.055, 0.065), rot_p1, 0.155, 0.034, 0.130, cor_creme2, 1.1)
	var rot_p2: Basis = Basis(Vector3.UP, 0.56) * Basis(Vector3.FORWARD, 0.18) * Basis(Vector3.RIGHT, 0.08)
	_dobra_pano(m, Vector3(-0.125, h + 0.104, 0.055), rot_p2, 0.148, 0.034, 0.122, cor_creme, 2.3)
	var rot_p3: Basis = Basis(Vector3.UP, 0.30) * Basis(Vector3.FORWARD, 0.22) * Basis(Vector3.RIGHT, -0.06)
	_dobra_pano(m, Vector3(-0.105, h + 0.152, 0.038), rot_p3, 0.132, 0.032, 0.108, cor_creme, 3.7)

	# 3. Rolo principal salmao/pessego enrolado (espiral visivel de 3/4 para a camera em cesto.jpg!).
	_rolo_tecido(m, Vector3(0.095, h + 0.112, 0.075), Vector3(0.55, 0.16, 0.82), 0.29, 0.084, 0.072, cor_salmao, cor_creme, 1.5)

	# 4. Segundo rolo salmao/pessego mais profundo atras-direita (+X, -Z), cruzado.
	_rolo_tecido(m, Vector3(0.085, h + 0.125, -0.095), Vector3(0.84, 0.22, -0.50), 0.27, 0.080, 0.068, cor_salmao2, cor_salmao, 3.2)

	# 5. Dobra fofa creme no fundo-esquerda (-X, -Z) preenchendo o volume de tras.
	var rot_f: Basis = Basis(Vector3.UP, -0.65) * Basis(Vector3.RIGHT, -0.22)
	_dobra_pano(m, Vector3(-0.085, h + 0.118, -0.105), rot_f, 0.145, 0.044, 0.115, cor_creme, 4.9)

	# 6. Duas abas de tecido saindo suavemente por cima do bordo do cesto com pregas drapeadas!
	# Aba frente-direita (salmao com bainha creme) voltada para cesto.jpg e chao.jpg (ang ~ 1.15 rad = +X,+Z).
	_aba_bordo(m, r, h, 1.12, 0.34, 0.125, cor_salmao, cor_creme, 1.2)
	# Aba frente-esquerda (creme com bainha salmao) voltada para o tapete (ang ~ 2.48 rad = -X,+Z).
	_aba_bordo(m, r, h, 2.52, 0.28, 0.095, cor_creme, cor_salmao, 2.8)

	# IMPORTANTE: sincronizar_bordas = true para manter bordas.size() == v.size() em Sotao!
	m.gravar(o, 6, true)
	o.volta()
