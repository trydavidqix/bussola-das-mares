extends "res://tests/test_commands.gd"
## Corrida, rolo e saída junto às duas paredes. Compara os 65 passos sobre
## a mesma soleira com e sem um toque curto, no teclado e no controle.

func enquadrar(nome: String, k: int, foco: Vector3, onde: Vector3, largura: float) -> void:
	foto = "%s-%02d" % [nome, k]
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.size = largura
	camera.position = foco + onde
	camera.look_at(foco)
	camera.reset_physics_interpolation()

func largada(z: float) -> void:
	await preparar(-2., z)
	ver(absf(m.position.x+2.) < .001 and m.velocidade_plana < .01, "mesma largada em repouso")
	comando("andar", true)
	comando("correr", true)
	await quadros(16)

func lateral(lado: float) -> void:
	var nome := "direita" if lado > 0 else "esquerda"
	var parede := caixa(Vector3(0,1,lado*2.36), Vector3(14,2,.22), Color("85533b"))
	await largada(lado*2.)
	var x := m.position.x
	var minimo := INF
	var oscilacao := 0.
	var passos := 0
	var z := m.position.z
	comando("rolar", true)
	for k in 40:
		if k == 2: comando("rolar", false)
		if pasta and k in [0,10,25,29]:
			# Ponto de vista em coordenadas do mundo, igual nas duas versões.
			var foco := Vector3(.05+(k-10)*5.6/60., .64, lado*2.)
			enquadrar(nome, k, foco, Vector3(5,1.05,-2.4*lado), 2.25)
		await physics_frame
		if m.rolando: passos += 1
		if k == 0: ver(m.rolando, nome+" iniciou sem atraso")
		if k == 24: ver(not m.rolando and m.velocidade_plana > 5.55, nome+" saiu correndo")
		minimo = minf(minimo, 2.25-lado*m.position.z)
		oscilacao = maxf(oscilacao, absf(m.position.z-z))
	print("LATERAL ",nome," livre=",minimo," variação=",oscilacao," avanço=",m.position.x-x," passos=",passos)
	ver(passos == 24, nome+" rolou por 0,40 s")
	ver(minimo > .40 and minimo < .48, nome+" reservou espaço para a mão")
	ver(oscilacao < .003, nome+" sem oscilar na saída")
	ver(absf(m.position.x-x-40*5.6/60.) < .002, nome+" não perdeu avanço")
	comando("andar", false)
	comando("correr", false)
	parede.queue_free()

func soleira() -> void:
	var degrau := caixa(Vector3(2,.09,-3), Vector3(4,.18,2), Color("85533b"))
	var referencia: Array[Vector3] = []
	for toque: bool in [false,true]:
		await largada(-3.)
		comando("rolar", toque)
		var erro := 0.
		for k in 65:
			if k == 2: comando("rolar", false)
			if pasta and toque and k in [0,8,16]:
				enquadrar("soleira", k, Vector3(-.2,.72,-3), Vector3(1,.8,5), 3.32)
			await physics_frame
			if toque: erro = maxf(erro, m.position.distance_to(referencia[k]))
			else: referencia.append(m.position)
			if k == 8: ver(m.position.y >= .17 and m.velocity.x > 5.55, "subiu no quadro 8")
		print("SOLEIRA toque=",toque," fim=",m.position," vel=",m.velocity," diferença máxima=",erro)
		ver(m.position.x > 5.0 and m.velocity.x > 5.55 and saltos == 0, "passou sem pular")
		if toque: ver(erro < .002, "trajetória preservada nos 65 passos")
		comando("andar", false)
		comando("correr", false)
	degrau.queue_free()

func executar() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty(): pasta = args[0]
	montar()
	await quadros(6)
	for joy: bool in [false,true]:
		controle = joy
		print("DISPOSITIVO ", "controle" if joy else "teclado")
		await lateral(1.)
		await lateral(-1.)
		await soleira()
		if pasta: break
	await quadros(3)
	cena.queue_free()
	await process_frame
	print("TESTES FOLGAS ",contas,", falhas ",falhas)
	quit(1 if falhas > 0 or contas == 0 else 0)
