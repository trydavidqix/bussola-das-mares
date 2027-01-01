extends "res://world/painted/beach.gd"
## Bancada plana com a câmera, luz e aguada da Ilha Inicial.
const Montador := preload("builder.gd")
const NIVEL := 1.62

func altura(_x: float, _z: float) -> float:
	return NIVEL

func _ready():
	process_priority = 100
	msaa_anterior = get_viewport().msaa_3d
	mouse_anterior = Input.mouse_mode
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	_luz()
	_fundo()
	_jogador()
	var cidade := Montador.new()
	cidade.name = "Cidade"
	add_child(cidade)
	cidade.montar(self, Montador.DIR+"sample.json")

func _fundo():
	chao = ShaderMaterial.new()
	pedra = chao
	mar = _material("mar")
	# Água em torno da bancada, longe da linha de praia da ilha original.
	for campo in ["uHeightTex","uObjTex","uShoreTex","uRockTex"]:
		var im := Image.create(4,4,false,Image.FORMAT_RGBAF)
		im.fill(Color(24,24,.25,.3) if campo=="uShoreTex" else Color(50,0,0) if campo=="uRockTex" else Color(-8,0,0))
		mar.set_shader_parameter(campo,ImageTexture.create_from_image(im))
	var agua := MeshInstance3D.new()
	agua.mesh = _plano(360,360,mar)
	agua.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	agua.custom_aabb = AABB(Vector3(-5000,-4,-5000),Vector3(10000,8,10000))
	add_child(agua)
	nuvens = _material("ceu")
	var fundo := MeshInstance3D.new()
	fundo.mesh = QuadMesh.new()
	fundo.mesh.size = Vector2(2,2)
	fundo.material_override = nuvens
	fundo.custom_aabb = AABB(Vector3.ONE*-500,Vector3.ONE*1000)
	fundo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(fundo)
	var camada := CanvasLayer.new()
	var folha := ColorRect.new()
	folha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	folha.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	folha.material = _material("aguada")
	camada.add_child(folha)
	add_child(camada)

func _jogador():
	menino = Jogador.new()
	menino.name = "Menino"
	menino.add_child(JOGO._capsula(.24,1.2))
	menino.add_to_group(&"jogador")
	menino.nivel_agua = 0.
	menino.profundidade_nado = .72
	menino.altura_peito = .8
	menino.velocidade_andar = 2.6
	menino.velocidade_correr = 5.6
	menino.velocidade_planar_horizontal = 6.
	menino.velocidade_salto = 8.2
	menino.gravidade = 22.
	menino.floor_snap_length = .22
	menino.collision_mask |= 2
	JOGO.veste(menino,"res://characters/menino.glb",Color(.87,.55,.40),.65,1.39)
	menino.position = Vector3(7.7,NIVEL+.03,1)
	add_child(menino)
	camera = CameraOrbital.new()
	camera.alvo = menino
	camera.deslocamento_alvo = Vector3(0,.95,0)
	camera.distancia_base = 2.5
	camera.distancia_min = 1.8
	add_child(camera)
	camera._guinada = 0.0
	menino.angulo_frente = camera._guinada
	menino.corpo.rotation.y = camera._guinada
	camera.teletransportar()
	menino.referencia_camera = camera.camera
