extends "res://world/village/painter.gd"
## Oito bancas do mercado (peixe, fruta, legumes, pao, panos, loica, cordas, especiarias)
## com toldos as riscas, balcoes trabalhados com tabuas, travessas e pano pendurado,
## sacos de pano com boca atada e grao a vista, e apoios solidos das 3 rotas de trepar.

const ObraScript = preload("build_city.gd")
const Kit := preload("res://world/kit/kit.gd")

const Objetos := preload("res://world/kit/props.gd")
const ESCALA := .887
const TAMPO := .7975 * ESCALA
const Sistema := preload("res://world/loose_items/loose_items.gd")
const Fichas := preload("res://world/loose_items/cards.gd")
var soltos := Sistema.new()
var banca := -1
var suporte := -1
var balcoes := {}

const VERMELHO := "cf3e2c"
const AZUL_TOLDO := "2a5d96"
const SACO_COR := "c49f6c"
const SACO_ESC := "9d7b4f"

func construir(pai: Node3D, rotas: Array) -> Dictionary:
	rng.seed = 4813
	torto = 0.0
	var colisoes: Array = []
	soltos.name = "Soltos"
	soltos.piso = ObraScript.altura_calcada
	pai.add_child(soltos)

	var bancas: Array = [
		{"u": 0.232, "lado": -1.0, "cor": AZUL_TOLDO, "tipo": "peixe"},
		{"u": 0.22, "lado": 1.0, "cor": VERMELHO, "tipo": "fruta"},
		{"u": 0.34, "lado": -1.0, "cor": AZUL_TOLDO, "tipo": "legumes"},
		{"u": 0.592, "lado": 1.0, "cor": VERMELHO, "tipo": "pao"},
		{"u": 0.58, "lado": -1.0, "cor": VERMELHO, "tipo": "panos"},
		{"u": 0.68, "lado": 1.0, "cor": AZUL_TOLDO, "tipo": "loica"},
		{"u": 0.765, "lado": -1.0, "cor": AZUL_TOLDO, "tipo": "cordas"},
		{"u": 0.90, "lado": 1.0, "cor": VERMELHO, "tipo": "especiarias"},
	]

	for b in bancas:
		var spec: Dictionary = b as Dictionary
		_posicionar_banca(pai, spec, false)
	colisoes.append(juntar(pai, "BancasEstrutura"))

	for b in bancas:
		var spec: Dictionary = b as Dictionary
		_posicionar_banca(pai, spec, true)
	soltos.finalizar_cidade.call_deferred(ObraScript.FERRARIA_POS)
	torto = 1.0
	_construir_apoios_trepar(pai, rotas)
	colisoes.append(juntar(pai, "TreparApoios"))
	_caixas_trepar(rotas)
	var cx := juntar(pai, "TreparCaixas"); cx.visible = false; colisoes.append(cx)  # so fisica: o que se ve sao os caixotes do kit

	return {"colisoes": colisoes}

func _basis_frente(frente: Vector3) -> Basis:
	var fz := Vector3(frente.x, 0.0, frente.z).normalized()
	var fx := Vector3.UP.cross(fz).normalized()
	return Basis(fx, Vector3.UP, fz)

## A inclinação segue a calçada. Os pés, o tampo e a mercadoria usam o mesmo plano.
func _inclinacao(z: float) -> Basis:
	var queda := ObraScript.altura_calcada(0, z - .5) - ObraScript.altura_calcada(0, z + .5)
	return Basis(X, atan(queda))


func _posicionar_banca(pai: Node3D, spec: Dictionary, so_mercadoria: bool) -> void:
	var u: float = spec["u"]
	var lado: float = spec["lado"]
	var p := ObraScript.rua_ponto(u, lado * (ObraScript.rua_meia_largura(u) - .88))
	var bas := _basis_frente(-ObraScript.rua_direita(u) * lado)
	if not so_mercadoria:
		local(p, bas)
		_toldo(spec["cor"])
		if spec["tipo"] == "cordas":
			rede(Vector3(-1.12, 2.20, .54), Vector3(1.12, 2.20, .54), .46, true)
		volta()
		return
	var apoio := _inclinacao(p.z) * bas
	var corpo := StaticBody3D.new()
	corpo.name = "Balcao_" + str(spec["tipo"])
	corpo.collision_mask = 0
	corpo.transform = Transform3D(apoio, p)
	pai.add_child(corpo)
	# O tampo avança além das laterais. O corpo termina no plano das ripas.
	Objetos.caixa(corpo, Vector3(0, .35 * ESCALA, .04 * ESCALA), Vector3(2.16, .7, .93) * ESCALA)
	Objetos.caixa(corpo, Vector3(0, .74875 * ESCALA, .04 * ESCALA), Vector3(2.34, .0975, .99) * ESCALA)
	# O toldo e os apoios de escalada são fixos. Só o balcão perde a colisão.
	var acabamento: String = "panos" if spec.tipo == "panos" else spec.cor
	if not balcoes.has(acabamento):
		_balcao(spec.cor)
		if spec.tipo == "panos": _amostra()
		balcoes[acabamento] = malha()
	banca = soltos.balcao(corpo, balcoes[acabamento], ESCALA, spec.tipo)
	local(p, apoio)
	suporte = -1
	_mercadoria(spec.tipo)
	suporte = -1
	banca = -1
	_chao(spec.tipo)
	volta()


func _toldo(cor_risca: String) -> void:
	# 4 postes de madeira (estendem -0,35 m para baixo acompanhando a ladeira da rua).
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var hp := 2.62 if sz < 0.0 else 2.28
			tubo(Vector3(sx * 1.18, -0.35, sz * 0.56), Vector3(sx * 1.18, hp, sz * 0.56), 0.056, P, 6)
		tubo(Vector3(sx * 1.18, 2.58, -0.56), Vector3(sx * 1.18, 2.24, 0.62), 0.048, MEL, 6)
		# Maos francesas nos postes superiores.
		viga(Vector3(sx * 1.18, 1.92, -0.56), Vector3(sx * 0.84, 2.54, -0.56), 0.06, ESC)
	tubo(Vector3(-1.32, 2.56, -0.56), Vector3(1.32, 2.56, -0.56), 0.046, P, 6)
	tubo(Vector3(-1.32, 2.24, 0.60), Vector3(1.32, 2.24, 0.60), 0.046, P, 6)

	# Toldo as riscas (camada = 6, pano pintado) inclinado para a rua com babado recortado.
	camada = 6
	var n_faixas := 10
	var larg_t := 2.64
	var w_f := larg_t / float(n_faixas)
	for i: int in n_faixas:
		var x0 := -larg_t * 0.5 + i * w_f
		var cor_f: String = PANO if i % 2 == 0 else cor_risca
		var a := Vector3(x0, 2.60, -0.64)
		var b := Vector3(x0, 2.25, 0.72)
		var m := (a + b) * 0.5 - Y * 0.06
		var w := X * w_f
		dupla([a, m, m + w, a + w], cor_f)
		dupla([m, b, b + w, m + w], cor_f)
		dupla([b, b + w, b + w - Y * 0.16, b - Y * 0.16], cor_f)
	camada = -1


