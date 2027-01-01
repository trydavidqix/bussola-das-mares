extends Node3D
## A história dirige as tomadas e observa a arena. A arena é dona de todos os comandos da luta.
signal zarpou(bagagem: Dictionary)
const Trilha = preload("res://music/music.gd")
const ILHA = "res://story/dream_island.gd"
const Falas = preload("res://world/painted/ship/lines.gd")
const Luta = preload("res://combat/ship/ship_fight.tscn")
const TRECHOS = ["avistar","mar","escada","conves","mesa","cabine","relogio","galeria","corredor","cofre","tesouro","ouro","ocaso","nevoa","saida","luta","perda","fim","praia"]
const ROTA = {
	"escada":[Vector3(5,0,-5),"Suba a escada de corda"],
	"conves":[Vector3(1.59,0,-.8),"Entre pela porta à esquerda do sino"],
	"mesa":[Vector3(2.29,0,2.1),"Abra a cabine do capitão"],
	"cabine":[Vector3(-.2,0,.25),"Anote o rumo no mapa"],
	"relogio":[Vector3(.36,0,.25),"Examine o relógio de bolso"],
	"galeria":[Vector3(2.29,0,2.1),"Siga para o corredor"],
	"corredor":[Vector3(0,0,-1),"Acenda a lanterna"],
	"cofre":[Vector3(-1.28,0,.28),"Abra a porta lateral"],
	"tesouro":[Vector3(0,0,-.12),"Pegue um punhado de moedas"],
	"ouro":[Vector3(2.29,0,2.1),"Volte ao corredor"],
	"ocaso":[Vector3(0,0,2.),"Olhe pela escotilha"],
	"saida":[Vector3(0,0,-3.3),"Corra para o convés"]
}
const COM_LANTERNA = ["cofre","ocaso","nevoa","saida"]
const CAIS = Vector3(7.46,-3.65,-5.4)
const TEMPOS = {"avistar":8.,"chegar":5.5,"subir":5.2,"mesa":10.,"mapa":5.6,"relogio":12.,"ouro":9.6,"luz":2.4,"ocaso":10.,"nevoa":14.,"perda":4.4,"fim":12.}
class Costado extends Node3D:
	var ornamentos := []
class Palma extends SkeletonModifier3D:
	var relogio: Node3D
	func _process_modification_with_delta(_dt):
		if not relogio.visible: return
		var e := get_skeleton()
		# Na pose de descanso, +X aponta para os dedos e -Y sai da palma.
		var dedos := Vector3(.42,.12,1.).normalized()
		var baixo := Vector3.DOWN.slide(dedos).normalized()
		var base := Basis(dedos,baixo,dedos.cross(baixo))
		OssosBussola.orientar(e,"E",base)
		OssosBussola.fechar(e,"E",Vector3(22,25,14),[Vector3(20,-12,22),Vector3(18,3,18),Vector3(4,8,7)])
		var pulso := e.get_bone_global_pose(OssosBussola.id(e,"maoE")).origin
		var apoio := pulso+dedos*.062-baixo*.026
		relogio.global_transform=e.global_transform*Transform3D(Basis(base.z,-baixo,dedos),apoio)

var palma := Palma.new()
var mundo := Node3D.new()
var casco := Costado.new()
var conves := preload("res://combat/ship/deck.gd").new()
var salas := preload("res://world/painted/ship/rooms.gd").new()
var mare := preload("res://combat/ship/tide.gd").new()
var barco := BarcoMaior.new()
var j := Ator.criar("menino",Color(.87,.55,.4),.65)
var m := Ator.criar("mico",Color(.42,.28,.27),.21)
var cam := Camera3D.new()
var tela := Legenda.new()
var guia := Label.new()
var lampiao := Lanterna.new()
var lanterna_mao: Node3D
var escalada := []
var nevoa := ShaderMaterial.new()
var fantasmas := []
var sacos := []
var arena
var preparada
var etapa := ""
var sala := ""
var cena := ""
var t := 0.
var tempo := 0.
var linha := -1
var bagagem := {}
var pad := false
var mico := false
var pedidos := {}
var agir := false
var acender := false
var porta: Node3D
var proximo := ""
var volta := false
var passando := false
var fala_luta := ""
var recado := 0.
var fuga := false
var moedas := []
var mostrar_relogio := false
var perfil := "user://viagem.cfg"

