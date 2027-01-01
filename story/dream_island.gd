extends Node3D
signal cena_iniciada(numero: int)
signal sonhou(bagagem: Dictionary)
const Trilha = preload("res://music/music.gd")
const Arena = preload("dream_arena.gd")
const SAVE = "user://sonhos.cfg"
const TRECHOS = ["praia","porta","catacumba","luta","enseada","noite"]
const ARVORE = Vector3(60.6,10,-105.35)
const POUSO = Vector3(620.84,60.7,-20.4)
const Solas := preload("res://characters/motions/soles.gd")
const Manha := preload("res://story/morning.gd")
const Mar := preload("res://story/sea.gd")

# A mistura do jogo só aplica os dois braços ao fim da avaliação do esqueleto.
# Ler aqui as mãos finais, depois de PoseAlvo, antes de a pose ser restaurada.
class Apoio extends SkeletonModifier3D:
	var item: Node3D
	var ajuste := Vector3.ZERO
	var com_canudo := false
	var angulo := 0.
	func _process_modification_with_delta(_dt: float) -> void:
		if not is_instance_valid(item) or not item.is_visible_in_tree(): return
		var esq := get_skeleton()
		var a := esq.get_bone_global_pose(OssosBussola.id(esq,&"maoE")).origin
		var b := esq.get_bone_global_pose(OssosBussola.id(esq,&"maoD")).origin
		var pose := Transform3D(Basis(Vector3.RIGHT,angulo),(a+b)*.5+ajuste)
		if com_canudo:
			# Seguir a respiração só em profundidade, sem perder o apoio nas palmas.
			var boca := esq.get_bone_global_pose(esq.find_bone(&"Head"))*Vector3(-.023126,.050544,.073433)
			var ponta := pose*Vector3(-.009147,.233,-.05588)
			pose.origin.z += boca.z-ponta.z
		item.global_transform = esq.global_transform*pose
		if com_canudo: item.scale *= .098

var joia := Apoio.new()

var ilha
var locais
var portal
var manete
var amuleto
var bagagem: Dictionary
var luta
var preparada
var dupla := Dupla.new()
var j: Jogador
var m: Companheiro
var tela := Legenda.new()
var discos := [1,3,2]
var cocos := []
var trecho := "praia"
var apontador := Label.new()
var pad := false
var subindo := false
var inicio_subida: Vector3
var alvo_subida: Node3D
var progresso := 0.
var acesa := false
var curva := false
var luz_porta: OmniLight3D
var refeicao := Node3D.new()
var examina := PoseAlvo.new()
var segurar := PoseAlvo.new()
var maos := preload("dream_caju_hands.gd").new()
var partida_salto := Vector3.ZERO
var centro_salto := Vector3.ZERO
var examinando := false
var plano := Camera3D.new()
var cena := 25
var etapa := "sacos"
var colheu := false
var segura := false
var em_cena := false
var espera := 0.
var texto := 0.
var intervalo := 0.
var inicio_vista := Vector3.ZERO
var lumina: OmniLight3D
var sono: Ator
var entrada_trilha := false
var crocodilo
var quedas_ruina := 0
var viu_raizes := false
var fala_apos := []
var vinheta := ""
var ultimo_objetivo := ""
var foi_lanterna := false


## Conectar a zarpou com abrir.bind(arvore) em chamada diferida.
static func abrir(mochila: Dictionary, arvore: SceneTree, destino := "praia", salvo := {}) -> Node:
	var mapa = load("res://world/painted/dreams/island.tscn").instantiate()
	var historia = new()
	mapa.historia = historia
	historia.bagagem = mochila.duplicate(true)
	var anterior := arvore.current_scene
	if anterior:
		arvore.root.remove_child(anterior)
		anterior.queue_free()
	arvore.root.add_child(mapa)
	arvore.current_scene = mapa
	mapa.add_child(historia)
	historia.comecar(mapa,destino,salvo)
	if arvore.has_meta("campanha"):
		var sonho = load("res://story/first_dream.gd")
		var previa = sonho.preparar(historia)
		historia.sonhou.connect(sonho.abrir.bind(arvore,"poca",previa), CONNECT_DEFERRED | CONNECT_ONE_SHOT)
	return historia

static func continuar(arvore: SceneTree) -> Node:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE)!=OK: return null
	var e: Dictionary = cfg.get_value("ilha","estado",{})
	if e.get("trecho") not in TRECHOS: return null
	return abrir(e.bagagem,arvore,e.trecho,e)

func guardar(onde: String):
	trecho = onde
	var cfg := ConfigFile.new()
	cfg.set_value("ilha","estado",{"trecho":onde,"bagagem":bagagem,"colheu":colheu,"cocos":cocos,"etapa":etapa,"discos":discos,"quedas_ruina":quedas_ruina})
	if get_tree().has_meta("campanha"):
		get_tree().get_meta("campanha").call({"ilha":cfg.get_value("ilha","estado")})
		return
	if cfg.save(SAVE+".novo")==OK:
		var erro := DirAccess.rename_absolute(ProjectSettings.globalize_path(SAVE+".novo"),ProjectSettings.globalize_path(SAVE))
		if erro: push_warning("Não foi possível registrar a chegada.")

