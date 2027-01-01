extends "res://story/opening.gd"
const Perfil = preload("res://menu/campaign.gd")

func _zarpa() -> void:
	if Trilha.retomando:
		super()
		return
	var menu := get_parent()
	menu.viagem.ligada = false
	for item in noite.levadas: Perfil.carga[item] = true
	noite.dupla.process_mode = Node.PROCESS_MODE_DISABLED
	noite.convite.hide()
	await menu.carta.mostra(true)
	mar.comecar()
	await menu.viagem.entrar_cidade()
	Perfil.salvar(Perfil.inicio(1))
	await menu.carta.some()
	menu.viagem.ligada = true

func _mar_alto() -> void:
	if Trilha.retomando:
		super()
		return
	get_parent().viagem.ligada = false
	Trilha.tocar()
	await tela.escurece(1.,1.6).finished
	Perfil.carga.merge({"espada":true,"escudo":true,"mantimentos":preparativos.itens,"sacos":preparativos.itens},true)
	Perfil.salvar(Perfil.inicio(2))
	get_parent().mirante.call_deferred()

func _antecipar_cidade() -> void:
	if not ilha: super()

func _segue_viagem() -> void:
	if not peixe:
		await super()
		return
	get_parent().viagem.ligada = false
	Trilha.tocar()
	await tela.escurece(1.,1.6).finished
	Perfil.carga.medalhao = true
	Perfil.avancar(get_tree(),4)