static func abrir(arvore: SceneTree, onde := "avistar", carga := {}, arquivo := "user://viagem.cfg"):
	var h = new()
	h.name = "NavioFantasma"
	h.perfil = arquivo
	h.etapa = onde
	h.bagagem = {"rumo":false,"relogio":false,"ouro":0,"mantimentos":5,"sacos":5,"espada":true,"mochila":true,"lanterna":true,"medalhao":true}
	h.bagagem.merge(carga,true)
	var antes := arvore.current_scene
	if antes:
		arvore.root.remove_child(antes)
		antes.queue_free()
	arvore.root.add_child(h)
	arvore.current_scene = h
	h.zarpou.connect(h._abrir_ilha,CONNECT_DEFERRED|CONNECT_ONE_SHOT)
	return h

static func continuar(arvore: SceneTree, e: Dictionary, arquivo: String):
	if e.navio=="praia" and load(ILHA).continuar(arvore): return
	abrir(arvore,e.navio,e.bagagem,arquivo)

func guardar():
	var n := TRECHOS.find(etapa)
	bagagem.rumo = n>=TRECHOS.find("relogio")
	bagagem.relogio = n>=TRECHOS.find("galeria")
	bagagem.ouro = 26 if n>=TRECHOS.find("ouro") and n<TRECHOS.find("perda") else 0
	bagagem.mantimentos = 0 if n>=TRECHOS.find("perda") else 5
	bagagem.sacos = bagagem.mantimentos
	# O menu aceita o marco da baleia. O capítulo acrescenta sua continuação.
	var cfg := ConfigFile.new()
	cfg.set_value("viagem","versao",Viagem.VERSAO)
	cfg.set_value("viagem","estado",{"passo":&"cidade","trecho":"calma","hora":0.,"navio":etapa,"bagagem":bagagem})
	if get_tree().has_meta("campanha"):
		get_tree().get_meta("campanha").call(cfg.get_value("viagem","estado"))
		return
	if cfg.save(perfil+".novo")!=OK or DirAccess.rename_absolute(ProjectSettings.globalize_path(perfil+".novo"),ProjectSettings.globalize_path(perfil))!=OK:
		push_warning("Falha ao guardar a viagem no navio.")


func _abrir_ilha(b: Dictionary):
	var ilha = load(ILHA).abrir(b,get_tree())
	ilha.pad = pad

func _ready():
	preload("res://player/input_actions.gd").garantir_acoes()
	Dupla.garantir_acoes()
	if TRECHOS.find(etapa)<=TRECHOS.find("luta"):
		preparada=Luta.instantiate()
		add_child(preparada)
		preparada.luta.preparar_materiais(self,preparada.objetos,preparada._fumaca)
		remove_child(preparada)
	add_child(mundo)
	mundo.add_child(mare)
	mare.position.y=-3.65
	mundo.add_child(casco)
	conves.montar(casco)
	mundo.add_child(barco)
	barco.position=CAIS
	barco.vela(.18)
	for i in 5:
		var s = preload("res://world/kit/pieces/saco.glb").instantiate()
		barco.add_child(s)
		s.scale=Vector3.ONE*.52
		s.position=barco.get_node("carga%d"%i).position
		sacos.append(s)
	salas.preparar(mundo)
	mundo.add_child(cam)
	cam.near=.023
	cam.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	cam.make_current()
	for a in [j,m]:
		mundo.add_child(a)
		escalada.append(preload("res://characters/climbing.gd").new(a.corpo.esqueleto,a.anim))
		a.corpo.material.set_shader_parameter("rebote",.44)
		_sombra(a)
	var roupas := preload("res://player/equipment/equipment.gd").new()
	j.add_child(roupas)
	roupas.vestir(j.corpo,&"mochila")
	lanterna_mao=OssosBussola.suporte(j.corpo.esqueleto,"D")
	j.corpo.esqueleto.add_child(palma)
	palma.relogio=salas.relogio
	palma.active=false
	lampiao.alcance_luz=4.6
	lampiao.nivel_agua=-300.
	lampiao.acesa=etapa in COM_LANTERNA
	mundo.add_child(lampiao)
	lampiao._suporte_mesh.hide()
	lampiao.hide()
	_neblina()
	add_child(tela)
	tela.add_child(guia)
	guia.add_theme_font_size_override("font_size",28)
	guia.add_theme_constant_override("outline_size",6)
	guia.modulate=Color("ffe7a4")
	tela.preto.color.a=1.
	tela.escurece(0.,.45)
	Dupla._criar_acao(&"navio_luz",.2,[Dupla._tecla(KEY_L),Dupla._botao_controle(JOY_BUTTON_Y)])
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	_entrar(etapa,true)