func comecar(mapa,destino,salvo):
	ilha = mapa
	locais = ilha.montagem
	portal = locais.get_node("Ruina/Portal")
	luz_porta = locais._luz(portal,Vector3(0,2.1,1.),"ffd184",0.,4.5)
	manete = locais.get_node("Ruina/Alavanca/Punho")
	amuleto = locais.get_node("Catacumba/amuleto180")
	amuleto.rotation.y = -.4
	j = ilha.menino
	m = ilha.mico
	add_child(refeicao)
	add_child(dupla)
	dupla.preparar(j,m,ilha.camera)
	dupla.ativa = true
	tela.preparar_apontador(apontador)
	add_child(tela)
	tela.preto.color.a = 1.
	tela.escurece(0.,.35)
	add_child(plano)
	plano.near = .045
	plano.fov = 54.
	plano.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	dupla.pode_trocar = _pode_trocar
	dupla.trocou.connect(_troca)

	for a in [["sonhos_luz",KEY_L,JOY_BUTTON_Y],["anel1",KEY_1,JOY_BUTTON_DPAD_LEFT],["anel2",KEY_2,JOY_BUTTON_DPAD_UP],["anel3",KEY_3,JOY_BUTTON_DPAD_RIGHT],["sonhos_pular",KEY_ESCAPE,JOY_BUTTON_START]]:
		Dupla._criar_acao(a[0],.2,[Dupla._tecla(a[1]),Dupla._botao_controle(a[2])])
	var modelo := j.corpo as ModeloPersonagem
	examina.alvo = Manha.TRABALHA.merged({&"antebracoE": Vector3(-.32,.42,.8),&"antebracoD": Vector3(.32,.42,.8)},true)
	examina.cabeca = Vector3(.3,0,0)
	modelo.esqueleto.add_child(examina)
	modelo.esqueleto.add_child(joia)
	var esq_mico := m.corpo.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	esq_mico.add_child(segurar)
	maos.manete = manete
	maos.joia = amuleto
	maos.caju = m
	maos.ilha = self
	m.mudou_estado.connect(_ao_sentado)
	esq_mico.add_child(maos)
	maos.longa = maos.cauda_longa()
	segurar.alvo = {&"bracoE": Vector3(.22,-.23,1.), &"bracoD": Vector3(-.22,-.23,1.), &"antebracoE": Vector3(-.2,.88,1.), &"antebracoD": Vector3(.2,.88,1.)}

	_equipar(modelo)
	var indice = TRECHOS.find(destino)
	# Um save antigo nos discos já ultrapassou o encontro.
	quedas_ruina = salvo.get("quedas_ruina",-1 if indice>1 or (indice==1 and salvo.get("etapa")=="ruina") else 0)
	colheu = salvo.get("colheu",indice>0)
	cocos = salvo.get("cocos",[2,3] if indice>0 else [])
	discos = salvo.get("discos",[0,0,0] if indice>=2 else discos)
	for i in 3: portal.girar(i,90*discos[i],discos[i]==0)
	if indice>=2:
		portal.abrir(1.)
		luz_porta.light_energy = 1.4
	if indice>=3 or salvo.get("etapa")=="escada":
		amuleto.hide()
		bagagem.amuleto_sonhos = true
	# A saída da galeria termina em luz, fora da malha da ilha.
	# O limite mantém a dupla no piso mesmo quando passa direto pela joia.
	for x in [641.2,600.]:
		var limite := StaticBody3D.new()
		var forma := CollisionShape3D.new()
		var caixa := BoxShape3D.new()
		caixa.size = Vector3(.35,9,7) if x>640 else Vector3(7,9,.35)
		forma.shape = caixa
		limite.position = Vector3(x,63,-18 if x>640 else 2.)
		limite.add_child(forma)
		add_child(limite)
	if indice<4:
		preparada = Arena.new()
		add_child(preparada)
		preparada.preparar(ilha)
	if indice>=4:
		ilha.afastar(1.)
		ilha.hora(1.16)
	match destino:
		"praia":
			etapa = salvo.get("etapa","sacos")
			if etapa=="sacos": dizer("Você","Chegamos... Essa deve ser a Ilha dos Sonhos.")
		"porta":
			locais._passar(Vector3(-32,6.1,29),PI,false)
			_avanca(26,"ruina")
		"catacumba":
			var passou = salvo.get("etapa")=="escada"
			locais._passar(Vector3(621,60.1,-18) if passou else Vector3(600,60.1,0),-PI/2 if passou else 0.,true)
			_avanca(27,"escada" if passou else "galeria")
			acesa = passou
			locais.lampiao.visible = acesa
		"luta":
			locais._passar(Vector3(101,10.1,-65),0.,false)
			_avanca(28,"trilha")
		"enseada","noite":
			locais._passar(Vector3(58,10.1,-104) if destino=="noite" else Vector3(98,10.1,-76),-PI/2 if destino=="noite" else 1.,false)
			_avanca(29,"abrigo")
	_ambientar()
	guardar(destino)

