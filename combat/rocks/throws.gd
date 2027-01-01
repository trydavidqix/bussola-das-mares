extends RefCounted
var jogo
var mao: Node3D
var pedra: Node3D
var voos := []
var devolvendo := false
var voltou := 0.
var origem := Vector3.ZERO
var explosao := 0.
var ultimo := ""
var pedido := 0.

func preparar(cena: Node3D) -> void:
	jogo = cena
	pedra = preload("res://world/kit/pieces/rocha_pequena_1.glb").instantiate()
	jogo.add_child(pedra)
	pedra.scale = Vector3.ONE*.46
	for i in 12:
		var tipo: String = ["barril","caixote","pedra"][i%3]
		var obj: Node3D = load("res://world/kit/pieces/rocha_pequena_1.glb" if tipo=="pedra" else "res://world/kit/props/"+tipo+".glb").instantiate()
		jogo.add_child(obj)
		obj.set_meta("tipo",tipo)
		obj.set_meta("malhas",obj.find_children("*","MeshInstance3D",true,false))
		obj.set_meta("inicio",jogo.solo(jogo.CENTRO+Vector3.BACK.rotated(Vector3.UP,i*TAU/12.+.23)*(5.2 if i%2==0 else 4.2)))
		jogo.objetos.append(obj)
		if tipo=="barril":
			var pavio: Node3D = jogo.luta._chama()
			pavio.position.y = .91
			obj.add_child(pavio)

func limpar() -> void:
	mao = null
	ultimo = ""
	voos.clear()
	pedra.hide()
	devolvendo = false
	explosao = 0.
	pedido = 0.
	for obj in jogo.objetos: repor(obj)

func repor(obj: Node3D) -> void:
	obj.position = obj.get_meta("inicio")
	obj.rotation = Vector3.ZERO
	obj.set_meta("v",Vector3.ZERO)
	obj.set_meta("repor",0.)
	obj.scale = Vector3.ONE*(.36 if obj.get_meta("tipo")=="pedra" else .72)
	obj.show()

func pegar() -> void:
	var melhor := 2.45
	for obj in jogo.objetos:
		if not obj.visible or obj.get_meta("repor")>0.: continue
		var d: float = jogo.menino.position.distance_to(obj.position)
		if d<melhor:
			melhor = d
			mao = obj
	if mao:
		mao.set_meta("v",Vector3.ZERO)
		mao.scale = Vector3.ONE*(.28 if mao.get_meta("tipo")=="pedra" else .49)
		jogo.luta.empunhar(&"maos")
		jogo.som.tocar("passo",1.3)

func alvo() -> Vector3:
	var lado: Vector3 = (jogo.menino.position-jogo.fera.position).slide(Vector3.UP).normalized()
	return jogo.fera.position+lado*1.92+Vector3.UP*(1.35-jogo.queda*.14)

func arco(de: Vector3, ate: Vector3, u: float) -> Vector3:
	return de.lerp(ate,u)+Vector3.UP*4.*u*(1.-u)*(.55+de.distance_to(ate)*.14)

func soltar() -> void:
	if not mao: return
	voos.append([mao,mao.position,alvo(),0.,clampf(mao.position.distance_to(alvo())/13.,.32,1.)])
	SomDaCena.tocar("arremesso",mao.global_position)
	mao.set_meta("repor",2.5)
	mao = null
	jogo.luta.empunhar(&"espada")

func devolver() -> void:
	origem = pedra.position
	voltou = 0.
	devolvendo = true

func acertar(p: Vector3, tipo: String) -> void:
	var a = jogo.a
	ultimo = tipo
	var bomba := tipo=="barril"
	if bomba: explosao = .65
	jogo.forte(p,bomba)
	SomDaCena.tocar("madeira_quebra" if tipo in ["barril","caixote"] else "pedra_impacto",p)
	if p.distance_to(alvo())>3.1 or a.estado<a.BUSCAR or a.estado>=a.DERROTA: return
	if a.estado in [a.BUSCAR,a.AVISO,a.GOLPE] and (bomba or tipo=="devolvida"):
		jogo._zona(false)
		jogo.altura = 0.
		jogo.fera.position = jogo.solo(jogo.fera.position)
		jogo.dupla = false
		jogo.inclinacao = jogo.fera.rotation.y
		a.tombar()
	elif a.ferir(2):
		jogo.reacao = .2

func atualizar(dt: float) -> void:
	var a = jogo.a
	explosao = maxf(0.,explosao-dt)
	if pedido>0. and not jogo.montado and not jogo.luta.ocupado() and jogo.saida<=0.:
		if mao: jogo.luta.comecar(&"arremesso")
		else: pegar()
		pedido = 0.
	pedido -= dt
	if mao:
		mao.position = jogo.luta._coco.global_position-Vector3.UP*.1
		mao.rotation = Vector3.ZERO
	if devolvendo:
		voltou = minf(1.,voltou+dt*2.35)
		pedra.position = arco(origem,alvo(),voltou)
		if not a.calmo and int(voltou*12.)!=int((voltou-dt*2.35)*12.):
			jogo._particulas(pedra.position,Color("74ffff"),5,.033,true)
		if voltou>=1.:
			devolvendo = false
			pedra.hide()
			acertar(alvo(),"devolvida")
	elif a.estado==a.AVISO and a.ataque==jogo.PUNHO and a.tempo/a.duracao>.39:
		pedra.show()
		pedra.position = arco(jogo.fera.position+Vector3.UP*2.+jogo.rumo*1.1,jogo.ponto+jogo.rumo*.8+Vector3.UP*.73,(a.tempo/a.duracao-.39)/.61)
	else: pedra.hide()
	for v in voos.duplicate():
		v[3] = minf(1.,v[3]+dt/v[4])
		v[0].position = arco(v[1],v[2],v[3])
		v[0].rotate_x(dt*8.)
		if v[3]>=1.:
			voos.erase(v)
			v[0].hide()
			acertar(v[2],v[0].get_meta("tipo"))
	for obj in jogo.objetos:
		if obj==mao: continue
		if obj.get_meta("repor")>0.:
			obj.set_meta("repor",obj.get_meta("repor")-dt)
			if obj.get_meta("repor")<=0.: repor(obj)
