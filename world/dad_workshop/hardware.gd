extends "res://world/dad_workshop/ironwork.gd"
## As peças derrubadas são decorativas. Só o volume grande dos móveis bloqueia a passagem.
func montar(s) -> void:
	bigorna(Vector3(-1.846, 0.0, -.624))
	s.sombra(s, Vector3(-1.846, 0.0, -.624), 1.62, 1.51)
	s.bloco(Vector3(-1.959, .584, -.624), Vector3(1.079, 1.176, .862))
	# Perfil afunilado do corno, no eixo da bigorna.
	var corno := ConvexPolygonShape3D.new()
	var pontos := PackedVector3Array()
	for aro in [Vector3(-.968,1.116,.01),Vector3(-.818,1.094,.063),Vector3(-.592,1.049,.106),Vector3(-.396,1.03,.13)]:
		for i in 12:
			var a := i*TAU/12
			pontos.append(Vector3(aro.x,aro.y+aro.z*sin(a),aro.z*cos(a)))
	corno.points = pontos
	_volume(s,corno,Vector3(-1.846,0,-.624),-.133)
	s.bloco(Vector3(-1.846,.17,-.624),Vector3(.945,.34,.945))
	fole()
	s.bloco(Vector3(-.754, .913, -2.682), Vector3(1.57, 1.851, 1.355))
	tina(Vector3(3.836, 0.0, .064))
	s.juntar(juntar(s, "TinaEFole"))
	tubo(Vector3(3.836, .814, .064), Vector3(3.836, .829, .064), .555, "4895a2", 26)
	s.agua.shader = preload("tub.gdshader")
	juntar(s, "Agua", 0, false).material_override = s.agua
	s.sombra(s, Vector3(3.836, 0.0, .064), 1.875, 1.775)
	var aro_tina := CylinderShape3D.new()
	aro_tina.radius = .653
	aro_tina.height = .96
	_volume(s,aro_tina,Vector3(3.836,.48,.064),0.0)
	# Correntes da talha e balancim, fora do caminho da câmera.
	var era_r: bool = redondo
	redondo = true
	for i in 2:
		corrente(Vector3(-.78 + float(i) * .43, 3.073, -1.993), 6 + i * 3)
	caixa(Vector3(.011, 3.124, -1.994), Vector3(2.89, .187, .246), P, .020)
	corrente(Vector3(4.052, 3.134, -1.164), 11)
	caixa(Vector3(4.04, 3.131, -1.161), Vector3(.96, .23, .184), P, .020)
	# Manilha de ferro ligando o último elo à grande argola de bronze.
	mat_id = MAT_FERRO
	caixa(Vector3(4.052, 1.87, -1.164), Vector3(.068, .085, .068), FERRO, .014)
	mat_id = MAT_OURO
	argola(Vector3(4.052, 1.697, -1.164), .172, .029, BRONZE, 20)
	mat_id = MAT_AUTO
	# Suporte superior esquerdo com 4 martelos variados.
	caixa(Vector3(-.663, 2.638, -3.527), Vector3(1.649, .128, .116), CABO, .016)
	redondo = era_r
	for j in 4:
		var q := Vector3(-1.219 + float(j) * .373, 2.637, -3.452)
		tubo(q, q + Z * .233, .030, BRONZE, 8)
		martelo(q + Z * .121 - Y * .433, .061 * sin(float(j) * 2.7), .94 + .09 * sin(float(j) * 1.4), false, j % 3)
	# Painel central de ferramentas na parede norte (com variação entre peças lado a lado).
	local(Vector3(2.176, 0.0, -3.476))
	redondo = true
	for h_r in [1.328, 2.159]:
		caixa(Y * h_r, Vector3(2.891, .136, .116), ESC, .018)
		caixa(Y * h_r + Z * .061, Vector3(2.798, .076, .022), MEL, .008)
		for j in [-1, 1]:
			bola(Vector3(float(j) * 1.35, h_r, .078), Vector3.ONE * .024, OURO, 6)
			bola(Vector3(float(j) * .68, h_r, .076), Vector3.ONE * .018, FERRO, 6)
	redondo = era_r
	for i in 6:
		var x: float = (float(i) - 2.5) * .454
		for j in [-1, 1]:
			tubo(Vector3(x + float(j) * .069, 2.156, .069), Vector3(x + float(j) * .069, 2.156, .236), .017, BRONZE, 8)
		if i in [1, 3]:
			tenaz(Vector3(x, 1.613, .167), .04 if i == 1 else -.05, false, .018 if i == 1 else -.012)
		else:
			martelo(Vector3(x, 1.68, .17), -.03 + .025 * sin(float(i) * 2.1), .93 + .08 * cos(float(i) * 1.9), false, i % 3)
	volta()
	# Parede leste (suporte forjado para espadas: lâminas pousam nos ganchos à frente das vigas sem atravessar!).
	local(Vector3(4.517, 0.0, -1.022), -PI * .5)
	redondo = true
	# Duas pranchas chanfradas encostadas na parede (z_max = +0.042, 11 cm atrás das lâminas!).
	mat_id = MAT_MADEIRA
	for h_e in [2.15, 1.52]:
		caixa(Vector3(0.0, h_e, 0.0), Vector3(1.94, .148, .084), P, .018)
		caixa(Vector3(0.0, h_e, .044), Vector3(1.86, .082, .018), MEL, .006)
		mat_id = MAT_FERRO
		for sx in [-.86, .86]:
			caixa(Vector3(sx, h_e, .046), Vector3(.055, .155, .028), FERRO, .006)
			bola(Vector3(sx, h_e + .042, .062), Vector3.ONE * .014, OURO, 5)
			bola(Vector3(sx, h_e - .042, .062), Vector3.ONE * .014, OURO, 5)
		mat_id = MAT_MADEIRA
	for i in 4:
		var x_e: float = .435 * float(i) - .641
		# Par de ganchos/forquilhas de ferro forjado projetados até z = +0.20 para sustentar a guarda.
		mat_id = MAT_FERRO
		for sg in [-1, 1]:
			var gx: float = x_e + float(sg) * .068
			tubo(Vector3(gx, 2.155, .03), Vector3(gx, 2.155, .185), .015, FERRO, 8)
			tubo(Vector3(gx, 2.155, .185), Vector3(gx, 2.192, .206), .014, FERRO, 8, .010)
			bola(Vector3(gx, 2.194, .207), Vector3.ONE * .013, BRONZE, 6)
		# Pequeno apoio inferior saindo da prancha de baixo e encostando suavemente atrás da lâmina (z <= 0.145).
		tubo(Vector3(x_e, 1.52, .03), Vector3(x_e, 1.52, .135), .013, FERRO, 7)
		caixa(Vector3(x_e, 1.52, .138), Vector3(.085, .024, .016), BRONZE, .005)
		mat_id = MAT_AUTO
		# Espada pousada nos dois ganchos em z = +0.168 (nunca atravessa a viga em z <= +0.053!).
		var curva_e: float = [.0, .095, .0, .125][i % 4]
		lamina(Vector3(x_e, 2.168, .168), curva_e, i)
	redondo = era_r
	volta()
	local(Vector3(4.202, 0.0, 1.971), -1.812)
	ancora(Vector3(0.0, -.042, 0.0), 1.186, .035)
	corda(Vector3(.37, .059, .244), .228, 3)
	volta()
	s.bloco(Vector3(4.10, 1.03, 1.974), Vector3(.782, 2.108, 1.614))
	local(Vector3(-4.035, 0.0, 2.862), .845)
	ancora(Vector3(0.0, -.064, 0.0), 1.274, -.12)
	volta()
	s.bloco(Vector3(-4.065, .975, 2.927), Vector3(.876, 1.974, 1.275))
	for i in 2:
		var b := Vector3(-1.635 + float(i) * .838, 0.0, 3.072)
		barril(b, 1.04)
		s.sombra(s, b, 1.34, 1.24)
		corda(b + Y * 1.023, .211, 3 + i)
	s.bloco(Vector3(-1.203, .515, 3.126), Vector3(1.53, 1.03, .86))
	carvao(Vector3(-4.137, 0.0, -1.186))
	s.bloco(Vector3(-4.137, .404, -1.186), Vector3(.891, .82, .862))
	s.sombra(s, Vector3(-4.137, 0.0, -1.186), 1.313, 1.306)
	lampiao(Vector3(3.928, 2.886, -3.569))
	detalhes()
	s.juntar(juntar(s, "Oficio"))
	for lado in 2:
		var partida := lado == 1
		var grupo: Node3D = s.avesso if partida else s.ordem
		bancada(s, grupo, partida)
		prateleira(partida)
		s.sombra(grupo, s.BARRIL, 1.591, 1.463)
		if partida:
			aberto(s.BARRIL)
			desordem()
		else:
			barril(s.BARRIL, 1.245)
			corda(s.BARRIL + Y * 1.212, .274, 3)
			# A barriga da cabeça apoia no centro da mesa da bigorna.
			var cabo := Vector3.BACK.rotated(Y, .49) * (.52 * .871)
			martelo(Vector3(-1.846, 1.135 + .071 * 1.12 * .871, -.624) - cabo, .49, .871, true, 1)
		s.juntar(juntar(grupo, "Ferramentas"))
	s.bloco(s.BARRIL + Y * .601, Vector3(.902, 1.21, .901))
	fagulha(s, s.BANCA)
	fagulha(s, s.PEGADA)

