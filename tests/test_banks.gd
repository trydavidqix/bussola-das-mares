extends "res://tests/test_gaps.gd"
## Prova com a cápsula e os comandos reais. Em cada obstáculo, inclusive
## os estreitos, a mão pode chegar meio metro antes do centro do corpo.

func margem(nome: String, lado: float, x: float, comprimento: float, base: float, topo: float, corredor := false) -> void:
	var face := 2.25 * lado
	var peca := caixa(Vector3(x+comprimento*.5,(topo+base)*.5,face+lado*.11), Vector3(comprimento,topo-base,.22),Color("85533b"))
	var outra: StaticBody3D
	if corredor:
		outra = caixa(Vector3(0,1,face-lado*.97), Vector3(12,2,.22),Color("85533b"))
	await largada(2.*lado)
	var inicio := m.position.x
	var folga := INF
	var oposta := INF
	var passos := 0
	var amostras := 0
	comando("rolar", true)
	for k in 40:
		if k == 2: comando("rolar", false)
		await physics_frame
		if m.rolando: passos += 1
		if k == 0: ver(m.rolando,nome+" começa já")
		if k == 24: ver(not m.rolando and m.velocidade_plana > 5.55,nome+" retoma a corrida")
		if m.position.x >= x-.52 and m.position.x <= x+comprimento+.35:
			amostras += 1
			var distancia := (face-m.position.z)*lado
			folga = minf(folga,distancia)
			if corredor: oposta = minf(oposta,.86-distancia)
	var avanco := m.position.x-inicio
	print("MARGEM ",nome," lado=",lado," controle=",controle," amostras=",amostras," centro até face=",folga," outra=",oposta," avanço=",avanco," passos=",passos)
	ver(amostras >= 8 and folga > .4 and folga < .46,nome+" reserva lateral antes do braço")
	if corredor: ver(oposta > .4,nome+" respeita o lado oposto")
	ver(passos == 24 and absf(avanco-40.*5.6/60.) < .002 and saltos == 0,nome+" avanço integral")
	comando("andar",false)
	comando("correr",false)
	peca.queue_free()
	if outra: outra.queue_free()
	await quadros(3)

func executar() -> void:
	montar()
	teto.queue_free()
	await quadros(6)
	for joy: bool in [false,true]:
		controle = joy
		for lado: float in [1.,-1.]:
			await margem("murete",lado,-5.,10.,0.,.50)
			await margem("quina",lado,.04,10.,0.,2.)
			await margem("poste",lado,.85,.10,0.,.72)
			await margem("barra",lado,1.58,.85,.19,.28)
			await margem("guia",lado,-.35,1.9,0.,.18)
			await margem("corredor",lado,-5.,10.,0.,.50,true)
	cena.queue_free()
	await process_frame
	print("TESTES MARGENS ",contas,", falhas ",falhas)
	quit(1 if falhas > 0 or contas == 0 else 0)
