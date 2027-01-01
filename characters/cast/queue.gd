extends Node
## O ator segura a cena que está usando. Reutilizar o mesmo recurso
## para outros moradores. Evitar transferências simultâneas na placa.
## Uma requisição por caminho, mesmo ao entrar na rua inteira no mesmo quadro.
static var instancia: Node
var pedidos := {}
var iniciados := {}
var retidos := {}
var validade := {}
var intervalo := 0.
var montar: Array[Node] = []

static func obter(arvore: SceneTree):
	if not is_instance_valid(instancia):
		instancia = new()
		instancia.name = "FilaElenco"
		instancia.process_mode = Node.PROCESS_MODE_ALWAYS
		arvore.root.add_child.call_deferred(instancia)
	return instancia

func pedir(ator: Node, caminho: String) -> void:
	if retidos.has(caminho):
		validade[caminho] = Time.get_ticks_msec()+4800
		ator.receber(caminho,retidos[caminho])
		if ator not in montar: montar.append(ator)
		return
	if not pedidos.has(caminho):
		pedidos[caminho] = []
	if ator not in pedidos[caminho]:
		pedidos[caminho].append(ator)

func adiantar(caminho: String) -> void:
	# A abertura sabe quem vai entrar, mesmo antes de mostrar o palco.
	# Iniciar a leitura durante a montagem do quarto, sem esperar a vila.
	if not pedidos.has(caminho) or iniciados.has(caminho): return
	if ResourceLoader.load_threaded_request(caminho) != OK:
		pedidos.erase(caminho)
		push_error("Elenco: não abriu " + caminho)
	else:
		iniciados[caminho] = true
		intervalo = .032

func _process(dt: float) -> void:
	var agora := Time.get_ticks_msec()
	for nome: String in validade.keys():
		if validade[nome] < agora:
			validade.erase(nome)
			retidos.erase(nome)
			break
	intervalo -= dt
	if intervalo <= 0. and iniciados.is_empty() and not pedidos.is_empty():
		for nome: String in pedidos.keys():
			var precisa := false
			for ator in pedidos[nome]:
				if is_instance_valid(ator) and ator.alvo >= 0 and (ator._solicitado == nome or nome == ator.BIB):
					precisa = true
					break
			if precisa:
				adiantar(nome)
				break
			pedidos.erase(nome)
	for caminho: String in iniciados.keys():
		var estado := ResourceLoader.load_threaded_get_status(caminho)
		if estado == ResourceLoader.THREAD_LOAD_IN_PROGRESS: continue
		iniciados.erase(caminho)
		var interessados: Array = pedidos[caminho]
		pedidos.erase(caminho)
		var recurso := ResourceLoader.load_threaded_get(caminho)
		if estado != ResourceLoader.THREAD_LOAD_LOADED or not recurso:
			push_error("Elenco: falha ao carregar " + caminho)
			continue
		# Só guardar as malhas por alguns segundos para a volta da câmera.
		# A biblioteca de animações é liberada junto com o último ator.
		if recurso is PackedScene:
			retidos[caminho] = recurso
			validade[caminho] = agora+4800
		for ator in interessados:
			if not is_instance_valid(ator) or not ator.is_inside_tree(): continue
			ator.receber(caminho, recurso)
			if ator not in montar: montar.append(ator)
	while not montar.is_empty():
		var proximo: Variant = montar.pop_front()
		if is_instance_valid(proximo) and proximo.is_inside_tree() and proximo.montar(): break


func _exit_tree() -> void:
	# Uma troca de tela pode encerrar o jogo entre o pedido e o próximo _process.
	for caminho: String in iniciados:
		ResourceLoader.load_threaded_get(caminho)
	iniciados.clear()
