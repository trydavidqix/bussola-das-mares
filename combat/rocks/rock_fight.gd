extends "res://combat/fight_base.gd"
const Jogo := preload("res://world/game.gd")
const CENTRO := Vector3(-12,0,47)
const NOMES := ["Punho","Varrida","Investida","Salto"]
const RAIOS := [2.,4.35,1.95,3.55]
const PUNHO := 0
const VARRIDA := 1
const CORRIDA := 2
const SALTO := 3
var praia := preload("res://world/painted/beach.tscn").instantiate()
var menino := Jogador.new()
var cam := Camera3D.new()
var fx := preload("res://effects/ground.gd").new()
var areia := preload("res://combat/rocks/sand.gd").new()
var _som_calmo_anterior := SomDaCena.calmo
var som := preload("res://combat/rocks/sound.gd").new()
var painel := preload("res://combat/rocks/panel.gd").new()
var fera: Node3D = preload("res://characters/dreams/s-rochas.glb").instantiate()
var caju: Node3D = preload("res://combat/caju.gd").criar()
var luz := OmniLight3D.new()
var fenda := preload("res://characters/dreams/crevice.gd").new()
var ap: AnimationPlayer
var macaco: AnimationPlayer
var cristal := MeshInstance3D.new()
var objetos: Array[Node3D] = []
var vida := 10
var recado := ""
var tentativas := 0
var ponto := Vector3.ZERO
var rumo := Vector3.BACK
var origem := Vector3.ZERO
var destino := Vector3.ZERO
var eixo := Vector3.BACK
var giro := 0.
var altura := 0.
var queda := 0.
var passo := 0.
var defesa := 0.
var rolo := 0.
var lento := 0.
var relogio := 0.
var usado := false
var reacao := 0.
var lado := 0.
var contato := Vector3.ZERO
var onda := 0.
var epicentro := Vector3.ZERO
var nocaute := 0.
var dupla := false
var erros := 0
var resposta := false
var inclinacao := 0.
var distrai := false
var ataques := 0
var aviso_visivel := false
var guardou := false
var aparada := false
var partida := Vector3.ZERO
var saiu := false
var sol: DirectionalLight3D
var orbita := preload("res://player/manual_orbit.gd").new()
var mira := 1.5
var mirando := false
var vento := 0.
var centro_vento := Vector3.ZERO
var pedra_alta: Node3D
var piso_original: Mesh
var bordas: Array[Node3D] = []
var arremessos := preload("res://combat/rocks/throws.gd").new()
var ajuda := 10.
var montado := false
var subida := 0.
var inicio_subida := Vector3.ZERO
var batidas := 0
var sacode := 0.
var pediu_subir := 0.
var saida := 0.
var pouso := Vector3.ZERO

func _frente() -> Vector3:
	return Vector3.BACK.rotated(Vector3.UP,fera.rotation.y)

func _montar(dt: float) -> void:
	pediu_subir -= dt
	if not montado and not arremessos.mao and pediu_subir>0. and a.estado==a.ABERTO and a.tempo<3.35 and a.vida>a.minimo:
		if menino.position.distance_to(fera.position)<3.95 and menino.is_on_floor():
			montado = true
			batidas = 0
			sacode = 0.
			subida = 0.
			inicio_subida = menino.position
			pediu_subir = 0.
			luta.largar()
			luta.empunhar(&"maos")
			menino.set_physics_process(false)
			luta.an.set_process(false)
			luta.an.set_physics_process(false)
			if luta.an._mistura: luta.an._mistura.soltar()
			luta.ap.play("escalar",.09,1.9)
			a.tempo = 0.
	if not montado: return
	subida += dt
	var f := _frente()
	var base := solo(fera.position)
	var u := minf(1.,subida/.88)
	var apoio := base+f*.42+Vector3.UP*2.18
	var radial := (inicio_subida-base).slide(Vector3.UP)
	var dir := radial.normalized().rotated(Vector3.UP,radial.normalized().signed_angle_to(f,Vector3.UP)*smoothstep(0.,.42,u))
	var distancia := lerpf(radial.length(),2.49,smoothstep(0.,.36,u))
	var alto := 1.07*smoothstep(0.,.48,u)+1.11*smoothstep(.36,.9,u)
	if u<1.:
		menino.position = base+dir*lerpf(distancia,.42,smoothstep(.4,1.,u))+Vector3.UP*alto
		if u>.4 and luta.ap.assigned_animation!="transpor": luta.ap.play("transpor",.08,1.2)
	else:
		if not luta.ocupado() and luta.ap.assigned_animation!="luta/Sword_Idle":
			luta.empunhar(&"espada")
			luta.ap.play("luta/Sword_Idle",.09)
		menino.position = apoio
	menino.angulo_frente = atan2(dir.x,dir.z)
	menino.corpo.rotation.y = menino.angulo_frente
	menino.velocity = Vector3.ZERO
	if a.estado==a.DERROTA or sacode>=.74:
		montado = false
		saida = .64
		inicio_subida = menino.position
		pouso = solo(limitar(base+f*3.75,11.55))
		if pouso.distance_to(base)<2.6: pouso = solo(limitar(base+f.rotated(Vector3.UP,1.42)*3.65,11.55))
		luta.largar()
		luta.empunhar(&"espada")
		menino.estado = Jogador.Estado.PULANDO
		menino.velocity.y = 5.
		som.tocar("pedra",.76)
		return
	if batidas>=4 or a.tempo>3.18 or subida>4.65:
		if sacode==0.:
			som.tocar("mico_feliz",1.12)
			luta.ap.speed_scale = 1.
			luta._pausa = 0.
			luta.acao = &""
			luta.ap.play("luta/Sword_Idle",.13)
		sacode += dt
		var balanco := .09*sin(sacode*29.)
		fera.rotation.z = .12+balanco
		menino.position += fera.basis.x*(-2.1*balanco)

