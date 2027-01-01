extends MeshInstance3D
## O palco solta o peixe no bordo. Só a cópia guardada assenta no vime.
var fundo:Vector3
var queda:Tween

func _ready() -> void:
	var palco:=get_parent()
	if palco.has_signal(&"efeito") and not palco.is_connected(&"efeito",_fase):
		palco.connect(&"efeito",_fase,CONNECT_DEFERRED)

func _fase(fase:StringName) -> void:
	if fase!=&"guardado": return
	var peixe:=get_node_or_null("../NoCesto") as MeshInstance3D
	if not peixe or not peixe.visible or not peixe.mesh: return
	if queda and queda.is_valid(): queda.kill()
	# Peixes longos entram de cabeça, apoiando a cauda na parede inclinada.
	var largura:=peixe.mesh.get_aabb().size.x*peixe.scale.x
	var pose:=peixe.rotation
	pose.z=acos(clampf(.355/maxf(.001,largura),0,1))
	var base:=Basis.from_euler(pose).scaled_local(peixe.scale)
	var y:=0.0
	for i in peixe.mesh.get_surface_count():
		var pontos:PackedVector3Array=peixe.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
		for v in pontos:
			var p:=base*v
			var parede:=(Vector2(p.x,p.z).length()/.262-.71)*.315/.216
			y=maxf(y,maxf(.0124,parede)-p.y)
	queda=create_tween().set_parallel()
	queda.tween_property(peixe,"rotation",pose,.12)
	queda.tween_property(peixe,"position",fundo+Vector3.UP*y,.21).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