func _balcao(cor_risca: String) -> void:
	# === BALCAO TRABALHADO (frente, lados e costas): tabuas, travessas, prateleira e pano pendurado ===
	# Tampo superior de tabuas largas.
	for j: int in 5:
		caixa(Vector3(0.0, 0.76, -0.36 + j * 0.20), Vector3(2.34, 0.075, 0.19), variar(MEL, 0.88 + 0.14 * float(j % 2)), 0.01)
	# 4 pes de canto robustos + travessas horizontais inferiores e superiores.
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			caixa(Vector3(sx * 1.04, 0.37, 0.04 + sz * 0.44), Vector3(0.11, 0.74, 0.11), ESC, 0.012)
		# Travessas laterais (topo, meio, base) e diagonal X visivel dos lados.
		caixa(Vector3(sx * 1.04, 0.67, 0.04), Vector3(0.08, 0.09, 0.92), P, 0.008)
		caixa(Vector3(sx * 1.04, 0.18, 0.04), Vector3(0.08, 0.09, 0.92), P, 0.008)
		viga(Vector3(sx * 1.04, 0.18, -0.38), Vector3(sx * 1.04, 0.67, 0.46), 0.065, MEL, 0.06)
		viga(Vector3(sx * 1.04, 0.67, -0.38), Vector3(sx * 1.04, 0.18, 0.46), 0.065, MEL, 0.06)
		# Ripas verticais laterais (tabuas individuais).
		for k: int in 4:
			caixa(Vector3(sx * 1.00, 0.42, -0.26 + k * 0.20), Vector3(0.04, 0.50, 0.175), variar(P, 0.86 + 0.22 * float(k % 2)), 0.008)

	# Frente do balcao: tabuas verticais + travessas horizontais + travessa central.
	for i: int in 10:
		var tx := -0.945 + i * 0.21
		caixa(Vector3(tx, 0.42, 0.46), Vector3(0.195, 0.56, 0.055), variar(P, 0.84 + 0.24 * float(i % 2)), 0.008)
	for hy: float in [0.16, 0.66]:
		caixa(Vector3(0.0, hy, 0.48), Vector3(2.14, 0.08, 0.07), ESC, 0.008)

	# Costas do balcao (vistas ao descer/subir a rua): tabuas, travessas em X e prateleira aberta.
	for i: int in 8:
		var bx := -0.875 + i * 0.25
		caixa(Vector3(bx, 0.44, -0.38), Vector3(0.22, 0.54, 0.045), variar(MEL, 0.80 + 0.18 * float(i % 2)), 0.008)
	for hy: float in [0.18, 0.66]:
		caixa(Vector3(0.0, hy, -0.41), Vector3(2.14, 0.085, 0.075), ESC, 0.008)
	viga(Vector3(-1.02, 0.18, -0.42), Vector3(0.0, 0.66, -0.42), 0.065, P, 0.06)
	viga(Vector3(1.02, 0.18, -0.42), Vector3(0.0, 0.66, -0.42), 0.065, P, 0.06)
	# Prateleira inferior de ripas entre os pes.
	for j: int in 3:
		caixa(Vector3(0.0, 0.20, -0.20 + j * 0.24), Vector3(2.04, 0.055, 0.21), MEL, 0.008)

	# Pano pendurado na frente e caindo sobre as laterais do balcao (camada = 6).
	camada = 6
	for k: int in 6:
		var x0 := -0.84 + k * 0.28
		var x1 := x0 + 0.28
		var cf: String = PANO if k % 2 == 0 else cor_risca
		var top_a := Vector3(x0, 0.74, 0.54)
		var top_b := Vector3(x1, 0.74, 0.54)
		var mid_a := Vector3(x0, 0.50, 0.57 + 0.015 * sin(float(k) * 1.9))
		var mid_b := Vector3(x1, 0.50, 0.57 + 0.015 * sin(float(k + 1) * 1.9))
		var bot_a := Vector3(x0, 0.36, 0.55)
		var bot_b := Vector3(x1, 0.36, 0.55)
		dupla([top_a, top_b, mid_b, mid_a], cf)
		dupla([mid_a, mid_b, bot_b, bot_a], cf)
	# Aba de pano pendurada tambem na lateral direita e traseira parcial para leitura de tras.
	for sx: float in [-1.0, 1.0]:
		var px := sx * 1.16
		dupla([
			Vector3(px, 0.75, -0.26),
			Vector3(px, 0.75, 0.42),
			Vector3(px + sx * 0.03, 0.44, 0.40),
			Vector3(px + sx * 0.02, 0.48, -0.22),
		], cor_risca)
	# Pano as riscas pendurado nas costas do balcao com dobras suaves para leitura de tras.
	for bk: int in 4:
		var bx0 := -0.82 + float(bk) * 0.22
		var bx1 := bx0 + 0.22
		var bcf: String = PANO if bk % 2 == 0 else cor_risca
		var b_top0 := Vector3(bx0, 0.75, -0.46)
		var b_top1 := Vector3(bx1, 0.75, -0.46)
		var b_mid0 := Vector3(bx0, 0.52, -0.49 - 0.014 * sin(float(bk) * 2.1))
		var b_mid1 := Vector3(bx1, 0.52, -0.49 - 0.014 * sin(float(bk + 1) * 2.1))
		var b_bot0 := Vector3(bx0, 0.36, -0.48)
		var b_bot1 := Vector3(bx1, 0.36, -0.48)
		dupla([b_top0, b_top1, b_mid1, b_mid0], bcf)
		dupla([b_mid0, b_mid1, b_bot1, b_bot0], bcf)
	camada = -1

## Saco de pano de juta com boca atada ou borda dobrada e grao/especiaria a vista.
func _saco_pano(pos: Vector3, esc: float, aberto: bool, cor_grao: String, cor_tecido: String = SACO_COR) -> void:
	var antes := origem
	origem = Transform3D.IDENTITY
	camada = 6
	if aberto:
		# Saco cheio com a boca dobrada para fora e grao a vista no topo.
		torno(O, [
			0.0, 0.25,
			0.12, 0.31,
			0.30, 0.30,
			0.44, 0.25,
			0.50, 0.28,
			0.44, 0.30,
		], cor_tecido, 10)
		# Pregas verticais no tecido do saco.
		for k: int in 5:
			var ak := k * TAU / 5.0 + 0.3
			var d := Vector3(cos(ak), 0.0, sin(ak))
			tubo(d * 0.27 + Y * 0.08, d * 0.26 + Y * 0.44, 0.022, SACO_ESC, 5)
		camada = -1
		# Corda frouxa em torno da gola dobrada.
		corda(Y * 0.41, 0.27, 2)
		# Monte de grao / especiaria bem visivel com textura limpa (camada = 6) por cima.
		camada = 6
		bola(Y * 0.47, Vector3(0.24, 0.13, 0.24), cor_grao, 7)
		for g: int in 7:
			var ag := g * 2.399
			var rg := 0.05 + 0.12 * (float(g) / 6.0)
			bola(Vector3(cos(ag) * rg, 0.54 - rg * 0.18, sin(ag) * rg), Vector3(0.055, 0.038, 0.055), variar(cor_grao, 0.88 + 0.22 * float(g % 2)), 5)
		camada = -1
	else:
		# Saco de pano cheio, bojo pesado embaixo, cintura apertada por corda e boca atada em leque.
		torno(O, [
			0.0, 0.26,
			0.14, 0.32,
			0.32, 0.30,
			0.46, 0.22,
			0.54, 0.11,
			0.62, 0.18,
			0.70, 0.22,
			0.73, 0.16,
		], cor_tecido, 10)
		for k: int in 6:
			var ak := k * TAU / 6.0
			var d := Vector3(cos(ak), 0.0, sin(ak))
			tubo(d * 0.28 + Y * 0.10, d * 0.12 + Y * 0.54, 0.020, SACO_ESC, 5)
		camada = -1
		# Corda atando a boca do saco + duas pontas pendentes.
		corda(Y * 0.53, 0.125, 3)
		fio([Vector3(0.12, 0.54, 0.04), Vector3(0.18, 0.45, 0.09), Vector3(0.21, 0.34, 0.11)], 0.014, "784d27", 4)
		fio([Vector3(0.11, 0.54, -0.04), Vector3(0.16, 0.44, -0.10)], 0.014, "784d27", 4)
		# Miolo de grao espreitando na boca atada.
		camada = 6
		bola(Y * 0.67, Vector3(0.11, 0.06, 0.11), cor_grao, 6)
		camada = -1
	_item("saco", "saco_" + (cor_grao if aberto else "fechado") + cor_tecido, antes * Transform3D(Basis.from_scale(Vector3.ONE * esc), pos))
	origem = antes


func _barro(pos: Vector3, t: float, cor_vaso: String) -> void:
	var antes := origem
	origem = Transform3D.IDENTITY
	vaso(O, 1., "ffffff")
	_item("vaso", "vaso", antes * Transform3D(Basis.from_scale(Vector3.ONE * t), pos), Color(cor_vaso), cor_vaso)
	origem = antes


func _cesto(pos: Vector3, raio: float, altura: float) -> int:
	var antes := origem
	origem = Transform3D.IDENTITY
	cesto(O, .23, .36)
	var id := _item("cesto", "cesto", antes * Transform3D(Basis.from_scale(Vector3(raio / .23, altura / .36, raio / .23)), pos))
	origem = antes
	return id


# Cada chamada grava um modelo em coordenadas locais e uma instância com pivô próprio.
func _item(tipo_item: String, modelo: String, pose: Transform3D, tom := Color.WHITE, cor_base := "") -> int:
	var desenho := malha()
	if tipo_item == "peixe":
		var pele := ShaderMaterial.new()
		pele.shader = preload("res://fishing/scales.gdshader")
		pele.set_shader_parameter("nadar", 0.0)
		desenho.surface_set_material(0, pele)
	return soltos.incluir(tipo_item, modelo, desenho, pose, tom, banca, suporte, cor_base)


func _por(nome: String, p: Vector3, tamanho: float, giro := 0.0, tom := Color.WHITE) -> void:
	var b := Basis(Y, giro).scaled(Vector3.ONE * tamanho)
	var tipo_item: String = {"engradado":"caixote", "bilha":"pote", "cabo":"corda", "amarra":"corda"}.get(nome, nome)
	var id := soltos.incluir(tipo_item, nome, Objetos.malha(nome), origem * Transform3D(b, p), tom, banca)
	if nome in ["prato", "engradado"]: suporte = id


func _peixeira() -> void:
	for j in 3:
		var meio := Vector3((j - 1) * .66, TAMPO, .07)
		var inicio := soltos.itens.size() + 1
		if j == 1:
			_por("engradado", meio, .87)
			for k in 4:
				var cx_x := .014 if k % 2 == 0 else -.014
				var cx_y := .074 if k < 2 else .156
				var cx_z := .055 if k % 2 == 0 else -.055
				var cx_roll := (.28 if k % 2 == 0 else -.28) * (1.0 if k < 2 else -0.85)
				_peixe_banca(meio + Vector3(cx_x, cx_y, cx_z), 0.0 if k % 2 == 0 else PI, 0.0, .375, k, cx_roll)
			for k in 4:
				_peixe_banca(meio + Vector3((k - 1.5) * .132, .250, .006), -PI * .5 + .42 + .07 * (k % 3 - 1), .26, .40 if k % 2 == 0 else .37, k + 1, .13)
			for k in range(2, 4):
				soltos.itens[inicio + k].bases = PackedInt32Array([inicio + k - 2])
			for k in range(4, 8):
				soltos.itens[inicio + k].bases = PackedInt32Array([inicio, inicio + 1, inicio + 2, inicio + 3])
		else:  # quatro em baixo e três por cima, de cabeça para o freguês
			_por("prato", meio, 1.74)
			for k in 4:
				_peixe_banca(meio + Vector3((k - 1.5) * .131, .052, .012), -PI * .5 + .42 * (1 - j) + .06 * (k % 3 - 1), .075, .39 if k % 2 == 0 else .36, k + j, .12)
			for k in 3:
				_peixe_banca(meio + Vector3((k - 1) * .133, .116, -.028), -PI * .5 + .42 * (1 - j) - .07 * (k - 1), .115, .37 if k == 1 else .34, k + j + 2, .12)
			for k in 3:
				soltos.itens[inicio + 4 + k].bases = PackedInt32Array([inicio + k, inicio + k + 1])


