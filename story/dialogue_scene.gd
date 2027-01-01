@abstract
extends Node3D

@abstract func objetivo() -> void


var vila: Node3D
var dupla := Dupla.new()
var _falando := false
func em_festa() -> bool: return false


func _quem() -> CharacterBody3D: return vila.mico if dupla.atual() == &"mico" else vila.menino


func _conversa(sim: bool) -> void:
	_falando = sim; objetivo()
	vila.menino.set_physics_process(not sim and dupla.atual() == &"menino"); vila.menino.velocity = Vector3.ZERO; vila.menino.velocidade_plana = 0.0
	if sim: vila.menino._definir_estado(Jogador.Estado.PARADO)
	if dupla._controle_mico != null: dupla._controle_mico.set_physics_process(not sim and dupla.atual() == &"mico")
	dupla.set_physics_process(not sim); dupla.set_process_unhandled_input(not sim)
