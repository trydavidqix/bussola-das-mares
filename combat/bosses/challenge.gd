extends Node3D
## Uma instância junto da dupla local. O capítulo chama atualizar só na exploração.
const Adversario := preload("../rocks/opponent.gd")
var a := Adversario.new()
var c
var menino: Jogador
var caju: Companheiro
var fera: Node3D
var nevoa: MeshInstance3D
var partes: Array[Node]
var ap: AnimationPlayer
var luta: Luta
var som
var painel
var tinta: ShaderMaterial
var altura: Callable
var nome: String
var centro: Vector3
var raio: float
var vivo := false
var ativo := false
var vida := 10
var premiado := false
var sentado := 0.
var apoio: PoseAlvo
var base_corpo := 0.
var rolo := 0.
var alvo := Vector3.ZERO
var acertos := 0
var impacto := 0.

func solo(p: Vector3) -> Vector3:
	return Vector3(p.x,altura.call(p.x,p.z),p.z)

func montar(modelo: String) -> void:
	fera = load(modelo).instantiate()
	add_child(fera)
	var pele: MeshInstance3D = fera.find_child("Pele",true,false)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://characters/painting.gdshader")
	mat.set_shader_parameter("mapa",pele.mesh.get_meta("cor"))
	pele.material_override = mat
	pele.extra_cull_margin = 1.6
	ap = fera.find_child("AnimationPlayer",true,false)
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	som = preload("../rocks/sound.gd").new()
	add_child(som)
	var camada := CanvasLayer.new()
	camada.layer = 19
	add_child(camada)
	painel = preload("panel.gd").new()
	painel.jogo = self
	camada.add_child(painel)
	_marcas()

func _marcas() -> void:
	# Uma vez por visita. Segue o relevo sem trocar o material da ilha.
	tinta = ShaderMaterial.new()
	tinta.shader = preload("marks.gdshader")
	tinta.set_shader_parameter("limite",raio)
	var plano := PlaneMesh.new()
	plano.size = Vector2.ONE*(raio*2.+1.)
	plano.subdivide_width = 63
	plano.subdivide_depth = 63
	var dados := plano.get_mesh_arrays()
	var pontos: PackedVector3Array = dados[Mesh.ARRAY_VERTEX]
	for i in pontos.size():
		pontos[i] = solo(centro+pontos[i])-centro+Vector3.UP*.024
	dados[Mesh.ARRAY_VERTEX] = pontos
	var marca := MeshInstance3D.new()
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,dados)
	marca.mesh = malha
	marca.position = centro
	marca.material_override = tinta
	marca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(marca)

func pose(clipe: String, u: float) -> void:
	if ap.assigned_animation!=clipe: ap.play(clipe)
	ap.seek(ap.current_animation_length*clampf(u,0.,.9999),true)

func iniciar() -> void:
	if not luta:
		luta = Luta.new()
		luta.permite_troca = false
		menino.add_child(luta)
		luta.chao = menino.get_parent().get_node("EfeitosDeChao")
		luta.comecou.connect(_mirar)
		luta.golpeou.connect(_bater)
	if caju.estado==Companheiro.Estado.NAS_COSTAS: caju._descer_das_costas()
	caju.set_physics_process(false)
	luta.process_mode = PROCESS_MODE_INHERIT
	luta.set_physics_process(true)
	luta.empunhar(&"espada")
	luta._rasto.show()
	ativo = true
	vida = 10
	sentado = 0.
	rolo = 0.
	impacto = 0.
	acertos = 0
	premiado = false
	a = Adversario.new()
	a.calmo = SomDaCena.calmo
	a.entrar(a.BUSCAR)

