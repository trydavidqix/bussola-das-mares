extends RefCounted

## Folder of each destination. The keys stay in Portuguese because saved games use them.
const FOLDERS := {"cidade": "city", "enseada": "cove", "epilogo": "epilogue", "falesias": "cliffs", "farol": "lighthouse", "inicial": "starting_island", "sonhos": "dreams"}

# Só a costa visitada fica na árvore. A carta também oferece a volta de
# qualquer lugar da ilha para evitar que um salto ruim prenda a dupla.
const PORTOS = {
	"vila":"Vila",
	"sonhos":"Ilha dos Sonhos",
	"falesias":"Falésias",
	"enseada":"Enseada",
	"cidade":"Cidade Portuária",
	"farol":"Ilha do Farol",
	"vale":"Mata do Vale",
	"forja":"Forja"
}
const TEMAS = {"sonhos":"27-Rumo-aos-Sonhos","cidade":"20-Cidade-dos-Mastros_loop",
	"falesias":"06-Uma-Pitada-de-Sol_loop","enseada":"10-Depois-do-Sol_loop","farol":"16-Luz-de-Volta"}
var indice = 1
var local = "vila"
var mapa
var concha
var cama = Vector3.INF
var repouso = false
var sonho
var opcao
var detalhe
var medalhao
var vespa
var urso
var dragao
var serpente

func montar(c):
	opcao = Label.new()
	Dupla._criar_acao("ep_medalhao",.2,[Dupla._tecla(KEY_M),Dupla._botao_controle(JOY_BUTTON_Y)])
	Dupla._criar_acao("ep_carta",.2,[Dupla._tecla(KEY_Q),Dupla._botao_controle(JOY_BUTTON_LEFT_SHOULDER)])
	c.tela.add_child(opcao)
	c.tela._texto(opcao,33,Color("fff6df"))
	opcao.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	opcao.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	opcao.offset_top = -184
	opcao.hide()
	detalhe = Label.new()
	c.titulo.add_child(detalhe)
	c.tela._texto(detalhe,25,Color("fff6df"))
	detalhe.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detalhe.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	detalhe.offset_top = 82

func abrir(c):
	c.parar()
	c.marcar("carta")
	c.titulo.show()
	c.titulo.add_theme_font_size_override("font_size",60)
	opcao.show()
	indice = 1 if local=="vila" else 0
	mostrar(c)
	c.SOM.tocar("papel_abrir")

func mostrar(c):
	var destino = PORTOS.keys()[indice]
	c.titulo.text = "‹    "+PORTOS[destino]+"    ›"
	var achadas = c.bagagem.get("perolas_epilogo",[])
	detalhe.text = "Pérolas   %d / %d" % [achadas.size(),TEMAS.size()]
	if destino=="forja":
		if c.bagagem.get("perola_dragao_forja",false): detalhe.text += "    ·    Pérola recolhida"
	elif destino=="vale":
		if c.bagagem.get("perola_urso_raiz",false): detalhe.text += "    ·    Pérola recolhida"
	elif destino!="vila":
		detalhe.text += "    ·    "+("Pérola recolhida" if destino in achadas else "Pérola para achar")
		if destino=="sonhos":
			detalhe.text += "    ·    Acampamento"
			if c.bagagem.get("sonho_secreto",false): detalhe.text += "    ·    Sonho concluído"
	var extra = ""
	if c.bagagem.get("medalhao",false): extra = "        "+("Y" if c.pad else "M")+"    Medalhão"
	opcao.text = ("Direcional    Escolher        X    Navegar" if c.pad else "A / D    Escolher        E    Navegar")+extra+"        "+("LB" if c.pad else "Q")+"    Fechar"

func escolher(c,agir):
	if c.tempo<.08: return
	if Input.is_action_just_pressed("ep_medalhao") and c.bagagem.get("medalhao",false):
		c.marcar("medalhao")
		c.titulo.hide()
		opcao.hide()
		if not medalhao:
			medalhao = preload("epilogue_medallion.gd").new()
			medalhao.bagagem = c.bagagem
			c.add_child(medalhao)
			medalhao.fechou.connect(voltar_carta.bind(c))
			medalhao.escolheu.connect(selecionar.bind(c))
		medalhao._meio = "X" if c.pad else "F"
		medalhao.abrir()
		return
	if Input.is_action_just_pressed("ep_carta"):
		fechar(c)
		return
	var troca = int(Input.is_action_just_pressed("mover_direita"))-int(Input.is_action_just_pressed("mover_esquerda"))
	if troca:
		indice = wrapi(indice+troca,0,PORTOS.size())
		c.SOM.tocar("rumo")
		mostrar(c)
	if agir: selecionar(PORTOS.keys()[indice],c)

func voltar_carta(c):
	c.pad = medalhao._meio!="F"
	c.marcar("carta")
	c.titulo.show()
	opcao.show()
	mostrar(c)

