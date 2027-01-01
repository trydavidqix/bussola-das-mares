extends SceneTree

## Sem argumento é o teste curto de regressão. A prova de caminhada passa
## fatia e taxa depois de --, mantendo as mesmas sementes nas três taxas.
const Praia := preload("res://tests/beach_effects.gd")
const Sistema := preload("res://effects/ground.gd")
const Mapa := preload("res://effects/map.gd")
const Piso := preload("res://effects/floor.gd")
const SEMENTE := 28122026
const POR_FATIA := 12
const TECLAS := ["mover_direita","mover_esquerda","mover_frente","saltar","correr","rolar"]

var prova: Praia
var fx: Sistema
var menino: Jogador
var rng := RandomNumberGenerator.new()
var erros: Array[String] = []
var tentativas := 0
var amostras := 0
var por_chao := {}
var por_ator := {}
var por_acao := {}
var por_lado := [0,0]
var impressas := 0
var contatos := 0
var max_centro := 0.
var max_angulo := 0.
var max_erro := 0.
var em_voo := 0
var a_seco := 0
var min_entrada := INF
var max_entrada := -INF
var fora := 0
var desnivel := 0.
var vale := INF
var pico := -INF
var medir_peso := false
var caso := 0
var semente := 0

func _initialize() -> void:
	executar.call_deferred()

func conferir(ok: bool, motivo: String) -> void:
	tentativas += 1
	if not ok:
		if erros.size()<15: print("FALHA ",semente," | ",motivo)
		erros.append(motivo)

func _registrar(acao: StringName, tipo: StringName, _p: Vector3, _forca: float) -> void:
	var k := String(acao)+"/"+String(tipo)
	por_acao[k] = por_acao.get(k,0)+1

func _passo(ator: CharacterBody3D, i: int, lado: int, p: Vector3, frente: Vector3,
		tipo: StringName, _peso: float) -> void:
	var pequeno := ator!=menino
	var a := fx.apoios[1 if pequeno else 0]
	var apoio := a.apoio
	var perna: Dictionary = apoio.pernas[i]
	var s := apoio.get_skeleton()
	var espaco: Transform3D = apoio.espaco if "espaco" in apoio else s.global_transform
	var ponta: Vector3 = espaco*s.get_bone_global_pose(perna.d)*Vector3(perna.sola)
	var c := a.contatos[i]
	var marca: Dictionary = c.marca
	contatos += 1
	por_ator[ator.name] = por_ator.get(ator.name,0)+1
	por_chao[tipo] = por_chao.get(tipo,0)+1
	por_lado[i%2] += 1
	conferir(ator.is_on_floor() and ator.collision_mask!=0 and perna.ativo,"apoio no ar")
	conferir(lado==1-(i%2)*2,"índice da perna trocado")
	conferir(p.distance_to(perna.p)<.0001,"posição não corresponde ao contato")
	if tipo in [Piso.PEDRA,Piso.MADEIRA,Piso.AGUA]:
		conferir(marca.is_empty(),"pegada proibida sobre "+tipo)
		return
	conferir(not marca.is_empty(),"apoio sem pegada em "+tipo)
	if marca.is_empty(): return
	impressas += 1
	conferir(marca.lado==lado,"assimetria da sola")
	conferir(marca.inicio==fx.mapa.tempo,"marca atrasada")
	conferir(marca.tipo==Mapa.PATA if pequeno else marca.tipo in [Mapa.SOLA,Mapa.UMIDA],"tipo da pegada")
	var dir: Vector3 = espaco.basis.z.normalized()
	if perna.has("repo"):
		var repouso := s.get_bone_global_rest(perna.c).basis.orthonormalized()
		dir = (perna.base*repouso.inverse()).z
	var rumo := Vector2(dir.x,dir.z).normalized()
	var erro_ang := absf(rad_to_deg(rumo.angle_to(marca.tr.y.normalized())))
	var ponto := p-dir*(.009 if pequeno else .0515)
	var erro: float = marca.centro.distance_to(Vector2(ponto.x,ponto.z))
	max_centro = maxf(max_centro,erro)
	max_angulo = maxf(max_angulo,erro_ang)
	max_erro = maxf(max_erro,ponta.distance_to(p))
	conferir(erro<.002 and erro_ang<.1,"orientação ou centro da marca")
	conferir(ponta.distance_to(p)<.106,"ponta longe da marca")
	conferir(frente.dot(dir)>.995,"frente do pé")

