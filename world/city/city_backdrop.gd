extends "res://world/village/painter.gd"
## Fundo que se ve do mar: 4 formas variadas de casario em degraus na encosta (lote)
## com muros de socalco e caminhos, muralha de pedra com torres e portao, moinho
## com base em pedra e velas a rodar, farol de riscas a esquerda, dois veleiros
## com velas curvadas ao vento e enxarcias, e arvores da encosta com copa de woods.gd.

const ObraScript = preload("res://world/city/build_city.gd")
const BosqueScript = preload("res://world/village/woods.gd")

func construir(pai: Node3D) -> Dictionary:
	rng.seed = 7723

	_construir_muralha_encosta(pai)
	var velas_moinho := _construir_moinho(pai, Vector3(36.0, ObraScript.relevo_cidade(36.0, -72.0) - 0.3, -72.0))
	_construir_farol(pai, Vector3(-34.0, ObraScript.relevo_cidade(-34.0, 10.0) - 0.25, 10.0))
	_construir_veleiro(pai, "Veleiro1", Vector3(-24.0, 0.0, 26.0), 0.56, "a63628", 1.05)
	_construir_veleiro(pai, "Veleiro2", Vector3(23.0, 0.0, 25.0), -0.66, AZ, 0.96)

	return {"velas_moinho": velas_moinho}


## Muralha fortificada em pedra (camada = 1) coroando a encosta com ameias, 4 torres e portao.
func _construir_muralha_encosta(pai: Node3D) -> void:
	var pontos: Array[Vector3] = [
		Vector3(-46.0, 0.0, -78.0),
		Vector3(-32.0, 0.0, -85.0),
		Vector3(-16.0, 0.0, -88.5),
		Vector3(-2.0, 0.0, -90.0),
		Vector3(12.0, 0.0, -89.5),
		Vector3(28.0, 0.0, -86.5),
		Vector3(44.0, 0.0, -81.0),
	]
	for i: int in pontos.size():
		pontos[i].y = ObraScript.relevo_cidade(pontos[i].x, pontos[i].z) - 0.8

	for i: int in range(pontos.size() - 1):
		var a := pontos[i]
		var b := pontos[i + 1]
		var dist := Vector2(b.x - a.x, b.z - a.z).length()
		var n_seg := maxi(3, ceili(dist / 3.4))
		var ang := atan2(-(b.z - a.z), b.x - a.x)
		for s: int in n_seg:
			var t0 := float(s) / float(n_seg)
			var t1 := float(s + 1) / float(n_seg)
			var mid := a.lerp(b, (t0 + t1) * 0.5)
			mid.y = ObraScript.relevo_cidade(mid.x, mid.z) - 0.8
			if i == 3 and s == n_seg / 2:
				_portao_muralha(mid, ang)
				continue
			var comp := dist / float(n_seg) + 0.35
			local(mid, ang)
			camada = 1
			caixa(Vector3(0.0, 2.4, 0.0), Vector3(comp, 6.4, 1.55), "a89382", 0.04)
			caixa(Vector3(0.0, 5.65, 0.08), Vector3(comp, 0.28, 1.85), "c8b098", 0.025)
			for m: int in 3:
				var mx := (m - 1) * (comp / 3.0)
				caixa(Vector3(mx, 6.20, 0.62), Vector3(0.66, 0.88, 0.44), "bfa68e", 0.02)
			camada = -1
			volta()

	for ti: int in [0, 2, 4, 6]:
		var tp := pontos[ti]
		local(tp)
		camada = 1
		torno(O, [-1.5, 2.55, 0.0, 2.45, 7.6, 2.15, 7.9, 2.42, 8.7, 2.42], "9e8979", 10)
		for k: int in 8:
			var a_k := float(k) * TAU / 8.0
			caixa(Vector3(cos(a_k) * 2.18, 9.05, sin(a_k) * 2.18), Vector3(0.62, 0.72, 0.52), "bfa78f", 0.02)
		camada = 3
		torno(O, [8.95, 2.75, 10.6, 1.55, 12.1, 0.16], BARRO[ti % BARRO.size()], 10)
		camada = 5
		tubo(Vector3(0.0, 12.0, 0.0), Vector3(0.0, 13.0, 0.0), 0.05, FERRO, 6, 0.015)
		camada = -1
		volta()

	juntar(pai, "MuralhaEncosta", 450.0)

