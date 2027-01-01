extends RefCounted

## Guarda a superfície de referência intacta. Só na cópia de desenho os
## triângulos ocupados viram degenerados. A malha densa fecha o mesmo vão,
## com a mesma diagonal e exatamente os mesmos cantos da malha de origem.
const Materiais := preload("res://effects/materials.gd")
const Mapa := preload("res://effects/map.gd")
const LIMITE := 1024
const DIVISOES := 24

var no: MeshInstance3D
var categoria: StringName
var original: ArrayMesh
var copia: ArrayMesh
var vertices: PackedVector3Array
var normais: PackedVector3Array
var cores: PackedColorArray
var indices: PackedInt32Array
var primeiro := Vector2.ZERO
var passo := Vector2.ONE
var tamanho := Vector2i.ZERO
var esparsa := {}
var ocupadas := {}
var _preparo := 0
var tecelao: MultiMeshInstance3D
var lote: MultiMesh
var tinta: ShaderMaterial
var dados: Image
var textura: ImageTexture
var branco := PackedByteArray()
var ultima := -1
var _linhas := PackedInt32Array()

## Uma lasca atravessa poucos triângulos no voo. Enquanto fica no
## mesmo, basta recalcular os pesos. A normal só é usada na colisão.
class Face:
	var local: Transform3D
	var origem: Vector2
	var ab: Vector2
	var ac: Vector2
	var det := 0.
	var alturas: Vector3
	var normais: Basis
	var pesos: Vector3

	func altura(pos: Vector3) -> float:
		if det==0.: return INF
		var v := local*pos
		var ad := Vector2(v.x,v.z)-origem
		var wb := ad.cross(ac)/det
		var wc := ab.cross(ad)/det
		var wa := 1.-wb-wc
		if minf(wa,minf(wb,wc))<-.00001: return INF
		pesos = Vector3(wa,wb,wc)
		return alturas.dot(pesos)

static func _grade(divisoes: int, costura: bool) -> Array:
	var pontos := PackedVector3Array()
	var ix := PackedInt32Array()
	var k := 0
	for j in divisoes+1:
		for i in divisoes+1-j:
			pontos.append(Vector3(float(i)/divisoes,0.,float(j)/divisoes))
			var baixo := k+divisoes+1-j
			if i+j<divisoes:
				ix.append_array([k,k+1,baixo])
			if i+j<divisoes-1:
				ix.append_array([k+1,baixo+1,baixo])
			k += 1
	if costura:
		ix = _costurar(pontos,ix,roundi(float(DIVISOES)/divisoes))
	return [pontos,ix]

