extends SceneTree
## --headless --fixed-fps 60 --path . --script res://tests/test_loose_items.gd
const Soltos := preload("res://world/loose_items/loose_items.gd")
const Peca := preload("res://world/loose_items/piece.gd")
var d: Node3D
var cidade: Node3D
var s: Soltos
var j: Jogador
var falhas := 0
var contas := 0
var afundou := 0
var amostras := 0
var camadas := 0
var pico := 0


func _initialize() -> void:
	executar.call_deferred()


func ver(ok: bool, texto: String) -> void:
	contas += 1
	if not ok:
		falhas += 1
		print("FALHA ", texto)


func quadros(n: int) -> void:
	for i in n: await physics_frame


func amostrar() -> void:
	if not s or not s.sujo: return
	pico = maxi(pico, s.ativos.size())
	for c in s.ativos:
		if c.collision_layer != 0: camadas += 1
		var p := c.item
		var h: float = s.piso.call(c.position.x, c.position.z)
		if c.position.y - p.altura() < h - .007 or not c.position.is_finite():
			afundou += 1
			if afundou < 4: print("sob piso ", p.nome, " ", c.position, " altura ", p.altura(), " chao ", h)
		amostras += 1


func primeiro(tipo: String, modelo := "") -> Peca:
	for p in s.itens:
		if p.tipo == tipo and (modelo == "" or p.modelo == modelo): return p
	return null


func bater(p: Peca) -> void:
	s.atingir(p, Vector3.RIGHT, p.pos())


func conferir_pecas() -> void:
	var nomes := {}
	var formas := {}
	var completo := true
	for p in s.itens:
		nomes[p.nome] = true
		formas[p.forma] = true
		if not p.mesh or (not p.lote and not p.estrutura) or p.corpo: completo = false
	ver(completo and nomes.size() == s.iniciais and formas.size() == s.iniciais, "modelo, nome, lote e colisão próprios")
	ver(s.ativos.is_empty(), "sem simulação no início")
	print("instancias ", nomes.size(), " volumes ", formas.size(), " ativas ", s.ativos.size())


func posicionar(b: Peca, x: float, z: float) -> void:
	var dir := -b.estrutura.global_basis.z
	d.poe(b.estrutura.to_global(Vector3(x,.045,z)), atan2(dir.x, dir.z))
	j.corpo.rotation.y = j.angulo_frente
	# O atalho dev deixa a câmera olhando no sentido oposto ao menino.
	d.vila.camera._guinada = j.angulo_frente
	d.vila.camera.teletransportar()
	await quadros(12)


func comandos() -> bool:
	var acoes := InputMap.action_get_events(&"bater")
	ver(acoes.any(func(e): return e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT), "clique")
	ver(acoes.any(func(e): return e is InputEventJoypadButton and e.button_index == JOY_BUTTON_X), "controle X")
	ver(not acoes.any(func(e): return e is InputEventKey and e.physical_keycode == KEY_F), "F ocupado")
	ver(InputMap.action_get_events(&"agir").size() >= 3, "agir preservado")
	var b := primeiro("banca", "fruta")
	await posicionar(b, .14, .845)
	d.aberto = true
	Input.action_press("bater")
	await quadros(2)
	Input.action_release("bater")
	d.aberto = false
	await quadros(16)
	ver(b.golpes == 0, "menu não bate")
	var e := InputEventJoypadButton.new()
	e.button_index = JOY_BUTTON_X
	e.pressed = true
	Input.parse_input_event(e)
	await quadros(2)
	var solta := e.duplicate() as InputEventJoypadButton
	solta.pressed = false
	Input.parse_input_event(solta)
	await quadros(15)
	ver(b.golpes == 1, "X chega ao balcão")
	print("X golpe ", b.golpes, " animacao ",j.get_node("Animador").clipe_atual)
	s.arrumar()
	await posicionar(b, .1, 2.45)
	Input.action_press("mover_frente")
	Input.action_press("correr")
	await quadros(38)
	Input.action_release("mover_frente")
	Input.action_release("correr")
	var caiu := s.itens.filter(func(p): return p.solta).size()
	print("corrida ", caiu, " impacto em ", b.estrutura.to_local(j.global_position))
	ver(caiu == 2 and b.golpes == 0 and s.itens.any(func(q):return q.banca == b.id and q.solta), "uma corrida não equivale a golpe")
	s.arrumar()
	var padaria := primeiro("banca", "pao")
	await posicionar(padaria, .0, .745)
	var clique := InputEventMouseButton.new()
	clique.button_index = MOUSE_BUTTON_LEFT
	clique.pressed = true
	Input.parse_input_event(clique)
	await quadros(2)
	var saiu := clique.duplicate() as InputEventMouseButton
	saiu.pressed = false
	Input.parse_input_event(saiu)
	await quadros(16)
	ver(s.itens.any(func(q): return q.tipo == "prato" and q.quebrou), "clique alcança o prato do meio")
	s.arrumar()
	return true