func detalhes() -> void:
	# Uma âncora por forjar, seu risco a giz e gabaritos de madeira.
	local(Vector3(-2.917, 1.939, 3.546), PI)
	caixa(O, Vector3(2.036, 1.532, .083), ESC, .027)
	caixa(Z * .047, Vector3(1.93, 1.401, .048), "294953", .016)
	local(Z * .097)
	argola(Y * .493, .088, .011, PANO)
	fio([Y * .411, -Y * .49], .012, PANO)
	fio([-X * .308 + Y * .24, X * .308 + Y * .24], .015, PANO)
	for i in [-1, 1]:
		fio([-Y * .487, Vector3(.264 * float(i), -.404, 0.0), Vector3(.475 * float(i), -.186, 0.0), Vector3(.364 * float(i), -.19, 0.0)], .014, PANO)
		fio([Vector3(.474 * float(i), -.181, 0.0), Vector3(.467 * float(i), -.316, 0.0)], .014, PANO)
		for j in 8:
			var p := Vector3(.693 * float(i), -.47 + float(j) * .14, 0.0)
			tubo(p, p + X * (.12 if j % 2 != 0 else .061), .006, CAL)
	volta()
	volta()
	local(Vector3(-4.516, 0.0, 2.658), PI * .5)
	caixa(Y * 2.39, Vector3(1.44, .127, .106), P, .012)
	for i in 3:
		var q := Vector3(float(i - 1) * .443, 2.372, .161)
		tubo(q - Z * .15, q + Z * .069, .028, FERRO)
		local(q, Basis.from_scale(Vector3(.908, 1.72, 1.0)))
		for j in 3:
			argola(-Y * .169 + Z * .033 * float(j), .188 + float(j) * .009, .019, "d1934c")
		volta()
	volta()
	# Pinças longas para o carvão junto ao ombro da fornalha.
	for i in 3:
		var a := Vector3(-4.372 + float(i) * .14, .015, -1.62)
		var b := a + Vector3(-.052, 1.336 + .193 * sin(float(i) * 2.0), -.244)
		viga(a, b, .036, FERRO)
		argola(b, .078, .018, ACO)
	# Cinzéis, punções e talhadeiras variados nos suportes inferiores.
	var era_r: bool = redondo
	redondo = true
	for j in 2:
		var a := Vector3(1.044 + float(j) * .94, 1.51, -3.35)
		for k in 3:
			var p := a + X * (float(k) * .212)
			cinzel(p + Vector3(0.0, .01 * sin(float(j * 3 + k) * 2.1), 0.0), j * 3 + k, .94 + .12 * fposmod(float(j * 3 + k) * .37, 1.0))
		caixa(a + Vector3(.212, -.148, -.026), Vector3(.827, .072, .284), MEL, .014)
	redondo = era_r

