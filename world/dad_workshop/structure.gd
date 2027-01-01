extends "res://world/dad_workshop/matter.gd"
## Empena, travessas, piso de lajes irregulares, rodapé de pedra talhada e fornalha da oficina.
const PISO: Array[String] = ["bb8b66", "ae7651", "c59065", "c9946f", "b38364", "aa7357"]
const PEDRA_RODAPE: Array[String] = ["958176", "ad9281", "846f68", "72666b", "a8968a", "998376", "736571", "877879"]
const PEDRA_CHAMINE: Array[String] = ["c69271", "e6ac79", "b37d6e", "ad795b"]
const TIJOLO: Array[String] = ["692b20", "7a3428", "5c241b", "723024"]

func montar(s) -> void:
	var era_redondo: bool = redondo
	var era_torto: float = torto
	redondo = true
	torto = .14
	# Sub-base escura de argamassa que aparece nas juntas fundas entre as lajes.
	mat_id = MAT_PEDRA
	mat_ao = .54
	caixa(Vector3(0.0, -.106, 0.0), Vector3(9.6, .185, 7.64), "533c36")
	mat_ao = 1.0
	mat_id = MAT_AUTO
	s.bloco(-Y * .145, Vector3(9.72, .29, 7.64))
	# Piso de 14 fileiras de lajes irregulares chanfradas com juntas desencontradas.
	for j in 14:
		var x: float = -4.71
		var primeira := true
		while x < 4.7:
			var alvo_l: float = rng.randf_range(.52, .96)
			if primeira and j % 2 == 1:
				alvo_l = rng.randf_range(.28, .48)
			primeira = false
			var l: float = minf(alvo_l, 4.71 - x)
			if 4.71 - x - l < .28:
				l = 4.71 - x
			var p := Vector3(x + l * .5, -.044, -3.51 + .54 * float(j))
			var tom_s: String = sorte(PISO)
			var tom: Color = variar(tom_s, rng.randf_range(.93, 1.07))
			laje_piso(p, Vector3(l - .018, .088, .522), tom, .84)
			x += l
	# Paredes norte/sul e leste/oeste com rodapé de pedra talhada e enxaimel chanfrado.
	for lado in [-1, 1]:
		local(Vector3(0.0, 0.0, -3.735 * float(lado)), 0.0 if lado == 1 else PI)
		parede(9.51)
		volta()
		s.bloco(Vector3(0.0, 2.0, -3.77 * float(lado)), Vector3(9.72, 4.0, .42))
		s.bloco(Vector3(4.715 * float(lado), 2.0, 0.0), Vector3(.46, 4.0, 7.6))
		local(Vector3(-4.65 * float(lado), 0.0, 0.0), PI * .5 * float(lado))
		if lado == 1:
			# Abertura para o mar com travessa alta e venezianas recolhidas.
			mat_id = MAT_CAL
			caixa(Vector3(0.0, .462, 0.0), Vector3(7.46, .94, .18), CAL)
			caixa(Vector3(0.0, 2.978, 0.0), Vector3(7.46, .542, .18), CAL)
			caixa(Vector3(-2.659, 1.8, 0.0), Vector3(2.086, 1.9, .18), CAL)
			caixa(Vector3(2.093, 1.8, 0.0), Vector3(3.234, 1.9, .18), CAL)
			mat_id = MAT_AUTO
			rodape_pedras(Z * .095, 7.45, .641, 3)
			caixa(Y * .645 + Z * .185, Vector3(7.45, .062, .084), ESC, .012)
			janela_aberta()
		else:
			parede(7.45)
		mat_id = MAT_CAL
		dupla([Vector3(-3.76, 3.126, .04), Vector3(3.76, 3.126, .04), Vector3(0.0, 5.24, .04)], CAL)
		mat_id = MAT_AUTO
		volta()
		s.bloco(Vector3(0,.356,3.55*lado),Vector3(9.51,.712,.10))
		s.bloco(Vector3(4.465*lado,.356,0),Vector3(.10,.712,7.45))
	s.bloco(Vector3(-4.535,.976,.57),Vector3(.495,.13,2.48))
	for lado in [-1,1]:
		s.bloco(Vector3(-4.535,1.84,.57+1.30*lado),Vector3(.30,1.85,.645))
	s.bloco(Vector3(-4.33,1.28,1.336),Vector3(.36,.49,.39))
	s.bloco(Vector3(3.21,1.08,3.538),Vector3(1.74,2.16,.19))
	s.bloco(Vector3(2.81,.96,3.42),Vector3(.58,.23,.105))
	# Porta vista por dentro.
	local(Vector3(3.21, 0.0, 3.538), PI)
	batente(AZ)
	porta("a3402c")
	mat_id = MAT_FERRO
	for c_y in [.29, 1.87]:
		caixa(Vector3(0.0, c_y, .064), Vector3(1.405, .101, .032), FERRO, .01)
		for i in 6:
			bola(Vector3((float(i) - 2.5) * .22, c_y, .084), Vector3.ONE * .018, OURO, 5)
	caixa(Vector3(.515, .907, .116), Vector3(.499, .083, .061), FERRO, .012)
	mat_id = MAT_AUTO
	volta()
	teto()
	s.juntar(juntar(s, "CalMadeiraETelha"))
	# Reutiliza só o fogo, fagulhas e luz da rua; a fornalha e chaminé são construídas aqui
	# com pedra talhada irregular, tijolos refratários e coifa orgânica na mesma malha.
	var rua := preload("res://world/village/forge.gd").new()
	rua.local(O)
	rua.fornalha(s, true)
	s.fogo = s.find_child("Chamas", true, false).get_parent()
	s.brasa = s.find_children("*", "OmniLight3D", false, false)[0]
	rua.volta()
	torto = .04
	fornalha_interior()
	s.juntar(juntar(s, "Fornalha"))
	s.bloco(Vector3(-2.835, 1.46, -2.678), Vector3(2.65, 2.92, 1.96))
	redondo = era_redondo
	torto = era_torto
	preload("res://party/pieces.gd").exterior(preload("res://party/carpentry.gd").new(), s)
	s.get_node("Ancoradouro").position.z += 5.0
	var veleiro: Node3D = s.get_node_or_null("Barco_avo")
	if veleiro:
		veleiro.position.z = 2.86

