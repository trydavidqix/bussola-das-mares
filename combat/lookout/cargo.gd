extends "../rocks/throws.gd"

func preparar(cena: Node3D) -> void:
	jogo = cena
	pedra = Node3D.new()
	jogo.add_child(pedra)
	for i in 5:
		var tipo := "barril" if i<2 else "pedra"
		var obj: Node3D = load("res://world/kit/pieces/rocha_pequena_1.glb" if i>=2 else "res://world/kit/props/"+tipo+".glb").instantiate()
		jogo.add_child(obj)
		obj.set_meta("tipo",tipo)
		obj.set_meta("malhas",obj.find_children("*","MeshInstance3D",true,false))
		obj.set_meta("inicio",[Vector3(2,0,8),Vector3(-4,0,1),Vector3(3,2.4,-7),Vector3(-4,2.4,-7),Vector3(0,2.4,-6.5)][i])
		jogo.objetos.append(obj)
		if tipo=="barril":
			var pavio: Node3D = jogo.luta._chama()
			pavio.position.y = .91
			obj.add_child(pavio)

func alvo() -> Vector3:
	var inimigo = jogo.escolher()
	if inimigo: return inimigo.position+Vector3.UP*.82
	return jogo.menino.position+jogo.menino.direcao_frente()*5.

func acertar(p: Vector3, tipo: String) -> void:
	ultimo = tipo
	jogo.alerta()
	var bomba := tipo=="barril"
	jogo.forte(p,bomba)
	if bomba: jogo.romper()
	for f in jogo.grupo:
		if f.solido() and f.position.distance_to(p)<(3.15 if bomba else 1.65):
			jogo.atingir(f,3 if bomba else 2,true,true)