func _ambientar():
	if locais.interior:
		SomDaCena.lugar("torre")
		Trilha.tocar("11-O-Livro-e-a-Agulha_loop")
	elif cena<27:
		SomDaCena.lugar("mar_praia")
		Trilha.tocar("06-Uma-Pitada-de-Sol_loop")
	elif cena==29:
		SomDaCena.lugar("noite")
		Trilha.tocar("10-Depois-do-Sol_loop")
	else:
		SomDaCena.lugar("vento_alto")
		Trilha.tocar()

func face_da_praia(p: Vector2) -> Plane:
	var n := Vector3(ilha.altura(p.x-.5,p.y)-ilha.altura(p.x+.5,p.y),1,ilha.altura(p.x,p.y-.5)-ilha.altura(p.x,p.y+.5))
	return Plane(n.normalized(),Vector3(p.x,ilha.altura(p.x,p.y),p.y))

func _equipar(modelo: ModeloPersonagem) -> void:
	const CAMINHO := "res://player/equipment/equipment.gd"
	if ResourceLoader.exists(CAMINHO) and not j.has_node("Equipamento"):
		var e: Node = load(CAMINHO).new()
		e.name = "Equipamento"
		j.add_child(e)
		for item in [&"mochila",&"faixa"]: e.vestir(modelo,item)

func _pode_trocar() -> bool:
	return not (is_instance_valid(crocodilo) and crocodilo.ativo) and not em_cena and not subindo and etapa not in ["sacos","luta","fim"] and not (segura and dupla.atual()==&"menino")

func _troca(quem: StringName) -> void:
	if quem==&"mico" and etapa=="colheita" and cocos.size()<2: dizer("Mico","Deixa os cocos comigo!")
	if quem==&"mico" and etapa=="ruina": dizer("Mico","Eu seguro a alavanca. Você gira os discos!")
	if segura and quem==&"menino": dizer("Você","Os desenhos da parede mostram a ordem certa.")

func dizer(quem: String, fala: String) -> void:
	tela.diz(quem,fala)
	texto = clampf(fala.length()*.065,2.1,4.6)

func _avanca(n: int, novo: String) -> void:
	cena = n
	etapa = novo
	cena_iniciada.emit(n)


func _nos_discos() -> bool:
	return _perto(j,portal.position,4.6)

func _input(e):
	# Na porta, o direcional gira os discos sem afastar o menino.
	if e is InputEventJoypadButton and e.pressed and segura and dupla.atual()==&"menino" and _nos_discos():
		match e.button_index:
			JOY_BUTTON_DPAD_LEFT: Input.action_release(&"mover_esquerda")
			JOY_BUTTON_DPAD_UP: Input.action_release(&"mover_frente")
			JOY_BUTTON_DPAD_RIGHT: Input.action_release(&"mover_direita")
	if e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value)>.2): pad = true
	if e is InputEventKey: pad = false
	if em_cena: tela.pular.text = "Start   Pular cena" if pad else "Esc   Pular cena"

func _perto(corpo,alvo,r := 2.3):
	return corpo.position.distance_to(alvo)<r

func _mais_perto(prefixo,quantidade,corpo):
	var melhor
	for i in range(1,quantidade+1):
		if i in cocos and prefixo=="Coqueiro": continue
		var planta = locais.get_node("Praia/"+prefixo+str(i))
		if not melhor or corpo.position.distance_to(planta.position)<corpo.position.distance_to(melhor.position): melhor = planta
	return melhor

func _guia(p: Vector3, frase: String, corpo):
	tela.apontar(apontador, p, corpo)
	if pad: frase = frase.replace("E   ","X   ").replace("Q   ","LB   ").replace("L   ","Y   ")
	if frase!=ultimo_objetivo:
		ultimo_objetivo = frase
		tela.objetivo(frase)
		tela.alvo.text = frase

