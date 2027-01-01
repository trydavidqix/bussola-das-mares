class_name Viagem
extends Node
const Trilha = preload("res://music/music.gd")
## Grava sozinha onde a historia vai e devolve o menino a esse ponto. Vive ao lado da historia e so a observa:
## para continuar, conduz a propria historia passo a passo, com o ecra tapado e o tempo acelerado.
signal gravou(passo: StringName)
signal andou(feitos: int, total: int)  ## ao retomar, para a carta de carregamento
const VERSAO := 2
const PASSOS: Array[StringName] = [&"casa", &"pesca", &"peixe", &"encontro", &"com_mamae", &"quarto", &"caminho", &"forja", &"busca", &"regresso", &"vozes", &"livro", &"janela", &"rua", &"subir", &"equipar", &"pier", &"mar", &"farol"]
const DA_VOLTA := {"encontro": &"encontro", "casa": &"com_mamae", "quarto": &"quarto", "caminho": &"caminho", "forja": &"forja", "busca": &"busca", "noite": &"regresso"}
const DA_NOITE := {"vozes": &"vozes", "livro": &"livro", "janela": &"janela", "rua": &"rua", "porta": &"rua", "subir": &"subir", "equipar": &"equipar", "saida": &"equipar", "pier": &"pier"}
const PRESSA := 20.0
const LIMITE := 3600  ## quadros a espera de cada passo
var arquivo := "user://viagem.cfg"
var historia: Node3D
var ligada := false
var _ultimo := {}
var _tempo := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(dt: float) -> void:
	if not ligada: return
	_tempo += dt
	if _tempo >= 1.0:
		_tempo = 0.0
		guarda()
	elif is_instance_valid(historia) and historia.festa != null and historia.volta == null and historia.festa.modo != "fora":
		if historia.festa.modo != _ultimo.get("taverna") or historia.festa.gesto != _ultimo.get("gesto"): guarda()
	elif is_instance_valid(historia) and historia.noite != null and not historia.noite._falando:
		var passo: StringName = DA_NOITE.get(historia.noite.modo, &"")
		if passo != &"" and passo != _ultimo.get("passo"): guarda()


func _notification(o: int) -> void:
	if o == NOTIFICATION_WM_CLOSE_REQUEST and ligada: guarda()


## Le a viagem gravada; vazio se nao ha ou se nao presta
func le() -> Dictionary:
	for nome in [arquivo, arquivo + ".novo"]:
		var c := ConfigFile.new()
		if c.load(nome) != OK: continue
		var e = c.get_value("viagem", "estado", {})
		var versao = c.get_value("viagem", "versao", 0)
		if not versao is int or versao not in [1, VERSAO] or not e is Dictionary: continue
		if versao == 1:
			e.vila_antiga = true
			# A primeira casa pode ser reconstruída só com o passo.
			if e.get("passo") == &"casa": e.merge({"hora":0.0, "dentro":false})
		if e.get("passo") == &"pesca" and e.has("onde"):
			# O cais fica no exterior, inclusive nos pontos sem orientação gravada.
			e.merge({"dentro":false, "guinada":0.0})
		if valido(e): return e
	return {}


static func _numero(v: Variant) -> bool:
	return (v is int or v is float) and is_finite(v)


static func _itens(lista: Variant, permitidos: Array) -> bool:
	if not lista is Array: return false
	var vistos := {}
	for item in lista:
		if item not in permitidos or vistos.has(item): return false
		vistos[item] = true
	return true


## A campanha e a viagem antiga chegam ao mesmo código de retomada.
static func valido(e: Dictionary) -> bool:
	var passo = e.get("passo")
	if passo == &"cidade":
		return e.get("trecho") in ["viagem","amarra","procura","sobe","fala","janela","sai","cais","reparte","socorro","junta","calma"] and _itens(e.get("compras", []), range(5))
	if passo not in PASSOS or not _numero(e.get("hora")): return false
	if passo == &"quarto" and not _itens(e.get("montes"), range(5)): return false
	if passo == &"busca" and not _itens(e.get("pistas"), load("res://world/dad_workshop/workshop.gd").MARCAS): return false
	if passo == &"equipar" and not _itens(e.get("levadas"), load("res://story/night.gd").COISAS.keys()): return false
	if e.has("guia"):
		if not e.guia is Vector3 or not e.guia.is_finite() or not e.get("rota") is Array: return false
		for p in e.rota:
			if not p is Vector2 or not p.is_finite(): return false
	if e.has("taverna"):
		if passo != &"peixe" or e.taverna not in ["sala","cozinha","prato","velas","palmas"]: return false
		if not e.has_all(["onde","apagou","peixe","gesto","pronto","alvo"]): return false
		if e.taverna in ["velas","palmas"] and (not _numero(e.get("tempo")) or not _numero(e.get("sopro"))): return false
	if not e.has("onde"):
		return not e.get("vila_antiga",false) or passo == &"farol" or (passo == &"casa" and not e.get("dentro",false))
	if not e.onde is Vector3 or not e.onde.is_finite() or not _numero(e.get("guinada")): return false
	if passo == &"mar": return e.get("trecho","vela") in ["vela","rumo","luz"]
	return e.get("mico") is Vector3 and e.mico.is_finite() and e.get("dentro") is bool


