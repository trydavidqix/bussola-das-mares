class_name Carregando
extends CanvasLayer
## Carta nautica aberta na mesa enquanto o mundo se monta: o barquinho anda com o progresso verdadeiro.
## Montar a vila prende o jogo uns segundos; pulsa() desenha a carta a meio desse trabalho, para nada parecer parado.
const DICAS: Array[String] = [
	"Pule de um lugar alto e segure o botão de pular: você plana até o chão.",
	"Não alcança? Troque para o Caju e suba com ele.",
	"Perdeu o Caju de vista? Assobie, e ele vem correndo.",
	"A agulha vermelha da bússola aponta para onde a viagem continua.",
	"O jogo salva sozinho. Pode parar quando quiser.",
	"Você pode escalar paredes e pedras. Pare antes do fôlego acabar.",
]
const TROCA := 6.5  ## segundos de cada dica
const LETRA := preload("res://menu/font/garamond.ttf")
const LETRA_FORTE := preload("res://menu/font/garamond-bold.ttf")
var aberta := false
var real := 0.0  ## o que ja foi feito, de 0 a 1
var visto := 0.0  ## onde o barquinho esta; nunca salta nem volta atras
var maior_espera := 0  ## ms entre dois desenhos, o pior caso
var _raiz := Control.new()
var _noite := ColorRect.new()
var _mesa := ColorRect.new()
var _mapa := Mapa.new()
var _aviso := Label.new()
var _dica := Label.new()
var _qual := 0
var _tempo := 0.0
var _desde := 0.0
var _ultimo := 0
var _nos := 0
var _previa: Camera3D
var _superficies := 0
var _faixa := [0, 0.0, 0.0]  ## nos esperados, progresso no inicio e no fim
var _junto := false  ## no arranque a carta clareia com a mesa, ja aberta


func _ready() -> void:
	layer = 110; process_mode = Node.PROCESS_MODE_ALWAYS; process_priority = -10
	_raiz.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(_raiz)
	_noite.color = Color("0b1524"); _mesa.material = ShaderMaterial.new(); _mesa.material.shader = preload("res://player/book/table.gdshader")
	for c: ColorRect in [_noite, _mesa]: c.set_anchors_preset(Control.PRESET_FULL_RECT); c.mouse_filter = Control.MOUSE_FILTER_STOP; _raiz.add_child(c)
	add_child(_mapa); _mapa.layer = 111
	var texto := CanvasLayer.new(); texto.layer = 112; add_child(texto)
	for q: Array in [[_aviso, LETRA_FORTE, 27, Color("e7b45a"), -.125], [_dica, LETRA, 35, Color("fff6e0"), -.078]]:
		var l: Label = q[0]; l.add_theme_font_override(&"font", q[1]); l.add_theme_font_size_override(&"font_size", q[2]); l.add_theme_color_override(&"font_color", q[3])
		l.set_anchors_preset(Control.PRESET_BOTTOM_WIDE); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.offset_top = q[4] * 1080.0; l.offset_bottom = l.offset_top + 50.0; l.offset_left = 120.0; l.offset_right = -120.0; texto.add_child(l)
	_aviso.text = "Preparando a viagem"; _qual = randi() % DICAS.size(); _dica.text = DICAS[_qual]; _ultimo = Time.get_ticks_usec(); _aparece(0.0)


## Compilar o papel, o texto e a mesa sob a cor de abertura, antes do clarear.
func preparar_papel() -> void:
	if DisplayServer.get_name() == "headless": return
	var capa := ColorRect.new()
	capa.color = _noite.color
	capa.set_anchors_preset(Control.PRESET_FULL_RECT)
	_aviso.get_parent().add_child(capa)
	_mapa._raiz.show()
	_mapa._progresso = 1.0
	_mapa._atualizar_visual_desdobra()
	_aparece(1.0)
	await RenderingServer.frame_post_draw
	capa.queue_free()
	_aparece(0.0)