func guardar() -> void:
	painel.derrotas = 0
	if luta.ocupado() or sentado>0.: luta.largar()
	if sentado>0.: _soltar_apoio()
	sentado = 0.
	luta.an.clipe_atual = &""
	luta._pausa = 0.
	luta.guarda = 0.
	luta._pedido = 0.
	luta._segura = 0.
	luta._fio.clear()
	luta._rasto.hide()
	luta.empunhar(&"maos")
	luta.process_mode = PROCESS_MODE_DISABLED
	caju.velocity = Vector3.ZERO
	caju.velocidade_plana = 0.
	caju._definir_estado(Companheiro.Estado.PARADO)
	caju.set_physics_process(true)
	tinta.set_shader_parameter("zona",Vector4.ZERO)
	tinta.set_shader_parameter("presa",Vector3.ZERO)

func relogio(dt: float) -> float:
	if a.calmo!=SomDaCena.calmo:
		a.calmo = SomDaCena.calmo
		if a.estado==a.AVISO:
			var fator := 2. if a.calmo else .5
			a.tempo *= fator
			a.duracao *= fator
	rolo = maxf(0.,rolo-dt)
	impacto = maxf(0.,impacto-dt)
	return a.avancar(dt)

func _mirar(acao: StringName) -> void:
	var d := (fera.position-menino.position).slide(Vector3.UP)
	if acao==&"rolar":
		rolo = .56 if a.calmo else .46
		if luta._rumo()==Vector3.ZERO:
			# Sem direção, contorne a pinça em vez de sair de costas do círculo.
			luta._dir = d.normalized().rotated(Vector3.UP,1.35)
			if (menino.position+luta._dir*2.7-centro).length()>raio:
				luta._dir = (centro-menino.position).slide(Vector3.UP).normalized()
			menino.angulo_frente = atan2(-luta._dir.x,-luta._dir.z)
	elif acao in [&"corte1",&"corte2",&"corte3",&"pesado",&"estocada",&"queda",&"aparar",&"empurrao",&"tombo"]:
		if aberto(): d = (alvo-menino.position).slide(Vector3.UP)
		if d.length()<4.:
			luta._dir = d.normalized()
			menino.angulo_frente = atan2(-d.x,-d.z)

func aberto() -> bool:
	return a.estado==a.ABERTO and a.vida>a.minimo and acertos<2

func _bater(p: Vector3, frente: Vector3, alcance: float, _forca: float) -> void:
	if not ativo or sentado>0. or luta.acao==&"aparar": return
	var d := (alvo-p).slide(Vector3.UP)
	if not aberto() or d.length()>alcance+.14 or d.normalized().dot(frente)<.32 or absf(p.y-alvo.y)>1.: return
	if a.ferir(1):
		acertos += 1
		impacto = .23
		som.tocar("acerto",1.14)
		luta.pesar(.055)
		faiscas(alvo-d.normalized()*.27,Color("79ffea"))
		if a.estado==a.DERROTA: a.duracao = 4.2

func receber(dentro: bool, bloqueavel: bool) -> void:
	if not dentro or rolo>0. or menino.rolando: return
	if bloqueavel and luta.guarda>.1 and not luta.ocupado():
		luta.comecar(&"aparar")
		som.tocar("escudo")
		faiscas(menino.position+Vector3.UP*.83+luta._dir*.56,Color("fff1a7"))
		return
	SomDaCena.tocar("acerto",menino.global_position,-3.,.82)
	vida = maxi(0,vida-(1 if a.calmo else 2))
	luta.comecar(&"tombo")
	luta._dir *= .24
	if vida==0:
		painel.derrotas += 1
		# A mesma animação de sentar do menino, sem avançar o ponto salvo.
		sentado = 2.
		menino.velocity = Vector3.ZERO
		luta.set_physics_process(false)
		luta.empunhar(&"maos")
		luta.ap.play("sentar",.15,2.4)
		# O clipe é de banco. Estenda as pernas para sentar na areia.
		base_corpo = menino.corpo.position.y
		apoio = PoseAlvo.new()
		apoio.alvo = {&"coxaE":Vector3(.32,.23,1), &"coxaD":Vector3(-.32,.23,1),
			&"canelaE":Vector3(.06,-.44,1), &"canelaD":Vector3(-.06,-.44,1)}
		menino.corpo.esqueleto.add_child(apoio)

