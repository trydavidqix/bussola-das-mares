extends RefCounted

static var completa := "campanha=completa" in OS.get_cmdline_user_args()
const V1 := "user://campanha.cfg"
static var ARQUIVO := "user://campanha_completa.cfg" if completa else V1
const NOVOS := ["enseada","falesias","oficina_gigante","fortaleza","forja_prisao","torre_sino","epilogo"]
## File name of each chapter. The keys stay in Portuguese because saved games use them.
const FILES := {"enseada": "cove", "falesias": "cliffs", "oficina_gigante": "giant_workshop", "fortaleza": "fortress", "forja_prisao": "forge_prison", "torre_sino": "bell_tower", "epilogo": "epilogue"}
const TITULOS := ["Enseada","Falésias","Oficina","Fortaleza","Forja","Torre","Regresso"]
const NOMES := ["Ilha Inicial", "Cidade Portuária", "Mirante", "Farol", "Mar e baleia", "Navio Fantasma", "Ilha dos Sonhos", "Primeiro sonho"]
static func nomes() -> Array:
	return NOMES + TITULOS if completa else NOMES

static func _novo(e: Dictionary) -> String:
	if completa:
		for chave in NOVOS:
			if e.has(chave): return chave
	return ""

static func _trechos(chave: String) -> Array:
	var pontos = load("res://story/"+FILES[chave]+".gd").INICIO
	return pontos.keys() if pontos is Dictionary else pontos

static func abrir_novo(arvore: SceneTree, e: Dictionary) -> void:
	var chave := _novo(e)
	var ponto: Dictionary = e[chave]
	var cap = load("res://story/"+FILES[chave]+".gd").abrir(ponto.bagagem,arvore,ponto.trecho)
	if chave == "epilogo": return
	var saida := "terminou"
	if chave == "enseada": saida = "partiu"
	if chave == "falesias": saida = "recado_enviado"
	cap.connect(saida,seguir.bind(arvore,NOVOS.find(chave)+1),CONNECT_DEFERRED | CONNECT_ONE_SHOT)

static func seguir(itens: Dictionary, arvore: SceneTree, indice := 0) -> void:
	var chave: String = NOVOS[indice]
	# A cena de origem sai durante abrir_novo. A carta precisa sobreviver a ela.
	if DisplayServer.get_name() == "headless":
		abrir_novo(arvore,{chave:{"trecho":_trechos(chave)[0],"bagagem":itens}})
		return
	var carta := Carregando.new()
	arvore.root.add_child(carta)
	carta.mostra(true,true)
	carta._aviso.text = TITULOS[indice]
	# Primeiro desenhar a interface completa. Evitar expor a câmera da montagem.
	var sem_3d := arvore.root.disable_3d
	arvore.root.disable_3d = true
	await arvore.process_frame
	await arvore.process_frame
	# _trechos consulta o roteiro. Mantê-lo vivo evita reler as dependências na montagem.
	if chave in ["enseada","falesias","epilogo"]:
		var roteiro := await _ler_recurso(carta,"res://story/"+FILES[chave]+".gd")
		if not is_instance_valid(carta): return
		carta.set_meta("roteiro",roteiro)
	if chave == "enseada":
		var dados := "res://world/painted/dreams/data/"
		var recursos: Array[Resource] = []
		for nome in ResourceLoader.list_directory(dados):
			if nome.ends_with(".res"): recursos.append(await _ler_recurso(carta,dados+nome))
			if not is_instance_valid(carta): return
		carta.set_meta("costa",recursos)
	var ponto := {chave:{"trecho":_trechos(chave)[0],"bagagem":itens}}
	carta.acompanha(abrir_novo.bind(arvore,ponto), 4000, .1, 1.0)
	arvore.root.disable_3d = sem_3d
	# Compilar os primeiros desenhos atrás da carta opaca, sem disparar ações.
	if chave == "falesias":
		var livro: LivroBrasoes = arvore.current_scene.find_children("*","LivroBrasoes",true,false)[0]
		# O pátio é o primeiro trecho com brilho. Preparar o efeito no mesmo desenho do livro.
		var ambiente: Environment = arvore.current_scene.ar_livre
		var brilho := ambiente.glow_enabled
		ambiente.glow_enabled = true
		livro.show()
		await RenderingServer.frame_post_draw
		ambiente.glow_enabled = brilho
		livro.hide()
	elif chave == "epilogo":
		var sala = arvore.current_scene.sala
		var anterior := arvore.root.get_camera_3d()
		sala.show()
		sala.camera.make_current()
		RenderingServer.force_draw()
		anterior.make_current()
		sala.hide()
	carta.free()

static var atual := {}
static var alcance := 0
static var carga := {}
static var automatico := false
static var _gravador: Thread
static var _trava := Mutex.new()
static var _ocupado := false
static var _pendente: ConfigFile

static func concluir_gravacao() -> void:
	if _gravador:
		_gravador.wait_to_finish()
		_gravador = null

