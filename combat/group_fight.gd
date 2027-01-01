@abstract
extends "res://combat/fight_base.gd"

@abstract func _ajuda() -> void


var menino := Jogador.new()
var _som_calmo_anterior := SomDaCena.calmo
var nocaute := 0.
var vida := 10
var tentativas := 0
var ajuda := 10.
var mira := 1.5
var mirando := false
var invulneravel := 0.
func _exit_tree() -> void:
	SomDaCena.pausa_arena = false
	SomDaCena.calmo = _som_calmo_anterior
	SomDaCena.limpar()
	Engine.time_scale = 1.


func _voo(dt: float) -> void:
	var real := dt/Engine.time_scale
	ajuda = maxf(0.,ajuda-real)
	if menino.is_on_floor(): mira = 1.5
	mirando = not menino.is_on_floor() and luta._no_ar() and not luta.ocupado() and Input.is_action_pressed(&"escudo") and mira > .0001 and vida > 0
	if mirando: mira = maxf(0.,mira-real)
	Engine.time_scale = .26 if mirando else 1.


func _esticar(m: Node3D, p: Vector3, q: Vector3) -> void:
	m.position = (p+q)*.5
	m.basis = Basis(Quaternion(Vector3.UP,p.direction_to(q))).scaled_local(Vector3(1,p.distance_to(q),1))


func anel(p: Vector3, r: float) -> void:
	var m := MeshInstance3D.new()
	var aro := TorusMesh.new()
	aro.inner_radius = .955
	aro.outer_radius = 1.
	m.mesh = aro
	m.material_override = _tinta(Color("8bf7ea"),not a.calmo)
	m.position = p+Vector3.UP*.064
	m.scale = Vector3.ONE*.15
	add_child(m)
	var anim := m.create_tween()
	anim.tween_property(m,"scale",Vector3(r,.7,r),.27).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	anim.parallel().tween_property(m,"transparency",1.,.28)
	anim.tween_callback(m.queue_free)


func ferido(d: Vector3, dano: int) -> void:
	vida = maxi(0,vida-dano)
	invulneravel = 1.22
	luta.comecar(&"tombo",-d)
	menino.velocity = d*6.
	if vida==0:
		nocaute = 1.22
		_ajuda()
		tentativas += 1


@abstract func ocupados() -> int


func _alternar_calma(grupo: Array, painel: Node) -> void:
	a.calmo = not a.calmo
	SomDaCena.calmo = a.calmo or _som_calmo_anterior
	for f in grupo:
		if f.estado=="aviso":
			if a.calmo and ocupados()>1:
				f.entrar("livre")
				continue
			var k := 2. if a.calmo else .5
			f.duracao *= k
			f.t *= k
	tremor = 0.
	painel.modo.text = "Modo calmo   "+("ligado" if a.calmo else "desligado")
