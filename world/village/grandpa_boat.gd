extends Node3D
## Pivô na linha d'água. A proa aponta para +X local.
## O controlador pode tomar a raiz e desativar a oscilação de atracação.
@export var atracado:=true
@export var simples:=false
@export var fase:=0.0
var casco:=Node3D.new()

func _ready() -> void:
	casco.name="Casco"
	add_child(casco)
	preload("shipyard.gd").new().equipar(casco,simples)
	set_process(atracado)

# Somente nos barcos atracados acessiveis. Rede, velas e cabos ficam livres.
func apoio() -> CollisionShape3D:
	var madeira: MeshInstance3D = casco.get_node("Caravela")
	var malha := ConcavePolygonShape3D.new()
	var faces := madeira.mesh.get_faces()
	var solidas := PackedVector3Array()
	for trecho: Vector2i in madeira.get_meta("trechos_madeira"):
		solidas.append_array(faces.slice(trecho.x,trecho.y))
	malha.set_faces(solidas)
	var corpo := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	forma.shape = malha
	corpo.add_child(forma)
	madeira.add_child(corpo)
	return forma

func _process(dt:float) -> void:
	if not atracado:
		casco.transform=Transform3D.IDENTITY
		set_process(false)
		return
	fase+=dt
	var ondas := get_node_or_null("../Mar/Ondas")
	casco.position.y = (ondas.nivel(global_position) - global_position.y) / scale.y if ondas else .065*sin(fase*1.1)+.027*sin(fase*2.35)
	casco.rotation.x=.047*cos(fase*1.192)
	casco.rotation.z=.024*sin(fase*1.44)
