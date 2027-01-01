extends RefCounted

const Piso := preload("res://effects/floor.gd")
const Lote := preload("res://effects/batch.gd")
const Torroes := preload("res://effects/clods.gd")
const GRAOS := preload("res://effects/powder.gdshader")
const AGUA := preload("res://effects/indigo.gdshader")

var ar := Lote.new()
var aneis := Lote.new()
var torroes := Torroes.new()
var rng := RandomNumberGenerator.new()
var tempo := 0.
var calmo := false
var nuvens := 0
var graos := 0
var gotas := 0
var _piso: Piso

func preparar(pai: Node, piso: Piso) -> void:
	_piso = piso
	rng.seed = 28122026
	ar.preparar(pai,"GraosENuvens",GRAOS,640,true)
	# Uma única textura de ruído gerada na carga, sem arquivo externo.
	var ruido := FastNoiseLite.new()
	ruido.seed = 281226
	ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	ruido.fractal_octaves = 4
	ruido.frequency = .054
	var imagem := ruido.get_seamless_image(256,256)
	imagem.generate_mipmaps()
	ar.material.set_shader_parameter("turbulencia",ImageTexture.create_from_image(imagem))
	aneis.preparar(pai,"AneisNaAgua",AGUA,32,false)
	torroes.preparar(pai,piso)
	torroes.salpico.connect(_salpico)

func _salpico(p: Vector3) -> void:
	_espirrar(p,.28,false,true,Vector3.ZERO,0.)

func _n(quantos: int) -> int:
	return maxi(1,roundi(quantos*.36)) if calmo else quantos

func _voo(p: Vector3, v: Vector3, vida: float, tipo: float, largura: float,
		altura: float, cor: Color, atraso := 0.) -> void:
	var dimensoes := Vector3(largura,altura,rng.randf_range(-6.,6.))
	var forma := Transform3D(Basis(v,dimensoes,Vector3.FORWARD),p)
	ar.incluir(forma,Color(tempo+atraso,vida,tipo,rng.randf()),cor)

func _rumo(i: int, total: int, radial: bool, tras: Vector3, cone: float) -> Vector3:
	var ang := TAU*(i+rng.randf())/total if radial else rng.randf_range(-cone,cone)
	return tras.rotated(Vector3.UP,ang)