func _saltar_fora(dt: float) -> void:
	saida = maxf(0.,saida-dt)
	var u := 1.-saida/.64
	menino.position = inicio_subida.lerp(pouso,u)+Vector3.UP*4.8*u*(1.-u)
	menino.velocity = Vector3.UP*(4.8*(1.-2.*u)+pouso.y-inicio_subida.y)/.64
	if saida<=0.:
		menino.velocity = Vector3.ZERO
		_pisada(pouso,.36)


func _exit_tree() -> void:
	SomDaCena.pausa_arena = false
	SomDaCena.calmo = _som_calmo_anterior
	Engine.time_scale = 1.

func _voo(dt: float) -> void:
	var real := dt/Engine.time_scale
	ajuda = maxf(0.,ajuda-real)
	vento = maxf(0.,vento-dt)
	if menino.is_on_floor(): mira = 1.5
	mirando = not menino.is_on_floor() and luta._no_ar() and not luta.ocupado() and Input.is_action_pressed(&"escudo") and mira > .0001 and vida > 0
	if mirando: mira = maxf(0.,mira-real)
	Engine.time_scale = .26 if mirando else 1.

func _impulso() -> void:
	if vento>0. and (menino.position-centro_vento).slide(Vector3.UP).length()<5.6:
		menino.velocity.y = 17.
		vento = 0.
	elif menino.position.y-solo(menino.position).y> .65 and menino.position.distance_to(pedra_alta.position)<2.4:
		menino.velocity.y = 15.


func solo(p: Vector3) -> Vector3:
	return Vector3(p.x,praia.altura(p.x,p.z),p.z)

func limitar(p: Vector3, raio: float) -> Vector3:
	var d := (p-CENTRO).slide(Vector3.UP)
	return CENTRO+d.limit_length(raio)+Vector3.UP*p.y

func _ready() -> void:
	praia.sozinha = false
	add_child(praia)
	sol = praia.find_children("*","DirectionalLight3D",true,false)[0]
	_banco_de_areia()
	menino.add_child(Jogo._capsula(.24,1.2))
	menino.add_to_group(&"jogador")
	menino.velocidade_andar = 3.8
	menino.velocidade_correr = 5.6
	menino.velocidade_salto = 13.6
	menino.corte_salto = .84
	menino.tempo_pedido_salto = .2
	menino.saltou.connect(_impulso)
	menino.gravidade = 22.
	menino.floor_snap_length = .24
	menino.collision_mask |= 2
	Jogo.veste(menino,"res://characters/menino.glb",Color(.87,.55,.40),.65,1.39)
	add_child(menino)
	add_child(cam)
	cam.add_child(orbita)
	cam.fov = 52.
	cam.make_current()
	menino.referencia_camera = cam
	praia.menino = menino
	praia.distancia_foto = 8.
	fx.ligar(self,menino)
	areia.ligar(praia,fx,CENTRO)
	_visual()
	add_child(som)
	fx.som_impacto = false  # O contato da arena j? identifica a arma ou o material.
	SomDaCena.lugar("mar_praia")
	luta.arena = self
	menino.add_child(luta)
	luta.chao = fx
	luta.golpeou.connect(_espada)
	luta.comecou.connect(_mirar)
	add_child(fera)
	fera.add_child(fenda)
	# A tinta original já separa o ciano. Apagar também a cor pintada
	# enquanto dorme, acender de baixo para cima na abertura.
	var veios := Shader.new()
	veios.code = fenda.FENDA.code.replace("ALBEDO = mix", "cor = mix(cor,vec3(.047,.051,.056),aceso*(1.-smoothstep(.0,.32,brilho))); ALBEDO = mix").replace("aceso*brilho*", "min(1.,aceso*1.6)*brilho*")
	veios.code = veios.code.replace("void fragment()", "uniform vec4 contato; void fragment()").replace("EMISSION = ", "float perto = 1.-smoothstep(.0,.92,distance((INV_VIEW_MATRIX * vec4(VERTEX,1.)).xyz,contato.xyz)); EMISSION = perto*contato.w*vec3(1.,.55,.18)+")
	for material in fenda._materiais: material.shader = veios
	luz.light_color = Color("46ffe8")
	luz.omni_range = 3.2
	luz.light_energy = 0.
	fera.add_child(luz)
	luz.position = Vector3(0,1.3,1.95)
	ap = fera.find_children("*","AnimationPlayer",true,false)[0]
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	add_child(caju)
	macaco = caju.find_children("*","AnimationPlayer",true,false)[0]
	cristal.mesh = PrismMesh.new()
	cristal.scale = Vector3(.35,.68,.35)
	cristal.material_override = _tinta(Color("45ffe6"),true)
	add_child(cristal)
	var camada := CanvasLayer.new()
	camada.layer = 10
	add_child(camada)
	camada.add_child(painel)
	painel.ligar(self)
	process_physics_priority = 5
	luta.preparar_materiais(self,objetos+bordas,_fumaca,piso_original)
	reiniciar()

