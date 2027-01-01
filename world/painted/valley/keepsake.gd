extends Node3D
const Sala := preload("res://world/dad_workshop/room.gd")
const Pintor := preload("res://world/village/painter.gd")
const ENVOLVER := {
	&"coluna":Vector3(0,1,.24), &"peito":Vector3(0,1,.37), &"pescoco":Vector3(0,1,.6),
	&"bracoE":Vector3(.52,-1.,.92), &"antebracoE":Vector3(-.22,-.72,1.), &"maoE":Vector3(-.65,-.4,1.),
	&"bracoD":Vector3(-.62,-1.15,1.), &"antebracoD":Vector3(.16,-.85,1.), &"maoD":Vector3(.44,-.38,1.)
}
const ABRACAR := {
	&"bracoE":Vector3(1.38,-.08,1.), &"antebracoE":Vector3(.77,.67,1.), &"maoE":Vector3(.16,.22,1.),
	&"bracoD":Vector3(-1.38,-.08,1.), &"antebracoD":Vector3(-.77,.67,1.), &"maoD":Vector3(-.16,.22,1.)
}
var sala: Sala
var pai: Ator
var menino: Ator
var mico: Ator
var ilha: Node3D
var abrigo := Node3D.new()
var bolso := Node3D.new()
var amuleto: Node3D
const Despertar := preload("awakening.gd")
var gesto: Despertar
var sombra_caju: MeshInstance3D

func preparar(_mundo: Node3D) -> void:
	# Separar os dois pisos do terreno e de qualquer raio de jogo.
	position = Vector3(0,12,83)
	sala = Sala.new()
	sala.position.z = 45.
	sala.hide()
	sala.process_mode = PROCESS_MODE_DISABLED
	add_child(sala)
	sala.revirada(false)
	sala.ambiente.adjustment_enabled = true
	sala.ambiente.adjustment_saturation = .84
	sala.ambiente.adjustment_brightness = 1.035
	sala.ambiente.ssao_enabled = true
	sala.ambiente.ssao_radius = .44
	sala.ambiente.ssao_intensity = 2.
	var casca := sala.get_node("CalMadeiraETelha") as MeshInstance3D
	casca.material_overlay = Pintor.pintar(preload("workshop.gdshader"))
	pai = Ator.criar("pai",Color(.82,.5,.31),.751)
	if "forcar" in pai.corpo: pai.corpo.set("forcar",0)
	menino = Ator.criar("menino",Color(.87,.55,.4),.65)
	sala.add_child(pai)
	if pai.corpo.has_method("preparar_entrada"):
		pai.corpo.preparar_entrada()
	sala.add_child(menino)
	pai.de_pe(Vector3(-.67,0,-.28),Vector3(-.12,0,-.14))
	menino.de_pe(Vector3(-.271,0,-.191),pai.position)
	sala.sombra(sala,pai.position,.93,.87)
	sala.sombra(sala,menino.position,.61,.66)
	abrigo.hide()
	abrigo.process_mode = PROCESS_MODE_DISABLED
	add_child(abrigo)
	_preparar_abrigo(_mundo)

func forja() -> void:
	sala.process_mode = PROCESS_MODE_INHERIT
	sala.show()
	pai.posar(ENVOLVER)
	menino.posar(ABRACAR)
	menino.dormir(true)
	sala.camera.fov = 43.
	focar(.0)

func focar(t: float) -> void:
	sala.camera.position = Vector3(.64-.25*smoothstep(.0,5.,t),1.41,1.79-.15*t/5.)
	sala.camera.look_at(sala.to_global(Vector3(-.49,1.08,-.14)))