func tina(p: Vector3) -> void:
	# Tina de têmpera com 20 aduelas individuais curvadas, borda molhada escurecida,
	# duas alças laterais com argolas de ferro e 3 aros martelados rebitados.
	var era_r: bool = redondo
	var era_m: float = mat_id
	redondo = true
	local(p)
	# Núcleo interno escuro e úmido (aparece nas frestas das aduelas e abaixo da linha d'água).
	mat_id = MAT_MADEIRA
	mat_ao = .55
	torno(O, [0.0, .405, .36, .495, .74, .568, .825, .572], ESC, 20)
	mat_ao = 1.0
	# 20 aduelas individuais chanfradas em dois trechos formando leve barriga/curvatura real.
	var n_ad := 20
	var tons_ad: Array[String] = [MEL, CABO, P, "a6582e", CABO]
	for j in n_ad:
		local(O, TAU * float(j) / float(n_ad))
		var c_ad: Color = variar(tons_ad[j % tons_ad.size()], rng.randf_range(.92, 1.08))
		var alca: bool = j == 3 or j == 13
		var h_top: float = .965 if alca else (.852 + .008 * sin(float(j) * 3.7))
		var r_bot: float = .424
		var r_mid: float = .522
		var r_top: float = .592 + (.012 if alca else 0.0)
		# Trecho inferior (seco/médio) e superior (molhado perto da água).
		mat_ao = .95
		viga(Vector3(0.0, .005, r_bot), Vector3(0.0, .44, r_mid), .166, c_ad, .054, .010)
		mat_ao = .80
		viga(Vector3(0.0, .43, r_mid), Vector3(0.0, h_top, r_top), .176, variar(c_ad, .92), .054, .010)
		if alca:
			# Orelha reforçada com argola de ferro para levantar/mover a tina.
			mat_id = MAT_FERRO
			mat_ao = 1.0
			caixa(Vector3(0.0, .90, r_top + .026), Vector3(.085, .068, .036), FERRO, .008)
			local(Vector3(0.0, .865, r_top + .052), Basis(X, .28))
			argola(O, .058, .013, FERRO, 12)
			volta()
			mat_id = MAT_MADEIRA
		volta()
	mat_ao = 1.0
	# 3 aros grossos de ferro martelado abraçando com folga a face externa das aduelas.
	mat_id = MAT_FERRO
	var aros_t: Array = [[.115, .474, .056], [.535, .572, .058], [.755, .616, .062]]
	for a_info in aros_t:
		var y_a: float = float(a_info[0])
		var r_a: float = float(a_info[1])
		var h_a: float = float(a_info[2])
		torno(Y * y_a, [0.0, r_a, .007, r_a + .018, h_a - .007, r_a + .018, h_a, r_a], FERRO, 24)
		# Rebites ao redor do aro (e dupla na emenda).
		for k in 10:
			var ang_k: float = TAU * float(k) / 10.0 + y_a * 2.5
			var pr := Vector3(cos(ang_k) * (r_a + .020), y_a + h_a * .5, sin(ang_k) * (r_a + .020))
			mat_id = MAT_OURO if k % 3 == 0 else MAT_FERRO
			bola(pr, Vector3.ONE * .016, BRONZE if k % 3 == 0 else ACO, 6)
		mat_id = MAT_FERRO
	volta()
	mat_id = era_m
	redondo = era_r

