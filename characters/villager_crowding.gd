extends RefCounted
## Só há deslocamento social durante um passeio livre. A história usa zero ou um destino.
const GRUPO := &"moradores_vizinhos"
var roda: Array[Morador] = []
var centro := Vector3.ZERO
var lugar := Vector3.ZERO
var _fim := 0.0
var _descanso := 0.0
var _ver := 0.0
var _passo := 0.0
var _lado := Vector3.ZERO
var _ceder := 0.0
var _atento: Morador
var _lembrar := 0.0
var _vizinhos: Array[Morador] = []

func _livre(m: Morador) -> bool:
	return m.pontos_passeio.size() >= 2 and not m.sentado and m.is_visible_in_tree() and m.can_process() and m.is_physics_processing()

func _perto(m: Morador, n: Morador) -> bool:
	return is_instance_valid(n) and n.is_inside_tree() and n.is_visible_in_tree() and n.can_process() and absf(m.global_position.y - n.global_position.y) < .65

func _piso(m: Morador, p: Vector3) -> bool:
	var raio := PhysicsRayQueryParameters3D.create(p + .30*Vector3.UP, p - .29*Vector3.UP, 1, [m.get_rid()])
	var hit := m.get_world_3d().direct_space_state.intersect_ray(raio)
	return not hit.is_empty() and not hit.collider is CharacterBody3D and hit.normal.y > .84

func _caminho(m: Morador, alvo: Vector3) -> bool:
	var d := alvo - m.global_position
	d.y = 0
	if d.length() > 2.85 or m.test_move(m.global_transform.translated(Vector3.UP*.06), d):
		return false
	var passos := maxi(1, ceili(d.length()/.45))
	for i in passos:
		if not _piso(m, m.global_position + d * (float(i+1)/passos)): return false
	return true

func _convidar(m: Morador, j: Node3D) -> void:
	# Uma pausa em comum. Não reescreve a rota e não agrega pessoas de outra rua.
	var grupo: Array[Morador] = [m]
	for n in _vizinhos:
		if not _livre(n) or n._timer_pausa <= 0 or n._timer_aceno > 0: continue
		if not n.convivio.roda.is_empty() or n.convivio._descanso > 0: continue
		if j and n.global_position.distance_to(j.global_position) < n.distancia_olhar: continue
		if n.global_position.distance_to(m.global_position) > 6.7: continue
		grupo.append(n)
		if grupo.size() == 3: break
	if grupo.size() < 2: return
	var alvo := Vector3.ZERO
	for n in grupo: alvo += n.global_position
	alvo /= grupo.size()
	var radial := (m.global_position - alvo) * Vector3(1,0,1)
	if radial.length() < .1: return
	# Numa rampa curta, manter os pés nos dois patamares durante a conversa.
	if grupo.size()==2 and absf(grupo[0].global_position.y - grupo[1].global_position.y)>.34:
		var alto := 1.0 if grupo[0].global_position.y > grupo[1].global_position.y else -1.0
		alvo += radial.normalized()*.56*alto
		radial = radial.normalized()*1.08
	else:
		radial = radial.normalized()*.87
	var arco := TAU/grupo.size()
	if grupo.size()==3 and radial.rotated(Vector3.UP,arco).dot(grupo[1].global_position-alvo) < radial.rotated(Vector3.UP,-arco).dot(grupo[1].global_position-alvo):
		arco = -arco
	var postos: Array[Vector3] = []
	var duracao := 4.0
	for i in grupo.size():
		var posto := alvo + radial.rotated(Vector3.UP, arco*i)
		var n := grupo[i]
		if not _caminho(n, posto): return
		postos.append(posto)
		duracao = maxf(duracao, 3.4 + n.global_position.distance_to(posto)/maxf(.1,minf(.95,n.velocidade_andar)))
	for i in grupo.size():
		var c = grupo[i].convivio
		c.roda = grupo.duplicate()
		c.centro = alvo
		c.lugar = postos[i]
		c._fim = duracao
		grupo[i]._timer_pausa = 0