## Um peixe deitado de lado. `giro` aponta a cabeça; `sobe` levanta a cauda, virando-o para a rua.
func _peixe_banca(pos: Vector3, giro: float, sobe: float, tam: float, tom: int, roll := 0.0) -> void:
	var pose := origem * Transform3D(Basis(X, sobe) * Basis(Y, giro) * Basis(X, -PI * .5 + roll).scaled(Vector3.ONE * tam), pos)
	var especie: int = posmod(tom, 3)
	var chave := "peixe%d" % especie
	var desenho: Mesh
	if soltos.lotes.has(chave):
		var grupo: Array = soltos.lotes[chave]
		desenho = grupo[0].mesh as Mesh
	else:
		desenho = _peixe_feira(String(Fichas.TONS.dorso[especie]), String(Fichas.TONS.barriga[especie]), especie)
	soltos.incluir("peixe", chave, desenho, pose, Color.WHITE, banca, suporte)


## Cabeça em +X, dorso em +Y, lado visível em +Z. Comprimento perto de 1.
## Constrói malha única (<= 1.500 triângulos) com pele húmida, transição suave, guelra, boca, olhos e barbatanas com raios.
func _peixe_feira(dorso: String, barriga: String, especie := 0) -> ArrayMesh:
	var cfg: Dictionary = _peixe_perfil(especie)
	var c_dorso := Color(dorso)
	var c_barriga := Color(barriga)
	var buf := {
		"v": [],
		"n": [],
		"c": [],
		"uv": [],
		"uv2": [],
		"t": [],
		"ix": [],
	}
	_peixe_corpo(buf, cfg, c_dorso, c_barriga)
	_peixe_barbatanas(buf, cfg, c_dorso, c_barriga)
	_peixe_olhos(buf, cfg, c_dorso, c_barriga)

	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = PackedVector3Array(buf["v"] as Array)
	a[Mesh.ARRAY_NORMAL] = PackedVector3Array(buf["n"] as Array)
	a[Mesh.ARRAY_COLOR] = PackedColorArray(buf["c"] as Array)
	a[Mesh.ARRAY_TEX_UV] = PackedVector2Array(buf["uv"] as Array)
	a[Mesh.ARRAY_TEX_UV2] = PackedVector2Array(buf["uv2"] as Array)
	a[Mesh.ARRAY_TANGENT] = PackedFloat32Array(buf["t"] as Array)
	a[Mesh.ARRAY_INDEX] = PackedInt32Array(buf["ix"] as Array)

	var malha_peixe := ArrayMesh.new()
	malha_peixe.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var pele := ShaderMaterial.new()
	pele.shader = preload("res://world/city/stall_fish.gdshader")
	pele.set_shader_parameter("especie", float(especie))
	pele.set_shader_parameter("aspecto_y", float(cfg["aspecto_y"]))
	pele.set_shader_parameter("boca_y", float(cfg["boca_y"]))
	pele.set_shader_parameter("guelra_u", float(cfg["guelra_u"]))
	pele.set_shader_parameter("cor_iridescente", cfg["irid"] as Color)
	pele.set_shader_parameter("cor_iris", cfg["iris"] as Color)
	pele.set_shader_parameter("cor_marca", cfg["marca"] as Color)
	pele.set_shader_parameter("escala_escama", float(cfg["escala_escama"]))
	malha_peixe.surface_set_material(0, pele)
	return malha_peixe


func _peixe_perfil(especie: int) -> Dictionary:
	match especie:
		0:  # Cavala: torpedo longo e esguio, pedunculo muito fino, cauda em V fundo, duas dorsais
			return {
				"x0": -0.43, "x1": 0.48,
				"nos": [
					[0.00, 0.020, -0.020, 0.014],
					[0.14, 0.052, -0.049, 0.035],
					[0.34, 0.104, -0.096, 0.065],
					[0.56, 0.123, -0.115, 0.077],
					[0.75, 0.108, -0.100, 0.070],
					[0.90, 0.064, -0.058, 0.044],
					[0.980, 0.024, -0.022, 0.017],
					[1.00, 0.008, -0.008, 0.007],
				],
				"pinch": 0.18,
				"guelra_u": 0.742,
				"boca_y": 0.02,
				"olho": Vector3(0.360, 0.024, 0.027),
				"cauda": {"x_ponta": -0.600, "y_cima": 0.168, "y_baixo": 0.162, "x_entalhe": -0.478, "expo_x": 0.74, "expo_y": 0.85},
				"dorsais": [
					{"u0": 0.44, "u1": 0.67, "h_frente": 0.068, "h_tras": 0.014, "recuo": 0.056, "seg": 6, "raios": 0.44},
					{"u0": 0.15, "u1": 0.34, "h_frente": 0.044, "h_tras": 0.014, "recuo": 0.034, "seg": 4, "raios": 0.28},
				],
				"anal": {"u0": 0.15, "u1": 0.35, "h_frente": 0.040, "h_tras": 0.012, "recuo": 0.034, "seg": 5, "raios": 0.30},
				"peitoral": {"u_raiz": 0.695, "y_raiz": -0.028, "comp": 0.168, "larg": 0.050, "queda": 0.034, "pontuda": 0.88, "raios": 0.50},
				"pelvica": {"u_raiz": 0.56, "comp": 0.095, "h": 0.024, "raios": 0.22},
				"aspecto_y": 0.32,
				"escala_escama": 30.0,
				"irid": Color("5fd8e0"),
				"iris": Color("d8d5b8"),
				"marca": Color("113144"),
			}
		1:  # Dourada: corpo alto ovalado e comprimido, testa arqueada, dorsal continua longa, peitoral em foice
			return {
				"x0": -0.34, "x1": 0.39,
				"nos": [
					[0.00, 0.033, -0.032, 0.016],
					[0.16, 0.092, -0.084, 0.036],
					[0.38, 0.166, -0.142, 0.057],
					[0.58, 0.190, -0.156, 0.064],
					[0.76, 0.158, -0.130, 0.058],
					[0.90, 0.096, -0.084, 0.041],
					[0.982, 0.019, -0.042, 0.019],
					[1.00, 0.002, -0.022, 0.009],
				],
				"pinch": 0.34,
				"guelra_u": 0.742,
				"boca_y": -0.20,
				"olho": Vector3(0.268, 0.048, 0.029),
				"cauda": {"x_ponta": -0.515, "y_cima": 0.170, "y_baixo": 0.162, "x_entalhe": -0.440, "expo_x": 1.32, "expo_y": 0.76},
				"dorsais": [
					{"u0": 0.16, "u1": 0.74, "h_frente": 0.064, "h_tras": 0.038, "recuo": 0.042, "seg": 10, "raios": 0.88, "arco": 1.0},
				],
				"anal": {"u0": 0.17, "u1": 0.44, "h_frente": 0.048, "h_tras": 0.022, "recuo": 0.036, "seg": 5, "raios": 0.48},
				"peitoral": {"u_raiz": 0.685, "y_raiz": -0.042, "comp": 0.198, "larg": 0.056, "queda": 0.046, "pontuda": 0.96, "raios": 0.64},
				"pelvica": {"u_raiz": 0.59, "comp": 0.105, "h": 0.028, "raios": 0.26},
				"aspecto_y": 0.48,
				"escala_escama": 21.0,
				"irid": Color("b8e0ec"),
				"iris": Color("cfdce2"),
				"marca": Color("283c48"),
			}
		_:  # Pargo Coral: cabeca larga e encorpada, pedunculo robusto, dorsal com crista e lobo, cauda em leque cheia
			return {
				"x0": -0.36, "x1": 0.43,
				"nos": [
					[0.00, 0.048, -0.046, 0.025],
					[0.16, 0.090, -0.086, 0.048],
					[0.38, 0.136, -0.132, 0.074],
					[0.60, 0.158, -0.152, 0.086],
					[0.77, 0.150, -0.138, 0.083],
					[0.90, 0.098, -0.094, 0.058],
					[0.982, 0.032, -0.040, 0.026],
					[1.00, 0.012, -0.018, 0.012],
				],
				"pinch": 0.22,
				"guelra_u": 0.742,
				"boca_y": -0.08,
				"olho": Vector3(0.304, 0.044, 0.028),
				"cauda": {"x_ponta": -0.530, "y_cima": 0.170, "y_baixo": 0.166, "x_entalhe": -0.490, "expo_x": 1.65, "expo_y": 0.66},
				"dorsais": [
					{"u0": 0.15, "u1": 0.74, "h_frente": 0.072, "h_tras": 0.052, "recuo": 0.044, "seg": 10, "raios": 0.80, "crista": 1.0},
				],
				"anal": {"u0": 0.16, "u1": 0.42, "h_frente": 0.052, "h_tras": 0.040, "recuo": 0.034, "seg": 5, "raios": 0.50},
				"peitoral": {"u_raiz": 0.690, "y_raiz": -0.034, "comp": 0.162, "larg": 0.072, "queda": 0.034, "pontuda": 0.32, "raios": 0.58},
				"pelvica": {"u_raiz": 0.59, "comp": 0.104, "h": 0.030, "raios": 0.26},
				"aspecto_y": 0.42,
				"escala_escama": 22.0,
				"irid": Color("f6b692"),
				"iris": Color("dda962"),
				"marca": Color("6b2217"),
			}


