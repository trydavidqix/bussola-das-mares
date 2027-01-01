class_name Luta
extends Node
## Luta do menino, por cima do Jogador: durante um golpe a física do Jogador pára e quem o move é esta peça.
## Filho do Jogador, depois de vestido. Movimentos em golpes.res, armas em armas.res.

signal golpeou(ponto: Vector3, frente: Vector3, alcance: float, forca: float)
signal comecou(nome: StringName)

const ARMAS: Array[StringName] = [&"espada", &"machado", &"picareta", &"tocha", &"maos", &"coco"]
## c clipe, de/ate trecho, v ritmo, anda metros por segundo até o tempo dado, bate instante do contato, fim clipe de recolher
const ACOES := {
	&"corte1": {"c":"Sword_Regular_A", "v":1.15, "anda":Vector2(2.6,.24), "bate":[.17], "fim":"Sword_Regular_A_Rec"},
	&"corte2": {"c":"Sword_Regular_B", "v":1.2, "anda":Vector2(2.8,.3), "bate":[.24], "fim":"Sword_Regular_B_Rec"},
	&"corte3": {"c":"Sword_Regular_C", "ate":1.25, "v":1.35, "anda":Vector2(3.4,.7), "bate":[.45,.72], "forca":1.6},
	&"pesado": {"c":"Sword_Heavy_Combo", "v":1.75, "anda":Vector2(1.7,3.1), "bate":[.5,1.3,1.9,3.1], "forca":2., "tremor":3.1, "ate":3.8},
	&"queda": {"c":"Sword_Heavy_Combo", "de":2.45, "ate":3.7, "v":1.5, "anda":Vector2(2.4,3.0), "bate":[3.1], "forca":2.4, "tremor":3.1},
	&"estocada": {"c":"Sword_Dash", "ate":1.25, "v":1.35, "anda":Vector2(8.5,.42), "bate":[.24], "forca":1.5},
	&"machadada": {"c":"TreeChopping_Loop", "v":1.05, "anda":Vector2(.9,.5), "bate":[.5], "forca":1.8},
	&"jab": {"c":"Punch_Jab", "ate":.5, "v":1.4, "anda":Vector2(1.6,.2), "bate":[.2], "forca":.6},
	&"cruzado": {"c":"Punch_Cross", "ate":.55, "v":1.4, "anda":Vector2(1.8,.25), "bate":[.24], "forca":.8},
	&"gancho": {"c":"Melee_Hook", "v":1.0, "anda":Vector2(2.2,.3), "bate":[.24], "forca":1.4, "fim":"Melee_Hook_Rec"},
	&"arremesso": {"c":"OverhandThrow", "ate":1.15, "v":1.35, "solta":.42},
	&"empurrao": {"c":"Shield_OneShot", "v":1.35, "anda":Vector2(2.4,.3), "bate":[.24], "forca":1.2},
	&"aparar": {"c":"Sword_Block", "ate":.85, "v":1.3, "bate":[.2], "forca":1.},
	&"investida": {"c":"Shield_Dash", "v":1.25, "anda":Vector2(8.5,.55), "bate":[.2,.45], "forca":1.4},
	&"dash": {"c":"Shield_Dash", "de":.05, "ate":.72, "v":1.7, "anda":Vector2(11.,.5)},
	&"rolar": {"c":"rolar", "proprio":true, "v":1.0, "dura":.44, "ritmo":.44, "anda":Vector2(6.6,.44)}, # segue a areia; o rolo do Jogador recusa qualquer subida
	&"deslize": {"c":"Slide_Start", "ate":.8, "v":1.15, "anda":Vector2(7.2,.8), "bate":[.45], "forca":.8, "fim":"Slide_Exit"},
	&"mortal": {"c":"salto_duplo", "proprio":true, "tras":true, "v":1.0, "dura":.56, "anda":Vector2(-4.4,.56), "pulo":5.6},
	&"lado": {"c":"NinjaJump_Start", "de":.06, "dura":.42, "v":1.5, "anda":Vector2(5.2,.42), "pulo":4.2, "vira":false},
	&"tombo": {"c":"Hit_Knockback", "v":1.1, "anda":Vector2(-3.2,.5), "fim":"LayToIdle"},
}
const SEGUE := {&"corte1":&"corte2", &"corte2":&"corte3", &"jab":&"cruzado", &"cruzado":&"gancho"}