func _physics_process(dt: float):
	intervalo = maxf(0.,intervalo-dt)
	texto -= dt
	if texto<=0. and tela.caixa.visible:
		tela.diz("","")
		if not fala_apos.is_empty():
			var f: Array = fala_apos.pop_front()
			dizer(f[0],f[1])
	var esc := Input.is_action_just_pressed(&"sonhos_pular")
	if em_cena:
		espera -= dt
		if esc or espera<=0.: _fim_cena()
		return
	if esc:
		texto = 0.
		fala_apos.clear()

	if etapa=="fim": return
	if etapa=="luta":
		if luta and luta.jogo.a.estado==luta.jogo.a.FIM:
			_passagem()
		return
	if subindo:
		_escalar(dt)
		return
	if dupla._voando: return
	var mico := dupla.atual()==&"mico"
	var corpo: CharacterBody3D = m if mico else j
	var agir := Input.is_action_just_pressed("agir")
	var p: Vector3
	match etapa:
		"sacos":
			p = locais.get_node("Praia/saco_vazio10").position
			_guia(p,"E   Confira os sacos na areia",j)
			if agir and _perto(j,p) and j.is_on_floor():
				etapa = "colheita"
				guardar("praia")
				_corte("sacos",6.5,p+Vector3(-2,1.6,2.3),p.lerp(j.position,.55)+Vector3.UP*.43)
				j.angulo_frente = atan2(j.position.x-p.x,j.position.z-p.z)
				j.corpo.rotation.y = j.angulo_frente
				_acomodar(_chao(j.position+Vector3(.8,0,.03)),p)
				j.get_node("Animador").gesto(&"mochila")
				SomDaCena.tocar("equipar",j.position)
				dizer("Mico","Nem uma casa... E nenhum saco de comida sobrou.")
				fala_apos = [["Você","Primeiro a gente come. Depois procura o papai."]]
		"colheita":
			if cocos.size()<2 and (mico or colheu):
				var arvore = _mais_perto("Coqueiro",4,corpo)
				_guia(arvore.position,("E   Suba para derrubar um coco   %d/2" % cocos.size()) if mico else "Q   Troque para o Caju",corpo)
				if mico and agir and _perto(m,arvore.position): _subir(arvore)
			elif not colheu:
				var fruta = _mais_perto("Fruteira",5,corpo)
				_guia(fruta.position,"Q   Volte para o menino" if mico else "E   Colha as frutas vermelhas",corpo)
				if not mico and agir and _perto(j,fruta.position,2.7):
					colheu = true
					fruta.soltar("Fruta0").queue_free()
					SomDaCena.tocar("fruta_impacto",j.position)
					j.get_node("Animador").gesto(&"pegar")
					dizer("Você","Frutas docinhas! Vem cá ver!")
					guardar("praia")
			else:
				p = locais.get_node("Praia/folha9").position
				_guia(p,"Q   Volte para o menino" if mico else "E   Comam juntos na folha de bananeira",corpo)
				if not mico and agir and _perto(j,p): _comer(p)
		"ruina":
			if quedas_ruina>=0:
				if not crocodilo:
					crocodilo = preload("res://combat/bosses/ruin_crocodile.gd").new()
					crocodilo.ligar(self)
				if crocodilo.atualizar(dt): return
			_porta(mico,agir,corpo)
		"galeria","escada":
			if not locais.interior:
				_guia(portal.position,"Q   Volte para o menino" if mico else "Entre pela porta",corpo)
				if not mico and absf(j.position.x-portal.position.x)<1.5 and j.position.z>38.94 and j.position.z<40. and j.position.y<7.5:
					curva = false
					locais._passar(Vector3(600,60.09,0),0.,true)
					_ambientar()
					_luz(false)
				return
			if not curva and corpo.position.z< -17.5:
				curva = true
				create_tween().tween_property(ilha.camera,"_guinada",-PI/2,1.1).set_trans(Tween.TRANS_SINE)
			if not mico and Input.is_action_just_pressed("sonhos_luz"): _luz(not acesa)
			var escada := etapa=="escada"
			p = Vector3(639.4,63.2,-18) if escada else amuleto.position
			if j.position.z> -16.: p = Vector3(600,60,-18)
			var dica = "Suba os degraus e saia ao sol" if escada else "E   Examine o brilho junto aos ossos"
			_guia(p,"Q   Volte para o menino" if mico else dica if acesa else "L   Acenda a lanterna de óleo",corpo)
			if mico: return
			if j.position.z>1.3:
				_luz(false)
				locais._passar(Vector3(-32.28,6.1,37.4),0.,false)
				_ambientar()
			elif not escada:
				if j.position.z< -3 and not foi_lanterna and acesa:
					foi_lanterna = true
					dizer("Mico","Argh, teia de aranha no meu nariz!")
					fala_apos = [["Você","Fica perto da lanterna. Só tem pedras velhas aqui."]]
				if agir and acesa and _perto(j,amuleto.position,2.95): _recolher()
			elif j.position.x>639.35:
				_luz(false)
				locais._passar(Vector3(110.5,9.82,-39),-PI/2,false)
				_avanca(28,"trilha")
				guardar("luta")
				_ambientar()
		"trilha":
			p = ilha.marcas.arena.position
			_guia(p,"Q   Volte para o menino" if mico else "Siga a trilha do desfiladeiro",corpo)
			if not mico and _perto(j,p,12.):
				preparada.show()
				preparada.jogo.menino.hide()
				preparada.jogo.caju.hide()
				_corte("alerta",9.6,p+Vector3(3.2,2.4,6.1),p+Vector3.UP)
				dizer("Mico","Espera! Aquela pedra acabou de piscar!")
				fala_apos = [["Você","É um bicho de pedra! Atrás de mim!"]]
		"abrigo":
			if not mico and not viu_raizes and j.position.x<59.8 and _perto(j,ARVORE,5.4):
				viu_raizes = true
				create_tween().tween_property(ilha.camera,"_guinada",ilha.camera._guinada+angle_difference(ilha.camera._guinada,-1.23),.65).set_trans(Tween.TRANS_SINE)
			_guia(ARVORE,"Q   Volte para o menino" if mico else "E   Descanse entre as raízes da árvore",corpo)
			if _perto(j,ARVORE,6.) and trecho!="noite": guardar("noite")
			if not mico and agir and _perto(j,ARVORE,2.7) and j.is_on_floor(): _deitar()

