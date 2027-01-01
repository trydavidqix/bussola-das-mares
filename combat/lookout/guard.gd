extends Node3D
const Banco = preload("bench.gd")
var trilha := MeshInstance3D.new()
var fita := ImmediateMesh.new()
var pontos: Array[Vector3] = []
var estado := "ausente"
var t := 0.
var duracao := 1.
var tipo: String
const Adulto = preload("res://characters/cast/adult.gd")
var ator: Adulto
var ap: AnimationPlayer
var haste: MeshInstance3D
var capacete: Node3D
var escudo: Node3D
var sopro: Node3D
var base := Vector3.ZERO
var cego := 0.
var lamina := ShaderMaterial.new()
var arma := MeshInstance3D.new()
var mao := BoneAttachment3D.new()
var marca := MeshInstance3D.new()
var luz := OmniLight3D.new()
var brilho := StandardMaterial3D.new()
var vida := 0
var espera := 0.
var alvo := Vector3.ZERO
var origem := Vector3.ZERO
var rumo := Vector3.ZERO
var golpe := ""
var combo := 0
var vez := 0
var aviso := 0.
var passo := 0.
var atras := false
var slot := 0
var contato := false
var ultima := ""
var clip := ""
var corte := .17
var rebate := Vector3.ZERO

func criar(nome: String, classe: String, modelo: Skeleton3D) -> void:
	tipo = classe
	name = nome
	if tipo=="oficial":
		var novo := preload("officer.gd").new()
		novo.vestir("res://combat/lookout/oficial",true)
		ator = novo
	else:
		ator = Adulto.new()
		ator.id = "soldado"
		ator.modelo = preload("res://characters/soldado.glb")
	add_child(ator)
	ator._rig.rotation.y = 0.
	var rastro := StandardMaterial3D.new()
	rastro.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rastro.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rastro.cull_mode = BaseMaterial3D.CULL_DISABLED
	rastro.vertex_color_use_as_albedo = true
	trilha.material_override = rastro
	trilha.mesh = fita
	trilha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(trilha)
	var rig := ator.esqueleto
	ap = ator.anim
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	rig.add_child(mao)
	mao.bone_name = "maoD"
	mao.add_child(arma)
	Banco.new().instalar(modelo,rig,ap,arma,tipo)
	brilho.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	brilho.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lamina.shader = preload("../ship/thread.gdshader")
	lamina.set_shader_parameter("pesado",tipo=="pesado")
	arma.material_override = lamina
	add_child(luz)
	luz.omni_range = 2.8
	luz.light_color = Color("ffa33b")
	_equipar(rig)
	get_parent().add_child(marca)
	var aro := TorusMesh.new()
	aro.inner_radius = .94
	aro.outer_radius = 1.
	marca.mesh = aro
	marca.material_override = brilho
	marca.hide()
	pose("parado",0.,.01)

func pose(nome: String, tempo: float, dt: float) -> void:
	if ultima!=nome:
		if ultima.begins_with("duelo/") and not nome.begins_with("duelo/"):
			ap.stop()
			ator.esqueleto.reset_bone_poses()
		ap.play(nome,.105)
		ultima = nome
	ap.seek(clampf(tempo,0.,ap.current_animation_length-.001))
	ap.advance(minf(dt,.04))

func entrar(novo: String, segundos := 1.) -> void:
	estado = novo
	t = 0.
	duracao = segundos
	aviso = 0.
	marca.hide()
	contato = false
	if novo not in ["aviso","recuo"]:
		pontos.clear()
		fita.clear_surfaces()
	visible = novo!="ausente"

func solido() -> bool:
	return estado in ["ronda","livre","aviso","recuo","tonto","aberto","ordem","levantar"]

func rastro() -> void:
	if tipo in ["corneta","lanca"]: return
	var desenhar := estado=="aviso" and t/duracao>.75 or estado=="recuo" and t<.14
	if desenhar:
		var alto := arma.mesh.get_aabb().end.y
		pontos.push_front(arma.to_global(Vector3.UP*alto*.27))
		pontos.push_front(arma.to_global(Vector3.UP*alto))
	if pontos.is_empty(): return
	if not desenhar or pontos.size()>16:
		pontos.pop_back()
		pontos.pop_back()
	fita.clear_surfaces()
	if pontos.size()<4: return
	fita.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in pontos.size():
		var cor := Color("71ffff" if golpe=="finta" and t<duracao*.48 else "ffc663")
		cor.a = (.52 if i%2==0 else .015)*(1.-float(i)/pontos.size())
		fita.surface_set_color(cor)
		fita.surface_add_vertex(pontos[i])
	fita.surface_end()


