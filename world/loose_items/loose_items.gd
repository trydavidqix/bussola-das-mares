extends Node3D
## Coordenadas locais da cidade ou da sala. Só as peças inscritas participam.
const F := preload("cards.gd")
const Peca := preload("piece.gd")
const Movimento := preload("movement.gd")
const Ferraria := preload("smithy.gd")
const Fragmentos := preload("fragments.gd")
const Entrada := preload("strike.gd")
var itens: Array[Peca] = []
var bancas: Array[Peca] = []
var ativos: Array[Movimento] = []
var restos: Array[Peca] = []
var cedem: Array[Peca] = []
var solidos: Array[Peca] = []
var superficies := {}
var descendo: Array[Peca] = []
var abalados: Array[Peca] = []
var lotes := {}
var extras := {}
var piso: Callable
var interior := false
var iniciais := 0
var pessoas := []
var jogador: Jogador
var entrada := Entrada.new()
var fragmentos := Fragmentos.new()
var rng := RandomNumberGenerator.new()
var sujo := false
var intervalo := 0.
var frase := 0
var aviso: Label3D
var pronto := false
var maximo := 0


func _ready() -> void:
	process_physics_priority = 5
	visibility_changed.connect(_visibilidade)
	if not interior: get_tree().node_added.connect(_ao_entrar)
	entrada.registrar()


func _ao_entrar(n: Node) -> void:
	if n is ForjaMestre and n.o.get_script() == preload("res://world/city/city_ironwork.gd"):
		n.o = Ferraria.new()
		n.ready.connect(_instalar_forja.bind(n), CONNECT_ONE_SHOT)


func _instalar_forja(sala: Node3D) -> void:
	if sala.has_node("Soltos"): return
	var outro: Node3D = get_script().new()
	outro.name = "Soltos"
	outro.interior = true
	outro.piso = func(_x: float, _z: float) -> float: return 0.
	sala.add_child(outro)
	sala.o.interior(outro, sala)
	outro.montar()


func finalizar_cidade(centro: Vector3) -> void:
	if not is_inside_tree() or pronto: return
	Ferraria.exterior(self, get_parent(), centro)
	montar()


# A peça do chão continua no lote e usa seu próprio volume, sem simulação.
# O corpo é independente do balcão para que só o golpe na peça o desative.
func _obstaculo(p: Peca) -> void:
	# Usar o diâmetro maior do bojo, inclusive nas pontas do polígono.
	if p.forma is CylinderShape3D:
		p.forma.radius = maxf(p.metade.x, p.metade.z)
	var corpo := StaticBody3D.new()
	corpo.name = p.nome
	corpo.collision_mask = 0
	corpo.transform = Transform3D(p.inicial.basis.orthonormalized(), p.pos())
	var volume := CollisionShape3D.new()
	volume.shape = p.forma
	corpo.add_child(volume)
	add_child(corpo)
	p.obstaculo = corpo
	sujo = true


# Fora de alcance basta a forma registrada no lote. Antes do primeiro
# contato, instalar a colisão para a visita inteira. Assim um objeto que
# pousar no vaso mantém o apoio mesmo quando o jogador vai embora.
func _aproximar(de: Vector3, alcance: float) -> void:
	for p in solidos:
		if p.obstaculo or p.quebrou or p.solta: continue
		var raio := alcance + p.metade.length()
		if de.distance_squared_to(p.pos()) <= raio * raio: _obstaculo(p)


func montar() -> void:
	iniciais = itens.size()
	for chave: String in lotes:
		var grupo: Array = lotes[chave]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = grupo[0].mesh
		mm.instance_count = grupo.size()
		for i in grupo.size():
			var p: Peca = grupo[i]
			if not p.obstaculo and p.banca < 0:
				if not interior and p.suporte < 0 and p.ficha.get("solido_no_chao", false):
					solidos.append(p)
				elif p.ficha.get("cede", false):
					cedem.append(p)
			p.lote = mm
			p.indice = i
			mm.set_instance_color(i, p.tom.srgb_to_linear())
			p.desenhar()
		var no := MultiMeshInstance3D.new()
		no.name = "Feira_" + chave
		no.multimesh = mm
		# Limitar lotes pequenos por tamanho, sem juntar modelos de peças distintas.
		var ref: Peca = grupo[0]
		no.visibility_range_end = clampf(ref.metade.length() * 85., 22., 42.)
		add_child(no)
	lotes.clear()
	jogador = get_tree().get_first_node_in_group(&"jogador") as Jogador
	pronto = true