func pressionar(acao: String, n: int) -> void:
	Input.action_press(acao)
	await quadros(n)
	Input.action_release(acao)


func apoio() -> bool:
	var b := primeiro("banca", "fruta")
	var frutas := s.itens.filter(func(p): return p.tipo == "fruta" and p.banca == b.id)
	var alvo := b.estrutura.transform * Vector3(.10,.35,.447935)
	for real in [false, true]:
		for i in 3:
			if real:
				await posicionar(b, .1, 2.45)
				Input.action_press("correr")
				await pressionar("mover_frente", 38)
				Input.action_release("correr")
			else:
				s.atingir(b, Vector3.LEFT, alvo, true)
			await quadros(18)
			ver(frutas.filter(func(p): return p.solta).size() == 2 * (i+1), "duas por corrida")
		var meio := frutas.slice(12,24)
		var removidas := []
		for i in 12:
			if meio[i].solta: removidas.append(i)
		var baixou := []
		for i in range(8,12):
			var fruta: Peca = meio[i]
			if fruta.solta or not meio[i-8].solta or not meio[i-4].solta: continue
			var delta := b.estrutura.basis.inverse() * (fruta.inicial.origin - fruta.pose.origin)
			if delta.is_equal_approx(Vector3(0,.1005,0)) or delta.distance_to(Vector3(0,.1005,0)) < .0001: baixou.append(i)
		print("apoio ", "comando" if real else "imposto", " fora ", removidas, " desceram 10,05 cm ", baixou)
		ver(not b.quebrou and b.golpes == 0, "corridas sem danificar banca")
		if not real:
			ver(removidas == [2,3,4,5,6,7] and baixou == [10,11], "reprodução exata do contato imposto")
		else:
			var apoiadas := 0
			for i in range(8,12):
				if meio[i].solta: continue
				var alto := b.estrutura.to_local(s.to_global(meio[i].pos())).y
				var base := b.estrutura.to_local(s.to_global(meio[i-8].inicial.origin)).y
				if absf(alto - base) < .001:
					apoiadas += 1
					continue
				for k in [i-8,i-4]:
					if not meio[k].solta and meio[i].pos().distance_to(meio[k].pos()) < .117:
						apoiadas += 1
						break
			print("comando superiores apoiadas ", apoiadas, " de ", meio.slice(8).filter(func(p):return not p.solta).size())
			ver(removidas.size() == 6 and apoiadas > 0 and apoiadas == meio.slice(8).filter(func(p):return not p.solta).size(), "apoio observado após corrida")
		s.arrumar()
		ver(frutas.all(func(p): return p.pose == p.inicial and not p.solta), "pilha reposta")
	return true


# Prova independente do separador. Projetar a caixa da malha no piso
# e recortar cada par de polígonos, incluindo a extremidade lascada.
func contorno(p: Peca) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 8:
		var v := p.pose * p.mesh.get_aabb().get_endpoint(i)
		pts.append(Vector2(v.x,v.z))
	var hull := Geometry2D.convex_hull(pts)
	hull.resize(hull.size()-1)
	return hull


func conferir_restos(tipo: String, quantidade: int) -> void:
	var polys := []
	var cruzam := 0
	var pe := s.to_local(j.global_position)
	var xz := Vector2(pe.x, pe.z)
	var folga := INF
	for p in s.restos:
		if p.tipo != tipo: continue
		var pol := contorno(p)
		for outro in polys:
			if not Geometry2D.intersect_polygons(pol, outro).is_empty(): cruzam += 1
		polys.append(pol)
		if Geometry2D.is_point_in_polygon(xz, pol): folga = -.24
		for i in pol.size():
			var pt := Geometry2D.get_closest_point_to_segment(xz, pol[i], pol[(i+1)%pol.size()])
			folga = minf(folga, xz.distance_to(pt) - .24)
	print(tipo, " em repouso ", polys.size(), " cruzamentos ", cruzam, " folga da capsula ", folga)
	ver(polys.size() == quantidade and s.restos.all(func(p): return not p.corpo), "repouso " + tipo)
	ver(cruzam == 0 and folga > .0, "contatos " + tipo)