func _subir(alvo):
	subindo = true
	SomDaCena.tocar("escalar",m.position)
	m.set_meta("escalada","parede")
	m.set_meta("escalada_vel",Vector2(0,1.9))
	progresso = 0.
	inicio_subida = m.position
	alvo_subida = alvo
	dupla._controle_mico.set_physics_process(false)
	m.velocity = Vector3.ZERO
	m._definir_estado(Companheiro.Estado.PULANDO)
	apontador.hide()
	tela.objetivo("")
	ultimo_objetivo = ""

func _escalar(dt):
	progresso += dt
	var muro = alvo_subida==manete
	var topo: Vector3 = manete.global_position+Vector3(0,0,-.43) if muro else alvo_subida.to_global(Vector3(1.,3.54,.22))
	var entrada := smoothstep(0.,.42,progresso)
	var u := smoothstep(.42,2.2,progresso)
	m.angulo_frente = PI if muro else alvo_subida.rotation.y
	m.corpo.rotation.y = m.angulo_frente
	if muro:
		var borda := smoothstep(1.76,2.2,progresso)
		var apoio := Vector3(topo.x,lerpf(6.,topo.y,u),topo.z-.22*(1.-borda))
		apoio.y += .31*sin(PI*smoothstep(1.45,2.2,progresso))
		m.position = inicio_subida.lerp(apoio,entrada)
		var foco := m.position+Vector3.UP*.48
		plano.environment = ilha.camera.camera.environment
		plano.look_at_from_position(foco+Vector3(2.,.85,-2.35),foco)
		plano.make_current()
		if u<1.: return
	else:
		if progresso>=2.2 and progresso-dt<2.2:
			alvo_subida.soltar("Coco0")
			m.set_meta("escalada_vel",Vector2(0,-1.9))
		var volta := smoothstep(2.26,3.83,progresso)
		var y := 3.18*(u-volta)
		m.position = inicio_subida.lerp(alvo_subida.to_global(maos.tronco(y+.265)+Vector3(0,-.265,.113)),entrada)
		var centro := m.position+Vector3.UP*.31
		plano.environment = ilha.camera.camera.environment
		plano.look_at_from_position(centro+alvo_subida.global_basis*Vector3(-1.28,.17-.75*u*(1.-volta),.56),centro)
		# A lente fica por dentro das folhas mais próximas, sem cortar a cauda.
		plano.near = centro.distance_to(plano.position)-.39
		plano.make_current()
		if progresso<3.83: return
		plano.near = .045
		ilha.camera.camera.make_current()
	subindo = false
	m.set_meta("escalada","")
	m.set_meta("escalada_vel",Vector2.ZERO)
	if muro:
		ilha.camera.camera.make_current()
		segura = true
		dupla.ocupar(&"mico",true)
		_acomodar(topo,manete.global_position)
		m.velocity.y = -1.
		m.move_and_slide()
		var puxar := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
		puxar.tween_property(segurar,"peso",1.,.33)
		puxar.tween_property(maos,"peso",1.,.14).set_delay(.31)
		puxar.tween_property(manete,"rotation:x",.37,.45)
		dizer("Mico","Pronto! Vai rápido, isso pesa!")
	else:
		cocos.append(int(str(alvo_subida.name).right(1)))
		dupla._controle_mico.set_physics_process(true)
		guardar("praia")
		if cocos.size()==2:
			_corte("mirante",10.,topo+Vector3(0,2.7,1),portal.position)
			dizer("Mico","Ei! Do outro lado da pedra tem uma enseada!")
			fala_apos = [["Mico","Parece resto de acampamento... mas o paredão fecha tudo!"]]

func _chao(p: Vector3):
	return Vector3(p.x,ilha.altura(p.x,p.z),p.z)