func _neblina():
	nevoa.shader=preload("res://combat/ship/haze.gdshader")
	nevoa.set_shader_parameter("ruido",preload("res://world/painted/uNoiseTex.res"))
	for lugar in [casco,salas.salas.corredor]:
		for i in (27 if lugar==casco else 9):
			var vapor := MeshInstance3D.new()
			vapor.mesh=QuadMesh.new()
			vapor.mesh.size=Vector2(4.35,1.24)
			vapor.material_override=nevoa
			vapor.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			lugar.add_child(vapor)
			vapor.position=Vector3((4.6 if lugar==casco else 1.5)*(-1 if i%2 else 1),.13,-fmod(i*2.83,11.8) if lugar==casco else .4-i*.45)
	for i in 3:
		var f = preload("res://combat/ship/pirate.gd").new()
		salas.salas.corredor.add_child(f)
		f.criar(["capitao","pirata","vigia"][i],"capitao" if i==0 else "cutelo",j.corpo.esqueleto,preload("res://combat/ship/spectre.gdshader"))
		f.hide()
		fantasmas.append(f)

func _luz(noite: float):
	mare.alto.set_shader_parameter("hora",lerpf(1.,2.,noite))
	mare.sol.light_color=Color("ffd599").lerp(Color("91baff"),noite)
	mare.sol.light_energy=lerpf(1.19,.49,noite)
	mare.ambiente.ambient_light_energy=lerpf(.72,.4,noite)
	mare.ambiente.ambient_light_color=Color("f7dfd7").lerp(Color("91b5fa"),noite)
	mare.ambiente.fog_light_color=Color("eac2a4").lerp(Color("284477"),noite)
	salas.sol.material_override.set_shader_parameter("noite",noite)

func _entrar(id: String, retoma := false):
	etapa=id
	guardar()
	var anterior := sala
	sala=""
	match id:
		"mesa": sala="mesa"
		"cabine","relogio","galeria": sala="cabine"
		"cofre","corredor","ocaso","nevoa","saida": sala="corredor"
		"tesouro","ouro": sala="tesouro"
	for k in salas.salas: salas.salas[k].visible=k==sala
	casco.visible=sala==""
	barco.visible=casco.visible
	for s in sacos: s.visible=bagagem.sacos>0
	salas.relogio.visible=not bagagem.relogio
	_luz(1. if id in ["nevoa","saida","luta","fim","perda","praia"] else (.6 if id in ["ouro","ocaso"] else 0.))
	# A arena limpa o som ao sair. Retomar o mar sem mover o barco.
	if retoma or sala!=anterior or id=="perda":
		SomDaCena.lugar("mar_aberto" if sala=="" else "lareira")
		Trilha.tocar("24-Aguas-de-Fora_loop" if sala=="" else "11-O-Livro-e-a-Agulha_loop")
	if retoma or sala!=anterior:
		_colocar(Vector3(0,0,-2.62),Vector3.FORWARD*-1)
		if id=="ocaso": _colocar(Vector3(-.91,0,.25),Vector3.BACK)
		if id in ["nevoa","saida"]: _colocar(Vector3(0,0,1.4),Vector3.FORWARD)
		if id in ["conves","subir"]: _colocar(Vector3(3.92,0,-5),Vector3.LEFT)
		if id in ["avistar","mar"]: barco.position=CAIS+Vector3(3,0,30)
		if id=="escada": barco.position=CAIS
		if id in ["perda","fim"]: barco.position=CAIS+Vector3.FORWARD*12.
	_lanterna(id in COM_LANTERNA)
	if id in ["avistar","mesa","nevoa","perda","fim"]: _filmar(id)
	if id=="perda" and not retoma: t=2.27
	if id=="tesouro": _filmar("ouro")
	if id=="luta": _combater()
	if id=="praia": _ilha.call_deferred()