func contatos() -> bool:
	var b := primeiro("banca", "peixe")
	await posicionar(b, .73, 1.34)
	var barril := primeiro("barril")
	for i in 2:
		await pressionar("bater", 2)
		await quadros(36)
	ver(barril.quebrou, "dois golpes no barril da feira")
	await quadros(156)
	conferir_restos("tabua", 7)
	var inteiras := s.itens.filter(func(p):return p.id >= s.iniciais and p.tipo == "fruta")
	ver(inteiras.size() == 3 and inteiras.all(func(p):return p.solta and not p.quebrou and not p.corpo), "três frutas saíram do barril")
	s.arrumar()
	# O primeiro ensaio isolado não captou uma aduela virada para a bota.
	# Variar a dispersão mantendo a posição da foto e a sequência de ações.
	var estado := s.rng.state
	for i in 12:
		s.rng.seed = 306 + i
		for k in 2:
			await pressionar("bater", 2)
			await quadros(36)
		await quadros(122)
		ver(barril.quebrou, "dispersão do barril %d" % i)
		conferir_restos("tabua", 7)
		s.arrumar()
	s.rng.state = estado
	var padaria := primeiro("banca", "pao")
	await posicionar(padaria, .0, .745)
	var saco := primeiro("saco", "saco_dfb048b89260")
	var de := s.to_local(j.global_position)
	var raio := Vector2(de.x - saco.pos().x, de.z - saco.pos().z).length()
	print("saco aberto distancia ", raio, " folga ", raio - .24 - .2294)
	ver(raio > .24 + .2294, "saco afastado")
	await pressionar("bater", 2)
	await quadros(180)
	conferir_restos("caco", 8)
	var inicio := saco.pos()
	await caminhar(-padaria.estrutura.global_basis.x, 12)
	await quadros(84)
	print("saco ao encostar ", saco.pos().distance_to(inicio))
	ver(saco.solta and saco.pos().distance_to(inicio) > .09 and not saco.quebrou, "saco cede ao menino")
	s.arrumar()
	return true


func varrer(delta: Vector3) -> Object:
	var choque := KinematicCollision3D.new()
	var de := j.global_transform.translated(Vector3.UP * .02)
	if j.test_move(de, s.global_basis * delta, choque): return choque.get_collider()
	return null


# A câmera acompanha a inversão do menino. Corrigir o analógico a cada
# quadro mantém a direção no mundo sem mudar a câmera ou mover a cápsula.
func caminhar(rumo: Vector3, n: int) -> void:
	var acoes := ["mover_frente","mover_tras","mover_direita","mover_esquerda"]
	for i in n:
		var frente := j._entrada_para_mundo(Vector2.UP).dot(rumo)
		var lado := j._entrada_para_mundo(Vector2.RIGHT).dot(rumo)
		var forcas := [frente,-frente,lado,-lado]
		for k in 4:
			if forcas[k] > .01: Input.action_press(acoes[k],forcas[k])
			else: Input.action_release(acoes[k])
		await physics_frame
	for a in acoes: Input.action_release(a)


func barris() -> void:
	var lista := s.itens.filter(func(p): return p.tipo == "barril")
	ver(lista.size() == 4, "quatro barris")
	var sala := s.get_parent() as Node3D
	for tonel: Peca in lista:
		var base := tonel.inicial.origin
		d.poe(s.to_global(base + Vector3(.98,.03,0)), -PI * .5)
		j.corpo.rotation.y = j.angulo_frente
		d.vila.camera._guinada = j.angulo_frente
		d.vila.camera.teletransportar()
		await quadros(8)
		var antes := varrer(Vector3.LEFT * 1.15)
		ver(antes != null and antes == tonel.obstaculo, "cilindro original " + tonel.nome)
		await pressionar("mover_frente", 26)
		var parou := s.to_local(j.global_position).x - base.x
		ver(parou > .46 and parou < .57, "barra caminhada " + tonel.nome)
		await pressionar("bater", 2)
		await quadros(34)
		ver(tonel.golpes == 1 and varrer(Vector3.LEFT * .5) == tonel.obstaculo, "resiste ao primeiro " + tonel.nome)
		await pressionar("bater", 2)
		await quadros(26)
		ver(tonel.quebrou and not varrer(Vector3.LEFT * .75), "liberou passagem " + tonel.nome)
		await pressionar("mover_frente", 22)
		var passou := s.to_local(j.global_position).x - base.x
		await caminhar(Vector3.RIGHT, 38)
		await quadros(8)
		var saiu := s.to_local(j.global_position).x - base.x
		print("retorno local ", s.to_local(j.global_position) - base, " mico ", s.to_local(d.vila.mico.global_position)-base)
		ver(passou < -.06 and saiu > .62, "atravessou e recuou " + tonel.nome)
		sala.hide()
		await quadros(2)
		sala.show()
		await quadros(3)
		var voltou := varrer(Vector3.LEFT * (saiu + .1))
		ver(not tonel.quebrou and voltou != null and voltou == tonel.obstaculo, "contato na volta " + tonel.nome)
		print(tonel.nome, " parou ", parou, " passou ", passou, " saiu ", saiu, " voltou ", voltou == tonel.obstaculo)


