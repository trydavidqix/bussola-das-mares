extends Node3D
## Moradores do porto e das duas aldeias. Coordenadas em metros na ilha.
const JOGO = preload("res://world/game.gd")
const GENTE = {
	"redeiro":[.28,1.66,Color(.74,.50,.36)],
	"feirante":[.32,1.58,Color(.42,.26,.18)],
	"marujo":[.30,1.74,Color(.88,.62,.48)],
	"moradora":[.27,1.60,Color(.88,.66,.5)],
	"aprendiz":[.28,1.66,Color(.8,.5,.36)],
	"mestre":[.30,1.70,Color(.8,.5,.36)]
}

var passagens: Array[Vector3]=[]
var dupla: Companheiro

func povoar(ilha: Node3D, campanha := false):
	var forja: Node3D = ilha.get_node("Cidade/Cidade").find_child("ferraria_*",false,false)
	dupla=ilha.mico
	for n in ilha.get_node("Cidade/Fortaleza").get_children():
		if String(n.name).begins_with("portao_"): passagens.append(n.position)
	var aprendiz := forja.transform * Vector3(2.7,.02,-1.75)
	var brasa:=OmniLight3D.new()
	brasa.name="Fornalha"
	brasa.position=forja.transform*Vector3(0,1.42,-1.23)
	brasa.light_color=Color("ff792b")
	brasa.light_energy=2.2
	brasa.omni_range=4.2
	brasa.omni_attenuation=1.32
	add_child(brasa)
	if campanha: return # O elenco da história ocupa os postos.
	var mestre := forja.transform * Vector3(-1.55,.02,.22)
	for q in [
		["aprendiz",aprendiz.x,aprendiz.z,-59],
		["mestre",mestre.x,mestre.z,180],
		["feirante",-54.95,-7.95,-137],
		["moradora",-54.0,-3.15,32],
		["redeiro",-50.6,-6.5,50],
		["marujo",-58.5,30.5,94,-57.7,27.5],
		["feirante",-60.8,53.35,100],
		["marujo",-98,1.1,50,-95,1.2],
		["moradora",-57,72.2,148],
		["redeiro",-76.2,-19.8,85],
		["moradora",66,-52,160,69,-51],
		["redeiro",74,-41,24],
		["feirante",61,69,55,59,72],
		["moradora",79,89,50]]:
		var modelo: String = q[0]
		var dados: Array = GENTE[modelo]
		var m:=Morador.new()
		m.name=modelo.capitalize() if modelo in ["mestre","aprendiz"] else modelo.capitalize()+str(get_child_count())
		m.add_child(JOGO._capsula(dados[0],dados[1]))
		JOGO.veste(m,"res://characters/"+modelo+".glb",dados[2],.70,1.85)
		m.position=Vector3(q[1],ilha.altura(q[1],q[2])+.1,q[2])
		if modelo in ["aprendiz","mestre"]: m.position.y=forja.position.y+.1
		if q.size()==6:
			m.pontos_passeio=[m.position,Vector3(q[4],ilha.altura(q[4],q[5]),q[5])]
			m.velocidade_andar=.95
			m.pausa_min=3.
			m.pausa_max=7.
		else:
			m.posto_fixo(ilha.mico)
		# Preparar os moradores próximos antes do primeiro desenho do cais.
		m.get_node("Corpo").montar_na_carga = true
		add_child(m)
		m.angulo_frente=deg_to_rad(q[3])
		m.corpo.rotation.y=m.angulo_frente
		ilha.camera.braco.add_excluded_object(m.get_rid())

func atracar(campanha := false):
	_frota(get_parent().get_node("Cidade/Porto"))
	if campanha: return
	var barco := preload("res://world/village/grandpa_boat.tscn").instantiate()
	barco.position=Vector3(-71.4,.06,32.9)
	barco.rotation.y=.289
	add_child(barco)
	barco.apoio()

var materiais: Array[ShaderMaterial]=[]
var luzes: Array[OmniLight3D]=[]
var postes: Array[Vector3]=[]
var noite:=0.