func _comer(centro: Vector3):
	_corte("comer",7.8,centro+Vector3(.7,1.08,2.55),centro+Vector3.UP*.43)
	sono = Ator.criar("menino",Color(.87,.55,.4),.65)
	add_child(sono)
	sono.de_pe(_chao(centro+Vector3(-.69,0,-.64))+Vector3.UP*.005,centro)
	# Aproximar as duas palmas do bojo sem mudar a mão do personagem.
	var beber_sentado := Mar.SENTADO.merged(Manha.BOCA,true)
	beber_sentado[&"antebracoE"] = Vector3(-.51,1.,.35)
	beber_sentado[&"antebracoD"] = Vector3(.51,1.,.35)
	for lado in ["E","D"]:
		var x := 1. if lado=="E" else -1.
		beber_sentado["coxa"+lado] = Vector3(.38*x,.5,1.)
		beber_sentado["canela"+lado] = Vector3(-.12*x,-1.,.86)
	sono.posar(beber_sentado)
	sono.assenta()
	var beber := Apoio.new()
	for i in 4:
		var fruta = locais.get_node("Praia/Fruteira1/Fruta1/Arte").duplicate()
		refeicao.add_child(fruta)
		fruta.position = centro+Vector3(-.25+i*.18,.082,.084 if i%2 else -.066)
		fruta.rotation.y = i*1.72
	beber.item = locais.get_node("Praia/Coqueiro1/Coco1/Arte").duplicate()
	sono.add_child(beber.item)
	beber.com_canudo = true
	beber.ajuste = Vector3(-.00227,-.071,.102643)
	beber.angulo = -.718
	sono.corpo.esqueleto.add_child(beber)
	j.hide()
	_sentar(_chao(centro+Vector3(.48,0,-.64)),centro)
	dizer("Você","Água de coco geladinha! Melhor que tesouro fantasma.")
	fala_apos = [["Mico","Bem melhor! Vamos achar um caminho pela mata."]]


func _acomodar(p: Vector3, olhar: Vector3) -> void:
	if m.estado==Companheiro.Estado.NAS_COSTAS: m._descer_das_costas()
	m._definir_estado(Companheiro.Estado.PARADO)
	m.position = p
	m.velocity = Vector3.ZERO
	m.velocidade_plana = 0.
	m.angulo_frente = atan2(p.x-olhar.x,p.z-olhar.z)
	m.corpo.rotation.y = m.angulo_frente
	# Uma mudança de marca pode ser menor que um passo. Refaça os
	# contatos no destino para as solas não puxarem o quadril para trás.
	var apoio := m.corpo.esqueleto.get_node_or_null("Apoio") as Solas
	if apoio: apoio.ultima = Vector3.INF
	m.reset_physics_interpolation()

func _sentar(p: Vector3, olhar: Vector3) -> void:
	_acomodar(p+Vector3.UP*maos.altura_sentado(),olhar)
	m._definir_estado(Companheiro.Estado.SENTADO)

func _ao_sentado(estado: int) -> void:
	if estado!=Companheiro.Estado.SENTADO: return
	# Avaliar a primeira pose no mesmo quadro em que se solta a passada.
	var animador: Animador = m.get_node("Animador")
	animador.reprodutor.play(animador.resolver_clipe(&"sentar"),0.)
	animador.reprodutor.advance(0.)


func _porta(mico,agir,corpo):
	var perto = _perto(j,portal.position,10.)
	if not entrada_trilha and perto and not mico:
		entrada_trilha = true
		_corte("chegada",8.,Vector3(-32,8.4,29),Vector3(-30,8,39))
		dizer("Você","Uma porta antiga na pedra! Pode atravessar o paredão!")
		fala_apos = [["Mico","Os discos não mexem. Olha a alavanca lá em cima!"]]
		return
	if mico:
		_guia(manete.global_position,"Q   Volte para o menino (Caju segura)" if segura else "E   Suba a coluna da alavanca",m)
		if agir and not segura and _perto(m,manete.global_position,3.65): _subir(manete)
		return
	if not segura:
		_guia(portal.position,"Q   Troque para o Caju" if perto else "Siga a trilha até a porta de pedra",corpo)
		return
	if not _nos_discos():
		_guia(portal.position,"Aproxime-se da porta de pedra",j)
		return
	var botoes := ["←", "↑", "→"] if pad else ["1", "2", "3"]
	_guia(portal.position,"Gire até acender    %s Sol    %s Lua    %s Estrelas" % botoes,j)
	if intervalo>0.: return
	for i in 3:
		if not Input.is_action_just_pressed("anel%d" % (i+1)): continue
		intervalo = .26
		j.get_node("Animador").gesto(&"pegar")
		discos[i] = (discos[i]+1)%4
		portal.girar(i,90,discos[i]==0)
		SomDaCena.tocar("pedra_impacto",portal.position,-5.)
		if discos.count(0)==3:
			_corte("porta",9.8,Vector3(-31.5,8.65,29.3),Vector3(-30.25,7.65,39))
			dizer("Mico","Abriu! Somos uma dupla e tanto!")
			fala_apos = [["Você","Acende a lanterna. Está bem escuro lá dentro."]]
		else: guardar("porta")
		break

func _luz(sim: bool):
	locais.lampiao.visible = sim
	if acesa == sim: return
	acesa = sim
	SomDaCena.tocar("lanterna_acender" if sim else "lanterna_apagar",j.position)