func _visual() -> void:
	var po := fx.poeira.ar.material
	var ruido = po.get_shader_parameter("turbulencia")
	var shader := Shader.new()
	shader.code = po.shader.code.replace("dimensao.xy *= cheio;", "dimensao.xy *= cheio*vec2(1.48,.93);").replace("v*idade*(1.-t*.59)", "v*idade*(1.34-t*.65)").replace("min(1.,miolo*.91+fiapo)", "(.32+.19*fino)*(1.-smoothstep(.0,1.12,borda))").replace("vec3(gomo.x,gomo.y+.21,sqrt(volume))","vec3(gomo*.25,1.)")
	po.shader = shader
	po.set_shader_parameter("turbulencia",ruido)
	for lote in praia.find_children("*","MultiMeshInstance3D",true,false):
		var mat := lote.material_override as ShaderMaterial
		if not mat or not mat.shader.resource_path.get_file() in ["palm.gdshader","canopy.gdshader"]: continue
		var folhas := Shader.new()
		var fade := """
		float ru = fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711,.005837))));
		if (smoothstep(3.9,6.6,length(VERTEX))<ru) discard;
		"""
		folhas.code = mat.shader.code.replace("void fragment(){","void fragment(){"+fade).replace("void fragment() {","void fragment() {"+fade)
		var dados := {}
		for u in mat.shader.get_shader_uniform_list(): dados[u.name] = mat.get_shader_parameter(u.name)
		mat.shader = folhas
		for k in dados: mat.set_shader_parameter(k,dados[k])

func _banco_de_areia() -> void:
	# Sobe uma língua de areia na beira d'água só nesta instância.
	var dados: PackedFloat32Array = praia.alturas.duplicate()
	for z in range(630,770):
		for x in range(392,534):
			var dist := Vector2((x-511.5)*.25+12.,(z-511.5)*.25-47.).length()
			var k := z*1024+x
			dados[k] = lerpf(.78,dados[k],smoothstep(10.,15.,dist))
	praia.alturas = dados
	for col in praia.find_children("*","CollisionShape3D",true,false):
		if col.shape is HeightMapShape3D: col.shape.map_data = dados
	var tex := ImageTexture.create_from_image(Image.create_from_data(1024,1024,false,Image.FORMAT_RF,dados.to_byte_array()))
	praia.chao.set_shader_parameter("uHeightTex",tex)
	praia.mar.set_shader_parameter("uHeightTex",tex)
	for i in 48:
		var r: Node3D = load("res://world/kit/pieces/rocha_pequena_%d.glb"%(1+i%4)).instantiate()
		add_child(r)
		r.position = solo(CENTRO+Vector3.BACK.rotated(Vector3.UP,i*TAU/48.)*randf_range(12.4,13.2))
		r.rotation.y = randf()*TAU
		bordas.append(r)
		r.set_meta("malhas",r.find_children("*","MeshInstance3D",true,false))
		r.scale = Vector3(2.6,1.6,2.6)*randf_range(.74,1.28)
	pedra_alta = preload("res://world/kit/pieces/rocha_pequena_1.glb").instantiate()
	add_child(pedra_alta)
	pedra_alta.position = solo(CENTRO+Vector3(-6,0,4))
	pedra_alta.scale = Vector3.ONE*1.95
	bordas.append(pedra_alta)
	pedra_alta.set_meta("malhas",pedra_alta.find_children("*","MeshInstance3D",true,false))
	pedra_alta.find_children("*","MeshInstance3D",true,false)[0].create_trimesh_collision()
	arremessos.preparar(self)

func reiniciar() -> void:
	Engine.time_scale = 1.
	montado = false
	saida = 0.
	sacode = 0.
	pediu_subir = 0.
	ajuda = 10.
	vento = 0.
	mira = 1.5
	mirando = false
	var calmo := a.calmo
	a = Adversario.new()
	a.calmo = calmo
	arremessos.limpar()
	clarao = 0.
	if painel.menu.visible: pausa()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	get_tree().paused = false
	luta.largar()
	luta.limpar()
	luta.empunhar(&"espada")
	luta._pedido = 0.
	luta.guarda = 0.
	luta._pausa = 0.
	passo = 0.
	vida = 10
	nocaute = 0.
	ataques = 0
	erros = 0
	resposta = false
	dupla = false
	distrai = false
	usado = false
	relogio = 0.
	pausa_hit = 0.
	tremor = 0.
	lento = 0.
	reacao = 0.
	onda = 0.
	defesa = 0.
	rolo = 0.
	altura = 0.
	queda = 0.
	giro = 0.
	orbita.zerar()
	menino.velocity = Vector3.ZERO
	menino.position = solo(CENTRO+Vector3.BACK*8.)+Vector3.UP*.05
	menino.angulo_frente = 0.
	luz.light_energy = 0.
	fera.position = solo(CENTRO)
	fera.rotation = Vector3.ZERO
	fera.scale = Vector3.ONE
	fera.show()
	fenda.brilho = 0.
	cristal.hide()
	caju.position = menino.position+Vector3.RIGHT
	eixo = Vector3.BACK
	_pose("emergir",.28)
	for obj in objetos:
		obj.position = obj.get_meta("inicio")
		obj.rotation = Vector3.ZERO
		obj.set_meta("v",Vector3.ZERO)
	for filho in get_children():
		if filho is CPUParticles3D: filho.queue_free()
	fx.limpar()
	_zona(false)
	_camera(1.)
	reset_physics_interpolation()

