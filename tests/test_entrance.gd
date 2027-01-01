extends SceneTree
## Entrada: titulo, configuracoes, comandos e carregamento, com teclas, comando e rato de verdade.
const ARQ := "user://viagem_entrada.cfg"
const AJU := "user://ajustes_entrada.cfg"
var falhas := 0
var contas := 0
var m: Node3D


func ver(certo: bool, texto: String) -> void:
	contas += 1
	if not certo: falhas += 1; print("FALHA ", texto)


func quadros(n: int) -> void:
	for q in n: await process_frame


func tecla(k: Key) -> void:
	for baixo: bool in [true, false]: var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = baixo; Input.parse_input_event(e); await quadros(2)


func botao(b: JoyButton) -> void:
	for baixo: bool in [true, false]: var e := InputEventJoypadButton.new(); e.button_index = b; e.pressed = baixo; e.device = 0; Input.parse_input_event(e); await quadros(2)


func clica(onde: Vector2, ate := Vector2.INF) -> void:
	var p := root.get_final_transform() * onde; var a := InputEventMouseButton.new(); a.button_index = MOUSE_BUTTON_LEFT; a.pressed = true; a.position = p; a.global_position = p; root.push_input(a); await quadros(1)
	if ate != Vector2.INF: var g := InputEventMouseMotion.new(); g.position = root.get_final_transform() * ate; g.global_position = g.position; g.button_mask = MOUSE_BUTTON_MASK_LEFT; root.push_input(g); await quadros(1); p = g.position
	var b := a.duplicate(); b.pressed = false; b.position = p; b.global_position = p; root.push_input(b); await quadros(1)


func foco() -> Control: return root.gui_get_focus_owner()


func apaga(f: String) -> void:
	if FileAccess.file_exists(f): DirAccess.remove_absolute(ProjectSettings.globalize_path(f))


func abre_menu() -> void:
	m = load("res://menu/menu.tscn").instantiate(); m.viagem.arquivo = ARQ; m.ajustes.arquivo = AJU; root.add_child(m); var t := Time.get_ticks_msec(); var antes := 0.0; var recuou := false
	while (not m.titulo.visible or m.carta.aberta) and Time.get_ticks_msec() - t < 90000: await process_frame; recuou = recuou or m.carta.visto < antes - .0001; antes = m.carta.visto
	ver(m.titulo.visible and not m.carta.aberta, "o titulo aparece"); ver(not recuou, "o barquinho nunca volta para tras"); await quadros(80)


func fecha_menu() -> void: m.queue_free(); await quadros(6)


func _initialize() -> void:
	await process_frame; apaga(ARQ); apaga(AJU); await abre_menu(); await _titulo(); await _config(); await _comandos(); await _aplica(); await fecha_menu(); await _guardados(); await _viagem()
	apaga(ARQ); apaga(AJU); print("TESTES ENTRADA %d, falhas %d" % [contas, falhas]); quit(1 if falhas else 0)


func _titulo() -> void:
	ver(not m.continuar.visible and m.continuar.disabled, "sem viagem guardada nao ha Continuar"); ver(foco() == m.comecar, "comeca em Comecar")
	ver(m.passeio != null and m.passeio.telas.filter(func(v: SubViewport) -> bool: return v.render_target_update_mode == SubViewport.UPDATE_ALWAYS).size() == 1, "so uma tela desenha a vila")
	for q: Array in [[KEY_RIGHT, m.configurar], [KEY_RIGHT, m.sair], [KEY_RIGHT, m.comecar], [KEY_LEFT, m.sair], [KEY_LEFT, m.configurar]]: await tecla(q[0]); ver(foco() == q[1], "seta leva a " + q[1].text)
	await quadros(120); var p: Vector2 = m.configurar.get_global_rect().get_center() - m.agulha.global_position; ver(absf(wrapf(m.agulha.rotation - atan2(p.x, -p.y), -PI, PI)) < .2, "a agulha aponta a escolhida: %.2f, era %.2f" % [m.agulha.rotation, atan2(p.x, -p.y)])
	await botao(JOY_BUTTON_DPAD_LEFT); ver(foco() == m.comecar, "comando anda no titulo"); foco().release_focus(); await tecla(KEY_RIGHT); ver(foco() == m.comecar, "foco perdido volta")
	var tudo := Rect2(Vector2.ZERO, root.get_visible_rect().size)
	for b: Control in [m.comecar, m.configurar, m.sair]: ver(tudo.encloses(b.get_global_rect()), b.text + " cabe no ecra")