func carvao(p: Vector3) -> void:
	cesto(p, .392, .603)
	mat_id = MAT_CARVAO
	# Miolo escuro sob as lascas, do fundo até a encosta da pilha.
	torno(p,[.023,.269,.508,.321,.578,.309,.673,.215,.742,.055],"231f2d",15)
	for i in 47:
		var d := Vector3(cos(float(i) * 2.4), 0.0, sin(float(i) * 2.4)) * sqrt(float(i) / 47.0) * .282
		var sx: float = rng.randf_range(.068, .115)
		var sy: float = rng.randf_range(.055, .088)
		var sz: float = rng.randf_range(.065, .105)
		local(p + d + Y * (.746 - .16 * float(i) / 47.0), Basis(Y, float(i) * 1.7) * Basis(X, sin(float(i)) * .5))
		caixa(O, Vector3(sx, sy, sz), sorte(["231f2d", "342d3b", "281f26", "474453"]), .018)
		volta()
	mat_id = MAT_AUTO

func bancada(s, g: Node3D, quebrada: bool) -> void:
	var era_r: bool = redondo
	var era_t: float = torto
	redondo = true
	torto = 0.0
	s.sombra(g, s.BANCA, 4.542, 2.226)
	var h: float = s.ALTURA if quebrada else .925
	# A bancada tombou sobre a travessa. O topo das tábuas fica exatamente em y = h para o mapa.
	local(s.BANCA)
	s.bloco(s.BANCA + Y * h * .5, Vector3(2.923, h, 1.343), g)
	# 6 tábuas grossas chanfradas com frestas reais, variação de cor/veio e cravos de ferro.
	var tons_tab: Array[String] = [MEL, CABO, "b96636", MEL, "a6582e", CABO]
	mat_id = MAT_MADEIRA
	for j in 6:
		var z_t: float = (float(j) - 2.5) * .224
		var cor_t: Color = variar(tons_tab[j], rng.randf_range(.93, 1.07))
		mat_seed = 40.0 + float(j) * 7.3
		auto_seed = false
		caixa(Vector3(0.0, h - .065, z_t), Vector3(2.95, .13, .212), cor_t, .016)
		auto_seed = true
		# Cabeças de pregos/cravos de ferro batido nas extremidades das tábuas (fora da área do mapa!).
		mat_id = MAT_FERRO
		for sx in [-1.20, 1.20]:
			bola(Vector3(sx, h + .003, z_t + (.032 if j % 2 == 0 else -.032)), Vector3(.018, .009, .018), FERRO, 6)
		mat_id = MAT_MADEIRA
	# Sub-fundo escuro entre frestas das tábuas (para o vão ter profundidade real).
	mat_ao = .55
	caixa(Vector3(0.0, h - .092, 0.0), Vector3(2.74, .06, 1.24), ESC, .008)
	mat_ao = 1.0
	# Testeiras de borda reforçadas com encaixe e pinos de latão.
	for i in [-1, 1]:
		var si: float = float(i)
		caixa(Vector3(1.36 * si, h - .072, 0.0), Vector3(.155, .168, 1.385), P, .018)
		# Braçadeira de ferro nos cantos da bancada.
		mat_id = MAT_FERRO
		caixa(Vector3(1.425 * si, h - .072, .675), Vector3(.042, .142, .072), FERRO, .008)
		caixa(Vector3(1.425 * si, h - .072, -.675), Vector3(.042, .142, .072), FERRO, .008)
		mat_id = MAT_OURO
		for j in [-1, 1]:
			bola(Vector3(1.448 * si, h - .04, float(j) * .54), Vector3(.016, .016, .012), BRONZE, 6)
			bola(Vector3(1.448 * si, h - .105, float(j) * .54), Vector3(.016, .016, .012), BRONZE, 6)
		mat_id = MAT_MADEIRA
		# Longarinas sob o tampo.
		caixa(Vector3(0.0, h - .198, si * .464), Vector3(2.605, .148, .112), ESC, .016)
		# Pernas robustas chanfradas com mãos-francesas ou pernas tombadas.
		for j in [-1, 1]:
			var sj: float = float(j)
			var a := Vector3(si * 1.242, h - .123, sj * .468)
			var b := Vector3(si * 1.242, 0.0, sj * .468)
			if quebrada:
				b += Vector3(-.71 * si, 0.0, -.136)
			viga(a, b, .138, P, .142, .016)
			mat_id = MAT_OURO
			bola(a + Vector3(0.0, .052, sj * .198), Vector3.ONE * .025, OURO, 6)
			mat_id = MAT_MADEIRA
		if not quebrada:
			caixa(Vector3(si * 1.241, .214, 0.0), Vector3(.125, .122, 1.144), MEL, .014)
	# Morsa de ferreiro discreta na quina esquerda da bancada (detalhe artesanal de oficina).
	mat_id = MAT_FERRO
	caixa(Vector3(-1.46, h - .055, .28), Vector3(.075, .18, .22), ACO, .012)
	tubo(Vector3(-1.49, h - .09, .28), Vector3(-1.60, h - .09, .28), .024, FERRO, 10)
	tubo(Vector3(-1.58, h - .22, .28), Vector3(-1.58, h + .04, .28), .015, ACO, 8)
	bola(Vector3(-1.58, h + .045, .28), Vector3.ONE * .024, BRONZE, 6)
	bola(Vector3(-1.58, h - .225, .28), Vector3.ONE * .024, BRONZE, 6)
	mat_id = MAT_AUTO
	if quebrada:
		# Duas pernas/escoras partidas atrás da bancada com pontas estilhaçadas irregulares.
		var p_e0 := Vector3(-1.26, h - .02, -.633)
		var p_e1 := Vector3(-.92, 1.14, -.88)
		viga(p_e0, p_e1, .145, MEL, .118, .015)
		quebra_madeira(p_e1, (p_e1 - p_e0).normalized(), .145, .118, MEL, "d9a066", 6)
		var p_d0 := Vector3(1.239, h - .02, -.648)
		var p_d1 := Vector3(1.46, 1.12, -.88)
		viga(p_d0, p_d1, .150, P, .128, .015)
		quebra_madeira(p_d1, (p_d1 - p_d0).normalized(), .150, .128, P, "d9a066", 6)
		# Lascas de madeira caídas nas extremidades da bancada (bem longe do mapa central!).
		lasca_madeira(Vector3(-1.02, h + .002, -.38), .65, .18, .042, "d9a066")
		lasca_madeira(Vector3(-1.14, h + .002, -.28), 2.15, .13, .032, MEL)
		lasca_madeira(Vector3(1.06, h + .002, -.32), -1.1, .16, .038, "d9a066")
		lasca_madeira(Vector3(.92, h + .002, -.44), .35, .11, .028, CABO)
		# Lascas e estilhaços no piso perto dos pés partidos da bancada.
		lasca_madeira(Vector3(-.72, .003, .62), .45, .24, .052, "d9a066")
		lasca_madeira(Vector3(-.46, .003, .78), 1.85, .17, .038, MEL)
		lasca_madeira(Vector3(.68, .003, .66), -.82, .22, .048, "d9a066")
		lasca_madeira(Vector3(.94, .003, .74), 2.4, .15, .036, CABO)
		# Ferramentas sobre a bancada tombada (perto das bordas, bem visíveis em b-achado_menino.jpg!).
		tenaz(Vector3(.931, h + .032, .531), 2.95, true, .022)
		martelo(Vector3(-1.279, h + .064 * 1.12 * .883, -.121), .611, .883, true, 0)
	else:
		local(Vector3(-.699, h + .035, 0.0), Basis(X, -PI * .5))
		lamina(O, .095)
		volta()
		tenaz(Vector3(.596, h + .038, .252), -2.108, true, -.01)
		martelo(Vector3(.866, h + .071 * 1.12 * .943, .117), 2.31, .943, true, 1)
		for i in 6:
			tubo(Vector3(1.134, h, float(i) * .088 - .451), Vector3(1.134, h + .15, float(i) * .088 - .451), .036, FERRO, 10)
	# Moedas/arruelas ou rebites de bronze espalhados no canto direito da bancada.
	mat_id = MAT_OURO
	for i in 6:
		# As duas fileiras cabem na face plana da tábua de centro .336.
		var p_r := Vector3(.935 + .057 * i, h, .296 if i % 2 == 0 else .376)
		torno(p_r, [0.0, .044, .016, .044, .024, .036], BRONZE if i % 2 == 0 else OURO, 10)
	mat_id = MAT_AUTO
	volta()
	redondo = era_r
	torto = era_t