func pausa() -> void:
	_alternar_pausa(painel)


func alternar() -> void:
	a.calmo = not a.calmo
	fx.modo_calmo = a.calmo
	SomDaCena.calmo = a.calmo or _som_calmo_anterior
	if a.estado==a.AVISO:
		var fator := 2. if a.calmo else .5
		a.tempo *= fator
		a.duracao *= fator
	tremor = 0.
	painel.modo.text = "Modo calmo   "+("ligado" if a.calmo else "desligado")
	painel.queue_redraw()

func _input(e: InputEvent) -> void:
	if e is InputEventJoypadMotion and absf(e.axis_value) > .3:
		painel.comando = true
	if not e.is_pressed() or e.is_echo(): return
	if e is InputEventKey or e is InputEventMouseButton: painel.comando = false
	if e is InputEventJoypadButton: painel.comando = true
	var k: int = e.keycode if e is InputEventKey else -1
	var b: int = e.button_index if e is InputEventJoypadButton else -1
	if not painel.menu.visible and (k==KEY_F or b==JOY_BUTTON_DPAD_RIGHT): arremessos.pedido = .22
	if not painel.menu.visible and not arremessos.mao and (k==KEY_T or b==JOY_BUTTON_DPAD_UP):
		pediu_subir = .23
		if a.ataque==CORRIDA and a.estado in [a.GOLPE,a.TOMBO]: pediu_subir = 1.65
	if k==KEY_TAB or b==JOY_BUTTON_Y: get_viewport().set_input_as_handled()
	if k in [KEY_ESCAPE,KEY_TAB] or b==JOY_BUTTON_START: pausa()
	elif k==KEY_M: alternar()
	elif painel.menu.visible and (k==KEY_R or b==JOY_BUTTON_BACK):
		if painel.menu.visible: pausa()
		reiniciar()
	elif not painel.menu.visible and (k==KEY_H or b==JOY_BUTTON_Y):
		if not usado and a.estado==a.ABERTO:
			relogio = 1.65
			usado = true

func _pose(nome: String, fracao: float) -> void:
	if ap.current_animation != nome: ap.play(nome)
	ap.seek(ap.current_animation_length*clampf(fracao,0.,.9999),true)

func _mirar(nome: StringName) -> void:
	if nome==&"rolar":
		rolo = .46
		if luta._rumo()==Vector3.ZERO:
			var longe := (menino.position-fera.position).slide(Vector3.UP).normalized()
			luta._dir = longe.rotated(Vector3.UP,.96)
			menino.angulo_frente = atan2(-luta._dir.x,-luta._dir.z)
		return
	if nome in [&"arremesso",&"corte1",&"corte2",&"corte3",&"pesado",&"queda",&"estocada",&"aparar",&"tombo"]:
		var d := (fera.position-menino.position).slide(Vector3.UP)
		if d.length()<6. or nome==&"arremesso":
			luta._dir = d.normalized()
			if nome==&"queda" and not montado: menino.velocity.y = -maxf(2.,(menino.position.y-solo(menino.position).y)/.4)
			menino.angulo_frente = atan2(-d.x,-d.z)

func _espada(p: Vector3, frente: Vector3, alcance: float, forca: float) -> void:
	if a.estado>=a.DERROTA or a.estado==a.MONTE or vida<=0 or luta.acao==&"aparar": return
	var d := (fera.position-p).slide(Vector3.UP)
	if montado:
		if a.ferir(1):
			batidas += 1
			contato = menino.position-_frente()*.35
			reacao = .19
			_particulas(contato,Color("79ffea"),22,.04,true)
			som.tocar("pedra_quebra")
			_peso(.062,.075)
			luta.pesar(.062)
		return
	if d.length()>alcance+1.76 or d.normalized().dot(frente)<.25 or absf(fera.position.y-p.y)>1.65: return
	var local := p+d.normalized()*maxf(.3,d.length()-1.6)
	if resposta and a.estado==a.GOLPE:
		# O corte depois da esquiva interrompe até a sequência de dois golpes.
		resposta = false
		aparada = true
		som.tocar("aco",1.3)
	contato = local
	var frente_aberta := fera.basis.z.normalized().dot(-d.normalized())>-.12
	var abriu := (frente_aberta or luta.acao==&"queda") and a.ferir(2 if forca>=1.8 else 1)
	if a.estado==a.ABERTO and a.vida==a.minimo:
		fenda.brilho = .38
	lado = d.normalized().cross(rumo).y
	reacao = .25 if abriu else .12
	_peso(.065 if abriu else .042,.09 if abriu else .04)
	luta.pesar(pausa_hit)
	som.tocar("pedra_quebra" if abriu else "aco",randf_range(.88,1.16))
	_particulas(local,Color("79ffea" if abriu else "ffd078"),22,.04,true)
	if abriu and (forca>=1.6 or a.estado==a.DERROTA): forte(local)
	if not abriu:
		menino.velocity = -frente*3.
		luta._dir = Vector3.ZERO
	if a.estado==a.DERROTA:
		relogio = 0.
		onda = 0.