func _peixe_amostrar(nos: Array, u: float) -> Vector3:
	var n: int = nos.size()
	var primeiro: Array = nos[0] as Array
	var ultimo: Array = nos[n - 1] as Array
	if u <= float(primeiro[0]):
		return Vector3(float(primeiro[1]), float(primeiro[2]), float(primeiro[3]))
	if u >= float(ultimo[0]):
		return Vector3(float(ultimo[1]), float(ultimo[2]), float(ultimo[3]))
	var k: int = 0
	for i in range(n - 1):
		var prox: Array = nos[i + 1] as Array
		if u <= float(prox[0]):
			k = i
			break
	var no_k: Array = nos[k] as Array
	var no_k1: Array = nos[k + 1] as Array
	var u0: float = float(no_k[0])
	var u1: float = float(no_k1[0])
	var du: float = maxf(u1 - u0, 0.0001)
	var t: float = clampf((u - u0) / du, 0.0, 1.0)
	var t2: float = t * t
	var t3: float = t2 * t
	var h00: float = 2.0 * t3 - 3.0 * t2 + 1.0
	var h10: float = t3 - 2.0 * t2 + t
	var h01: float = -2.0 * t3 + 3.0 * t2
	var h11: float = t3 - t2
	var res := Vector3.ZERO
	for ch in 3:
		var idx: int = ch + 1
		var p0: float = float(no_k[idx])
		var p1: float = float(no_k1[idx])
		var s_cur: float = (p1 - p0) / du
		var m0: float = s_cur
		if k > 0:
			var no_ant: Array = nos[k - 1] as Array
			var s_prev: float = (p0 - float(no_ant[idx])) / maxf(u0 - float(no_ant[0]), 0.0001)
			m0 = 0.0 if s_prev * s_cur <= 0.0 else 0.5 * (s_prev + s_cur)
		var m1: float = s_cur
		if k + 2 < n:
			var no_dep: Array = nos[k + 2] as Array
			var s_next: float = (float(no_dep[idx]) - p1) / maxf(float(no_dep[0]) - u1, 0.0001)
			m1 = 0.0 if s_cur * s_next <= 0.0 else 0.5 * (s_cur + s_next)
		res[ch] = h00 * p0 + h10 * du * m0 + h01 * p1 + h11 * du * m1
	return res


func _peixe_cor_gradiente(c_dorso: Color, c_barriga: Color, v_norm: float, u: float) -> Color:
	# Transicao gradual continua dorso rico -> flanco luminoso -> barriga, sem linha reta.
	var c_topo := c_dorso.darkened(0.35)
	var c_flanco := c_dorso.lerp(c_barriga, 0.54).lightened(0.05)
	var c_quilha := c_barriga.lightened(0.06)
	var h: float = clampf((v_norm + 1.0) * 0.5, 0.0, 1.0)
	var h_bio: float = clampf(h + 0.055 * sin(u * PI) - 0.045 * (1.0 - u), 0.0, 1.0)
	var srgb: Color
	if h_bio < 0.28:
		srgb = c_quilha.lerp(c_barriga, smoothstep(0.0, 0.28, h_bio))
	elif h_bio < 0.54:
		srgb = c_barriga.lerp(c_flanco, smoothstep(0.28, 0.54, h_bio))
	elif h_bio < 0.78:
		srgb = c_flanco.lerp(c_dorso, smoothstep(0.54, 0.78, h_bio))
	else:
		srgb = c_dorso.lerp(c_topo, smoothstep(0.78, 1.0, h_bio))
	return srgb


func _peixe_superficie(cfg: Dictionary, u: float, y_desejado: float) -> Vector3:
	var x0: float = float(cfg["x0"])
	var x1: float = float(cfg["x1"])
	var prof: Vector3 = _peixe_amostrar(cfg["nos"] as Array, clampf(u, 0.0, 1.0))
	var ym: float = 0.5 * (prof.x + prof.y)
	var ry: float = maxf(0.5 * (prof.x - prof.y), 0.004)
	var cy: float = clampf((y_desejado - ym) / ry, -0.96, 0.96)
	var sx: float = sqrt(maxf(0.0, 1.0 - cy * cy))
	var pinch: float = float(cfg["pinch"])
	var perfil_z: float = 1.0 + pinch * 0.35 * cy - pinch * 0.45 * maxf(0.0, -cy)
	var z_val: float = prof.z * sx * perfil_z
	return Vector3(lerpf(x0, x1, clampf(u, 0.0, 1.0)), ym + ry * cy, z_val)


func _peixe_tri(ix: Array, verts: Array, a: int, b: int, c: int, guia: Vector3) -> void:
	var pa: Vector3 = verts[a] as Vector3
	var pb: Vector3 = verts[b] as Vector3
	var pc_v: Vector3 = verts[c] as Vector3
	var n_cw: Vector3 = (pc_v - pa).cross(pb - pa)
	if n_cw.length_squared() < 1e-16:
		return
	if n_cw.dot(guia) >= 0.0:
		ix.append(a); ix.append(b); ix.append(c)
	else:
		ix.append(a); ix.append(c); ix.append(b)