## Um índice para dois domínios baricêntricos. XZ guarda o quarto da face
## fina. Y codifica o par da face larga em unidades de 1/72 (arestas em
## 1/24 e centros em 1/18). Só as sobras da grade larga viram degenerados.
static func triangulo() -> ArrayMesh:
	var fina := _grade(12,false)
	var larga := _grade(6,true)
	var pontos := PackedVector3Array()
	var ix := PackedInt32Array()
	var usados := {}
	assert(larga[1].size()<=fina[1].size())
	for i in fina[1].size():
		var v: Vector3 = fina[0][fina[1][i]]
		if i<larga[1].size():
			var w: Vector3 = larga[0][larga[1][i]]
			v.y = float(roundi(w.x*72.)+128*roundi(w.z*72.))/16384.
		if not usados.has(v):
			usados[v] = pontos.size()
			pontos.append(v)
		ix.append(usados[v])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = pontos
	a[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	return m

## A frente de onda é larga. Só as arestas externas da malha mais leve
## precisam dos mesmos pontos da malha das solas para não abrir fendas.
static func _costurar(p: PackedVector3Array, ix: PackedInt32Array, partes: int) -> PackedInt32Array:
	var saida := PackedInt32Array()
	for i in range(0,ix.size(),3):
		var contorno := PackedInt32Array()
		for lado in 3:
			var ia := ix[i+lado]
			var a := p[ia]
			var b := p[ix[i+(lado+1)%3]]
			contorno.append(ia)
			if (a.x==0. and b.x==0.) or (a.z==0. and b.z==0.) or (is_equal_approx(a.x+a.z,1.) and is_equal_approx(b.x+b.z,1.)):
				for j in range(1,partes):
					contorno.append(p.size())
					p.append(a.lerp(b,float(j)/partes))
		if contorno.size()==3:
			saida.append_array(contorno)
		else:
			var centro := p.size()
			p.append((p[ix[i]]+p[ix[i+1]]+p[ix[i+2]])/3.)
			for j in contorno.size():
				saida.append_array([centro,contorno[j-1],contorno[j]])
	return saida

func ler_malha(instancia: MeshInstance3D) -> bool:
	no = instancia
	original = no.mesh as ArrayMesh
	if not original or original.get_surface_count()!=1: return false
	var fonte := no.get_active_material(0) as ShaderMaterial
	if not fonte or not fonte.shader: return false
	categoria = Materiais.PISOS.get(fonte.shader.resource_path,&"")
	if categoria.is_empty(): return false
	var a := original.surface_get_arrays(0)
	vertices = a[Mesh.ARRAY_VERTEX]
	if a[Mesh.ARRAY_NORMAL]!=null: normais = a[Mesh.ARRAY_NORMAL]
	if a[Mesh.ARRAY_COLOR]!=null: cores = a[Mesh.ARRAY_COLOR]
	if a[Mesh.ARRAY_INDEX]!=null: indices = a[Mesh.ARRAY_INDEX]
	var total := vertices.size() if indices.is_empty() else indices.size()
	if total<6 or total%6!=0: return false
	var caixa := original.get_aabb()
	primeiro = Vector2(caixa.position.x,caixa.position.z)
	var canto := vertices[_id(0)]
	var b := vertices[_id(1)]-canto
	var c := vertices[_id(2)]-canto
	passo = Vector2(maxf(absf(b.x),absf(c.x)),maxf(absf(b.z),absf(c.z)))
	if passo.x<.01 or passo.y<.01: return false
	tamanho = Vector2i((Vector2(caixa.size.x,caixa.size.z)/passo).round())
	if tamanho.x*tamanho.y*6!=total:
		# A ilha omite fundo do mar. A cidade tem vazios sob as calçadas.
		for k in range(0,total,6):
			var a0 := vertices[_id(k)]
			var a1 := vertices[_id(k+1)]
			var a2 := vertices[_id(k+2)]
			var chave := _celula((a0+a1+a2)/3.)
			esparsa[chave] = k
	return true

func preparar(instancia: MeshInstance3D, mapa: Mapa, materiais: Materiais,
		face: ArrayMesh) -> bool:
	if not ler_malha(instancia): return false
	var fonte := no.get_active_material(0) as ShaderMaterial
	var caixa := original.get_aabb()
	# Deindexar na carga, pelo motor. Dessa forma os seis pontos de uma
	# célula podem ser ocultados sem arrastar o canto de uma vizinha.
	var st := SurfaceTool.new()
	st.create_from(original,0)
	if not indices.is_empty(): st.deindex()
	copia = st.commit(null,Mesh.ARRAY_FLAG_USE_DYNAMIC_UPDATE)
	branco.resize(6*12*(LIMITE/2))
	_linhas.resize(LIMITE/2)
	_linhas.fill(-1)
	dados = Image.create(6,LIMITE,false,Image.FORMAT_RGBAF)
	textura = ImageTexture.create_from_image(dados)
	tinta = materiais.terreno(fonte)
	if not tinta: return false
	tinta.set_shader_parameter("fx_faces",textura)
	tinta.set_shader_parameter("fx_mapa",mapa.vp.get_texture())
	_preparo = Engine.get_frames_drawn()+8
	tecelao = _lote("RelevoDoContato",face,tinta,caixa)
	lote = tecelao.multimesh
	return true

func _lote(nome: String, face: ArrayMesh, mat: ShaderMaterial, caixa: AABB) -> MultiMeshInstance3D:
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.mesh = face
	m.instance_count = LIMITE*4
	m.visible_instance_count = 0
	m.custom_aabb = caixa.grow(.27)
	for i in LIMITE*4: m.set_instance_transform(i,Transform3D.IDENTITY)
	var filho := MultiMeshInstance3D.new()
	filho.name = nome
	filho.material_override = mat
	filho.cast_shadow = no.cast_shadow
	filho.multimesh = m
	filho.layers = no.layers
	filho.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	no.add_child(filho)
	return filho

func _id(k: int) -> int:
	return indices[k] if not indices.is_empty() else k

func _celula(v: Vector3) -> Vector2i:
	return Vector2i(((Vector2(v.x,v.z)-primeiro)/passo).floor())

func _indice(cel: Vector2i) -> int:
	if cel.x<0 or cel.y<0 or cel.x>=tamanho.x or cel.y>=tamanho.y: return -1
	if not esparsa.is_empty(): return esparsa.get(cel,-1)
	return (cel.y*tamanho.x+cel.x)*6

## A altura física e a pintada não usam sempre a mesma triangulação.
## A mesma interpolação da GPU fornece a cota de apoio, normal e caminho.
func ler(pos: Vector3, face: Face = null) -> Dictionary:
	var resultado := {}
	_amostrar(pos,face,resultado)
	return resultado

func cota(pos: Vector3, face: Face = null) -> float:
	return _amostrar(pos,face,null)

func _amostrar(pos: Vector3, face: Face, resultado: Variant) -> float:
	var v := no.to_local(pos)
	var k := _indice(_celula(v))
	if k<0: return INF
	for j in [k,k+3]:
		var ia := _id(j)
		var ib := _id(j+1)
		var ic := _id(j+2)
		var a := vertices[ia]
		var b := vertices[ib]
		var c := vertices[ic]
		var ab := Vector2(b.x-a.x,b.z-a.z)
		var ac := Vector2(c.x-a.x,c.z-a.z)
		var ad := Vector2(v.x-a.x,v.z-a.z)
		var det := ab.cross(ac)
		if absf(det)<.00001: continue
		var wb := ad.cross(ac)/det
		var wc := ab.cross(ad)/det
		var wa := 1.-wb-wc
		if minf(wa,minf(wb,wc))<-.00001: continue
		var ponto := no.to_global(a*wa+b*wb+c*wc)
		if face:
			var tr := no.global_transform
			face.local = tr.affine_inverse()
			face.origem = Vector2(a.x,a.z)
			face.ab = ab
			face.ac = ac
			face.det = det
			face.alturas = Vector3((tr*a).y,(tr*b).y,(tr*c).y)
			face.pesos = Vector3(wa,wb,wc)
			if normais.is_empty():
				face.normais = Basis(tr.basis.y,tr.basis.y,tr.basis.y)
			else:
				face.normais = tr.basis*Basis(normais[ia],normais[ib],normais[ic])
		if resultado != null:
			var n := Vector3.UP
			if not normais.is_empty():
				n = (normais[ia]*wa+normais[ib]*wb+normais[ic]*wc).normalized()
			var trilho := 0.
			if not cores.is_empty():
				trilho = cores[ia].r*wa+cores[ib].r*wb+cores[ic].r*wc
			resultado.p = ponto
			resultado.n = (no.global_basis*n).normalized()
			resultado.trilho = trilho
			resultado.chao = self
			resultado.altura = a.y*wa+b.y*wb+c.y*wc
			resultado.face = j
		return ponto.y
	return INF

func _gravar(k: int, linha: int) -> void:
	for i in 3:
		var id := _id(k+i)
		var p := vertices[id]
		var n := normais[id] if not normais.is_empty() else Vector3.UP
		var cor := cores[id].r if not cores.is_empty() else 0.
		dados.set_pixel(i,linha,Color(p.x,p.y,p.z,cor))
		dados.set_pixel(i+3,linha,Color(n.x,n.y,n.z,1.))

func _voltar(k: int) -> void:
	var seis := PackedVector3Array()
	for i in 6: seis.append(vertices[_id(k+i)])
	copia.surface_update_vertex_region(0,k*12,seis.to_byte_array())

func atualizar(mapa: Mapa) -> void:
	if not is_instance_valid(no): return
	if ocupadas.is_empty() and tecelao.visible and Engine.get_frames_drawn()>=_preparo:
		tecelao.visible = false
	if mapa.revisao==ultima: return
	ultima = mapa.revisao
	var alvos := {}
	var umido := false
	var area := Rect2(mapa.origem,Vector2.ONE*Mapa.LADO)
	for m in mapa.marcas:
		if m.chao!=self or not area.grow(m.raio).has_point(m.centro): continue
		if m.umida: umido = true
		var p := no.to_local(Vector3(m.centro.x,m.altura,m.centro.y))
		var d := Vector3(m.raio,0.,m.raio)
		var de := _celula(p-d)
		var ate := _celula(p+d)
		var fino: bool = m.tipo!=Mapa.PESO
		var meio := Vector2(p.x,p.z)
		for z in range(de.y,ate.y+1):
			for x in range(de.x,ate.x+1):
				if not fino:
					var canto := primeiro+Vector2(x,z)*passo
					if meio.distance_squared_to(meio.clamp(canto,canto+passo))>m.raio*m.raio: continue
				var k := _indice(Vector2i(x,z))
				if k>=0 and alvos.size()<LIMITE/2: alvos[k] = fino or alvos.get(k,false)
	if not alvos.is_empty():
		# A aldeia também tem pontos abaixo de zero. Só há brilho junto ao
		# mar em uma malha que de fato recebeu pressão em areia molhada.
		var janela := mapa.retangulo()
		janela.w = (.48 if categoria==&"restinga" else .39) if umido else -10000.
		tinta.set_shader_parameter("fx_janela",janela)
	if alvos==ocupadas: return
	for k: int in ocupadas:
		if not alvos.has(k): _voltar(k)
	# A cópia é desindexada. Ocultar cada trecho contíguo em um envio.
	var novas := PackedInt32Array()
	for k: int in alvos:
		if not ocupadas.has(k): novas.append(k)
	novas.sort()
	var inicio := 0
	while inicio<novas.size():
		var fim := inicio+1
		while fim<novas.size() and novas[fim]==novas[fim-1]+6:
			fim += 1
		copia.surface_update_vertex_region(0,novas[inicio]*12,branco.slice(0,(fim-inicio)*72))
		inicio = fim
	var linha := 0
	var mudou := false
	var finas := 0
	var caixa := AABB()
	for fino in [true,false]:
		for k: int in alvos:
			if alvos[k]!=fino: continue
			# Cada célula ocupa duas linhas imutáveis enquanto mantiver o índice.
			var par := linha>>1
			if _linhas[par]!=k:
				_gravar(k,linha)
				_gravar(k+3,linha+1)
				_linhas[par] = k
				mudou = true
			if linha==0: caixa.position = vertices[_id(k)]
			for canto in 6:
				caixa = caixa.expand(vertices[_id(k+canto)])
			linha += 2
		if fino: finas = linha
	if linha>0: lote.custom_aabb = caixa.grow(.27)
	tinta.set_shader_parameter("fx_finas",finas)
	if mudou: textura.update(dados)
	lote.visible_instance_count = linha+3*finas
	tecelao.visible = linha>0
	if ocupadas.is_empty() or alvos.is_empty():
		no.mesh = original if alvos.is_empty() else copia
	ocupadas = alvos

func restaurar() -> void:
	if is_instance_valid(no) and no.mesh==copia: no.mesh = original
	if is_instance_valid(tecelao): tecelao.queue_free()
	ocupadas.clear()
