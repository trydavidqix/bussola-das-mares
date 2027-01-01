extends "res://world/village/attic.gd"
## A bagunca do quarto no dia do aniversario: fica no chao ate alguem arrumar. Tudo rasteiro, sem colisao.
const Pecas = preload("mess_pieces.gd")
const MONTES: Array[Vector3] = [Vector3(0, 0, 2.2), Vector3(-1.45, 0, 0), Vector3(.6, 0, -.7), Vector3(2.3, 0, -2.0), Vector3(-2.5, 0, -2.2)]
var tudo := Node3D.new()
var _apoios: Array[float] = []
var _pecas: Array[Array] = []  # [primeiro indice, monte] de cada peca no chao
var _n_roupa: int = 0
var _n_meia: int = 0
var _n_livro: int = 0


## Cada peca comeca num local() da raiz: fica no monte mais perto, para se arrumar monte a monte
func local(p: Vector3, g: Variant = 0.0) -> void:
	if pilha.is_empty():
		var m := 0
		for i in MONTES.size():
			if p.distance_squared_to(MONTES[i]) < p.distance_squared_to(MONTES[m]): m = i
		_pecas.append([ix.size(), m])
		var tapete := p.x > -1.08 and p.x < 1.4 and p.z > -1.49 and p.z < 1.11
		_apoios.append((.0305 if tapete else -.002) + p.y)
	super(p, g)


## Um no por monte, com o centro no meio do monte, todos dentro de "Bagunca"
func _separar(pai: Node3D) -> void:
	tudo.name = "Bagunca"; pai.add_child(tudo)
	# Apoio no vértice mais baixo após inclinar a peça, antes de agrupar os montes.
	for k in _pecas.size():
		var fim: int = _pecas[k+1][0] if k+1 < _pecas.size() else ix.size()
		var base := INF
		var pontos := {}
		for j in range(_pecas[k][0], fim):
			base = minf(base, v[ix[j]].y)
			pontos[ix[j]] = true
		for i: int in pontos:
			v[i].y += _apoios[k] - base
	var pv := v.duplicate(); var pn := ns.duplicate(); var pc := col.duplicate(); var pi := ix.duplicate()
	for m in MONTES.size():
		v.clear(); ns.clear(); col.clear(); ix.clear(); var novo := {}
		for k in _pecas.size():
			if _pecas[k][1] != m: continue
			var fim: int = _pecas[k + 1][0] if k + 1 < _pecas.size() else pi.size()
			for j in range(_pecas[k][0], fim):
				var a := pi[j]
				if not novo.has(a): novo[a] = v.size(); v.append(pv[a] - MONTES[m]); ns.append(pn[a]); col.append(pc[a])
				ix.append(novo[a])
		juntar(tudo, "Monte%d" % m).position = MONTES[m]


func meia(p: Vector3, g: float, c: String) -> void:
	_n_meia += 1
	local(p, g)
	Pecas.meia(self, c, _n_meia)
	volta()


func roupa(p: Vector3, g: float, c: String, c2: String) -> void:
	_n_roupa += 1
	local(p, g)
	match _n_roupa:
		1:
			Pecas.camisa(self, c, c2, 1)
		2:
			Pecas.camisa_botoes(self, c, c2, 2)
		3:
			Pecas.calcao(self, c, c2, 3)
		_:
			Pecas.camiseta_dobrada(self, c, c2, _n_roupa)
	volta()


func livro(p: Vector3, g: float, c: String, h := .07) -> void:
	_n_livro += 1
	local(p, g)
	Pecas.livro_fechado(self, c, h, _n_livro)
	volta()


func montar(pai: Node3D) -> void:
	roupa(Vector3(-.879, 0, 1.819), .5, "b43c28", "d8563a"); roupa(Vector3(.644, 0, -.77), -.8, AZ, "3f74b5"); roupa(Vector3(2.961, 0, -1.483), 1.3, "e0a13c", "c98427"); roupa(Vector3(-3.0, 0, -1.9), .2, "5b8f5a", "78ad6d")
	meia(Vector3(-.35, 0, -.35), .4, "d8413a"); meia(Vector3(1.0, 0, .35), 2.1, "e7a545"); meia(Vector3(-1.5, 0, -1.3), 1.2, AZ); meia(Vector3(2.2, 0, .85), -.7, "5b8f5a"); meia(Vector3(-.29, 0, 2.96), 2.8, "d8413a")
	livro(Vector3(-1.75, 0, -.35), .5, "8f3b2c"); livro(Vector3(-1.72, .07, -.33), .9, "2f6b63"); livro(Vector3(-1.78, .14, -.36), .25, "c78a34"); livro(Vector3(-.261, 0, 1.389), -.6, "2f6b63"); livro(Vector3(-2.1, 0, .85), 1.7, "8f3b2c")
	# livro aberto, papeis com desenhos e lapis
	local(Vector3(-.465, 0, 2.328), .12); Pecas.livro_aberto(self); volta()
	# Papéis fora do alcance das botas, do cordel e das demais peças.
	var folhas := [Vector2(-1.92,1.47),Vector2(-.68,.22),Vector2(.31,.41),Vector2(.86, .717),Vector2(-.703,-.768),Vector2(-1.734,-1.839),Vector2(1.412,-2.636),Vector2(-2.41,-.646),Vector2(-.108,3.368)]
	for i in folhas.size():
		var p := Vector3(folhas[i].x, 0, folhas[i].y); local(p, rng.randf_range(0, TAU)); Pecas.papel_desenho(self, i); volta()
	var cores_lapis: Array[String] = ["d8413a", AZ, "e7a545", "5b8f5a"]
	for i in 6: local(Vector3(-.9 + i * .23, 0, -1.93 + .13 * sin(i * 5)), i * 1.3); Pecas.lapis(self, cores_lapis[i % 4], i); volta()
	# espada de pau, bola, blocos e barquinho virado
	local(Vector3(.664, 0, 2.894), -.5); Pecas.espada_pau(self); volta()
	local(Vector3(-.749, 0, 2.99)); Pecas.bola_brinquedo(self); volta()
	var cores_blocos: Array[String] = ["d8413a", AZ, "e7a545", "5b8f5a", PANO]
	for i in 8: local(Vector3([2.0, 2.18, 2.09, 2.4, 1.85, -2.6, -2.45, -2.3][i], [0, 0, .135, 0, 0, 0, 0, 0][i], [-2.4, -2.45, -2.42, -2.1, -2.05, -2.7, -2.95, -2.72][i]), i * .7); Pecas.bloco_madeira(self, cores_blocos[i % 5], i); volta()
	local(Vector3(-.6, 0, -2.35), Basis(Y, .9) * Basis(Z, 1.9)); Pecas.barquinho_brinquedo(self); volta()
	_separar(pai)
