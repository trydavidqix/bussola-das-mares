extends CharacterBody3D
## Movimento varrido, inclusive para cacos finos. A camada zero nunca vira
## degrau, parede ou apoio de escalada. Os cacos desviam das pessoas sem empurrá-las.
const Peca := preload("piece.gd")
var item: Peca
var eixo := Vector3.RIGHT
var giro := 0.
var idade := 0.
var apoio := false
var sair_em := 0.
var giro_aduela := 0.


func iniciar(p: Peca, impulso: Vector3, pessoas: Array) -> void:
	item = p
	p.corpo = self
	name = p.nome
	collision_layer = 0
	collision_mask = 1 | Morador.CAMADA
	var volume := CollisionShape3D.new()
	volume.shape = p.forma
	add_child(volume)
	position = p.pos()
	basis = p.pose.basis.orthonormalized()
	velocity = impulso
	eixo = Vector3.UP.cross(impulso).normalized()
	for pessoa in pessoas:
		if not p.resto and is_instance_valid(pessoa): add_collision_exception_with(pessoa)
	reset_physics_interpolation()


func _rodar(dt: float, antes: Vector3) -> void:
	var r := item.ficha
	if giro_aduela > 0.:
		var angulo := minf(PI * .5 - giro, dt * giro_aduela)
		basis = basis * Basis(Vector3.BACK, -angulo)
		giro += angulo
	elif r.get("rola", false):
		var passo := position - antes
		passo.y = 0.
		if passo.length_squared() > .0000001:
			var angulo := passo.length() / maxf(.04, item.metade.y)
			basis = Basis(Vector3.UP.cross(passo).normalized(), angulo) * basis
	elif r.get("tomba", false) and giro < PI * .5 and (giro > 0. or absf(item.pose.basis.y.normalized().y) > .8):
		var angulo := minf(PI * .5 - giro, dt * 5.7)
		basis = Basis(eixo, angulo) * basis
		giro += angulo
	elif r.has("giro"):
		rotate_y(dt * velocity.length() * float(r.giro))
	item.pose.basis = basis.scaled_local(item.pose.basis.get_scale().abs())


func _pousar(piso: Callable) -> void:
	var h: float = piso.call(position.x, position.z)
	var base := h + item.altura()
	if position.y <= base + .002:
		position.y = base
		apoio = true


func parar_no_chao(piso: Callable) -> void:
	# A peça mais antiga só dorme depois de encontrar apoio. Varre também
	# o tampo, para não atravessar uma bancada ao esgotar as 40 vagas.
	if giro_aduela > 0. and giro < PI * .5: _rodar(1., position)
	# O último contato, já na posição acomodada, é o apoio da peça dormindo.
	var contato := move_and_collide(Vector3.DOWN * 3., false, .001)
	item.pouso = contato.get_collider() as StaticBody3D if contato else null
	_pousar(piso)
	item.pose.origin = position - item.pose.basis * item.centro
	item.desenhar()


func avancar(dt: float, piso: Callable) -> bool:
	idade += dt
	var antes := position
	velocity.y -= 12. * dt
	var mundo := (get_parent() as Node3D).global_basis
	var passo := velocity * dt
	if idade < sair_em:
		# Primeiro vence a borda do engradado, só depois abre o leque.
		passo.x = 0.
		passo.z = 0.
	var choque := move_and_collide(mundo * passo, false, .001)
	apoio = false
	if choque:
		var normal := (mundo.transposed() * choque.get_normal()).normalized()
		if normal.y > .55:
			# Mesmo no contato contínuo o peixe desliza e a fruta rola.
			# Consumir a parte tangente que sobrou da primeira varredura.
			var tangente := choque.get_remainder().slide(choque.get_normal())
			if tangente.length_squared() > .0000001:
				move_and_collide(tangente, false, .001)
			apoio = true
		elif velocity.dot(normal) < 0.:
			velocity = velocity.bounce(normal) * .46
	_rodar(dt, antes)
	_pousar(piso)
	if apoio:
		if velocity.y < -.9:
			velocity.y = -velocity.y * float(item.ficha.quique)
		elif velocity.y < 0.:
			velocity.y = 0.
		var v := Vector2(velocity.x, velocity.z).move_toward(Vector2.ZERO, dt * float(item.ficha.atrito))
		velocity.x = v.x
		velocity.z = v.y
	item.pose.origin = position - item.pose.basis * item.centro
	item.desenhar()
	return apoio and idade > .35 and velocity.length_squared() < .0036
