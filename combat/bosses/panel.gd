extends Control
## Corações e três faixas como na Criatura das Rochas.
const TINTA := Color("162333")
const CREME := Color("fff1cb")
const ABERTO := Color("65ffe2")
var jogo
var derrotas := 0

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE

func texto(s: String, y: float, tam: int, cor := CREME) -> void:
	var p := Vector2(0,y)
	draw_string_outline(ThemeDB.fallback_font,p,s,HORIZONTAL_ALIGNMENT_CENTER,size.x,tam,10,TINTA)
	draw_string(ThemeDB.fallback_font,p,s,HORIZONTAL_ALIGNMENT_CENTER,size.x,tam,cor)

func _draw() -> void:
	var a = jogo.a
	var x := size.x*.5
	texto(jogo.nome,60,30)
	if not jogo.ativo: return
	if a.estado==a.DERROTA:
		if jogo.premiado: texto("+1 pérola",110,33,ABERTO)
		return
	for i in 5:
		var pontos := PackedVector2Array()
		for k in 48:
			var t := TAU*k/48.
			pontos.append(Vector2(76+i*52,66)+Vector2(16*pow(sin(t),3),-13*cos(t)+5*cos(2*t)+2*cos(3*t)+cos(4*t))*1.28)
		draw_colored_polygon(pontos,Color("f84b44") if jogo.vida>i*2 else TINTA)
		if jogo.vida==i*2+1: draw_colored_polygon(pontos.slice(0,25),TINTA)
		pontos.append(pontos[0])
		draw_polyline(pontos,CREME,2.5,true)
	draw_rect(Rect2(x-253,74,506,19),TINTA)
	draw_rect(Rect2(x-250,77,500.*a.vida/12.,13),ABERTO if jogo.aberto() else Color("ff9856"))
	for i in [1,2]: draw_rect(Rect2(x-252+i*500./3.,77,4,13),TINTA)
	if a.calmo: texto("Modo calmo",126,23)
	var pad: bool = jogo.c.pad
	if derrotas>=2 and not a.calmo and jogo.golpes<=1:
		texto("No menu inicial, escolha Opções. Em Modo calmo, aperte %s." % ("A" if pad else "Enter"),178,30,Color("ffe49d"))
	if a.estado==a.AVISO:
		var tecla := ("LB" if pad else "Q") if a.ataque==0 else ("RT" if pad else "G")
		var centro := Vector2(x,size.y-135)
		draw_circle(centro,37.,TINTA)
		draw_arc(centro,34.,-PI*.5,TAU*a.tempo/a.duracao-PI*.5,60,Color("ffc471"),6.,true)
		texto(tecla,centro.y+10,27)
		texto("LB  Defender    ·    RT  Rolar" if pad else "Q  Defender    ·    G  Rolar",size.y-57,30)
	elif jogo.aberto():
		texto(("X" if pad else "E")+"    Bata na pinça!",size.y-90,36,ABERTO)