func atualizar(m: Morador, j: Node3D, dist: float, dt: float) -> void:
	_ver -= dt
	_descanso -= dt
	_fim -= dt
	_ceder -= dt
	_lembrar -= dt
	if not roda.is_empty():
		var sair := _fim <= 0 or not _livre(m) or dist < m.distancia_acenar
		for n in roda:
			if not _perto(m,n) or not _livre(n) or n.convivio.roda.is_empty(): sair = true
		if sair:
			roda.clear()
			_descanso = 18
	if _ver > 0: return
	_ver = .15
	_vizinhos.clear()
	var melhor := 3.1
	for n: Morador in m.get_tree().get_nodes_in_group(GRUPO):
		if m == n or not _perto(m,n): continue
		var r := n.global_position - m.global_position
		var d := r.length()
		if d > 7: continue
		_vizinhos.append(n)
		if d < melhor and m.direcao_frente().dot(r.normalized()) > -.2 and (_lembrar <= 0 or n == _atento):
			_atento = n
			_lembrar = .52
			melhor = d
	if _livre(m) and roda.is_empty() and _descanso <= 0 and m._timer_pausa > 0 and dist > m.distancia_olhar:
		_convidar(m,j)

func olhar(m: Morador) -> void:
	if _lembrar > 0 and _perto(m,_atento):
		m.olhar_para = _atento.global_position + Vector3.UP*1.43

func desviar(m: Morador, j: Node3D, v: Vector3, dt: float) -> Vector3:
	if not _livre(m) or not m.is_on_floor(): return v
	var ajuste := Vector3.ZERO
	var frente := v.normalized()
	for n in _vizinhos:
		if not _perto(m,n): continue
		var r := (n.global_position - m.global_position)*Vector3(1,0,1)
		var d := r.length()
		if d < .98: ajuste -= r.normalized()*(.98-d)*3.2
		if n not in roda and d < 1.95 and frente.dot(r) > .05 and absf(frente.cross(r).y) < .86 and (v-n.velocity).dot(r) > .05:
			# Em encontro frontal cada um toma a própria direita.
			if _ceder <= 0:
				_lado = frente.cross(Vector3.UP)
				_ceder = .45
			ajuste -= v * clampf((1.6-d)*.75,0,.8)
	if j and absf(j.global_position.y - m.global_position.y) < .85:
		var r := (j.global_position - m.global_position)*Vector3(1,0,1)
		var passo := (j as CharacterBody3D).velocity*Vector3(1,0,1) if j is CharacterBody3D else Vector3.ZERO
		var rumo := -passo.normalized() if passo.length() > .35 else frente
		if _ceder <= 0 and r.length() < clampf(.65+passo.length()*.58,1.55,3.8) and rumo.dot(r) > .02 and absf(rumo.cross(r).y)<.82:
			_lado = rumo.cross(Vector3.UP)
			if _lado.dot(r) > .05: _lado = -_lado
			_ceder = .55
		if r.length() < 1.0: ajuste -= r.normalized()*(1.0-r.length())*3
	if _ceder > 0: ajuste += _lado*1.55
	if ajuste.is_zero_approx(): return v
	var atual := Vector3(m.velocity.x,0,m.velocity.z)
	var alvo := (v + ajuste).limit_length(maxf(1.35,m.velocidade_andar))
	if not _piso(m,m.global_position+alvo.normalized()*.45): alvo = Vector3.ZERO
	return atual.move_toward(alvo,m.aceleracao*dt)

func afastar_aves(m: Morador, avancou: float) -> void:
	if not m.is_visible_in_tree() or not m.is_on_floor() or avancou < .002: return
	_passo -= avancou
	if _passo > 0: return
	_passo = .43
	for b: Bando in m.get_tree().get_nodes_in_group(&"aves_costeiras"):
		if b.is_visible_in_tree() and b.is_processing() and b._area.has_point(m.global_position):
			b.assustar(m.global_position,1.65)
