extends RefCounted

## Só os pedaços maiores têm colisão. A altura de cada ressalto vem do
## triângulo em que o pedaço está, incluindo praia inclinada e declives.
signal salpico(ponto: Vector3)

const Piso := preload("res://effects/floor.gd")
const Terreno := preload("res://effects/terrain.gd")
const MAXIMO := 64
var _piso: Piso
var pedacos: Array[Lasca] = []
var _livres: Array[Lasca] = []
var _aquecendo_ate := 0
var gerados := 0
var batidas := 0
var rolados := 0
var parados := 0
var lote: MultiMesh
var _vertices: PackedVector3Array

class Lasca:
	var chao: Terreno
	var face := Terreno.Face.new()
	var p: Vector3
	var v: Vector3
	var eixo: Vector3
	var cova: Vector4
	var tom: Color
	var giro: float
	var omega: float
	var raio: float
	var vida := 0.
	var fim: float
	var base: float
	var parou := false
	var rola := false
	var molhado := false
	var fixo := false
	var indice := -1

var no: MultiMeshInstance3D

func preparar(pai: Node, piso: Piso) -> void:
	_piso = piso
	lote = MultiMesh.new()
	lote.transform_format = MultiMesh.TRANSFORM_3D
	lote.use_colors = true
	lote.mesh = _lasca()
	lote.instance_count = MAXIMO
	for i in MAXIMO: _livres.append(Lasca.new())
	# Aquecer a variante com cores e sombras sem uma lasca visível.
	lote.set_instance_transform(0,Transform3D(Basis(Vector3.ZERO,Vector3.ZERO,Vector3.ZERO),Vector3.ZERO))
	lote.visible_instance_count = 1
	_aquecendo_ate = Engine.get_frames_drawn()+4
	no = MultiMeshInstance3D.new()
	no.name = "Torroes"
	no.multimesh = lote
	no.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	pai.add_child(no)

func _lasca() -> ArrayMesh:
	# Planos triangulares com veios de cor no miolo. Pivô no centro.
	var p := [Vector3(-.84,-.31,-.54),Vector3(-.38,-.53,.61),
		Vector3(.66,-.49,.73),Vector3(1.,-.28,-.43),Vector3(.32,-.32,-.86),
		Vector3(-.56,.31,-.42),Vector3(-.31,.69,.31),Vector3(.43,.33,.57),
		Vector3(.77,.48,-.41),Vector3(.21,.56,-.63)]
	_vertices = PackedVector3Array(p)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 5:
		var j := (i+1)%5
		var caras = [[i,j,i+5],[j,j+5,i+5]]
		if i>0 and i<4: caras.append_array([[5,i+5,j+5],[0,j,i]])
		for f in caras:
			var a: Vector3 = p[f[0]]
			var b: Vector3 = p[f[1]]
			var c: Vector3 = p[f[2]]
			var n := (c-a).cross(b-a).normalized()
			if n.dot(a+b+c)<0.:
				var aux := b
				b = c
				c = aux
				n = -n
			st.set_normal(n)
			st.set_color(Color.WHITE*(.71+.28*absf(sin(i+f[0]*2.33))))
			for v in [a,b,c]: st.add_vertex(v)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = .95
	st.set_material(mat)
	return st.commit()

func jogar(info: Dictionary, raio: float, carga: float, total: int, rng: RandomNumberGenerator, grande: bool) -> void:
	var chao: Terreno = info.chao
	if not chao: return
	var cova := Vector4(info.p.x,info.p.z,raio,info.get("pressao",carga)) if grande else Vector4.ZERO
	for i in mini(total,MAXIMO-pedacos.size()):
		var angulo := TAU*(i+rng.randf())/total
		var rumo := Vector3(cos(angulo),0.,sin(angulo))
		var local: Vector3 = info.p+rumo*raio*rng.randf_range(.49,.94)
		var t := _livres.back() as Lasca
		var a := chao.ler(local,t.face)
		if a.is_empty(): continue
		_livres.pop_back()
		t.vida = 0.
		t.parou = false
		t.rola = false
		t.molhado = false
		t.fixo = false
		t.indice = -1
		t.base = 0.
		var tam := rng.randf_range(.053,.133) if grande else rng.randf_range(.021,.055)
		tam *= clampf(carga,.65,1.3)
		var vel := rumo*rng.randf_range(1.05,3.8)+Vector3.UP*rng.randf_range(2.14,5.15)
		vel *= sqrt(carga)*(.58 if not grande else 1.)
		var tom: Color = info.cor.srgb_to_linear()*rng.randf_range(.35,.91)
		var eixo := rumo.cross(Vector3.UP).rotated(Vector3.UP,rng.randf_range(-.35,.35))
		t.chao = chao
		t.p = a.p+Vector3.UP*(tam+.063)
		t.v = vel
		t.raio = tam
		t.cova = cova
		t.tom = tom
		t.eixo = eixo
		t.giro = rng.randf()*TAU
		t.omega = rng.randf_range(8.,18.)
		t.fim = rng.randf_range(3.1,4.6) if grande else 1.83
		pedacos.append(t)
		gerados += 1

static func _cota(p: Vector3, cova: Vector4) -> float:
	if cova.w==0.: return 0.
	# Cova depois da passagem da frente. Mesma distorção e mesmos três
	# canais de pressure.gdshader e relief.gdshaderinc.
	var q := Vector2(p.x-cova.x,p.z-cova.y)/(2.4*cova.z)
	var r := q.length()
	if r>.615: return 0.
	if r<.327: return -.09854*cova.w
	var a := sin(17.3*q.x+2.4*sin(8.7*q.y))
	var b := sin(29.1*q.y+13.4*q.x)
	var c := sin(44.3*q.x-26.1*q.y)
	var lascas := .5+.21*a+.17*b+.12*c
	r += .012*a-.008*b+.004*c
	var depressao := -.09854*(1.-smoothstep(.352,.462,r))
	var borda := .04899*(.54+.83*lascas)*smoothstep(.405,.479,r)*(1.-smoothstep(.479,.59,r))
	return (depressao+borda)*cova.w