func rodape_pedras(p: Vector3, l: float, h: float, linhas := 3) -> void:
	# Argamassa escura recuada por trás das juntas.
	mat_id = MAT_PEDRA
	mat_ao = .58
	caixa(p + Y * h * .5, Vector3(l, h, .125), "6f6266")
	mat_ao = 1.0
	var dh: float = h / float(linhas)
	for j in linhas:
		var x: float = -l * .5
		var primeira := true
		while x < l * .5 - .01:
			var alvo_t: float = rng.randf_range(.30, .64)
			if primeira and j % 2 == 1:
				alvo_t = rng.randf_range(.18, .32)
			primeira = false
			var t: float = minf(l * .5 - x, alvo_t)
			if l * .5 - x - t < .20:
				t = l * .5 - x
			var prof: float = rng.randf_range(.136, .162)
			var dy: float = rng.randf_range(-.005, .005)
			var tom_s: String = sorte(PEDRA_RODAPE)
			var tom: Color = variar(tom_s, rng.randf_range(.90, 1.09))
			var ao_p: float = .88 if j == 0 else 1.0
			pedra_bloco(p + Vector3(x + t * .5, dh * (float(j) + .5) + dy, .016), Vector3(t - .022, dh - .018, prof), tom, .018, ao_p)
			x += t
	mat_id = MAT_AUTO

func parede(l: float) -> void:
	mat_id = MAT_CAL
	caixa(Y * 1.643, Vector3(l, 3.3, .179), CAL)
	mat_id = MAT_AUTO
	rodape_pedras(Z * .098, l, .668, 3)
	# Friso de madeira gasta sobre o rodapé de pedra com cravos de ferro.
	mat_id = MAT_MADEIRA
	caixa(Y * .676 + Z * .188, Vector3(l, .072, .094), ESC, .014)
	# Pilares assentados sobre o friso do rodapé (sem cruzar as pedras!) com soco chanfrado e cravos.
	for x_f in [-.475, 0.0, .475]:
		var px: float = l * float(x_f)
		caixa(Vector3(px, 2.05, .095), Vector3(.198, 2.76, .212), P, .024)
		caixa(Vector3(px, .74, .118), Vector3(.232, .125, .215), ESC, .016)
		mat_id = MAT_FERRO
		bola(Vector3(px, 2.98, .212), Vector3(.02, .02, .014), FERRO, 5)
		mat_id = MAT_MADEIRA
	caixa(Vector3(0.0, 3.02, .095), Vector3(l, .192, .246), P, .024)
	mat_id = MAT_AUTO