func feira() -> bool:
	var b := primeiro("banca", "fruta")
	var alvo := b.estrutura.transform * Vector3(.4,.8,.42)
	s.atingir(b, Vector3.LEFT, alvo)
	var vizinhos := s.itens.filter(func(p): return p.banca == b.id and p.tipo == "fruta")
	vizinhos.sort_custom(func(a, c): return a.pos().distance_squared_to(alvo) < c.pos().distance_squared_to(alvo))
	ver(vizinhos.size() == 36 and vizinhos.slice(0,5).all(func(p):return p.solta) and not vizinhos[5].solta, "cinco frutas mais perto")
	ver(b.abalo > 0. and not b.quebrou, "treme e resiste")
	var fruta: Peca = vizinhos[0]
	await quadros(180)
	var h: float = s.piso.call(fruta.pos().x, fruta.pos().z)
	ver(absf(fruta.pos().y - h - fruta.altura()) < .02 and fruta.corpo == null, "rolou e ficou no piso")
	ver(not fruta.pose.basis.is_equal_approx(fruta.inicial.basis), "fruta girou")
	var frase := s.frase
	bater(b)
	ver(not b.quebrou and b.golpes == 2, "segundo golpe")
	bater(b)
	ver(b.quebrou and b.estrutura.collision_layer == 0 and not b.painel.visible, "banca partida no terceiro")
	ver(vizinhos.all(func(p):return p.solta), "sem fruta suspensa")
	ver(s.restos.size() == 9 and s.restos[0].tipo == "tabua", "tábuas da banca")
	ver(s.frase == frase, "sem repetir susto")
	await quadros(1100)
	ver(not s.restos.is_empty() and s.restos[0].vida < 3., "sumindo aos 18 s")
	await quadros(120)
	ver(s.restos.is_empty() and not fruta.quebrou and fruta.solta, "somem só os pedaços")
	ver(s.ativos.is_empty(), "todos dormem")
	bater(fruta)
	ver(not fruta.quebrou and s.frase != frase, "primeiro golpe na fruta e segundo susto após 20 s")
	bater(fruta)
	ver(fruta.quebrou and s.restos.size() == 1 and s.restos[0].tipo == "polpa", "segundo amassa")
	await d.ir(0)
	await d.ir(4)
	await quadros(5)
	ver(not b.quebrou and b.estrutura.collision_layer == 1 and b.painel.visible and s.itens.size() == s.iniciais and fruta.pose == fruta.inicial and s.ativos.is_empty(), "sair e voltar à cidade")
	return true