func incluir(tipo: String, modelo: String, mesh: Mesh, t: Transform3D, tom := Color.WHITE, banca := -1, suporte := -1, cor_base := "") -> int:
	var p := Peca.new()
	p.id = itens.size()
	p.tipo = tipo
	p.modelo = modelo
	p.nome = "%s_%03d" % [modelo, p.id]
	p.ficha = F.ficha(tipo)
	p.cor = Color(cor_base) if cor_base != "" else (tom if tom != Color.WHITE else Color(p.ficha.cor))
	p.tom = tom
	p.mesh = lotes[modelo][0].mesh if lotes.has(modelo) else mesh
	p.banca = banca
	p.suporte = suporte
	p.configurar(t)
	itens.append(p)
	if tipo != "banca":
		if not lotes.has(modelo): lotes[modelo] = []
		lotes[modelo].append(p)
	return p.id


func balcao(estrutura: StaticBody3D, mesh: Mesh, escala: float, nome: String) -> int:
	var t := estrutura.transform.scaled_local(Vector3.ONE * escala)
	var p := itens[incluir("banca", nome, mesh, t)]
	p.estrutura = estrutura
	p.painel = MeshInstance3D.new()
	p.painel.mesh = mesh
	p.painel.name = "Balcao"
	p.painel.scale = Vector3.ONE * escala
	p.painel.visibility_range_end = 88.
	estrutura.add_child(p.painel)
	bancas.append(p)
	return p.id


func _visibilidade() -> void:
	if not is_visible_in_tree() and pronto:
		entrada = Entrada.new()
		arrumar()


func arrumar() -> void:
	if not sujo: return
	for corpo in ativos: _dormir(corpo)
	ativos.clear()
	restos.clear()
	abalados.clear()
	descendo.clear()
	for i in range(iniciais, itens.size()): _retirar(itens[i])
	for no: MultiMeshInstance3D in extras.values(): no.free()
	extras.clear()
	itens.resize(iniciais)
	for p in solidos:
		if p.obstaculo:
			p.obstaculo.free()
			p.obstaculo = null
	for p in itens:
		p.pose = p.inicial
		p.solta = false
		p.descida = 0.
		p.pouso = null
		if p.ficha.get("ajusta_pilha", false): p.desnivel = 0.
		if p.obstaculo: p.obstaculo.collision_layer = 1
		p.quebrou = false
		p.golpes = 0
		p.abalo = 0.
		if p.painel: p.tremer(0.)
		p.desenhar()
	if aviso: aviso.hide()
	pessoas.clear()
	sujo = false


func _dormir(c: Movimento) -> void:
	c.item.corpo = null
	c.free()


# O apoio de uma peça que caiu pode não ser a banca de onde ela saiu.
# Reutiliza a mesma instância e o relógio do resto, sem recriar o lote.
func _tirar_apoio(apoio: StaticBody3D) -> void:
	if not apoio: return
	apoio.collision_layer = 0
	for q in itens:
		if q.pouso == apoio and not q.quebrou and not q.corpo:
			_acordar(q, Vector3.ZERO)


func _retirar(p: Peca) -> void:
	if p.corpo:
		ativos.erase(p.corpo)
		_dormir(p.corpo)
	p.pouso = null
	descendo.erase(p)
	p.quebrou = true
	p.desenhar()
	_tirar_apoio(p.estrutura if p.estrutura else p.obstaculo)


func _acordar(p: Peca, impulso: Vector3) -> void:
	p.pouso = null
	if p.obstaculo and p.obstaculo.collision_layer != 0: _tirar_apoio(p.obstaculo)
	if p.corpo:
		ativos.erase(p.corpo)
		_dormir(p.corpo)
	if ativos.size() >= F.LIMITE:
		var velho: Movimento = ativos.pop_front()
		_acomodar(velho)
		_dormir(velho)
	if pessoas.is_empty():
		for n: Node in get_tree().root.find_children("*", "CharacterBody3D", true, false):
			if not n is Movimento: pessoas.append(n)
	descendo.erase(p)
	p.solta = true
	var corpo := Movimento.new()
	add_child(corpo)
	corpo.iniciar(p, impulso, pessoas)
	ativos.append(corpo)
	maximo = maxi(maximo, ativos.size())


