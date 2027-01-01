## Virar o corpo para onde se anda, igual para o menino, o mico e os moradores.
extends CharacterBody3D

@export var velocidade_giro: float = 12.0
var angulo_frente: float = 0.0

func _virar_para(direcao: Vector3, delta: float) -> void:
	var plana := Vector2(direcao.x, direcao.z)
	if plana.length_squared() < 0.0001:
		return
	var alvo: float = atan2(-direcao.x, -direcao.z)
	angulo_frente = lerp_angle(angulo_frente, alvo, 1.0 - exp(-velocidade_giro * delta))