func materiais() -> bool:
	for tipo in ["prato", "vaso", "pote"]:
		var p := primeiro(tipo)
		bater(p)
		ver(p.quebrou and s.restos.size() >= 6 and s.restos[0].tipo == "caco", "estilhaçou " + tipo)
		s.arrumar()
	for tipo in ["caixote", "barril", "banco"]:
		var p := primeiro(tipo)
		bater(p)
		ver(not p.quebrou and p.golpes == 1, "resistiu " + tipo)
		bater(p)
		ver(p.quebrou and s.restos[0].tipo == "tabua", "partiu " + tipo)
		if tipo == "caixote":
			ver(s.itens.any(func(q):return q.suporte == p.id and q.solta), "caixote soltou conteúdo")
		if tipo == "barril":
			ver(s.itens.size() == s.iniciais + 10 and s.itens.back().mesh.get_surface_count() == 1, "sete tábuas e três frutas")
		s.arrumar()
	var peixe := primeiro("peixe")
	var pao := primeiro("pao")
	var saco := primeiro("saco", "saco_fechadoc49f6c")
	var corda := primeiro("corda")
	var cesto := primeiro("cesto")
	var rolo: Peca
	for q in s.itens:
		if q.tipo == "rolo" and absf(q.pose.basis.y.normalized().y) > .9: rolo = q
	var legume := primeiro("legume")
	var grupo: Array[Peca] = [peixe,pao,saco,corda,rolo,cesto,legume]
	for p in grupo: bater(p)
	var quique := 0.
	var subiu := 0.
	var tocou := false
	var deslizou := 0.
	var inicio := Vector3.ZERO
	for i in 300:
		await physics_frame
		if pao.corpo:
			var h: float = pao.pos().y - s.piso.call(pao.pos().x, pao.pos().z) - pao.altura()
			if pao.corpo.apoio and h < .06:
				tocou = true
				quique = maxf(quique, pao.corpo.velocity.y)
			if tocou: subiu = maxf(subiu,h)
		if peixe.corpo and peixe.corpo.apoio and inicio == Vector3.ZERO: inicio = peixe.pos()
		if inicio != Vector3.ZERO: deslizou = maxf(deslizou, inicio.distance_to(peixe.pos()))
	for p in grupo:
		var distancia := p.pos().distance_to(p.inicial * p.centro)
		print(p.tipo," deslocamento ", distancia, " eixo vertical ", p.pose.basis.y.normalized().y)
		ver(p.solta and not p.quebrou and distancia > .07 and not p.corpo, p.tipo + " deslocou, parou e ficou inteiro")
		if p in [saco, rolo, cesto]:
			ver(absf(p.pose.basis.y.normalized().y) < .24, p.tipo + " tombou")
		if p == corda: ver(p.pose.basis.is_equal_approx(p.inicial.basis), "corda deslizou sem tombar")
	print("pao apos o contato velocidade vertical ", quique, " altura ",subiu," peixe deslizou ", deslizou)
	ver(deslizou > .45 and peixe.pos().distance_to(peixe.inicial * peixe.centro) > pao.pos().distance_to(pao.inicial * pao.centro), "peixe desliza mais")
	ver(tocou and quique > .05 and quique < 1. and subiu > .002 and subiu < .065, "pão quica pouco no piso")
	ver(legume.golpes == 1 and not legume.pose.basis.is_equal_approx(legume.inicial.basis), "legume rolou")
	grupo.erase(legume)
	var finais := {}
	for p in grupo: finais[p.id] = p.pose
	bater(legume)
	var prato := primeiro("prato")
	bater(prato)
	ver(legume.quebrou and s.restos.filter(func(p):return p.tipo == "polpa").size() == 1, "legume amassou")
	var restos := s.restos.duplicate()
	await quadros(1100)
	ver(restos.size() == 9 and restos.all(func(p):return p.vida > 0. and p.vida < 3. and not p.quebrou), "polpa e cacos encolhem")
	await quadros(120)
	ver(s.restos.is_empty() and restos.all(func(p):return p.quebrou and not p.corpo), "polpa e cacos somem")
	for p in grupo: ver(p.pose == finais[p.id] and not p.quebrou, p.tipo + " permaneceu")
	await d.ir(0)
	await d.ir(4)
	await quadros(6)
	grupo.append_array([legume, prato])
	for p in grupo: ver(p.pose == p.inicial and not p.solta and not p.quebrou, p.tipo + " voltou")
	return true


func aleatorio() -> bool:
	var r := RandomNumberGenerator.new()
	var amostras_antes := amostras
	var abaixo_antes := afundou
	r.seed = 271226
	var feitos := 0
	var preso := 0
	var tentativas := 0
	var erro_alvo := 0
	while feitos < 200 and tentativas < 280:
		tentativas += 1
		if feitos % 15 == 0: s.arrumar()
		var fila := s.bancas.filter(func(q):return not q.quebrou)
		var b: Peca = fila[r.randi_range(0,fila.size()-1)]
		await posicionar(b, r.randf_range(-.86,.86), r.randf_range(.83,1.04))
		var dir := cidade.global_basis.inverse() * j.direcao_frente()
		var p := s.alvo(cidade.to_local(j.global_position), dir)
		if not p: continue
		var n := p.golpes
		Input.action_press("bater")
		await quadros(2)
		Input.action_release("bater")
		await quadros(14)
		if p.golpes <= n:
			erro_alvo += 1
		else:
			feitos += 1
		var inicio := j.global_position
		Input.action_press("mover_tras")
		await quadros(12)
		Input.action_release("mover_tras")
		await quadros(6)
		if inicio.distance_to(j.global_position) < .13 or not j.global_position.is_finite():
			preso += 1
			print("recuo curto ", p.nome, " de ", inicio, " até ", j.global_position, " colisões ", j.get_slide_collision_count())
		if erro_alvo > 12: break
	print("ALEATORIO golpes ", feitos, " tentativas ", tentativas, " alvos movidos ", erro_alvo, " preso ", preso, " sob piso ",afundou - abaixo_antes," amostras ",amostras - amostras_antes," pico ",pico)
	ver(feitos == 200 and preso == 0 and afundou == 0 and amostras > 200 and camadas == 0, "200 golpes, chão e saída do menino")
	ver(pico <= 40 and s.maximo == 40, "40 corpos")
	s.arrumar()
	return true