func _lancar(p: Peca, dir: Vector3, forca := 1.) -> void:
	var v := clampf(1.65 / sqrt(float(p.ficha.peso)), .54, 2.45) * forca
	var atraso := 0.
	var alto: float = p.ficha.get("salto", .54)
	if p.banca >= 0 and not p.solta:
		var b := itens[p.banca]
		dir = b.pose.basis.z.normalized()
		dir.y = 0.
		var lateral := b.pose.basis.x.normalized()
		lateral.y = 0.
		var x := lateral.dot(p.pos() - to_local(jogador.global_position)) if jogador else 0.
		var lado := signf(x) if absf(x) > .04 else (-1. if p.id % 2 else 1.)
		dir = dir.rotated(Vector3.UP, lado * rng.randf_range(.52, .9) if absf(x) < .44 else rng.randf_range(-.09,.32) * lado)
		var saida: Dictionary = p.ficha.get("saida", {})
		var borda: Dictionary = itens[p.suporte].ficha.get("borda", {}) if p.suporte >= 0 else {}
		var velocidade: Vector2 = saida.get("velocidade", F.SAIDA.velocidade)
		var altura: Vector2 = borda.get("altura", saida.get("altura", F.SAIDA.altura))
		v = rng.randf_range(velocidade.x, velocidade.y)
		alto = rng.randf_range(altura.x, altura.y)
		atraso = borda.get("atraso", 0.)
		if saida.get("lateral", false): dir = lateral * lado
	_acordar(p, dir * v + Vector3.UP * alto)
	(p.corpo as Movimento).sair_em = atraso


# A pilha não precisa de corpos extras. Só ao perder uma base, projetar os
# vértices na malha real do suporte, incluindo a borda do prato e as outras
# camadas. O índice de triângulos é compartilhado por modelo.
func _folga(p: Peca, base: Peca, cima: Vector3) -> float:
	if not superficies.has(base.mesh):
		var malha := TriangleMesh.new()
		malha.create_from_faces(base.mesh.get_faces())
		superficies[base.mesh] = malha
	var superficie: TriangleMesh = superficies[base.mesh]
	var local := base.inicial.affine_inverse()
	var eixo := local.basis * cima
	var vertices: PackedVector3Array = p.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var pontos := (local * p.inicial) * vertices
	var folga := INF
	for v in pontos:
		var toque := superficie.intersect_segment(v + eixo, v - eixo)
		if not toque.is_empty():
			var contato: Vector3 = toque.position
			folga = minf(folga, (v - contato).dot(eixo) / eixo.length_squared())
	return folga


func _rever_apoios(banca: int) -> void:
	for p in itens:
		if p.banca != banca or p.bases.is_empty() or p.solta or p.quebrou: continue
		var faltam := 0
		for id in p.bases:
			if itens[id].solta or itens[id].quebrou: faltam += 1
		if faltam == 0: continue
		if p.ficha.get("ajusta_pilha", false):
			var cima := itens[banca].estrutura.basis.y
			var ate := _folga(p, itens[p.suporte], cima)
			# Peças inscritas de baixo para cima. Se a camada inferior
			# também cair, usar o seu destino, e não a posição no ar.
			for id in p.bases:
				var base := itens[id]
				if not base.solta and not base.quebrou:
					ate = minf(ate, base.desnivel + _folga(p, base, cima))
			if not is_finite(ate) or ate <= p.desnivel + .0001: continue
			p.desnivel = ate
		elif faltam != p.bases.size() or p.descida > 0.:
			continue
		if not descendo.has(p): descendo.append(p)


func _soltar_conteudo(p: Peca, dir: Vector3) -> void:
	for q in itens:
		if q.suporte == p.id and not q.solta and not q.quebrou:
			_lancar(q, dir.rotated(Vector3.UP, rng.randf_range(-1.3,1.3)))