static func capitulo(e: Dictionary) -> int:
	var chave := _novo(e)
	if chave != "": return NOMES.size() + NOVOS.find(chave)
	if e.has("vale"): return 7
	if e.has("ilha"): return 6
	if e.has("navio"): return 5
	match e.get("passo"):
		&"cidade": return 4 if e.get("trecho") == "calma" else 1
		&"mirante": return 2
		&"farol", &"mar": return 3
	return 0

static func _valido(e: Dictionary) -> bool:
	var chave := _novo(e)
	if chave != "":
		var p = e[chave]
		return e.size() == 1 and p is Dictionary and p.get("bagagem") is Dictionary and p.get("trecho") in _trechos(chave)
	if e.has("ilha"):
		return e.ilha is Dictionary and e.ilha.get("bagagem") is Dictionary and e.ilha.get("trecho") in load("res://story/dream_island.gd").TRECHOS
	if e.has("vale"): return e.get("bagagem") is Dictionary and e.vale in load("res://story/first_dream.gd").TRECHOS
	if e.has("navio"): return e.get("bagagem") is Dictionary and e.navio in load("res://story/ship.gd").TRECHOS
	return e.get("inicio") == true or e.get("passo") == &"mirante" or Viagem.valido(e)

static func ler(viagem: Viagem) -> void:
	concluir_gravacao()
	atual = {}
	alcance = 0
	carga = {}
	var arquivos := [ARQUIVO, ARQUIVO + ".novo"]
	if completa and not FileAccess.file_exists(ARQUIVO): arquivos.append_array([V1,V1+".novo"])
	for nome in arquivos:
		var dados := ConfigFile.new()
		if dados.load(nome) != OK or dados.get_value("jogo","versao",1) != 1: continue
		var ponto = dados.get_value("jogo","ponto",{})
		var maximo = dados.get_value("jogo","alcance",0)
		var itens = dados.get_value("jogo","carga",{})
		if not ponto is Dictionary or not maximo is int or not itens is Dictionary or not _valido(ponto): continue
		atual = ponto
		alcance = clampi(maximo, capitulo(atual), nomes().size()-1)
		var chave := _novo(atual)
		carga = atual[chave].bagagem if chave != "" else itens
		return
	# Uma campanha interrompida não autoriza voltar a um perfil antigo.
	if FileAccess.file_exists(ARQUIVO): return
	var recente := -1
	for arquivo in ["user://viagem_demo.cfg","user://viagem.cfg","user://sonhos.cfg","user://primeiro_sonho.cfg"]:
		var cfg := ConfigFile.new()
		if cfg.load(arquivo) != OK and cfg.load(arquivo + ".novo") != OK: continue
		var e := {}
		if cfg.has_section("ilha"):
			var ilha = cfg.get_value("ilha","estado",{})
			if ilha is Dictionary: e.ilha = ilha
		elif cfg.has_section("vale"):
			var vale = cfg.get_value("vale","trecho","")
			e = {"vale":vale,"bagagem":cfg.get_value("vale","bagagem",{})}
		else:
			viagem.arquivo = arquivo
			e = viagem.le()
		if not _valido(e): continue
		if e.get("navio") == "praia":
			e = {"ilha":{"trecho":"praia","bagagem":e.bagagem}}
		alcance = maxi(alcance,capitulo(e))
		var data := FileAccess.get_modified_time(arquivo)
		if data >= recente:
			recente = data
			atual = e
	viagem.arquivo = "user://viagem.cfg"
	carga = equipamento(capitulo(atual))
	carga.merge(atual.get("ilha",atual).get("bagagem",{}),true)
	if atual.has("ilha"): atual.ilha.bagagem = carga
	elif atual.has("bagagem"): atual.bagagem = carga

static func salvar(e: Dictionary) -> void:
	atual = e.duplicate(true)
	if e.get("navio") == "praia":
		atual = {"ilha":{"trecho":"praia","bagagem":atual.bagagem}}
	alcance = maxi(alcance,capitulo(e))
	var chave := _novo(atual)
	carga = atual[chave].bagagem if chave != "" else atual.get("ilha",atual).get("bagagem",carga)
	var cfg := ConfigFile.new()
	cfg.set_value("jogo","versao",1)
	cfg.set_value("jogo","ponto",atual.duplicate(true))
	cfg.set_value("jogo","alcance",alcance)
	cfg.set_value("jogo","carga",carga.duplicate(true))
	# Só o gravador escreve no arquivo temporário. Se o disco atrasar,
	# basta guardar a foto mais recente do progresso para a próxima escrita.
	_trava.lock()
	if _ocupado:
		_pendente = cfg
		_trava.unlock()
		return
	_ocupado = true
	_trava.unlock()
	concluir_gravacao()
	_gravador = Thread.new()
	if _gravador.start(_gravar_fila.bind(cfg)) != OK:
		_gravador = null
		_gravar_fila(cfg)

static func _gravar_fila(cfg: ConfigFile) -> void:
	while cfg != null:
		_escrever(cfg)
		_trava.lock()
		cfg = _pendente
		_pendente = null
		_ocupado = cfg != null
		_trava.unlock()