func _ver_apoio() -> void:
	if not medir_peso: return
	var a := fx.apoios[0]
	var s := a.apoio.get_skeleton()
	var de := INF
	var ate := -INF
	for i in a.contatos.size():
		var c := a.contatos[i]
		if not c.ativo or c.tipo!=Piso.SECA: continue
		if not menino.is_on_floor(): continue
		var perna: Dictionary = a.apoio.pernas[i]
		var real: Vector3 = s.global_transform*s.get_bone_global_pose(perna.d)*Vector3(perna.sola)
		var d := fx.piso.amostra(real,.24)
		conferir(not d.is_empty(),"sem leitura do solo")
		if d.is_empty(): continue
		var profundidade: float = d.p.y-real.y
		var ajuste: float = c.real.y-c.altura
		de = minf(de,ajuste)
		ate = maxf(ate,ajuste)
		vale = minf(vale,ajuste)
		pico = maxf(pico,ajuste)
		if profundidade<.01999 or profundidade>.04001:
			if fora<6: print("FORA ",caso," ",amostras," ",i," ",profundidade,
					" ajuste ",ajuste," corpo ",a.abaixo," p ",c.ponto," final ",real)
			fora += 1
		min_entrada = minf(min_entrada,profundidade)
		max_entrada = maxf(max_entrada,profundidade)
		a_seco += 1
	if ate>=de: desnivel = maxf(desnivel,ate-de)

func _soltar() -> void:
	for tecla in TECLAS:
		if InputMap.has_action(tecla): Input.action_release(tecla)

func _esperar(n: int) -> void:
	for i in n:
		await physics_frame
		amostras += 1
		if not menino.is_on_floor(): em_voo += 1

func caminhada(numero: int) -> void:
	semente = SEMENTE+numero*7919
	rng.seed = semente
	var lado := -1. if rng.randi_range(0,1) else 1.
	var x := (-7.15 if lado<0. else -3.32)+rng.randf_range(-.25,.25)
	var z := rng.randf_range(11.13,11.86)
	var rumo := rng.randf_range(-.14,.14)
	var ang := rng.randf_range(-PI,PI)
	var compasso := rng.randi_range(13,28)
	var acelera := rng.randi_range(29,49)
	var acao := "mover_esquerda" if lado<0. else "mover_direita"
	var antes := contatos
	_soltar()
	medir_peso = false
	prova.colocar(x,z,INF,.045,ang)
	prova.orientacao.rotation.y = rumo
	await _esperar(12)
	medir_peso = true
	Input.action_press(acao)
	await _esperar(compasso)
	if numero%3!=0: Input.action_press("correr")
	if numero%4==0:
		Input.action_press("saltar")
		await _esperar(3)
		Input.action_release("saltar")
	elif numero%4==1 and "rolando" in menino:
		Input.action_press("rolar")
		await _esperar(2)
		Input.action_release("rolar")
	await _esperar(acelera)
	_soltar()
	await _esperar(39)
	conferir(contatos>antes,"caminhada sem apoios")
	conferir(fx.mapa.marcas.size()<Mapa.MAXIMO,"limite de marcas")
	print("CASO ",numero," semente ",semente," inicio ",Vector2(x,z)," giro ",rumo,
		" camera ",ang," compasso ",compasso," corrida ",acelera," contatos ",contatos-antes)

func _pisos() -> void:
	medir_peso = false
	for piso in [[5.5,12.,1.15,Piso.MADEIRA],[-5.,14.96,INF,Piso.AGUA],
			[-5.,13.14,INF,Piso.UMIDA],[-5.,11.71,INF,Piso.SECA]]:
		prova.colocar(piso[0],piso[1],piso[2])
		await _esperar(18)
		var d := fx.piso.consultar(menino.global_position,.18,.26)
		print("PISO ",piso[3]," ",d.get("tipo","-")," ",menino.global_position)
		conferir(d.get("tipo")==piso[3],"piso esperado "+String(piso[3]))
		var n := fx.poeira.nuvens
		Input.action_press("mover_direita")
		await _esperar(16)
		_soltar()
		if piso[3] in [Piso.UMIDA,Piso.AGUA]:
			conferir(n==fx.poeira.nuvens,"poeira na água ou areia úmida")
	for p in Praia.F.CAMINHO_PONTOS:
		var q: Vector3 = prova.ilha.to_global(p)
		var d := fx.piso.consultar(q,.31,.31)
		if d.get("tipo")==Piso.PEDRA:
			prova.colocar(p.x,p.z,d.p.y)
			await _esperar(25)
			break
	conferir(por_chao.has(Piso.PEDRA),"faltou contato em pedra")
	conferir(por_chao.has(Piso.MADEIRA),"faltou contato em madeira")
	conferir(por_chao.has(Piso.AGUA),"faltou contato em água")