## Escreve ao lado e so depois troca: uma falha de luz nunca deixa meio ficheiro
func guarda() -> void:
	var e := estado()
	if e.is_empty() or e == _ultimo: return
	if get_tree().has_meta("campanha"): get_tree().get_meta("campanha").call(e)
	else:
		var c := ConfigFile.new(); c.set_value("viagem", "versao", VERSAO); c.set_value("viagem", "estado", e)
		if c.save(arquivo + ".novo") != OK: push_warning("A viagem não foi gravada"); return
		if DirAccess.rename_absolute(ProjectSettings.globalize_path(arquivo + ".novo"), ProjectSettings.globalize_path(arquivo)) != OK: push_warning("A viagem não foi gravada"); return
	var mudou: bool = e.passo != _ultimo.get("passo"); _ultimo = e
	if mudou: gravou.emit(e.passo)


## O ponto da historia agora; vazio a meio de uma cena ou conversa, que voltam a tocar desde o ultimo ponto
func estado() -> Dictionary:
	var h := historia
	if not is_instance_valid(h) or h.em_cena: return {}
	var e := {"hora": snappedf(h.relogio.atual, .01), "onde": h.vila.menino.global_position.snapped(Vector3.ONE * .1), "mico": h.vila.mico.global_position.snapped(Vector3.ONE * .1), "guinada": snappedf(h.vila.camera._guinada, .1), "dentro": h.vila.dentro}
	if h.porto_novo != null: return _estado_cidade()
	if h.ilha != null:
		if h.manha != null: return {}
		if h.ilha.modo == "rasto": e.trecho = "porta"
		elif h.ilha.modo != "navio" or not h.ilha.vistas.is_empty(): return {}
		e.passo = &"farol"
		_sem_lugar(e)
		return e
	if h.mar != null and h.mar.modo in ["vela", "rumo", "luz"]:
		e.passo = &"mar"; e.trecho = h.mar.modo; e.vela = h.mar.barco.posicao_vela
		e.onde = h.mar.barco.global_position; e.guinada = h.mar.barco._guinada
		e.lanterna_acesa = h.mar.rumo.lanterna.acesa
		e.marcas = h.mar.rumo.carta.marcas.duplicate()
		e.peixe = h._peixe; e.levadas = h.noite.levadas.keys(); e.erase("mico"); return e
	if h.noite != null:
		if h.noite._falando or h.noite.dupla._voando or not DA_NOITE.has(h.noite.modo): return {}
		e.passo = DA_NOITE[h.noite.modo]; e.peixe = h._peixe; e.levadas = h.noite.levadas.keys()
		if h.noite.dupla.ativa: e.controle = h.noite.dupla.atual()
		return e
	if h.volta != null:
		var v: Node3D = h.volta
		if v._falando or not DA_VOLTA.has(v.modo) or h.oficina.modo not in [&"fora", &"sala"]: return {}
		e.passo = DA_VOLTA[v.modo]; e.guia = v.mae.position.snapped(Vector3.ONE * .1); e.rota = Array(v._rota); e.oficina = h.oficina.modo == &"sala"; e.pistas = h.oficina.feitas.keys(); e.peixe = h._peixe
		e.montes = range(v.montes.size()).filter(func(i: int) -> bool: return v.montes[i].has_meta(&"feito"))
		if e.passo == &"com_mamae" and e.dentro: return {}
		return e
	if h.festa != null:
		if h.festa.porto == null: return {}
		e.passo = &"encontro" if h.festa.apagou else &"peixe"; e.peixe = h._peixe
		if h.festa.modo != "fora":
			var f: Node = h.festa
			e.passo = &"peixe"; e.taverna = f.modo; e.gesto = f.gesto
			e.apagou = f.apagou; e.pronto = f.pronto; e.alvo = h.tela.alvo.text
			e.onde = h.vila.menino.global_position; e.mico = h.vila.mico.global_position
			if f.em_festa(): e.tempo = f.tempo; e.sopro = f.sopro
		return e
	if h.pesca != null: e.passo = &"pesca"; return e
	if h._guia == null or h._rota.is_empty(): return {}
	e.passo = &"casa"; e.guia = h._guia.position.snapped(Vector3.ONE * .1); e.rota = Array(h._rota); return e


