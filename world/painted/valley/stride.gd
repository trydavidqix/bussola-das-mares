extends RefCounted

# A animação de Criaturas é feita no lugar. Durante o apoio, o dedo que
# encostou não deve acompanhar o deslocamento nem o giro da cápsula.
const CICLO := {"andar":.46656,"correr":.7992}
const APOIO := {"andar":.606,"correr":.397}
var j: Jogador
var esq: Skeleton3D
var player: AnimationPlayer
var pernas: Array[Perna] = []
var anterior := Vector3.ZERO
var clipe := ""
var consulta := PhysicsRayQueryParameters3D.new()
var mundo: PhysicsDirectSpaceState3D

class Perna:
	var coxa: int
	var canela: int
	var meta: int
	var pe: int
	var repouso: Transform3D
	var fixa := false
	var alvo := Transform3D.IDENTITY
	var soltura := Transform3D.IDENTITY
	var apoio := Vector3.ZERO
	var sola: Array[Vector3] = []
	var poses := {}

func _init(jogador: Jogador, bebe: Node3D, animador: AnimationPlayer) -> void:
	j = jogador
	anterior = j.global_position
	player = animador
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	player.advance(0.)
	esq = bebe.find_children("*","Skeleton3D",true,false)[0]
	var malha: MeshInstance3D = bebe.find_children("*","MeshInstance3D",true,false)[0]
	var pontos: PackedVector3Array = malha.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for lado: String in ["Left","Right"]:
		var p := Perna.new()
		p.pe = esq.find_bone(lado+"Foot")
		p.meta = esq.get_bone_parent(p.pe)
		p.canela = esq.get_bone_parent(p.meta)
		p.coxa = esq.get_bone_parent(p.canela)
		p.repouso = esq.get_bone_global_rest(p.pe)
		_sola(p,pontos)
		pernas.append(p)
	consulta.collision_mask = 1
	consulta.exclude = [j.get_rid()]

# Guarda a base real das duas garras, que não são simétricas no GLB.
func _sola(p: Perna, pontos: PackedVector3Array) -> void:
	var baixo := INF
	var eleitos: Array[Vector3] = []
	for v in pontos:
		if v.y>.046 or signf(v.x)!=signf(p.repouso.origin.x): continue
		baixo = minf(baixo,v.y)
		eleitos.append(v)
	var inversa := p.repouso.affine_inverse()
	var meio := Vector3.ZERO
	for v in eleitos: meio += v
	meio /= eleitos.size()
	meio.y = baixo
	p.apoio = inversa*meio
	for v in eleitos: p.sola.append(inversa*v)

func _piso(ponto: Vector3) -> Dictionary:
	consulta.from = Vector3(ponto.x,j.global_position.y+.37,ponto.z)
	consulta.to = consulta.from-Vector3.UP*.95
	return mundo.intersect_ray(consulta)

func _plantar(perna: Perna, natural: Transform3D) -> Transform3D:
	var base := esq.global_basis*perna.repouso.basis
	var rumo := natural.origin+base*perna.apoio
	var contato := _piso(rumo)
	# Quando a garra livre passaria da borda, pousa na madeira junto
	# ao centro de massa, em vez de procurar o fundo do rio.
	for passo in range(1,6):
		if not contato.is_empty() and contato.normal.y>.65 and absf(contato.position.y-j.global_position.y)<.22: break
		contato = _piso(rumo.lerp(j.global_position,passo*.2))
	if contato.is_empty(): return natural
	var ponto: Vector3 = contato.position
	var normal: Vector3 = contato.normal
	if normal.y<.65: normal = Vector3.UP
	var giro := Basis(Quaternion(Vector3.UP,normal))
	var alvo := Transform3D(giro*base,ponto-(giro*base)*perna.apoio)
	# Na emenda da tora com a margem, o contato pode ser no meio de
	# qualquer unha. Avalia a base inteira só no instante de pousar.
	var subir := -INF
	for v in perna.sola:
		var q := alvo*v
		var apoio := _piso(q)
		if not apoio.is_empty() and apoio.normal.y>.0:
			subir = maxf(subir,apoio.position.y-q.y)
	if is_finite(subir): alvo.origin.y += clampf(subir,-.035,.19)
	return alvo