func _duracao() -> void:
	# Observar a subida e a expiração reais dos carimbos no mapa de jogo.
	var q := prova.ponto(-5.3,11.7)
	var d := fx.piso.consultar(q,.3,.3)
	if d.is_empty():
		conferir(false,"piso para testar fechamento")
		return
	var m := Mapa.new()
	var marca := m.marcar(d.chao,q,Vector2.DOWN,.24,.33,Mapa.SOLA,.91,12.)
	var fim := 0
	for i in 730:
		m.avancar(1./60.,fx.piso.onda)
		if m.marcas.is_empty():
			fim = i+1
			break
	conferir(fim in [720,721],"duração do apoio seco")
	var v := prova.ponto(-5.,14.14)
	marca = m.marcar(d.chao,v,Vector2.DOWN,.24,.33,Mapa.UMIDA,.91,12.,1,true)
	var relogio := fx.piso.relogio
	var chegou := -1.
	for i in 850:
		fx.piso.relogio = relogio+i/60.
		m.avancar(1./60.,fx.piso.onda)
		if m.lavadas==1 and chegou<0.: chegou = m.tempo
		if m.marcas.is_empty(): break
	fx.piso.relogio = relogio
	conferir(chegou>=0. and m.marcas.is_empty() and m.tempo-chegou<.35,"onda não lavou a marca")
	print("FECHO seco_em_quadros_60 ",fim," lavagem_s ",m.tempo-chegou)

func _calmo() -> void:
	var q := prova.ponto(-4.81,11.71)
	var totais := []
	for calmo in [false,true]:
		fx.limpar()
		fx.modo_calmo = calmo
		fx.impacto_grande(q,1.,1.)
		totais.append(fx.poeira.ativas())
	print("CALMO particulas_normal ",totais[0]," particulas_calmo ",totais[1])
	conferir(totais[0]>totais[1] and totais[1]>0,"modo calmo")
	fx.modo_calmo = false

func executar() -> void:
	var args := OS.get_cmdline_user_args()
	var fatia := int(args[0]) if args.size() else -1
	var hz := int(args[1]) if args.size()>1 else 60
	prova = Praia.new()
	prova.automatico = false
	root.add_child(prova)
	fx = prova.efeitos
	menino = prova.menino
	fx.passo.connect(_passo)
	fx.efeito.connect(_registrar)
	await _esperar(17)
	conferir(fx.apoios.size()==2,"dupla sem apoio")
	if fx.apoios.size()!=2:
		quit(1)
		return
	fx.apoios[0].modification_processed.connect(_ver_apoio)
	var total := POR_FATIA if fatia>=0 else 4
	for i in total:
		caso = i+maxi(fatia,0)*POR_FATIA
		await caminhada(caso)
	await _pisos()
	_duracao()
	_calmo()
	conferir(a_seco>0,"faltou medir a sola")
	conferir(fora==0,"sola fora de 2 a 4 cm em %d medições" % fora)
	conferir(em_voo>0,"faltou voo")
	conferir(por_ator.has(&"Mico"),"mico sem apoios")
	conferir(mini(por_lado[0],por_lado[1])>0,"faltou lado")
	print("DADOS ",JSON.stringify({fatia=fatia,hz=hz,casos=total,amostras=amostras,contatos=contatos,
		pegadas=impressas,atores=por_ator,acoes=por_acao,pisos=por_chao,lados=por_lado,
		centro_m=max_centro,angulo_graus=max_angulo,distancia_ponta_m=max_erro,
		seco=a_seco,min_sola_m=min_entrada,max_sola_m=max_entrada,voo=em_voo,
		fora=fora,desnivel=desnivel,vale=vale,pico=pico,
		verificacoes=tentativas,falhas=erros.size()}))
	print("FIM ",tentativas," verificacoes ",erros.size()," falhas")
	quit(0 if erros.is_empty() else 1)
