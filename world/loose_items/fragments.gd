extends RefCounted
const Pintor := preload("res://world/village/painter.gd")
var modelos := {}


func modelo(nome: String) -> Mesh:
	if modelos.has(nome): return modelos[nome]
	var o := Pintor.new()
	o.torto = 0.
	match nome:
		"tabua":
			o.camada = 2
			o.caixa(Vector3.ZERO, Vector3(.46, .039, .092), "ffffff", .008)
			for i in 3:
				var p := Vector3(-.2, .0198, -.029 + i * .027)
				o.face([p, p + Vector3(.34, 0, .003), p + Vector3(.2, 0, -.003)], "beaba0", Vector3.UP)
			o.dupla([Vector3(.22,.015,-.04), Vector3(.29,.012,-.018), Vector3(.22,.015,.013)], "f0d7b8")
		"caco":
			o.camada = 3
			var a := Vector3(-.078, .006, -.04)
			var b := Vector3(.042, .018, -.065)
			var c := Vector3(.067, .009, .008)
			var d := Vector3(-.02, .0, .074)
			var h := Vector3.UP * .012
			o.face([a,b,c,d], "ffffff", Vector3.UP)
			o.face([a-h,b-h,c-h,d-h], "f0d8c0", Vector3.DOWN)
			for v: Array in [[a,b],[b,c],[c,d],[d,a]]:
				o.dupla([v[0],v[1],v[1]-h,v[0]-h], "ffdab2")
		"polpa":
			o.camada = 6
			o.bola(Vector3.ZERO, Vector3(.091, .022, .072), "ffffff", 8)
			o.bola(Vector3(.047, .003, .039), Vector3(.066, .013, .04), "ffefd1", 6)
		"fruta":
			o.camada = 6
			o.bola(Vector3.ZERO, Vector3.ONE * .058, "ffffff", 7)
		"carvao":
			o.bola(Vector3.ZERO, Vector3(.08,.07,.09), "ffffff", 5)
	modelos[nome] = o.malha()
	return modelos[nome]
