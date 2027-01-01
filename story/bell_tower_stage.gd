extends Node3D
const JOGO = preload("res://world/game.gd")
const SOM = preload("res://sounds/sounds.gd")
const MUS = preload("res://music/music.gd")
const F = preload("bell_tower_lines.gd").TEXTO
const Mapa = preload("res://world/painted/bell_tower/island.gd")
const REI = Vector3(0,0,-12.49)
const VILAO = Vector3(2.17,0,-11.72)
const BEIRA = Vector3(.65,0,-34.24)
const ROTA = {
	"fresta":Vector3(-.25,-11,1.63),"janela":Mapa.POUSO,"veredito":Mapa.POUSO,
	"prova":Vector3(0,.04,-3.18),"mae":Vector3(-.3,0,-8.51),
	"escada":Vector3(0,-1.96,7.79),"ponte":Vector3(0,0,.92),
	"cordas":Vector3(0,0,-15.49),"guardas":Vector3(0,.04,-15.49),
	"peso":Vector3(0,.04,-25.67),"sino":Vector3(1.69,.035,-27.03),
	"perdao":Vector3(0,0,-31.97),"fim":Vector3(-.58,0,-33.16)}
const ABRACAR = {&"bracoE":Vector3(.32,-.82,.47),&"bracoD":Vector3(-.32,-.82,.47),&"antebracoE":Vector3(-.45,.42,1),&"antebracoD":Vector3(.45,.42,1)}
var mapa = Mapa.new()
var ceu = preload("res://world/painted/bell_tower/sea.gd").new()
var lente = Camera3D.new()
var tela = Legenda.new()
var j = Jogador.new()
var m = Companheiro.new()
var ave = preload("res://characters/final/creature.gd").criar("gaviao")
var tatu = preload("res://characters/dreams/s-tatu.glb").instantiate()
var maos = PoseAlvo.new()
var garras = PoseAlvo.new()
var pulso = ColorRect.new()
var relogio = Node3D.new()
var rei
var otavio
var pai
var mae
var capitao
var guardas = []
var companhia = []
var livro
var sabre
var livro_com
var espada_com
var coroa
var sem_coroa
var bagagem = {}
var trecho = ""
var etapa = ""
var tempo = 0.
var ocupado = false
var fala = -1
var pad = Legenda.controle
var congelado = 0.
var recuos = 0
var alvo = Vector3.ZERO

func atores(id):
	var a
	if id in ["rei-torre","guarda-sol","otavio"]:
		a = Ator.new()
		if id=="otavio":
			a.corpo = preload("res://combat/lookout/officer.gd").new()
			a.corpo.vestir("res://combat/tower/otavio")
		else:
			a.corpo = preload("res://characters/final/actor.gd").new()
			a.corpo.preparar(id)
		a.add_child(a.corpo)
		a.name = id
	else: a = Ator.criar(id,Color("d69374"),.7)
	add_child(a)
	a.toca(&"parado")
	a.hide()
	return a

func dupla():
	j.name = "Menino"
	j.add_child(JOGO._capsula(.24,1.2))
	j.add_to_group(&"jogador")
	j.velocidade_andar = 2.6
	j.velocidade_correr = 5.6
	j.velocidade_salto = 8.2
	j.gravidade = 22.
	j.floor_snap_length = .22
	j.nivel_agua = 0
	j.altura_peito = .8
	JOGO.veste(j,"res://characters/menino.glb",Color(.87,.55,.4),.65,1.39)
	add_child(j)
	j.referencia_camera = lente
	var e = preload("res://player/equipment/equipment.gd").new()
	j.add_child(e)
	for item in [&"mochila",&"faixa"]: e.vestir(j.corpo,item)
	j.corpo.esqueleto.add_child(maos)
	add_child(relogio)
	relogio.hide()
	# A Palma do navio mantém a base vertical. Na torre o relógio descansa sobre os dedos.
	var caixa = preload("res://world/painted/ship/relogio-tempo.scn").instantiate()
	caixa.rotation.x = -1.30
	caixa.position = Vector3(0,.015,.043)
	relogio.add_child(caixa)
	var palma = preload("res://story/ship.gd").Palma.new()
	palma.relogio = relogio
	j.corpo.esqueleto.add_child(palma)
	m.name = "Caju"
	m.add_child(JOGO._capsula(.16,.6))
	m.jogador = j
	m.encaixe_costas = JOGO._encaixe(j.corpo,&"peito",Vector3(0,.63,.19))
	m.altura_quadril = .22
	m.velocidade_andar = 2.6
	m.velocidade_correr = 6.4
	m.distancia_correr = 1.5
	m.velocidade_salto = 7.6
	m.gravidade = 22.
	m.distancia_lado = .87
	m.distancia_atras = .36
	m.margem_camera = .45
	JOGO.veste(m,"res://characters/mico.glb",Color(.42,.28,.27),.21,.45)
	add_child(m)
	m.camera = lente
	m.corpo.esqueleto.add_child(garras)
	Dupla.garantir_acoes()
	Dupla._criar_acao(&"sino_tempo",.2,[Dupla._tecla(KEY_L),Dupla._botao_controle(JOY_BUTTON_Y)])
	ceu.menino = j

