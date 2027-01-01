extends Control
## Faixa de ondas posicionada pelo ângulo do chamado em relação à câmera.
var ativo := false
var angulo := 0.
var pulso := 0.
var resposta := -9.
var perto := .0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func responder(t: float) -> void:
	resposta = t

func orientar(cam: Node3D, d: Vector3, t: float, metros: float) -> void:
	angulo = atan2(cam.global_basis.x.dot(d),-cam.global_basis.z.dot(d))
	perto = 1.-smoothstep(2.,21.,metros)
	pulso = fposmod(t-maxf(0.,resposta),lerpf(2.,1.06,perto))
	queue_redraw()

func _draw() -> void:
	if not ativo: return
	var dir := Vector2(sin(angulo),-cos(angulo))
	var centro := size*.5 + dir*Vector2(size.x*.32,size.y*.24)
	for i in 3:
		var u := fposmod(pulso*.69-.127*i,1.)
		var a := dir.angle()+PI
		var r := 22.+u*67.
		var cor := Color(1.,.87,.55,.88*(1.-u))
		draw_arc(centro,r,a-.74,a+.74,28,Color(.11,.06,.22,cor.a*.5),7.,true)
		draw_arc(centro,r,a-.74,a+.74,28,cor,3.8,true)
	draw_circle(centro,5.+perto*3.,Color("ffefb8"))