var j: Jogador
var an: Node
var ap: AnimationPlayer
var esq: Skeleton3D
var chao: Node  ## efeitos de chão da cena, se houver
var arma := &"espada"
var acao := &""
var guarda := 0.
var pecas := {}
var _d := {}
var _t := 0.
var _passou := 0.
var _recolhe := false
var _dir := Vector3.FORWARD
var _bateu := 0
var _pedido := 0.
var _pausa := 0.
var _segura := 0.
var _antes_correr := 0.
var _punho := {}
var _braco := {}
var _tocha := {}
var _coco: MeshInstance3D
var _rasto := MeshInstance3D.new()
var _fio: Array = []


static func acoes() -> void:
	Entradas.garantir_acoes()
	var b := func(i): var e := InputEventMouseButton.new(); e.button_index = i; return e
	Entradas._criar_acao(&"atacar", .3, [b.call(MOUSE_BUTTON_LEFT), Entradas._tecla(KEY_E), Entradas._botao_controle(JOY_BUTTON_X)])
	Entradas._criar_acao(&"escudo", .3, [b.call(MOUSE_BUTTON_RIGHT), Entradas._tecla(KEY_Q), Entradas._botao_controle(JOY_BUTTON_LEFT_SHOULDER)])
	Entradas._criar_acao(&"dash", .3, [Entradas._tecla(KEY_C), Entradas._botao_controle(JOY_BUTTON_RIGHT_SHOULDER)])
	Entradas._criar_acao(&"trocar_arma", .3, [Entradas._tecla(KEY_TAB), Entradas._botao_controle(JOY_BUTTON_Y)])


func _ready() -> void:
	acoes()
	process_physics_priority = -5 # antes do Jogador: aqui decide-se quem o move
	process_priority = 10 # depois do Animador: os braços armados entram por cima
	j = get_parent(); an = j.get_node("Animador"); ap = an.reprodutor; esq = j.get_node("Corpo").esqueleto
	ap.add_animation_library(&"luta", load("res://combat/golpes.res"))
	var r: Resource = load("res://combat/armas.res"); var ossos: Dictionary = r.get_meta("ossos"); var malhas: Dictionary = r.get_meta("pecas")
	for n: StringName in malhas:
		var a := BoneAttachment3D.new(); esq.add_child(a); a.bone_name = "lowerarm_l" if n == &"escudo" else "hand_r"
		var m := MeshInstance3D.new(); m.mesh = malhas[n]; m.transform = ossos["escudo" if n == &"escudo" else "pega"]; a.add_child(m); pecas[n] = m
	pecas[&"tocha"].mesh = _tocha_de_mao()
	var mao := BoneAttachment3D.new(); esq.add_child(mao); mao.bone_name = "hand_r"
	_coco = MeshInstance3D.new(); _coco.mesh = coco(); _coco.position = (ossos["pega"] as Transform3D).origin; mao.add_child(_coco)
	var luz := OmniLight3D.new(); luz.light_color = Color(1,.62,.25); luz.light_energy = .55; luz.omni_range = 2.6; luz.position = Vector3(0,.55,0); pecas[&"tocha"].add_child(luz); pecas[&"tocha"].add_child(_chama())
	_ler(&"luta/Sword_Idle", .8, _punho, func(o): return o.ends_with("_r") and o.split("_")[0] in ["thumb","index","middle","ring","pinky"])
	_ler(&"luta/Idle_Shield_Loop", .1, _braco, func(o): return o.ends_with("_l") and not o.split("_")[0] in ["thigh","calf","foot","ball"])
	_ler(&"luta/Idle_Torch_Loop", .1, _tocha, func(o): return o in ["clavicle_r","upperarm_r","lowerarm_r","hand_r"])
	_rasto.top_level = true; _rasto.mesh = ImmediateMesh.new(); _rasto.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.vertex_color_use_as_albedo = true; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_rasto.material_override = m; j.add_child(_rasto)
	empunhar(&"espada")


static func coco() -> Mesh:
	var s := SphereMesh.new(); s.radius = .075; s.height = .16; s.radial_segments = 16; s.rings = 8
	var m := StandardMaterial3D.new(); m.albedo_color = Color("6b4527"); m.roughness = 1.; s.material = m; return s