func selecionar(destino,c):
	if c.etapa=="medalhao": c.pad = medalhao._meio!="F"
	if destino==local: fechar(c)
	else: viajar(c,String(destino))

func fechar(c):
	c.titulo.hide()
	opcao.hide()
	c.etapa = "livre" if local=="vila" else "visita"
	c.j.set_physics_process(true)
	c.m.set_physics_process(true)
	c.SOM.tocar("papel_fechar")

func viajar(c,destino):
	c.titulo.hide()
	opcao.hide()
	c.marcar("travessia")
	c.SOM.tocar("embarcar")
	await c.tela.escurece(1.,.34).finished
	c.navegar.emit(c.bagagem.duplicate(true),destino)
	c.bagagem.destino_livre = destino
	c.salvar()
	if destino=="vila":
		var volta = c.get_script().abrir(c.bagagem,c.get_tree(),"livre")
		volta.pad = c.pad
		return
	if local=="vila": c.vila.queue_free()
	else: mapa.queue_free()
	concha = null
	cama = Vector3.INF
	await c.get_tree().process_frame
	await c.get_tree().process_frame
	if destino=="forja":
		var chefe = load("res://combat/bosses/forge_dragon.gd")
		mapa = chefe.Forja.new()
		dragao = chefe.new()
	else:
		mapa = load("res://world/painted/valley/valley.tscn" if destino=="vale" else "res://world/painted/"+FOLDERS.get(destino,destino)+"/island.tscn").instantiate()
	c.add_child(mapa)
	# Com imagem a Cidade monta a dupla em etapas e libera o controle no fim.
	if destino=="cidade":
		while not mapa.menino or not mapa.menino.can_process():
			await c.get_tree().process_frame
			if not is_instance_valid(mapa) or not mapa.is_inside_tree(): return
	mapa.set_process_unhandled_input(false)
	c.j = mapa.menino
	c.m = mapa.mico
	c.vestir_menino()
	if destino=="falesias":
		vespa = load("res://combat/bosses/wasp_queen.gd").new()
		vespa.ligar(c)
	local = destino
	if local=="forja":
		dragao.ligar(c)
	if local=="enseada":
		serpente = load("res://combat/bosses/sea_serpent.gd").new()
		serpente.ligar(c)
	if local=="vale":
		urso = load("res://combat/bosses/root_bear.gd").new()
		urso.ligar(c)
	if local=="sonhos":
		mapa.afastar(1.)
		cama = mapa.marcas.acampamento.position
		abrigo()
	if local in ["sonhos","farol"]:
		mapa.camera.distancia_base = 3.54
		mapa.mico.margem_camera = .44
		mapa.mico.distancia_correr = 1.56
	if local=="forja": c.SOM.lugar("torre","lareira")
	else: c.SOM.lugar("mar_praia")
	c.SOM.tocar("desembarcar")
	c.MUS.tocar("10-Depois-do-Sol_loop" if local=="forja" else TEMAS.sonhos if local=="vale" else TEMAS[destino])
	if not c.bagagem.has("perolas_epilogo"): c.bagagem.perolas_epilogo = []
	if local not in ["vale","forja"] and local not in c.bagagem.perolas_epilogo:
		concha = Perola.new()
		# Tire a concha da linha da cabeça, mantendo-a sobre o piso do cais.
		var lado = {"sonhos":1.12,"cidade":1.18,"farol":-.74}.get(local,-1.23)
		var p = c.j.position + Vector3(lado,0,-3.4).rotated(Vector3.UP,mapa.camera._guinada)
		var consulta = PhysicsRayQueryParameters3D.create(p+Vector3.UP*2,p-Vector3.UP*4,1,[c.j.get_rid(),c.m.get_rid()])
		await c.get_tree().physics_frame
		var piso = mapa.get_world_3d().direct_space_state.intersect_ray(consulta)
		concha.position = piso.get("position",p)+Vector3.UP*.1
		concha.raio_abrir = 3.95
		concha.scale = Vector3.ONE*.76
		concha.rotation.y = mapa.camera._guinada
		mapa.add_child(concha)
		for valva in ["ConchaBase","TampaPivo/ConchaTampa"]:
			concha.get_node(valva).create_trimesh_collision()
	if local=="sonhos" and c.bagagem.has("sonho_em_curso"):
		c.parar()
		# Continuar durante o sonho devolve a dupla ao chão do acampamento.
		for b in [c.j,c.m]:
			var p = cama + (Vector3(-2.28,0,-1.12) if b==c.j else Vector3(-2.49,0,-.16))
			p.y = mapa.altura(p.x,p.z)+.05
			b.position = p
			b.reset_physics_interpolation()
		mapa.camera.teletransportar()
		c.tela.preto.color.a = 1.
		iniciar_sonho(c,c.bagagem.sonho_em_curso)
	else:
		c.marcar("visita")
		c.tela.escurece(0.,.32)