func _derrubar(b: Peca, toque: Vector3, tudo: bool, corrida: bool) -> int:
	var proximos: Array[Peca] = []
	for p in itens:
		if p.banca != b.id or p.solta or p.quebrou: continue
		if not tudo and p.ficha.get("saida", {}).get("lateral", false): continue
		proximos.append(p)
	proximos.sort_custom(func(a: Peca, c: Peca) -> bool:
		return a.pos().distance_squared_to(toque) < c.pos().distance_squared_to(toque))
	if not tudo:
		proximos.resize(mini(proximos.size(), b.ficha.corrida if corrida else b.ficha.solta))
	for p in proximos:
		_lancar(p, b.pose.basis.z)
	return proximos.size()


func _assustar(p: Peca) -> void:
	if interior or intervalo > 0. or bancas.is_empty(): return
	var perto := p.banca >= 0
	for b in bancas:
		if p.pos().distance_squared_to(b.pos()) < 9.: perto = true
	if not perto: return
	intervalo = F.SUSTO
	if not aviso:
		aviso = Label3D.new()
		aviso.name = "SustoFeirante"
		aviso.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		aviso.pixel_size = .00135
		aviso.font_size = 42
		aviso.outline_size = 11
		aviso.modulate = Color("fff3d4")
		aviso.outline_modulate = Color("462822")
		add_child(aviso)
	aviso.text = F.FRASES[frase]
	frase = (frase + 1) % F.FRASES.size()
	aviso.position = (itens[p.banca].pos() if p.banca >= 0 else p.pos()) + Vector3.UP * 1.02
	aviso.show()


func atingir(p: Peca, dir: Vector3, toque: Vector3, corrida := false) -> void:
	if p.quebrou or p.resto or (corrida and not p.estrutura): return
	sujo = true
	if not corrida: p.golpes += 1
	var parte: bool = p.ficha.golpes > 0 and p.golpes >= int(p.ficha.golpes)
	if p.estrutura:
		_derrubar(p, toque, parte, corrida)
	if not parte and (p.estrutura or (p.ficha.get("treme", false) and not p.solta)):
		p.abalo = .32
		if not abalados.has(p): abalados.append(p)
	elif parte:
		abalados.erase(p)
		_soltar_conteudo(p, dir)
		_rebentar(p, dir)
	else:
		_soltar_conteudo(p, dir)
		_lancar(p, dir)
	if p.estrutura or p.banca >= 0: _rever_apoios(p.id if p.estrutura else p.banca)
	_assustar(p)


func _extra(tipo: String, pose: Transform3D, cor: Color, temporario: bool) -> Peca:
	var nome := "Extra_" + tipo
	var mesh := fragmentos.modelo(tipo)
	var p := itens[incluir(tipo, nome, mesh, pose, cor)]
	lotes.erase(nome)
	if not extras.has(nome):
		var no := MultiMeshInstance3D.new()
		no.name = nome
		var m := MultiMesh.new()
		m.transform_format = MultiMesh.TRANSFORM_3D
		m.use_colors = true
		m.mesh = mesh
		m.instance_count = 32
		m.visible_instance_count = 0
		no.multimesh = m
		no.visibility_range_end = 42.
		add_child(no)
		extras[nome] = no
	var mm: MultiMesh = extras[nome].multimesh
	p.indice = mm.visible_instance_count
	if p.indice == mm.instance_count:
		var dados := mm.buffer
		mm.instance_count *= 2
		dados.resize(dados.size() * 2)
		mm.buffer = dados
	p.lote = mm
	mm.visible_instance_count = p.indice + 1
	mm.set_instance_color(p.indice, cor.srgb_to_linear())
	p.desenhar()
	if temporario:
		p.resto = true
		p.vida = F.VIDA
		restos.append(p)
	return p