func preparar_luzes(cidade: Node3D):
	# A cor do vidro e a da chama foram definidas em village/workshop.gd.
	var programa:=Shader.new()
	var original:=preload("res://world/village/harbour.gdshader")
	programa.code=original.code.replace('"pigment.gdshaderinc"','"res://world/village/pigment.gdshaderinc"').replace("varying float metal;", """
uniform float aceso;
uniform bool pendente;
uniform bool fornalha;
varying float metal;""").replace("ALBEDO=c;", """
	ALBEDO=c;
	float janela = 1.-smoothstep(.004,.009,length(COLOR.rgb-vec3(.03434,.0185,.03689)));
	float chama = 1.-smoothstep(.03,.07,length(COLOR.rgb-vec3(1.,.558,.105)));
	float vidro = pendente ? smoothstep(.055,.105,p.y)*(1.-smoothstep(.22,.28,p.y)) : max(janela,chama);
	EMISSION=vec3(1.28,.49,.108)*aceso*vidro*mix(.22,1.,smoothstep(1.7,2.4,p.y)+float(pendente));
	if (fornalha && tipo==5. && COLOR.r>.64 && COLOR.b<.028) EMISSION+=COLOR.rgb*3.2;
""")
	var cache: Dictionary={}
	for grupo in ["Cidade","Nordeste","Sudeste","Luzes"]:
		for n in cidade.get_node(grupo).get_children():
			var lampada:=String(n.name).begins_with("lampiao_")
			if lampada:
				postes.append(n.position+Vector3.UP*.14)
			if grupo=="Luzes" and not lampada: continue
			for m in n.find_children("*","MeshInstance3D",true,false):
				var mat=m.get_active_material(0)
				if not mat is ShaderMaterial or mat.shader!=original: continue
				var fornalha: bool=m.name==&"Ferraria"
				var tom: Vector3 = REBOCO.get(String(n.name),Vector3.ONE) if m.name==&"Fachada" else Vector3.ONE
				var chave=[mat,lampada,fornalha,tom]
				if not cache.has(chave):
					var copia:ShaderMaterial=mat.duplicate()
					var tintas=mat.get_shader_parameter("tintas")
					copia.shader=programa
					copia.set_shader_parameter("tintas",tintas)
					if tom!=Vector3.ONE: copia.set_shader_parameter("reboco",tom)
					copia.set_shader_parameter("pendente",lampada)
					copia.set_shader_parameter("fornalha",fornalha)
					cache[chave]=copia
					materiais.append(copia)
				m.material_override=cache[chave]
	for i in mini(4,postes.size()):
		var luz:=OmniLight3D.new()
		luz.light_color=Color("ffb054")
		luz.omni_range=6.8
		luz.omni_attenuation=1.35
		add_child(luz)
		luzes.append(luz)

func hora(valor:float):
	noite=valor
	for mat in materiais: mat.set_shader_parameter("aceso",valor)
	for luz in luzes: luz.visible=valor>0.


func _process(dt):
	tempo += dt
	if is_instance_valid(navio) and navio.get_parent() == self:
		navio.position.y=.045*sin(tempo*.85)
		navio.rotation.z=.014*cos(tempo*.9)
	if noite<=0.: return
	var cam:=get_viewport().get_camera_3d()
	if not cam or postes.is_empty(): return
	var olho:=cam.global_position
	postes.sort_custom(func(a,b):return a.distance_squared_to(olho)<b.distance_squared_to(olho))
	for i in luzes.size():
		luzes[i].position=postes[i]
		luzes[i].light_energy=5.2*noite*(1.-smoothstep(17.,30.,olho.distance_to(postes[i])))