## Abre a carta. De repente (no arranque) ela ja esta na mesa e so clareia.
func mostra(de_repente := false, imediata := false) -> void:
	real = 0.0; visto = 0.0; _tempo = 0.0; _desde = 0.0; maior_espera = 0; aberta = true; _ultimo = Time.get_ticks_usec(); _raiz.show()
	_qual = (_qual + 1) % DICAS.size(); _dica.text = DICAS[_qual]; _mapa.barco_em(0.0); _mapa.abrir()
	_junto = de_repente
	if _junto: _mapa._progresso = 1.0; _mapa._raiz.modulate.a = 0.0
	if imediata:
		_aparece(1.0)
		_vive(0.0)
		return
	var t := create_tween().set_ignore_time_scale(true); t.tween_method(_aparece, 0.0, 1.0, .45); await t.finished
	while _mapa._progresso < 1.0: await get_tree().process_frame  # so se comeca o trabalho pesado com a carta toda aberta


## O barquinho chega, a carta dobra-se e a cena aparece por tras
func some() -> void:
	real = 1.0; var k := 0
	while visto < .995 and k < 90: await get_tree().process_frame; k += 1
	_junto = false; _mapa.fechar(); var t := create_tween().set_ignore_time_scale(true); t.tween_method(_aparece, 1.0, 0.0, .55); await t.finished
	while _mapa._progresso > 0.0: await get_tree().process_frame
	aberta = false; _raiz.hide()


func _aparece(a: float) -> void:
	_raiz.modulate.a = a; _aviso.modulate.a = a; _mapa._raiz.modulate.a = a if _junto else 1.0
	if a < 1.0: _dica.modulate.a = a


## Avanca o progresso verdadeiro
func anda(p: float) -> void: real = clampf(maxf(real, p), 0.0, 1.0)


## Poe na arvore uma cena pesada, contando os nos que nascem, sem deixar a carta parar
func monta(pai: Node, cena: Node, esperados: int, de: float, ate: float, previa: Camera3D = null) -> int:
	_previa = previa
	var total := acompanha(pai.add_child.bind(cena), esperados, de, ate)
	_previa = null
	return total


func acompanha(montar: Callable, esperados: int, de: float, ate: float) -> int:
	_nos = 0
	_superficies = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE)
	_faixa = [esperados, de, ate]
	get_tree().node_added.connect(_nasceu)
	montar.call()
	get_tree().node_added.disconnect(_nasceu)
	anda(ate)
	return _nos


func _nasceu(n: Node) -> void:
	_nos += 1
	anda(lerpf(_faixa[1], _faixa[2], minf(float(_nos) / _faixa[0], 1.0)))
	pulsa()
	# Na vila estes são os fins da praia, da vegetação e das casas.
	# Desenhar antes da troca de materiais das plantas trava a montagem.
	if _previa and (n is CanvasLayer or n is DirectionalLight3D or n is Camera3D):
		preparar(_previa)


## Sem objetos no campo de visão, o Godot já põe as superfícies na fila
## sem precisar delas no mesmo quadro. Só a carta vai para a tela.
func preparar(cam: Camera3D, concluir := false) -> void:
	if DisplayServer.get_name() == "headless" or not RenderingServer.get_rendering_device(): return
	var tela := cam.get_viewport()
	var mascara := cam.cull_mask
	var sem_3d := tela.disable_3d
	cam.cull_mask = 0
	tela.disable_3d = false
	if tela is SubViewport: tela.render_target_update_mode = SubViewport.UPDATE_ONCE
	var dt := _relogio()
	_vive(dt)
	RenderingServer.force_draw(true, dt)
	cam.cull_mask = mascara
	tela.disable_3d = sem_3d
	if concluir:
		var novas := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE) - _superficies
		if novas > 0:
			if not tela is SubViewport: tela.disable_3d = true
			_esperar_desenhos(mini(3200, novas * 60))
			tela.disable_3d = sem_3d
	else:
		pulsa()


## O contador mede pedidos, não o fim das compilações. Uma amostra curta
## por vez verifica se os fios já estão livres. Com cache sai na primeira.
## O teto por superfície evita aguardar outros trabalhos da fila.
func _esperar_desenhos(limite_ms: int) -> void:
	var fios: int = ProjectSettings.get_setting("threading/worker_pool/max_threads", -1)
	if fios <= 0: fios = OS.get_processor_count()
	var prazo := Time.get_ticks_msec() + limite_ms
	var ids := PackedInt64Array()
	ids.resize(fios)
	while Time.get_ticks_msec() < prazo:
		var proxima := Time.get_ticks_msec() + 100
		var lote := WorkerThreadPool.add_group_task(func(i: int):
			ids[i] = OS.get_thread_caller_id()
			OS.delay_msec(1)
		, fios, -1, true)
		while not WorkerThreadPool.is_group_task_completed(lote):
			pulsa()
			OS.delay_msec(2)
		WorkerThreadPool.wait_for_group_task_completion(lote)
		var livres := {}
		for id in ids: livres[id] = true
		if livres.size() == fios: break
		while Time.get_ticks_msec() < mini(proxima, prazo):
			pulsa()
			OS.delay_msec(3)


