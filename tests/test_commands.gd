extends SceneTree
## --headless --fixed-fps 60 --script res://tests/test_commands.gd
## Com janela, passar a pasta de fotos após --. "base" só mede a versão anterior.
const Jogo = preload("res://world/game.gd")
const FUNDO := Color("58737e")
var m: Jogador
var a: Node
var col: CollisionShape3D
var cena: Node3D
var camera: Camera3D
var teto: StaticBody3D
var falhas := 0
var contas := 0
var saltos := 0
var controle := false
var antes := false
var pasta := ""
var foto := ""
var alvo := Vector3.ZERO

func _initialize() -> void:
	executar.call_deferred()

func ver(ok: bool, texto: String) -> void:
	if antes: return
	contas += 1
	if not ok:
		falhas += 1
		print("FALHA ",texto)

func quadros(n: int) -> void:
	for i in n: await physics_frame

func caixa(p: Vector3, tamanho: Vector3, cor: Color) -> StaticBody3D:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = tamanho
	c.shape = s
	b.add_child(c)
	if pasta:
		var obj := MeshInstance3D.new()
		var malha := BoxMesh.new()
		malha.size = tamanho
		var mat := StandardMaterial3D.new()
		mat.albedo_color = cor
		malha.material = mat
		obj.mesh = malha
		b.add_child(obj)
	b.position = p
	cena.add_child(b)
	return b

func montar() -> void:
	cena = Node3D.new()
	root.add_child(cena)
	caixa(Vector3(0,-.1,0), Vector3(40,.2,16), Color("b5ab92"))
	# O vão tem 1,06 m e a cápsula em pé tem 1,20 m.
	teto = caixa(Vector3(0,1.14,0), Vector3(1.7,.16,1.25), Color("85533b"))
	m = Jogador.new()
	col = Jogo._capsula(.24,1.2)
	m.add_child(col)
	m.velocidade_andar = 2.6
	m.velocidade_correr = 5.6
	m.velocidade_salto = 8.2
	m.gravidade = 22
	m.floor_snap_length = .22
	m.referencia_camera = cena
	Jogo.veste(m, "res://characters/menino.glb", Color(.87,.55,.4), .65, 1.39)
	m.position = Vector3(-2,.04,2)
	cena.add_child(m)
	a = m.get_node("Animador")
	m.saltou.connect(func(): saltos += 1)
	if not pasta: return
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-45,-35,0)
	sol.shadow_enabled = true
	sol.light_energy = 1.45
	cena.add_child(sol)
	camera = Camera3D.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = FUNDO
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("fff3db")
	env.ambient_light_energy = .83
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	camera.environment = env
	cena.add_child(camera)
	camera.current = true
	process_frame.connect(_depois_do_movimento)

func _depois_do_movimento() -> void:
	if not foto.is_empty(): guardar.call_deferred()

func guardar() -> void:
	if foto.is_empty(): return
	RenderingServer.force_draw(false)
	var ok := root.get_texture().get_image().save_jpg(pasta + "/" + foto + ".jpg", .96)
	ver(ok == OK, "salvar " + foto)
	print("FOTO ",foto," ",m.position," ",a.clipe_logico, " t=",a.reprodutor.current_animation_position)
	foto = ""

func registrar(nome: String, k: int, y: float, largura := 2.7) -> void:
	if not pasta or controle: return
	foto = "%s-%02d" % [nome,k]
	alvo = Vector3(m.position.x,y,m.position.z)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = largura
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.position = alvo + Vector3(2.4,.85,6.0)
	camera.look_at(alvo)
	camera.reset_physics_interpolation()

