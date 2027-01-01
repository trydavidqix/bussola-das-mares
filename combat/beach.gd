extends Node3D
const Trilha = preload("res://music/music.gd")
## Praia de treino, fora da história: mostra sozinha cada golpe do menino; qualquer botão passa o comando a quem joga.
## godot --path . res://combat/beach.tscn    Início ou F1 repete a demonstração, H leva um tombo
const JOGO := preload("res://world/game.gd")
const Alvo := preload("res://combat/target.gd")
const NOMES := {&"espada":"Espada e escudo", &"machado":"Machado", &"picareta":"Picareta", &"tocha":"Tocha e escudo", &"maos":"Mãos livres", &"coco":"Coco de arremesso"}
var cena := "res://world/beach.tscn"
var elenco := "res://combat/all.gd"
var centro := Vector2(-4, 9)
var praia: Node3D
var menino: Jogador
var camera: CameraOrbital
var luta: Luta
var todos: Node3D
var guia := Camera3D.new()
var _grupo := -1
var chao: Node
var titulo := Label.new()
var ajuda := Label.new()
var mostrando := false
var _volta := 0
var _comando := false
var _presas := {}


func _ready() -> void:
	SomDaCena.lugar("mar_praia")
	Trilha.tocar("28-Correnteza_loop")
	tree_exiting.connect(Trilha.limpar)
	var pintada := cena != "res://world/beach.tscn"
	praia = load(cena).instantiate()
	if pintada: praia.sozinha = false
	add_child(praia)
	if not pintada:
		for sol: DirectionalLight3D in praia.find_children("*","DirectionalLight3D",true,false): sol.rotation_degrees = Vector3(-50, 55, 0) # luz de lado: caras claras do mar e da terra
	menino = Jogador.new(); menino.name = "Menino"; menino.add_child(JOGO._capsula(.24, 1.2)); menino.add_to_group(&"jogador")
	menino.nivel_agua = -.05; menino.profundidade_nado = .72; menino.altura_peito = .8; menino.velocidade_andar = 2.6; menino.velocidade_correr = 5.6; menino.velocidade_planar_horizontal = 6.; menino.velocidade_salto = 8.2; menino.gravidade = 22.; menino.floor_snap_length = .22; menino.collision_mask |= 2
	JOGO.veste(menino, "res://characters/menino.glb", Color(.87,.55,.40), .65, 1.39)
	menino.position = _solo(centro); add_child(menino)
	camera = CameraOrbital.new(); camera.alvo = menino; camera.deslocamento_alvo = Vector3(0,.95,0); camera.distancia_base = 2.5; camera.distancia_min = 1.8; add_child(camera)
	menino.referencia_camera = camera.camera
	if pintada: praia.menino = menino; praia.camera = camera; menino.nivel_agua = 0.; menino.collision_mask |= 2
	chao = preload("res://effects/ground.gd").new(); chao.ligar(self, menino)
	luta = Luta.new(); luta.name = "Luta"; menino.add_child(luta); luta.chao = chao; luta.golpeou.connect(_acertar)
	for q: Array in [[Vector2(1.6,0),false],[Vector2(4.4,-1.5),false],[Vector2(4.6,1.2),false],[Vector2(-3.2,-2.2),true],[Vector2(-4.2,-1.2),true],[Vector2(-3.4,1.6),true]]:
		var a := Alvo.new(); a.barril = q[1]; a.position = _solo(centro+q[0]); add_child(a); a.look_at_from_position(a.position, a.position+Vector3(1,0,0) if q[0].x > 0. else a.position+Vector3.BACK)
	_letreiro(); Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	todos = load(elenco).new(); todos.name = "Todos"; add_child(todos); todos.criar(praia, menino); guia.fov = 52.; add_child(guia)
	await get_tree().create_timer(.8).timeout
	passear()


func _solo(p: Vector2) -> Vector3: return Vector3(p.x, praia.altura(p.x, p.y)+.03, p.y)


func _letreiro() -> void:
	var c := CanvasLayer.new(); add_child(c)
	for q: Array in [[titulo,46,Control.PRESET_CENTER_BOTTOM,-150.],[ajuda,23,Control.PRESET_CENTER_BOTTOM,-70.]]:
		var l: Label = q[0]; l.add_theme_font_size_override("font_size", q[1]); l.add_theme_color_override("font_color", Color("fff3d6")); l.add_theme_color_override("font_outline_color", Color(.06,.12,.2,.9)); l.add_theme_constant_override("outline_size", 12)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; c.add_child(l); l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE); l.offset_top = q[3]; l.offset_bottom = q[3]+60.


func _acertar(ponto: Vector3, frente: Vector3, alcance: float, forca: float) -> void:
	var acertou := false
	for a: Node3D in get_tree().get_nodes_in_group(&"alvo_de_luta"):
		var d := a.global_position-ponto; d.y = 0.
		if d.length() > alcance+.3 or (d.length() > .55 and d.normalized().dot(frente) < .25 and forca < 1.6): continue
		a.apanhar(frente, forca, a.global_position+Vector3.UP*.85-d.normalized()*.25); acertou = true
	if acertou and luta.ocupado(): luta.pesar(.05+.02*forca)


