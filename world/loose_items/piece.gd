extends RefCounted
## Unidade de jogo e volume de acerto. O índice do lote permanece válido quando a peça cai.
var id: int
var nome: String
var tipo: String
var ficha: Dictionary
var modelo: String
var cor: Color
var tom: Color
var mesh: Mesh
var lote: MultiMesh
var indice: int
var inicial: Transform3D
var pose: Transform3D
var centro: Vector3
var metade: Vector3
var forma: Shape3D
var banca: int
var suporte: int
var bases := PackedInt32Array()
var desnivel := 0.
var descida := 0.
var pouso: StaticBody3D
var obstaculo: StaticBody3D
var solta := false
var golpes := 0
var quebrou := false
var resto := false
var vida := 0.
var corpo: CharacterBody3D
var estrutura: StaticBody3D
var painel: MeshInstance3D
var abalo := 0.


func configurar(t: Transform3D) -> void:
	var volume := mesh.get_aabb()
	centro = volume.get_center()
	metade = volume.size * t.basis.get_scale().abs() * .5
	if modelo in ["fruto", "Extra_fruta"]:
		centro = Vector3.ZERO
		metade = Vector3.ONE * .058 * t.basis.get_scale().x
		var esfera := SphereShape3D.new()
		esfera.radius = metade.x
		forma = esfera
	elif ficha.get("cilindro", false):
		var cilindro := CylinderShape3D.new()
		cilindro.radius = minf(metade.x, metade.z)
		cilindro.height = metade.y * 2.
		forma = cilindro
	else:
		var caixa := BoxShape3D.new()
		caixa.size = (metade * 2.).max(Vector3.ONE * .012)
		forma = caixa
	inicial = t
	pose = t


func pos() -> Vector3:
	return pose * centro


func mais_perto(p: Vector3) -> Vector3:
	var b := pose.basis.orthonormalized()
	return pos() + b * (b.transposed() * (p - pos())).clamp(-metade, metade)


func altura() -> float:
	if modelo in ["fruto", "Extra_fruta"]: return metade.y
	var b := pose.basis.orthonormalized()
	return Vector3(b.x.y, b.y.y, b.z.y).abs().dot(metade)


# Meia largura projetada. Inclui as pontas irregulares das tábuas.
func projecao(eixo: Vector3) -> float:
	if forma is SphereShape3D: return metade.x
	return (pose.basis.orthonormalized().transposed() * eixo).abs().dot(metade)


func sobrepoe(aqui: Vector3, outra: RefCounted) -> bool:
	var d: Vector3 = outra.pos() - aqui
	if d.length_squared() > pow(metade.length() + outra.metade.length() + .015, 2): return false
	if absf(d.y) >= altura() + outra.altura() + .004: return false
	for eixo: Vector3 in [pose.basis.x, pose.basis.z, outra.pose.basis.x, outra.pose.basis.z, d]:
		eixo.y = 0.
		if eixo.length_squared() < .000001: continue
		eixo = eixo.normalized()
		if absf(d.dot(eixo)) >= projecao(eixo) + outra.projecao(eixo) + .012: return false
	return true


func desenhar(fator := 1.) -> void:
	if painel:
		painel.visible = not quebrou
		estrutura.collision_layer = 0 if quebrou else 1
		return
	var t := pose
	if quebrou or fator < 1.:
		t.basis = t.basis.scaled(Vector3.ONE * (0. if quebrou else fator))
		t.origin = pos() - t.basis * centro - Vector3.UP * altura() * (1. - fator)
	lote.set_instance_transform(indice, t)


func tremer(dt: float) -> void:
	abalo = maxf(0., abalo - dt)
	var dx := .032 * sin(64. * abalo) * abalo / .32
	if painel:
		painel.position.x = dx
		painel.rotation.z = dx * .5
	else:
		var t := pose
		t.origin += pose.basis.x.normalized() * dx
		lote.set_instance_transform(indice, t)