func _colocar(p: Vector3, dir: Vector3):
	mico=false
	j.de_pe(p,p+dir)
	var q := p+Vector3(.69,0,.19)
	m.de_pe(q,q+dir)
	for a in [j,m]:
		a.get_node("Sombra").show()
		a.anim.speed_scale=1.
		a.toca("parado",1.,0.)
		a.reset_physics_interpolation()

func _lanterna(sim: bool):
	lampiao.visible=sim
	if sim:
		j.pose.objeto="lanterna"
		j.posar(preload("res://story/lighthouse.gd").SOB)
		lampiao.acender()
	else:
		j.pose.objeto=""
		j.pose.peso=0.
		lampiao.apagar()

func _process(_dt):
	if lampiao.visible:
		lampiao.global_position=lanterna_mao.global_position-Vector3.UP*.004
		lampiao.global_basis=j.corpo.esqueleto.global_basis.orthonormalized()

func _input(e):
	if etapa!="luta" and not passando and cena=="":
		for acao in ["agir","trocar","navio_luz"]:
			if e.is_action_pressed(acao): pedidos[acao]=true
	if e is InputEventKey and e.pressed: pad=false
	if e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value)>.2): pad=true

func _filmar(nome: String):
	cena=nome
	linha=-1
	t=0.
	guia.hide()
	tela.objetivo("")
	for a in [j,m]: a.toca("parado")
	if nome=="nevoa": _colocar(Vector3(0,0,1.43),Vector3.FORWARD)
	if nome=="relogio":
		_colocar(Vector3(.29,0,.24),Vector3.BACK)
		m.de_pe(Vector3(1.42,0,.33),j.position)
	if nome=="fim": _mao()
	if nome=="ocaso": _colocar(Vector3(.23,0,1.64),Vector3.BACK)
	if nome=="luz":
		_colocar(Vector3(.15,0,-.04),Vector3.BACK)
		m.de_pe(Vector3(-.67,0,-.27),Vector3(0,0,.62))
		m.posar(preload("res://story/morning.gd").TRABALHA)
		var pegar := create_tween()
		pegar.tween_interval(.54)
		pegar.tween_callback(_encher)

func _encher():
	var bolsa := j.corpo.esqueleto
	var luva := OssosBussola.suporte(bolsa,"D")
	for i in 12:
		var moeda := MeshInstance3D.new()
		moeda.mesh=CylinderMesh.new()
		moeda.mesh.height=.009
		moeda.mesh.top_radius=.035
		moeda.mesh.bottom_radius=.035
		var material := StandardMaterial3D.new()
		material.albedo_color=Color("fcb532")
		material.metallic=.67
		moeda.material_override=material
		mundo.add_child(moeda)
		moeda.position=Vector3(.1*sin(i),.46,.57+.06*cos(i))
		var coleta := create_tween()
		coleta.tween_interval(i*.056)
		coleta.tween_property(moeda,"position",luva.global_position,.25)
		coleta.tween_property(moeda,"position",j.position+Vector3(0,1.08,-.24),.32).set_trans(Tween.TRANS_SINE)
		coleta.tween_callback(moeda.queue_free)

func _mao():
	var r := salas.relogio
	if r.get_parent()!=mundo: r.reparent(mundo,false)
	palma.active=true
	r.show()
	salas.tampa.rotation.x=1.98
	j.posar({&"bracoE":Vector3(.4,-.92,.56),&"antebracoE":Vector3(-.04,.26,1.)})
	j.pose.cabeca=Vector3(.28,0,0)