func prateleira(partida: bool) -> void:
	var era_r: bool = redondo
	redondo = true
	local(Vector3(2.201, 2.681, -3.339))
	for i in [-1, 1]:
		var si: float = float(i)
		# Cada metade gira no seu próprio suporte de ferro. A quebra fica fora do centro.
		local(X * 1.395 * si, Basis(Z, (.327 if i < 0 else .787) * si if partida else 0.0))
		local(X * si * (-.421 if partida and i > 0 else -.61))
		var comp_p: float = 1.22 if partida and i > 0 else 1.54
		mat_id = MAT_MADEIRA
		caixa(O, Vector3(comp_p, .096, .418), MEL if i < 0 else CABO, .015)
		if not partida:
			mat_id = MAT_BARRO
			for k in 3:
				vaso(Vector3(-.53 + float(k) * .478, .048, .021), .55, sorte([ANIL, ESC, CABO]))
		else:
			# Fratura irregular com múltiplos estilhaços assimétricos no miolo claro (contidos sem tocar nos martelos).
			var dir_q: Vector3 = -X * si
			var x_q: float = -si * comp_p * .49
			quebra_madeira(Vector3(x_q, 0.0, 0.0), dir_q, .084, .34, MEL, "e6a45e", 6)
		volta()
		volta()
		# Suporte de ferro forjado com mão-francesa curva, chapa de parede e rebites.
		mat_id = MAT_FERRO
		caixa(Vector3(si * 1.4, -.16, -.235), Vector3(.082, .38, .032), FERRO, .007)
		caixa(Vector3(si * 1.4, -.048, -.027), Vector3(.082, .062, .464), FERRO, .008)
		# Mão-francesa forjada em arco sob a prateleira.
		var pts_m:=[
			Vector3(si * 1.4, -.32, -.22),
			Vector3(si * 1.4, -.24, -.09),
			Vector3(si * 1.4, -.14, .05),
			Vector3(si * 1.4, -.05, .165),
		]
		for k in pts_m.size() - 1:
			tubo(pts_m[k], pts_m[k + 1], .024, FERRO, 8)
		mat_id = MAT_OURO
		bola(Vector3(si * 1.4, -.034, .205), Vector3.ONE * .034, BRONZE, 8)
		bola(Vector3(si * 1.4, -.28, -.215), Vector3.ONE * .018, BRONZE, 6)
		mat_id = MAT_AUTO
	volta()
	redondo = era_r

