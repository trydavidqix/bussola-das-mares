extends "../rocks/throws.gd"

func preparar(cena: Node3D) -> void:
	jogo = cena
	pedra = Node3D.new()
	jogo.add_child(pedra)
	for i in 6:
		var tipo := "barril" if i%2==0 else "caixote"
		var obj: Node3D = load("res://world/kit/props/"+tipo+".glb").instantiate()
		jogo.add_child(obj)
		obj.set_meta("tipo",tipo)
		obj.set_meta("malhas",obj.find_children("*","MeshInstance3D",true,false))
		obj.set_meta("inicio",Vector3(3.47 if i%2==0 else -3.47,0,-1.45-3.72*int(i/2)))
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
	var bomba := tipo!="caixote"
	jogo.forte(p,bomba)
	for f in jogo.grupo:
		if f.solido() and f.position.distance_to(p)<(3.15 if bomba else 1.65):
			jogo.atingir(f,3 if bomba else 2,true,true)

func atualizar(dt: float) -> void:
	super(dt)
	for obj in jogo.objetos:
		if obj==mao or obj.get_meta("repor")>0.: continue
		var v: Vector3 = obj.get_meta("v")
		v = v.move_toward(Vector3(jogo.mare.rotation.z*6.,0,0),dt*2.)
		obj.position = jogo.limite(obj.position+v*dt,.74)
		obj.set_meta("v",v)
		jogo.afastar_carga(obj)

