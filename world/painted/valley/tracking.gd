extends RefCounted

# Segue o mesmo foco e a direção de câmera calculados pela orbital.
var orbital: CameraOrbital
var sonda := PhysicsShapeQueryParameters3D.new()
var distancia := .0
var anterior := Transform3D.IDENTITY
var velocidade := Vector3.ZERO
var giro := Vector3.ZERO
var orientacao := Basis.IDENTITY

func _init(o: CameraOrbital) -> void:
	orbital = o
	var forma := SphereShape3D.new()
	forma.radius = .112
	sonda.shape = forma
	sonda.collision_mask = o.mascara_colisao
	sonda.exclude = [o.alvo.get_rid()]

func seguir(dt: float) -> Transform3D:
	var foco := orbital.braco.global_transform
	var espaco := orbital.get_world_3d().direct_space_state
	var pedido := orbital.braco.spring_length
	var limite := pedido
	var alvo := pedido
	if dt>0.:
		var peso := 1.-exp(-38.*dt)
		var passo := (foco.origin-anterior.origin)/dt
		var volta := anterior.basis.z.cross(foco.basis.z)/dt
		velocidade = velocidade.lerp(passo.limit_length(6.8),peso)
		giro = giro.lerp(volta.limit_length(5.2),peso)
	else:
		velocidade = Vector3.ZERO
		giro = Vector3.ZERO
	anterior = foco
	# Prever a trajetória inteira da lente quando o jogador contorna
	# uma árvore. A amostra de agora é também o limite rígido do braço.
	var angular := giro.length()
	var eixo := giro.normalized()
	for i in 11:
		var t := .031*i
		var folga := 8.7*t
		if folga>=alvo: break
		if i>0 and angular<.01 and velocidade.length_squared()<.001: break
		var rumo := foco.basis.z
		if angular>.001: rumo = rumo.rotated(eixo,t*angular)
		sonda.transform = foco.translated(velocidade*t)
		sonda.motion = rumo*pedido
		var encontro := espaco.cast_motion(sonda)
		if encontro.is_empty() or encontro[0]>=1.: continue
		var seguro := maxf(.07,encontro[0]*pedido-.034)
		if i==0: limite = seguro
		alvo = minf(alvo,seguro+folga)
	if dt==0.:
		distancia = alvo
		orientacao = foco.basis
	var taxa := 26. if alvo<distancia else 7.8
	var nova := lerpf(distancia,alvo,1.-exp(-taxa*dt))
	var passo_lente := 10.*dt
	var raio := move_toward(distancia,nova,passo_lente)
	var origem := orientacao.get_rotation_quaternion().normalized()
	var destino := foco.basis.get_rotation_quaternion().normalized()
	var angulo := origem.angle_to(destino)
	if dt>0. and (angulo>2.2*dt or limite<distancia-passo_lente):
		# Na tangência, recolher o braço antes de passar pela quina.
		# Revalidar até o rumo anterior, pois o foco também pode andar.
		var fracao := minf(1.,2.2*dt/maxf(.00001,angulo))
		sonda.transform = foco
		for i in 8:
			var candidata := Basis(origem.slerp(destino,fracao if i<7 else 0.).normalized())
			sonda.motion = candidata.z*pedido
			var choque := espaco.cast_motion(sonda)
			var livre := pedido
			if not choque.is_empty() and choque[0]<1.:
				livre = maxf(.07,choque[0]*pedido-.034)
			if livre>=distancia-passo_lente:
				foco.basis = candidata
				limite = livre
				break
			raio = maxf(.07,distancia-passo_lente)
			fracao *= .5
	orientacao = foco.basis
	distancia = minf(limite,raio)
	return foco.translated_local(Vector3.BACK*distancia)