func construir():
	# Oceano aberto, longe do relevo da praia usado pelo shader das ilhas.
	position = Vector3(360,32,0)
	add_child(ceu)
	add_child(lente)
	lente.near = .036
	lente.far = 3200.
	lente.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	lente.make_current()
	add_child(mapa)
	mapa.montar()
	add_child(tela)
	tela.fala.add_theme_font_size_override("font_size",34)
	pulso.color = Color("7eefff")
	pulso.position = Vector2(90,85)
	pulso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pulso.hide()
	tela.add_child(pulso)
	dupla()
	for n in [ave,tatu]:
		add_child(n)
		n.hide()
	rei = atores("rei-torre")
	otavio = atores("otavio")
	pai = atores("pai")
	mae = atores("mae")
	capitao = atores("capitao")
	for i in 2:
		guardas.append(atores("guarda-sol"))
		companhia.append(atores("soldado"))
	livro = mapa.peca("livro-contas",Vector3.ZERO,.74,0,self)
	garras.modification_processed.connect(segurar_caju)
	var lacre = mapa.peca("lacre",Vector3(.048,.273,.036),1.25,0,livro)
	lacre.rotation.x = -PI/2
	coroa = mapa.peca("coroa",BEIRA,1.14,0,self)
	coroa.hide()
	sem_coroa = cabelo()
	for a in [rei,mae,otavio]:
		a.pose.modification_processed.connect(segurar.bind(a))
	sabre = mapa.peca("sabre",Vector3.ZERO,1.16,0,self)
	parar()

func _input(e):
	pad = Legenda.dispositivo(e)
	if etapa in ["cordas","guardas"] and not ocupado: tela.pausar_relogio(e)

func pedir(texto):
	if pad:
		texto = texto.replace("E   ","X   ").replace("Q   ","LB   ").replace("L   ","Y   ").replace("T   ","RB   ").replace("W   ","↑   ").replace("A / D","← / →")
	tela.objetivo(texto)

func anim(n,nome):
	n.find_children("*","AnimationPlayer",true,false)[0].play(nome,.14)

func plano(de,para,graus=49.):
	lente.fov = graus
	lente.look_at_from_position(to_global(de),to_global(para))

func frente(n,p):
	var d = p-n.position
	n.corpo.rotation.y = atan2(-d.x,-d.z)
	n.angulo_frente = n.corpo.rotation.y

func parar():
	if m.estado==Companheiro.Estado.NAS_COSTAS: m._descer_das_costas(true)
	j.set_physics_process(false)
	m.set_physics_process(false)
	j.velocity = Vector3.ZERO
	m.velocity = Vector3.ZERO
	m.velocidade_plana = 0.
	j._definir_estado(Jogador.Estado.PARADO)
	m._definir_estado(Companheiro.Estado.PARADO)

func andar(dupla_junta=true):
	j.set_physics_process(true)
	m.set_physics_process(dupla_junta)

func travar():
	ocupado = true
	parar()
	pedir("")

func mudar(nome):
	etapa = nome
	tempo = 0.
	ocupado = false
	pedir("")

func mostrar(a,p,q):
	a.de_pe(p,q)
	a.show()