func forja() -> bool:
	var sala := ForjaMestre.new()
	sala.position = Vector3(-64,60,1000)
	d.add_child(sala)
	await quadros(3)
	cidade.hide()
	s = sala.get_node("Soltos")
	conferir_pecas()
	await barris()
	ver(not s.itens.any(func(p):return p.tipo == "caixote"), "rota do mico intocada")
	var martelo := primeiro("ferro", "martelo_1")
	var pos := martelo.pos()
	for i in 4: bater(martelo)
	await quadros(38)
	ver(not martelo.quebrou and martelo.pos().distance_to(pos) > .035, "martelo só é empurrado")
	var carvao := primeiro("carvao")
	var inicio := carvao.pos()
	bater(carvao)
	await quadros(96)
	var fim := carvao.pos()
	print("carvao deslocamento ", inicio.distance_to(fim))
	ver(carvao.solta and not carvao.quebrou and fim.distance_to(inicio) > .05 and not carvao.corpo, "carvão foi empurrado e parou inteiro")
	var tonel := primeiro("barril")
	bater(tonel)
	bater(tonel)
	var carga := s.itens.filter(func(p):return p.id >= s.iniciais and p.tipo == "carvao")
	ver(tonel.quebrou and carga.size() == 3, "barril da ferraria soltou três carvões")
	bater(primeiro("vaso"))
	var cesto := primeiro("cesto")
	bater(cesto)
	await quadros(210)
	ver(cesto.solta and absf(cesto.pose.basis.y.normalized().y) < .24 and s.itens.filter(func(p):return p.suporte == cesto.id and p.solta).size() == 30, "cesto tombou e liberou trinta carvões")
	ver(s.ativos.is_empty() and not s.aviso, "silêncio na ferraria e repouso")
	await quadros(1020)
	ver(s.restos.is_empty() and fim.is_equal_approx(carvao.pos()) and carga.all(func(p):return not p.quebrou and p.solta and not p.corpo), "carvões permaneceram e restos sumiram")
	sala.hide()
	sala.show()
	ver(not tonel.quebrou and s.itens.size() == s.iniciais and not carvao.solta and carvao.pos().is_equal_approx(inicio) and not cesto.solta and martelo.pos().is_equal_approx(pos), "reposição da ferraria")
	return true


func altura_chao(p: Peca) -> float:
	var a := p.pos()
	return a.y - float(s.piso.call(a.x, a.z))


func padaria() -> bool:
	var b := primeiro("banca", "pao")
	s.rng.seed = 306
	await posicionar(b, .0, .745)
	await pressionar("bater", 2)
	await quadros(190)
	var cacos := s.restos.filter(func(p):return p.tipo == "caco")
	var altos := cacos.filter(func(p):return altura_chao(p) > .6)
	var alturas := {}
	var relogios := {}
	for p: Peca in cacos:
		alturas[p.id] = altura_chao(p)
		relogios[p.id] = p.vida
	ver(cacos.size() == 8 and altos.size() >= 2 and s.ativos.is_empty(), "cacos em repouso sobre a padaria")
	print("padaria parados no tampo ", altos.size(), " de ", cacos.size())
	var inicio := Engine.get_physics_frames()
	for i in 3:
		s.atingir(b, Vector3.LEFT, b.estrutura.transform * Vector3(.0,.72,.44))
		if i < 2:
			await quadros(36)
			ver(not b.quebrou and altos.all(func(p):return not p.corpo and absf(altura_chao(p) - alturas[p.id]) < .001), "tampo sustenta até o golpe 3")
	ver(b.quebrou and b.golpes == 3 and altos.all(func(p):return p.corpo != null), "reacordou os mesmos cacos")
	await quadros(160)
	var decorrido := (Engine.get_physics_frames() - inicio) / 60.
	for p: Peca in cacos:
		var fim := altura_chao(p)
		print("padaria ", p.nome, " antes ", alturas[p.id], " depois ", fim, " vida ", relogios[p.id], " -> ", p.vida)
		ver(not p.corpo and not p.quebrou and absf(fim - p.altura()) < .035, "caco no chão " + p.nome)
		ver(absf(relogios[p.id] - decorrido - p.vida) < .02, "prazo original " + p.nome)
	ver(s.maximo <= 40 and s.ativos.is_empty(), "limite e repouso após padaria")
	await quadros(1190 - 192 - (Engine.get_physics_frames() - inicio))
	ver(cacos.all(func(p):return p.vida > 0. and p.vida < .5 and not p.quebrou), "cacos ainda presentes antes de 20 s")
	await quadros(36)
	ver(cacos.all(func(p):return p.quebrou) and s.restos.any(func(p):return p.tipo == "tabua" and not p.quebrou), "cacos somem aos 20 s antes das tábuas")
	s.arrumar()
	return true