func _soltar_apoio() -> void:
	menino.corpo.position.y = base_corpo
	apoio.peso = 0.
	apoio.queue_free()

func levantar(dt: float) -> bool:
	sentado = maxf(0.,sentado-dt)
	# Mesmo se o golpe alcançar o começo de um pulo, cair até o chão.
	if not menino.is_on_floor():
		menino.velocity.y -= menino.gravidade*dt
		menino.move_and_slide()
	apoio.peso = smoothstep(.08,.47,2.-sentado)*smoothstep(.06,.45,sentado)
	menino.corpo.position.y = base_corpo-.218*apoio.peso
	if sentado<.46:
		if luta.ap.assigned_animation=="sentado": luta.ap.play("sentar",.09,-2.85,true)
	elif sentado<1.46 and luta.ap.assigned_animation=="sentar":
		luta.ap.play("sentado",.12)
	if sentado>0.: return false
	_soltar_apoio()
	luta.largar()
	luta.an.clipe_atual = &""
	return true

func _brilho(luz: MeshInstance3D, tamanho: Vector2, cor: Color) -> void:
	var plano := QuadMesh.new()
	plano.size = tamanho
	var mat := ShaderMaterial.new()
	mat.shader = preload("mist.gdshader")
	mat.set_shader_parameter("tom",cor)
	mat.set_shader_parameter("suave",tamanho.y*.24)
	mat.render_priority = 1
	luz.mesh = plano
	luz.material_override = mat
	luz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# O centro fica no lugar mesmo quando o chefe mergulha ou voa.
func despedida(fase: float, p: Vector3, tamanho: Vector2, cor := Color("ffda89")) -> void:
	if fase<=0.: return
	if not nevoa:
		partes = fera.find_children("*","MeshInstance3D",true,false)
		nevoa = MeshInstance3D.new()
		_brilho(nevoa,tamanho,cor)
		add_child(nevoa)
		nevoa.position = p
		nevoa.reset_physics_interpolation()
	nevoa.material_override.set_shader_parameter("fase",fase)
	for parte: MeshInstance3D in partes:
		parte.transparency = 0. if fase>=1. else smoothstep(.12,.41,fase)
	if fase>=1.:
		nevoa.queue_free()
		nevoa = null
		partes.clear()

func perola(chave: String) -> void:
	guardar()
	if c.bagagem.get(chave,false): return
	premiado = true
	c.bagagem[chave] = true
	c.salvar()
	var joia := Perola.new()
	joia.com_concha = false
	joia.scale = Vector3.ONE*.76
	add_child(joia)
	_brilho(joia.get_node("PerolaEsfera"),Vector2(.94,1.08),Color("5aeada"))
	joia.position = alvo
	som.tocar("premio")
	var voo := create_tween()
	voo.tween_property(joia,"position",alvo+Vector3.UP*1.08,.54).set_trans(Tween.TRANS_SINE)
	voo.tween_interval(.21)
	voo.tween_method(func(t: float): joia.position = (alvo+Vector3.UP*1.08).lerp(menino.position+Vector3.UP*1.1,t),0.,1.,.4)
	voo.tween_callback(joia.apanha)
	voo.tween_interval(.5)
	voo.tween_callback(joia.queue_free)

func faiscas(p: Vector3, cor: Color) -> void:
	var fx := CPUParticles3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(.033,.092,.03)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = cor
	mat.emission_enabled = not a.calmo
	mat.emission = cor
	b.material = mat
	fx.mesh = b
	fx.one_shot = true
	fx.amount = 7 if a.calmo else 19
	fx.explosiveness = 1.
	fx.lifetime = .44
	fx.direction = Vector3.UP
	fx.spread = 85.
	fx.initial_velocity_min = 1.
	fx.initial_velocity_max = 3.8
	fx.position = p
	add_child(fx)
	fx.finished.connect(fx.queue_free)