static func _tocha_de_mao() -> Mesh:
	var m := ArrayMesh.new()
	for q: Array in [[.016,.024,.62,.14,"7a4a28"],[.045,.032,.13,.43,"d8bd8c"],[.036,.036,.025,.375,"8f5a2e"]]:
		var c := CylinderMesh.new(); c.bottom_radius = q[0]; c.top_radius = q[1]; c.height = q[2]; c.radial_segments = 14
		var st := SurfaceTool.new(); st.append_from(c, 0, Transform3D(Basis.IDENTITY, Vector3(0,q[3],0))); var cor := StandardMaterial3D.new(); cor.albedo_color = Color(q[4]); cor.roughness = 1.; st.commit(m); m.surface_set_material(m.get_surface_count()-1, cor)
	return m


func _chama() -> Node3D:
	var p := CPUParticles3D.new(); p.position = Vector3(0,.47,0); p.amount = 22; p.lifetime = .5; p.direction = Vector3.UP; p.spread = 10.; p.gravity = Vector3(0,1.4,0); p.initial_velocity_min = .3; p.initial_velocity_max = .7; p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; p.emission_sphere_radius = .035
	var c := Curve.new(); c.add_point(Vector2(0,1)); c.add_point(Vector2(1,0)); p.scale_amount_curve = c
	var g := Gradient.new(); g.set_color(0,Color(1,.86,.35)); g.set_color(1,Color(1,.25,.05,.2)); p.color_ramp = g
	var s := SphereMesh.new(); s.radius = .055; s.height = .12; s.radial_segments = 8; s.rings = 4
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.vertex_color_use_as_albedo = true; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; s.material = m; p.mesh = s; return p


func _ler(clipe: StringName, t: float, destino: Dictionary, quais: Callable) -> void:
	var a := ap.get_animation(clipe)
	for i in a.get_track_count():
		var o := String(a.track_get_path(i).get_concatenated_subnames())
		if a.track_get_type(i) == Animation.TYPE_ROTATION_3D and quais.call(o): destino[esq.find_bone(o)] = a.rotation_track_interpolate(i, t)


func empunhar(qual: StringName) -> void:
	if arma != qual: SomDaCena.tocar("guardar_arma" if qual == &"maos" else "sacar",j.global_position)
	arma = qual
	for n: StringName in pecas: pecas[n].visible = n == qual or (n == &"escudo" and qual in [&"espada", &"tocha"])
	_coco.visible = qual == &"coco"


var permite_troca := true
func trocar() -> void: empunhar(ARMAS[(ARMAS.find(arma)+1)%ARMAS.size()])
func tem_escudo() -> bool: return pecas[&"escudo"].visible
func ocupado() -> bool: return acao != &""


func _no_chao() -> bool: return j.estado in [Jogador.Estado.PARADO, Jogador.Estado.ANDANDO, Jogador.Estado.CORRENDO]
func _no_ar() -> bool: return j.estado in [Jogador.Estado.PULANDO, Jogador.Estado.CAINDO]


func _rumo() -> Vector3:
	var e: Vector2 = j.entrada_movimento()
	return j._entrada_para_mundo(e).normalized() if e.length() > .2 else Vector3.ZERO


func comecar(nome: StringName, dir := Vector3.ZERO) -> void:
	if acao == &"":
		an.set_process(false); an.set_physics_process(false)
		if an._mistura: an._mistura.soltar()
		j._agachar(false); j._resta_rolar = 0.; j.rolando = false
		j.set_physics_process(false)
	acao = nome; _d = ACOES[nome]; _t = _d.get("de", 0.); _passou = 0.; _bateu = 0; _recolhe = false; _pedido = 0.
	if dir != Vector3.ZERO: _dir = dir
	else: _dir = j.direcao_frente()
	if _d.get("vira", true) and not _d.get("tras", false): j.angulo_frente = atan2(-_dir.x, -_dir.z)
	var clipe: String = _d.c if _d.get("proprio", false) else "luta/" + String(_d.c)
	if _d.get("tras", false): ap.play(clipe, .06, -_d.v, true)
	else: ap.play(clipe, .07, ap.get_animation(clipe).length/_d.ritmo if _d.has("ritmo") else _d.v); ap.seek(_t)
	ap.speed_scale = 1.
	if _d.has("pulo"): j.velocity.y = _d.pulo
	_fio.clear(); comecou.emit(nome)
	if nome in [&"dash",&"rolar",&"deslize",&"mortal",&"lado"]:
		SomDaCena.tocar("rolar" if nome == &"rolar" else "roupa",j.global_position)
	if nome in [&"corte1",&"corte2",&"corte3",&"pesado",&"estocada",&"machadada",&"jab",&"cruzado",&"gancho",&"arremesso",&"empurrao",&"queda"]:
		var id := "queda_golpe" if nome == &"queda" else String(nome)
		if arma in [&"picareta",&"tocha"]: id = String(arma)
		SomDaCena.tocar(id,j.global_position)