func _unhandled_input(e: InputEvent) -> void: _toque(e)


func _toque(e: InputEvent) -> void:
	if e is InputEventJoypadButton or e is InputEventJoypadMotion and absf(e.axis_value) > .5: _comando = true
	elif e is InputEventKey or e is InputEventMouseButton: _comando = false
	else: return
	if not e.is_pressed() and not e is InputEventJoypadMotion: return
	if e is InputEventKey and e.keycode == KEY_ESCAPE:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED: get_tree().quit()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; return
	if e is InputEventMouseButton: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if e is InputEventKey and e.keycode == KEY_F1 or e is InputEventJoypadButton and e.button_index == JOY_BUTTON_START:
		if not mostrando: mostrar()
		return
	var salto := -1
	if e is InputEventKey and e.keycode >= KEY_1 and e.keycode <= KEY_9: salto = e.keycode-KEY_1
	elif e is InputEventKey and e.keycode == KEY_0: salto = 9
	elif e is InputEventJoypadButton and e.button_index == JOY_BUTTON_BACK: salto = (_grupo+1)%todos.grupos.size()
	if e is InputEventKey and e.keycode == KEY_F2 and not mostrando: passear(); return
	if salto >= 0 and salto < todos.grupos.size(): _parar(); _ir(salto); return
	if e is InputEventKey and e.keycode == KEY_H and not mostrando and not luta.ocupado(): luta.comecar(&"tombo")
	if mostrando: _parar()


func _parar() -> void:
	mostrando = false; _volta += 1
	for a: StringName in _presas: Input.action_release(a)
	_presas.clear(); titulo.text = ""
	if "distancia_foto" in praia: praia.distancia_foto = 0.
	todos.visita = null; camera.camera.make_current(); menino.set_physics_process(true)


func _process(_dt: float) -> void:
	if mostrando: return
	titulo.text = NOMES[luta.arma]
	ajuda.text = "%s atacar (segure: golpe pesado)   LB escudo   RB avanço   RT rolar   LT agachar   %s pular   %s trocar arma   Start golpes   Select ir ao grupo seguinte" % [Entradas.rotulo("X"),Entradas.rotulo("A"),Entradas.rotulo("Y")] if _comando else "Clique atacar (segure: golpe pesado)   Q escudo   C avanço   G rolar   X agachar   Espaço pular   Tab trocar arma   F1 golpes   F2 passeio   1 a 0 ir aos grupos"


## Leva o menino para junto de um grupo (teclas 1 a 0 ou Select).
func _ir(g: int) -> void:
	_grupo = g; var q: Array = todos.grupos[g]; var p: Vector3 = todos.lugar(q[1], 1.6 if q[2] < 14. else q[2]-6.); menino.velocity = Vector3.ZERO; menino.global_position = p+Vector3.UP*.1; menino.angulo_frente = todos.para_mar(q[1])
	camera._guinada = todos.para_mar(q[1]); camera._inclinacao = deg_to_rad(-8.); camera.teletransportar(); menino.reset_physics_interpolation()


## Câmera que passa por todos os grupos, a partir da água para dentro.
func passear() -> void:
	mostrando = true; _volta += 1; var eu := _volta; guia.make_current(); todos.visita = guia; ajuda.text = "Passeio. Aperte qualquer botão para jogar."
	while mostrando and eu == _volta:
		for q: Array in todos.grupos:
			titulo.text = q[0]; var t := 0.
			while t < 6.:
				var alvo: Vector3 = todos.lugar(q[1], q[2]); alvo.y = maxf(alvo.y, 0.)+q[4]*.42; var a: float = lerpf(-.32, .32, t/6.)+todos.para_mar(q[1]); var de: Vector3 = alvo+Vector3(sin(a)*q[3], q[4], cos(a)*q[3])
				if q[0] == "Bichos do mar": de = alvo+Vector3(-sin(a)*q[3], q[4], -cos(a)*q[3])
				elif q[0] == "As aves": alvo.y += 3.4
				de.y = maxf(de.y, praia.altura(de.x,de.z)+.5); guia.look_at_from_position(de, alvo)
				if "distancia_foto" in praia: praia.distancia_foto = q[3]
				await get_tree().process_frame; t += get_process_delta_time()
				if not mostrando or eu != _volta: return


func _espera(s: float) -> void: await get_tree().create_timer(s, true, true).timeout
func _aperta(a: StringName) -> void: Input.action_press(a); _presas[a] = true
func _solta(a: StringName) -> void: Input.action_release(a); _presas.erase(a)
func _toca(a: StringName, t := .06) -> void: _aperta(a); await _espera(t); _solta(a)

