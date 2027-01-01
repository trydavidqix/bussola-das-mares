extends SkeletonModifier3D

## Última operação do desenho, após "Apoio". O Godot descarta o ajuste
## quando termina de desenhar a pose. Não modifica clipes, repouso, ossos
## relativos, câmera, colisão ou a referência da IK para o passo seguinte.
var sistema: Node
var ator: CharacterBody3D
var apoio: SkeletonModifier3D
var pequeno := false
var contatos: Array[Dictionary] = []
var abaixo := 0.
var ultima := Vector3.INF
var raizes: PackedInt32Array
var _com_espaco := false
var _memoria := 0.

func ligar(fx: Node, corpo: CharacterBody3D, motor: SkeletonModifier3D, mico: bool) -> void:
	sistema = fx
	ator = corpo
	apoio = motor
	pequeno = mico
	_com_espaco = "espaco" in apoio
	var s := apoio.get_skeleton()
	raizes = s.get_parentless_bones()
	for p in apoio.pernas:
		contatos.append({ativo=false, ponto=Vector3.INF, frente=Vector3.FORWARD,
			marca={}, profundidade=0., altura=0., real=Vector3.INF, tipo=&""})
	name = "AssentarNaAreia"
	s.add_child(self)

func soltar() -> void:
	for c in contatos:
		c.ativo = false
		c.marca = {}
	abaixo = 0.
	_memoria = 0.

func _process_modification_with_delta(dt: float) -> void:
	if dt<=0. or not is_instance_valid(sistema) or not is_instance_valid(apoio): return
	if not sistema.ligado or not ator.is_on_floor() or not ator.is_visible_in_tree() \
			or ator.collision_mask==0 or not apoio.active:
		soltar()
		return
	var s := get_skeleton()
	if ultima.distance_squared_to(ator.global_position)>.42: soltar()
	ultima = ator.global_position
	var espaco: Transform3D = apoio.espaco if _com_espaco else s.global_transform
	var rolo: bool = not pequeno and sistema.rolando()
	var total := 0.
	var fundo := -INF
	var n := 0
	for i in contatos.size():
		var c := contatos[i]
		var p: Dictionary = apoio.pernas[i]
		if rolo or not p.ativo:
			c.ativo = false
			continue
		var ponto: Vector3 = p.p
		var ponta: Vector3 = espaco*s.get_bone_global_pose(p.d)*Vector3(p.sola)
		if absf(ponta.y-ponto.y)>.055 or ponta.distance_squared_to(ponto)>.011:
			c.ativo = false
			continue
		if not c.ativo or ponto.distance_squared_to(c.ponto)>.0016:
			c.ponto = ponto
			c.frente = (p.base*Basis(p.repo).inverse()).z if p.has("repo") else espaco.basis.z.normalized()
			c.real = ponta
			c.ativo = sistema.pisar(ator,c,i,int(p.lado),pequeno)
			if not c.ativo: continue
		elif not c.marca.is_empty() and c.marca.lavagem<0.:
			# Manter a pegada, inclusive se o jogador parar por muito tempo.
			if sistema.mapa.tempo-c.marca.inicio>c.marca.duracao*.10:
				c.marca.inicio = sistema.mapa.tempo
				sistema.mapa.alterado = true
		c.real = ponta
		var profundidade: float = c.profundidade
		c.recuo = 0.
		if profundidade>0.:
			if ponta.distance_squared_to(c.ponto)>.000009:
				var d: Dictionary = sistema.piso.amostra(ponta,.24)
				if not d.is_empty(): c.altura = d.p.y
			c.recuo = clampf(profundidade+ponta.y-c.altura,-.09,.16)
		total += c.recuo
		fundo = maxf(fundo,c.recuo)
		n += 1
	if rolo or (not pequeno and sistema.pousando>0. and n==0):
		abaixo = sistema.compressao
	elif n>0:
		abaixo = clampf(total/n,-.04,.04) if pequeno else fundo
		if not pequeno and n>1 and apoio.has_method("_resolver"):
			# Usar a mesma articulação do jogo para o apoio mais alto.
			# O estado de contato e os alvos do próximo quadro ficam intactos.
			for i in contatos.size():
				var c := contatos[i]
				if not c.ativo or abaixo-c.recuo<.0005: continue
				var perna: Dictionary = apoio.pernas[i].duplicate()
				var pe := s.get_bone_global_pose(perna.c)
				perna.alvo = pe.origin+espaco.basis.inverse()*Vector3.UP*(abaixo-c.recuo)
				perna.rot = pe.basis
				perna.peso = 0.
				apoio._resolver(s,perna)
		_memoria = .094
	else:
		_memoria -= dt
		if _memoria<=0.: abaixo = move_toward(abaixo,0.,dt*.4)
	if absf(abaixo)>.0001:
		var deslocamento := s.global_basis.inverse()*Vector3.DOWN*abaixo
		for id in raizes:
			s.set_bone_pose_position(id,s.get_bone_pose_position(id)+deslocamento)