# Sonda independente. A partir de cada vértice do peixe, medir a altura
# sobre o triângulo mais alto do prato na mesma coordenada horizontal.
func vao_prato(p: Peca, prato: Peca) -> float:
	var pontos: PackedVector3Array = p.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var no_prato := prato.pose.affine_inverse() * p.pose
	var faces := prato.mesh.get_faces()
	var minimo := INF
	for ponto in pontos:
		var v := no_prato * ponto
		if v.y - prato.mesh.get_aabb().end.y >= minimo: continue
		var de := Vector3(v.x, 1., v.z)
		for k in range(0, faces.size(), 3):
			var encontro: Variant = Geometry3D.ray_intersects_triangle(de, Vector3.DOWN, faces[k], faces[k+1], faces[k+2])
			if encontro != null:
				minimo = minf(minimo, v.y - encontro.y)
	return minimo * prato.pose.basis.y.length()


func peixaria() -> bool:
	var b := primeiro("banca", "peixe")
	await posicionar(b, .66, 1.37)
	var pratos := s.itens.filter(func(p):return p.banca == b.id and p.tipo == "prato")
	for prato: Peca in pratos:
		var lado := b.estrutura.transform.affine_inverse() * prato.pos()
		if lado.x < .5: continue
		var peixes := s.itens.filter(func(p):return p.suporte == prato.id and p.tipo == "peixe")
		ver(peixes.size() == 7, "sete peixes no prato da direita")
		var vaos := {}
		for k in [4,6]: vaos[k] = vao_prato(peixes[k], prato)
		s.atingir(b, Vector3.LEFT, b.estrutura.transform * Vector3(.66,.78,.52))
		await quadros(90)
		var sairam := []
		for k in 7:
			if peixes[k].solta: sairam.append(k)
		print("peixaria direita sairam ", sairam, " golpes ", b.golpes, " banca inteira ", not b.quebrou)
		ver(sairam == [0,1,2,3,5] and b.golpes == 1 and not b.quebrou and not prato.solta, "golpe imposto da peixaria")
		for k in [4,6]:
			var p: Peca = peixes[k]
			var vao := vao_prato(p, prato)
			var queda := b.estrutura.basis.y.dot(p.inicial.origin - p.pose.origin)
			print("peixaria indice ", k, " ", p.nome, " vao antes ", vaos[k], " depois ", vao, " descida ", queda)
			ver(vaos[k] > .062 and absf(vao) < .001 and queda > .062 and not p.solta and not p.corpo, "peixe apoiado no prato " + p.nome)
		s.arrumar()
		ver(peixes.all(func(p):return not p.solta and p.pose == p.inicial), "pilha de peixes reposta")
		return true
	return false


# Distância entre o eixo real da cápsula e o eixo local do vaso na ladeira.
# O raio do bojo vem do desenho, independentemente do colisor cadastrado.
func folga_vaso(p: Peca, capsula: CollisionShape3D) -> float:
	var forma := capsula.shape as CapsuleShape3D
	var metade := capsula.global_basis.y * (forma.height * .5 - forma.radius)
	var a := capsula.global_position
	var t := s.global_transform * p.inicial
	var caixa := p.mesh.get_aabb()
	var pontos := Geometry3D.get_closest_points_between_segments(
		a - metade, a + metade, t * (Vector3.UP * caixa.position.y), t * (Vector3.UP * caixa.end.y))
	var raio := maxf(caixa.size.x, caixa.size.z) * .5 * t.basis.x.length()
	return pontos[0].distance_to(pontos[1]) - forma.radius - raio