func _portao_muralha(p: Vector3, ang: float) -> void:
	local(p, ang)
	camada = 1
	for sx: float in [-1.0, 1.0]:
		caixa(Vector3(sx * 2.45, 3.3, 0.0), Vector3(2.2, 8.2, 2.3), "9a8475", 0.05)
		caixa(Vector3(sx * 2.45, 7.55, 0.0), Vector3(2.45, 0.34, 2.55), "c8b098", 0.025)
		camada = 3
		torno(Vector3(sx * 2.45, 7.70, 0.0), [0.0, 1.68, 2.15, 0.14], BARRO[2], 8)
		camada = 1
	camada = 5
	caixa(Vector3(0.0, 1.75, -0.35), Vector3(2.8, 3.5, 0.35), "2c212c")
	camada = 1
	arco(Vector3(0.0, 2.15, 0.92), 1.38, 1.05, 1.95, 1.85, "b39b88", true, 10)
	caixa(Vector3(0.0, 5.35, 0.0), Vector3(3.1, 2.5, 1.9), "a89382", 0.04)
	for m: int in 3:
		caixa(Vector3((m - 1) * 0.95, 6.95, 0.72), Vector3(0.58, 0.78, 0.42), "c2a890", 0.02)
	camada = -1
	volta()

## Moinho de vento no alto da encosta direita com base em pedra (camada = 1) e velas giratorias.
func _construir_moinho(pai: Node3D, p: Vector3) -> Node3D:
	local(p, -0.24)
	# Base em pedra (camada = 1) e torre conica rebocada (camada = 0).
	camada = 1
	torno(O, [-1.6, 3.05, 0.8, 2.95, 1.1, 2.78], "958072", 12)
	camada = 0
	torno(O, [1.0, 2.74, 4.4, 2.32, 7.6, 1.96], CAL, 12)
	camada = -1
	torno(O, [7.45, 2.28, 7.75, 2.34], P, 12)
	camada = 3
	torno(O, [7.72, 2.46, 9.25, 1.38, 10.65, 0.14], BARRO[0], 12)
	camada = -1
	caixa(Vector3(0.0, 1.75, 2.66), Vector3(1.08, 1.85, 0.24), P, 0.02)
	caixa(Vector3(0.0, 4.95, 2.28), Vector3(0.85, 1.05, 0.20), AZ, 0.02)
	camada = 5
	caixa(Vector3(0.0, 4.95, 2.34), Vector3(0.54, 0.76, 0.14), "302434")
	camada = -1
	tubo(Vector3(0.0, 7.15, 1.55), Vector3(0.0, 7.15, 2.75), 0.24, ESC, 8)
	var hub_mundo := origem * Vector3(0.0, 7.15, 2.65)
	var bas_moinho := origem.basis
	volta()
	juntar(pai, "Moinho", 450.0)

	var no_velas := Node3D.new()
	no_velas.name = "VelasMoinhoEixo"
	no_velas.position = hub_mundo
	no_velas.basis = bas_moinho
	pai.add_child(no_velas)

	torno(O, [-0.18, 0.34, 0.18, 0.30], P, 8)
	for i: int in 4:
		local(O, Basis(Z, float(i) * PI * 0.5))
		viga(Vector3(0.0, 0.0, 0.0), Vector3(0.0, 4.95, 0.0), 0.14, ESC, 0.14, 0.01)
		viga(Vector3(0.76, 0.95, 0.02), Vector3(0.76, 4.82, 0.02), 0.07, P)
		for k: int in 7:
			var yk := 1.05 + float(k) * 0.62
			viga(Vector3(0.0, yk, 0.02), Vector3(0.78, yk, 0.02), 0.06, MEL)
		camada = 6
		dupla([
			Vector3(0.08, 1.08, 0.06),
			Vector3(0.78, 1.08, 0.12),
			Vector3(0.78, 4.78, 0.14),
			Vector3(0.08, 4.78, 0.06),
		], PANO)
		camada = -1
		volta()
	juntar(no_velas, "VelasMoinho", 450.0)
	return no_velas

