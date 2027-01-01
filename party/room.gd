extends "res://party/room_base.gd"
## Interior afastado da malha física da vila. A água é o mesmo mar.
var dia := Node3D.new()
var noite := Node3D.new()
var fogo:MeshInstance3D
var madeira:ShaderMaterial
var emissao:=StandardMaterial3D.new()
var sol := DirectionalLight3D.new()
var ambiente := Environment.new()
var camera := Camera3D.new()
var relogio := 0.
var acesa := false

func _ready() -> void:
	dia.name="Dia"
	noite.name="Aniversario"
	add_child(dia)
	add_child(noite)
	emissao.vertex_color_use_as_albedo=true
	emissao.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	emissao.emission_enabled=true
	emissao.emission=Color("f79425")
	emissao.emission_energy_multiplier=1.28
	contato.size=Vector2.ONE
	var pigmento:=ShaderMaterial.new()
	pigmento.shader=preload("res://party/contact_shadow.gdshader")
	contato.material=pigmento
	preload("res://party/carpentry.gd").new().montar(self)
	preload("res://party/decorations.gd").new().montar(self,noite)
	sol.shadow_enabled=true
	sol.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	sol.directional_shadow_max_distance=24.
	sol.shadow_blur=1.4
	add_child(sol)
	ambiente.background_mode=Environment.BG_SKY
	ambiente.sky=Sky.new()
	var ceu:=ShaderMaterial.new()
	ceu.shader=preload("res://art/shaders/sky.gdshader")
	ambiente.sky.sky_material=ceu
	ambiente.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	ambiente.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	ambiente.glow_enabled=true
	ambiente.glow_intensity=.39
	ambiente.glow_hdr_threshold=1.1
	ambiente.fog_enabled=true
	ambiente.fog_mode=Environment.FOG_MODE_DEPTH
	ambiente.fog_depth_begin=16.
	ambiente.fog_depth_end=80.
	ambiente.fog_density=.85
	ambiente.fog_sky_affect=0.
	camera.environment=ambiente
	camera.near=.04
	camera.far=96.
	add_child(camera)
	festa(false)

func festa(ligada:bool) -> void:
	acesa=ligada
	labaredas.show()
	velas.show()
	confete.hide()
	dia.visible=not ligada
	noite.visible=ligada
	dia.process_mode=PROCESS_MODE_DISABLED if ligada else PROCESS_MODE_INHERIT
	noite.process_mode=PROCESS_MODE_INHERIT if ligada else PROCESS_MODE_DISABLED
	madeira.set_shader_parameter("tarde",float(ligada))
	sol.rotation_degrees=Vector3(-16 if ligada else -24,-115,0)
	sol.light_color=Color("ffb473" if ligada else "ffe1ae")
	sol.light_energy=1.32
	ambiente.ambient_light_color=Color("d9b8bb" if ligada else "e1d6d5")
	ambiente.ambient_light_energy=.81 if ligada else .88
	ambiente.fog_light_color=Color("ffb97a" if ligada else "9cdaf8")
	var ceu:=ambiente.sky.sky_material as ShaderMaterial
	ceu.set_shader_parameter("alto",Color("78578a" if ligada else "2489d1"))
	ceu.set_shader_parameter("baixo",Color("ffb960" if ligada else "b6ebff"))


func _process(dt:float) -> void:
	relogio+=dt
	var onda:=sin(relogio*10.4)*.078+sin(relogio*17.65)*.065
	fogo_luz.light_energy=1.71+onda*2.35
	fogo.scale.y=1.+onda
	fogo.position.y=-.19*onda


	labaredas.scale.y=1.+onda*.22
	labaredas.position.y=-(acucar.y+.45)*onda*.22
	velas.light_energy=1.+onda*1.72