func fornalha_interior() -> void:
	local(Vector3(-2.82, 0.0, -2.71))
	# --- 1. Base de alvenaria em pedras irregulares + mesa/laje de coroamento ---
	mat_id = MAT_PEDRA
	mat_ao = .55
	caixa(Y * .315, Vector3(2.44, .63, 1.72), "6f6266")
	mat_ao = 1.0
	# Pedras na face frontal (+Z) em 3 fiadas.
	var dh_b: float = .62 / 3.0
	for j in 3:
		var x: float = -1.26
		var prim := true
		while x < 1.25:
			var alvo: float = rng.randf_range(.36, .62)
			if prim and j % 2 == 1:
				alvo = rng.randf_range(.24, .36)
			prim = false
			var w: float = minf(alvo, 1.26 - x)
			if 1.26 - x - w < .22:
				w = 1.26 - x
			var tom: Color = variar(sorte(PEDRA_RODAPE), rng.randf_range(.90, 1.08))
			pedra_bloco(Vector3(x + w * .5, dh_b * (float(j) + .5), .87 + rng.randf_range(-.01, .018)), Vector3(w - .022, dh_b - .018, .21), tom, .022, .88 if j == 0 else 1.0)
			x += w
	# Pedras na face lateral direita (+X, muito visível em a-destruida.jpg!).
	for j in 3:
		var z: float = -.88
		var prim := true
		while z < .86:
			var alvo: float = rng.randf_range(.34, .58)
			if prim and j % 2 == 0:
				alvo = rng.randf_range(.22, .34)
			prim = false
			var d: float = minf(alvo, .88 - z)
			if .88 - z - d < .20:
				d = .88 - z
			var tom: Color = variar(sorte(PEDRA_RODAPE), rng.randf_range(.90, 1.08))
			pedra_bloco(Vector3(1.22 + rng.randf_range(-.01, .016), dh_b * (float(j) + .5), z + d * .5), Vector3(.20, dh_b - .018, d - .022), tom, .022, .88 if j == 0 else 1.0)
			z += d
	# Laje de coroamento da mesa da fornalha (em 3 grandes lajes talhadas).
	for i in 3:
		var lx: float = -0.84 + float(i) * .84
		pedra_bloco(Vector3(lx, .66, .04), Vector3(.82, .11, 1.94), variar(sorte(PEDRA_RODAPE), .96), .020, .92)
	# --- 2. Ombreiras laterais em cantaria irregular com fuligem no lado interno ---
	for lado in [-1, 1]:
		for i in 6:
			var w_o: float = rng.randf_range(.34, .40)
			var d_o: float = rng.randf_range(1.28, 1.42)
			var tom: Color = variar(sorte(PEDRA_RODAPE), rng.randf_range(.90, 1.08))
			var ao_o: float = .92 if i >= 4 else 1.0
			pedra_bloco(Vector3(float(lado) * 1.055, .795 + float(i) * .198, .02), Vector3(w_o, .184, d_o), tom, .022, ao_o)
		# Cachorro / mísula de madeira chanfrada sustentando a coifa.
		mat_id = MAT_MADEIRA
		caixa(Vector3(.975 * float(lado), 1.925, .12), Vector3(.54, .165, 1.48), P, .028)
		mat_id = MAT_FERRO
		bola(Vector3(.975 * float(lado), 1.925, .87), Vector3.ONE * .024, FERRO, 5)
	# Verga frontal grossa de madeira escura acima da boca do fogo com braçadeiras de ferro.
	mat_id = MAT_MADEIRA
	mat_ao = .86
	caixa(Vector3(0.0, 1.925, .76), Vector3(2.44, .175, .24), ESC, .026)
	mat_ao = 1.0
	mat_id = MAT_FERRO
	for s in [-1, 1]:
		caixa(Vector3(float(s) * .96, 1.925, .775), Vector3(.085, .195, .265), FERRO, .01)
		bola(Vector3(float(s) * .96, 1.955, .91), Vector3.ONE * .018, OURO, 5)
		bola(Vector3(float(s) * .96, 1.895, .91), Vector3.ONE * .018, OURO, 5)
	# --- 3. Parede de fundo da boca em tijolos refratários gastos e enegrecidos ---
	mat_id = MAT_BARRO
	mat_ao = .45
	caixa(Vector3(0.0, 1.32, -.61), Vector3(1.88, 1.24, .12), "421d1a")
	for i in 6:
		for j in 5:
			var x_t: float = -.76 + float(j) * .38 + float(i % 2) * .10
			var y_t: float = .78 + float(i) * .208
			var dist_centro: float = Vector2(x_t * .9, (y_t - 1.25) * 1.1).length()
			mat_ao = clampf(.42 + dist_centro * .48, .42, .95)
			caixa(Vector3(x_t, y_t, -.48 + rng.randf_range(-.01, .014)), Vector3(.355, .192, .22), sorte(TIJOLO), .018)
	mat_ao = 1.0
	# --- 4. Leito de cinzas e carvão facetado no braseiro (visível quando o fogo apaga) ---
	mat_id = MAT_CARVAO
	# Monte irregular de cinza acinzentada.
	for i in 7:
		var ang: float = float(i) * .9
		var r_c: float = .25 + float(i % 3) * .22
		var p_c := Vector3(cos(ang) * r_c * 1.4, .705, .08 + sin(ang) * r_c * .65)
		mat_ao = .72 if i % 2 == 0 else .92
		bola(p_c, Vector3(.42, .058, .32), "4a464e", 7)
	# Pedaços irregulares de carvão/escória espalhados sobre as cinzas.
	for i in 48:
		var px: float = rng.randf_range(-.88, .88)
		var pz: float = rng.randf_range(-.34, .60)
		var sx: float = rng.randf_range(.075, .145)
		var sy: float = rng.randf_range(.048, .095)
		var sz: float = rng.randf_range(.07, .13)
		mat_ao = rng.randf_range(.58, .96)
		local(Vector3(px, .725 + sy * .22, pz), Basis(Y, rng.randf_range(0.0, TAU)) * Basis(X, rng.randf_range(-.35, .35)))
		caixa(O, Vector3(sx, sy, sz), sorte(["261b21", "3a2328", "5e261c", "301d24"]), .024)
		volta()
	mat_ao = 1.0
	# --- 5. Coifa em reboco orgânico + moldura azul sem sobreposição ---
	var t_forn: float = torto
	torto = 0.0
	mat_id = MAT_CAL
	caixa(Y * 2.055, Vector3(2.40, .145, 1.52), CAL2, .018)
	mat_id = MAT_MADEIRA
	caixa(Y * 2.205, Vector3(2.64, .122, 1.72), ANIL, .018)
	torto = t_forn
	mat_id = MAT_CAL
	# Coifa suave com 3 níveis chanfrados (começando no topo da cinta azul).
	var a0 := anel(1.20, .77, 2.265, .11)
	var a1 := anel(.88, .63, 2.86, .09)
	var a2 := anel(.56, .49, 3.45, .07)
	faixa(a0, a1, "e4b587")
	faixa(a1, a2, "e4b587")
	# --- 6. Duto superior da chaminé em pedras irregulares ---
	var h_ch: float = 1.98
	var y_ch: float = 3.44
	var ri: float = .584
	var rf: float = .481
	mat_id = MAT_PEDRA
	mat_ao = .62
	faixa(anel(ri - .05, ri - .05, y_ch, .06), anel(rf - .05, rf - .05, y_ch + h_ch, .05), PEDRA_CHAMINE[0])
	mat_ao = 1.0
	for j in 7:
		var r0: float = lerpf(ri, rf, (float(j) + .5) / 7.0)
		var yc: float = y_ch + h_ch * (float(j) + .5) / 7.0
		var bh: float = h_ch / 7.0
		for f_id in 4:
			local(O, float(f_id) * PI * .5)
			var n_p := 3
			var x_p: float = -r0
			for k in n_p:
				var w_p: float = (r0 * 2.0) / float(n_p)
				var off_k: float = (.07 if j % 2 == 0 else -.07) * w_p
				var cx: float = clampf(x_p + w_p * .5 + off_k, -r0 + .12, r0 - .12)
				pedra_bloco(Vector3(cx, yc, r0 - .02), Vector3(w_p - .02, bh - .016, .13), sorte(PEDRA_CHAMINE), .028, 1.0)
				x_p += w_p
			volta()
	mat_id = MAT_AUTO
	volta()

