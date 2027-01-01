extends "res://world/painted/city/sample.gd"
const PECAS="res://world/painted/dreams/pieces/"
var mico
var sol
var ambiente
var mao
var lanterna
var lume
var trilha
var relogio = 0.
var aberto = false
var abert = 0.
var portal


var campo
var lotes = {}
func _ready():
	process_priority=100
	msaa_anterior=get_viewport().msaa_3d
	mouse_anterior=Input.mouse_mode
	get_viewport().msaa_3d=Viewport.MSAA_DISABLED
	_luz()
	_fundo()
	sol=find_children("*","DirectionalLight3D",false,false)[0]
	ambiente=find_children("*","WorldEnvironment",false,false)[0].environment
	ambiente.ssil_enabled=true
	ambiente.ssil_radius=2.8
	ambiente.ssil_intensity=2.6
	ambiente.ssao_enabled=true
	ambiente.ssao_radius=.74
	ambiente.ssao_intensity=2.1
	_terreno()
	_jogador()
	menino.position=Vector3(0,NIVEL+.05,6)
	# O alvo acompanha a dupla pelo corredor com o SpringArm da CameraOrbital.
	var foco=Node3D.new()
	menino.add_child(foco)
	camera.alvo=foco
	camera._inclinacao=-.18
	camera.teletransportar()
	mico=preload("res://characters/companion/companion.gd").new()
	mico.name="Mico"
	mico.add_child(JOGO._capsula(.16,.6))
	mico.jogador=menino
	mico.encaixe_costas=JOGO._encaixe(menino.corpo,&"peito",Vector3(0,.63,.19))
	mico.altura_quadril=.22
	mico.distancia_lado=.32
	mico.margem_camera=.22
	mico.margem_caminho=.32
	mico.distancia_parar=.22
	mico.distancia_atras=.8
	mico.velocidade_andar=2.6
	mico.velocidade_correr=6.4
	mico.velocidade_salto=7.6
	mico.gravidade=22.
	mico.tempo_preso_reaparecer=120.
	JOGO.veste(mico,"res://characters/mico.glb",Color(.42,.28,.27),.21,.45)
	mico.position=menino.position+Vector3(.86,0,0)
	add_child(mico)
	mico.camera=camera.camera
	_montar()
	portal=$Ruina/Portal
	lanterna=$Dupla/Lanterna
	for c in lanterna.find_children("*","CollisionShape3D",true,false):c.disabled=true

	mao=BoneAttachment3D.new()
	mao.bone_name=OssosBussola.nome(menino.corpo.esqueleto,&"maoE")
	menino.corpo.esqueleto.add_child(mao)
	lume=OmniLight3D.new()
	lume.omni_range=13.5
	lume.omni_attenuation=.72
	lume.light_color=Color("ffcc88")
	lume.light_energy=2.52
	lanterna.add_child(lume)
	lume.position=Vector3(0,.54,-.27)

func _terreno():
	var terra=MeshInstance3D.new()
	trilha=ShaderMaterial.new()
	trilha.shader=Shader.new()
	trilha.shader.code="""shader_type spatial;
render_mode specular_disabled;
uniform sampler2D ruido:repeat_enable,filter_linear_mipmap;
uniform sampler2D tinta:repeat_enable,filter_linear_mipmap;
varying vec2 p;
void vertex(){p=VERTEX.xz;}
void fragment(){
vec3 a=texture(ruido,p*.047).rgb;
vec3 b=texture(tinta,p*.29).rgb;
vec3 c=texture(tinta,p*.74).rgb;
float d=min(abs(p.x+.49*sin(p.y*.54)),min(length(p-vec2(15.,6.))*.65,abs(p.y-8.+.45*sin(p.x*.8))));
float musgo=smoothstep(.72,2.6,d+(a.g-.5)*3.+(b.r-.5)*1.6);
vec3 areia=mix(vec3(.39,.21,.107),vec3(.86,.64,.34),a.r);
vec3 verde=mix(vec3(.058,.142,.043),vec3(.45,.54,.093),a.g);
ALBEDO=mix(areia,verde,musgo)*(.63+.35*b.r+.26*c.g+.22*a.b);
}"""
	trilha.set_shader_parameter("ruido",load(DIR+"uNoiseTex.res"))
	trilha.set_shader_parameter("tinta",load(DIR+"uDabTex.res"))
	terra.mesh=_plano(90,1,trilha)
	terra.position.y=NIVEL-.008
	add_child(terra)
	var corpo=StaticBody3D.new()
	var forma=CollisionShape3D.new()
	forma.shape=BoxShape3D.new()
	forma.shape.size=Vector3(90,.3,90)
	forma.position.y=NIVEL-.15
	corpo.add_child(forma)
	add_child(corpo)

