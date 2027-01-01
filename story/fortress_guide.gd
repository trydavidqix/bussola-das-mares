extends Control
var ponto = Vector2.ZERO
var tempo = 0.
var tem = false
var pulso = 0.
const OURO = Color("ffe9a8")
const MAR = Color("102541")

func apagar():
	tem = false
	tempo = 0.
	queue_redraw()

func marcar(cam,alvo,t):
	pulso += .06
	tempo = t
	tem = alvo!=null and not cam.is_position_behind(alvo)
	if tem:
		var tam = get_viewport_rect().size
		ponto = cam.unproject_position(alvo).clamp(Vector2(62,157),tam-Vector2(62,66))
	queue_redraw()

func _draw():
	if tem:
		var c = ponto-Vector2(0,14.+sin(pulso)*4.)
		var marca = PackedVector2Array([c+Vector2(-13,-8),c+Vector2(0,-3),c+Vector2(13,-8),c+Vector2(0,8)])
		draw_colored_polygon(marca,OURO)
		marca.append(marca[0])
		draw_polyline(marca,MAR,3.,true)
	if tempo>0:
		var c = Vector2(get_viewport_rect().size.x-112,98)
		draw_circle(c,53,MAR)
		draw_arc(c,46.,-PI/2,-PI/2+TAU*tempo/5.,80,Color("79f6fc"),6.,true)
		draw_string(ThemeDB.fallback_font,c+Vector2(-49,11),"%.1f"%tempo,HORIZONTAL_ALIGNMENT_CENTER,98,32,OURO)