func _assentar(t: Lasca) -> void:
	# A face mais baixa muda com o giro. Na última batida, conferir o
	# relevo sob cada vértice, inclusive quando a lasca cruza duas faces.
	var b := Basis(t.eixo,t.giro)
	var y := -INF
	for ponto in _vertices:
		var v: Vector3 = (b*ponto)*t.raio
		var pos := t.p+v
		var altura := t.face.altura(pos)
		if altura==INF: altura = t.chao.cota(pos)
		if altura!=INF:
			y = maxf(y,altura+_cota(pos,t.cova)-v.y)
	t.base = t.p.y
	if y> -INF: t.p.y = y
	var centro := t.face.altura(t.p)
	if centro==INF: centro = t.chao.cota(t.p)
	if centro!=INF: t.base = centro+_cota(t.p,t.cova)

func avancar(dt: float) -> void:
	if pedacos.is_empty() and (lote.visible_instance_count==0 or Engine.get_frames_drawn()<_aquecendo_ate): return
	for i in range(pedacos.size()-1,-1,-1):
		var t := pedacos[i]
		t.vida += dt
		if (t.parou and t.vida>=t.fim) or not is_instance_valid(t.chao.no):
			pedacos.remove_at(i)
			_livres.append(t)
			continue
		if not t.parou:
			# Preservar a peça inteira até o apoio, inclusive em descidas longas.
			t.fim = maxf(t.fim,t.vida+.72)
			var falta := dt
			while falta>.00001:
				var passo := minf(.01667,falta)
				_passo(t,passo)
				falta -= passo
				if t.parou: break
	for i in pedacos.size():
		var t := pedacos[i]
		if t.indice!=i:
			t.indice = i
			lote.set_instance_color(i,t.tom)
		elif t.fixo and t.vida<t.fim-.52:
			continue
		var resto := 1.-smoothstep(t.fim-.52,t.fim,t.vida)
		var escala: float = t.raio*resto
		var b := Basis(t.eixo,t.giro).scaled(Vector3.ONE*maxf(escala,.0001))
		var p: Vector3 = t.p
		if t.parou: p.y = lerpf(t.base,p.y,resto)
		lote.set_instance_transform(i,Transform3D(b,p))
		t.fixo = t.parou
	if lote.visible_instance_count!=pedacos.size():
		lote.visible_instance_count = pedacos.size()
		no.visible = not pedacos.is_empty()

func _passo(t: Lasca, dt: float) -> void:
	var anterior := t.p
	t.v.y -= 11.7*dt
	t.p += t.v*dt
	t.giro += t.omega*dt
	# Na beira d'água a encosta continua debaixo do mar. A resistência
	# dissipa o impulso antes de a lasca chegar ao fim da faixa de areia.
	if not t.molhado and is_instance_valid(_piso.mar) and t.p.y<_piso.mar.global_position.y+.21:
		var nivel := _piso.onda(Vector2(t.p.x,t.p.z))
		if t.p.y<nivel:
			t.molhado = true
			if t.v.length_squared()>.44: salpico.emit(Vector3(t.p.x,nivel,t.p.z))
			t.v *= .43
			t.omega *= .56
	if t.molhado:
		t.v *= exp(-4.3*dt)
	var base := t.face.altura(t.p)
	if base==INF:
		base = t.chao.cota(t.p,t.face)
		if base==INF:
			# No limite da malha, dissipar o deslocamento lateral e
			# continuar a queda sobre a última coluna de solo válida.
			t.p.x = anterior.x
			t.p.z = anterior.z
			t.v.x = 0.
			t.v.z = 0.
			base = t.chao.cota(t.p,t.face)
			if base==INF: return
	# A borda nunca supera .04899 * (.54 + .83) vezes a carga.
	# Acima disso nem a maior saliencia pode tocar a lasca.
	if not t.rola and t.p.y>base+.068*t.cova.w+1.6*t.raio: return
	base += _cota(t.p,t.cova)
	if not t.rola and t.p.y>base+1.6*t.raio: return
	var normal := (t.face.normais*t.face.pesos).normalized()
	var vertical := normal*Basis(t.eixo,t.giro)
	var apoio := 0.
	for ponto in _vertices: apoio = maxf(apoio,-vertical.dot(ponto))
	var altura: float = base+apoio*t.raio/maxf(.46,normal.y)
	if not t.rola and t.p.y>altura: return
	t.p.y = altura
	var queda: float = -t.v.dot(normal)
	if queda>.89 and not t.rola:
		t.v = t.v.slide(normal)*.62+normal*queda*(.24 if t.molhado else .38)
		t.omega *= .72
		batidas += 1
	else:
		if not t.rola:
			rolados += 1
			t.rola = true
		t.v = t.v.slide(normal).move_toward(Vector3.ZERO,dt*(12.4 if t.molhado else 6.7))
		t.omega = t.v.length()/t.raio
		if t.v.length_squared()<.012:
			t.v = Vector3.ZERO
			t.parou = true
			_assentar(t)
			parados += 1

func limpar() -> void:
	_livres.append_array(pedacos)
	pedacos.clear()
	lote.visible_instance_count = 0
	no.visible = false