func _recolher():
	partida_salto = Vector3(620.7,60,-18.5)
	j.position = Vector3(619.1,60,-19.05)
	j.reset_physics_interpolation()
	centro_salto = (partida_salto+POUSO+j.position)/3.+Vector3.UP*.61
	_corte("joia",14.,centro_salto+Vector3(.13,1.39,2.91),centro_salto)
	j.angulo_frente = atan2(j.position.x-amuleto.position.x,j.position.z-amuleto.position.z)
	j.corpo.rotation.y = j.angulo_frente
	_acomodar(partida_salto,POUSO)
	m._definir_estado(Companheiro.Estado.PULANDO)
	tela.diz("","")
	fala_apos.clear()
	examinando = false
	bagagem["amuleto_sonhos"] = true

func _descoberta() -> void:
	var t := 14.-espera
	var u := clampf((t-.05)/.84,0.,1.)
	var pouso: Vector3 = POUSO
	m.position = partida_salto.lerp(pouso,u)+Vector3.UP*(3.28*u*(1.-u))
	m.velocity.y = 3.9*(1.-2.*u) if u<1. else 0.
	if u>=1. and m.estado==Companheiro.Estado.PULANDO:
		_acomodar(pouso,amuleto.position)
		dizer("Mico","Ei! Tem um brilho ali do lado dos ossos!")
	maos.indicar = smoothstep(.92,1.22,t)*(1.-smoothstep(2.26,2.59,t))
	var v := smoothstep(1.96,3.22,t)
	plano.position = inicio_vista.lerp(j.position+Vector3(1.7,1.3,-.88),v)
	plano.look_at(centro_salto.lerp(j.position+Vector3(0,.73,-.23),v))
	if t<2.57 or examinando: return
	examinando = true
	SomDaCena.tocar("achado",j.position)
	dizer("Você","Um amuleto... com lua, estrelas e uma pedra roxa.")
	fala_apos = [["Você","Nada. Não esquenta, não gira, não brilha."],["Mico","Mais um mistério para a mochila. Vamos sair daqui!"]]
	j.get_node("Animador").gesto(&"pegar")
	examina.peso = 1.
	examina.objeto = "amuleto"
	joia.item = amuleto
	joia.ajuste = Vector3(0,-.025,.066)
	_luz(false)
	locais.brasa.light_energy = .42


func _batalha():
	_avanca(28,"luta")
	for no in [dupla,j,m,ilha.camera]:
		no.process_mode = PROCESS_MODE_DISABLED
	for no in [j,m]:
		no.set_meta("camada",no.collision_layer)
		no.set_meta("mascara",no.collision_mask)
		no.hide()
		no.collision_layer = 0
		no.collision_mask = 0
	luta = preparada
	preparada = null
	luta.jogo.menino.show()
	luta.jogo.caju.show()
	luta.iniciar()
	Trilha.tocar("28-Correnteza_loop")

func _passagem():
	var pos: Vector3 = luta.jogo.menino.global_position
	luta.encerrar()
	luta = null
	for no in [dupla,j,m,ilha.camera]:
		no.process_mode = PROCESS_MODE_INHERIT
	for no in [j,m]:
		no.show()
		no.collision_layer = no.get_meta("camada")
		no.collision_mask = no.get_meta("mascara")
	locais._passar(_chao(pos)+Vector3.UP*.08,1.,false)
	ilha.camera.camera.make_current()
	_avanca(29,"abrigo")
	guardar("enseada")
	_ambientar()
	create_tween().tween_method(ilha.hora,0.,1.16,5.)
	ilha.afastar(1.)
	dizer("Mico","Ufa! Ele só queria defender a toca dele.")
	fala_apos = [["Você","A passagem está livre... mas já está escurecendo."]]

func _deitar():
	var p := ARVORE
	Trilha.tocar("17-Boa-Noite-Caju")
	_corte("dormir",28.,p+Vector3(-2.8,1.4,.4),p+Vector3(0,.3,0))
	create_tween().tween_method(ilha.hora,1.16,2.,8.)
	j.hide()
	_sentar(p+Vector3(0,0,-.8),p)
	sono = Ator.criar("menino",Color(.87,.55,.4),.65)
	add_child(sono)
	sono.deitar(p+Vector3(0,.116,.84),PI)
	dizer("Você","Que dia comprido... Quase te perdi no navio.")
	fala_apos = [["Você","E ainda não achei um sinal do papai."],["Mico","A gente passou por baleia, fantasma e monstro de pedra."],["Mico","Descansa agora. Amanhã a gente desce até aquela enseada."],["Você","Boa noite, mico."]]

	_contato(p+Vector3(0,.012,.22),Vector2(.58,1.58))
	_contato(p+Vector3(0,.012,-.8),Vector2(.43,.48))
	var bolso := p+Vector3(-.51,0,.64)
	var mochila = preload("res://player/equipment/items.gd").new().montar(&"mochila",true)
	add_child(mochila)
	mochila.position = bolso
	mochila.rotation.y = -PI/2
	lumina = locais._luz(self,bolso+Vector3(0,.35,0),"8363ff",0.,2.15)
	amuleto.reparent(self)
	amuleto.position = bolso+Vector3(-.1,.19,0)
	amuleto.scale = Vector3.ONE*.76
	amuleto.rotation = Vector3(-.68,-PI/2,-.1)
	amuleto.show()