func _rebentar(p: Peca, dir: Vector3) -> void:
	_retirar(p)
	var resto: String = p.ficha.resto
	var n: int = p.ficha.pedacos
	var regra := F.ficha(resto)
	var escala: Vector2 = regra.get("escala", Vector2.ONE)
	var aduela: Dictionary = p.ficha.get("aduela", {})
	for i in n:
		var a := i * TAU / n + rng.randf_range(-.22, .22)
		var lado := dir.rotated(Vector3.UP, a)
		var t := Transform3D(Basis(Vector3.UP, a + .4), p.pos())
		var cor := p.cor
		if resto == "tabua":
			cor = Color(F.TONS.madeira[i % 3])
			t.basis = t.basis.scaled_local(Vector3(rng.randf_range(escala.x, escala.y), 1., 1.))
			if p.estrutura:
				t.origin += p.pose.basis.x * ((float(i) / n - .5) * 1.85)
		elif resto == "caco":
			t.basis = t.basis.scaled(Vector3.ONE * rng.randf_range(escala.x, escala.y))
		if not aduela.is_empty():
			# As tábuas já nascem na circunferência do barril, em pé.
			# A face de cada uma cai para fora, ao redor do próprio eixo.
			lado.y = 0.
			lado = lado.normalized()
			var medida: Vector2 = aduela.comprimento
			var tamanho := 2. * p.metade.y * rng.randf_range(medida.x, medida.y)
			var caixa := fragmentos.modelo(resto).get_aabb()
			t.basis = Basis(Vector3.UP, -lado, lado.cross(Vector3.UP))
			t.basis = t.basis.scaled_local(Vector3(tamanho / caixa.size.x, 1., 1.))
			t.origin += lado * p.metade.x * float(aduela.raio) - t.basis * caixa.get_center()
		else:
			t.origin += lado * .075
		var q := _extra(resto, t, cor, true)
		var v := lado * rng.randf_range(.67, 1.94) + Vector3.UP * rng.randf_range(.61, 1.95)
		_acordar(q, Vector3.DOWN * float(regra.queda) if regra.has("queda") else v)
		if not aduela.is_empty(): (q.corpo as Movimento).giro_aduela = aduela.giro
	var conteudo: Array = p.ficha.get("dentro", [])
	if interior: conteudo = p.ficha.get("forja", conteudo)
	for i in conteudo.size():
		var tipo: String = conteudo[i]
		var item := _extra(tipo, Transform3D(Basis.IDENTITY, p.pos()), Color(F.ficha(tipo).cor), false)
		_acordar(item, dir.rotated(Vector3.UP, TAU * i / conteudo.size()) * F.CONTEUDO.x + Vector3.UP * F.CONTEUDO.y)


func alvo(de: Vector3, dir: Vector3) -> Peca:
	var melhor: Peca
	var custo := INF
	var mao := de + Vector3.UP * .72
	for p in itens:
		if p.quebrou or p.resto or p.pos().distance_squared_to(mao) > 5.: continue
		var ponto := p.mais_perto(mao + dir * .24)
		var v := ponto - mao
		if v.y > .48 or v.y < -.85: continue
		v.y = 0.
		var frente := v.dot(dir)
		var lado := absf(v.cross(dir).y)
		if frente < -.04 or frente > F.ALCANCE or lado > .36: continue
		var valor := frente + lado * 1.4
		if p.banca >= 0 and not p.solta:
			# Encostado e de frente para uma peça, alcança a borda dela.
			# Um passo atrás ou fora desse alinhamento, o golpe vai no balcão.
			var b := itens[p.banca].estrutura
			var local := b.transform.affine_inverse() * de
			var centro := b.transform.affine_inverse() * p.pos()
			var mira := absf(local.x - centro.x) < .105 and local.z < .79 and local.z > .55
			valor += -.36 if mira and frente < .59 else .29
		if not p.estrutura and (p.solta or p.banca < 0): valor -= .10
		if valor < custo:
			melhor = p
			custo = valor
	return melhor


func _livre(p: Peca, aqui: Vector3, vizinhas: Array[Peca], pes: Array[Vector3]) -> bool:
	for pe in pes:
		if pe.y > aqui.y + p.altura() + .22 or pe.y + 1.3 < aqui.y - p.altura(): continue
		var d := pe - aqui
		d.y = 0.
		if d.length() < .34 + p.projecao(d.normalized()): return false
	for q in vizinhas:
		if p.sobrepoe(aqui, q): return false
	return true


