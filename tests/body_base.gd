extends SceneTree

var feitos: int = 0
var falhas: int = 0
func ver(cond: bool, nome: String) -> void:
	feitos += 1
	if not cond:
		falhas += 1
		printerr("FALHOU: ", nome)


func _soltar_tudo() -> void:
	for acao: StringName in [
		&"mover_esquerda", &"mover_direita", &"mover_frente", &"mover_tras",
		&"saltar", &"correr", &"agir",
	]:
		if InputMap.has_action(acao):
			Input.action_release(acao)


func _limpar(cena: Node) -> void:
	cena.queue_free()
	await process_frame