func _sem_lugar(e: Dictionary) -> void:
	for k: String in ["onde", "mico", "guinada", "dentro"]: e.erase(k)


## Leva uma historia acabada de abrir ate ao ponto gravado. Falso se algum passo nao aconteceu.
func retoma(e: Dictionary) -> bool:
	ligada = false; Engine.time_scale = PRESSA; var h := historia; h.pulou = true
	var certo := await _ate(func() -> bool: return not h.em_cena)
	var total := PASSOS.find(&"mar" if e.passo == &"cidade" else e.passo)
	for i in range(1, total + 1):
		if not certo: break
		certo = await _passo(PASSOS[i], e); andou.emit(i, total)
	if certo and e.passo == &"cidade":
		certo = await _retoma_cidade(e)
		Engine.time_scale = 1.0
		_ultimo = {}
		return certo
	Engine.time_scale = 1.0
	if certo:
		await get_tree().process_frame
		if e.get("vila_antiga",false):
			e = e.duplicate(true)
			_migrar(e)
		await _arruma(e)
	_ultimo = {}; return certo


func _exit_tree() -> void:
	if Engine.time_scale == PRESSA: Engine.time_scale = 1.0

func _ate(fim: Callable) -> bool:
	var k := 0
	while not fim.call() and k < LIMITE: await get_tree().process_frame; k += 1
	if k >= LIMITE: push_error("A viagem parou no meio")
	return k < LIMITE


func _passo(nome: StringName, e: Dictionary) -> bool:
	var h := historia; var vila: Node3D = h.vila; var v: Node3D = h.volta; var n: Node3D = h.noite; var ultimo: bool = nome == e.passo
	match nome:
		&"pesca":
			if vila.dentro: vila.mudar(false)
			h._rota.clear(); _poe(vila.menino, vila.ponto("tavern",-.9,4.6,.05)); h._guia.position = vila.ponto("tavern",-.9,3,.05); h._guia.reset_physics_interpolation(); h._chegada()
			return await _ate(func() -> bool: return h.pesca != null)
		&"peixe":
			h._peixe = e.get("peixe", &"pescada"); h._pescou(1); return await _ate(func() -> bool: return h.festa != null and h.festa.porto != null)
		&"encontro":
			h.festa.pronto = true; h.festa.apagou = true; h._depois_da_festa(); h._na_taverna(&"porta"); return h.volta != null
		&"com_mamae": v._leva(v.CASA); v.modo = "casa"
		&"quarto":
			v.modo = "quarto"
			for i: int in (e.montes if ultimo else range(v.montes.size())): v.montes[i].set_meta(&"feito", true); v.montes[i].hide(); v.arrumados += 1
			vila.mudar(true)
		&"caminho": v._leva(v.FORJA); v.modo = "caminho"; vila.mudar(false)
		&"forja": v._rota.clear(); v.mae.position = vila.ponto("smith",12.4,3.35,.05); v.mae.reset_physics_interpolation(); h.oficina.revirada(true); h.oficina.com_chave = true; v.modo = "forja"
		&"busca":
			h.oficina.aberta = true; v.modo = "busca"
			for p: StringName in (e.pistas if ultimo or (e.passo == &"regresso" and e.get("pistas", []).size() == 2) else [&"achado_menino", &"achado_mico"]): h.oficina.recolher(p); v.pistas += 1
		&"regresso": v._leva(v.REGRESSO); v.modo = "noite"; h.relogio.hora(h.porto, 2.0, 0.0)
		&"vozes":
			v.modo = "fim"; h._anoitece(); return h.noite != null and await _ate(func() -> bool: return h.noite.modo == "vozes" and not h.noite._falando)
		&"livro": n.modo = "livro"
		&"janela": vila.trancada = true; n.comecar()
		&"rua": n._foge(); return await _ate(func() -> bool: return n.modo == "rua" and not n._falando)
		&"subir": n._trancada(); return await _ate(func() -> bool: return n.modo == "subir" and not n._falando)
		&"equipar":
			n._entra(); if not await _ate(func() -> bool: return n.modo == "equipar" and not n._falando): return false
			for c: StringName in (e.levadas if ultimo else n.COISAS.keys()): n.levadas[c] = true; n.sala.get_node("item_" + c).hide(); n._veste(c)
			if n.levadas.size() == n.COISAS.size(): n.modo = "saida"
		&"pier": n._sai(); return await _ate(func() -> bool: return n.modo == "pier" and not n._falando)
		&"mar": n._parte(); return await _ate(func() -> bool: return h.mar.modo == "vela")
		&"farol": h.mar.chegou.emit(); return await _ate(func() -> bool: return h.ilha != null and h.ilha.modo == "navio" and not h.ilha._falando)
	return true