func _peixe_corpo(buf: Dictionary, cfg: Dictionary, c_dorso: Color, c_barriga: Color) -> void:
	var pv: Array = buf["v"] as Array
	var pn: Array = buf["n"] as Array
	var pc: Array = buf["c"] as Array
	var pu: Array = buf["uv"] as Array
	var pu2: Array = buf["uv2"] as Array
	var pt: Array = buf["t"] as Array
	var pix: Array = buf["ix"] as Array

	var us: Array[float] = [
		0.00, 0.06, 0.14, 0.24, 0.35, 0.46, 0.56, 0.65,
		0.730, 0.742, 0.755,
		0.795, 0.852, 0.902, 0.942, 0.968, 0.986, 0.995, 1.00
	]
	var n_u: int = us.size()
	var n_a: int = 18
	var x0: float = float(cfg["x0"])
	var x1: float = float(cfg["x1"])
	var nos: Array = cfg["nos"] as Array
	var pinch: float = float(cfg["pinch"])
	var guelra_u: float = float(cfg["guelra_u"])
	var boca_y: float = float(cfg["boca_y"])
	var asp_y: float = float(cfg["aspecto_y"])

	var base_v: int = pv.size()
	var c_boca := Color("23151a")

	for iu in n_u:
		var u: float = us[iu]
		var prof: Vector3 = _peixe_amostrar(nos, u)
		var ym: float = 0.5 * (prof.x + prof.y)
		var ry: float = maxf(0.5 * (prof.x - prof.y), 0.002)
		var rz: float = maxf(prof.z, 0.002)
		var x_base: float = lerpf(x0, x1, u)

		var zona_g: float = exp(-pow((u - guelra_u) / 0.056, 2.0))
		var e_fenda: float = 1.0 if iu == 9 else 0.0
		var e_borda_op: float = 1.0 if iu == 10 else 0.0
		var e_ombro: float = 1.0 if iu == 8 else 0.0

		for ia in n_a:
			var ang: float = TAU * float(ia) / float(n_a)
			var cy: float = cos(ang)  # +1 dorso, -1 barriga
			var sz: float = sin(ang)  # +1 lado visivel (+Z), -1 lado oposto (-Z)
			var flanco_c: float = absf(sz)

			# Curva em C natural do operculo (arqueia para tras no meio do flanco e recolhe no dorso/garganta)
			var x_cur: float = x_base - 0.044 * pow(flanco_c, 0.85) * (1.0 - 0.30 * maxf(0.0, cy)) * zona_g

			# Forma transversal anatomica: dorso cheio, quilha ventral mais fina
			var perfil_z: float = 1.0 + pinch * 0.35 * cy - pinch * 0.45 * maxf(0.0, -cy)
			var z_cur: float = rz * sz * perfil_z
			var y_cur: float = ym + ry * cy

			# Arco real 3D da guelra (relevo suave; o traco fino escuro vem por pixel no shader)
			var arco_g: float = (1.0 - smoothstep(0.24, 0.54, cy)) * smoothstep(-0.94, -0.70, cy) * smoothstep(0.14, 0.44, flanco_c)
			var sinal_z: float = 1.0 if sz >= 0.0 else -1.0
			if e_borda_op > 0.5:
				z_cur += sinal_z * 0.0046 * arco_g
			elif e_fenda > 0.5:
				z_cur -= sinal_z * 0.0062 * arco_g
			elif e_ombro > 0.5:
				z_cur += sinal_z * 0.0014 * arco_g

			# Escultura sutil da boca e labios no focinho (sem gancho na ponta; fenda nitida no shader)
			var sulco_boca: float = 0.0
			var labio: float = 0.0
			if u >= 0.87:
				var f_boca: float = smoothstep(0.875, 0.985, u)
				var y_fenda_rel: float = boca_y - 0.26 * pow(maxf(0.0, 1.0 - f_boca), 1.35)
				var dy_b: float = cy - y_fenda_rel
				sulco_boca = exp(-pow(dy_b / 0.15, 2.0)) * f_boca * smoothstep(0.10, 0.42, flanco_c + f_boca * 0.8)
				labio = (exp(-pow((dy_b - 0.22) / 0.16, 2.0)) + exp(-pow((dy_b + 0.22) / 0.16, 2.0))) * f_boca
				var atenua_ponta: float = 1.0 - smoothstep(0.955, 0.998, u)
				z_cur *= (1.0 - 0.07 * sulco_boca * atenua_ponta + 0.03 * labio * atenua_ponta)
				x_cur -= 0.0012 * sulco_boca * smoothstep(0.95, 1.0, u) * atenua_ponta

			# Cor gradual continua dorso -> barriga (fenda fina da guelra e boca desenhadas nitidas no shader)
			var c_srgb: Color = _peixe_cor_gradiente(c_dorso, c_barriga, cy, u)
			if e_borda_op > 0.5 and arco_g > 0.01:
				c_srgb = c_srgb.lightened(0.03 * arco_g)
			if labio > 0.01:
				c_srgb = c_srgb.lightened(0.03 * labio)

			# UV metrico continuo (sem costura de dobra em Y)
			var dist_dorso: float = float(ia if ia <= n_a / 2 else n_a - ia) / float(n_a / 2)
			var v_lin: float = 1.0 - 2.0 * dist_dorso  # +1 dorso .. -1 barriga
			var uv_pt := Vector2(u, v_lin * asp_y)

			# UV2: ilha 0.0 fixa; y: +1 escamado no tronco, 0 cabeca lisa, -1 cavidade interna da boca
			var masc_esc: float = (1.0 - smoothstep(guelra_u - 0.085, guelra_u - 0.010, u)) * smoothstep(0.01, 0.09, u) * smoothstep(-0.98, -0.58, cy)
			var cav: float = 0.55 * sulco_boca if iu == n_u - 1 else 0.0
			var aux_y: float = -cav if cav > 0.08 else masc_esc

			pv.append(Vector3(x_cur, y_cur, z_cur))
			pn.append(Vector3.ZERO)
			pc.append(c_srgb.srgb_to_linear())
			pu.append(uv_pt)
			pu2.append(Vector2(0.0, aux_y))
			pt.append(1.0); pt.append(0.0); pt.append(0.0); pt.append(1.0)

	# Fecha o pedunculo da cauda e o focinho com centros dedicados
	var idx_cauda: int = pv.size()
	var prof0: Vector3 = _peixe_amostrar(nos, 0.0)
	pv.append(Vector3(x0 - 0.005, 0.5 * (prof0.x + prof0.y), 0.0))
	pn.append(Vector3(-1.0, 0.0, 0.0))
	pc.append(_peixe_cor_gradiente(c_dorso, c_barriga, 0.0, 0.0).srgb_to_linear())
	pu.append(Vector2(0.0, 0.0))
	pu2.append(Vector2(0.0, 0.0))
	pt.append(1.0); pt.append(0.0); pt.append(0.0); pt.append(1.0)

	var idx_boca: int = pv.size()
	var prof1: Vector3 = _peixe_amostrar(nos, 1.0)
	var ym1: float = 0.5 * (prof1.x + prof1.y)
	pv.append(Vector3(x1 - 0.003, ym1 + 0.5 * (prof1.x - prof1.y) * boca_y, 0.0))
	pn.append(Vector3(1.0, 0.0, 0.0))
	pc.append(_peixe_cor_gradiente(c_dorso, c_barriga, boca_y, 1.0).lerp(c_boca, 0.55).srgb_to_linear())
	pu.append(Vector2(1.0, boca_y * asp_y))
	pu2.append(Vector2(0.0, -0.55))
	pt.append(1.0); pt.append(0.0); pt.append(0.0); pt.append(1.0)

	var ix_ini: int = pix.size()
	# Triangulos dos aneis do corpo
	for iu in range(n_u - 1):
		var r0: int = base_v + iu * n_a
		var r1: int = base_v + (iu + 1) * n_a
		var eh_borda_boca: bool = (iu == n_u - 2)
		for ia in n_a:
			var ia2: int = (ia + 1) % n_a
			var a0: int = r0 + ia
			var a1: int = r0 + ia2
			var b0: int = r1 + ia
			var b1: int = r1 + ia2
			var ang_m: float = TAU * (float(ia) + 0.5) / float(n_a)
			var guia := Vector3(1.0, 0.0, 0.0) if eh_borda_boca else Vector3(0.0, cos(ang_m), sin(ang_m))
			_peixe_tri(pix, pv, a0, b0, b1, guia)
			_peixe_tri(pix, pv, a0, b1, a1, guia)

	# Tampas das extremidades
	for ia in n_a:
		var ia2: int = (ia + 1) % n_a
		_peixe_tri(pix, pv, idx_cauda, base_v + ia, base_v + ia2, Vector3(-1.0, 0.0, 0.0))
		var rl: int = base_v + (n_u - 1) * n_a
		_peixe_tri(pix, pv, idx_boca, rl + ia, rl + ia2, Vector3(1.0, 0.0, 0.0))

	# Acumula normais suaves ponderadas pela area dos triangulos do corpo
	var n_fim: int = pv.size()
	for t_i in range(ix_ini, pix.size(), 3):
		var ia: int = int(pix[t_i])
		var ib: int = int(pix[t_i + 1])
		var ic: int = int(pix[t_i + 2])
		var pa: Vector3 = pv[ia] as Vector3
		var pb: Vector3 = pv[ib] as Vector3
		var pc_v: Vector3 = pv[ic] as Vector3
		var fn: Vector3 = (pc_v - pa).cross(pb - pa)
		pn[ia] = (pn[ia] as Vector3) + fn
		pn[ib] = (pn[ib] as Vector3) + fn
		pn[ic] = (pn[ic] as Vector3) + fn
	for i in range(base_v, n_fim):
		var ni: Vector3 = pn[i] as Vector3
		pn[i] = ni.normalized() if ni.length_squared() > 1e-12 else Vector3.UP


func _peixe_adicionar_barbatana(
	buf: Dictionary,
	raiz: Array[Vector3],
	meio: Array[Vector3],
	ponta: Array[Vector3],
	eixo_esp: Vector3,
	esp_raiz: float,
	esp_meio: float,
	cores_raiz: Array[Color],
	cores_ponta: Array[Color],
	dens_raios: float,
	onda_raio: float
) -> void:
	var pv: Array = buf["v"] as Array
	var pn: Array = buf["n"] as Array
	var pc: Array = buf["c"] as Array
	var pu: Array = buf["uv"] as Array
	var pu2: Array = buf["uv2"] as Array
	var pt: Array = buf["t"] as Array
	var pix: Array = buf["ix"] as Array

	var cols: int = raiz.size()
	var m: int = cols - 1
	var en := eixo_esp.normalized()

	for lado_i in 2:
		var s: float = 1.0 if lado_i == 0 else -1.0
		var guia_lado := en * s
		var base_v: int = pv.size()
		var ix_ini: int = pix.size()

		for k in 3:
			var u_raio: float = 0.0 if k == 0 else (0.5 if k == 1 else 1.0)
			for i in cols:
				var v_leque: float = float(i) / float(m)
				var pt_base: Vector3 = raiz[i] if k == 0 else (meio[i] if k == 1 else ponta[i])
				var esp: float = esp_raiz if k == 0 else (esp_meio + onda_raio * sin(float(i) * PI) if k == 1 else 0.0006)
				var pos := pt_base + guia_lado * esp
				var cor_v := cores_raiz[i].lerp(cores_ponta[i], u_raio)
				var dir_raio := (ponta[i] - raiz[i])
				dir_raio = dir_raio.normalized() if dir_raio.length_squared() > 1e-10 else Vector3.LEFT

				pv.append(pos)
				pn.append(Vector3.ZERO)
				pc.append(cor_v.srgb_to_linear())
				pu.append(Vector2(u_raio, v_leque))
				pu2.append(Vector2(0.5, dens_raios))
				pt.append(dir_raio.x); pt.append(dir_raio.y); pt.append(dir_raio.z); pt.append(1.0)

		for k in 2:
			var r0: int = base_v + k * cols
			var r1: int = base_v + (k + 1) * cols
			for i in m:
				var a0: int = r0 + i
				var a1: int = r0 + i + 1
				var b0: int = r1 + i
				var b1: int = r1 + i + 1
				_peixe_tri(pix, pv, a0, b0, b1, guia_lado)
				_peixe_tri(pix, pv, a0, b1, a1, guia_lado)

		for t_i in range(ix_ini, pix.size(), 3):
			var ia: int = int(pix[t_i])
			var ib: int = int(pix[t_i + 1])
			var ic: int = int(pix[t_i + 2])
			var pa: Vector3 = pv[ia] as Vector3
			var pb: Vector3 = pv[ib] as Vector3
			var pc_v: Vector3 = pv[ic] as Vector3
			var fn: Vector3 = (pc_v - pa).cross(pb - pa)
			pn[ia] = (pn[ia] as Vector3) + fn
			pn[ib] = (pn[ib] as Vector3) + fn
			pn[ic] = (pn[ic] as Vector3) + fn
		for i in range(base_v, pv.size()):
			var ni: Vector3 = pn[i] as Vector3
			pn[i] = ni.normalized() if ni.length_squared() > 1e-12 else guia_lado