## Farol pequeno de riscas vermelhas e creme (camada = 0) com base e galeria em pedra (camada = 1/8).
func _construir_farol(pai: Node3D, p: Vector3) -> void:
	local(p)
	camada = 8
	torno(O, [-2.6, 3.25, -1.35, 3.05], "7c6c65", 10)
	camada = 1
	torno(O, [-1.35, 3.05, 0.85, 2.72, 1.05, 2.52], "a69180", 10)

	camada = 0
	var cores_f := [CAL, "c73c28", CAL, "c73c28", CAL]
	var y_ini := 1.05
	var h_faixa := 1.65
	for i: int in 5:
		var y0 := y_ini + float(i) * h_faixa
		var y1 := y0 + h_faixa
		var r0 := lerpf(2.26, 1.48, float(i) / 5.0)
		var r1 := lerpf(2.26, 1.48, float(i + 1) / 5.0)
		torno(O, [y0, r0, y1, r1], cores_f[i], 12)
	camada = -1

	caixa(Vector3(0.0, 1.95, 2.15), Vector3(0.95, 1.65, 0.25), P, 0.02)

	var y_gal := y_ini + 5.0 * h_faixa
	camada = 1
	torno(O, [y_gal - 0.18, 1.48, y_gal + 0.18, 1.92, y_gal + 0.34, 1.92], "b59e88", 12)
	camada = 5
	for k: int in 10:
		var a0 := float(k) * TAU / 10.0
		var a1 := float(k + 1) * TAU / 10.0
		var q0 := Vector3(cos(a0) * 1.82, y_gal + 0.34, sin(a0) * 1.82)
		var q1 := Vector3(cos(a1) * 1.82, y_gal + 0.34, sin(a1) * 1.82)
		tubo(q0, q0 + Y * 0.82, 0.032, FERRO, 5)
		tubo(q0 + Y * 0.82, q1 + Y * 0.82, 0.032, FERRO, 5)
	torno(O, [y_gal + 0.34, 1.18, y_gal + 1.95, 1.18], "ffe182", 10)
	for k: int in 6:
		var ak := float(k) * TAU / 6.0
		tubo(Vector3(cos(ak) * 1.24, y_gal + 0.34, sin(ak) * 1.24), Vector3(cos(ak) * 1.24, y_gal + 1.98, sin(ak) * 1.24), 0.04, FERRO, 5)
	camada = 3
	torno(O, [y_gal + 1.95, 1.42, y_gal + 2.45, 1.15, y_gal + 3.05, 0.42, y_gal + 3.35, 0.10], "c73c28", 10)
	camada = 5
	tubo(Vector3(0.0, y_gal + 3.30, 0.0), Vector3(0.0, y_gal + 4.10, 0.0), 0.045, OURO, 6, 0.015)
	camada = -1
	volta()
	juntar(pai, "Farol", 450.0)

## Malha curva de vela enfunada com barriga ao vento e esteira arqueada (camada = 6).
func _vela_curva(larg_topo: float, larg_base: float, alt: float, barriga: float, z_off: float, y_topo: float) -> void:
	camada = 6
	var nx := 6
	var ny := 5
	for j: int in ny:
		var v0 := float(j) / float(ny)
		var v1 := float(j + 1) / float(ny)
		var tom := variar(PANO, 0.90 + 0.12 * sin(PI * (v0 + v1) * 0.5))
		for i: int in nx:
			var u0 := float(i) / float(nx)
			var u1 := float(i + 1) / float(nx)
			var p00 := _pt_vela(u0, v0, larg_topo, larg_base, alt, barriga, z_off, y_topo)
			var p10 := _pt_vela(u1, v0, larg_topo, larg_base, alt, barriga, z_off, y_topo)
			var p11 := _pt_vela(u1, v1, larg_topo, larg_base, alt, barriga, z_off, y_topo)
			var p01 := _pt_vela(u0, v1, larg_topo, larg_base, alt, barriga, z_off, y_topo)
			dupla([p00, p10, p11, p01], tom)
	camada = -1