## A versão 1 guardava a rua e a rota dos guias na encosta antiga.
## Os interiores continuam iguais por dentro. Na rua retomamos junto do objetivo.
func _migrar(e: Dictionary) -> void:
	var v: Node3D = historia.vila
	e.erase("guia")
	e.erase("rota")
	if e.passo == &"farol": return
	if e.passo == &"mar":
		var mar: Node3D = historia.mar
		var metros := clampf((e.onde.z-112.),0.,265.)
		e.onde = mar.SAIDA + mar.CANAL*metros
		e.guinada = mar.INICIO
		for i in e.get("marcas",[]).size():
			var q: Vector2 = e.marcas[i]
			e.marcas[i] = Vector2(mar.SAIDA.x,mar.SAIDA.z)+(q-Vector2(-2,112)).rotated(-mar.INICIO-PI)
		return
	if e.has("taverna") or e.get("oficina",false) or e.passo == &"equipar":
		e.onde.y += 80.
		e.mico.y += 80.
		return
	if e.get("dentro",false):
		for k in ["onde","mico"]: e[k] = v.converter("home",e[k])
		return
	var lugar := "tavern"
	var x := -.9
	var z := 3.2
	match e.passo:
		&"casa", &"caminho", &"rua":
			lugar = "home"; x = -10.6; z = -12.1
		&"forja", &"busca", &"regresso":
			lugar = "smith"; x = 14.03; z = 2.
		&"pesca", &"peixe", &"pier":
			lugar = "dock"; x = -10.; z = 10.
		&"subir": x = 0.; z = 2.
	e.onde = v.ponto(lugar,x,z)
	e.mico = v.ponto(lugar,x+.68,z+.34)
	e.guinada = v.lotes[lugar].rotation.y
	if e.passo == &"caminho": _poe(historia.volta.mae,v.ponto("home",-8.9,-12,.05))
	if e.passo == &"regresso": _poe(historia.volta.mae,v.ponto("smith",15.7,2.7,.05))


## Lugar, hora, guia e objetivo tal como estavam
func _arruma(e: Dictionary) -> void:
	var h := historia; var vila: Node3D = h.vila; var v: Node3D = h.volta
	h.relogio.hora(h.porto, e.hora, 0.0)
	if e.passo == &"farol" and e.get("trecho") == "porta":
		h.ilha.retomar_na_porta()
	elif e.passo == &"mar" and e.has("onde"):
		var b: Node3D = h.mar.barco; b.global_position = e.onde; b._guinada = e.guinada; b.rotation = Vector3(0, e.guinada, 0); b.velocity = Vector3.ZERO; b.velocidade_plana = 0.0; b.reset_physics_interpolation()
		b.definir_vela(e.get("vela", 0))
		if not e.get("lanterna_acesa", true): h.mar.rumo.lanterna.apagar()
		var carta: Carta = h.mar.rumo.carta
		carta.marcas.clear()
		for marca in e.get("marcas", []):
			if marca is Vector2 and marca.is_finite() and carta.marcas.size() < carta.MAX_MARCAS:
				carta.marcas.append(marca)
		h.mar.modo = e.get("trecho", "vela")
		h.mar.rumo.dicas_ligadas = h.mar.modo in ["rumo", "luz"]
		h.mar.objetivo()
		h.mar.camera._guinada = e.guinada - .5; h.mar.camera.teletransportar()
	elif e.has("taverna"):
		_reabrir_taverna(e)
	elif e.has("onde"):
		if e.get("oficina", false):
			h.oficina.entrar(h.porto); await _ate(func() -> bool: return h.oficina.modo == &"sala")
		elif vila.dentro != e.dentro: vila.mudar(e.dentro)
		_poe(vila.menino, e.onde + Vector3.UP * .05); _poe(vila.mico, e.mico + Vector3.UP * .05)
		if not e.dentro and not e.get("oficina", false): vila.camera._guinada = e.guinada; vila.camera.teletransportar()
	if e.get("controle") == &"mico" and h.noite != null and h.noite.dupla.ativa:
		var dupla: Node = h.noite.dupla
		if dupla.atual() != &"mico":
			dupla._iniciar_voo(&"mico")
			dupla._concluir_voo()
	if e.has("guia"):
		var guia: Node3D = v.mae if v != null else h._guia; guia.position = e.guia; guia.velocity = Vector3.ZERO; guia.reset_physics_interpolation()
		(v if v != null else h)._rota.assign(e.rota)
	await get_tree().physics_frame; await get_tree().physics_frame
	if h.ilha != null: h.ilha.objetivo()
	elif h.noite != null and h.mar.modo == "espera": h.noite.objetivo()
	elif v != null and h.noite == null: v._mostra(); v.objetivo()


