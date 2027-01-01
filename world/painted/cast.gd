extends "res://combat/all.gd"
## O elenco e os bichos ao longo da costa da praia pintada. costa.json: um ponto por metro [x, z, para terra x, para terra z], de -190 a 110.
const EMENDA := 2. ## a praia de treino começa 2 m ao lado
func _init() -> void: largo = Vector3(150,-2.6,-30); bando_em = AABB(Vector3(35,-5,-45),Vector3(60,40,60))


var _linha: Array = JSON.parse_string(FileAccess.get_file_as_string("res://world/painted/costa.json"))


func _na_costa(x: float) -> Array:
	var k := clampf(x-EMENDA+190., 0., _linha.size()-1.001); var i := int(k); var a: Array = _linha[i]; var b: Array = _linha[i+1]; var r := []
	for c in 4: r.append(lerpf(a[c], b[c], k-i))
	return r


func lugar(x: float, dentro: float) -> Vector3:
	var q := _na_costa(x); var p := Vector2(q[0]+q[2]*dentro, q[1]+q[3]*dentro)
	return Vector3(p.x, praia.altura(p.x, p.y), p.y)


func para_mar(x: float) -> float:
	var q := _na_costa(x); return atan2(-q[2], -q[3])


func _terra() -> void:
	grupos.append(["Bichos da fazenda", -20., 6., 9.5, 2.4]); _fila(FAZENDA, -14.5, 6, 3., 3.4)
	grupos.append(["Bichos e aves da mata", -71., 6., 11., 2.6]); _fila(MATA, -63., 6, 2.6, 3.)
	grupos.append(["Inimigos", -86., 6., 9.5, 2.6]); _fila(INIMIGOS, -83., 3, 3.6, 4., 4.4)
	grupos.append(["Criaturas mágicas", -104., 7., 11., 3.]); _fila(MAGICOS, -98., 5, 3.8, 4.4, 3.4)
	grupos.append(["Ilha dos Sonhos: os dinossauros", -127., 8., 17., 4.2])
	var onde := {"s-filhote_trex":Vector2(-119.5,3.4), "s-tatu":Vector2(-123.,2.8), "s-triceratops":Vector2(-127.5,4.2), "s-mae_trex":Vector2(-120.,10.), "s-estego":Vector2(-133.,5.), "s-pescocudo":Vector2(-128.5,13.5), "s-rochas":Vector2(-136.5,12.)}
	for n: String in SONHOS: _vivo("res://characters/dreams/%s.glb" % n, SONHOS[n], onde[n].x, onde[n].y, 1.3, .7, 0.)
	_estatua("anquilossauro", ["Anquilossauro",2.8], -138.,3.6, 1.); _estatua("parassaurolofo", ["Parassaurolofo",2.6], -124.,6.6, 1.)
	grupos.append(["Os chefes", -156., 9., 17., 4.4]); _fila(CHEFES, -148., 3, 5., 8., 7.)


func _solto(c: Node3D, rot: String, x: float, d: float, raio: float, vel: float, alto: float, mais: Dictionary) -> Dictionary:
	var s := super(c, rot, x, d, raio, vel, alto, mais); s.no.rotation.y += para_mar(x); return s


func _morador(id: String, rot: String, glb: String, raio: float, alto: float, palpebra: Color, passada: Vector2, andar: float, pontos: Array) -> void:
	super(id, rot, glb, raio, alto, palpebra, passada, andar, pontos); moradores[-1].angulo_frente = para_mar(pontos[0].x)+PI