# Nas fachadas de fundo voltadas para a baia, repetir as esquadrias da vila.
func janelas(cidade: Node3D):
	var profundidades:=[6.2,6.4,6.,6.2,6.,6.,5.8,5.9,5.8,5.8]
	var oficina:=preload("res://world/village/workshop.gd").new()
	# Fechar os vãos entre as duas empenas e a cobertura da oficina.
	var forja:=cidade.get_node("Cidade").find_child("ferraria_*",false,false)
	oficina.mat=forja.get_node("Ferraria").get_active_material(0)
	for lado in [-1,1]:
		var meio:=Vector3(5.43*lado,6.21,1.5)
		var a:=Vector3(5.43*lado,3.55,-3.35)
		var b:=Vector3(5.43*lado,3.55,6.35)
		oficina.dupla([a,b,meio],oficina.CAL2)
		for ponta in [a,b]:
			oficina.viga(ponta,meio,.16,oficina.ESC)
		oficina.viga(Vector3(meio.x,3.55,meio.z),meio,.14,oficina.ESC)
	oficina.juntar(forja,"Empenas")
	var modelos: Dictionary={}
	var apoio_janela: ConcavePolygonShape3D
	for casa in cidade.get_node("Cidade").get_children():
		var nome:=String(casa.name)
		if not nome.begins_with("casa_"): continue
		var id:=int(nome.substr(5,2))
		var fundo: float=profundidades[id-1]*.5
		if nome in ["casa_05_015","casa_07_023","casa_08_024","casa_05_026","casa_07_030"]:
			_sacada(casa,fundo,[7.8,8.,7.8,8.,7.6,7.6,7.4,7.5,7.4,7.4][id-1],id!=7)
		var cor: String=["28563d","25518c","7a3822"][id%3]
		if not modelos.has(cor):
			oficina.mat=casa.get_node("Fachada").get_active_material(0)
			oficina.janela(Vector3.ZERO,cor,.86)
			oficina.caixa(Vector3(0,-.65,.18),Vector3(1.1,.19,.32),"984b2c",.015)
			if not apoio_janela:
				var faces := PackedVector3Array()
				for indice in oficina.ix: faces.append(oficina.v[indice])
				apoio_janela = ConcavePolygonShape3D.new()
				apoio_janela.set_faces(faces)
			for x in [-.38,0.,.38]:
				oficina.flor(Vector3(x,-.54,.21),.25)
			modelos[cor]=oficina.malha()
		for y in ([1.65,4.35,7.] if id in [2,4,6,9] else [1.65,4.35]):
			for x in [-1.72,1.72]:
				var janela:=MeshInstance3D.new()
				janela.mesh=modelos[cor]
				janela.position=Vector3(x,y,-fundo-.044)
				janela.rotation.y=PI
				janela.visibility_range_end=110
				casa.add_child(janela)
				var corpo := StaticBody3D.new()
				var forma := CollisionShape3D.new()
				forma.shape = apoio_janela
				corpo.add_child(forma)
				janela.add_child(corpo)

# Em passagens estreitas a margem da camera empurraria o mico contra o pilar.

func _physics_process(_dt):
	if not dupla: return
	var d:=100.
	for ponto in passagens:
		d=minf(d,ponto.distance_squared_to(dupla.jogador.global_position))
	var corrida:=smoothstep(2.6,4.6,(dupla.jogador as Jogador).velocidade_plana)
	var aberto:=smoothstep(3.2,6.,sqrt(d))*(1.-.86*corrida)
	dupla.distancia_correr=1.22
	dupla.aceleracao_chao=35.
	dupla.distancia_lado=lerpf(.18,.9,aberto)
	dupla.distancia_atras=lerpf(.98,.5,aberto)
	dupla.margem_camera=lerpf(.18,1.3,aberto)
	dupla.margem_caminho=lerpf(.28,1.1,aberto)


const AZUL_CLARO = Vector3(.56,.94,1.42)
const ROSA = Vector3(1.05,.64,.67)
const CREME = Vector3(1.12,1.25,1.32)
const OCRE = Vector3(1.06,.79,.48)
const REBOCO = {
	"casa_07_000":CREME, "casa_03_001":ROSA, "casa_07_008":AZUL_CLARO,
	"casa_05_015":ROSA, "casa_07_023":CREME, "casa_08_024":AZUL_CLARO,
	"casa_05_026":OCRE, "casa_07_030":ROSA, "casa_02_029":CREME,
	"casa_08_032":OCRE
}