func _poe(q: CharacterBody3D, onde: Vector3) -> void:
	q.global_position = onde; q.velocity = Vector3.ZERO; q.reset_physics_interpolation()


func _reabrir_taverna(e: Dictionary) -> void:
	var h := historia
	var f: Node = h.festa
	f.entrar(h.porto)
	if e.taverna != "sala" or e.apagou:
		f.cozinhar(e.peixe)
		f.gesto = e.gesto
		f.pronto = e.pronto
		f.prato.animar(f.gesto, 0.0)
		f.lente.cozinhar(f.gesto, 2.1 if f.pronto else 0.0)
		if f.pronto: f._trocar("prato")
		if e.taverna in ["velas", "palmas"] or e.apagou:
			f.comemorar()
			if e.taverna == "sala": f._concluir()
			else:
				if e.apagou:
					f._trocar("palmas")
					f._apagar()
				f.tempo = e.tempo
				f.sopro = e.sopro
	_poe(h.vila.menino, e.onde)
	_poe(h.vila.mico, e.mico)
	if e.taverna == "sala": f.lente.seguir(f.palco.menino, 0.0)
	h.tela.objetivo(e.alvo)

## A reconstrução acelerada passa por vários capítulos sob a carta.
## Só o ponto onde o jogador recupera o controle deve soar.
func retomar_musica(e: Dictionary) -> void:
	if e.passo == &"cidade":
		match e.trecho:
			"viagem", "amarra": SomDaCena.lugar("mar_aberto")
			"fala", "janela", "sai": SomDaCena.lugar("lareira")
			_: SomDaCena.lugar("mercado","porto")
		match e.trecho:
			"amarra", "procura", "sobe": Trilha.tocar("20-Cidade-dos-Mastros_loop")
			"janela", "sai": Trilha.tocar("21-Passos-Sob-as-Vigas_loop")
			"cais": Trilha.tocar("22-Ele-Esta-Vivo")
			"reparte", "socorro": Trilha.tocar("23-Troco-na-Feira_loop")
			"calma": SomDaCena.lugar("mar_aberto"); Trilha.tocar("24-Aguas-de-Fora_loop")
		return
	match e.get("passo"):
		&"mar": SomDaCena.lugar("mar_aberto")
		&"farol": SomDaCena.lugar("vento_alto")
		&"pesca", &"peixe", &"pier": SomDaCena.lugar("porto")
		&"busca": SomDaCena.lugar("sotao" if historia.oficina.modo == &"sala" else "sol")
		_: SomDaCena.lugar("noite" if e.get("hora",0.0) >= 2.0 else "sol")
	if e.has("taverna"): SomDaCena.lugar("taverna")
	if e.has("taverna"):
		match e.taverna:
			"palmas": if e.tempo >= 2.5: historia.festa.musica_palmas()
			"cozinha": Trilha.tocar("06-Uma-Pitada-de-Sol_loop")
			"velas": if e.get("sopro", -1.0) < 0: Trilha.tocar("07-Mesa-Comprida_loop")
		return
	match e.passo:
		&"casa": if not historia.vila.dentro: Trilha.tocar("04-Rua-das-Redes_loop")
		&"pesca", &"peixe": Trilha.tocar("04-Rua-das-Redes_loop")
		&"encontro", &"com_mamae": Trilha.tocar("08-Na-Volta-pra-Casa")
		&"busca": Trilha.tocar("09-Cinzas-na-Oficina_loop")
		&"regresso": Trilha.tocar("10-Depois-do-Sol_loop")
		&"janela", &"rua", &"subir", &"equipar": Trilha.tocar("12-Pela-Janela_loop")
		&"pier": if historia.noite.pista() != "barco": Trilha.tocar("12-Pela-Janela_loop")
		&"mar": if e.get("trecho", "vela") != "vela": Trilha.tocar("13-Alem-do-Molhe")
		&"farol": Trilha.tocar("15-A-Escada-Partida_loop")


