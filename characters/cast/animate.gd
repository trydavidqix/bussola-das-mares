extends "res://characters/animator.gd"
## Só para Morador. O percurso de física continua sendo o do jogo.
func vincular() -> void:
	personagem = get_parent()
	corpo = personagem.get_node("Corpo")
	reprodutor = corpo.anim
	ativar_elastico = false
	ativar_inclinacao = false
	set_physics_process(false)

func passo_de(clipe: StringName) -> float:
	return corpo.passo(clipe)

func _process(dt: float) -> void:
	if not reprodutor.has_animation_library(&""):
		clipe_atual = &""
		return
	_timer_acenar = maxf(0.,_timer_acenar-dt)
	var vel := _obter_velocidade_plana()
	var acao := _escolher_clipe_logico()
	if acao == &"andar" and vel >= (1.90 if clipe_atual==&"correr" else 2.26): acao = &"correr"
	if acao == &"sentar":
		if clipe_atual == &"sentado" or (clipe_atual == &"sentar" and not reprodutor.is_playing()): acao = &"sentado"
	velocidade_clipe_min = 0.
	velocidade_clipe_max = 8.
	_atualizar_reproducao(acao,vel)
