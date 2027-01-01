extends Node3D


func bloco(p:Vector3,tamanho:Vector3,grupo:Node3D=self) -> void:
	var corpo:=StaticBody3D.new()
	var caixa:=BoxShape3D.new()
	caixa.size=tamanho
	var s:=CollisionShape3D.new()
	s.shape=caixa
	corpo.add_child(s)
	corpo.position=p
	grupo.add_child(corpo)
