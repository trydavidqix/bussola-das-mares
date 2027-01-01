extends "night_hall/room.gd"
## As duas superfícies de escalada ficam restritas a esta cena.
## O resto do porto e o menino só sondam os móveis sólidos normais.
const AGARRE:=1<<24
const Itens=preload("res://player/equipment/items.gd")
var _visitas:={}

func _ready():
	super()
	noite(true)
	var kit:=Itens.new()
	for id in Itens.IDS:
		var ponto:=get_node("item_"+id) as Marker3D
		var objeto:=kit.peca(id)
		ponto.add_child(objeto)
		objeto.rotation.y=PI if ponto.position.y>2. else (-.56 if ponto.position.x>0 else .56)
		if ponto.position.y>2.:
			# Traz para a beira e deixa o centro do apoio para as patas.
			objeto.rotation.y=.42 if id==&"comida" else -.36
		else:
			sombra(ponto,Vector3.ZERO,.40,.30)
	for alto:Marker3D in [$item_luneta,$item_comida]:
		_apoio(Vector3(signf(alto.position.x)*3.28,alto.position.y,6.39))
	var zona:=Area3D.new()
	zona.collision_layer=0
	zona.collision_mask=16
	zona.add_child(_forma(Vector3(11.,6.,14.)))
	zona.position.y=2.
	zona.body_entered.connect(_chegou)
	zona.body_exited.connect(_partiu)
	add_child(zona)
	camera.fov=55.
	camera.position=Vector3(.1,1.94,.72)
	camera.rotation=Vector3(-.077,PI,0)

func _forma(tam:Vector3) -> CollisionShape3D:
	var forma:=CollisionShape3D.new()
	var caixa:=BoxShape3D.new()
	caixa.size=tam
	forma.shape=caixa
	return forma

func _chegou(corpo:Node3D):
	if corpo is Companheiro and not _visitas.has(corpo):
		_visitas[corpo]=corpo.mascara_mundo & AGARRE
		corpo.mascara_mundo|=AGARRE

func _partiu(corpo:Node3D):
	if not _visitas.has(corpo):return
	if is_instance_valid(corpo) and not _visitas[corpo]:
		corpo.mascara_mundo&=~AGARRE
		corpo.collision_mask&=~AGARRE
	_visitas.erase(corpo)

func _exit_tree():
	for quem in _visitas.keys():
		if is_instance_valid(quem):_partiu(quem)

func _apoio(p:Vector3):
	var centro:=Vector3(p.x,p.y*.5,p.z)
	var tam:=Vector3(1.72,p.y,.74)
	bloco(centro,tam)
	# A face de escalada avança um centímetro. O raio do mico encontra essa face primeiro.
	var frente:=StaticBody3D.new()
	frente.name="SubidaEstante" if p.x<0 else "SubidaPrateleira"
	frente.add_to_group(&"escalavel")
	frente.collision_layer=AGARRE
	frente.collision_mask=0
	frente.position=centro-Vector3.BACK*.013
	frente.add_child(_forma(tam))
	add_child(frente)
	var oficina:=preload("shelf.gd").new()
	oficina.montar(self,p)
	var arandela:=Vector3(signf(p.x)*1.99,2.48,6.45)
	lume(arandela-Vector3.BACK*.26,Color("ffb55e"),1.32,2.34)
	oficina.arandela(self,arandela)
