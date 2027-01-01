extends RefCounted
## Não captura eventos. A conversa, a troca de personagem e a escalada continuam
## sendo decididas pelo jogo antes de processar o contato com uma peça.
const Peca := preload("piece.gd")
var espera := 0.
var contato := -1.
var anterior := Vector3.ZERO
var encostado: StaticBody3D
var alvo: Peca


func registrar() -> void:
	Entradas.garantir_acoes()
	if not InputMap.has_action(&"bater"): InputMap.add_action(&"bater")
	var clique := InputEventMouseButton.new()
	clique.button_index = MOUSE_BUTTON_LEFT
	var x := InputEventJoypadButton.new()
	x.device = -1
	x.button_index = JOY_BUTTON_X
	for evento in [clique, x]:
		if not InputMap.action_has_event(&"bater", evento): InputMap.action_add_event(&"bater", evento)
	for acao in InputMap.get_actions():
		if acao == &"bater": continue
		for e in InputMap.action_get_events(acao):
			if e is InputEventKey and (e.keycode == KEY_F or e.physical_keycode == KEY_F): return
	var f := InputEventKey.new()
	f.physical_keycode = KEY_F
	if not InputMap.action_has_event(&"bater", f): InputMap.action_add_event(&"bater", f)


func livre(s: Node3D, j: Jogador) -> bool:
	if not j.is_visible_in_tree() or not j.is_physics_processing() or not j.can_process(): return false
	if j.estado not in [Jogador.Estado.PARADO, Jogador.Estado.ANDANDO, Jogador.Estado.CORRENDO]: return false
	var cap := s.get_parent().get_parent()
	if not cap: return false
	if cap.get("_falando") == true or cap.get("aberto") == true or cap.get("em_cena") == true: return false
	var dupla: Node = cap.get("dupla")
	if dupla and (not dupla.ativa or dupla._voando or dupla.atual() != &"menino"): return false
	if cap.get("historia") and cap.historia.get("em_cena") == true: return false
	return true


func ocupado() -> bool:
	return espera > 0. or contato >= 0. or anterior.length_squared() > .01 or is_instance_valid(encostado)


func passo(s: Node3D, j: Jogador, dt: float) -> void:
	espera = maxf(0., espera - dt)
	var v := anterior
	anterior = j.velocity
	if not livre(s, j):
		contato = -1.
		encostado = null
		if s.aviso: s.aviso.hide()
		return
	var de := s.to_local(j.global_position)
	var dir := (s.global_basis.inverse() * j.direcao_frente()).normalized()
	if contato >= 0.:
		contato -= dt
		if contato <= 0.:
			contato = -1.
			if alvo and not alvo.quebrou and alvo == s.alvo(de, dir):
				s.atingir(alvo, dir, de + dir * .55 + Vector3.UP * .78)
			alvo = null
	var tocou: StaticBody3D
	for i in j.get_slide_collision_count():
		var colisao := j.get_slide_collision(i)
		if absf(colisao.get_normal().y) > .5: continue
		var objeto := colisao.get_collider() as StaticBody3D
		if not objeto or not str(objeto.name).begins_with("Balcao_"): continue
		tocou = objeto
		if tocou != encostado and -v.dot(colisao.get_normal()) > j.velocidade_andar * 1.12:
			for p in s.bancas:
				if p.estrutura == tocou:
					s.atingir(p, dir, s.to_local(colisao.get_position()), true)
		break
	encostado = tocou
	if espera > 0. or not Input.is_action_just_pressed(&"bater"): return
	var cap := s.get_parent().get_parent()
	if Input.is_action_pressed(&"agir") and cap.has_method("pista") and cap.pista() != "": return
	alvo = s.alvo(de, dir)
	if not alvo: return
	var anim := j.get_node_or_null("Animador")
	if anim:
		for clipe: StringName in [&"bater", &"soco", &"pegar", &"acenar"]:
			if anim.resolver_clipe(clipe) == clipe:
				anim.gesto(clipe, .47)
				break
	contato = .19
	espera = .49