var clarao := 0.
func forte(p: Vector3, bomba := false) -> void:
	epicentro = solo(p)
	onda = .62
	contato = p
	if not a.calmo: clarao = .095
	_peso(.077,.16)
	_particulas(p,Color("ffb034" if bomba else "ffeb94"),105 if bomba else 42,.043,true)
	_particulas(p,Color("765845"),44,.086,false)
	if bomba:
		_particulas(p,Color("ff5834"),75,.072,true)
		_particulas(p+Vector3.UP*.35,Color("ffc65c"),54,.082,true)
		if not a.calmo:
			var fogo := OmniLight3D.new()
			add_child(fogo)
			fogo.position = p
			fogo.light_color = Color("ff8022")
			fogo.omni_range = 4.3
			fogo.light_energy = 7.
			var apagar := fogo.create_tween()
			apagar.tween_property(fogo,"light_energy",0.,.31)
			apagar.tween_callback(fogo.queue_free)
	fx.impacto_grande(epicentro,1.58 if bomba else .95,.93)
	if bomba: som.tocar("queda",.84)


func _avisar(tipo: int) -> void:
	ataques += 1
	a.avisar(tipo,2. if tipo==SALTO else 1.12-.07*a.fase)
	origem = solo(fera.position)
	partida = origem
	saiu = false
	rumo = (menino.position-origem).slide(Vector3.UP).normalized()
	destino = origem
	ponto = origem
	match tipo:
		PUNHO: ponto = solo(origem+rumo*1.95+Vector3(rumo.z,0,-rumo.x)*.72)
		CORRIDA:
			origem = solo(limitar(partida-rumo*2.7,9.35))
			ponto = origem
			destino = solo(limitar(menino.position-rumo*1.7,9.35))
		SALTO:
			destino = solo(limitar(menino.position-rumo*1.6,9.3))
			ponto = destino
	som.tocar("caju",.8+.16*tipo)
	_zona(true)

func _zona(ativa: bool) -> void:
	aviso_visivel = ativa
	var f := minf(1.,a.tempo/a.duracao)
	var trilha := destino-origem
	var n := trilha.normalized()
	areia.tinta.set_shader_parameter("zona",Vector4(ponto.x,ponto.z,RAIOS[a.ataque],f) if ativa else Vector4.ZERO)
	areia.tinta.set_shader_parameter("trilho",Vector4(n.x,n.z,trilha.length() if a.ataque==CORRIDA else 0.,f if a.ataque==SALTO else 0.))

func _preparar(u: float) -> void:
	_zona(true)
	match a.ataque:
		PUNHO:
			_pose("golpe_lento",.52*smoothstep(0.,.63,u)+.28*smoothstep(.82,1.,u))
			fera.rotation.x = -.19*sin(PI*u)+.12*smoothstep(.86,1.,u)
		VARRIDA:
			_pose("socar_chao",.38*smoothstep(0.,.6,u))
			giro = -.95*smoothstep(0.,.67,u)+TAU*smoothstep(.72,1.08,u)
		CORRIDA:
			if u<.48:
				_pose("recuar",u*2.)
				fera.position = solo(partida.lerp(origem,smoothstep(0.,.46,u)))
				fera.rotation.x = u*.27
			else:
				_caminhar(solo(origem.lerp(destino,smoothstep(.49,1.,u))))
		SALTO:
			_pose("encolher",smoothstep(0.,.33,u)*(1.-smoothstep(.76,1.,u)))
			var v := clampf((u-.34)/.66,0.,1.)
			altura = 3.3*(1.-pow(1.-minf(1.,v*2.),3))*(1.-pow(maxf(0.,(v-.63)/.37),2))
			fera.position = solo(origem.lerp(destino,smoothstep(.34,.88,u)))+Vector3.UP*altura
			fera.rotation.x = -.24*sin(v*TAU)
			if u>=.34 and not saiu:
				saiu = true
				_pisada(origem,1.32)
	if u>=1.: _impacto()

func _impacto() -> void:
	var alvo := ponto
	if a.ataque==CORRIDA: alvo = Geometry3D.get_closest_point_to_segment(menino.position,origem,destino)
	var dentro: bool = (menino.position-alvo).slide(Vector3.UP).length()<=RAIOS[a.ataque]
	dentro = dentro and menino.position.y-solo(menino.position).y<1.38
	var aparou: bool = dentro and defesa>0. and luta.guarda>.05
	var esquivou := rolo>0.
	aparada = aparou
	guardou = not dentro or aparou or esquivou
	a.golpear()
	_zona(false)
	altura = 0.
	epicentro = ponto if a.ataque==PUNHO else destino
	onda = .62
	var salto := a.ataque==SALTO
	if salto:
		_particulas(epicentro+Vector3.UP*.43,Color("f9ce87"),185,.034,false)
		vento = 2.4
		centro_vento = epicentro
		if not a.calmo: clarao = .085
	fx.impacto_grande(epicentro,2.52 if salto else 1.32,1.4 if salto else .71)
	_particulas(epicentro,Color("d8a35a"),90 if salto else 38,.115,false)
	_arremessar(epicentro)
	som.tocar("queda",.79 if salto else 1.05,-2.)
	SomDaCena.tocar("travar_areia",epicentro,-3.0,.78)
	_peso(.095 if salto else .057,.23 if salto else .13)
	if aparou:
		if a.ataque==PUNHO: arremessos.devolver()
		luta.comecar(&"aparar")
		_particulas(menino.position+Vector3.UP,Color("ffffbc"),30,.05,true)
		som.tocar("aparar")
	elif esquivou and rolo>.22:
		lento = .72
		resposta = true
	elif dentro and not esquivou:
		if luta.guarda>.55 and not luta.ocupado():
			menino.velocity = rumo*5.
			som.tocar("escudo",.8)
		else:
			vida = maxi(0,vida-(1 if a.calmo else 2))
			luta.comecar(&"tombo")
			menino.velocity = rumo*8.
			if vida==0:
				nocaute = 1.22
				_ajuda()
				tentativas += 1