func _plano(de: Vector3, para: Vector3, fov := 53.):
	cam.fov=fov
	cam.look_at_from_position(de,para)

func _fala(chave: String, parte: float, dur: float):
	var falas: Array = Falas.LINHAS[chave]
	var i := mini(falas.size()-1,int(parte*falas.size()))
	if linha==i: return
	linha=i
	var fala = falas[i]
	tela.diz(fala[0],fala[1])
	if etapa!="luta" and fala[0]!="Capitão":
		var a := m if fala[0]=="Mico" else j
		if a.corpo.cara: a.corpo.cara.falar(fala[1],dur/falas.size())

func _cinema(dt):
	t+=dt
	var dur: float=TEMPOS.get(cena,3.)
	var u := minf(1.,t/dur)
	var k := smoothstep(0.,1.,u)
	if cena!="escala": _fala(cena,u,dur)
	match cena:
		"avistar":
			barco.position.z=CAIS.z+30.-k*5.
			_plano(Vector3(27.-k*5.,5.+k,34.-k*6.),Vector3(2.,2.,6.),55.)
		"chegar": _plano(Vector3(15.-2.*k,1.,6.),Vector3(4.,.25,-5.))
		"escala":
			for i in 2:
				var a: Ator=[j,m][i]
				var v := clampf((u-i*.27)/.73,0.,1.)
				var p := Vector3(5.31-i*.15,-2.62+v*2.85,-5.24+i*.51)
				p.x-=smoothstep(.77,1.,v)*(1.43+i*.44)
				p.y-=.23*smoothstep(.86,1.,v)
				a.de_pe(p,p+Vector3.LEFT)
				a.get_node("Sombra").hide()
				if v<.998: escalada[i].tocar(a.anim,"escalar",Vector2(0,1.32),dt)
				else:
					a.anim.speed_scale=1.
					a.toca("parado")
			_plano(Vector3(8.7,1.+k*1.6,-2.),Vector3(5.,-1.6+k*2.2,-5.))
		"subir": _plano(Vector3(4.5-k,2.1,-8.7),Vector3(2.,1.,-3.1),62.)
		"mesa": _plano(Vector3(-2.21+k,1.75,-1.7+k*.82),Vector3(0,.82,.62),49.)
		"mapa":
			var p := salas.ESCRIVANINHA+Vector3(-.2,.743,-.086)
			_plano(p+Vector3(-.1+.13*k,.75-k*.12,-.21),p,46.)
		"relogio":
			var p := salas.relogio.global_position
			salas.tampa.rotation.x=1.98*smoothstep(.13,.41,k)
			if u>.72 and not mostrar_relogio:
				mostrar_relogio=true
				_mao()
			if mostrar_relogio: _plano(j.position+Vector3(-.53,1.44,.68),j.position+Vector3(.07,.88,.17),61.)
			else: _plano(p+Vector3(.058,.213,-.206)*(1.2-.2*k),p+Vector3(0,.026,.008),44.)
		"ouro": _plano(Vector3(-1.5+k*1.8,1.5,-1.71),Vector3(-.31,.39,.69),49.)
		"luz":
			j.posar({&"coluna":Vector3(0,.65,.6),&"bracoD":Vector3(-.2,-.8,.5),&"antebracoD":Vector3(.2,-.3,1.)})
			_luz(.6*k)
			_plano(Vector3(-1.62,1.14,-1.68),Vector3(-.27,.62,.27))
		"ocaso":
			_luz(.6+.4*k)
			_plano(Vector3(-.64+.62*k,1.54,1.21+.53*k),Vector3(0,1.61,2.78),53.)
		"nevoa":
			_tripulacao(k,dt)
			_plano(Vector3(.79-k*.22,1.36,2.47),Vector3(0,1.03,-1.34),61.-k*10.)
		"perda","fim":
			barco.position.z-=dt*2.6
			barco.vela(.86)
			if cena=="perda": _plano(barco.position+Vector3(5,4,8),barco.position+Vector3.UP*2.)
			else:
				salas.ponteiro.rotation.y=-tempo*1.4
				_plano(barco.position+Vector3(-1.59+.14*k,3.13,2.93),barco.position+Vector3(-.39,2.38,3.53),59.)
	if u<1.: return
	var fim := cena
	cena=""
	tela.diz("","")
	match fim:
		"avistar": _entrar("mar")
		"chegar": _entrar("escada")
		"escala":
			_colocar(Vector3(3.92,0,-5),Vector3.LEFT)
			_entrar("conves")
			_filmar("subir")
		"mapa": _entrar("relogio")
		"relogio":
			j.pose.cabeca=Vector3.ZERO
			j.solta()
			_entrar("galeria")
		"luz":
			m.solta()
			_entrar("ouro")
		"ocaso": _entrar("nevoa")
		"nevoa": _entrar("saida")
		"perda": _entrar("fim")
		"fim": _ilha()