func situar(nome):
	mapa.ativo(nome)
	for a in [rei,pai,mae,capitao,otavio,livro,sabre]+guardas+companhia: a.hide()
	livro_com = null
	espada_com = null
	var interior = nome=="Salao"
	ceu.sol.rotation_degrees = Vector3(-52,32,0) if interior else Vector3(-31,-57,0)
	ceu.sol.light_energy = .95 if interior else 1.17
	ceu.ambiente.ambient_light_energy = .32 if interior else .41
	ceu.ambiente.fog_density = .009 if interior else .0062
	ceu.ambiente.fog_light_color = Color("705378" if interior else "f1b8a0")
	ceu.nuvens.set_shader_parameter("hora",.93 if nome=="Torre" else .72)
	match nome:
		"Fresta":
			SOM.lugar("vento_alto","mar_aberto")
			MUS.tocar("12-Pela-Janela_loop")
		"Salao":
			SOM.lugar("torre")
			MUS.tocar("21-Passos-Sob-as-Vigas_loop")
			mostrar(rei,REI,Vector3(-1.89,0,-10))
			mostrar(otavio,VILAO,REI)
			mostrar(pai,Vector3(-2.01,0,-10.92),REI)
			for i in 2:
				mostrar(companhia[i],Vector3(-3.2+i*6.46,0,-10.5),Vector3.ZERO)
			mapa.emblema.hide()
		"Torre":
			SOM.lugar("vento_alto","mar_aberto")
			MUS.tocar("15-A-Escada-Partida_loop")
			mostrar(otavio,Vector3(0,0,-14.53),Vector3.ZERO)
			livro_com = otavio
			livro.show()
			otavio.posar({&"bracoE":Vector3(.46,-.95,.23),&"antebracoE":Vector3(-.23,-.32,1.),&"maoE":Vector3(-.38,.05,1.)})
			for i in 2:
				mostrar(guardas[i],Vector3(i*2.-1.,0,-20.-i*2.35),Vector3.ZERO)
				guardas[i].toca(&"andar")

func na_mao(a,lado):
	var e = a.corpo.esqueleto
	return to_local(e.to_global(e.get_bone_global_pose(OssosBussola.id(e,"mao"+lado)).origin))

# A coroa original faz parte da pele. A segunda malha conserva o rig,
# arredonda as pontas no alto da cabeça e amostra o cabelo da nuca.
func cabelo():
	var fonte = otavio.corpo._visual.mesh
	var arr = fonte.surface_get_arrays(0)
	var posicoes = arr[Mesh.ARRAY_VERTEX]
	var uv = arr[Mesh.ARRAY_TEX_UV]
	var perto = INF
	var cabelo_uv = Vector2.ZERO
	for i in posicoes.size():
		var d = posicoes[i].distance_to(Vector3(0,1.689,-.141))
		if d<perto:
			perto = d
			cabelo_uv = uv[i]
	for i in posicoes.size():
		var v = posicoes[i]
		if v.y<1.726: continue
		var alto = smoothstep(1.726,1.86,v.y)
		v.x = clampf(v.x,-.104,.104)*(1.-.41*alto)
		v.z = clampf(v.z,-.124,.097)*(1.-.46*alto)
		v.y = minf(1.786-.036*pow(v.x/.103,2.),1.726+(v.y-1.726)*.61)
		uv[i] = cabelo_uv
		posicoes[i] = v
	arr[Mesh.ARRAY_VERTEX] = posicoes
	arr[Mesh.ARRAY_TEX_UV] = uv
	var cabelo_mesh = ArrayMesh.new()
	cabelo_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
	cabelo_mesh.surface_set_material(0,fonte.surface_get_material(0))
	return cabelo_mesh

# Na notificação do modificador as mãos estão na pose do quadro atual.
# Depois da renderização o esqueleto restaura as poses de descanso.
func segurar(a):
	if livro_com==a:
		var p = na_mao(a,"E")-a.basis.z*.051
		if a==mae: p = (na_mao(a,"D")+p)*.5-a.basis.z*.018-Vector3.UP*.11
		else: p += a.basis.x*.039-a.basis.z*.022-Vector3.UP*.017
		livro.position = p
		livro.rotation.y = a.rotation.y+PI
	if espada_com==a:
		var dir = (Vector3.UP*cos(angulo_espada)-a.basis.z*sin(angulo_espada)).normalized()
		sabre.quaternion = Quaternion(Vector3.UP,dir)
		if a==rei:
			empunhar_sabre(dir)
		else:
			sabre.position = na_mao(a,"D")-dir*.12-a.basis.z*.042

# O rei tem a mão inteira ligada a maoD. Fechar os dedos uma vez na cópia
# desta cena. Na palma, X vai até as pontas, Y acompanha o cabo e Z aponta para o dorso.
const PALMA_REI = Basis(Vector3(-.427,-.752,.503),Vector3(.597,.184,.781),Vector3(-.679,.634,.370))
const CABO_REI = Vector3(.065,-.16,-.072)