func _pisada(p: Vector3, raio: float) -> void:
	var amostra := fx.piso.consultar(p,.5,.5)
	if amostra.is_empty(): return
	fx.mapa.marcar(areia,p,Vector2.DOWN,raio*4.8,raio*4.8,fx.Mapa.PESO,.7,14.)
	fx.poeira.lancar(&"queda",amostra,rumo,.85,raio)

func _caminhar(p: Vector3) -> void:
	var antes := passo
	passo += fera.position.distance_to(p)/1.18
	fera.position = p
	_pose("andar",fmod(passo,1.))
	if int(passo*2.)!=int(antes*2.):
		var pe := p+rumo*1.45+Vector3(rumo.z,0,-rumo.x)*(1.08 if int(passo*2.)%2==0 else -1.08)
		_pisada(solo(pe),.41)
		som.tocar("pedra_viva",.68,-12.)

func _buscar(dt: float, d: Vector3) -> void:
	var tipo := PUNHO
	if dupla: tipo = CORRIDA
	elif a.fase==1: tipo = VARRIDA
	elif a.fase==2: tipo = SALTO
	elif ataques%2==1: tipo = VARRIDA
	var ang := atan2(d.x,d.z)
	var delta := angle_difference(fera.rotation.y,ang)
	giro = 0.
	fera.rotation.y = lerp_angle(fera.rotation.y,ang,1.-exp(-dt*4.8))
	rumo = Vector3.BACK.rotated(Vector3.UP,fera.rotation.y)
	if d.length()>(3.16 if tipo==PUNHO else 3.9) and tipo<2 and absf(delta)<.6:
		_caminhar(solo(limitar(fera.position+rumo*dt*(1.9+.45*a.fase),9.35)))
	else:
		_pose("parado",fmod(a.tempo/3.1,1.))
		if a.tempo>(.35 if dupla else .85-.16*a.fase) and absf(delta)<.18: _avisar(tipo)

func _ciclo(dt: float) -> void:
	var d := (menino.position-fera.position).slide(Vector3.UP)
	var u := a.avancar(dt)
	match a.estado:
		a.MONTE:
			if d.length()<6.3: a.entrar(a.ACORDAR,3.15)
		a.ACORDAR:
			_pose("emergir",.28+.72*smoothstep(.13,.86,u))
			fera.rotation.z = .026*sin(a.tempo*38.)*(1.-u)
			fenda.brilho = .38*smoothstep(.86,.99,u)
			if int(a.tempo*5.)!=int((a.tempo-dt)*5.) and u<.8:
				var p := fera.position+Vector3.RIGHT.rotated(Vector3.UP,a.tempo*8.)*1.42
				_pisada(solo(p),.53)
				_particulas(p+Vector3.UP*(.45+u),Color("997654"),12,.09,false)
				som.tocar("pedra_viva",.62+u,-13.)
			if u>=1.: a.entrar(a.BUSCAR)
		a.BUSCAR: _buscar(dt,d)
		a.AVISO: _preparar(u)
		a.GOLPE:
			if a.ataque==VARRIDA: giro = lerpf(4.55,TAU-.95,u)
			fera.rotation.x = .13*(1.-u)
			fera.position.y = solo(fera.position).y-.15*sin(u*PI)
			if u>=1.:
				giro = 0.
				if not guardou: erros += 1
				if not guardou and erros<2:
					dupla = false
					a.entrar(a.BUSCAR)
				elif a.fase==1 and not dupla and not aparada:
					dupla = true
					a.entrar(a.BUSCAR)
				else:
					dupla = false
					distrai = erros>=2 or a.fase==1 or ataques%5==0
					erros = 0
					inclinacao = atan2(d.x,d.z)
					a.tombar()
		a.TOMBO:
			if distrai and u<.25: _pose("olhar_cima",u*2.)
			else: _pose("encolher",u)
			fera.rotation.y = lerp_angle(fera.rotation.y,inclinacao,dt*6.)
			queda = smoothstep(.08,.84,u)
			fenda.brilho = .38+4.*queda
			if u>=1.:
				_pisada(solo(fera.position+rumo*.91),1.72)
				som.tocar("queda",.89)
				_peso(.055,.105)
				a.entrar(a.ABERTO,4.)
		a.ABERTO:
			fenda.brilho = 4.2+.65*sin(6.*a.tempo) if a.vida>a.minimo else .38
			_pose("encolher",1.)
			if u>=1. and not montado: a.levantar()
		a.ERGUER:
			queda = 1.-smoothstep(.06,.97,u)
			_pose("encolher",queda)
			fenda.brilho = .38+queda*3.
			if u>=1.:
				distrai = false
				a.entrar(a.BUSCAR)
		a.DERROTA:
			var dissolve := smoothstep(.26,.8,u)
			fera.scale = Vector3.ONE*maxf(.001,1.-dissolve)
			fenda.brilho = 4.+dissolve*2.
			if u>.24 and u<.72 and int(a.tempo*9.)!=int((a.tempo-dt)*9.):
				var p := fera.position+Vector3.RIGHT.rotated(Vector3.UP,u*42.)*(1.6-dissolve)
				_pisada(solo(p),.42)
				_particulas(p+Vector3.UP*.7,Color("79ffef"),26,.08,true)
				_fumaca(p)
			if u>.72:
				cristal.position = solo(fera.position)+Vector3.UP*(.8+sin((u-.72)*PI/.28)*.52)
				cristal.show()
			if u>=1.:
				fera.hide()
				cristal.position = solo(fera.position)+Vector3.UP*.8
				cristal.show()
				a.entrar(a.PREMIO)
		a.PREMIO:
			cristal.rotate_y(dt*2.7)
			cristal.position.y = solo(cristal.position).y+.81+.12*sin(a.tempo*4.)
			if d.length()<1.45:
				cristal.hide()
				som.tocar("premio")
				_particulas(cristal.position,Color("81fff5"),36,.045,true)
				a.entrar(a.FIM)
	if a.estado in [a.AVISO,a.GOLPE]: fera.rotation.y = atan2(rumo.x,rumo.z)+giro
	if a.estado>=a.TOMBO and a.estado<=a.DERROTA:
		fera.rotation.z = .12*queda+reacao*lado*.3
		fera.rotation.x = queda*.74-reacao*.24
		fera.position.y = solo(fera.position).y-.16*queda+.12*sin(queda*PI)
	luz.light_energy = (1.7 if a.calmo else 3.)*queda if a.estado in [a.TOMBO,a.ABERTO,a.DERROTA] and fenda.brilho>1. else 0.
	if a.estado==a.BUSCAR:
		fera.rotation.z = reacao*lado
		fera.rotation.x = 0.

