extends Control
## Legendas das três pausas. O jogo deixa de atualizar o painel enquanto o menu está aberto.
var jogo
var menu := PanelContainer.new()
var fundo_pausa: StyleBoxFlat
var comando := false:
	set(valor):
		if comando == valor: return
		comando = valor
		if menu.visible: queue_redraw()

func texto(t: String, y: float, tam: int, cor := Color("fff6df")) -> void:
	var pos := Vector2(0,y)
	draw_string_outline(ThemeDB.fallback_font,pos,t,HORIZONTAL_ALIGNMENT_CENTER,size.x,tam,9,Color("162333"))
	draw_string(ThemeDB.fallback_font,pos,t,HORIZONTAL_ALIGNMENT_CENTER,size.x,tam,cor)

func avisar_volta(fechar: Button, frase: String) -> void:
	menu.visibility_changed.connect(queue_redraw)
	# Fora do menu, reproduz o fundo do botão sobre o painel sem deslocar o texto.
	var painel: StyleBoxFlat = menu.get_theme_stylebox("panel")
	fundo_pausa = fechar.get_theme_stylebox("normal").duplicate()
	fundo_pausa.bg_color = painel.bg_color.blend(fundo_pausa.bg_color)
	fundo_pausa.set_content_margin_all(0)
	fundo_pausa.expand_margin_left = 16
	fundo_pausa.expand_margin_right = 16
	var aviso := Label.new()
	fechar.add_child(aviso)
	aviso.add_theme_stylebox_override("normal",fundo_pausa)
	aviso.mouse_filter = MOUSE_FILTER_IGNORE
	aviso.set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM)
	aviso.grow_horizontal = GROW_DIRECTION_BOTH
	aviso.offset_top = 6
	aviso.add_theme_font_size_override("font_size",26)
	aviso.add_theme_color_override("font_color",Color("ffe49d"))
	aviso.add_theme_color_override("font_outline_color",Color("162333"))
	aviso.add_theme_constant_override("outline_size",9)
	aviso.text = frase

func _linha_comandos(t: String, y: float) -> void:
	const TAM := 29
	var fonte := ThemeDB.fallback_font
	var medida := fonte.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,TAM)
	var pos := Vector2((size.x-medida.x)*.5,y-fonte.get_ascent(TAM))
	draw_style_box(fundo_pausa,Rect2(pos,medida))
	texto(t,y,TAM)

func dicas(acao: String, avisos := PackedFloat32Array()) -> void:
	if menu.visible:
		var luta := "X atacar ou lançar    LB defender ou mirar    RT rolar    Y relógio" if comando else "E atacar ou lançar    Q defender ou mirar    G rolar    H relógio"
		var acoes := "B correr    A pular    ↑ %s    → pegar    Start menu" if comando else "WASD andar    Shift correr    Espaço pular    T %s    F pegar    M modo calmo    R recomeçar    Esc menu"
		# Na pausa, coloque as duas linhas abaixo de qualquer sinal que ficaria sobre elas.
		var topo := 220.
		avisos.sort()
		for y in avisos:
			if y>=topo-56. and y<=topo+86.: topo = minf(465.,y+60.)
		_linha_comandos("Luta   •   "+luta,topo)
		_linha_comandos("Ações   •   "+acoes % acao,topo+51.)
	elif jogo.tentativas>=2 and jogo.vida>0 and jogo.ajuda>0. and not jogo.a.calmo:
		var dica := "Aperte Start e escolha Modo calmo com A." if comando else "Aperte M para ligar o modo calmo."
		texto(dica,180,32,Color("ffe49d"))
