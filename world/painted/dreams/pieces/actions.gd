extends Node3D
func girar(indice:int, graus:float, aceso:bool):
	var disco = get_node("Discos/Disco"+str(indice))
	disco.rotation_degrees.z += graus
	var sinal = disco.get_node("Sinal")
	if not sinal.material_override:
		sinal.material_override = sinal.mesh.surface_get_material(0).duplicate()
	sinal.material_override.emission_enabled = aceso
	sinal.material_override.emission = Color("ffbe48")
	sinal.material_override.emission_energy_multiplier = 2.4

func abrir(fracao:float):
	var t = clampf(fracao,0.,1.)
	$Discos.position.y = 1.77 + 2.18 * minf(t*2.,1.)
	$Discos.position.z = .18 + .63 * minf(t*2.,1.)
	$Discos.scale = Vector3.ONE * (1. - .51 * minf(t*2.,1.))
	$Esquerda.position.x = -1.49 * maxf(t*2.-1.,0.)
	$Direita.position.x = -$Esquerda.position.x

func afastar(fracao:float):
	$Pedra.position.x = 3.8*clampf(fracao,0.,1.)

func soltar(nome:String):
	var fruto = get_node(nome)
	fruto.freeze = false
	fruto.sleeping = false
	fruto.apply_central_impulse(Vector3(.23,0,.4))
	return fruto