func aberto(p: Vector3) -> void:
	var era_r: bool = redondo
	redondo = true
	local(p)
	# Aduelas individuais curvadas com variação de cor e veio.
	mat_id = MAT_MADEIRA
	for i in 15:
		local(O, TAU * float(i) / 15.0)
		var a := Vector3(0.0, .55, .457)
		var c_ad: String = [P, MEL, CABO][i % 3]
		var dh_ad: float = .028 * sin(float(i) * 3.1)
		viga(Z * .403, a, .178, c_ad, .058, .011)
		viga(a, Vector3(0.0, 1.105 + dh_ad, .409), .178, variar(c_ad, .96), .056, .011)
		volta()
	# Aros de ferro martelado com rebites.
	mat_id = MAT_FERRO
	var hs_aro: Array[float] = [.102, .55, .994]
	for j in 3:
		var r_a: float = .492 if j == 1 else .454
		local(Y * hs_aro[j], Basis(X, PI * .5))
		argola(O, r_a, .036, FERRO, 20)
		volta()
		for k in 6:
			var ang_k: float = TAU * float(k) / 6.0 + float(j) * .4
			bola(Vector3(cos(ang_k) * (r_a + .03), hs_aro[j], sin(ang_k) * (r_a + .03)), Vector3.ONE * .015, COBRE, 5)
	# Enchimento de carvão facetado dentro do barril aberto (em vez de cilindro liso).
	mat_id = MAT_CARVAO
	mat_ao = .62
	tubo(Y * .12, Y * .76, .395, "231f2d", 16)
	mat_ao = 1.0
	for i in 22:
		var ang_c: float = float(i) * 2.399
		var rc: float = sqrt(float(i) / 22.0) * .33
		local(Vector3(cos(ang_c) * rc, .77 + .04 * sin(float(i) * 3.0), sin(ang_c) * rc), Basis(Y, ang_c))
		caixa(O, Vector3(rng.randf_range(.07, .12), rng.randf_range(.05, .085), rng.randf_range(.07, .11)), sorte(["231f2d", "342d3b", "281f26"]), .018)
		volta()
	# Tampa caída no chão ao lado, rachada em 2 tábuas com travessas e pregos.
	mat_id = MAT_MADEIRA
	local(Vector3(.543, .024, .366), Basis(Z, -.035))
	caixa(Vector3(-.095, .016, 0.0), Vector3(.175, .034, .66), CABO, .009)
	caixa(Vector3(.105, .018, .02), Vector3(.185, .034, .64), MEL, .009)
	for i in [-1, 1]:
		caixa(Vector3(0.0, .042, float(i) * .18), Vector3(.38, .026, .062), P, .007)
		mat_id = MAT_FERRO
		bola(Vector3(-.11, .057, float(i) * .18), Vector3.ONE * .013, FERRO, 5)
		bola(Vector3(.11, .057, float(i) * .18), Vector3.ONE * .013, FERRO, 5)
		mat_id = MAT_MADEIRA
	volta()
	volta()
	mat_id = MAT_AUTO
	redondo = era_r