func _peixe_barbatanas(buf: Dictionary, cfg: Dictionary, c_dorso: Color, c_barriga: Color) -> void:
	var x0: float = float(cfg["x0"])
	var x1: float = float(cfg["x1"])
	var nos: Array = cfg["nos"] as Array
	var c_fin_d := c_dorso.lerp(c_barriga, 0.25)
	var c_fin_p := c_dorso.darkened(0.12).lerp(c_barriga, 0.32)
	var c_fin_v := c_barriga.lerp(c_dorso, 0.30)

	# 1) Cauda recortada (M = 12)
	var cauda: Dictionary = cfg["cauda"] as Dictionary
	var m_c: int = 12
	var c_raiz: Array[Vector3] = []
	var c_meio: Array[Vector3] = []
	var c_ponta: Array[Vector3] = []
	var c_cr: Array[Color] = []
	var c_cp: Array[Color] = []
	var prof0: Vector3 = _peixe_amostrar(nos, 0.02)
	var x_ponta: float = float(cauda["x_ponta"])
	var x_ent: float = float(cauda["x_entalhe"])
	var y_cima: float = float(cauda["y_cima"])
	var y_baixo: float = float(cauda["y_baixo"])
	var expo_x: float = float(cauda["expo_x"])
	var expo_y: float = float(cauda["expo_y"])
	for i in m_c + 1:
		var f: float = float(i) / float(m_c)
		var s: float = 1.0 - 2.0 * f  # +1 topo .. 0 entalhe .. -1 baixo
		var abs_s: float = absf(s)
		var y_r: float = lerpf(prof0.y, prof0.x, 0.5 + 0.5 * s) * 0.90
		var p_r := Vector3(x0 + 0.036, y_r, 0.0)
		var lobe_y: float = y_cima if s >= 0.0 else y_baixo
		var y_p: float = (1.0 if s >= 0.0 else -1.0) * pow(abs_s, expo_y) * lobe_y
		var x_p: float = lerpf(x_ent, x_ponta, pow(abs_s, expo_x))
		var p_p := Vector3(x_p, y_p, 0.0)
		var p_m := p_r.lerp(p_p, 0.50) + Vector3(0.0, s * 0.008, 0.0)
		c_raiz.append(p_r)
		c_meio.append(p_m)
		c_ponta.append(p_p)
		c_cr.append(_peixe_cor_gradiente(c_dorso, c_barriga, s * 0.85, 0.02))
		c_cp.append(c_fin_p.lerp(c_dorso.darkened(0.24), abs_s * 0.48))
	_peixe_adicionar_barbatana(buf, c_raiz, c_meio, c_ponta, Z, maxf(0.009, prof0.z * 0.78), 0.0032, c_cr, c_cp, 0.94, 0.0012)

	# 2) Barbatana(s) dorsal(is)
	var dorsais: Array = cfg["dorsais"] as Array
	for d_raw in dorsais:
		var d: Dictionary = d_raw as Dictionary
		var seg: int = int(d["seg"])
		var u0: float = float(d["u0"])
		var u1: float = float(d["u1"])
		var h_f: float = float(d["h_frente"])
		var h_t: float = float(d["h_tras"])
		var recuo: float = float(d["recuo"])
		var tem_crista: bool = d.has("crista")
		var tem_arco: bool = d.has("arco")
		var dr: Array[Vector3] = []
		var dm: Array[Vector3] = []
		var dp: Array[Vector3] = []
		var dcr: Array[Color] = []
		var dcp: Array[Color] = []
		for i in seg + 1:
			var f: float = float(i) / float(seg)  # 0 frente -> 1 tras
			var u: float = lerpf(u1, u0, f)
			var prof: Vector3 = _peixe_amostrar(nos, u)
			var x_r: float = lerpf(x0, x1, u)
			var p_r := Vector3(x_r, prof.x - 0.010, 0.0)
			var h_env: float
			if tem_crista:
				var frente_c: float = sin(clampf(f / 0.56, 0.0, 1.0) * PI)
				var tras_l: float = sin(clampf((f - 0.48) / 0.52, 0.0, 1.0) * PI)
				var onda_e: float = 0.0045 * (1.0 if i % 2 == 1 else -0.4) * (1.0 - smoothstep(0.45, 0.65, f))
				h_env = maxf(frente_c * h_f, tras_l * h_t) + 0.012 * sin(f * PI) + onda_e
			elif tem_arco:
				var onda_a: float = 0.0032 * (1.0 if i % 2 == 1 else -0.3) * sin(f * PI)
				h_env = lerpf(h_f, h_t, f) * pow(sin(clampf(f, 0.02, 0.98) * PI), 0.35) + onda_a
			else:
				h_env = lerpf(h_f, h_t, f) * sin(clampf(f, 0.04, 0.96) * PI * 0.92 + 0.14)
			var p_p := Vector3(x_r - recuo * (0.35 + 0.65 * f), prof.x + h_env, 0.0)
			var p_m := p_r.lerp(p_p, 0.52) + Vector3(-recuo * 0.12, 0.005, 0.0)
			dr.append(p_r)
			dm.append(p_m)
			dp.append(p_p)
			dcr.append(c_dorso.darkened(0.26))
			dcp.append(c_fin_d.lightened(0.05 * (1.0 - f)))
		_peixe_adicionar_barbatana(buf, dr, dm, dp, Z, 0.0058, 0.0024, dcr, dcp, float(d["raios"]), 0.0010)

	# 3) Barbatana anal (embaixo perto da cauda)
	var an: Dictionary = cfg["anal"] as Dictionary
	var a_seg: int = int(an["seg"])
	var ar: Array[Vector3] = []
	var am: Array[Vector3] = []
	var ap: Array[Vector3] = []
	var acr: Array[Color] = []
	var acp: Array[Color] = []
	for i in a_seg + 1:
		var f: float = float(i) / float(a_seg)
		var u: float = lerpf(float(an["u1"]), float(an["u0"]), f)
		var prof: Vector3 = _peixe_amostrar(nos, u)
		var x_r: float = lerpf(x0, x1, u)
		var p_r := Vector3(x_r, prof.y + 0.009, 0.0)
		var h_a: float = lerpf(float(an["h_frente"]), float(an["h_tras"]), f) * pow(sin(clampf(f, 0.04, 0.96) * PI), 0.45)
		var p_p := Vector3(x_r - float(an["recuo"]) * (0.35 + 0.65 * f), prof.y - h_a, 0.0)
		var p_m := p_r.lerp(p_p, 0.52)
		ar.append(p_r); am.append(p_m); ap.append(p_p)
		acr.append(c_barriga.lerp(c_dorso, 0.22))
		acp.append(c_fin_v)
	_peixe_adicionar_barbatana(buf, ar, am, ap, Z, 0.0048, 0.0020, acr, acp, float(an["raios"]), 0.0007)

	# 4) Barbatanas peitorais (ambos os lados, finas e coladas ao flanco)
	var peit: Dictionary = cfg["peitoral"] as Dictionary
	var p_seg: int = 5
	var u_pr: float = float(peit["u_raiz"])
	var y_pr: float = float(peit["y_raiz"])
	var p_comp: float = float(peit["comp"])
	var p_larg: float = float(peit["larg"])
	var p_queda: float = float(peit["queda"])
	var pontuda: float = float(peit["pontuda"])
	var p_raios: float = float(peit["raios"])
	var x_pr: float = lerpf(x0, x1, u_pr)
	var comp_corpo: float = maxf(x1 - x0, 0.1)

	for side_i in 2:
		var sz: float = 1.0 if side_i == 0 else -1.0
		var pr: Array[Vector3] = []
		var pm: Array[Vector3] = []
		var pp: Array[Vector3] = []
		var pcr: Array[Color] = []
		var pcp: Array[Color] = []
		for i in p_seg + 1:
			var f: float = float(i) / float(p_seg)  # 0 borda superior -> 1 borda inferior
			var y_r: float = y_pr + (0.5 - f) * (p_larg * 0.46)
			var u_r_cur: float = clampf(u_pr - f * 0.018, 0.05, 0.92)
			var sup_r: Vector3 = _peixe_superficie(cfg, u_r_cur, y_r)
			var pt_r := Vector3(sup_r.x, y_r, sz * maxf(0.005, sup_r.z - 0.004))

			var fator_comp: float = lerpf(1.0 - 0.56 * f * f, sin(clampf(f, 0.06, 0.94) * PI), 1.0 - pontuda)
			var dx_p: float = p_comp * (0.34 + 0.66 * fator_comp)
			var x_p: float = x_pr - dx_p
			var y_p: float = y_pr - p_queda * (0.25 + 0.75 * f) + (0.42 - f) * p_larg
			var u_p: float = clampf((x_p - x0) / comp_corpo, 0.05, 0.90)
			var sup_p: Vector3 = _peixe_superficie(cfg, u_p, y_p)
			var pt_p := Vector3(x_p, y_p, sz * (sup_p.z + 0.006))

			var x_m: float = lerpf(pt_r.x, pt_p.x, 0.52)
			var y_m: float = lerpf(pt_r.y, pt_p.y, 0.50) + 0.003 * (1.0 - f)
			var u_m: float = clampf((x_m - x0) / comp_corpo, 0.05, 0.90)
			var sup_m: Vector3 = _peixe_superficie(cfg, u_m, y_m)
			var pt_m := Vector3(x_m, y_m, sz * (sup_m.z + 0.004))

			pr.append(pt_r); pm.append(pt_m); pp.append(pt_p)
			pcr.append(_peixe_cor_gradiente(c_dorso, c_barriga, clampf(y_r * 6.0, -1.0, 1.0), u_pr))
			pcp.append(c_fin_v.lerp(c_fin_d, 0.42 * (1.0 - f)))
		_peixe_adicionar_barbatana(buf, pr, pm, pp, Vector3(0.0, 0.0, sz), 0.0032, 0.0014, pcr, pcp, p_raios, 0.0005)

	# 5) Barbatanas pelvicas (puxadas para tras acompanhando a linha da barriga, sem espetar)
	var pelv: Dictionary = cfg["pelvica"] as Dictionary
	var u_pv: float = float(pelv["u_raiz"])
	var pv_comp: float = float(pelv["comp"])
	var pv_h: float = float(pelv["h"])
	var pv_raios: float = float(pelv["raios"])
	var pv_seg: int = 3
	for side_i in 2:
		var sz: float = 1.0 if side_i == 0 else -1.0
		var vr: Array[Vector3] = []
		var vm: Array[Vector3] = []
		var vp: Array[Vector3] = []
		var vcr: Array[Color] = []
		var vcp: Array[Color] = []
		for i in pv_seg + 1:
			var f: float = float(i) / float(pv_seg)
			var u: float = clampf(u_pv - f * 0.06, 0.12, 0.85)
			var prof: Vector3 = _peixe_amostrar(nos, u)
			var x_r: float = lerpf(x0, x1, u)
			var pt_r := Vector3(x_r, prof.y + 0.012, sz * 0.009)
			var x_p: float = x_r - pv_comp * (0.55 + 0.45 * (1.0 - f))
			var u_p: float = clampf((x_p - x0) / comp_corpo, 0.08, 0.85)
			var prof_p: Vector3 = _peixe_amostrar(nos, u_p)
			var pt_p := Vector3(x_p, prof_p.y - pv_h * (1.0 - 0.65 * f), sz * 0.018)
			var pt_m := pt_r.lerp(pt_p, 0.52) + Vector3(0.0, -0.002, sz * 0.003)
			vr.append(pt_r); vm.append(pt_m); vp.append(pt_p)
			vcr.append(c_barriga)
			vcp.append(c_fin_v)
		_peixe_adicionar_barbatana(buf, vr, vm, vp, Vector3(0.0, 0.25, sz * 0.97), 0.0028, 0.0013, vcr, vcp, pv_raios, 0.0004)


