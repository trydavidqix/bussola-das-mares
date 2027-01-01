extends "res://world/painted/starting_island/village/village.gd"

var sala = preload("tavern.gd").new()
var cidade
var maior
var cabo
var barco
var amarra: Transform3D

func _ready():
	ilha = preload("res://world/painted/starting_island/island.gd").new()
	super()
	# A versão pintada da Vila constrói a câmera do quarto por outra rota.
	if not orbita.get_parent(): vista_quarto.add_child(orbita)
	ilha.sol_exterior.rotation = Vector3(-.34,2.47,0)
	ilha.iluminar(Color("ffdaa5"),Color("eac2b9"),Color("ffce97"),.91)
	RenderingServer.instance_set_ignore_culling(ilha.firmamento.get_instance(),true)
	camera.atraso_alinhar = 600.
	camera.distancia_base = 3.6
	camera.camera.environment = ilha.ar_livre
	menino.referencia_camera = camera.camera
	camera.braco.add_excluded_object(mico.get_rid())
	mico.distancia_correr = 1.56
	mico.margem_camera = .49
	barco = get_node("BarcoAvo")
	amarra = barco.transform
	sala.position = Vector3(0,82.3,154.)
	add_child(sala)
	sala.camera.far = 23.
	interior(false)

func interior(sim):
	sala.visible = sim
	sala.process_mode = PROCESS_MODE_INHERIT if sim else PROCESS_MODE_DISABLED
	ilha.sol_exterior.visible = not sim
	# O salão está 82 m acima da praia e a lente alcança apenas 23 m.
	# O corte da câmera poupa a troca de visibilidade de toda a vegetação.
	ilha.set_process(not sim)
	ilha.firmamento.visible = not sim
	ilha.acabamento.visible = not sim
	get_node("Mar").visible = not sim
	camera.set_process_unhandled_input(not sim)
	camera.set_physics_process(not sim)
	if sim:
		sala.lente.orbita.zerar()
		sala.camera.make_current()
		menino.referencia_camera = sala.camera
		mico.camera = sala.camera
	else:
		camera.camera.make_current()
		menino.referencia_camera = camera.camera
		mico.camera = camera.camera

func preparar_volta():
	cidade = Node3D.new()
	maior = BarcoMaior.new()
	cabo = Node3D.new()
	add_child(maior)
	maior.process_mode = PROCESS_MODE_DISABLED
	maior.vela(.6)
	add_child(cabo)
	var obra = preload("res://world/village/workshop.gd").new()
	for i in 16:
		var a = i/16.
		var b = (i+1)/16.
		obra.tubo(Vector3(0,-.18*sin(a*PI),a*4.),Vector3(0,-.18*sin(b*PI),b*4.),.035,"cb9754",8)
	obra.juntar(cabo,"Reboque")
	# Recorte do cais original do pescador, no mar fora da ilha.
	cidade.name = "CidadePortuaria"
	add_child(cidade)
	cidade.position = Vector3(411,0,-130)
	cidade.process_mode = PROCESS_MODE_DISABLED
	const DIR = "res://world/painted/city/"
	var catalogo = {}
	for q in JSON.parse_string(FileAccess.get_file_as_string(DIR+"pieces/catalog.json")):
		catalogo[q.nome] = DIR+"pieces/"+q.familia+"/"+q.nome+".scn"
	for q in JSON.parse_string(FileAccess.get_file_as_string(DIR+"list.json")):
		if q.x < -90 or q.x > -30 or q.z < -2 or q.z > 65: continue
		if q.grupo not in ["Porto","Cidade"]: continue
		var p = load(catalogo[q.peca]).instantiate()
		p.position = Vector3(q.x,1.58 if q.grupo=="Cidade" else q.get("y",1.61),q.z)
		p.rotation_degrees.y = q.giro
		p.scale = Vector3.ONE*q.escala
		cidade.add_child(p)
	var cais = preload("res://world/village/workshop.gd").new()
	cais.caixa(Vector3(-43,-.5,34),Vector3(29,4.14,68),"947360")
	cais.caixa(Vector3(-59,-.5,10),Vector3(11,4.14,21),"947360")
	cais.caixa(Vector3(-68,-.5,1.5),Vector3(12,4.14,10),"947360")
	cais.juntar(cidade,"Base")

func descansar():
	if not cidade: return
	cidade.hide()
	maior.hide()
	cabo.hide()
	barco.show()
	barco.transform = amarra
	barco.reset_physics_interpolation()
