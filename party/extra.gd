extends RefCounted

const Adulto = preload("res://characters/cast/adult.gd")
const ELENCO := ["moradora","marujo","mestre","redeiro","feirante","soldado"]

var id:int
var corpo:=Node3D.new()
var adulto:=Adulto.new()
var triangulos:int:
	get:
		if adulto.nivel<0: return 0
		var malha:=adulto._visual.mesh as ArrayMesh
		return malha.surface_get_array_index_len(0)/3

func criar(n:int) -> Node3D:
	id=n
	corpo.name="Amigo"+str(n+1) if n<3 else "Cliente"+str(n-2)
	adulto.id=ELENCO[n]
	# O palco usa +Z como frente e o adulto usa -Z.
	adulto.rotation.y=PI
	corpo.add_child(adulto)
	return corpo

func mover(t:float,palmas:bool) -> void:
	var fase:=fposmod(t+id*1.6,7.)
	var clipe:=&"parado"
	if palmas:
		clipe=&"acenar" if fase<3. else &"conversar"
	elif fase<2.1:
		clipe=&"acenar"
	if adulto.anim.current_animation!=clipe:
		adulto.tocar(clipe,.94+.025*id,.2)
		if adulto.anim.is_playing():
			adulto.anim.seek(id*.13)
