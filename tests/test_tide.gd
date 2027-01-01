extends SceneTree
## godot --headless --fixed-fps 60 --path . --script res://tests/test_tide.gd
const Mar := preload("res://story/sea.gd")
var falhas := 0
var contas := 0


func verificar(ok: bool, texto: String) -> void:
	contas += 1
	if not ok:
		falhas += 1
		printerr("FALHA ", texto)


func _initialize() -> void:
	await process_frame
	for metodo in [&"resposta", &"vento_e_pano", &"contato", &"cais", &"nado", &"continuidade"]:
		var ok: Variant = await call(metodo)
		if ok != true:
			verificar(false, "não concluiu " + str(metodo))
	print("TESTES MARE %d, falhas %d" % [contas, falhas])
	quit(1 if falhas else 0)


func criar(tamanho := 4.2) -> Barco:
	var b := Barco.new()
	b.comprimento_flutuacao = tamanho
	b.largura_flutuacao = 1.4 if tamanho < 5.0 else 2.6
	b.velocidade_maxima = 8.5
	b.velocidade_giro_max = 0.8
	b.controle_direto = true
	b.preso_a_bordo = true
	b.vento = Vento.new()
	b.vento.definir(Vector3.FORWARD, 8)
	b.add_child(b.vento)
	b.altura_mar = func(_p: Vector3, _t: float) -> float: return 0.0
	root.add_child(b)
	return b


func resposta() -> bool:
	var picos := []
	for tamanho: float in [4.2, 7.5]:
		var b := criar(tamanho)
		b.altura_mar = func(p: Vector3, t: float) -> float: return (0.12 * p.x - 0.1 * p.z) if t <= 2.0 else 0.0
		var pico := Vector2.ZERO
		var passou := Vector2.ZERO
		var ultimo := 0.0
		for i in 240:
			await physics_frame
			var a := Vector2(b.rotation_degrees.x, b.rotation_degrees.z)
			pico = pico.max(a)
			if b._tempo > 2.0:
				passou = passou.min(a)
				if maxf(absf(a.x), absf(a.y)) > 0.25: ultimo = b._tempo - 2.0
		print("Casco %.1f m, pico %s, retorno %s, último desvio > 0,25° em %.3f s" % [tamanho, pico, passou, ultimo])
		verificar(passou.x < -0.1 and passou.y < -0.1 and ultimo < 1.0, "ultrapassa e assenta nos dois eixos")
		picos.append(pico)
		b.free()
	verificar(picos[0].x > picos[1].x and picos[0].y > picos[1].y, "o barco grande balança menos")
	var giros := []
	for alvo: float in [2.0, 5.0, 8.0]:
		var b := criar()
		b.fator_meia_vela = alvo / b.velocidade_maxima
		b.velocity = Vector3.FORWARD * alvo
		b.definir_vela(1)
		Input.action_press("mover_direita")
		var distancia := 0.0
		var arco := 0.0
		var anterior := Vector2.ZERO
		for i in 150:
			b.vento.direcao = b.direcao_frente()
			var p := b.position
			await physics_frame
			var d := Vector2(b.position.x - p.x, b.position.z - p.z)
			if i >= 90:
				distancia += d.length()
				arco += absf(anterior.angle_to(d))
			anterior = d
		Input.action_release("mover_direita")
		giros.append(arco)
		print("Curva %.2f m/s, raio %.2f m" % [distancia, distancia / maxf(arco, 0.001)])
		verificar(absf(distancia - alvo) < 0.1 and arco > 0.1, "conserva o avanço e muda o curso")
		b.free()
	verificar(giros[0] > giros[1] and giros[1] > giros[2], "manobra mais rápido em baixa")
	return true


func vento_e_pano() -> bool:
	var b := criar()
	var pano := MeshInstance3D.new()
	pano.name = "Velame"
	b.casco.add_child(pano)
	b.definir_vela(2)
	for i in 18: await physics_frame
	verificar(b.velocidade_plana > 1.6, "o pano cheio dá impulso na largada")
	b.vento.direcao = Vector3.LEFT
	for i in 42: await physics_frame
	verificar(pano.basis.z.z < -0.5, "a vela enche à esquerda")
	for i in 60:
		b.vento.direcao = Vector3(0.08 if i % 2 else -0.08, 0, -1)
		await physics_frame
	verificar(pano.basis.z.z < 0, "sem troca perto da popa")
	b.vento.direcao = Vector3.RIGHT
	for i in 42: await physics_frame
	verificar(pano.basis.z.z > 0.5, "cruzou o vento, troca o lado")
	b.vento.definir(Vector3.BACK, 0)
	for i in 200: await physics_frame
	verificar(b.velocidade_plana > 1 and absf(pano.basis.z.z) < 0.2, "calmaria com avanço assistido")
	b.free()
	return true


func contato() -> bool:
	var b := criar()
	b.position = Vector3(-18, 0, 260)
	b.definir_vela(2)
	b.altura_mar = func(p: Vector3, t: float) -> float:
		return Vento.altura_onda(Vector2(p.x, p.z), t, Mar.exposicao(Vector2(p.x, p.z)))
	var erro := 0.0
	for i in 900:
		await physics_frame
		erro = maxf(erro, absf(b.position.y - b.altura_mar.call(b.position, b._tempo)))
	print("Casco contra altura local %.4f cm" % (erro * 100))
	verificar(erro < 0.03, "segue a crista sem atraso vertical")
	b.free()
	verificar(Mar.exposicao(Vector2(Mar.SAIDA.x, Mar.SAIDA.z)) < 0.1 and Mar.exposicao(Vector2(Mar.FAROL.x, Mar.FAROL.z)) < 0.1, "porto e farol abrigados")
	verificar(Mar.exposicao(Vector2(-18, 260)) > 0.95 and Mar.exposicao(Vector2(-64, 700)) < 0.1, "mar alto e cidade")
	var salto := 0.0
	var anterior := 0.0
	for i in 401:
		var peso := Mar.exposicao(Vector2(Mar.FAROL.x, Mar.FAROL.z + 140 - i * 0.4))
		if i: salto = maxf(salto, absf(peso - anterior))
		anterior = peso
	verificar(salto < 0.012, "transição contínua nos dois sentidos")
	return true


