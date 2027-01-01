extends Luta
## A janela pertence à arena. O treino continua usando Luta diretamente.
var janela := 0.
var comando := &""
var arena
var salto := 0.

var _aceitar: InputEventJoypadButton

func foco_pausa(abrir: bool) -> void:
	if _aceitar:
		InputMap.action_erase_event(&"ui_accept", _aceitar)
		_aceitar = null
	if not abrir: return
	var botao := Entradas._botao_controle(JOY_BUTTON_A)
	if not InputMap.action_has_event(&"ui_accept", botao):
		InputMap.action_add_event(&"ui_accept", botao)
		_aceitar = botao
	(arena.painel.menu.get_child(0).get_child(0) as Button).grab_focus()

func _exit_tree() -> void:
	foco_pausa(false)

func _ready() -> void:
	super()
	# Nas arenas, Y é o relógio e Tab é a pausa. O treino mantém as trocas.
	permite_troca = false
	# Reservar ↑ e → para interagir e pegar sem mudar o mapa da exploração.
	j.acao_direita = _movimento_sem_direcional(&"mover_direita")
	j.acao_frente = _movimento_sem_direcional(&"mover_frente")

func _movimento_sem_direcional(acao: StringName) -> StringName:
	var nome := StringName("arena_" + acao)
	var eventos := InputMap.action_get_events(acao).filter(func(e): return not e is InputEventJoypadButton)
	Entradas._criar_acao(nome, InputMap.action_get_deadzone(acao), eventos)
	return nome

# A versão transparente só é compilada quando a câmera realmente a desenha.
# Renderizar uma vez em uma janela isolada, com o mesmo MSAA do jogo.
func preparar_materiais(pai: Node, objetos: Array, efeito: Callable, piso: Mesh = null, extras := []) -> void:
	if DisplayServer.get_name()=="headless": return
	var vp := SubViewport.new()
	vp.size = Vector2i(64,64)
	vp.own_world_3d = true
	vp.msaa_3d = pai.get_viewport().msaa_3d
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	pai.add_child(vp)
	var cam := Camera3D.new()
	cam.position = Vector3(0,1,4)
	vp.add_child(cam)
	var vistas := {}
	for objeto in objetos:
		extras.append_array(objeto.get_meta("malhas"))
	for m in extras:
		if not m.mesh or vistas.has(m.mesh): continue
		vistas[m.mesh] = true
		var amostra := MeshInstance3D.new()
		amostra.mesh = m.mesh
		amostra.material_override = m.material_override
		amostra.transparency = .4
		amostra.custom_aabb = AABB(-Vector3.ONE*10,Vector3.ONE*20)
		vp.add_child(amostra)
	var inicio: int = arena.get_child_count()
	efeito.call(Vector3.ZERO)
	arena._particulas(Vector3.ZERO,Color.WHITE,4,.03,true)
	arena._particulas(Vector3.ZERO,Color.WHITE,4,.03,false)
	for c in arena.get_children().slice(inicio):
		if c is CPUParticles3D:
			c.reparent(vp,false)
			c.preprocess = .2
	if piso:
		var terreno := MeshInstance3D.new()
		terreno.mesh = piso
		terreno.custom_aabb = AABB(-Vector3.ONE*100,Vector3.ONE*200)
		vp.add_child(terreno)
	if arena.has_method("anel"):
		var anel := MeshInstance3D.new()
		anel.mesh = TorusMesh.new()
		anel.material_override = arena._tinta(Color("8bf7ea"),true)
		anel.transparency = .2
		vp.add_child(anel)
	var fio := MeshInstance3D.new()
	var faixa := ImmediateMesh.new()
	faixa.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for p in [Vector3.ZERO,Vector3.UP,Vector3.RIGHT]:
		faixa.surface_set_color(Color.WHITE)
		faixa.surface_add_vertex(p)
	faixa.surface_end()
	fio.mesh = faixa
	fio.material_override = _rasto.material_override
	vp.add_child(fio)
	# Manter os materiais vivos entre dois impactos, sem atualizar a prévia.
	vp.process_mode = Node.PROCESS_MODE_DISABLED

func _no_ar() -> bool:
	return super() or j.estado == Jogador.Estado.PLANANDO

func _atacar() -> void:
	if arena.arremessos.mao:
		comecar(&"arremesso")
	elif acao!=&"rolar" and _no_chao() and j.velocidade_plana > 4.25 and guarda < .3:
		comecar(&"estocada",_rumo())
	else:
		super()

func limpar() -> void:
	janela = 0.
	salto = 0.
	comando = &""
	_antes_correr = 0.
	_fio.clear()

func _physics_process(dt: float) -> void:
	if arena.nocaute > 0. or arena.saida>0.: return
	if arena.montado:
		if Input.is_action_just_pressed(&"atacar"): _pedido = .21
		_pedido -= dt
		if arena.subida<.88 or arena.sacode>0.: return
		if _pausa>0.:
			_pausa -= dt
			if _pausa<=0.: ap.speed_scale = 1.
			return
		if ocupado():
			_t += dt*2.25
			if _t>=3.1 and _bateu==0:
				_bateu = 1
				golpeou.emit(j.position,_dir,1.,1.)
			if _t>3.58: acao = &""
		if not ocupado() and _pedido>0.:
			empunhar(&"espada")
			comecar(&"queda",-arena._frente())
			ap.speed_scale = 1.5
		return
	janela -= dt
	salto -= dt
	if ocupado() and Input.is_action_just_pressed(&"saltar"): salto = .21
	for botao in [&"rolar",&"escudo"]:
		if Input.is_action_just_pressed(botao):
			comando = botao
			janela = .21
	var pronto := not ocupado() or acao != &"tombo" and (_bateu > 0 or _recolhe or acao == &"rolar" and _passou >= .32)
	if pronto and janela > 0. and j.is_on_floor():
		janela = 0.
		_pausa = 0.
		_pedido = 0.
		if comando == &"rolar":
			comecar(&"rolar",_rumo())
			return
		if ocupado(): largar()
		if arena.arremessos.mao:
			arena.arremessos.mao.set_meta("v",j.direcao_frente()*1.8)
			arena.arremessos.mao = null
			empunhar(&"espada")
		guarda = .65
		arena.defesa = .4 if arena.a.calmo else .23
		return
	if pronto and salto > 0. and j.is_on_floor():
		if ocupado(): largar()
		j._saltar_antes = true
		salto = 0.
		j._timer_pedido_salto = .2
		return
	if pronto and ocupado() and _pausa <= 0.:
		if _pedido > 0. or Input.is_action_just_pressed(&"atacar"):
			if acao == &"rolar" or acao == &"estocada" or acao == &"queda" or _recolhe:
				_atacar()
				return
			if SEGUE.has(acao) and _passou >= .26:
				comecar(SEGUE[acao],_rumo())
				return
		elif _rumo() != Vector3.ZERO and _bateu >= _d.get("bate",[]).size() and _bateu > 0 and _passou > .31:
			largar()
	var mergulho := acao == &"queda" and _bateu==0
	var antes := j.position
	super(dt)
	if mergulho and acao == &"queda" and not j.is_on_floor():
		var piso: Vector3 = arena.solo(j.position)
		var falta := maxf(dt,(3.1-_t)/1.5)
		var altura := maxf(0.,antes.y-piso.y)
		j.position.y = piso.y+altura*maxf(0.,1.-dt*1.15/falta)
		j.velocity.y = -altura/falta
	_pedido = minf(_pedido,.2)

func _solta_coco() -> void:
	arena.arremessos.soltar()
