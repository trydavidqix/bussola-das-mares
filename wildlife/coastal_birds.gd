extends "res://wildlife/flock.gd"
## Um único bando em coordenadas mundiais. Usa a posição e a rotação reais de cada ilha.
var local_atual: Node3D
var _reserva: Node3D
var _dados: Dictionary

var _vila: Node3D
var _intervalo := 0.0

func iniciar(vila: Node3D) -> void:
	_vila = vila
	add_to_group(&"aves_costeiras")
	_mudar(vila)

func _physics_process(dt: float) -> void:
	if not is_instance_valid(_vila): return
	_intervalo -= dt
	if _intervalo>0.0: return
	_intervalo = .12
	sincronizar_lugar()

func sincronizar_lugar() -> void:
	if not is_instance_valid(_vila): return
	var alvo := _vila.menino as Node3D
	if not alvo.is_visible_in_tree() and get_viewport().get_camera_3d():
		alvo = get_viewport().get_camera_3d()
	var lugar: Node3D
	if not _vila.dentro:
		if _vila.exterior.is_visible_in_tree() and alvo.global_position.distance_squared_to(_vila.global_position)<3600.0:
			lugar = _vila
		else:
			for ilha: Node3D in get_tree().get_nodes_in_group(&"pousos_aves"):
				if ilha.is_visible_in_tree() and alvo.global_position.distance_squared_to(ilha.global_position)<4096.0:
					lugar = ilha
					break
	if lugar and (not is_instance_valid(local_atual) or local_atual!=lugar):
		_mudar(lugar)
	if _dentro != (lugar == null): dentro(lugar == null)

func _mudar(lugar: Node3D) -> void:
	local_atual = lugar
	var centro := lugar.global_position
	var largura := Vector3(56,40,56)
	var terreno: Callable = _vila.altura
	if lugar!=_vila:
		var cidade := lugar is Cidade
		largura = Vector3(48,40,38) if cidade else Vector3(40,40,32)
		centro = lugar.to_global(Vector3(0,0,9 if cidade else 2))
		var altura: Callable = lugar.ObraCidadeScript.relevo_cidade if cidade else lugar.OBRA.relevo_ilha
		terreno = _altura_mundo.bind(lugar.global_transform.affine_inverse(),altura,centro.y)
	var canto := centro - Vector3(largura.x*.5,5,largura.z*.5)
	preparar(_vila.menino,terreno,AABB(canto,largura),centro.y)

func _altura_mundo(x: float, z: float, inversa: Transform3D, altura: Callable, base: float) -> float:
	var p := inversa*Vector3(x,base,z)
	return base + float(altura.call(p.x,p.z))

# A colisão da ilha usa outra triangulação e não cobre os penhascos decorativos.
# Projetamos as reservas nas faces desenhadas uma vez, ao entrar na ilha.
func _mapear_obstaculos_e_pousos(externos: Array[Vector3]) -> void:
	_costa = local_atual != _vila and not local_atual is Cidade
	super._mapear_obstaculos_e_pousos(externos)
	if local_atual is Cidade:
		_apoios_cais()
	if not _costa: return
	var dados := _dados if local_atual == _reserva else _apoios_da_malha(&"ilha", ["Terreno", "Penhascos", "CaminhoEPorto", "Farol", "Casinha"])
	for ponto: Vector2 in dados.tetos:
		var j := int(ponto.x)
		_mapa_teto[j] = maxf(_mapa_teto[j],ponto.y)
	var opcoes: PackedVector3Array = dados.opcoes.duplicate()
	_dilatar_tetos()
	# Escolher na vizinhança da reserva original, incluindo as vagas para
	# a troca de poleiro. Retirar do conjunto todos os pontos próximos.
	for especie in 2:
		var grupo := _pousos_gaivota if especie==0 else _pousos_passarinho
		for i in grupo.size():
			var origem: Vector3 = grupo[i]
			var melhor := INF
			var escolhido := -1
			for j in opcoes.size():
				var d := origem.distance_squared_to(opcoes[j])
				if d < melhor:
					melhor = d
					escolhido = j
			assert(escolhido >= 0, "Faltam apoios seguros na ilha")
			var alvo := opcoes[escolhido]
			grupo[i] = alvo
			var raio := .78 if especie == 0 else .42
			for j in range(opcoes.size()-1,-1,-1):
				if alvo.distance_squared_to(opcoes[j]) < raio*raio:
					opcoes.remove_at(j)

func _superficie(relevo: TriangleMesh, x: float, z: float) -> float:
	var hit := relevo.intersect_segment(Vector3(x,_area.end.y+8,z),Vector3(x,_mar_y,z))
	return _mar_y if hit.is_empty() else hit.position.y

func _apoio_seco(relevo: TriangleMesh, p: Vector3) -> bool:
	# Borda do corpo, com folga para o giro e a respiração. O segundo
	# anel impede uma descida rente a um degrau ou ao lado de uma parede.
	for i in 8:
		var d := Vector2.from_angle(i*TAU/8.)
		if absf(_superficie(relevo,p.x+d.x*.25,p.z+d.y*.25) - (p.y-.009)) > .060:
			return false
		if _superficie(relevo,p.x+d.x*.55,p.z+d.y*.55) > p.y+.13:
			return false
	return true