func janela_aberta() -> void:
	local(Vector3(-.57, 0.0, .115))
	mat_id = MAT_MADEIRA
	for i in [-1, 1]:
		caixa(Vector3(float(i) * 1.042, 1.836, 0.0), Vector3(.128, 1.851, .264), AZ, .022)
		for j in 5:
			caixa(Vector3(float(i) * (1.15 + .087 * float(j)), 1.81, .046), Vector3(.086, 1.586, .105), variar(AZ, .8 + .11 * float(j)), .012)
		for y_v in [1.16, 2.44]:
			caixa(Vector3(1.336 * float(i), y_v, .113), Vector3(.465, .091, .065), ANIL, .012)
	caixa(Y * 2.7, Vector3(2.47, .157, .307), ANIL, .016)
	caixa(Y * .976, Vector3(2.48, .13, .495), MEL, .026)
	caixa(Y * 1.84, Vector3(.073, 1.76, .12), P, .011)
	caixa(Y * 2.27, Vector3(2.02, .064, .108), P, .011)
	mat_id = MAT_BARRO
	vaso(Vector3(-.766, 1.042, .16), .58)
	mat_id = MAT_AUTO
	for i in 5:
		flor(Vector3(-.746 + sin(float(i)) * .089, 1.428 + .089 * cos(float(i) * 2.0), .192), .119)
	volta()