func _serie(n: int, pausa: float) -> void:
	for i in n:
		await _toca(&"atacar"); await _espera(pausa)


## Põe o menino no lugar, virado para +x, com a câmera de lado.
func _marca(nome: String, onde := Vector2.ZERO, arma := &"espada", guinada := 2.45) -> void:
	for a: StringName in _presas.keys(): _solta(a)
	while luta.ocupado(): await get_tree().physics_frame
	luta.empunhar(arma); menino.velocity = Vector3.ZERO; menino.global_position = _solo(centro+onde); menino.angulo_frente = -PI*.5; menino.estado = Jogador.Estado.PARADO
	camera._guinada = guinada; camera._inclinacao = deg_to_rad(-7.); camera.teletransportar(); menino.reset_physics_interpolation(); titulo.text = nome
	await _espera(.55)


## Cada passo aperta os mesmos botões de quem joga, por isso também prova os comandos.
func mostrar() -> void:
	todos.visita = null; camera.camera.make_current(); mostrando = true; _volta += 1; var eu := _volta
	ajuda.text = "Demonstração. Aperte qualquer botão para jogar."
	var passos: Array[Callable] = [
		func(): await _marca("Três golpes seguidos"); await _serie(3, .3); await _espera(1.3),
		func(): await _marca("Golpe pesado: segure atacar"); await _toca(&"atacar", .75); await _espera(2.4),
		func(): await _marca("Golpe caindo do salto", Vector2(-.6,0)); _aperta(&"saltar"); await _espera(.3); _solta(&"saltar"); await _toca(&"atacar"); await _espera(1.3),
		func(): await _marca("Avanço", Vector2(-2.6,0)); await _toca(&"dash"); await _espera(.9),
		func(): await _marca("Avanço e golpe", Vector2(-3.4,0)); await _toca(&"dash"); await _espera(.12); await _toca(&"atacar"); await _espera(1.4),
		func(): await _marca("Rolar", Vector2(-3.,0)); await _toca(&"rolar"); await _espera(1.),
		func(): await _marca("Agachar e andar baixo", Vector2(-2.6,0)); _aperta(&"agachar"); await _espera(.6); _frente(); await _espera(1.6),
		func(): await _marca("Deslizar", Vector2(-6.,0)); _frente(); _aperta(&"correr"); await _espera(.75); await _toca(&"agachar"); await _espera(1.2),
		func(): await _marca("Escudo: defender e andar", Vector2(-1.8,0), &"espada", -.7); _aperta(&"escudo"); await _espera(.8); _frente(); await _espera(.8),
		func(): await _marca("Empurrar com o escudo", Vector2(.3,0), &"espada", -.7); _aperta(&"escudo"); await _espera(.4); await _toca(&"atacar"); await _espera(1.),
		func(): await _marca("Investida com o escudo", Vector2(-2.6,0), &"espada", -.7); _aperta(&"escudo"); await _espera(.3); await _toca(&"dash"); await _espera(1.1),
		func(): await _marca("Mortal para trás", Vector2(.4,0)); _aperta(&"escudo"); await _espera(.3); await _toca(&"saltar"); await _espera(1.),
		func(): await _marca("Salto de lado", Vector2(-.6,0), &"espada", -PI*.5); _aperta(&"escudo"); await _espera(.3); _aperta(&"mover_direita"); await _toca(&"saltar"); _solta(&"mover_direita"); await _espera(.9),
		func(): await _marca("Machado: quebrar o barril", Vector2(-4.25,-2.2), &"machado"); await _toca(&"atacar"); await _espera(1.); await _toca(&"atacar"); await _espera(1.1),
		func(): await _marca("Picareta", Vector2(.5,0), &"picareta"); await _toca(&"atacar"); await _espera(1.1),
		func(): await _marca("Tocha", Vector2(-1.2,0), &"tocha"); _frente(); await _espera(.7); _solta(&"mover_frente"); await _toca(&"atacar"); await _espera(1.1),
		func(): await _marca("Mãos livres: jab, cruzado e gancho", Vector2(.8,0), &"maos"); await _serie(3, .24); await _espera(1.),
		func(): await _marca("Arremessar coco", Vector2(-.9,0), &"coco", 2.0); await _toca(&"atacar"); await _espera(1.6),
		func(): await _marca("Levar um tombo e levantar", Vector2(.2,0)); luta.comecar(&"tombo"); await _espera(2.6),
	]
	while mostrando and eu == _volta:
		for p in passos:
			await p.call()
			if not mostrando or eu != _volta: return


## Para a frente do menino, seja qual for o lado da câmera.
func _frente() -> void:
	var f := camera.camera.global_basis.inverse()*menino.direcao_frente(); var v := Vector2(f.x, f.z).normalized()
	for q: Array in [[&"mover_direita",v.x],[&"mover_esquerda",-v.x],[&"mover_tras",v.y],[&"mover_frente",-v.y]]:
		if q[1] > .05: Input.action_press(q[0], q[1]); _presas[q[0]] = true