func fechar_mao_rei():
	var traje = rei.corpo._visual
	var dados = traje.mesh.surface_get_arrays(0)
	var pontos: PackedVector3Array = dados[Mesh.ARRAY_VERTEX]
	var normais: PackedVector3Array = dados[Mesh.ARRAY_NORMAL]
	var ossos: PackedInt32Array = dados[Mesh.ARRAY_BONES]
	var pulso = rei.corpo._movimento.repouso.maoD
	var pele = traje.skin
	var vinculo = 0
	while vinculo<pele.get_bind_count() and pele.get_bind_name(vinculo)!=&"maoD": vinculo += 1
	for i in pontos.size():
		if ossos[i*4]!=vinculo: continue
		var q = PALMA_REI.transposed()*(pontos[i]-pulso)
		var giro = Basis.IDENTITY
		if q.y>.058: # polegar por cima do indicador
			var apoio = Vector3(.048,.05,-.042)
			giro = Basis(Vector3.RIGHT,-1.23*smoothstep(.058,.093,q.y))
			q = apoio+giro*(q-apoio)
		elif q.x>CABO_REI.x: # os outros quatro dedos contornam o cabo
			giro = Basis(Vector3.UP,(q.x-CABO_REI.x)/.047)
			q = Vector3(CABO_REI.x,q.y,CABO_REI.z)+giro*Vector3(0,0,.048+(q.z+.036)*.8)
		else: continue
		pontos[i] = pulso+PALMA_REI*q
		normais[i] = PALMA_REI*giro*PALMA_REI.transposed()*normais[i]
	dados[Mesh.ARRAY_VERTEX] = pontos
	dados[Mesh.ARRAY_NORMAL] = normais
	var punho = ArrayMesh.new()
	punho.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,dados)
	punho.surface_set_material(0,traje.mesh.surface_get_material(0))
	traje.mesh = punho

func empunhar_sabre(dir):
	var e = rei.corpo.esqueleto
	var osso = e.find_bone("maoD")
	var mao = e.get_bone_global_pose(osso)
	var torcao = lerpf(.62,2.25,smoothstep(.34,3.03,angulo_espada))
	var frente = (-rei.basis.x).cross(dir).rotated(dir,-torcao)
	var apoio = Basis(frente,dir,frente.cross(dir))
	mao.basis = e.global_basis.inverse()*global_basis*apoio*PALMA_REI.transposed()
	e.set_bone_global_pose(osso,mao)
	sabre.position = to_local(e.to_global(mao.origin))+apoio*CABO_REI

func acessorios():
	pulso.visible = congelado>0 and etapa in ["guardas","cordas"] and not ocupado
	pulso.size = Vector2(92*congelado,4.)

func segurar_caju():
	if livro_com!=m: return
	# Os pulsos sobem e descem com a animação do salto.
	livro.rotation.y = m.corpo.rotation.y-PI
	var centro = (na_mao(m,"E")+na_mao(m,"D"))*.5
	livro.position = centro+livro.basis.z.normalized()*.075-Vector3.UP*.151

var angulo_espada = .77

func espera(t):
	await get_tree().create_timer(t,false,true).timeout

func diz(i,seg=2.3):
	fala = i
	if i<0: tela.diz("","")
	else:
		var texto = F[i].split("|")
		tela.diz(texto[0],texto[1])
		var pessoa = {"Menino":j,"Mico":m,"Mamãe":mae,"Papai":pai,"Rei Otávio":otavio,"Rei Valdemar":rei}[texto[0]]
		if pessoa.corpo.cara: pessoa.corpo.cara.falar(texto[1],seg)

func falar(i,seg):
	diz(i,seg)
	await espera(seg)
	diz(-1)

func deslizar(n,p,seg,altura=0.):
	var de = n.position
	var t = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_method(func(u): n.position=de.lerp(p,u)+Vector3.UP*sin(PI*u)*altura,0.,1.,seg)
	return t

func saltar(p,seg,h):
	frente(m,p)
	m._definir_estado(Companheiro.Estado.PULANDO)
	await deslizar(m,p,seg,h).finished
	m._definir_estado(Companheiro.Estado.PARADO)

func _exit_tree():
	MUS.fala = false
