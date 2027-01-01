extends Node3D

const BASE = "res://world/painted/cliffs/"
const PIN = "res://world/painted/"
# As faces finais de Gaviao.res também separam as peças móveis no capítulo.
const FACES_PEDRA = 70
const FACES_REDE = 56+38*4*16
var apoio_pedra: CollisionShape3D
var catalogo := {}
var luzes: Array[OmniLight3D] = []

func montar():
	for lugar in ["cidade","sonhos"]:
		var pasta = PIN+lugar+"/pecas/"
		for p in JSON.parse_string(FileAccess.get_file_as_string(pasta+"catalog.json")):
			if not catalogo.has(p.nome):
				catalogo[p.nome] = pasta+p.familia+"/"+p.nome+".scn"
	var tinta := ShaderMaterial.new()
	tinta.shader = preload("brush.gdshader")
	tinta.set_shader_parameter("pincel",preload("res://world/painted/uDabTex.res"))
	tinta.set_shader_parameter("pigmento",preload("res://world/painted/uNoiseTex.res"))
	for g in JSON.parse_string(FileAccess.get_file_as_string(BASE+"list.json")):
		var corpo := StaticBody3D.new()
		corpo.name = g.nome
		corpo.position = Vector3(g.pos[0],g.pos[1],g.pos[2])
		corpo.rotation.y = g.giro
		add_child(corpo)
		if not g.has("vazio"):
			var mi := MeshInstance3D.new()
			mi.mesh = load(BASE+g.nome+".res")
			mi.material_override = tinta
			corpo.add_child(mi)
			if g.nome in ["Gaviao","Ilheu"]:
				var faces := mi.mesh.get_faces()
				if g.nome=="Gaviao":
					# A rede é atravessável e a pedra desaparece no resgate.
					apoio_pedra = CollisionShape3D.new()
					var pedra := ConvexPolygonShape3D.new()
					pedra.points = faces.slice(faces.size()-3*FACES_PEDRA)
					apoio_pedra.shape = pedra
					corpo.add_child(apoio_pedra)
					faces.resize(faces.size()-3*(FACES_PEDRA+FACES_REDE))
				var ninho := ConcavePolygonShape3D.new()
				ninho.backface_collision = true
				ninho.set_faces(faces)
				var apoio := CollisionShape3D.new()
				apoio.shape = ninho
				corpo.add_child(apoio)
		for a in g.caixas:
			if g.nome in ["Gaviao","Ilheu"]: continue
			var c := CollisionShape3D.new()
			var b := BoxShape3D.new()
			b.size = Vector3(a[1][0],a[1][1],a[1][2])
			c.shape = b
			c.position = Vector3(a[0][0],a[0][1],a[0][2])
			c.rotation.y = a[2]
			if a.size() > 3: c.rotation.x = a[3]
			corpo.add_child(c)
		for q in g.itens:
			var obj: Node3D
			if q[0].is_valid_int():
				obj = MeshInstance3D.new()
				obj.mesh = load(BASE+q[0]+".res")
			elif q[0].begins_with("@"):
				obj = _mapa(q[0]=="@mesa")
			else:
				obj = load(catalogo.get(q[0],PIN+"ship/"+q[0]+".scn")).instantiate()
			obj.position = Vector3(q[1],q[2],q[3])
			obj.rotation.y = q[4]
			obj.scale = Vector3.ONE*q[5]
			corpo.add_child(obj,true)
			# Peças avulsas sem corpo e braços do poste fora da caixa do fuste.
			if q[0] in ["135","bau-aberto","monte-ouro","globo","candelabro","lanterna","poste"]:
				var partes = [obj] if obj is MeshInstance3D else obj.find_children("*","MeshInstance3D",true,false)
				for parte in partes:
					if q[0]=="poste" and parte.name!="LOD0": continue
					var forma := CollisionShape3D.new()
					forma.shape = parte.mesh.create_trimesh_shape()
					forma.transform = corpo.global_transform.affine_inverse()*parte.global_transform
					corpo.add_child(forma)
		for q in g.luzes:
			var l := OmniLight3D.new()
			l.position = Vector3(q[0],q[1],q[2])
			l.omni_range = q[3]
			l.set_meta("energia",q[4])
			l.light_color = Color(q[5])
			l.distance_fade_enabled = true
			l.distance_fade_begin = 64
			l.distance_fade_length = 24
			corpo.add_child(l)
			luzes.append(l)

func _mapa(horizontal: bool) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(1,.74)
	if not horizontal: plano.orientation = PlaneMesh.FACE_Z
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = preload("res://world/painted/ship/carta.res")
	mat.roughness = 1.
	plano.material = mat
	m.mesh = plano
	return m

func hora(h: float):
	for l in luzes:
		l.light_energy = float(l.get_meta("energia"))*lerpf(.36,1.,smoothstep(0.,2.,h))

func abrir_portao(aberto := true):
	$Portao.visible = not aberto
	$Portao.collision_layer = 0 if aberto else 1
	$Portao.collision_mask = 0 if aberto else 1