func cais() -> bool:
	var parede := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	var bloco := BoxShape3D.new()
	bloco.size = Vector3(40, 4, 1)
	forma.shape = bloco
	parede.add_child(forma)
	parede.position.z = -5
	root.add_child(parede)
	var b := criar()
	var corpo := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = Vector3(1.9, 1, 4.6)
	corpo.shape = caixa
	b.add_child(corpo)
	b.definir_vela(2)
	var tocou := false
	for i in 120:
		await physics_frame
		tocou = tocou or b.is_on_wall()
	var z := b.position.z
	verificar(tocou and z > -3, "não atravessa o cais")
	b.definir_vela(0)
	Input.action_press("mover_tras")
	for i in 75: await physics_frame
	Input.action_release("mover_tras")
	verificar(b.position.z > z + 1.5, "ré solta a proa do cais")
	b.free()
	parede.free()
	return true


func nado() -> bool:
	var vila: Node3D = load("res://world/village/village.tscn").instantiate()
	root.add_child(vila)
	# Exercita também a ligação opcional antes de a história criar a travessia.
	var agua := Mar.instalar_ondas(vila)
	verificar(agua == Mar.instalar_ondas(vila), "reutiliza a superfície ao zarpar")
	var menino: Jogador = vila.menino
	menino.position = Vector3(5, 1.8, 15)
	menino.velocity = Vector3.ZERO
	var nadando := 0
	var max_erro := 0.0
	var desvio_peito := 0.0
	for i in 320:
		await physics_frame
		if i >= 140 and menino.estado == Jogador.Estado.NADANDO:
			nadando += 1
			var h := agua.nivel(menino.global_position)
			max_erro = maxf(max_erro, absf(h - menino.nivel_agua))
			desvio_peito = maxf(desvio_peito, absf(h - menino.global_position.y - menino.profundidade_nado))
	print("Nado %d/180, erro nível %.3f cm, peito %.3f cm" % [nadando, max_erro * 100, desvio_peito * 100])
	verificar(nadando == 180 and max_erro < 0.03 and desvio_peito < 0.03, "peito acompanha a água sem sair do nado")
	var t := agua.tempo
	paused = true
	for i in 12: await process_frame
	verificar(is_equal_approx(t, agua.tempo), "pausa conserva a fase")
	paused = false
	await physics_frame
	await physics_frame
	verificar(agua.tempo > t and agua.tempo < t + 0.1, "retoma sem avançar o relógio de parede")
	vila.queue_free()
	await process_frame
	return true


func continuidade() -> bool:
	var vila: Node3D = load("res://world/village/village.tscn").instantiate()
	root.add_child(vila)
	var agua := Mar.instalar_ondas(vila)
	var b := criar()
	agua.barco = b
	var casco: Node3D = vila.get_node("BarcoAvo")
	var vela := casco.find_child("Velame", true, false) as MeshInstance3D
	var modelo := vela.mesh
	casco.reparent(b.casco, false)
	await process_frame
	await process_frame
	var mat := vela.material_override as ShaderMaterial
	var tabela := mat.get_shader_parameter("normais_pano") as Texture2D
	verificar(vela.mesh == modelo and tabela != null, "suaviza a luz sem trocar o modelo")
	# Passos 689 e 690, a mesma fase e dois centros separados por 13,5 cm.
	var alvo := Vector2(28, 322.4)
	var anterior := INF
	for centro: Vector2 in [Vector2(-12.423638,201.573074),Vector2(-12.439291,201.707260)]:
		b.position = Vector3(centro.x,0,centro.y)
		agua._atualizar_ondas(12.983333)
		var h := altura_na_grade(agua, alvo, 12.983333)
		if is_finite(anterior):
			print("Fase fixa no ponto distante, salto %.4f cm" % (100*absf(h-anterior)))
			verificar(absf(h-anterior) < 0.01, "sem salto ao cruzar o limite antigo da grade")
		anterior = h
	vila.queue_free()
	b.queue_free()
	await process_frame
	return true


func altura_na_grade(agua: Mar.Ondas, alvo: Vector2, t: float) -> float:
	var pontos := agua._vertices
	var lado := roundi(sqrt(pontos.size()))
	var local := alvo - agua._centro
	var i := 0
	var j := 0
	while i < lado-2 and pontos[i+1].x < local.x: i += 1
	while j < lado-2 and pontos[(j+1)*lado].z < local.y: j += 1
	var k := j*lado + i
	var u := inverse_lerp(pontos[k].x,pontos[k+1].x,local.x)
	var v := inverse_lerp(pontos[k].z,pontos[k+lado].z,local.y)
	var h := PackedFloat32Array()
	for indice in [k,k+1,k+lado,k+lado+1]:
		var vertice := pontos[indice]
		var p := agua._centro + Vector2(vertice.x,vertice.z)
		h.append(Vento.altura_onda(p,t,vertice.y * Mar.exposicao(p)))
	if u+v <= 1.0: return h[0]*(1-u-v)+h[1]*u+h[2]*v
	return h[3]*(u+v-1)+h[2]*(1-u)+h[1]*(1-v)