func _equipar(rig: Skeleton3D) -> void:
	var p := preload("res://world/village/painter.gd").new()
	p.torto = 0.
	var cab := BoneAttachment3D.new()
	rig.add_child(cab)
	cab.bone_name = "cabeca"
	if tipo=="oficial":
		capacete = Node3D.new()
		cab.add_child(capacete)
		arma.scale *= Vector3(.66,1.35,.8)
		return
	var cor := "254992"
	p.torno(Vector3.ZERO,[-.055,.186,-.03,.185,.02,.16,.09,.12,.116,.045],cor,20)
	p.torno(Vector3.ZERO,[-.05,.191,-.023,.192],p.OURO,20)
	p.bola(Vector3(0,0,.17),Vector3(.034,.042,.022),p.OURO)
	capacete = p.juntar(cab,"Elmo")
	base = Vector3.UP*(1.64-rig.get_bone_global_rest(cab.bone_idx).origin.y)
	capacete.position = base
	if tipo=="escudo":
		p.bola(Vector3.ZERO,Vector3(.565,.62,.126),p.ANIL,20)
		p.argola(Vector3(0,0,.056),.525,.039,p.OURO,28)
		for i in 12:
			p.local(Vector3(0,0,.13),Basis(Vector3.BACK,TAU*i/12.))
			p.tubo(Vector3.UP*.15,Vector3.UP*(.44 if i%2==0 else .32),.054,p.OURO,6,.006)
			p.bola(Vector3.UP*.487,Vector3.ONE*.018,p.CAL)
			p.volta()
		p.bola(Vector3(0,0,.13),Vector3(.135,.135,.071),p.OURO,14)
		escudo = p.juntar(self,"Broquel")
		escudo.position = Vector3(.18,1.,.43)
	if tipo=="lanca":
		p.tubo(Vector3.DOWN*.65,Vector3.UP*1.72,.037,p.P,12)
		for h in [-.63,-.52,.23,1.4,1.55,1.66]: p.tubo(Vector3.UP*h,Vector3.UP*(h+.056),.048,p.OURO,12)
		p.tubo(Vector3.UP*1.7,Vector3.UP*1.84,.045,"bdd5df",6,.108)
		p.tubo(Vector3.UP*1.84,Vector3.UP*2.28,.108,"f8ede3",6,.002)
		haste = p.juntar(self,"Haste")
		haste.position = Vector3(-.32,1.,.24)
		arma.hide()
	if tipo=="corneta":
		p.tubo(Vector3.ZERO,Vector3.BACK*.43,.026,p.OURO,16,.059)
		p.tubo(Vector3.BACK*.43,Vector3.BACK*.7,.059,p.OURO,20,.19)
		p.argola(Vector3.BACK*.7,.192,.023,p.CAL)
		p.tubo(Vector3.BACK*.699,Vector3.BACK*.707,.169,"622d25",20)
		for i in 4: p.argola(Vector3.BACK*(.25+.046*i),.053,.009,p.CAL)
		p.caixa(Vector3(0,-.17,.38),Vector3(.33,.31,.025),p.AZ)
		p.bola(Vector3(0,-.19,.4),Vector3(.08,.08,.019),p.OURO)
		sopro = p.juntar(self,"Clarim")
		sopro.position = Vector3(0,1.42,.15)
		arma.hide()
	if tipo=="oficial" or tipo=="escudo": return
	arma.visible = false

func sinal(u: float) -> void:
	var falso := golpe=="finta" and u<.48
	var cor := Color("78ffff" if falso else "ff951b")
	brilho.albedo_color = Color(cor,.94)
	lamina.set_shader_parameter("aviso",u)
	luz.light_energy = u*.72
	luz.light_color = cor
	luz.position = Vector3(0,1.2,.61)
	if escudo:
		var baixo := estado in ["tonto","derrota","fugir","sentar","sentado","borda","recuo"]
		var lado := smoothstep(.44,.9,u)
		escudo.rotation.x = 1.41 if baixo else -.09
		escudo.position = Vector3(.65,.15,.22) if estado in ["sentar","sentado"] else Vector3(.21+.21*lado,.69 if baixo else .93,.46+.21*lado)
		escudo.rotation.y = lado*.57
		if estado=="derrota":
			var queda := smoothstep(.08,.57,t)
			escudo.position = Vector3(.26,.87,.41).lerp(Vector3(.73,.15,.29),queda)
			escudo.rotation.x = lerpf(-.09,-1.48,queda)
			escudo.rotation.z = .72*sin(PI*queda)
		elif estado in ["recuo","tonto"]:
			escudo.rotation.x = -.52
			escudo.rotation.y = .79
			escudo.position = Vector3(.49,.81,.31)
	if haste:
		var estica := smoothstep(.71,1.,u) if estado=="aviso" else 1.-smoothstep(.0,.44,t) if estado=="recuo" else 0.
		_estocar(estica)
		haste.visible = estado not in ["sentar","sentado","derrota"]
	if sopro:
		sopro.rotation = Vector3(-.19-.11*sin(u*19.),.64+.21*sin(u*6.),0.) if estado=="aviso" else Vector3(.85,0,0)
		sopro.visible = estado not in ["sentar","sentado","derrota"]
	if capacete.get_parent() is BoneAttachment3D:
		capacete.position = base-Vector3.UP*(.11 if cego>0. else 0.)
		capacete.rotation.x = .37 if cego>0. else 0.

func _estocar(avanco: float) -> void:
	haste.rotation = Vector3(1.48+.12*avanco,-.39+.42*avanco,0)
	haste.position = to_local(mao.global_position)+haste.basis.y*(.09+.54*avanco)


