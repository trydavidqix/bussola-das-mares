extends "res://combat/group_panel.gd"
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
		if b.text=="Fechar": avisar_volta(b,"Se fechar, você volta ao começo da luta com os piratas.")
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
		texto("CAPITÃO ESPECTRAL",55,23)
		draw_rect(Rect2(x-253,70,506,17),Color("162333"))
		draw_rect(Rect2(x-250,73,500.*a.vida/12.,11),Color("50e6da") if a.estado==a.ABERTO else Color("ff9856"))
		for i in [1,2]: draw_rect(Rect2(x-251+i*500./3.,73,3,11),Color("162333"))
	if jogo.mirando:
		var c := Vector2(x+64,size.y*.5)
		draw_arc(c,23,0,TAU,48,Color("162333"),8,true)
		draw_arc(c,23,-PI*.5,TAU*jogo.mira/1.5-PI*.5,48,Color("72ffe7"),5,true)
	if a.calmo: texto("Modo calmo",125,22)
	if not menu.visible and jogo.recado!="":
		var alvo: Vector3 = jogo.menino.position
		var altura := 1.94
		if "Balançar" in jogo.recado:
			alvo=jogo.fim
			altura=1.48
		elif "Cortar" in jogo.recado:
			alvo=jogo.NO
			altura=1.36
		elif "abertura" in jogo.recado: alvo=jogo.CAIS
		elif "amarra" in jogo.recado: alvo=jogo.amarra.position
		elif "Caju" in jogo.recado: alvo=jogo.caju.position; altura=1.3
		elif "coração" in jogo.recado: alvo=jogo.chefe.position; altura=2.56
		elif "cristal" in jogo.recado: alvo=jogo.cristal.position; altura=.72
		elif "barril" in jogo.recado:
			for f in jogo.grupo:
				if f.estado=="aviso" and f.golpe=="barril": alvo=f.position; altura=2.62
		var local := alvo+Vector3.UP*altura
		if alvo.distance_to(jogo.menino.position)<3.8 and not jogo.cam.is_position_behind(local):
			var ponto: Vector2 = jogo.cam.unproject_position(local)-Vector2(230,0)
			draw_string_outline(ThemeDB.fallback_font,ponto,jogo.recado,HORIZONTAL_ALIGNMENT_CENTER,460,20,5,Color("162333"))
			draw_string(ThemeDB.fallback_font,ponto,jogo.recado,HORIZONTAL_ALIGNMENT_CENTER,460,20,Color("ffefc4"))

	var avisos := PackedFloat32Array()
	for f in jogo.grupo:
		if f.estado!="aviso": continue
		var p: Vector3 = f.alvo if f.golpe=="bruma" and f.t/f.duracao<.6 else f.position
		var tela := indicado(p+Vector3.UP*2.15)
		if menu.visible: avisos.append(tela.y)
		var u: float = f.t/f.duracao
		var cor := Color("7ffffe" if f.golpe=="bruma" else "ffc355")
		draw_circle(tela,19,Color("162333"))
		draw_arc(tela,19,-PI*.5,TAU*u-PI*.5,48,cor,4,true)
		var dir := (tela-size*.5).normalized()
		if not jogo.cam.is_position_in_frustum(p+Vector3.UP):
			draw_colored_polygon(PackedVector2Array([tela+dir*14,tela-dir*9+dir.orthogonal()*9,tela-dir*9-dir.orthogonal()*9]),cor)
		else:
			draw_line(tela-Vector2(0,10),tela+Vector2(0,3),cor,4,true)
			draw_circle(tela+Vector2(0,10),2.6,cor)
	if jogo.cercado and jogo.caju.position.distance_to(jogo.menino.position)>=3.8:
		var pt := indicado(jogo.caju.position+Vector3.UP*1.04)
		if menu.visible: avisos.append(pt.y)
		draw_circle(pt,9,Color("122239"))
		draw_circle(pt,6,Color("ffe293"))

	dicas("usar a corda",avisos)