func tecla(codigo: Key, apertada: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = codigo
	e.keycode = codigo
	e.pressed = apertada
	Input.parse_input_event(e)

func botao(id: JoyButton, apertado: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.device = 1
	e.button_index = id
	e.pressed = apertado
	Input.parse_input_event(e)

func eixo(id: JoyAxis, valor: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = 1
	e.axis = id
	e.axis_value = valor
	Input.parse_input_event(e)

func comando(id: String, sim: bool) -> void:
	if controle:
		match id:
			"andar": eixo(JOY_AXIS_LEFT_X, float(sim))
			"correr": botao(JOY_BUTTON_B, sim)
			"saltar": botao(JOY_BUTTON_A, sim)
			"agachar": eixo(JOY_AXIS_TRIGGER_LEFT, float(sim))
			"rolar": eixo(JOY_AXIS_TRIGGER_RIGHT, float(sim))
	else:
		tecla({"andar":KEY_D, "correr":KEY_SHIFT, "saltar":KEY_SPACE, "agachar":KEY_X, "rolar":KEY_G}[id], sim)
	Input.flush_buffered_events()

func preparar(x := -2.0, z := 2.0) -> void:
	for id: String in ["andar","correr","saltar","agachar","rolar"]: comando(id,false)
	await quadros(3)
	m.position = Vector3(x,.035,z)
	m.velocity = Vector3.ZERO
	m.angulo_frente = -PI*.5
	m.reset_physics_interpolation()
	await quadros(30)
	saltos = 0

func duplo() -> void:
	await preparar(-5)
	comando("andar",true)
	comando("correr",true)
	comando("saltar",true)
	var alto := 0.0
	var segundo := -1
	var clipe := false
	var planou := false
	for k in 85:
		if k == 21 or k == 28: comando("saltar",false)
		if k == 23 or k == 30: comando("saltar",true)
		if k in [10,23,27,32,37,44]: registrar("pulo", k, m.position.y+.66, 3.15)
		await physics_frame
		if saltos == 2 and segundo < 0: segundo = k
		if a.clipe_logico == &"salto_duplo": clipe = true
		if m.estado == Jogador.Estado.PLANANDO: planou = true
		alto = maxf(alto,m.position.y)
		if k == 24: ver(m.velocity.y > 2.7,"impulso no ar no primeiro passo")
	print("DUPLO saltos=",saltos," segundo=",segundo," pico=",alto," clipe=",clipe," planou=",planou)
	ver(saltos == 2 and segundo == 23 and clipe, "um segundo salto, sem terceiro nem atraso")
	ver(alto > 1.74 and alto < 2.0, "alcança acima do salto normal e abaixo dos 2 m")
	ver(planou, "pode planar depois do duplo")
	await preparar()
	comando("saltar",true)
	alto = 0.0
	var abriu := -1
	for k in 52:
		if k in [23,36,43]: registrar("planar",k,m.position.y+.76,4.2)
		await physics_frame
		alto = maxf(alto,m.position.y)
		if m.estado == Jogador.Estado.PLANANDO and abriu < 0: abriu = k
	print("MANTER saltos=",saltos," pico=",alto," planador=",abriu)
	ver(saltos == 1 and alto < 1.67 and abriu > 23 and abriu < 39, "segurar só abre planador")
	await preparar()
	comando("saltar",true)
	await quadros(3)
	comando("saltar",false)
	await quadros(2)
	comando("saltar",true)
	await quadros(1)
	ver(saltos == 2 and m.velocity.y > 3.0, "dois toques curtos")
	comando("saltar",false)
	await quadros(50)
	ver(m.is_on_floor() and a.is_processing(), "volta ao chão e devolve animação")

func rolo() -> void:
	await preparar()
	comando("andar",true)
	comando("correr",true)
	await quadros(16)
	var x := m.position.x
	comando("rolar", true)
	var passos := 0
	var clipe := false
	for k in 34:
		if k in [0,5,10,15,20,24,29]: registrar("rolar",k,.65,2.75)
		await physics_frame
		if not antes and m.get("rolando"): passos += 1
		if a.clipe_logico == &"rolar": clipe = true
		if k == 0: ver(m.get("rolando") == true, "rolar já no primeiro passo")
		if k == 24:
			print("ROLAR passos=",passos," tempo=",passos/60.0," metros=",m.position.x-x," saída=",m.velocidade_plana," clipe=",a.clipe_logico)
			ver(m.estado == Jogador.Estado.CORRENDO and m.velocidade_plana > 5.45, "sai correndo")
	ver(passos == 24 and clipe and a.clipe_logico == &"correr","gesto de 0,4 s sem repetir segurando")
	await preparar()
	comando("rolar",true)
	await quadros(2)
	comando("rolar",false)
	await quadros(18)
	comando("saltar",true)
	await quadros(6)
	ver(saltos == 1 and m.velocity.y > 6, "aceita o salto no final do rolo")
	await preparar(-2.0,0.0)
	comando("rolar",true)
	await quadros(32)
	ver(m.position.x < -1.05, "rolo sem atravessar o teto")

func baixo() -> void:
	await preparar(-1.6,0.0)
	comando("andar",true)
	await quadros(30)
	comando("andar",false)
	await quadros(8)
	var limite := m.position.x
	ver(limite < -1.05 and limite > -1.16, "em pé bloqueia")
	comando("agachar",true)
	await quadros(1)
	var h: float = col.shape.height
	ver(h < 1.06 and absf(col.position.y-h*.5)<.001, "abaixa já, base imóvel")
	await quadros(12)
	registrar("agachar",0,.58,2.65)
	print("AGACHADO parado ",m.position," vel=",m.velocidade_plana," clipe=",a.clipe_logico, " entrada=",Input.get_vector("mover_esquerda","mover_direita","mover_frente","mover_tras"))
	ver(m.velocidade_plana < .01, "direção em repouso")
	ver(a.clipe_logico == &"agachado","parado agachado")
	comando("andar",true)
	var invadiu := 0
	var passou := false
	var andou := false
	for k in 160:
		if k == 58: comando("agachar",false)
		if k == 66: comando("saltar",true)
		if k == 68: comando("saltar",false)
		if k == 77: comando("rolar",true)
		if k == 79: comando("rolar",false)
		if k in [20,58,77,114,154]: registrar("agachar",k,.65,3.35)
		await physics_frame
		if a.clipe_logico == &"agachado_andar": andou = true
		if absf(m.position.x) < .85:
			passou = true
			if col.shape.height > 1.06 or m.position.y > .025: invadiu += 1
	print("BAIXO limite=",limite," altura=",h," atravessou=",passou," sob teto em pé=",invadiu," x final=",m.position.x, " altura final=",col.shape.height)
	ver(passou and andou and invadiu == 0 and saltos == 0, "soltar, pular e rolar não levantam sob o teto")
	ver(m.position.x > 1.25 and is_equal_approx(col.shape.height,1.2), "levanta depois da saída")
	comando("andar",false)
	await quadros(2)

func executar() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "base": antes = true
		elif arg.contains("/"): pasta = arg
	montar()
	await quadros(5)
	for id: String in ["rolar","agachado","agachado_andar","salto_duplo"]:
		print("CLIPE ",id," ",a.reprodutor.get_animation(id).length)
	for joy in [false,true]:
		controle = joy
		print("DISPOSITIVO ", "controle" if joy else "teclado")
		await duplo()
		await rolo()
		await baixo()
		if pasta: break
	await preparar()
	tecla(KEY_F, true)
	await quadros(1)
	if not antes:
		ver(Input.is_action_pressed(&"agir") and not Input.is_action_pressed(&"rolar") and not Input.is_action_pressed(&"agachar"),"F preservado")
	tecla(KEY_F, false)
	await quadros(3)
	cena.queue_free()
	await process_frame
	if not antes and not pasta: ver(contas == 37,"exercitou os dois dispositivos")
	print("TESTES COMANDOS ",contas,", falhas ",falhas, " apenas medição" if antes else "")
	quit(1 if falhas > 0 else 0)