func _config() -> void:
	var c: Configuracoes = m.config; m.configurar.grab_focus(); await tecla(KEY_ENTER); await quadros(40); ver(c.aberta and c.visible, "Enter abre as configuracoes"); ver(foco() == c._lista.get_child(0), "foco na primeira linha")
	var n := c._lista.get_child_count(); var esperadas := [&"musica", &"imagem", &"tela", &"camera", &"invertida", &"calmo"]
	if Configuracoes.TEM_SOM: esperadas.append(&"efeitos")
	ver(n == esperadas.size(), "linhas: %d" % n)
	for nome in esperadas: ver(c.linhas.has(nome), "opção " + str(nome))
	for i in range(1, n): await tecla(KEY_DOWN); ver(foco() == c._lista.get_child(i), "baixo leva a linha %d" % i)
	await tecla(KEY_DOWN); ver(foco() in [c.comandos, c.voltar], "baixo chega ao rodape")
	for nome: StringName in c.linhas:
		var l: Configuracoes.Linha = c.linhas[nome]; l.grab_focus(); var antes: int = m.ajustes.valores[nome]
		for k in 12: await tecla(KEY_LEFT)
		ver(m.ajustes.valores[nome] == l.de, "%s desce ate ao fim" % nome); await botao(JOY_BUTTON_DPAD_RIGHT); ver(m.ajustes.valores[nome] == l.de + 1, "%s sobe com o comando" % nome)
		for k in 12: await tecla(KEY_RIGHT)
		ver(m.ajustes.valores[nome] == l.ate, "%s sobe ate ao fim" % nome); l.poe(antes); ver(m.ajustes.valores[nome] == antes, "%s repoe" % nome)
	var b: Configuracoes.Linha = c.linhas[&"camera"]; var z := b._barra(); var o := b.get_global_rect().position
	await clica(o + Vector2(z.position.x + 2, 30)); ver(m.ajustes.valores[&"camera"] == 1, "clicar no inicio da barra: %d" % m.ajustes.valores[&"camera"]); await clica(o + Vector2(z.position.x + 2, 30), o + Vector2(z.end.x - 2, 30)); ver(m.ajustes.valores[&"camera"] == 9, "arrastar ate ao fim: %d" % m.ajustes.valores[&"camera"])
	var im: Configuracoes.Linha = c.linhas[&"imagem"]; await clica(im.get_global_rect().position + Vector2(im._barra().position.x + 40, 30)); ver(m.ajustes.valores[&"imagem"] == 1, "seta da esquerda com o rato: %d" % m.ajustes.valores[&"imagem"])


func _comandos() -> void:
	var c: Configuracoes = m.config; c.comandos.grab_focus(); await tecla(KEY_ENTER); await quadros(3); ver(c._quadro.visible and not c._lista.visible, "Comandos abre"); ver(foco() == c.voltar, "foco em Voltar"); var com := 0
	for linha: Array in Configuracoes.Comandos.ACOES:
		var k := Configuracoes.Comandos.de(linha)
		if k.is_empty(): print("sem acao neste jogo: ", linha[0]); continue
		com += 1; ver(not k[0].is_empty() and not k[1].is_empty(), "%s tem tecla e botao: %s" % [linha[0], k])
	ver(com >= 10, "acoes na lista: %d" % com); await botao(JOY_BUTTON_B); ver(not c._quadro.visible and c.aberta and foco() == c.comandos, "B volta a lista"); await tecla(KEY_ESCAPE); await quadros(40); ver(not c.visible and foco() == m.configurar, "Esc fecha e volta ao titulo")
	await botao(JOY_BUTTON_A); await quadros(40); ver(c.aberta, "A abre as configuracoes"); await botao(JOY_BUTTON_B); await quadros(40); ver(not c.visible, "B fecha as configuracoes")