func _pegada_rasa(p_local: Vector3, rx: float, rz: float, c_cor: Variant, ao_p: float) -> void:
	# Mancha plana e irregular de fuligem/poeira colada rente às lajes (sem parecer bolinha 3D!).
	var era_ao: float = mat_ao
	mat_ao = ao_p
	var pts := []
	var n_l := 10
	for i in n_l:
		var ang: float = TAU * float(i) / float(n_l)
		var ir: float = .86 + .22 * fposmod(sin(ang * 3.0 + p_local.x * 11.0 + p_local.z * 7.0) * 17.3, 1.0)
		pts.append(p_local + Vector3(cos(ang) * rx * ir, 0.0, sin(ang) * rz * ir))
	face(pts, c_cor, Y)
	mat_ao = era_ao

func desordem() -> void:
	# Ferramentas derrubadas no piso (com variação de tipo, abertura e escala).
	var m_poses: Array = [[.602, -1.49, 1.141, 0, .064], [3.103, -.918, -1.13, 1, .071], [-1.001, 1.699, .63, 2, .064]]
	for a in m_poses:
		martelo(Vector3(float(a[0]), float(a[4]) * 1.12 * .91, float(a[1])), float(a[2]), .91, true, int(a[3]))
	tenaz(Vector3(-.136, .030, .466), -.982, true, .028)
	tenaz(Vector3(2.462, .030, -1.664), -.687, true, -.014)
	# Pedaços irregulares e facetados de carvão derramados perto do barril (nunca bolinhas flutuantes!).
	var era_r: bool = redondo
	redondo = false
	mat_id = MAT_CARVAO
	for j in 28:
		var px: float = -2.368 + rng.randf_range(-.88, .66)
		var pz: float = 1.545 + rng.randf_range(-.26, .54)
		# Mantém distância segura da bússola em PEGADA = (-3.06, 0, 0.49).
		if Vector2(px + 3.06, pz - .49).length() < .52:
			continue
		var sx: float = rng.randf_range(.028, .068)
		var sy: float = rng.randf_range(.018, .042)
		var sz: float = rng.randf_range(.026, .062)
		mat_ao = rng.randf_range(.55, .92)
		local(Vector3(px, sy * .44, pz), Basis(Y, rng.randf_range(0.0, TAU)) * Basis(X, rng.randf_range(-.25, .25)))
		caixa(O, Vector3(sx, sy, sz), sorte(["1e1a21", "2b252d", "3a343d", "281f26"]), minf(sx, sy) * .28)
		volta()
	# Rastro de pegadas rasas de fuligem saindo do barril (o pó some aos poucos).
	for i in 11:
		var t: float = float(i) / 10.0
		var q := Vector3(-2.28 + 4.781 * t, .0035, 1.16 - 2.82 * t + sin(t * PI) * .466)
		local(q + Z * (.107 if i % 2 != 0 else -.107), -1.377 + .531 * t)
		var tom: Color = variar("2b232a", 1.0 + t * 1.45)
		var ao_pe: float = lerpf(.56, .92, t)
		# Sola da frente + calcanhar colados no piso + poeira esfarelada ao redor.
		_pegada_rasa(Vector3(0.0, 0.0, -.058), .068, .092, tom, ao_pe)
		_pegada_rasa(Vector3(0.0, 0.0, .068), .054, .052, tom, ao_pe * 1.05)
		for k in 6:
			var gx: float = .135 * sin(float(k) * 1.9 + float(i) * 2.3)
			var gz: float = .145 * cos(float(k) * 5.7 + float(i) * 1.1)
			var gr: float = rng.randf_range(.008, .018)
			_pegada_rasa(Vector3(gx, -.0005, gz), gr, gr * 1.15, tom, ao_pe * 1.1)
		volta()
	mat_ao = 1.0
	mat_id = MAT_AUTO
	redondo = era_r

func fagulha(s, p: Vector3) -> void:
	var luz := StandardMaterial3D.new()
	luz.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	luz.albedo_color = Color("fff1a7")
	luz.emission_enabled = true
	luz.emission = Color("ffb641")
	luz.emission_energy_multiplier = 2.19
	for a in [O, Vector3(.133, .112, .021), Vector3(-.127, .039, -.1)]:
		var r: float = .072 if a == O else .031
		tubo(a - Y * r, a, r * .054, OURO, 5, r * .31)
		tubo(a, a + Y * r, r * .31, OURO, 5, r * .03)
		tubo(a - X * r * .69, a, r * .027, OURO, 5, r * .205)
		tubo(a, a + X * r * .69, r * .205, OURO, 5, r * .027)
	var ponto := juntar(s.avesso, "Brilho", 0, false)
	ponto.material_override = luz
	ponto.position = p
	s.pistas.append(ponto)

func _volume(s:Node3D, forma:Shape3D, p:Vector3, angulo:float) -> void:
	var corpo := StaticBody3D.new()
	var limite := CollisionShape3D.new()
	limite.shape = forma
	corpo.add_child(limite)
	corpo.position = p
	corpo.rotation.y = angulo
	s.add_child(corpo)
