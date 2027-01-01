extends "../fight_texts.gd"
var modo := Button.new()

func ligar(luta: Node) -> void:
	jogo = luta
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	add_child(menu)
	menu.set_anchors_and_offsets_preset(PRESET_CENTER)
	var lista := VBoxContainer.new()
	menu.add_child(lista)
	for item in [["Continuar",jogo.pausa],["Modo calmo",jogo.alternar],["Recomeçar",jogo.reiniciar],["Fechar",get_tree().quit]]:
		var b := modo if item[0]=="Modo calmo" else Button.new()
		b.text = item[0]
		b.custom_minimum_size = Vector2(420,72)
		b.add_theme_font_size_override("font_size",28)
		b.pressed.connect(item[1])
		lista.add_child(b)
		if b.text=="Fechar": avisar_volta(b,"Ao abrir de novo, a luta começa na praia." if jogo.get_parent()==get_tree().root else "Se fechar, você volta à trilha da Ilha dos Sonhos.")
	menu.hide()

func _draw() -> void:
	var a = jogo.a
	var x := size.x*.5
	if jogo.clarao>0. and not a.calmo: draw_rect(Rect2(Vector2.ZERO,size),Color(1.,.84,.49,jogo.clarao*1.86))
	var ar = jogo.arremessos
	if ar.mao:
		for i in range(1,20):
			var p: Vector3 = ar.arco(ar.mao.position,ar.alvo(),i*.05)
			if jogo.cam.is_position_in_frustum(p):
				var tela: Vector2 = jogo.cam.unproject_position(p)*size/get_viewport_rect().size
				draw_circle(tela,4.,Color("193847"))
				draw_circle(tela,2.7,Color("fff1a7"))
	for i in 5:
		var centro := Vector2(72+i*51,66)
		var pontos := PackedVector2Array()
		for k in 48:
			var t := TAU*k/48.
			pontos.append(centro+Vector2(16*pow(sin(t),3),-13*cos(t)+5*cos(2*t)+2*cos(3*t)+cos(4*t))*1.28)
		draw_colored_polygon(pontos,Color("f84b44") if jogo.vida>i*2 else Color("493747"))
		if jogo.vida==i*2+1:
			draw_colored_polygon(pontos.slice(0,25),Color("493747"))
		pontos.append(pontos[0])
		draw_polyline(pontos,Color("ffebbf"),2.5,true)
	if a.estado>=a.ACORDAR and a.estado<a.PREMIO:
		texto("CRIATURA DAS ROCHAS",55,23)
		draw_rect(Rect2(x-253,70,506,17),Color("162333"))
		draw_rect(Rect2(x-250,73,500.*a.vida/12.,11),Color("50e6da") if a.estado==a.ABERTO else Color("ff9856"))
		for i in [1,2]: draw_rect(Rect2(x-251+i*500./3.,73,3,11),Color("162333"))
	if jogo.mirando:
		var c := Vector2(x+64,size.y*.5)
		draw_arc(c,23,0,TAU,48,Color("162333"),8,true)
		draw_arc(c,23,-PI*.5,TAU*jogo.mira/1.5-PI*.5,48,Color("72ffe7"),5,true)
	if a.calmo: texto("Modo calmo",125,22)
	if not menu.visible and jogo.recado!="": texto(jogo.recado,size.y-115,33)
	if a.estado==a.AVISO and not a.calmo:
		var centro := Vector2(x,119)
		draw_circle(centro,22.,Color("172936"))
		draw_arc(centro,21,-PI*.5,TAU*a.tempo/a.duracao-PI*.5,42,Color("ffb55b"),3.,true)
		var dir: Vector2 = [Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT,Vector2.UP][a.ataque]
		draw_line(centro-dir*11.,centro+dir*11.,Color.WHITE,3.,true)
		for sinal in [-1,1]: draw_line(centro+dir*11.,centro+dir*2.+dir.orthogonal()*sinal*8.,Color.WHITE,3.,true)
	if jogo.ajuda>0. and not menu.visible:
		texto("X atacar/lançar    LB defender/mirar    RT rolar    A pular    ↑ subir    → pegar    Y relógio    Start menu" if comando else "WASD andar  Shift correr  E atacar/lançar  Q defender/mirar  G rolar  Espaço pular  T subir  F pegar  H relógio  M modo calmo  R centralizar  Esc menu",size.y-46,21)
	dicas("subir")