func _peixe_olhos(buf: Dictionary, cfg: Dictionary, c_dorso: Color, c_barriga: Color) -> void:
	var pv: Array = buf["v"] as Array
	var pn: Array = buf["n"] as Array
	var pc: Array = buf["c"] as Array
	var pu: Array = buf["uv"] as Array
	var pu2: Array = buf["uv2"] as Array
	var pt: Array = buf["t"] as Array
	var pix: Array = buf["ix"] as Array

	var olho: Vector3 = cfg["olho"] as Vector3
	var x_e: float = olho.x
	var y_e: float = olho.y
	var r_e: float = olho.z
	var x0: float = float(cfg["x0"])
	var x1: float = float(cfg["x1"])
	var u_e: float = clampf((x_e - x0) / maxf(x1 - x0, 0.1), 0.05, 0.96)
	var sup_c: Vector3 = _peixe_superficie(cfg, u_e, y_e)
	var sup_dx: Vector3 = _peixe_superficie(cfg, minf(u_e + 0.03, 0.98), y_e)
	var sup_dy: Vector3 = _peixe_superficie(cfg, u_e, y_e + 0.015)

	var prof_e: Vector3 = _peixe_amostrar(cfg["nos"] as Array, u_e)
	var cy_e: float = clampf((y_e - 0.5 * (prof_e.x + prof_e.y)) / maxf(0.5 * (prof_e.x - prof_e.y), 0.01), -0.9, 0.9)
	var c_orbita := _peixe_cor_gradiente(c_dorso, c_barriga, cy_e, u_e).srgb_to_linear()
	var n_rad: int = 12
	var aneis_r: Array[float] = [0.56, 0.85, 1.08]
	var aneis_h: Array[float] = [0.16, 0.04, -0.16]

	for side_i in 2:
		var sz: float = 1.0 if side_i == 0 else -1.0
		var p_c := Vector3(sup_c.x, sup_c.y, sz * sup_c.z)
		var tx := Vector3(sup_dx.x - sup_c.x, sup_dx.y - sup_c.y, sz * (sup_dx.z - sup_c.z)).normalized()
		var ty := Vector3(sup_dy.x - sup_c.x, sup_dy.y - sup_c.y, sz * (sup_dy.z - sup_c.z)).normalized()
		var n_out := (tx.cross(ty) if sz < 0.0 else ty.cross(tx)).normalized()
		if n_out.z * sz < 0.0:
			n_out = -n_out
		tx = (tx - n_out * tx.dot(n_out)).normalized()
		ty = (n_out.cross(tx) if sz < 0.0 else tx.cross(n_out)).normalized()
		if ty.y < 0.0:
			ty = -ty

		# Centro da cornea rente e suavemente convexa
		var idx_centro: int = pv.size()
		var centro_pos := p_c + n_out * (r_e * 0.22)
		pv.append(centro_pos)
		pn.append(n_out)
		pc.append(c_orbita)
		pu.append(Vector2.ZERO)
		pu2.append(Vector2(0.75, 0.0))
		pt.append(tx.x); pt.append(tx.y); pt.append(tx.z); pt.append(1.0)

		var base_aneis: int = pv.size()
		for ir in aneis_r.size():
			var rr: float = aneis_r[ir]
			var hh: float = aneis_h[ir]
			for ia in n_rad:
				var ang: float = TAU * float(ia) / float(n_rad)
				var ca: float = cos(ang)
				var sa: float = sin(ang)
				var pos := p_c + (tx * ca + ty * sa) * (r_e * rr) + n_out * (r_e * hh)
				var n_vert := (n_out * (1.35 - 0.50 * rr) + (tx * ca + ty * sa) * (rr * 0.45)).normalized()
				pv.append(pos)
				pn.append(n_vert)
				pc.append(c_orbita)
				pu.append(Vector2(ca * rr, sa * rr))
				pu2.append(Vector2(0.75, 0.0))
				pt.append(tx.x); pt.append(tx.y); pt.append(tx.z); pt.append(1.0)

		# Leque central
		for ia in n_rad:
			var ia2: int = (ia + 1) % n_rad
			_peixe_tri(pix, pv, idx_centro, base_aneis + ia, base_aneis + ia2, n_out)

		# Faixas dos aneis
		for ir in range(aneis_r.size() - 1):
			var r0: int = base_aneis + ir * n_rad
			var r1: int = base_aneis + (ir + 1) * n_rad
			for ia in n_rad:
				var ia2: int = (ia + 1) % n_rad
				_peixe_tri(pix, pv, r0 + ia, r1 + ia, r1 + ia2, n_out)
				_peixe_tri(pix, pv, r0 + ia, r1 + ia2, r0 + ia2, n_out)


func _fruto(pos: Vector3, cor_fruta: String, i: int, escala := 1., tipo_item := "fruta") -> void:
	var antes := origem
	origem = Transform3D.IDENTITY
	camada = 6
	var cenoura: bool = cor_fruta == Fichas.TONS.legume[1]
	if cenoura:
		tubo(-Z * .119, Z * .085, .011, "ffffff", 9, .044)
		bola(Z * .085, Vector3(.044, .044, .032), "ffffff", 7)
		for j in [-1, 0, 1]:
			tubo(Z * .1, Vector3(.024 * j, .02, .15), .007, "4b7f36", 5)
	else:
		bola(O, Vector3.ONE * .058, "ffffff", 7)
		tubo(Y * .05, Vector3(.006, .073, 0), .004, ESC, 5)
		var folha := Y * .064
		dupla([folha, folha + Vector3(.019, .008, -.012), folha + Vector3(.042, .014, .004), folha + Vector3(.016, .006, .013)], "4b7f36")
	camada = -1
	var b := Basis(Y, .08 * sin(i) if cenoura else i * 1.67).scaled(Vector3.ONE * escala)
	var tom := Color(cor_fruta).lightened(.024 * (i % 4))
	_item(tipo_item, "cenoura" if cenoura else "fruto", antes * Transform3D(b, pos), tom, cor_fruta)
	origem = antes


func _horta(fruta: bool) -> void:
	var tipo_item := "fruta" if fruta else "legume"
	for j in 3:
		var meio := Vector3((j - 1) * .66, TAMPO, .07)
		_por("engradado", meio, .87)
		var inicio := soltos.itens.size()
		var cor_fruta: String = Fichas.TONS[tipo_item][j]
		if not fruta and j == 1:
			for i in 9:
				_fruto(meio + Vector3((i % 5 - 2) * .102 + (.051 if i >= 5 else 0.), .075 + (.078 if i >= 5 else 0.), -.012), cor_fruta, i, 1., tipo_item)
				if i >= 5:
					var raiz := soltos.itens[soltos.itens.size() - 1]
					raiz.bases = PackedInt32Array([inicio + i - 5, inicio + i - 4])
					raiz.desnivel = .078
			continue
		for i in 12:
			var cima := i >= 8
			var x := -.174 + (i % 4) * .116
			var z := 0.0 if cima else (-.058 if i < 4 else .058)
			_fruto(meio + Vector3(x, .089 + (.1005 if cima else .0), z), cor_fruta, i, 1., tipo_item)
			if cima:
				var superior := soltos.itens[soltos.itens.size() - 1]
				superior.bases = PackedInt32Array([inicio + i - 8, inicio + i - 4])
				superior.desnivel = .1005