func largar() -> void:
	acao = &""; _segura = 0.
	ap.speed_scale = 1.; j.estado = Jogador.Estado.PARADO if j.is_on_floor() else Jogador.Estado.CAINDO
	j._saltar_antes = true; j._agir_antes = true; j._rolar_antes = true # o botão do golpe não vale outra vez
	j.set_physics_process(true); an.set_process(true); an.set_physics_process(true)


func _atacar() -> void:
	var dir := _rumo()
	if _no_ar():
		if arma in [&"espada", &"machado", &"picareta", &"tocha"]: comecar(&"queda", dir)
		return
	if guarda > .3 and tem_escudo(): comecar(&"empurrao", dir); return
	match arma:
		&"espada", &"tocha": comecar(&"corte1", dir)
		&"machado", &"picareta": comecar(&"machadada", dir)
		&"maos": comecar(&"jab", dir)
		&"coco": comecar(&"arremesso", dir)


func _physics_process(dt: float) -> void:
	if Input.is_action_just_pressed(&"atacar"): _pedido = .4
	_pedido -= dt
	_segura = _segura + dt if Input.is_action_pressed(&"atacar") else 0.
	if acao == &"":
		if not j.is_physics_processing(): return
		if permite_troca and Input.is_action_just_pressed(&"trocar_arma"): trocar()
		var chao_firme := _no_chao(); var quer := tem_escudo() and chao_firme and Input.is_action_pressed(&"escudo")
		guarda = move_toward(guarda, 1. if quer else 0., dt*7.)
		var dir := _rumo()
		if (chao_firme or _no_ar()) and _pedido > 0. and not j.rolando: _pedido = 0.; _atacar()
		elif chao_firme and Input.is_action_just_pressed(&"dash"): comecar(&"investida" if quer else &"dash", dir)
		elif chao_firme and Input.is_action_just_pressed(&"rolar"): comecar(&"rolar", dir)
		elif quer and Input.is_action_just_pressed(&"saltar"):
			var lado := j.direcao_frente().cross(Vector3.UP)
			if dir != Vector3.ZERO and absf(dir.dot(lado)) > .75: comecar(&"lado", dir)
			else: comecar(&"mortal")
		elif chao_firme and _antes_correr > 4.3 and Input.is_action_just_pressed(&"agachar"): comecar(&"deslize", dir)
		_antes_correr = j.velocidade_plana
		if acao == &"": return
	if _pausa > 0.:
		_pausa -= dt
		if _pausa <= 0.: ap.speed_scale = 1.
		return
	var v: float = _d.v
	_t += dt*v; _passou += dt
	var fim: float = _d.get("ate", ap.get_animation(ap.assigned_animation).length)
	var anda: Vector2 = _d.get("anda", Vector2.ZERO); var plano := Vector3.ZERO
	if not _recolhe and _t < anda.y: plano = _dir*anda.x*(1.-.55*smoothstep(anda.y*.5, anda.y, _t))
	var h := Vector3(j.velocity.x, 0, j.velocity.z).move_toward(plano, dt*70.)
	j.velocity = Vector3(h.x, maxf(j.velocity.y - j.gravidade*dt, -j.velocidade_queda_maxima), h.z)
	if acao == &"queda" and _t < 2.95: j.velocity.y = maxf(j.velocity.y, -2.)
	j.move_and_slide(); j.velocidade_plana = h.length(); j.get_node("Corpo").rotation.y = j.angulo_frente
	var batidas: Array = _d.get("bate", [])
	if not _recolhe and _bateu < batidas.size() and _t >= batidas[_bateu]:
		_bateu += 1
		golpeou.emit(j.global_position+Vector3.UP*.75, _dir if _d.get("vira", true) else j.direcao_frente(), 1.05 if arma == &"maos" else 1.5, _d.get("forca", 1.))
		if _d.get("tremor", -1.) == batidas[_bateu-1] and chao and j.is_on_floor(): chao.impacto_grande(j.global_position+_dir*.75, .8, .55)
	if _d.has("solta") and _bateu == 0 and _t >= _d.solta: _bateu = 1; _solta_coco()
	# encadear, guardar e esquivar no meio do golpe
	if _bateu >= batidas.size() and not _d.has("pulo") and acao != &"tombo":
		if acao != &"dash" and Input.is_action_just_pressed(&"dash"): comecar(&"dash", _rumo()); return
		if acao != &"rolar" and Input.is_action_just_pressed(&"rolar"): comecar(&"rolar", _rumo()); return
	if _d.has("dura"):
		if _passou >= _d.dura and (j.is_on_floor() or _passou > 1.2): largar()
		return
	if _recolhe:
		if _pedido > 0. or _rumo() != Vector3.ZERO and _passou > .16 and acao != &"tombo" or _t >= fim: largar()
		return
	if _t < fim: return
	if _pedido > 0. and SEGUE.has(acao): comecar(SEGUE[acao], _rumo())
	elif acao == &"corte1" and _segura > .3: comecar(&"pesado", _rumo())
	elif acao == &"dash" and _pedido > 0. and arma == &"espada": comecar(&"estocada", _rumo())
	elif _d.has("fim"):
		_recolhe = true; _t = 0.; _passou = 0.; _d = _d.duplicate(); _d.erase("ate"); ap.play("luta/"+String(_d.fim), .06, _d.v)
	else: largar()