func louca() -> bool:
	var banca := primeiro("banca", "loica")
	var b := banca.estrutura
	var capsula: CollisionShape3D
	for filho in j.get_children():
		if filho is CollisionShape3D and filho.shape is CapsuleShape3D: capsula = filho
	if not capsula: return false
	var vasos := s.itens.filter(func(p):return p.tipo == "vaso" and p.banca < 0)
	ver(vasos.size() == 2, "dois vasos de chão")
	for p: Peca in vasos:
		var local := b.to_local(s.to_global(p.inicial.origin))
		var grande := local.x < 0.
		var x := -.76 if grande else .94
		ver(absf(local.x - x) < .001, "posição do vaso " + p.nome)
		for volta in 2:
			await posicionar(banca, x, 1.55)
			var inicio := b.to_local(j.global_position)
			var alvo := varrer(-b.basis.z * .97)
			var contato := false
			var minimo := INF
			Input.action_press("mover_frente")
			for i in 22:
				await physics_frame
				minimo = minf(minimo, folga_vaso(p, capsula))
				for k in j.get_slide_collision_count():
					if p.obstaculo and j.get_slide_collision(k).get_collider() == p.obstaculo: contato = true
			Input.action_release("mover_frente")
			await quadros(6)
			var fim := b.to_local(j.global_position)
			print("louca ",p.nome," volta ",volta," inicio ",inicio," parou ",fim," distancia ao eixo ",Vector2(fim.x-local.x,fim.z-local.z).length()," folga minima ",minimo," contato ",contato," alvo ",alvo.name if alvo else "-")
			ver(alvo != null and alvo == p.obstaculo and contato, "contato direto " + p.nome)
			ver(minimo >= -.002 and fim.z < inicio.z - .16 and fim.z > local.z + .36, "cápsula fora do bojo " + p.nome)
			ver(p.pose == p.inicial and not p.quebrou and p.golpes == 0 and not p.corpo, "vaso parado e inteiro")
			if volta == 1: break
			await pressionar("bater", 2)
			await quadros(31)
			ver(p.quebrou and p.golpes == 1 and banca.golpes == 0 and s.restos.size() == 8, "um golpe quebra só o vaso " + p.nome)
			var livre := varrer(-b.basis.z * .30) == null
			await caminhar(-b.global_basis.z, 22)
			var passou := b.to_local(j.global_position)
			await caminhar(b.global_basis.z, 38)
			await quadros(6)
			var saiu := b.to_local(j.global_position)
			print("louca ", p.nome, " golpes ",p.golpes," cacos ",s.restos.size()," livre ",livre," passou ",passou," recuou ",saiu)
			ver(livre and passou.z < .88 and absf(passou.x - x) < .14 and saiu.z > 1.32, "passagem e recuo " + p.nome)
			await d.ir(0)
			await d.ir(4)
			await quadros(6)
			ver(s.restos.is_empty() and s.ativos.is_empty() and p.pose == p.inicial and not p.quebrou, "vaso reposto ao voltar")
			ver(not p.obstaculo and p.lote != null, "fora de alcance só o lote e a forma " + p.nome)
		# O apoio já materializado não pode desaparecer ao se afastar.
		var apoio_inicial := p.obstaculo
		await caminhar(b.global_basis.z, 42)
		ver(apoio_inicial != null and p.obstaculo == apoio_inicial and p.obstaculo.collision_layer == 1, "apoio mantido " + p.nome)
	return true


func executar() -> void:
	d = load("res://world/dev.tscn").instantiate()
	root.add_child(d)
	await quadros(16)
	await d.ir(4)
	await quadros(10)
	cidade = d.zonas[&"cidade"]
	s = cidade.get_node("Soltos")
	s.rng.seed = 491
	j = d.vila.menino
	conferir_pecas()
	physics_frame.connect(amostrar)
	for teste in ["comandos","apoio","contatos","feira","materiais","aleatorio","padaria","peixaria","louca","forja"]:
		print("teste ",teste)
		ver(await call(teste) == true, teste + " terminou")
	ver(afundou == 0 and camadas == 0, "nenhum atravessamento ou bloqueio")
	physics_frame.disconnect(amostrar)
	print("TESTES SOLTOS %d, falhas %d" % [contas, falhas])
	quit(1 if falhas else 0)
