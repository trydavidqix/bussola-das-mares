# Costa do capítulo 8, com a passagem desobstruída e a gruta de maré.
extends "res://world/painted/dreams/island.gd"

func _acertar_margens():
	# Alterar só a cópia desta cena. O chão visual e o físico leem a mesma imagem.
	var mapa: Image = _texturas.uHeightTex.get_image()
	for v in range(280,342):
		for u in range(500,640):
			var x = (u-511.5)*PASSO
			var z = (v-511.5)*PASSO
			var h = mapa.get_pixel(u,v).r
			var rampa = smoothstep(33.,59.,x)
			var nivel = 1.18+8.82*rampa
			var peso = (1.-smoothstep(3.,6.,absf(z+106.)))*smoothstep(29.,34.,x)*(1.-smoothstep(57.,62.,x))
			h = lerpf(h,nivel,peso)
			var margem = (1.-smoothstep(10.,14.,absf(z+99.)))*(1.-smoothstep(7.,11.,absf(x-25.)))
			var galeria = (1.-smoothstep(3.4,6.,absf(z+96.)))*(1.-smoothstep(10.,14.,absf(x-10.)))
			var saida = (1.-smoothstep(3.2,6.,absf(x-3.)))*(1.-smoothstep(8.,11.,absf(z+103.)))
			h = lerpf(h,1.18,maxf(margem,maxf(galeria,saida)))
			mapa.set_pixel(u,v,Color(h,0,0))
	_texturas.uHeightTex = ImageTexture.create_from_image(mapa)

func _na_trilha(p: Vector3) -> bool:
	return (p.x>=-2 and p.x<34 and p.z>=-114 and p.z< -89) or (p.x>=34 and p.x<62 and absf(p.z+106)<5.)

func _abrir_trilha(grupo):
	for lote in grupo.get_children():
		if not lote is MultiMeshInstance3D: continue
		var mm = lote.multimesh
		var local = null
		for i in mm.instance_count:
			var t = mm.get_instance_transform(i)
			var p = lote.transform*t.origin
			if _na_trilha(p):
				if not local: local = mm.duplicate()
				t.origin.y -= 35
				local.set_instance_transform(i,t)
		if local: lote.multimesh = local

func _solidas(rochas:Node3D):
	_abrir_trilha(rochas)
	super(rochas)

func _vegetacao():
	var primeiro = get_child_count()
	super()
	for i in range(primeiro,get_child_count()):
		var grupo = get_child(i)
		_abrir_trilha(grupo)
		for filho in grupo.get_children():
			if filho is StaticBody3D:
				# A mata já traz os cilindros prontos. A raiz é a base do eixo inclinado.
				for forma in filho.get_children():
					if forma is CollisionShape3D and forma.shape is CylinderShape3D:
						var raiz = filho.transform * (forma.transform * (Vector3.DOWN * forma.shape.height * .5))
						if _na_trilha(raiz): forma.position.y -= 35.
			elif filho is Node3D and not filho is MultiMeshInstance3D: _abrir_trilha(filho)

func _ready():
	process_priority = 100
	msaa_anterior = get_viewport().msaa_3d
	mouse_anterior = Input.mouse_mode
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	_ilha()
	_detalhes()
	_vegetacao()
	rio = _material("rio")
	_lugares()
	_configurar_costa()
	_passeio()
	montagem = preload("coast.gd").new()
	add_child(montagem)
	montagem.montar(self)
	menino.position = Vector3(56,altura(56,-106)+.06,-106)
	mico.position = menino.position+Vector3.BACK
	camera._guinada = 1.45
	camera.teletransportar()
	hora(.18)
	_abrir_passeio.call_deferred()

func _abrir_passeio():
	# O capítulo é anexado depois de _ready e cuida dos obstáculos e do salvamento.
	if not is_inside_tree(): return
	for filho in get_children():
		if filho.has_signal("partiu"): return
	montagem.soltar()
	montagem.quebrado(montagem.cascalho)
	montagem.quebrado(montagem.parede)

func _physics_process(_dt):
	pass

func _unhandled_input(e:InputEvent):
	if e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif e is InputEventMouseButton and e.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