## Pausa curtíssima no contato, para o golpe pesar.
func pesar(tempo := .06) -> void:
	_pausa = tempo; ap.speed_scale = 0.


func _solta_coco() -> void:
	SomDaCena.tocar("coquinho",_coco.global_position)
	_coco.visible = false
	var b := RigidBody3D.new(); b.mass = .8; b.collision_mask = 3; b.collision_layer = 0; b.contact_monitor = true; b.max_contacts_reported = 2
	var f := CollisionShape3D.new(); f.shape = SphereShape3D.new(); f.shape.radius = .08; b.add_child(f); var m := MeshInstance3D.new(); m.mesh = coco(); b.add_child(m)
	j.get_parent().add_child(b); b.add_collision_exception_with(j); b.global_position = _coco.global_position
	b.linear_velocity = _dir*13.+Vector3.UP*2.6; b.angular_velocity = Vector3(7,3,5)
	b.body_entered.connect(func(_c): if b.linear_velocity.length() > 2.5: golpeou.emit(b.global_position, b.linear_velocity.normalized(), .5, 1.))
	get_tree().create_timer(5.).timeout.connect(b.queue_free)
	get_tree().create_timer(.75).timeout.connect(func(): _coco.visible = arma == &"coco")


func _process(_dt: float) -> void:
	var livre := acao == &"" and (_no_chao() or _no_ar()) and not j.rolando and j._resta_duplo <= 0.
	if livre:
		if arma != &"maos":
			for o: int in _punho: esq.set_bone_pose_rotation(o, _punho[o])
		if arma == &"tocha": _poe(_tocha, 1.)
		if tem_escudo(): _poe(_braco, guarda)
	_desenha_rasto()


func _poe(pose: Dictionary, k: float) -> void:
	if k <= .001: return
	for o: int in pose: esq.set_bone_pose_rotation(o, esq.get_bone_pose_rotation(o).slerp(pose[o], k))


func _desenha_rasto() -> void:
	var corta := acao != &"" and not _recolhe and arma in [&"espada", &"machado", &"picareta", &"tocha"] and _d.has("bate") and not acao in [&"empurrao", &"investida", &"deslize", &"aparar"]
	var agora := false
	for b: float in _d.get("bate", []): agora = agora or absf(_t-b) < .2*float(_d.v)
	var im: ImmediateMesh = _rasto.mesh; im.clear_surfaces(); _rasto.global_transform = Transform3D.IDENTITY
	if corta and agora:
		var x: Transform3D = pecas[arma].global_transform; var alto: float = pecas[arma].mesh.get_aabb().end.y
		_fio.push_front([x*Vector3(0,alto*.35,0), x*Vector3(0,alto,0)])
		if _fio.size() > 12: _fio.pop_back()
	elif not _fio.is_empty(): _fio.pop_back()
	if _fio.size() < 3: return
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in _fio.size():
		var k := 1.-float(i)/_fio.size(); var cor := Color(1,.7,.3) if arma == &"tocha" else Color(.93,.98,1.)
		im.surface_set_color(Color(cor, 0.)); im.surface_add_vertex(_fio[i][0]); im.surface_set_color(Color(cor, .62*k*k)); im.surface_add_vertex(_fio[i][1])
	im.surface_end()
