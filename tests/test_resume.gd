extends "res://tests/test_commands.gd"
# O livro consome RT para virar a página. O Caju usa a dupla e o voo reais.
# Ambos desativam a física do menino enquanto o gatilho ou a tecla é apertado.
func conferir_volta(origem: String) -> void:
	var partida := m.position
	ver(m.is_physics_processing() and Input.is_action_pressed("rolar"),origem+" volta com botão pressionado")
	var andou := 0.
	var rolou := false
	for k in 30:
		if k == 4 and controle:
			eixo(JOY_AXIS_TRIGGER_RIGHT,.88)
			Input.flush_buffered_events()
		await physics_frame
		rolou = rolou or m.rolando
		andou = maxf(andou,m.position.distance_to(partida))
	print("RETORNO ",origem," 30 passos, rolou=",rolou," avanço=",andou)
	ver(not rolou and andou < .02,origem+" não carrega a ação anterior")
	comando("rolar",false)
	await physics_frame
	comando("rolar",true)
	print("NOVO ",origem," pressionado=",Input.is_action_pressed("rolar")," borda=",Input.is_action_just_pressed("rolar"))
	await physics_frame
	print("PASSO 1 ",origem," rolando=",m.rolando," velocidade=",m.velocidade_plana)
	ver(m.rolando and m.velocidade_plana > 5.45,origem+" rola no primeiro passo do novo toque")
	comando("rolar",false)
	await quadros(45)

func livro_rt() -> void:
	controle = true
	await preparar()
	var livro := LivroBrasoes.new()
	root.add_child(livro)
	await quadros(3)
	m.set_physics_process(false)
	livro.abrir()
	await quadros(6)
	comando("rolar",true)
	await quadros(60)
	ver(livro.pagina_atual == 1,"virou página com RT")
	botao(JOY_BUTTON_B,true)
	Input.flush_buffered_events()
	await physics_frame
	ver(not livro.aberto,"B fechou o livro")
	botao(JOY_BUTTON_B,false)
	Input.flush_buffered_events()
	m.set_physics_process(true)
	await conferir_volta("livro RT")
	livro.queue_free()
	await process_frame

func voltar_caju() -> void:
	await preparar()
	var cam := CameraOrbital.new()
	cam.alvo = m
	cena.add_child(cam)
	var caju := Companheiro.new()
	caju.add_child(Jogo._capsula(.24,.70))
	caju.position = Vector3(1,.05,2.)
	caju.jogador = m
	caju.camera = cam.camera
	cena.add_child(caju)
	var dupla := Dupla.new()
	cena.add_child(dupla)
	dupla.preparar(m,caju,cam)
	dupla.ativa = true
	await quadros(15)
	ver(dupla.trocar(),"pediu Caju")
	await quadros(75)
	ver(dupla.atual()==&"mico" and not m.is_physics_processing(),"controle entregue ao Caju")
	comando("rolar",true)
	await quadros(15)
	ver(dupla.trocar(),"pediu menino")
	for i in 100:
		if dupla.atual()==&"menino": break
		await physics_frame
	ver(dupla.atual()==&"menino","voo do Caju terminou")
	await conferir_volta("Caju RT" if controle else "Caju G")
	dupla.ativa=false
	dupla.queue_free()
	caju.queue_free()
	cam.queue_free()
	await process_frame

func executar() -> void:
	montar()
	await quadros(6)
	await livro_rt()
	for joy in [false,true]:
		controle = joy
		await voltar_caju()
	cena.queue_free()
	await process_frame
	ver(contas==19,"três retornos completos")
	print("TESTES RETOMADA ",contas,", falhas ",falhas)
	quit(1 if falhas else 0)