## A meio de um trabalho longo: responde ao sistema e desenha mais uma imagem da carta
func pulsa() -> void:
	var agora := Time.get_ticks_usec()
	if agora - _ultimo < 30000 or DisplayServer.get_name() == "headless": return
	DisplayServer.force_process_and_drop_events(); var dt := _relogio(); _vive(dt); RenderingServer.force_draw(true, dt)


func _process(_dt: float) -> void:
	var dt := _relogio()  # tempo de verdade: ao retomar uma viagem o relogio do jogo corre vinte vezes mais depressa
	if not aberta: return
	_mapa.passo(dt if _mapa.aberta else _dt); _vive(dt); _desde += dt
	if _mapa.aberta and _raiz.modulate.a >= 1.0:
		_dica.modulate.a = clampf(minf(_desde / .5, (TROCA - _desde) / .5), 0.0, 1.0) if _tempo > TROCA - .6 else 1.0
		if _desde > TROCA: _desde = 0.0; _qual = (_qual + 1) % DICAS.size(); _dica.text = DICAS[_qual]


func _relogio() -> float:
	var agora := Time.get_ticks_usec(); var d := agora - _ultimo; _ultimo = agora
	if aberta: maior_espera = maxi(maior_espera, d / 1000)
	return d / 1e6


## So o que se pode mexer sem esperar pelo fim do quadro: posicoes e valores dos sombreadores
func _vive(dt: float) -> void:
	_tempo += dt; var d := minf(dt, .1)
	visto = minf(maxf(visto, visto + (real - visto) * (1.0 - exp(-(4.5 if real < 1.0 else 7.0) * d))), 1.0)
	if visto < real or visto < .96: visto = minf(visto + d * .008, 1.0)  # nunca fica completamente parado
	_mapa.barco_em(visto); _mapa.vive(_tempo, d); _mesa.material.set_shader_parameter(&"pulso_vela", sin(_tempo * 11.0) * .5 + sin(_tempo * 17.3) * .5)


## A nossa carta nautica, a ocupar o ecra e sem teclas: rota, barquinho e a bussola de latao em cima do papel
class Mapa extends Carta:
	const TINTA := Color(.24, .14, .08)
	## Pontinhos por andar, tracos vermelhos no que ja se navegou
	const TRACEJADO := "shader_type canvas_item;