func _physics_process(dt: float) -> void:
	if painel.menu.visible: return
	_voo(dt)
	if not montado and not arremessos.mao and luta.arma!=&"espada": luta.empunhar(&"espada")
	if nocaute>0.:
		nocaute -= dt
		if nocaute<=0.: reiniciar()
		return
	defesa = maxf(0.,defesa-dt)
	rolo = maxf(0.,rolo-dt)
	if Input.is_action_just_pressed(&"escudo"): defesa = .4 if a.calmo else .23
	clarao = maxf(0.,clarao-dt)
	tremor *= exp(-dt*12.)
	reacao *= exp(-dt*10.)
	for material in fenda._materiais:
		material.set_shader_parameter("contato",Vector4(contato.x,contato.y,contato.z,0. if a.calmo else reacao*6.))
	lento = maxf(0.,lento-dt)
	if lento<=0.: resposta = false
	if luta.acao==&"pesado" and not luta._recolhe:
		menino.corpo.rotation.y = menino.angulo_frente+TAU*smoothstep(.72,1.9,luta._t)
	relogio = maxf(0.,relogio-dt)
	sol.light_color = Color("fff3dc").lerp(Color("71cfff"),minf(1.,relogio*3.))
	if a.estado==a.DERROTA: relogio = 0.
	if pausa_hit>0.: pausa_hit -= dt
	elif relogio<=0.: _ciclo(dt*(.28 if lento>0. else 1.))
	arremessos.atualizar(dt)
	_montar(dt)
	if saida>0.: _saltar_fora(dt)
	var d := (menino.position-fera.position).slide(Vector3.UP)
	var costas := smoothstep(.5,.96,-d.normalized().dot(_frente()))
	var raio := 2.26+queda*.18+.39*costas*(1.-queda)
	if not montado and saida<=0. and d.length()<raio and altura<1.6 and a.estado<a.DERROTA:
		var direcao := d.normalized() if d.length()>.01 else rumo
		menino.position += direcao*(raio-d.length())
	menino.position = limitar(menino.position,11.65)
	if menino.position.y < -2.2:
		menino.position = solo(CENTRO+Vector3.BACK*8.)+Vector3.UP*.05
		menino.velocity = Vector3.ZERO
		menino.reset_physics_interpolation()
	_efeitos(dt)
	_camera(dt)
	_ajuda()

var elevacao := 0.
var recuo := 0.
var ombro := 0.
func _camera(dt: float) -> void:
	var d := (menino.position-fera.position).slide(Vector3.UP)
	var k := 1.-exp(-dt*(5. if a.calmo else 8.))
	if d.length()>.3 and a.estado<a.PREMIO:
		var delta := eixo.signed_angle_to(d.normalized(),Vector3.UP)
		eixo = eixo.rotated(Vector3.UP,delta*k).normalized()
		if absf(delta)>1.24 and not montado: eixo = d.normalized().rotated(Vector3.UP,-signf(delta)*.94)
	var h := maxf(0.,menino.position.y-solo(menino.position).y)
	var final := 1.-smoothstep(.38,1.7,a.tempo) if a.estado==a.DERROTA else 0.
	var alto := maxf(altura,h)
	elevacao = lerpf(elevacao,alto,k)
	recuo = lerpf(recuo,1.-smoothstep(2.4,4.7,d.length())-final*1.1,k)
	var base := solo(menino.position)
	var alvo := base-eixo*minf(2.5,d.length()*.42)+Vector3.UP*(.99+altura*.4+h*.54)
	ombro = lerpf(ombro,1. if montado else 0.,k)
	alvo.y += ombro*.59
	var dist := 3.42+recuo*.81+elevacao*.47-ombro*1.23
	var direcao := eixo.rotated(Vector3.UP,.22+ombro*.53)
	if d.length()>.2 and direcao.dot(d.normalized())<.38:
		direcao = d.normalized().rotated(Vector3.UP,signf(d.signed_angle_to(direcao,Vector3.UP))*1.16)
	var pos := base+direcao*dist+Vector3.UP*(1.81+elevacao*1.33)
	pos.y = maxf(pos.y,solo(pos).y+.75)
	if not montado and not painel.menu.visible and orbita.atualizar(menino,dt,5.25):
		pos = cam.position
	else:
		cam.look_at_from_position(pos,alvo)
	cam.v_offset = tremor*sin(a.tempo*111.+pausa_hit*94.)
	praia.distancia_foto = pos.distance_to(alvo)
	var peito := menino.position+Vector3.UP*.78
	for rocha in bordas:
		var topo := rocha.position+Vector3.UP*.82
		var perto := topo.distance_to(Geometry3D.get_closest_point_to_segment(topo,pos,peito))
		var fade := 1.-smoothstep(1.7,2.95,perto)
		if menino.position.y>topo.y+.4: fade *= 1.-smoothstep(.4,1.3,menino.position.y-topo.y)
		for m in rocha.get_meta("malhas"):
			if not is_equal_approx(m.transparency,fade): m.transparency = fade
	for obj in objetos:
		if not obj.visible: continue
		var meio := obj.position+Vector3.UP*.31
		var linha := Geometry3D.get_closest_point_to_segment(meio,pos,peito)
		var fade := 0. if obj==arremessos.mao else 1.-smoothstep(.74,1.21,meio.distance_to(linha))
		for m in obj.get_meta("malhas"): m.transparency = fade
		if obj.get_meta("tipo")=="barril": obj.get_child(-1).visible = fade<.5