# Só ao adormecer, inclusive no limite de 40. Testar as formas orientadas
# e varrer o caminho antes de deslocar a peça para a vaga livre mais próxima.
func _acomodar(c: Movimento) -> void:
	c.parar_no_chao(piso)
	var p := c.item
	var origem := c.position
	var vizinhas: Array[Peca] = []
	for q in itens:
		if q == p or q.quebrou or q.corpo or q.estrutura: continue
		if origem.distance_squared_to(q.pos()) < 6.25: vizinhas.append(q)
	var pes: Array[Vector3] = []
	for n: Node3D in pessoas:
		if not is_instance_valid(n) or not n.is_visible_in_tree(): continue
		var pe := to_local(n.global_position)
		if origem.distance_squared_to(pe) < 6.25: pes.append(pe)
	if _livre(p, origem, vizinhas, pes): return
	# Uma aduela pode tocar o pé durante a rotação. Na procura da vaga,
	# os pés já entram em _livre. Não travar a varredura na origem.
	if p.resto:
		for n in pessoas:
			if is_instance_valid(n): c.add_collision_exception_with(n)
	var inicial := c.global_transform.translated(global_basis * Vector3.UP * .10)
	var nivel: float = piso.call(origem.x, origem.z)
	for i in range(1, 15):
		var n := 8 + i * 2
		for k in n:
			var delta := Vector3.RIGHT.rotated(Vector3.UP, TAU * k / n + p.id) * (.085 * i)
			var fim := origem + delta
			delta.y = float(piso.call(fim.x, fim.z)) - nivel
			if not _livre(p, origem + delta, vizinhas, pes): continue
			if c.test_move(inicial, global_basis * delta, null, .001): continue
			c.position = origem + delta + Vector3.UP * .10
			c.parar_no_chao(piso)
			if _livre(p, c.position, vizinhas, pes): return
	c.position = origem
	c.parar_no_chao(piso)


# Os volumes originais da forja são sólidos. Na rua, peças encostadas ao
# balcão cedem ao corpo do menino sem formar uma segunda parede contra ele.
func _ceder() -> void:
	var pe := to_local(jogador.global_position)
	for p in cedem:
		if p.quebrou or p.corpo: continue
		var d := p.pos() - pe
		if d.y < -p.altura() or d.y > 1.2 + p.altura(): continue
		d.y = 0.
		var raio := (p.forma as CylinderShape3D).radius + .24
		if d.length_squared() >= raio * raio: continue
		var direcao := d.normalized() if d.length_squared() > .0001 else Vector3.RIGHT
		sujo = true
		_acordar(p, direcao * minf(jogador.velocidade_plana + .75, 2.4))


func _physics_process(dt: float) -> void:
	if not pronto or not is_visible_in_tree(): return
	if not solidos.is_empty() and is_instance_valid(jogador):
		_aproximar(to_local(jogador.global_position), F.ALCANCE)
	intervalo = maxf(0., intervalo - dt)
	if aviso and aviso.visible and intervalo < F.SUSTO - 1.7: aviso.hide()
	if is_instance_valid(jogador) and (entrada.ocupado() or jogador.velocidade_plana > .01 or Input.is_action_just_pressed(&"bater")):
		entrada.passo(self, jogador, dt)
	if not cedem.is_empty() and is_instance_valid(jogador) and jogador.velocidade_plana > .01 and entrada.livre(self, jogador):
		_ceder()
	if not sujo: return
	for i in range(descendo.size() - 1, -1, -1):
		var p := descendo[i]
		p.descida += dt
		var queda := minf(p.desnivel, 6. * p.descida * p.descida)
		p.pose.origin = p.inicial.origin - itens[p.banca].estrutura.basis.y * queda
		p.desenhar()
		if queda >= p.desnivel: descendo.remove_at(i)
	for i in range(abalados.size() - 1, -1, -1):
		var p := abalados[i]
		p.tremer(dt)
		if p.abalo <= 0.: abalados.remove_at(i)
	for i in range(ativos.size() - 1, -1, -1):
		var c := ativos[i]
		if not solidos.is_empty():
			_aproximar(c.position, c.item.metade.length() + c.velocity.length() * dt)
		if c.avancar(dt, piso):
			_acomodar(c)
			ativos.remove_at(i)
			_dormir(c)
	for i in range(restos.size() - 1, -1, -1):
		var p := restos[i]
		p.vida -= dt
		if p.vida <= 0.:
			restos.remove_at(i)
			_retirar(p)
		elif p.vida <= F.SUMIR:
			p.desenhar(p.vida / F.SUMIR)