func _montar():
	var cat={}
	for q in JSON.parse_string(FileAccess.get_file_as_string(PECAS+"catalog.json")):
		cat[q.nome]=PECAS+q.familia+"/"+q.nome+".scn"
	var cidade=[]
	var lista=JSON.parse_string(FileAccess.get_file_as_string(PECAS+"list.json"))
	for q in lista:
		if q.grupo=="Cidade":
			cidade.append(q)
			continue
		var grupo=get_node_or_null(q.grupo)
		if not grupo:
			grupo=Node3D.new()
			grupo.name=q.grupo
			add_child(grupo)
		if q.peca=="grama":
			_grama(q)
			continue
		var obj=load(cat[q.peca]).instantiate()
		obj.name=q.nome
		obj.position=Vector3(q.x,q.y,q.z)
		obj.rotation_degrees.y=q.giro
		obj.scale=Vector3.ONE*q.escala
		grupo.add_child(obj)
		if q.peca in ["samambaia","folhagem","bananeira","rocha"]:
			if not lotes.has(q.peca):lotes[q.peca]=[]
			lotes[q.peca].append(obj.get_node("Arte"))
	var mont=Montador.new()
	mont.name="Acampamento"
	add_child(mont)
	for k in lotes:mont._juntar($Mata,lotes[k])
	# O montador da cidade recebe apenas as linhas do seu proprio catalogo.
	var path="user://amostra_sonhos_cidade.json"
	var f=FileAccess.open(path,FileAccess.WRITE)
	f.store_string(JSON.stringify(cidade))
	f.close()
	mont.montar(self,path)

func _grama(q):
	campo=load(DIR+"plants/plants.gd").new()
	add_child(campo)
	var fonte=load(DIR+"plants/erva.res").instantiate()
	var mesh=fonte.get_child(0).multimesh.mesh
	var mat=campo._material("erva","grama")
	mat.set_shader_parameter("alcance",25.)
	var rng=RandomNumberGenerator.new()
	rng.seed=743
	var dados=[]
	for i in 11500:
		var x=q.x+rng.randf_range(-22,22)
		var z=q.z+rng.randf_range(-9,13)
		if abs(x)<1.72 or abs(z-8)<1.16 or Vector2(x-15,z-6).length()<2.45:continue
		dados.append([Transform3D(Basis.IDENTITY,Vector3(x,q.y,z)),Color(rng.randf_range(.1,.38),rng.randf(),0,0)])
	campo._lote(dados,mesh,mat,0,50)
	fonte.free()

func _process(dt):
	super._process(dt)
	var p=menino.global_position
	relogio+=dt
	var dentro=p.z<.1 and p.z> -18.9 and abs(p.x)<1.84
	sol.visible=not dentro
	ambiente.ambient_light_energy=0. if dentro else .72
	lanterna.visible=dentro
	lume.light_energy=2.55+.074*sin(relogio*9.7)+.043*sin(relogio*18.)
	$Mata/Luzes/Arte.position.y=.12*sin(relogio*1.6)
	$Mata/Luzes/Arte.rotation.y=.23*sin(relogio*.69)
	lanterna.position=mao.global_position+Vector3(.04,-.35,0)
	if abs(p.z)<3.9 and abs(p.x)<1.45:aberto=true
	if aberto and abert<1.:
		abert=minf(1.,abert+dt*.71)
		for i in 3:
			var disco=portal.get_node("Discos/Disco"+str(i))
			var graus=360.*(i+1)*smoothstep(0.,.39,abert)
			portal.girar(i,graus-disco.rotation_degrees.z,abert>.12*(i+1))
		portal.abrir(smoothstep(.39,1.,abert))