func _pt_vela(u: float, v: float, lt: float, lb: float, alt: float, barriga: float, z_off: float, y_topo: float) -> Vector3:
	var half_w := lerpf(lt, lb, v) * (1.0 + 0.06 * sin(PI * v))
	var px := (u * 2.0 - 1.0) * half_w
	# Esteira inferior suavemente arqueada para cima no centro (sem retangulo rigido).
	var arco_pe := 0.34 * sin(PI * u) * v * v
	var py := y_topo - alt * v + arco_pe
	# Barriga tridimensional cheia ao vento: maior no centro vertical e horizontal.
	var bulge := barriga * sin(PI * v) * (0.48 + 0.52 * sin(PI * u))
	var pz := z_off + bulge + 0.18 * v
	return Vector3(px, py, pz)

## Vela triangular / bujarrona curvada ao vento (malha subdividida 4x4, camada = 6).
func _vela_triangular_curva(p_topo: Vector3, p_proa: Vector3, p_escota: Vector3, barriga_x: float) -> void:
	camada = 6
	var n := 4
	for j: int in n:
		var v0 := float(j) / float(n)
		var v1 := float(j + 1) / float(n)
		for i: int in n:
			var u0 := float(i) / float(n)
			var u1 := float(i + 1) / float(n)
			var q00 := _pt_tri(u0, v0, p_topo, p_proa, p_escota, barriga_x)
			var q10 := _pt_tri(u1, v0, p_topo, p_proa, p_escota, barriga_x)
			var q11 := _pt_tri(u1, v1, p_topo, p_proa, p_escota, barriga_x)
			var q01 := _pt_tri(u0, v1, p_topo, p_proa, p_escota, barriga_x)
			if j == 0:
				dupla([p_topo, q11, q01], PANO)
			else:
				dupla([q00, q10, q11, q01], variar(PANO, 0.93 + 0.08 * sin(PI * v0)))
	camada = -1

func _pt_tri(u: float, v: float, p_topo: Vector3, p_proa: Vector3, p_escota: Vector3, barriga_x: float) -> Vector3:
	var borda_a := p_topo.lerp(p_proa, v)
	var borda_b := p_topo.lerp(p_escota, v)
	var p := borda_a.lerp(borda_b, u)
	var k := sin(PI * v) * sin(PI * u)
	p.x += barriga_x * k
	p.z += 0.28 * k
	return p