func abrigo():
	# Acrescenta um banco coberto ao acampamento antigo, só depois do final.
	var banco = StaticBody3D.new()
	var p = cama+Vector3(1.7,0,-.55)
	p.y = mapa.altura(p.x,p.z)+.18
	banco.position = p
	banco.rotation.y = -1.86
	# Compensa a inclinação da praia com uma pequena soleira escalonada.
	var base = preload("res://world/village/workshop.gd").new()
	for i in 5:
		var x = (i-2)*.465
		base.caixa(Vector3(x,-.37,0),Vector3(.469,.746,1.66),["b7ac94","bdb299","bab09b"][i%3],.028)
		base.caixa(Vector3(x,-.362,.96),Vector3(.469,.402,.36),"afa18b",.025)
	base.juntar(banco,"Pedra")
	var cobertura = MeshInstance3D.new()
	cobertura.mesh = load("res://world/painted/epilogue/324.res")
	cobertura.scale = Vector3.ONE*.73
	banco.add_child(cobertura)
	var caixa = CollisionShape3D.new()
	caixa.shape = BoxShape3D.new()
	caixa.shape.size = Vector3(2.32,2.93,1.82)
	caixa.position = Vector3(0,.82,.08)
	banco.add_child(caixa)
	mapa.add_child(banco)

func visitar(c,agir):
	if repouso: return
	if local=="falesias" and vespa.atualizar(c.get_physics_process_delta_time()):
		c.guia.hide()
		c.tela.objetivo("")
		c.tela.pular.text = ""
		return
	if local=="enseada" and serpente.atualizar(c.get_physics_process_delta_time()):
		c.guia.hide()
		c.tela.objetivo("")
		c.tela.pular.text = ""
		return
	if local=="forja" and dragao.atualizar(c.get_physics_process_delta_time()):
		c.guia.hide()
		c.tela.objetivo("")
		c.tela.pular.text = ""
		return
	if local=="vale" and urso.atualizar(c.get_physics_process_delta_time()):
		c.guia.hide()
		c.tela.objetivo("")
		c.tela.pular.text = ""
		return
	if Input.is_action_just_pressed("ep_carta"):
		abrir(c)
		return
	var dormir = local=="sonhos" and c.j.position.distance_to(cama)<3.2
	var dica = "LB" if c.pad else "Q"
	if dormir:
		c.guia.hide()
		c.tela.objetivo(c.chave()+"   Dormir no acampamento")
	elif local=="sonhos" and not c.bagagem.get("sonho_secreto",false) and not concha:
		c.alvo = cama
		c.orientar("Acampamento    ·    "+dica+"   Escolher destino")
	else:
		c.guia.hide()
		c.tela.objetivo(PORTOS[local]+"    ·    "+dica+"   Escolher destino")
	c.tela.pular.text = "Pérolas   %d / %d" % [c.bagagem.perolas_epilogo.size(),TEMAS.size()]
	if concha:
		concha.verificar_proximidade(c.j.position)
		if concha.position.distance_to(c.j.position)<1.17:
			concha.apanha()
			concha = null
			c.bagagem.perolas_epilogo.append(local)
			c.salvar()
	if dormir and agir:
		repouso = true
		c.parar()
		c.marcar("repouso")
		c.SOM.tocar("cama")
		await c.tela.escurece(1.,.65).finished
		c.bagagem.dormiu_ilha_sonhos = true
		if c.bagagem.get("amuleto_sonhos",false): iniciar_sonho(c,0)
		else: despertar(c)

func iniciar_sonho(c,rodas):
	repouso = true
	c.marcar("sonho")
	c.MUS.tocar("17-Boa-Noite-Caju")
	mapa.hora(2.)
	sonho = preload("res://world/painted/epilogue/dream.gd").new()
	sonho.atual = clampi(rodas,0,2)
	for i in sonho.atual: sonho.giros[i]=0
	sonho.montar(mapa)
	c.bagagem.sonho_em_curso = sonho.atual
	c.salvar()
	c.sonho_secreto.emit(c.bagagem.duplicate(true))
	c.tela.escurece(0.,.58)

func sonhar(c,agir,dt):
	var anterior = sonho.atual
	if sonho.jogar(c,agir,dt):
		c.marcar("repouso")
		await c.tela.escurece(1.,.48).finished
		if sonho.pronto: c.bagagem.sonho_secreto = true
		sonho.queue_free()
		sonho = null
		mapa.camera.camera.make_current()
		despertar(c)
	elif anterior!=sonho.atual and not sonho.pronto:
		c.bagagem.sonho_em_curso = sonho.atual
		c.salvar()

func despertar(c):
	c.bagagem.erase("sonho_em_curso")
	c.salvar()
	mapa.hora(.12)
	c.MUS.tocar(TEMAS.sonhos)
	await c.tela.escurece(0.,.7).finished
	c.j.set_physics_process(true)
	c.m.set_physics_process(true)
	repouso = false
	c.marcar("visita")
