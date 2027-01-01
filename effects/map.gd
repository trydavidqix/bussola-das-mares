extends RefCounted

## Um único mapa preso ao mundo, com texels de 1/64 m. As marcas existem
## fora dele até o fim da vida, inclusive numa volta pelo mesmo caminho.
const LADO := 16.0
const RES := 1024
const MAXIMO := 384
const SOLA := 1
const UMIDA := 2
const PATA := 3
const FREIO := 4
const ROLO := 5
const QUEDA := 6
const PESO := 7
const SHADER := preload("res://effects/pressure.gdshader")

var tempo := 0.0
var origem := Vector2.INF
var marcas: Array[Dictionary] = []
var geradas := 0
var lavadas := 0
var ativas := 0
var vp: SubViewport
var lote: MultiMesh
var tinta: ShaderMaterial
var alterado := true
var limites := Vector4.ZERO
var _muda_em := INF
var revisao := 0
var _preparo := 0

func preparar(pai: Node) -> void:
	_preparo = Engine.get_frames_drawn()+8
	vp = SubViewport.new()
	vp.name = "MapaDePressao"
	vp.size = Vector2i(RES, RES)
	vp.disable_3d = true
	vp.transparent_bg = true
	vp.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	pai.add_child(vp)
	tinta = ShaderMaterial.new()
	tinta.shader = SHADER
	lote = MultiMesh.new()
	lote.transform_format = MultiMesh.TRANSFORM_2D
	lote.use_custom_data = true
	lote.mesh = QuadMesh.new()
	lote.instance_count = MAXIMO
	lote.visible_instance_count = 0
	var desenho := MultiMeshInstance2D.new()
	desenho.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	desenho.multimesh = lote
	desenho.material = tinta
	vp.add_child(desenho)

func marcar(chao, pos: Vector3, rumo: Vector2, largura: float, comprimento: float,
		tipo: int, peso: float, duracao: float, lado := 1, umida := false) -> Dictionary:
	var dir := rumo.normalized() if rumo.length_squared()>.0001 else Vector2.DOWN
	var centro := Vector2(pos.x, pos.z)
	var tr := Transform2D(Vector2(dir.y,-dir.x)*largura, dir*comprimento, centro)
	var raio := maxf(largura,comprimento)*.52+.049
	var m := {chao=chao, centro=centro, altura=pos.y, tipo=tipo, lado=lado,
		tr=tr, raio=raio, inicio=tempo, duracao=duracao, peso=peso, umida=umida, lavagem=-1.,
		onda=tipo==PESO or tipo==QUEDA}
	if marcas.size()==MAXIMO:
		marcas.pop_front()
	marcas.append(m)
	geradas += 1
	alterado = true
	return m

func centrar(foco: Vector3) -> void:
	var nova := Vector2(foco.x,foco.z).round()-Vector2.ONE*(LADO*.5)
	if origem!=nova:
		origem = nova
		alterado = true
		# As instâncias ociosas têm transformações na origem do mundo. Para a
		# câmera do mapa interessa apenas a janela onde desenhamos pressão.
		lote.custom_aabb = AABB(Vector3(nova.x,nova.y,-.5),Vector3(LADO,LADO,1.))
		var escala := float(RES)/LADO
		vp.canvas_transform = Transform2D(Vector2.RIGHT*escala,Vector2.DOWN*escala,-origem*escala)

func avancar(dt: float, onda: Callable) -> void:
	tempo += dt
	for i in range(marcas.size()-1,-1,-1):
		var m := marcas[i]
		if tempo>=m.inicio+m.duracao or not is_instance_valid(m.chao.no):
			marcas.remove_at(i)
			alterado = true
		elif m.umida and m.lavagem<0. and onda.call(m.centro)>m.altura:
			# Ao passar a orla da onda, a água preenche a marca em vez de
			# apenas ocultá-la até o recuo.
			var falta: float = minf(.32,m.inicio+m.duracao-tempo)
			var k: float = inverse_lerp(m.inicio,m.inicio+m.duracao,tempo)
			m.peso *= 1.-smoothstep(.15,1.,k)
			m.lavagem = tempo
			m.inicio = tempo
			m.duracao = falta
			lavadas += 1
			alterado = true
		elif m.onda and tempo-m.inicio>=(.72 if m.tipo==PESO else .38):
			m.onda = false
			m.raio = m.tr.x.length()*.326+.05
			alterado = true

func desenhar() -> bool:
	var antes := ativas
	var publicar := alterado or tempo>=_muda_em
	var preparando := Engine.get_frames_drawn()<_preparo
	if alterado or (preparando and ativas==0):
		var area := Rect2(origem,Vector2.ONE*LADO)
		ativas = 0
		_muda_em = INF
		var zona := Rect2()
		for m in marcas:
			if not area.grow(m.raio).has_point(m.centro):
				continue
			# Só solas e ondas mudam antes de começar o fecho.
			_muda_em = minf(_muda_em,m.inicio if m.tipo<=PATA or m.onda else m.inicio+.15*m.duracao)
			var ext: Vector2 = .5*(m.tr.x.abs()+m.tr.y.abs())+Vector2.ONE*(LADO/RES)
			var caixa := Rect2(m.centro-ext,ext*2.)
			zona = caixa if ativas==0 else zona.merge(caixa)
			lote.set_instance_transform_2d(ativas,m.tr)
			lote.set_instance_custom_data(ativas, Color(m.inicio,m.duracao,m.tipo*m.lado,m.peso))
			ativas += 1
		limites = Vector4(zona.position.x,zona.position.y,zona.end.x,zona.end.y)
		if not ativas and preparando:
			# Passar pelo mesmo programa da primeira sola durante a carga.
			# Um carimbo de peso nulo não deixa pressão nem entra na contagem.
			var meio := origem+Vector2.ONE*(LADO*.5)
			lote.set_instance_transform_2d(0,Transform2D(Vector2.RIGHT*.21,Vector2.DOWN*.34,meio))
			lote.set_instance_custom_data(0,Color(0.,1.,SOLA,0.))
			lote.visible_instance_count = 1
		else:
			lote.visible_instance_count = ativas
		revisao += 1
		alterado = false
	if preparando or (publicar and (ativas>0 or antes>0)):
		tinta.set_shader_parameter("instante",tempo)
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	return ativas>0

func retangulo() -> Vector4:
	return Vector4(origem.x,origem.y,1./LADO,1. if ativas else 0.)

func limpar() -> void:
	marcas.clear()
	alterado = true
	desenhar()
