extends Node3D
## A cena aprovada calcula posições locais a partir de CENTRO. O olhar
## da câmera e a projeção no shader são os dois cálculos em espaço global.
const CENA = preload("res://combat/rocks/rock_fight.tscn")
var jogo
var ilha
var original: ShaderMaterial

func preparar(mapa):
	ilha = mapa
	original = ilha.chao
	jogo = CENA.instantiate()
	jogo.praia.set_script(preload("dream_soil.gd"))
	jogo.praia.chao = original.duplicate()
	jogo.piso_original = ilha.detalhe.duplicate()
	position = ilha.marcas.arena.position-jogo.CENTRO-Vector3.UP*.78
	add_child(jogo)
	jogo.luta.golpeou.disconnect(jogo._espada)
	jogo.luta.golpeou.connect(_golpe)
	jogo.cam.environment = ilha.ar_livre
	jogo.sol = ilha.sol_exterior
	var tinta: ShaderMaterial = jogo.areia.tinta
	var local := Shader.new()
	local.code = tinta.shader.code.replace("fx_solo=vGround.xz;", "fx_solo=vGround.xz-vec2(%f,%f);" % [position.x,position.z])
	tinta.shader = local
	for u in original.shader.get_shader_uniform_list():
		tinta.set_shader_parameter(u.name,original.get_shader_parameter(u.name))
	tinta.set_shader_parameter("fx_mapa",jogo.fx.mapa.vp.get_texture())
	# A montagem e a compilação ficam na carga do capítulo.
	process_mode = PROCESS_MODE_DISABLED
	hide()
	jogo.painel.get_parent().hide()
	jogo.cam.current = false
	ilha.camera.camera.make_current()
	ilha.chao = tinta
	ilha.detalhe.material = tinta
	ilha.distante.material = tinta
	process_physics_priority = 6
	_corrigir()
	ilha.distancia_foto = 0.

func iniciar():
	process_mode = PROCESS_MODE_INHERIT
	show()
	jogo.painel.get_parent().show()
	jogo.cam.make_current()
	jogo.reiniciar()
	_corrigir()

func _physics_process(_dt):
	_corrigir()

func _corrigir():
	if jogo.cam.position.distance_to(jogo.CENTRO)>position.length()*.5:
		jogo.cam.position += position
	ilha.distancia_foto = jogo.praia.distancia_foto
	if jogo.arremessos.mao:
		jogo.arremessos.mao.position = to_local(jogo.luta._coco.global_position)-Vector3.UP*.1
	if jogo.reacao>0.:
		var p: Vector3 = to_global(jogo.contato)
		for mat in jogo.fenda._materiais:
			mat.set_shader_parameter("contato",Vector4(p.x,p.y,p.z,0. if jogo.a.calmo else jogo.reacao*6.))

func encerrar():
	ilha.chao = original
	ilha.detalhe.material = original
	ilha.distante.material = original
	ilha.distancia_foto = 0.
	queue_free()


func _golpe(p: Vector3, frente: Vector3, alcance: float, forca: float):
	jogo._espada(to_local(p),frente,alcance,forca)