# No cais o chão natural passa por baixo das lajes. Usar as faces visíveis
# também quando o desnível é pequeno demais para contar como obstáculo.
# Só mudam as reservas, sem alterar o mapa de voo ou a colisão da cidade.
func _apoios_cais() -> void:
	var dados := _apoios_da_malha(&"cais", ["Calcada", "MuralhaCais", "Molhes", "AderecosCais"])
	var opcoes := PackedVector3Array()
	for p: Vector4 in dados.opcoes:
		if _teto_em(p.x,p.z,true) > p.y+.22 or _piso_bilinear(p.x,p.z) > p.y-.010: continue
		opcoes.append(Vector3(p.x,p.w,p.z))

	# Primeiro preservar cada lugar que já tem apoio na vertical.
	# Depois remanejar só os restantes. Os índices livres também participam.
	var grupos := [_pousos_gaivota, _pousos_passarinho]
	var faltam: Array[Vector2i] = []
	for especie in 2:
		var banco: PackedVector3Array = grupos[especie]
		for i in banco.size():
			var proximo := _vaga_mais_perto(opcoes,banco[i])
			if proximo>=0 and banco[i].distance_squared_to(opcoes[proximo])<.25:
				banco[i] = opcoes[proximo]
				opcoes.remove_at(proximo)
			else:
				faltam.append(Vector2i(especie,i))
	for chave in faltam:
		var banco: PackedVector3Array = grupos[chave.x]
		var proximo := _vaga_mais_perto(opcoes,banco[chave.y])
		if proximo<0:
			push_error("Sem vagas suficientes no cais")
			return
		banco[chave.y] = opcoes[proximo]
		opcoes.remove_at(proximo)

# As pontas dos dedos, com a escala máxima da gaivota, ficam até 6 cm
# do eixo. Usar o ponto mais alto dessa área e rejeitar frestas ao redor.
func _altura_dos_pes(cais: TriangleMesh, p: Vector3) -> float:
	var topo := p.y
	for i in 16:
		var d := Vector2.from_angle(i*TAU/16.)
		if i%2==0 and _superficie(cais,p.x+d.x*.30,p.z+d.y*.30)>p.y+.04:
			return INF
		var h := _superficie(cais,p.x+d.x*.06,p.z+d.y*.06)
		if absf(h-p.y)>.005: return INF
		topo = maxf(topo,h)
		if absf(_superficie(cais,p.x+d.x*.09,p.z+d.y*.09)-p.y)>.009:
			return INF
	return topo + .0005

func _vaga_mais_perto(opcoes: PackedVector3Array, p: Vector3) -> int:
	var indice := -1
	var melhor := INF
	for j in opcoes.size():
		var d := p.distance_squared_to(opcoes[j])
		if d < melhor:
			melhor = d
			indice = j
	return indice

# Só a projeção na malha é fixa. Os raios contra o mundo, os obstáculos
# e a atribuição das vagas continuam sendo calculados a cada entrada.
const APOIOS := "res://wildlife/apoios_costeiros.res"

func _apoios_da_malha(lugar: StringName, nomes: Array) -> Dictionary:
	var faces := PackedVector3Array()
	for nome: String in nomes:
		var m := local_atual.get_node(nome) as MeshInstance3D
		faces.append_array(m.global_transform * m.mesh.get_faces())
	var chave := hash([_area, _mx, _mz, _mar_y, faces])
	if ResourceLoader.exists(APOIOS):
		var banco := load(APOIOS) as Resource
		if banco and banco.has_meta(lugar):
			var res: Dictionary = banco.get_meta(lugar)
			if res.chave == chave:
				return res
	return _medir_ilha(faces, chave) if lugar == &"ilha" else _medir_cais(faces, chave)

func _medir_ilha(faces: PackedVector3Array, chave: int) -> Dictionary:
	var relevo := TriangleMesh.new()
	relevo.create_from_faces(faces)
	var tetos := PackedVector2Array()
	var opcoes := PackedVector3Array()
	# Amostras de meio metro para os obstáculos. As aves usam apenas o mapa
	# já dilatado em voo, sem lançar raios em cada quadro.
	var area_seca := _area.grow(-1.0)
	for iz in range(2, 2*_mz-2):
		var z := _mapa_min_z + iz*.5
		for ix in range(2, 2*_mx-2):
			var x := _mapa_min_x + ix*.5
			var h := _superficie(relevo,x,z)
			if h < _mar_y+.15: continue
			var j := ((iz+1)>>1)*_mx + ((ix+1)>>1)
			tetos.append(Vector2(j,h))
			var p := Vector3(x,h+.009,z)
			if area_seca.has_point(p) and _apoio_seco(relevo,p):
				opcoes.append(p)
	return {"chave": chave, "tetos": tetos, "opcoes": opcoes}


func _medir_cais(faces: PackedVector3Array, chave: int) -> Dictionary:
	var cais := TriangleMesh.new()
	cais.create_from_faces(faces)
	var opcoes := PackedVector4Array()
	var nivel: float = _mar_y + Cidade.ObraCidadeScript.Y_CAIS
	# Uma vaga por metro. Afastar dos telhados, caixotes, degraus e juntas
	# de tábuas que deixariam um pé no ar ao mudar o rumo do pouso.
	for iz in range(2, int(_area.size.z)-1):
		var z := _area.position.z + iz
		for ix in range(2, int(_area.size.x)-1):
			var x := _area.position.x + ix
			var h := _superficie(cais,x,z)
			if h < nivel-.14 or h > nivel+.02: continue
			var apoio := _altura_dos_pes(cais, Vector3(x,h,z))
			if is_finite(apoio):
				opcoes.append(Vector4(x,h,z,apoio))
	return {"chave": chave, "opcoes": opcoes}