func _tripulacao(k,dt):
	for i in 3:
		var f = fantasmas[i]
		var s := -1. if i==1 else 1.
		var v := smoothstep(.08+i*.1,.5+i*.14,k)
		f.show()
		f.position=Vector3(s*lerpf(2.15,0. if i==0 else 1.16,v),0,-2.3+v*(1.71 if i==0 else .77))
		f.rotation.y=-s*.32 if i else 0.
		f.pose("parado",fmod(tempo,2.),dt)
		f.pintar(v,0.)

func _andar(a: Ator, delta: Vector3):
	if delta.length_squared()<.000001:
		if a.anim.current_animation!="parado": a.toca("parado",1.,.15)
		return
	var q := a.position+delta
	var l := 1.52 if sala=="corredor" else 3.17
	q.x=clampf(q.x,-l,l)
	q.z=clampf(q.z,-3.65,2.36)
	if sala=="":
		q.z=clampf(a.position.z+delta.z,-10.,-.58)
		q.x=clampf(a.position.x+delta.x,-conves.largura(q.z)+.59,conves.largura(q.z)-.59)
		if absf(q.x)>3.46: q.z=minf(q.z,-1.32)
	elif sala!="corredor":
		var rect: Rect2={"mesa":Rect2(-1.23,-1.,2.46,3.22),"cabine":Rect2(-1.07,.38,2.14,2.),"tesouro":Rect2(-1.49,.02,2.99,2.35)}[sala]
		if rect.has_point(Vector2(q.x,q.z)):
			if a.position.z<=rect.position.y or a.position.z>=rect.end.y: q.z=a.position.z
			else: q.x=a.position.x
		if not salas.livre(sala,q.x,q.z):
			if not rect.has_point(Vector2(q.x,a.position.z)) and salas.livre(sala,q.x,a.position.z):
				q.z=a.position.z
			elif not rect.has_point(Vector2(a.position.x,q.z)) and salas.livre(sala,a.position.x,q.z):
				q.x=a.position.x
			else: q=a.position
	a.de_pe(q,q+delta)
	if a.anim.current_animation!="andar": a.toca("andar",2.3/a.passada*a.anim.get_animation("andar").length,.14)

func _andar_dupla(dt,entrada):
	var a := m if mico else j
	var b := j if mico else m
	var dir := (cam.basis.x*entrada.x+cam.basis.z.slide(Vector3.UP).normalized()*entrada.y) as Vector3
	_andar(a,dir*dt*2.86)
	var dif := a.position-b.position
	_andar(b,dif.limit_length(maxf(0.,minf(dif.length()-.81,dt*3.23))))
	if etapa=="saida":
		_tripulacao(1.,dt)
		for f in fantasmas:
			var sumir := smoothstep(.18,1.36,1.4-a.position.z)
			f.position.x+=(-1. if f==fantasmas[1] else 1.)*sumir
			f.pintar(1.-sumir,0.)
	if etapa=="saida":
		_plano(Vector3(.42,2.3,2.64),Vector3(0,.58,minf(-.35,a.position.z-.53)),73.)
	elif sala=="":
		var centro := a.position.lerp(Vector3(1.59,0,-.6),.26)+Vector3.UP*.8
		_plano(centro+Vector3(-1.,2.71,-4.24),centro,63.)
	else:
		var foco := Vector3(a.position.x*.56,.86,clampf(a.position.z*.47,-1.18,.49))
		_plano(foco+Vector3(0,2.17,-4.26),foco,61.)
	_guia(a)