func _ajuda() -> void:
	recado = ""
	match a.estado:
		a.MONTE: recado = "Aproxime-se das pedras"
		a.AVISO:
			if a.calmo: recado = "Caju   •   "+NOMES[a.ataque]+("   —   role!" if a.tempo>a.duracao-.37 else "")
		a.ABERTO:
			recado = "Caju abriu a fenda!" if distrai else "Ataque a fenda!"
			if a.vida<=a.minimo: recado = "Afaste-se!"
			elif fera.basis.z.dot(menino.position-fera.position)<-.2: recado = "Vá até a fenda acesa!"
			elif not usado: recado += "   •   %s  congelar o tempo"%("Y" if painel.comando else "H")
		a.PREMIO: recado = "Pegue o cristal"
		a.FIM: recado = "Cristal das Rochas   •   Guardado"
	if lento>0.: recado = "Contra-ataque!"
	if relogio>0.: recado = "Relógio   •   Ataque agora!"
	if montado: recado = "Ela vai sacudir!" if sacode>0. else ""
	if vida==0: recado = "Respire e tente de novo"
	painel.queue_redraw()

func _efeitos(dt: float) -> void:
	onda = maxf(0.,onda-dt)
	areia.tinta.set_shader_parameter("brisa",Vector3(centro_vento.x,centro_vento.z,vento))
	if vento>0. and int(vento*9.)!=int((vento+dt)*9.):
		var borda := centro_vento+Vector3.BACK.rotated(Vector3.UP,vento*19.)*3.65
		_particulas(solo(borda),Color("fff1bf"),12,.024,false)
	areia.tinta.set_shader_parameter("onda",Vector4(epicentro.x,epicentro.z,1.3+(.62-onda)*6.8,onda*1.6))
	var p := solo(menino.position+eixo.cross(Vector3.UP)*1.12+eixo*.36)
	var acao := "parado"
	if distrai and a.estado in [a.TOMBO,a.ABERTO,a.ERGUER]:
		p = p.lerp(fera.position+Vector3(-.55,2.52,0),queda)+Vector3.UP*sin(queda*PI)*1.65
		acao = "saltar" if queda<.98 else "dancar"
	elif a.estado==a.AVISO:
		acao = "acenar"
		p.y += .32*sin(PI*minf(1.,a.tempo*2.))
	elif caju.position.distance_to(p)>.35: acao = "correr"
	caju.position = caju.position.lerp(p,1.-exp(-dt*14.))
	caju.rotation.y = atan2(fera.position.x-caju.position.x,fera.position.z-caju.position.z)
	if macaco.current_animation!=acao: macaco.play(acao,.1)
	if a.estado==a.AVISO:
		caju.rotation.x = [-.21,.19,.38,-.55][a.ataque]
		caju.rotation.z = .35*sin(a.tempo*9.) if a.ataque==VARRIDA else 0.
	else:
		caju.rotation.x = 0.
		caju.rotation.z = 0.
	for obj in objetos:
		if obj==arremessos.mao or obj.get_meta("repor")>0.: continue
		var v: Vector3 = obj.get_meta("v")
		if v==Vector3.ZERO: continue
		obj.position += v*dt
		v.y -= 16.*dt
		obj.rotate_x(4.*dt)
		obj.rotate_y(dt*3.)
		if obj.position.y<solo(obj.position).y:
			obj.position = solo(limitar(obj.position,10.6))
			obj.set_meta("repor",2.)
			v = Vector3.ZERO
			obj.rotation.x = 0.
			_pisada(obj.position,.43)
			SomDaCena.tocar("queda_areia",obj.global_position,-6.0)
		obj.set_meta("v",v)

func _arremessar(p: Vector3) -> void:
	for obj in objetos:
		if obj==arremessos.mao or obj.get_meta("repor")>0.: continue
		var d := obj.position-p
		if d.length()<5.8: obj.set_meta("v",d.normalized()*4.7+Vector3.UP*(8.-d.length()*.45))