## Veleiro grande ancorado ao largo com velas enfunadas em curva e enxarcias completas.
func _construir_veleiro(pai: Node3D, nome: String, p: Vector3, ang: float, cor_faixa: String, esc: float) -> void:
	local(p, Basis(Y, ang).scaled(Vector3.ONE * esc))
	var secs: Array = [
		[-7.2, 1.45, -0.85, 2.35],
		[-4.8, 2.35, -1.10, 1.75],
		[-1.0, 2.55, -1.15, 1.45],
		[3.2, 2.20, -1.05, 1.55],
		[6.4, 1.15, -0.75, 1.95],
		[8.6, 0.14, -0.25, 2.45],
	]
	for i: int in range(secs.size() - 1):
		var s0: Array = secs[i]
		var s1: Array = secs[i + 1]
		var z0: float = float(s0[0]); var w0: float = float(s0[1]); var yb0: float = float(s0[2]); var yt0: float = float(s0[3])
		var z1: float = float(s1[0]); var w1: float = float(s1[1]); var yb1: float = float(s1[2]); var yt1: float = float(s1[3])
		var ym0 := lerpf(yb0, yt0, 0.62)
		var ym1 := lerpf(yb1, yt1, 0.62)
		for sx: float in [-1.0, 1.0]:
			var b0 := Vector3(sx * w0 * 0.48, yb0, z0)
			var b1 := Vector3(sx * w1 * 0.48, yb1, z1)
			var m0 := Vector3(sx * w0, ym0, z0)
			var m1 := Vector3(sx * w1, ym1, z1)
			var t0 := Vector3(sx * w0 * 0.94, yt0, z0)
			var t1 := Vector3(sx * w1 * 0.94, yt1, z1)
			var g := Vector3(sx, -0.2, 0.0)
			face([b0, b1, m1, m0], ESC, g)
			face([m0, m1, t1, t0], cor_faixa if i % 2 == 1 else P, Vector3(sx, 0.2, 0.0))
		face([
			Vector3(-w0 * 0.92, yt0 - 0.12, z0),
			Vector3(w0 * 0.92, yt0 - 0.12, z0),
			Vector3(w1 * 0.92, yt1 - 0.12, z1),
			Vector3(-w1 * 0.92, yt1 - 0.12, z1),
		], MEL, Y)
	# Espelho de popa e castelo com janelas.
	caixa(Vector3(0.0, 1.35, -7.25), Vector3(2.85, 2.25, 0.26), ESC, 0.04)
	caixa(Vector3(0.0, 2.15, -5.85), Vector3(3.35, 1.05, 2.85), P, 0.03)
	camada = 5
	for jx: float in [-0.75, 0.0, 0.75]:
		caixa(Vector3(jx, 1.85, -7.38), Vector3(0.42, 0.56, 0.08), "ffdf84")
	camada = -1
	# Gurupes (mastro de proa) + estai de cabresto.
	tubo(Vector3(0.0, 2.05, 6.8), Vector3(0.0, 3.65, 12.4), 0.16, P, 7, 0.07)
	tubo(Vector3(0.0, 0.85, 8.1), Vector3(0.0, 3.35, 11.4), 0.03, ESC, 4)

	var mastros: Array = [
		[0.2, 14.8, 4.4, 2.28],
		[4.6, 11.6, 3.4, 1.88],
	]
	for mi: int in mastros.size():
		var m_spec: Array = mastros[mi]
		var mz: float = float(m_spec[0])
		var mh: float = float(m_spec[1])
		var mv: float = float(m_spec[2])
		var boca_m: float = float(m_spec[3])
		tubo(Vector3(0.0, 1.35, mz), Vector3(0.0, mh, mz), 0.22, P, 8, 0.085)
		caixa(Vector3(0.0, mh * 0.62, mz), Vector3(1.55, 0.22, 1.20), ESC, 0.03)
		# Duas vergas levemente braceadas com velas curvas de barriga ao vento.
		for k: int in 2:
			var yv := mh * (0.44 if k == 0 else 0.77)
			var lv := mv * (1.0 if k == 0 else 0.72)
			var hv := 3.65 if k == 0 else 2.55
			var barr := 1.25 if k == 0 else 0.88
			local(Vector3(0.0, 0.0, mz), 0.16 if mi == 0 else 0.20)
			tubo(Vector3(-lv, yv, 0.20), Vector3(lv, yv, 0.20), 0.095, MEL, 6, 0.068)
			_vela_curva(lv * 0.90, lv * 0.96, hv, barr, 0.24, yv - 0.06)
			# Amantilhos (cabos das pontas da verga ate o topo do mastro).
			for sx: float in [-1.0, 1.0]:
				tubo(Vector3(sx * lv * 0.92, yv, 0.20), Vector3(0.0, minf(mh - 0.3, yv + 2.8), 0.0), 0.020, ESC, 4)
			volta()

		# Enxarcias completas (4 cabos por bordo + degraus horizontais enfrechates + enxarcia superior).
		var y_base_e := 1.62
		var y_topo_e := mh * 0.62
		for sx: float in [-1.0, 1.0]:
			var z_cabos: Array[float] = [mz - 1.15, mz - 0.38, mz + 0.38, mz + 1.15]
			var bases: Array[Vector3] = []
			var topos: Array[Vector3] = []
			for ci: int in 4:
				var p_b := Vector3(sx * boca_m, y_base_e, z_cabos[ci])
				var p_t := Vector3(sx * 0.42, y_topo_e, mz + (float(ci) - 1.5) * 0.18)
				bases.append(p_b)
				topos.append(p_t)
				tubo(p_b, p_t, 0.036, ESC, 4)
			# Enfrechates (degraus horizontais da escada de corda).
			for r_i: int in range(1, 9):
				var fr := float(r_i) / 9.0
				var q_ini := bases[0].lerp(topos[0], fr)
				var q_fim := bases[3].lerp(topos[3], fr)
				tubo(q_ini, q_fim, 0.020, "5c3c28", 4)
			# Enxarcia superior do cesto de gavea ate o tope.
			tubo(Vector3(sx * 0.72, y_topo_e, mz - 0.22), Vector3(sx * 0.14, mh * 0.94, mz), 0.024, ESC, 4)
			tubo(Vector3(sx * 0.72, y_topo_e, mz + 0.22), Vector3(sx * 0.14, mh * 0.94, mz), 0.024, ESC, 4)

		# Flamula no topo do mastro acompanhando o vento que enfunou as velas (+Z).
		camada = 6
		dupla([
			Vector3(0.0, mh - 0.15, mz),
			Vector3(0.0, mh - 0.65, mz),
			Vector3(0.55, mh - 0.38, mz + 2.15),
		], cor_faixa)
		camada = -1

	# Estais longitudinais entre mastros, popa e proa.
	tubo(Vector3(0.0, 14.4, 0.2), Vector3(0.0, 2.35, -6.9), 0.036, ESC, 4)
	tubo(Vector3(0.0, 14.2, 0.2), Vector3(0.0, 11.2, 4.6), 0.036, ESC, 4)
	tubo(Vector3(0.0, 9.2, 0.2), Vector3(0.0, 3.8, 4.6), 0.030, ESC, 4)
	tubo(Vector3(0.0, 11.2, 4.6), Vector3(0.0, 3.60, 12.1), 0.036, ESC, 4)
	tubo(Vector3(0.0, 7.6, 4.6), Vector3(0.0, 3.05, 9.8), 0.030, ESC, 4)

	# Duas velas triangulares de proa (bujarronas) e vela de estai entre mastros, todas curvadas.
	_vela_triangular_curva(Vector3(0.0, 10.9, 4.8), Vector3(0.0, 3.68, 11.8), Vector3(0.25, 3.85, 6.8), 0.85)
	_vela_triangular_curva(Vector3(0.0, 7.4, 4.7), Vector3(0.0, 3.12, 9.6), Vector3(0.20, 3.30, 5.2), 0.62)
	_vela_triangular_curva(Vector3(0.0, 13.4, 0.4), Vector3(0.0, 5.6, 4.4), Vector3(0.25, 5.4, 1.0), 0.78)
	# Mezena curva na popa (retranca + carangueja + vela completa ligada ao mastro).
	tubo(Vector3(0.0, 3.35, 0.0), Vector3(0.0, 3.55, -6.2), 0.085, MEL, 6)
	tubo(Vector3(0.0, 8.85, 0.0), Vector3(0.0, 10.6, -4.4), 0.075, MEL, 6)
	_vela_triangular_curva(Vector3(0.0, 10.3, -4.2), Vector3(0.0, 3.55, -5.9), Vector3(0.0, 3.45, -0.3), 0.92)
	_vela_triangular_curva(Vector3(0.0, 8.85, -0.15), Vector3(0.0, 10.3, -4.2), Vector3(0.0, 3.45, -0.3), 0.78)
	volta()
	juntar(pai, nome, 450.0)