## Os numeros chegam mesmo ao jogo, tambem a quem nasce depois
func _aplica() -> void:
	var a: Ajustes = m.ajustes; a.poe(&"musica", 0); var i := AudioServer.get_bus_index(&"Musica"); ver(i > 0 and AudioServer.is_bus_mute(i), "musica a zero cala"); a.poe(&"musica", 10); ver(not AudioServer.is_bus_mute(i) and absf(AudioServer.get_bus_volume_db(i)) < .01, "musica no maximo")
	var cam := CameraOrbital.new(); root.add_child(cam); a.poe(&"camera", 5); await quadros(2); var base := cam.velocidade_controle; a.poe(&"camera", 8); ver(absf(cam.velocidade_controle / base - pow(1.2, 3)) < .01, "camera mais rapida"); var nova := CameraOrbital.new(); root.add_child(nova); await quadros(2); ver(absf(nova.velocidade_controle - cam.velocidade_controle) < .001 and absf(nova.sensibilidade_rato - cam.sensibilidade_rato) < .0001, "camera que nasce depois tambem")
	a.poe(&"camera", 5); ver(absf(cam.velocidade_controle - base) < .001, "volta a velocidade de sempre")
	if Ajustes.sabe_inverter(): a.poe(&"invertida", 1); ver(cam.get(&"inverter_vertical") == true, "camera invertida"); a.poe(&"invertida", 0)
	cam.free(); nova.free(); var ar: Environment = m.fundo.vila.find_children("*", "WorldEnvironment", false, false)[0].environment; a.poe(&"imagem", 2); var antes := [ar.ssao_enabled, ar.volumetric_fog_enabled, root.scaling_3d_scale, root.msaa_3d]
	a.poe(&"imagem", 0); ver(not ar.ssao_enabled and not ar.volumetric_fog_enabled and root.scaling_3d_scale < .8 and m.passeio.telas[0].scaling_3d_scale < .8, "imagem leve"); a.poe(&"imagem", 2); ver([ar.ssao_enabled, ar.volumetric_fog_enabled, root.scaling_3d_scale, root.msaa_3d] == antes and root.scaling_3d_scale == 1.0, "imagem alta e a de sempre")


## O que se escolhe fica no disco; lixo no disco nao chega ao jogo
func _guardados() -> void:
	var a := Ajustes.new(); a.arquivo = AJU; root.add_child(a); a.poe(&"efeitos", 3); a.poe(&"imagem", 1); a.poe(&"musica", 6); a.guarda(); a.free(); var b := Ajustes.new(); b.arquivo = AJU; root.add_child(b); ver(b.valores[&"musica"] == 6 and b.valores[&"efeitos"] == 3 and b.valores[&"imagem"] == 1, "escolhas guardadas"); b.poe(&"imagem", 2); b.free()
	for lixo: String in ["", "nada disto e um ficheiro", "[ajustes]\nmusica=\"alta\"\nimagem=77\ncamera=-4\n"]:
		var f := FileAccess.open(AJU, FileAccess.WRITE); f.store_string(lixo); f.close(); var c := Ajustes.new(); c.arquivo = AJU; root.add_child(c)
		for nome: StringName in c.valores: ver(c.valores[nome] is int and c.valores[nome] >= Ajustes.LIMITES[nome][0] and c.valores[nome] <= Ajustes.LIMITES[nome][1], "ficheiro estragado: %s = %s" % [nome, c.valores[nome]])
		c.free()
	apaga(AJU)


## Comecar por cima de uma viagem pede dois toques; depois a historia abre e a entrada larga tudo
func _viagem() -> void:
	var c := ConfigFile.new(); c.set_value("viagem", "versao", 1); c.set_value("viagem", "estado", {"passo": &"casa"}); c.save(ARQ); await abre_menu(); ver(m.continuar.visible and foco() == m.continuar, "com viagem guardada comeca em Continuar")
	m.comecar.grab_focus(); await tecla(KEY_ENTER); ver(m.historia == null and m.certeza.visible, "primeiro toque so pergunta"); await tecla(KEY_RIGHT); await tecla(KEY_LEFT); ver(not m.certeza.visible, "mudar de opcao desiste"); await tecla(KEY_ENTER); ver(m.historia == null and m.certeza.visible, "pergunta outra vez"); await tecla(KEY_ENTER)
	var t := Time.get_ticks_msec()
	while not m.viagem.ligada and Time.get_ticks_msec() - t < 90000: await process_frame
	ver(m.historia != null and not m.falhou, "a historia abriu"); await quadros(200); ver(not m.carta.aberta and not m.tela.visible, "a carta sai da frente"); ver(m.passeio == null and m.fundo == null and root.find_children("*", "Passeio", true, false).is_empty(), "a entrada larga a vila de tras"); ver(not root.disable_3d and root.get_camera_3d() != null, "o jogo desenha o mundo"); ver(Engine.time_scale == 1.0, "tempo normal"); ver(m._ligados.is_empty(), "A e B voltam a ser so do jogo"); await fecha_menu()