func _guia(a):
	var p: Vector3=ROTA[etapa][0]
	var perto: bool=a.position.distance_to(p)<1.36 or etapa in ["corredor","escada"]
	var botao := ("Y" if pad else "L") if etapa=="corredor" else ("X" if pad else "E")
	tela.objetivo((botao+"    " if perto else "")+ROTA[etapa][1])
	guia.visible=etapa not in ["escada","corredor"]
	guia.text=botao if perto else "◆"
	guia.reset_size()
	guia.position=cam.unproject_position(p+Vector3.UP*(1.58+.036*sin(tempo*3.)))-guia.size*.5
	guia.position=guia.position.clamp(Vector2(24,92),get_viewport().get_visible_rect().size-Vector2(72,144))
	if not perto: return
	if etapa=="corredor":
		if acender: _entrar("cofre")
		return
	if not agir: return
	match etapa:
		"escada": _filmar("escala")
		"cabine": _filmar("mapa")
		"relogio": _filmar("relogio")
		"tesouro": _filmar("luz")
		"ocaso": _filmar("ocaso")
		_:
			proximo={"conves":"mesa","mesa":"cabine","galeria":"corredor","cofre":"tesouro","ouro":"ocaso","saida":"luta"}[etapa]
			_atravessar()

func _atravessar():
	passando=true
	guia.hide()
	tela.objetivo("")
	var pai: Node3D=casco if sala=="" else salas.salas[sala]
	porta=pai.get_node_or_null("Jantar" if sala=="" else ("Ouro" if sala=="corredor" else "Passagem"))
	if etapa=="saida": porta=pai.get_node("Volta")
	if porta:
		var giro := porta.rotation.y
		var abrir := porta.create_tween()
		abrir.tween_property(porta,"rotation:y",giro+1.43,.45)
		await abrir.finished
		porta.rotation.y=giro
	await tela.escurece(1.,.19).finished
	_entrar(proximo)
	tela.escurece(0.,.26)
	passando=false

func _navegar(dt,entrada):
	if etapa=="mar" and cena=="":
		barco.position.z=clampf(barco.position.z+entrada.y*dt*6.2,CAIS.z,CAIS.z+32.)
		barco.position.x=clampf(barco.position.x+entrada.x*dt*4.8,CAIS.x,CAIS.x+12.)
		tela.objetivo("Leve o barco até a escada de corda")
		_plano(barco.position+Vector3(3.5,6.7,11.4),barco.position+Vector3(-3.7,2.4,-5.6),58.)
		if barco.position.distance_to(CAIS)<2.1: _filmar("chegar")
	elif etapa=="escada" and cena=="":
		_plano(Vector3(10.61,2.4,.51),Vector3(6.32,-1.06,-3.67))
		_guia(j)
	if cena=="chegar": barco.position=barco.position.move_toward(CAIS,dt*1.62)
	if cena=="escala": return
	for a in [j,m]:
		var p := barco.position+(Vector3(0,1.86,3.69) if a==j else Vector3(-.61,1.85,3.55))
		var dir := Vector3.RIGHT if a==m else Vector3.FORWARD
		if etapa=="fim" and a==j: dir=Vector3(-.54,0,-.78)
		a.de_pe(p,p+dir)

func _physics_process(dt):
	if passando: return
	tempo+=dt
	if etapa=="luta":
		_observar(dt)
		return
	if etapa=="praia": return
	nevoa.set_shader_parameter("tempo",tempo)
	mare.agua.set_shader_parameter("segundo",tempo)
	mare.alto.set_shader_parameter("uTime",tempo)
	agir=pedidos.erase("agir")
	acender=pedidos.erase("navio_luz")
	var entrada := Input.get_vector("mover_esquerda","mover_direita","mover_frente","mover_tras")
	if etapa in ["avistar","mar","escada","perda","fim"]: _navegar(dt,entrada)
	elif cena=="":
		if pedidos.erase("trocar"): mico=not mico
		_andar_dupla(dt,entrada)
	pedidos.clear()
	if cena!="": _cinema(dt)

