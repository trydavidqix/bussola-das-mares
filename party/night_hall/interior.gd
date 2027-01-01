extends "res://party/room_base.gd"
## Interior afastado da malha física da vila. A água é o mesmo mar.
var dia := Node3D.new()
var aniversario := Node3D.new()
var escuro := false
var reflexo := OmniLight3D.new()
var brasa := StandardMaterial3D.new()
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
	aniversario.name="Aniversario"
	add_child(dia)
	add_child(aniversario)
	emissao.vertex_color_use_as_albedo=true
	emissao.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	emissao.emission_enabled=true
	emissao.emission=Color("f79425")
	emissao.emission_energy_multiplier=1.28
	contato.size=Vector2.ONE
	var pigmento:=ShaderMaterial.new()
	pigmento.shader=preload("res://party/contact_shadow.gdshader")
	contato.material=pigmento
	preload("res://party/night_hall/carpentry.gd").new().montar(self)
	preload("res://party/decorations.gd").new().montar(self,aniversario)
	brasa.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	brasa.albedo_color=Color("df501a")
	brasa.emission_enabled=true
	brasa.emission=Color("ed470c")
	brasa.emission_energy_multiplier=.45
	reflexo.position=Vector3(-4.84,2.1,0)
	reflexo.light_color=Color("88bdff")
	reflexo.light_energy=1.28
	reflexo.omni_range=7.6
	add_child(reflexo)
	sol.shadow_enabled=true
	sol.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	sol.directional_shadow_max_distance=24.
	sol.shadow_blur=1.4
	add_child(sol)
	ambiente.background_mode=Environment.BG_SKY
	ambiente.sky=Sky.new()
	var ceu:=ShaderMaterial.new()
	ceu.shader=preload("res://wildlife/sky/horizon.gdshader")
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
	_iluminar(ligada,false)

func _iluminar(ligada:bool,lua:bool) -> void:
	escuro=lua
	acesa=ligada
	fogo.material_override=brasa if lua else emissao
	reflexo.visible=lua
	madeira.set_shader_parameter("lua",lua)
	labaredas.show()
	velas.show()
	confete.hide()
	dia.visible=not ligada
	aniversario.visible=ligada
	dia.process_mode=PROCESS_MODE_DISABLED if ligada else PROCESS_MODE_INHERIT
	aniversario.process_mode=PROCESS_MODE_INHERIT if ligada else PROCESS_MODE_DISABLED
	madeira.set_shader_parameter("tarde",float(ligada))
	sol.rotation_degrees=Vector3(-16 if ligada else -24,-115,0)
	sol.light_color=Color("ffb473" if ligada else "ffe1ae")
	sol.light_energy=1.32
	ambiente.ambient_light_color=Color("d9b8bb" if ligada else "e1d6d5")
	ambiente.ambient_light_energy=.81 if ligada else .88
	ambiente.fog_light_color=Color("ffb97a" if ligada else "9cdaf8")
	var ceu:=ambiente.sky.sky_material as ShaderMaterial
	ceu.set_shader_parameter("hora",2. if lua else float(ligada))
	var palmas:=get_node("Palmas") as MultiMeshInstance3D
	# Tronco e folhas são superfícies diferentes da malha local.
	var folhas:=palmas.multimesh.mesh.surface_get_material(1) as ShaderMaterial
	folhas.set_shader_parameter("escura",Color("153749") if lua else null)
	folhas.set_shader_parameter("clara",Color("567e92") if lua else null)

	if lua:
		sol.rotation_degrees=Vector3(-32,-106,0)
		sol.light_color=Color("99ceff")
		sol.light_energy=.77
		ambiente.ambient_light_color=Color("799cca")
		ambiente.ambient_light_energy=.51
		ambiente.fog_light_color=Color("28547b")

	_process(0.)


func _process(dt:float) -> void:
	relogio+=dt
	var onda:=sin(relogio*10.4)*.078+sin(relogio*17.65)*.065
	fogo_luz.light_energy=(1.14+onda*.59) if escuro else (1.71+onda*2.35)
	fogo.scale.y=(.225+onda*.108) if escuro else 1.+onda
	fogo.position.y=.218*(1.-fogo.scale.y)


	labaredas.scale.y=1.+onda*.22
	labaredas.position.y=-(acucar.y+.45)*onda*.22
	velas.light_energy=1.+onda*1.72


