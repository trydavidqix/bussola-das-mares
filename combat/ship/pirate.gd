extends Node3D
const Banco = preload("bench.gd")
const Pele = preload("res://characters/ship/ghost.gd")
var trilha := MeshInstance3D.new()
var fita := ImmediateMesh.new()
var pontos: Array[Vector3] = []
var estado := "ausente"
var t := 0.
var duracao := 1.
var tipo: String
var ator: Node3D
var ap: AnimationPlayer
var sola: RefCounted
var pele := Pele.new()
var lamina := ShaderMaterial.new()
var arma := MeshInstance3D.new()
var carga: Node3D = preload("res://world/kit/props/barril.glb").instantiate()
var mao := BoneAttachment3D.new()
var marca := MeshInstance3D.new()
var luz := OmniLight3D.new()
var reflexo := StandardMaterial3D.new()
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
var voo := 0.
var passo := 0.
var atras := false
var slot := 0
var contato := false
var coracao: MeshInstance3D
var ultima := ""
var clip := ""
var corte := .17
var lancado := false
var volta := false
var rebate := Vector3.ZERO

func criar(nome: String, classe: String, modelo: Skeleton3D, shader: Shader) -> void:
	tipo = classe
	name = nome
	ator = load("res://characters/ship/n-"+nome+".glb").instantiate()
	add_child(ator)
	ator.add_child(pele)
	pele.noite = true
	pele._bruma.position.y = .24
	for item in pele._roupas:
		var mat: ShaderMaterial = item.noite
		var tex = mat.get_shader_parameter("pintura")
		var h = mat.get_shader_parameter("altura")
		mat.shader = shader
		mat.set_shader_parameter("pintura",tex)
		mat.set_shader_parameter("altura",h)
	var rastro := StandardMaterial3D.new()
	rastro.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rastro.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rastro.cull_mode = BaseMaterial3D.CULL_DISABLED
	rastro.vertex_color_use_as_albedo = true
	trilha.material_override = rastro
	trilha.mesh = fita
	trilha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(trilha)
	var rig: Skeleton3D = ator.get_node("Skeleton3D")
	sola = preload("footprint.gd").new(nome,ator)
	ap = ator.find_children("*","AnimationPlayer",true,false)[0]
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	rig.add_child(mao)
	mao.bone_name = "RightHand"
	mao.add_child(arma)
	Banco.new().instalar(modelo,rig,ap,arma,tipo)
	brilho.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	brilho.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	reflexo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	reflexo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lamina.shader = preload("thread.gdshader")
	lamina.set_shader_parameter("pesado",tipo=="pesado")
	arma.material_override = lamina
	add_child(luz)
	luz.omni_range = 2.8
	luz.light_color = Color("ffa33b")
	get_parent().add_child(carga)
	carga.scale = Vector3.ONE*.46
	carga.hide()
	for m in carga.find_children("*","MeshInstance3D",true,false): m.material_overlay = reflexo
	get_parent().add_child(marca)
	var aro := TorusMesh.new()
	aro.inner_radius = .94
	aro.outer_radius = 1.
	marca.mesh = aro
	marca.material_override = brilho
	marca.hide()
	if tipo=="capitao":
		coracao = MeshInstance3D.new()
		var peito := BoneAttachment3D.new()
		rig.add_child(peito)
		peito.bone_name = "Spine2"
		peito.add_child(coracao)
		coracao.position = Vector3(0,.12,.24)
		coracao.mesh = QuadMesh.new()
		coracao.scale = Vector3.ONE*.48
		var m := ShaderMaterial.new()
		m.shader = preload("heart.gdshader")
		coracao.material_override = m
		coracao.hide()
	pose("parado",0.,.01)

func pose(nome: String, tempo: float, dt: float) -> void:
	if ultima!=nome:
		ap.play(nome,.105)
		ultima = nome
	ap.seek(clampf(tempo,0.,ap.current_animation_length-.001))
	ap.advance(minf(dt,.04))
	ator.position.y = sola.altura()

func entrar(novo: String, segundos := 1.) -> void:
	estado = novo
	t = 0.
	duracao = segundos
	aviso = 0.
	marca.hide()
	carga.hide()
	volta = false
	lancado = false
	contato = false
	if novo not in ["aviso","recuo"]:
		pontos.clear()
		fita.clear_surfaces()
	if tipo=="capitao": coracao.visible = novo=="aberto"
	visible = novo!="ausente"

func solido() -> bool:
	return estado in ["livre","aviso","recuo","tonto","aberto","ordem","levantar"] and not (estado=="aviso" and golpe=="bruma" and t/duracao<.6)

func pintar(presenca: float, forca: float, aberto := false) -> void:
	var cor := Color("71ffff" if aberto or golpe=="bruma" else "ffac43")
	lamina.set_shader_parameter("aviso",forca if estado=="aviso" else 0.)
	brilho.albedo_color = Color(cor,maxf(.06,forca))
	reflexo.albedo_color = Color(cor,forca*.38)
	luz.light_energy = forca*.62
	luz.light_color = cor
	luz.position = Vector3(0,1.3,.5)
	ator.visible = presenca>.045
	arma.visible = tipo!="barril" and presenca>.64
	pele._bruma.visible = presenca>.08
	if aberto: coracao.scale = Vector3.ONE*.5*(1.+.13*sin(t*8.))
	for roupa in pele._roupas:
		roupa.noite.set_shader_parameter("presenca",presenca)
		roupa.noite.set_shader_parameter("sinal",Vector4(cor.r,cor.g,cor.b,forca))


func rastro() -> void:
	if tipo=="barril": return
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
		var cor := Color("71ffff" if golpe=="bruma" else "ffc663")
		cor.a = (.52 if i%2==0 else .015)*(1.-float(i)/pontos.size())
		fita.surface_set_color(cor)
		fita.surface_add_vertex(pontos[i])
	fita.surface_end()