func _combater():
	mundo.process_mode=PROCESS_MODE_DISABLED
	remove_child(mundo)
	arena=preparada
	preparada=null
	add_child(arena)
	arena.cam.make_current()
	arena.fuga_concluida.connect(_fugiu,CONNECT_ONE_SHOT|CONNECT_DEFERRED)
	Trilha.tocar()
	_legenda("espada",5.2)

func _legenda(chave: String, dur: float):
	fala_luta=chave
	recado=dur
	linha=-1
	t=0.

func _observar(dt):
	if arena.painel.menu.visible: return
	if arena.cercado and not volta:
		volta=true
		_legenda("barril",8.)
	elif arena.relogio>0. and fala_luta!="parar": _legenda("parar",3.42)
	elif arena.fuga>=0. and not fuga:
		fuga=true
		_legenda("saltar",2.)
	if recado>0.:
		t+=dt
		_fala(fala_luta,minf(t/recado,1.),recado)
		if t>=recado:
			recado=0.
			tela.diz("","")
			if fala_luta=="espada": _legenda("distrair",3.4)
			elif fala_luta=="barril": _legenda("salvar",1.3)
	if arena.perdas and moedas.is_empty():
		_legenda("perda",4.4)
		for i in 26:
			var moeda := MeshInstance3D.new()
			moeda.mesh=CylinderMesh.new()
			moeda.mesh.height=.012
			moeda.mesh.top_radius=.044
			moeda.mesh.bottom_radius=.044
			var ouro := StandardMaterial3D.new()
			ouro.albedo_color=Color("ffba36")
			ouro.emission_enabled=true
			ouro.emission=Color("ffb426")
			moeda.material_override=ouro
			add_child(moeda)
			moeda.position=arena.menino.position+Vector3.UP
			moedas.append(moeda)
			var voo := moeda.create_tween().set_parallel()
			voo.tween_property(moeda,"position:x",moeda.position.x-2.-sin(i),1.)
			voo.tween_property(moeda,"position:z",moeda.position.z+cos(i)*1.6,1.)
			voo.tween_property(moeda,"rotation:x",i*.86,1.)
			voo.tween_property(moeda,"position:y",-4.52,1.1+.26*sin(i)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

func _fugiu():
	var onde: Vector3=arena.barco.position
	remove_child(arena)
	arena.queue_free()
	arena=null
	for moeda in moedas: moeda.queue_free()
	moedas.clear()
	add_child(mundo)
	mundo.process_mode=PROCESS_MODE_INHERIT
	cam.make_current()
	barco.position=onde
	tela.diz("","")
	_entrar("perda")

func _ilha():
	passando=true
	await tela.escurece(1.,.51).finished
	tela.diz("","")
	tela.objetivo("Ilha dos Sonhos")
	if get_tree().has_meta("carregamento"): await get_tree().get_meta("carregamento").call(get_tree(),"Ilha dos Sonhos")
	await get_tree().process_frame
	etapa="praia"
	guardar()
	zarpou.emit(bagagem.duplicate(true))

func _exit_tree():
	if is_instance_valid(preparada): preparada.queue_free()
	if not mundo.is_inside_tree() and not mundo.get_parent(): mundo.queue_free()

func _sombra(ator):
	var mancha := GradientTexture2D.new()
	mancha.fill = GradientTexture2D.FILL_RADIAL
	mancha.fill_from = Vector2(.5,.5)
	mancha.fill_to = Vector2(1.,.5)
	mancha.gradient = Gradient.new()
	mancha.gradient.colors = PackedColorArray([Color(.04,.026,.072,.63),Color(.08,.05,.1,0.)])
	var contato := StandardMaterial3D.new()
	contato.albedo_texture = mancha
	contato.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	contato.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var sombra := MeshInstance3D.new()
	var chao := PlaneMesh.new()
	chao.size = Vector2(1.34,.9)*(.68 if ator==m else 1.)
	sombra.mesh = chao
	sombra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sombra.material_override = contato
	sombra.name="Sombra"
	ator.add_child(sombra)
	sombra.position.y=.018