func lancar(acao: StringName, d: Dictionary, frente: Vector3, peso: float, raio: float) -> void:
	var pesado := acao==&"impacto"
	var pouso := pesado or acao==&"queda"
	var duro: bool = d.tipo in [Piso.PEDRA,Piso.MADEIRA]
	var rolo := acao==&"rolar"
	var para := acao==&"travar"
	var mico := acao==&"mico"
	var p: Vector3 = d.p
	var tras := -frente.slide(Vector3.UP).normalized()
	if tras.length_squared()<.2: tras = Vector3.BACK
	if d.tipo==Piso.AGUA:
		_espirrar(p,peso,pesado,mico,tras,raio)
		return
	if duro and not pouso: return
	if d.tipo==Piso.UMIDA:
		# A água entre os grãos os mantém juntos. Só sai material coeso
		# nos impactos fortes. Não lançar pó na faixa molhada.
		if pesado: torroes.jogar(d,raio,peso,_n(18),rng,true)
		return
	if pouso and not duro and peso>.48:
		torroes.jogar(d,raio if pesado else .31,peso,_n(29 if pesado else 6),rng,pesado)
	var escala := .43 if mico else 1.
	var tom: Color = d.cor.srgb_to_linear()
	var radial := pouso or acao==&"salto"
	var forte := clampf(peso,.29,1.35)
	var alarga := 1. if not rolo else 1.21
	if acao==&"passo": alarga *= lerpf(1.47,1.08,smoothstep(.35,1.,forte))
	if duro: escala = .52
	var quantos := 3+roundi(3.*forte)
	var numero := 8+roundi(12.*forte)
	if pesado:
		quantos = 54
		numero = 151
	elif pouso:
		quantos = 17
		numero = 46
	elif para or rolo:
		quantos = 5
		numero = 13
	elif mico:
		quantos = 3
		numero = 6
	if d.tipo==Piso.RELVA:
		quantos = ceili(quantos*.69)
		numero = ceili(numero*.81)
	if duro:
		quantos = 3
		numero = 0
	quantos = _n(quantos)
	if numero>0: numero = _n(numero)
	var de_pe := p + Vector3.UP*.021
	if not radial and not rolo and not mico: de_pe += tras*.106
	for i in quantos:
		var rumo := _rumo(i,quantos,radial,tras,1.21 if rolo or para else .83)
		var vida := rng.randf_range(.41,.78)*(.84+.38*forte)
		var tamanho := rng.randf_range(.245,.428)*escala*(.64+.57*forte)*alarga
		var altura := tamanho*rng.randf_range(.54,.89)
		var origem := de_pe + rumo*rng.randf_range(.021,.116)*escala
		var velocidade := rumo*rng.randf_range(.7,1.72)*(.58+.67*forte)
		velocidade.y = rng.randf_range(.07,.34)
		var atraso := rng.randf_range(.0,.034)
		if pesado:
			var alto := i%4==0
			var fator := sqrt(raio)*sqrt(forte)
			origem = _superficie(d,rumo,raio*rng.randf_range(.67,1.13))
			tamanho = rng.randf_range(.62,1.24)*fator
			altura = tamanho*(rng.randf_range(.83,1.17) if alto else rng.randf_range(.46,.69))
			velocidade = rumo*rng.randf_range(.45,.99) if alto else rumo*rng.randf_range(.94,2.52)
			velocidade.y = rng.randf_range(.51,.96) if alto else rng.randf_range(.07,.33)
			vida = rng.randf_range(2.42,3.85) if alto else rng.randf_range(1.51,2.52)
			atraso = rng.randf_range(.02,.22) if alto else rng.randf_range(0.,.068)
		elif pouso:
			origem += rumo*.123
			tamanho *= 1.35
			velocidade *= 1.4
			altura *= 1.35
			vida *= 1.23
		elif rolo or para:
			origem += rumo*(.19 if rolo else .105)
			altura *= 1.17
		if duro:
			tamanho *= .73
			vida *= .53
			altura *= .53
		if mico: vida *= .63
		var tinta := tom*rng.randf_range(.74,1.12)
		if d.tipo==Piso.SECA: tinta = tinta.lerp(Color(.78,.55,.34),.39)
		_voo(origem,velocidade*escala,vida,1. if pesado else 0.,tamanho,altura,tinta,atraso)
		nuvens += 1
	for i in numero:
		var rumo := _rumo(i,numero,radial,tras,1.33 if rolo or para else 1.04)
		var ganho := sqrt(forte)*sqrt(escala)
		var velocidade := rumo*rng.randf_range(.82,2.75)*ganho
		velocidade.y = rng.randf_range(.83,2.38)*ganho
		var tamanho := rng.randf_range(.012,.039)*escala
		var origem := de_pe + rumo*rng.randf_range(.015,.092)*escala
		if pesado:
			origem = _superficie(d,rumo,raio*rng.randf_range(.74,1.05))
			velocidade *= 1.91
			tamanho *= 1.54
		elif pouso:
			velocidade *= 1.27
		var vida := (velocidade.y*2.+.13)/11.7
		var tinta := tom*rng.randf_range(.36,1.28)
		_voo(origem,velocidade,vida,2.,tamanho,tamanho*rng.randf_range(.76,1.76),tinta,rng.randf_range(.0,.046))
		graos += 1

func _superficie(d: Dictionary, rumo: Vector3, distancia: float) -> Vector3:
	var p: Vector3 = d.p+rumo*distancia
	if d.chao:
		var altura: float = d.chao.cota(p)
		if altura!=INF: p.y = altura
	return p+Vector3.UP*.059

func _espirrar(p: Vector3, peso: float, grande: bool, mico: bool, tras: Vector3, raio: float) -> void:
	var escala := .52 if mico else (maxf(1.7,raio) if grande else 1.)
	var total := _n(97 if grande else (7 if mico else 18))
	var tom := Color("b0f3f5").srgb_to_linear()
	for i in total:
		var rumo := _rumo(i,total,true,tras,0.)
		var v := rumo*rng.randf_range(.46,1.88)
		v.y = rng.randf_range(.88,2.57)
		v *= sqrt(escala)*(.69+.46*peso)
		var largura := rng.randf_range(.016,.043)*escala
		_voo(p+rumo*.048*escala,v,v.y/5.85,3.,largura,largura*1.72,tom,rng.randf_range(.0,.027))
		gotas += 1
	aneis.incluir(Transform3D(Basis.IDENTITY,p),Color(tempo,.83,.66*escala,1.))

func avancar(dt: float) -> void:
	tempo += dt
	torroes.avancar(dt)

func desenhar() -> void:
	ar.atualizar(tempo)
	aneis.atualizar(tempo)
	for i in aneis.vivos:
		var tr := aneis.malha.get_instance_transform(i)
		var xz := Vector2(tr.origin.x,tr.origin.z)
		var y := _piso.onda(xz)
		if y==-INF: continue
		tr.origin.y = y
		tr.basis.x = Vector3((_piso.onda(xz+Vector2.RIGHT*.05)-y)*20.,1.,(_piso.onda(xz+Vector2.DOWN*.05)-y)*20.)
		aneis.malha.set_instance_transform(i,tr)

func ativas() -> int:
	return ar.vivos+aneis.vivos+torroes.pedacos.size()

func limpar() -> void:
	ar.vivos = 0
	aneis.vivos = 0
	torroes.limpar()