func acordar(_mundo: Node3D, cam: Camera3D) -> void:
	sala.hide()
	sala.process_mode = PROCESS_MODE_DISABLED
	ilha.show()
	ilha.acabamento.show()
	ilha.process_mode = PROCESS_MODE_INHERIT
	abrigo.global_position = preload("res://story/dream_island.gd").ARVORE
	abrigo.rotation.y = -PI/2
	menino.reparent(abrigo,false)
	menino.pose.peso = 0.
	menino.de_pe(Vector3(-.23,0,0),Vector3.RIGHT)
	menino.dormir(true)
	menino.toca(&"sentado",1.,0.)
	gesto = Despertar.new()
	menino.corpo.esqueleto.add_child(gesto)
	mico.toca(&"andar",.62,0.)
	abrigo.process_mode = PROCESS_MODE_INHERIT
	abrigo.show()
	cam.environment = ilha.camera.camera.environment
	cam.fov = 39.
	cam.make_current()
	despertar(0.,cam)

func _preparar_abrigo(_mundo: Node3D) -> void:
	ilha = preload("res://world/painted/dreams/island.tscn").instantiate()
	ilha.historia = self
	ilha.top_level = true
	add_child(ilha)
	ilha.sozinha = false
	ilha.hora(.32)
	ilha.sol_exterior.light_energy = .31
	ilha.iluminar(Color("ffdab0"),Color("c4c6df"),Color("ffe5ce"),.32)
	for ator in [ilha.menino,ilha.mico,ilha.camera]:
		ator.process_mode = PROCESS_MODE_DISABLED
		ator.hide()
	ilha.hide()
	ilha.acabamento.hide()
	ilha.process_mode = PROCESS_MODE_DISABLED
	abrigo.add_child(bolso)
	bolso.position = Vector3(-.09,0,.422)
	bolso.add_child(preload("res://player/equipment/items.gd").new().montar(&"mochila",true))
	amuleto = preload("res://world/painted/dreams/pieces/catacumba/amuleto.scn").instantiate()
	bolso.add_child(amuleto)
	amuleto.position = Vector3(0,.19,.1)
	amuleto.scale = Vector3.ONE*.76
	amuleto.rotation = Vector3(-.68,0,-.1)
	mico = Ator.criar("mico",Color(.42,.28,.27),.21)
	abrigo.add_child(mico)
	mico.de_pe(Vector3(.77,.002,0),Vector3(-.15,0,.14))
	sala.sombra(abrigo,Vector3(-.31,0,0),1.69,.67)
	sala.sombra(abrigo,Vector3(.14,0,.115),.34,.19)
	sala.sombra(abrigo,Vector3(.09,0,-.13),.34,.19)
	sombra_caju = sala.sombra(abrigo,mico.position,.52,.45)
	sala.sombra(abrigo,bolso.position,.55,.49)

func despertar(t: float, cam: Camera3D) -> void:
	gesto.tempo = t
	var u := smoothstep(.5,3.42,t)
	var perto := smoothstep(.05,1.83,t)
	mico.position = Vector3(.825,.002,.21).lerp(Vector3(.455,.002,.162),perto)
	sombra_caju.position = mico.position+Vector3.UP*.009
	if t>1.64 and mico.anim.current_animation==&"andar":
		mico.toca(&"parado")
	var fechado := t<.79 or (t>2.36 and t<2.96)
	if fechado == menino.corpo.is_processing():
		menino.dormir(fechado)
	cam.global_position = abrigo.to_global(Vector3(.39+.08*u,1.08-.4*u,1.88-.312*u))
	cam.look_at(abrigo.to_global(Vector3(.042,.22+.092*u,.093)))

func cartao(tela: Legenda) -> void:
	var luz := ColorRect.new()
	luz.color = Color(.033,.039,.106,.76)
	luz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	luz.set_anchors_preset(Control.PRESET_FULL_RECT)
	tela.add_child(luz)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	luz.add_child(centro)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation",19)
	centro.add_child(coluna)
	for linha: Array in [["B Ú S S O L A   D A S   M A R É S",25,"f0c687"],["O primeiro sonho",70,"fff2d6"],["Fim da versão 1",34,"f7dbab"]]:
		var rotulo := Label.new()
		rotulo.text = linha[0]
		rotulo.add_theme_font_size_override("font_size",linha[1])
		rotulo.add_theme_color_override("font_color",Color(linha[2]))
		rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		coluna.add_child(rotulo)
	luz.modulate.a = .0
	luz.create_tween().tween_property(luz,"modulate:a",1.,1.4)