# Guardar objetivos e compras, não a posição no meio de um salto.
func _estado_cidade() -> Dictionary:
	var h := historia
	var parte: Node = h.baleia if h.baleia else (h.preparativos if h.preparativos else (h.ferraria if h.ferraria else h.porto_novo))
	if parte._falando or parte.dupla._voando or parte.modo in ["fim","parte"]: return {}
	var e := {"passo": &"cidade", "trecho": parte.modo, "hora": 0.0}
	if parte == h.baleia: return e if parte.modo == "calma" else {}
	if parte == h.porto_novo:
		if parte.modo == "espera": e.trecho = "viagem"
		e.sabe = parte.sabe
	if parte == h.ferraria and parte.modo == "sobe": e.trecho = "janela"
	if parte == h.preparativos:
		e.espiou = parte.espiou
		e.serve = parte.serve
		e.compras = []
		for i in parte.sacos.size():
			if parte.sacos[i].has_meta(&"foi"): e.compras.append(i)
	return e


func _retoma_cidade(e: Dictionary) -> bool:
	var h := historia
	var trecho: String = e.get("trecho","viagem")
	await entrar_cidade()
	var c: Node = h.porto_novo
	return await _trecho_cidade(h,c,trecho,e)


func entrar_cidade() -> void:
	var h := historia
	if h.mar.chegou.is_connected(h._avista): h.mar.chegou.disconnect(h._avista)
	h.mar.devolve_direcional()
	for pose in h.mar._poses: pose.queue_free()
	h.mar._poses.clear()
	h.mar.barco.desembarcar()
	h.mar.modo = "espera"
	await h._segue_viagem()


func _trecho_cidade(h: Node, c: Node, trecho: String, e: Dictionary) -> bool:
	if not c or not await _ate(func(): return not c._falando): return false
	if trecho == "viagem": return true
	await c._atraca()
	if trecho == "amarra": return true
	await c._amarra()
	if trecho in ["procura","sobe"]:
		c.sabe = e.get("sabe",trecho=="sobe")
		c.modo = trecho
		c.objetivo()
		return await _piso()
	c.modo = "fim"
	h._na_ferraria()
	var f: Node = h.ferraria
	if not await _ate(func(): return f.modo=="fala" and not f._falando): return false
	if trecho == "fala": return await _piso()
	if trecho in ["janela","sai"]:
		f.modo = "sobe" if trecho == "janela" else "sai"
		f._poe(h.vila.menino,f._marca(f.forja,"menino"))
		f._poe(h.vila.mico,f._marca(f.forja,"mico"))
		h.vila.camera.teletransportar()
		f.objetivo()
		return await _piso()
	await f._sai_da_ferraria()
	if trecho == "cais": return await _piso()
	await f._horizonte()
	if not await _ate(func(): return h.preparativos and h.preparativos.modo=="reparte" and h.preparativos.dupla.atual()==&"mico" and not h.preparativos.dupla._voando): return false
	var a: Node = h.preparativos
	a.espiou = e.get("espiou",false)
	a.serve = e.get("serve",false)
	if a.espiou:
		for soldado in a.soldados: soldado.queue_free()
		a.soldados.clear()
	for i in e.get("compras",range(5) if trecho=="calma" else []):
		var s: Node3D = a.sacos[i]
		s.set_meta(&"foi",true)
		s.remove_meta(&"y")
		s.hide()
		a._moeda(s.position-Vector3.UP*.13)
		a.itens += 1
	a.objetivo()
	if trecho == "reparte": return await _piso()
	await a._apuros()
	if trecho == "socorro": return await _piso()
	a.dupla.controlar(&"menino")
	if not await _ate(func(): return a.dupla.atual()==&"menino" and not a.dupla._voando): return false
	await a._explica()
	if trecho == "junta": return await _piso()
	await a._parte()
	return await _ate(func(): return h.baleia and h.baleia.modo=="calma")


func _piso() -> bool:
	return await _ate(func(): return historia.vila.menino.is_on_floor() and historia.vila.mico.is_on_floor())