static func _escrever(cfg: ConfigFile) -> void:
	if cfg.save(ARQUIVO+".novo") != OK or DirAccess.rename_absolute(ProjectSettings.globalize_path(ARQUIVO+".novo"), ProjectSettings.globalize_path(ARQUIVO)) != OK:
		push_warning("Falha ao salvar o capítulo.")

static func inicio(i: int) -> Dictionary:
	if completa and i >= NOMES.size() and i < nomes().size():
		var chave: String = NOVOS[i-NOMES.size()]
		return {chave:{"trecho":_trechos(chave)[0],"bagagem":carga}}
	match i:
		1: return {"passo":&"cidade","trecho":"viagem"}
		2: return {"passo":&"mirante"}
		3: return {"passo":&"mar","hora":2.0}
		4: return {"passo":&"cidade","trecho":"calma"}
		5: return {"navio":"avistar","bagagem":carga}
		6: return {"ilha":{"trecho":"praia","bagagem":carga}}
		7: return {"vale":"poca","bagagem":carga}
	return {"inicio":true}

static func equipamento(i: int) -> Dictionary:
	var itens := {}
	if i >= 1: itens = {"mochila":true,"lanterna":true,"faixa":true,"corda":true,"luneta":true,"comida":true}
	if i >= 2: itens.merge({"espada":true,"escudo":true,"sacos":5,"mantimentos":5})
	if i >= 3: itens.emblema_sol = true
	if i >= 4: itens.medalhao = true
	if i >= 6: itens.merge({"relogio":true,"rumo":true,"sacos":0,"mantimentos":0,"ouro":0},true)
	if i >= 7: itens.amuleto_sonhos = true
	if completa and i >= 4: itens.peixe = true
	if i >= 9: itens.merge({"marca_pai":true,"tatu":true,"carta_molhada":true,"selo_dourado":true})
	if i >= 10: itens.merge({"selo_sol":true,"gaviao":true,"prova_sol":true,"recado_mae":true})
	if i >= 11: itens.merge({"segundo_sonho":true,"plano_pequenos":true})
	if i >= 12: itens.merge({"fortaleza_infiltrada":true,"subsolo_torre":true})
	if i >= 13: itens.merge({"pai_encontrado":true,"emblema_confirmado":true,"levar_prova":true,"pai_preparado":true,"fresta_torre":true})
	if i >= 14: itens.merge({"emblema_encaixado":true,"registro_revelado":true,"elevador_travado":true,"livro_salvo":true,"pai_livre":true,"otavio_preso":true,"guerra_evitada":true})
	return itens

static func escolher(i: int) -> void:
	carga = equipamento(i)
	salvar(inicio(i))

static func avancar(arvore: SceneTree, i: int) -> void:
	salvar(inicio(i))
	automatico = true
	arvore.change_scene_to_file.call_deferred("res://menu/demo.tscn")

# A carta pertence à cena de saída e é liberada junto com ela.
static func carregamento(arvore: SceneTree, titulo: String) -> void:
	var carta := Carregando.new()
	arvore.current_scene.add_child(carta)
	carta.mostra(true,true)
	carta._aviso.text = titulo
	await arvore.process_frame
	await arvore.process_frame
	if titulo == "Navio Fantasma":
		carta.set_meta("navio",await _ler_recurso(carta,"res://story/ship.gd"))
	elif titulo == "Ilha dos Sonhos":
		await preparar_ilha(carta)

# Uma leitura por vez para manter a carta animada mesmo com o disco ocupado.
static func _ler_recurso(carta: Carregando, caminho: String) -> Resource:
	# Como na abertura, compilar o roteiro no fio principal. Na fila ocupada
	# o pedido ficava em 0% mesmo com a carta avançando a cada quadro.
	if caminho == "res://story/ship.gd" or ResourceLoader.has_cached(caminho): return load(caminho)
	if ResourceLoader.load_threaded_request(caminho) != OK: return load(caminho)
	var arvore := carta.get_tree()
	while ResourceLoader.load_threaded_get_status(caminho) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await arvore.process_frame
	return ResourceLoader.load_threaded_get(caminho)

# Reutiliza o catálogo do cenário. Cada recurso lido fica vivo até a montagem.
static func preparar_ilha(carta: Carregando) -> void:
	var montagem = load("res://world/painted/dreams/assembly.gd").new()
	montagem.preparar()
	var caminhos: Array = montagem.caminhos.values()
	montagem.free()
	var dados := "res://world/painted/dreams/data/"
	for nome in ResourceLoader.list_directory(dados):
		if nome.ends_with(".res"): caminhos.append(dados + nome)
	caminhos.append_array(["res://world/painted/dreams/island.tscn","res://story/first_dream.gd"])
	var recursos: Array[Resource] = []
	carta.set_meta("recursos_ilha",recursos)
	var proximo := Time.get_ticks_msec() + 24
	for caminho: String in caminhos:
		recursos.append(await _ler_recurso(carta,caminho))
		if not is_instance_valid(carta) or not carta.is_inside_tree(): return
		carta.anda(.9 * recursos.size() / caminhos.size())
		if Time.get_ticks_msec() >= proximo:
			await carta.get_tree().process_frame
			proximo = Time.get_ticks_msec() + 24