func _sacada(casa:Node3D,fundo:float,largura:float,varanda:bool):
	var obra:=preload("res://world/city/city_houses.gd").new()
	obra.local(Vector3(0,0,-fundo),PI)
	obra._enxaimel_fachada(2.95,2.75,largura,.025,true)
	for lado in [-1,1]:
		obra.caixa(Vector3(lado*(largura*.5-.11),1.53,.03),Vector3(.19,2.96,.14),obra.ESC,.01)
	if varanda:
		obra.caixa(Vector3(0,3,.46),Vector3(5,.16,.94),obra.P,.02)
		obra.balaustres(Vector3(-2.39,3.08,.87),Vector3(2.39,3.08,.87),.75,11,obra.P)
		for lado in [-1,1]:
			obra.balaustres(Vector3(lado*2.39,3.08,.03),Vector3(lado*2.39,3.08,.87),.75,2,obra.P)
		for x in [-2.27,0.,2.27]:
			obra.viga(Vector3(x,2.39,0),Vector3(x,2.95,.8),.13,obra.ESC)
	obra.volta()
	obra.juntar(casa,"Madeiramento",145.).create_trimesh_collision()

var navio:BarcoMaior
var tempo:=0.

func _frota(porto:Node3D):
	_rampas(porto)
	var pintura:=preload("res://world/village/painter.gd").new()
	var vela:=Shader.new()
	vela.code=preload("res://world/village/sail.gdshader").code.replace('"pigment.gdshaderinc"','"res://world/village/pigment.gdshaderinc"').replace("void vertex()", "uniform vec3 tom; void vertex()").replace("COLOR.rgb*vec3(.83,.94,1.08)", "COLOR.rgb*tom")
	var paleta:=[Vector3(.88,.96,1.15),Vector3(.62,.95,1.28),Vector3(1.06,.64,.53),Vector3(.72,1.02,.77),Vector3(1.,.86,.64)]
	for i in 7:
		var pier:Node3D=porto.get_node("pier_"+str(247+i))
		for k in 2:
			var carga:Node3D=load("res://world/painted/city/pieces/feira/"+("caixa" if k else "barril")+".scn").instantiate()
			carga.position=Vector3(.95,-.533,(-2.9 if i%2 else 1.94)+k*.86)
			carga.scale=Vector3.ONE*.86
			carga.rotation.y=.12*(i-3)
			pier.add_child(carga)
		pintura.local(Vector3(1.41,-.14,1.32),-PI/2)
		pintura.rede(Vector3.ZERO,Vector3(2.85,0,0),.74)
		pintura.volta()
		pintura.juntar(pier,"RedePescaria",75.)
		# O quinto píer permanece reservado para a chegada do barco do avô.
		if i==4: continue
		if i==2:
			navio=BarcoMaior.new()
			navio.position=pier.position+pier.basis.orthonormalized()*Vector3(-3.55,0,1.15)
			navio.position.y=0.
			navio.rotation.y=pier.rotation.y+PI
			navio.vela(.74)
			add_child(navio)
			# As caixas não cobrem a roda, as bordas do casco, os degraus e a borda da gávea.
			for parte in ["Roda", "Casco", "Conves", "Mastros"]:
				(navio.get_node(parte) as MeshInstance3D).create_trimesh_collision()
			continue
		var pesca:=preload("res://world/village/grandpa_boat.tscn").instantiate()
		var lado:float=[-1,1,0,1,0,-1,1][i]
		pesca.name="Pesca%d"%i
		pesca.position=pier.position+pier.basis.orthonormalized()*Vector3(lado*2.84,0,2.25+i*.18)
		pesca.position.y=.04
		pesca.rotation.y=pier.rotation.y+lado*PI/2
		pesca.scale=Vector3.ONE*(.89+.05*(i%3))
		pesca.fase=i*1.72
		add_child(pesca)
		pesca.apoio()
		var pano:=pintura.pintar(vela)
		pano.set_shader_parameter("tom",paleta[[0,1,0,2,0,3,4][i]])
		pesca.get_node("Casco/Velame").material_override=pano

# Completa as duas interrupções da cantaria sem cobrir a descida.
func _rampas(porto:Node3D):
	for q in [[-60.05,36.96,.57],[-60.13,51.15,.62]]:
		var trecho:=preload("res://world/painted/city/pieces/cais/cais.scn").instantiate()
		trecho.position=Vector3(q[0],1.6,q[1])
		trecho.rotation.y=-PI/2
		trecho.scale=Vector3(q[2],.875,.91)
		trecho.get_node("Pedra").position.y=.011
		porto.add_child(trecho)