func _padaria() -> void:
	for j in 3:
		var meio := Vector3((j - 1) * .66, TAMPO, .05)
		_por("prato", meio, 1.74)
		camada = 6
		for i in (3 if j == 1 else 4):
			var longo := j == 1
			var x := (i - 1) * .119 if longo else (-.105 if i % 2 == 0 else .105)
			var z := .0 if longo else (-.099 if i < 2 else .099)
			var centro := meio + Vector3(x, .0056 * 1.74 + (.051 if longo else .072), z)
			var antes := origem
			origem = Transform3D.IDENTITY
			bola(O, Vector3(.057, .051, .19) if longo else Vector3(.102, .072, .096), "e2a452" if longo else "d48c42", 8)
			for k in [-1, 0, 1]:
				var corte := Vector3(0, (.05 - .004 * absf(k)) if longo else (.071 - .006 * absf(k)), k * (.071 if longo else .035))
				local(corte, .31)
				bola(O, Vector3(.03 if longo else .052, .005, .008), "ffe1a0", 6)
				volta()
			_item("pao", "bisnaga" if longo else "pao", antes * Transform3D(Basis(Y, -.12 + .12 * (i % 3)), centro))
			origem = antes
		camada = -1


func _panos() -> void:
	var cores: Array = Fichas.TONS.panos
	for i in 6:
		var t := 2.88 + .17 * (i % 3)
		var rot := Basis(Y, i * .63) * Basis(Z, PI * .5)
		var pos := Vector3(-.78 + i * .312, TAMPO + .121945 * t, -.14)
		soltos.incluir("rolo", "rolo", Objetos.malha("rolo"), origem * Transform3D(rot.scaled(Vector3.ONE * t), pos), Color(cores[i]), banca)
	for i in 3:
		_por("rolo", Vector3((i - 1) * .64, TAMPO, .235), 2.33, .06 * (i - 1), Color(cores[i + 2]))


func _amostra() -> void:
	local(O, Basis.from_scale(Vector3.ONE / ESCALA))
	camada = 6
	# A amostra de tecido dobra na borda do tampo e cai por fora da saia.
	var a := Vector3(-.49, TAMPO + .001, .478)
	var b := Vector3(.49, TAMPO + .001, .478)
	var c := Vector3(.475, .59, .54)
	var d := Vector3(-.475, .59, .54)
	dupla([a - Z * .085, b - Z * .085, b, a], "c8302b")
	dupla([a, b, c, d], "c8302b")
	dupla([d, c, Vector3(.44, .21, .53), Vector3(-.44, .21, .53)], "c8302b")
	camada = -1
	volta()


func _louca() -> void:
	var cores: Array = Fichas.TONS.barro
	camada = 3
	for i in 5:
		_barro(Vector3(-.78 + i * .39, TAMPO, -.19), .68 + .08 * (i % 2), cores[i])
	for i in 4:
		var nome := "pote" if i % 2 == 0 else "bilha"
		_por(nome, Vector3(-.7 + i * .46, TAMPO, .236), .44 if nome == "pote" else .56, .5 * i, Color(cores[i + 1]))
	camada = -1


func _mercadoria(tipo: String) -> void:
	match tipo:
		"peixe": _peixeira()
		"fruta", "legumes": _horta(tipo == "fruta")
		"pao": _padaria()
		"panos": _panos()
		"loica": _louca()
		"cordas":
			_por("corda", Vector3(-.69, TAMPO, .04), 1.0)
			_por("cabo", Vector3(0, TAMPO, .05), .57, -.12)
			_por("amarra", Vector3(.69, TAMPO, .06), .74, .16)
		"especiarias":
			var cores: Array = Fichas.TONS.grao
			for i in 5:
				_saco_pano(Vector3(-.79 + i * .395, TAMPO, .12 if i % 2 == 0 else -.12), .60, true, cores[i], SACO_COR if i % 2 == 0 else "b99464")


## Cestos e sacos ficam junto ao pano, fora das marcas das pessoas e do corredor.
func _chao(tipo: String) -> void:
	match tipo:
		"peixe":
			_cesto(Vector3(-.72, 0, .74), .225, .37)
			_por("barril", Vector3(.73, 0, .755), Objetos.escala("barril", .575))

		"fruta":
			suporte = _cesto(Vector3(-.72, 0, .75), .23, .36)
			camada = 6
			for i in 5:
				var a := i * TAU / 5.0
				_fruto(Vector3(-.72 + sin(a) * .122, .435, .75 + cos(a) * .122), "f7a828", i, 1.2)
			camada = -1
		"legumes": _cesto(Vector3(.73, 0, .75), .235, .38)
		"pao":
			_cesto(Vector3(.75, 0, .735), .215, .39)
			_saco_pano(Vector3(-1.04, 0, .89), .8, false, "dfb048")
			_saco_pano(Vector3(-.52, 0, .77), .74, true, "dfb048", "b89260")
		"loica":
			camada = 3
			_barro(Vector3(-.76, 0, .76), .93, "c56033")
			_barro(Vector3(.94, 0, .695), .68, "35698c")
			camada = -1
		"cordas":
			_por("amarra", Vector3(-.05, 0, .77), .58)
			_cesto(Vector3(-.74, 0, .74), .22, .39)
		"especiarias":
			_saco_pano(Vector3(-.76, 0, .77), .78, true, "f0b422", "b8925e")
			_saco_pano(Vector3(.88, 0, .75), .71, false, "c9321e")



## Constroi os degraus solidos e visiveis das 3 rotas de trepar (caixotes, toldo, varanda, beiral e telhado),
## orientados ao longo da curva da rua e apoiados com maos francesas na fachada.
func _caixas_trepar(rotas: Array) -> void:
	for passos: Array in rotas:
		for st: Dictionary in passos:
			if not String(st["tipo"]).begins_with("caixote"): continue
			var p: Vector3 = st["pos"]; var tam: Vector3 = st["tam"]; local(p, _basis_rota(p))
			caixa(Vector3(0.0, -tam.y * 0.5 - 0.12, 0.0), Vector3(tam.x, tam.y + 0.24, tam.z), P, 0.02); volta()

func _basis_rota(p: Vector3) -> Basis:
	var pr: Vector2 = ObraScript.projetar_rua(p.x, p.z)
	return _basis_frente(ObraScript.rua_direita(pr.x) * (1.0 if pr.y < 0.0 else -1.0))

## Caixotes do kit no chao; dai para cima, sobrados de tabuas presos a parede por maos francesas.
## O topo de cada apoio fica exato em p.y e a tabua vai da borda da rua ate a fachada.
func _construir_apoios_trepar(pai: Node3D, rotas: Array) -> void:
	for r_i: int in rotas.size():
		var passos: Array = rotas[r_i]
		for k: int in range(1, passos.size()):
			var st: Dictionary = passos[k]; var p: Vector3 = st["pos"]; var tam: Vector3 = st["tam"]; var tipo: String = st["tipo"]
			var bas := _basis_rota(p)
			if tipo.begins_with("caixote"):
				var n := 1 if tipo == "caixote" else 2; var alto := tam.y / n
				for i in n:
					var no: Node3D = Kit.peca("caixote", false); pai.add_child(no)
					var gira := Basis(Vector3.UP, 0.05 * (1 if i else -1))
					no.transform = Transform3D(bas * gira * Basis.from_scale(Vector3((tam.x + 0.02) / 1.251, alto / 0.8625, (tam.z + 0.02) / 1.026)), p - Vector3.UP * (tam.y - i * alto))
				continue
			var pr: Vector2 = ObraScript.projetar_rua(p.x, p.z)
			var fundo := -(ObraScript.rua_meia_largura(pr.x) - absf(pr.y) + 0.45); var frente := tam.z * 0.5
			local(p, bas)
			var larg := tam.x / 5.0
			for i in 5:  # tabuas gastas, cada uma com o seu comprimento
				var sai := 0.07 * sin(i * 2.3 + k + r_i)
				caixa(Vector3((i - 2.0) * larg, -0.05, (fundo + frente + sai) * 0.5), Vector3(larg - 0.025, 0.10, frente - fundo + sai), [P, MEL, P, ESC][(i + k) % 4], 0.025)
			viga(Vector3(-tam.x * 0.54, -0.17, frente - 0.16), Vector3(tam.x * 0.54, -0.17, frente - 0.16), 0.14, ESC, 0.14, 0.03)
			viga(Vector3(-tam.x * 0.52, -0.17, fundo + 0.62), Vector3(tam.x * 0.52, -0.17, fundo + 0.62), 0.13, ESC, 0.13, 0.03)
			for sx: float in [-0.40, 0.40]:
				viga(Vector3(sx * tam.x, -0.86, fundo + 0.42), Vector3(sx * tam.x, -0.20, frente - 0.20), 0.12, P, 0.13, 0.03)
				viga(Vector3(sx * tam.x, -1.0, fundo + 0.46), Vector3(sx * tam.x, -0.10, fundo + 0.46), 0.15, ESC, 0.14, 0.03)
			if tipo == "toldo":  # sanefa de pano a volta da borda
				camada = 6
				var risca := VERMELHO if r_i % 2 == 1 else AZUL_TOLDO
				for i in 7:
					caixa(Vector3((i - 3) * tam.x / 7.0, -0.22 - 0.03 * (i % 2), frente + 0.06), Vector3(tam.x / 7.0 - 0.006, 0.30 + 0.06 * (i % 2), 0.03), PANO if i % 2 == 0 else risca, 0.012)
				camada = -1
			volta()
			if tipo in ["varanda", "telhado"]:
				for sx: float in [-0.38, 0.38]:
					var no: Node3D = Kit.peca("vaso", false); pai.add_child(no)
					no.transform = Transform3D(bas * Basis.from_scale(Vector3.ONE * 0.62), p + bas * Vector3(sx * tam.x, 0.0, fundo + 0.68))