uniform float feito = 0.0;
uniform float tracos = 40.0;
void fragment() {
	float t = fract(UV.x * tracos);
	float antes = step(UV.x, feito);
	float cheio = smoothstep(0.0, 0.08, t) * smoothstep(0.62, 0.54, t);
	float ponto = smoothstep(0.5, 0.36, length(vec2((t - 0.3) * 2.6, UV.y - 0.5)));
	COLOR = vec4(mix(vec3(0.33, 0.22, 0.13), vec3(0.70, 0.16, 0.10), antes), mix(ponto * 0.5, cheio * 0.92, antes));
}"
	const ROTA: Array[Vector2] = [Vector2(.172, .40), Vector2(.275, .67), Vector2(.47, .58), Vector2(.60, .30), Vector2(.76, .36), Vector2(.845, .27)]  ## da vila ao farol, em fracoes da folha
	var rota := Line2D.new()
	var barquinho := Node2D.new()
	var bussola := Node2D.new()
	var agulha := Sprite2D.new()
	var _curva := Curve2D.new()
	var _giro := 0.0
	var _vel := 0.0

	func _init() -> void:
		var tinta := ShaderMaterial.new(); tinta.shader = Shader.new(); tinta.shader.code = TRACEJADO; rota.material = tinta; rota.texture = PlaceholderTexture2D.new(); rota.texture_mode = Line2D.LINE_TEXTURE_STRETCH; rota.joint_mode = Line2D.LINE_JOINT_ROUND
		ilhas = [{"pos": Vector2(0, 60), "raio": 60.0, "tipo": &"vila", "nome": "Nossa vila"}, {"pos": Vector2(400, 0), "raio": 60.0, "tipo": &"farol", "nome": "Farol"}, {"pos": Vector2(292, 210), "raio": 14.0, "tipo": &"rocha", "nome": "Pedras"}]

	func _ready() -> void:
		super(); _barra_rotulos.hide()
		_tela_marcas.add_child(rota)
		barquinho.draw.connect(_desenha_barco); _tela_marcas.add_child(barquinho)
		var sombra := Sprite2D.new(); sombra.texture = preload("res://menu/art/bussola.png"); sombra.modulate = Color(.08, .04, .02, .42); sombra.position = Vector2(16, 26); sombra.scale = Vector2.ONE * 1.03
		var disco := Sprite2D.new(); disco.texture = sombra.texture; agulha.texture = preload("res://menu/art/agulha.png")
		for s: Sprite2D in [sombra, disco, agulha]: s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; bussola.add_child(s)
		_caixa_carta.add_child(bussola); _atualizar_layout(true); _tela_mapa.queue_redraw()

	func _process(_dt: float) -> void: pass  # quem manda e o Carregando, com o tempo de verdade
	func _input(_e: InputEvent) -> void: pass
	func _processar_entradas(_dt: float) -> void: pass
	func _atualizar_rotulos() -> void: pass
	func _desenhar_marcas() -> void: pass
	func _construir_trilha_vila(_c: Vector2, _r: float, _i: int) -> void: pass

	## No lugar da rosa desenhada fica a bussola de latao; os rumos do mapa saem dela
	func _construir_rosa_dos_ventos(centro: Vector2, raio: float) -> void:
		bussola.set_meta(&"centro", centro); bussola.scale = Vector2.ONE * (raio * 1.36 / 474.0); _posiciona_bussola()

	func _posiciona_bussola() -> void: bussola.position = _tela_mapa.position + _recorte_mapa.position + bussola.get_meta(&"centro", Vector2.ZERO)

	func _construir_baleia(_c: Vector2, esc: float) -> void: super(Vector2(_tela_mapa.size.x * .44, _tela_mapa.size.y * .29), esc * 1.25)

	func _atualizar_layout(forcar: bool) -> void:
		var tam := get_viewport().get_visible_rect().size
		if tam.x < 10.0 or tam.y < 10.0 or (not forcar and tam.is_equal_approx(_ultimo_tam_tela)): return
		for t: Control in [_caixa_carta, _recorte_mapa, _tela_mapa, _tela_marcas]: if t.anchor_right != 0.0 or t.anchor_bottom != 0.0: t.set_anchors_preset(Control.PRESET_TOP_LEFT, true)
		_ultimo_tam_tela = tam; _escala_res = minf(tam.y / 1080.0, tam.x / 1920.0) * 1.34
		_caixa_carta.size = Vector2(minf(tam.x * .925, tam.y * 1.75), tam.y * .845); _caixa_carta.position = Vector2((tam.x - _caixa_carta.size.x) * .5, tam.y * .024)
		var m := _margens(); _recorte_mapa.position = m.position; _recorte_mapa.size = m.size
		for t: Control in [_tela_mapa, _tela_marcas]: t.position = Vector2.ZERO; t.size = m.size
		_curva.clear_points(); var p: Array[Vector2] = []
		for q: Vector2 in ROTA: p.append(q * m.size)
		for i in p.size():
			var d := (p[mini(i + 1, p.size() - 1)] - p[maxi(i - 1, 0)]) * .21; _curva.add_point(p[i], -d, d)
		rota.points = _curva.tessellate_even_length(5, 9.0); rota.width = 8.0 * _escala_res; rota.material.set_shader_parameter(&"tracos", roundf(_curva.get_baked_length() / (27.0 * _escala_res)))
		barquinho.scale = Vector2.ONE * _escala_res * .98; barquinho.queue_redraw(); _mapa_sujo = true

	func _margens() -> Rect2:
		var c := _caixa_carta.size; return Rect2(c.x * .040, c.y * .055, c.x * .920, c.y * .885)

	func _atualizar_visual_desdobra() -> void:
		var tam := get_viewport().get_visible_rect().size; var c := _caixa_carta.size; var inv := 1.0 - _progresso
		_caixa_carta.position.y = tam.y * .024 + inv * inv * inv * c.y * .95; _mat_papel.set_shader_parameter(&"progresso", _progresso)
		var m := _margens(); var meia := lerpf(.25, .50, smoothstep(.18, .98, _progresso)); var esq := maxf(m.position.x, c.x * (.522 - meia)); var dir := minf(m.end.x, c.x * (.478 + meia))
		_recorte_mapa.position = Vector2(esq, m.position.y); _recorte_mapa.size = Vector2(maxf(4.0, dir - esq), m.size.y)
		for t: Control in [_tela_mapa, _tela_marcas]: t.position = Vector2(m.position.x - esq, 0.0); t.size = m.size; t.modulate = Color(1.0, .97, .92, smoothstep(.10, .45, _progresso))
		_posiciona_bussola(); bussola.modulate.a = smoothstep(.55, .95, _progresso)

	func _desenhar_mapa() -> void:
		if _mapa_sujo: _reconstruir_geometria()
		for i in _poly_pts.size(): _tela_mapa.draw_colored_polygon(_poly_pts[i], _poly_cor[i])
		for i in _traco_pts.size(): _tela_mapa.draw_polyline(_traco_pts[i], _traco_cor[i], _traco_larg[i], true)
		for i in _rot_txt.size():
			var r := _rot_rects[i]; var tam := int(_rot_tam[i] * 1.16); var larg := LETRA_FORTE.get_string_size(_rot_txt[i], HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x; var onde := Vector2(r.get_center().x - larg * .5, _rot_pos[i].y)
			_tela_mapa.draw_string_outline(LETRA_FORTE, onde, _rot_txt[i], HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 9, Color(.96, .89, .72, .8)); _tela_mapa.draw_string(LETRA_FORTE, onde, _rot_txt[i], HORIZONTAL_ALIGNMENT_LEFT, -1, tam, _rot_cor[i])

	func barco_em(p: float) -> void:
		rota.material.set_shader_parameter(&"feito", p)
		if _curva.point_count > 1: barquinho.position = _curva.sample_baked(p * _curva.get_baked_length(), true)

	## Balanco do barquinho e agulha de latao, sempre virada para ele
	func vive(t: float, dt: float) -> void:
		barquinho.rotation = sin(t * 2.3) * .085; _mat_papel.set_shader_parameter(&"pulso_chama", sin(t * 13.5) * .55 + sin(t * 21.7) * .45)
		var d := barquinho.global_position - bussola.global_position; var quer := atan2(d.x, -d.y) + sin(t * 1.7) * .05
		_vel += (wrapf(quer - _giro, -PI, PI) * 26.0 - _vel * 3.4) * dt; _giro += _vel * dt; agulha.rotation = _giro

	func _desenha_barco() -> void:
		var b := barquinho; var casco := PackedVector2Array([Vector2(-34, -9), Vector2(36, -11), Vector2(25, 9), Vector2(-24, 9)])
		for q: Array in [[Vector2(-46, 13), 18.0], [Vector2(4, 16), 22.0], [Vector2(46, 12), 16.0]]: b.draw_arc(q[0] + Vector2(0, -q[1] * .55), q[1], .7, PI - .7, 12, Color(TINTA, .55), 2.4, true)
		b.draw_line(Vector2(1, -8), Vector2(1, -78), TINTA, 4.0, true)
		var vela := PackedVector2Array([Vector2(5, -74), Vector2(20, -56), Vector2(29, -36), Vector2(32, -17), Vector2(5, -17)]); var proa := PackedVector2Array([Vector2(-3, -70), Vector2(-3, -17), Vector2(-28, -17), Vector2(-18, -38)])
		for q: Array in [[vela, Color("fbf1d6")], [proa, Color("f0dfb4")], [casco, Color("8a4a24")]]: b.draw_colored_polygon(q[0], q[1]); var volta: PackedVector2Array = q[0]; volta = volta.duplicate(); volta.append(volta[0]); b.draw_polyline(volta, TINTA, 3.2, true)
		b.draw_colored_polygon(PackedVector2Array([Vector2(5, -47), Vector2(25, -47), Vector2(29, -36), Vector2(5, -36)]), Color("2f6f9e")); b.draw_line(Vector2(-31, -2), Vector2(31, -3), Color("d8a65a"), 3.0, true)
		b.draw_colored_polygon(PackedVector2Array([Vector2(1, -92), Vector2(1, -79), Vector2(-20, -86)]), Color("c8321f"))