func _dobrar(p: Perna, pe: Transform3D, alvo: Transform3D) -> void:
	# A perna do filhote tem metatarso. Preserva o ângulo do tornozelo
	# e resolve coxa e canela no plano de flexão do clipe.
	var t := esq.get_bone_global_pose(p.coxa)
	var b := esq.get_bone_global_pose(p.canela)
	var c := esq.get_bone_global_pose(p.meta)
	var destino := esq.global_transform.affine_inverse()*alvo
	var novo := destino*pe.affine_inverse()*c
	var ab := b.origin-t.origin
	var bc := c.origin-b.origin
	var ac := (c.origin-t.origin).normalized()
	var d := novo.origin-t.origin
	var l := maxf(.001,d.length())
	var u := d/l
	var curvatura := ab.slide(ac)
	if curvatura.length_squared()<.000001: curvatura = Vector3.BACK
	var dobrar := curvatura.slide(u).normalized()
	var alcance := ab.length()+bc.length()
	var proj := (ab.length_squared()-bc.length_squared()+l*l)/(2.*l)
	var arco := sqrt(maxf(0.,ab.length_squared()-proj*proj))
	if l>=alcance:
		proj = l*ab.length()/alcance
		arco = .0
	var joelho := t.origin+u*proj+dobrar*arco
	t.basis = Basis(Quaternion(ab.normalized(),(joelho-t.origin).normalized()))*t.basis
	b.basis = Basis(Quaternion(bc.normalized(),(novo.origin-joelho).normalized()))*b.basis
	b.origin = joelho
	esq.set_bone_global_pose(p.coxa,t)
	esq.set_bone_global_pose(p.canela,b)
	esq.set_bone_global_pose(p.meta,novo)
	esq.set_bone_global_pose(p.pe,destino)

func _colocar(p: Perna, fase: float, limite: float, mudou: bool) -> void:
	for id: int in [p.coxa,p.canela,p.meta,p.pe]:
		p.poses[id] = esq.get_bone_pose(id)
	var pe := esq.get_bone_global_pose(p.pe)
	var real := esq.global_transform*pe
	if fase<limite:
		if not p.fixa or mudou: p.alvo = _plantar(p,real)
		p.fixa = true
		_dobrar(p,pe,p.alvo)
	else:
		if p.fixa:
			p.fixa = false
			p.soltura = p.alvo*real.affine_inverse()
		var voo := inverse_lerp(limite,1.,fase)
		var livre := real
		# Inclinações e a transição da margem para o tronco também
		# afetam a parte aérea do movimento.
		var chao := _piso(real*p.apoio)
		if not chao.is_empty():
			livre.origin.y += clampf(chao.position.y-j.global_position.y,-.16,.19)
		var soltar := smoothstep(.0,.68,voo)
		_dobrar(p,pe,(p.soltura*real).interpolate_with(livre,soltar))

func reposicionar() -> void:
	anterior = j.global_position
	player.play("parado",0.)
	for p in pernas:
		p.fixa = false
		p.soltura = Transform3D.IDENTITY
	atualizar(0.,true,true)

func atualizar(dt: float, pousado: bool, locomocao: bool) -> void:
	var delta := j.global_position-anterior
	anterior = j.global_position
	var metros := Vector2(delta.x,delta.z).length()
	var velocidade := metros/maxf(dt,.001)
	for p in pernas:
		for id: int in p.poses: esq.set_bone_pose(id,p.poses[id])
		p.poses.clear()
	if locomocao:
		var novo := "parado" if velocidade<.045 else ("andar" if velocidade<1.6 else "correr")
		if player.assigned_animation!=novo:
			var u := player.current_animation_position/maxf(.001,player.current_animation_length) if player.is_playing() else .0
			player.play(novo,.10)
			if clipe in CICLO and novo in CICLO: player.seek(u*player.current_animation_length,true)
		player.speed_scale = 1.
	var atual := player.assigned_animation
	var mudou := clipe!=atual
	clipe = atual
	var tempo := dt
	if atual in CICLO: tempo = metros*player.current_animation_length/float(CICLO[atual])
	player.advance(tempo)
	if not pousado or j.estado==Jogador.Estado.NADANDO:
		for p in pernas: p.fixa = false
		return
	mundo = j.get_world_3d().direct_space_state
	var fase := .0
	if atual in CICLO: fase = player.current_animation_position/maxf(.001,player.current_animation_length)
	for lado in 2:
		_colocar(pernas[lado],fposmod(fase+lado*.5,1.),float(APOIO.get(atual,1.)),mudou)