func _corte(id: String, duracao: float, de: Vector3, para: Vector3) -> void:
	apontador.hide()
	plano.environment = ilha.camera.camera.environment
	vinheta = id
	inicio_vista = de
	espera = duracao
	em_cena = true
	dupla.set_physics_process(false)
	dupla._controle_mico.set_physics_process(false)
	j.set_physics_process(false)
	m.set_physics_process(false)
	tela.objetivo("")
	ultimo_objetivo = ""
	tela.pular.text = "Start   Pular cena" if pad else "Esc   Pular cena"
	plano.look_at_from_position(de,para,Vector3.UP)
	plano.make_current()


func _process(dt):
	if not em_cena: return
	if vinheta=="porta":
		portal.abrir(smoothstep(0.,6.,9.8-espera))
		luz_porta.light_energy = 1.4*smoothstep(0.,2.,9.8-espera)+sin(PI*espera/9.8)
	if vinheta=="joia":
		_descoberta()
		joia.angulo = -.65+.15*sin(espera*2.)
	if vinheta=="mirante":
		var u := smoothstep(0.,10.,10.-espera)
		plano.position = inicio_vista.lerp(Vector3(33,22,-91),u)+Vector3.UP*58*sin(PI*u)
		plano.fov = lerpf(54.,35.,u*u)
		plano.look_at(portal.position.lerp(Vector3(24.7,2.,-105.6),smoothstep(.24,.81,u)))
	elif vinheta=="dormir":
		plano.position = inicio_vista+Vector3(.74,0,0)*smoothstep(0.,28.,28.-espera)
		if espera<14.:
			sono.dormir(true)
			lumina.light_energy = move_toward(lumina.light_energy,1.25,dt*.47)
			tela.preto.color = Color(.22,.09,.43,smoothstep(0.,3.1,3.1-espera))
	elif vinheta!="joia": plano.translate_object_local(Vector3(0,0,-dt*.073))

func _fim_cena() -> void:
	em_cena = false
	plano.fov = 54.
	tela.pular.text = ""
	tela.diz("","")
	fala_apos.clear()
	dupla.set_physics_process(true)
	var mico := dupla.atual()==&"mico"
	dupla._controle_mico.set_physics_process(mico)
	j.set_physics_process(not mico)
	m.set_physics_process(not mico and not segura)
	match vinheta:
		"alerta":
			_batalha()
			vinheta = ""
			return
		"comer":
			m._definir_estado(Companheiro.Estado.PARADO)
			sono.queue_free()
			refeicao.queue_free()
			j.show()
			guardar("porta")
			_avanca(26,"ruina")
		"porta":
			portal.abrir(1.)
			luz_porta.light_energy = 1.4
			segura = false
			segurar.peso = 0.
			maos.peso = 0.
			dupla.ocupar(&"mico",false)
			_avanca(27,"galeria")
			guardar("catacumba")
		"joia":
			maos.indicar = 0.
			if not examinando: _acomodar(POUSO,j.position)
			examina.peso = 0.
			joia.item = null
			amuleto.hide()
			_luz(true)
			etapa = "escada"
			guardar("catacumba")
			dizer("Você","Olha! Luz do sol! Atravessamos a pedra!")

		"dormir":
			etapa = "fim"
			dupla.process_mode = PROCESS_MODE_DISABLED
			j.process_mode = PROCESS_MODE_DISABLED
			m.process_mode = PROCESS_MODE_DISABLED
			Trilha.tocar()
			await tela.escurece(1.,.8).finished
			if get_tree().has_meta("carregamento"): await get_tree().get_meta("carregamento").call(get_tree(),"O primeiro sonho")
			sonhou.emit(bagagem)
			await get_tree().create_timer(.75).timeout
			if is_inside_tree(): get_tree().change_scene_to_file("res://story/dream_menu.tscn")
			return
	ilha.camera.camera.make_current()
	ilha.camera.teletransportar()
	vinheta = ""




func _contato(p: Vector3, tamanho: Vector2):
	var sombra := MeshInstance3D.new()
	var plano_sombra := PlaneMesh.new()
	plano_sombra.size = tamanho
	sombra.mesh = plano_sombra
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = """shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
void fragment(){
	ALBEDO=vec3(.015,.009,.038);
	ALPHA=.62*(1.-smoothstep(.19,.5,length(UV-vec2(.5))));
}"""
	sombra.material_override = mat
	sombra.position = p
	sombra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sombra)