func teto() -> void:
	var era_r: bool = redondo
	for lado in [-1, 1]:
		for i in 12:
			var z1: float = float(i) * .317 * float(lado)
			var z2: float = float(i + 1) * .317 * float(lado)
			var a := Vector3(0.0, 5.202 - absf(z1) * .52, z1)
			var b := Vector3(0.0, 5.202 - absf(z2) * .52, z2)
			mat_id = MAT_BARRO
			redondo = false
			viga(a, b, 9.6, "a85231", .12)
			for k in 30:
				var x_t := X * (-4.72 + .319 * float(k))
				tubo(a + x_t, b + x_t, .084, sorte(["93472e", "aa5533", "b55c37"]), 5)
			redondo = era_r
			mat_id = MAT_MADEIRA
			if i % 2 == 1:
				caixa(b - .093 * Y, Vector3(9.5, .137, .145), ESC, .018)
		mat_id = MAT_MADEIRA
		for x_v in [-4.453, -1.27, 1.225, 4.432]:
			viga(Vector3(x_v, 4.96, 0.0), Vector3(x_v, 3.043, 3.68 * float(lado)), .232, P, .19, .018)
			viga(Vector3(x_v, 3.042, 2.41 * float(lado)), Vector3(x_v, 2.432, 3.594 * float(lado)), .151, MEL, .154, .018)
		for x_p in [-1.27, 1.225]:
			caixa(Vector3(x_p, 1.552, 3.553 * float(lado)), Vector3(.204, 3.103, .174), P, .018)
	mat_id = MAT_MADEIRA
	for x_t in [-4.453, -1.27, 1.225, 4.432]:
		caixa(Vector3(x_t, 3.151, 0.0), Vector3(.229, .239, 7.453), ESC, .018)
		caixa(Vector3(x_t, 4.03, 0.0), Vector3(.189, 1.897, .189), MEL, .015)
	caixa(Vector3(0.0, 4.901, 0.0), Vector3(9.56, .225, .245), ESC, .025)
	mat_id = MAT_AUTO
