extends RefCounted

var rng := RandomNumberGenerator.new()
var lotes := {}
var centros: Array[Vector3] = []
var vale
var solo

func plantar(k: String, p: Vector2, h: float, y: float):
	var ang := rng.randf()*TAU
	var t := Transform3D(Basis(Vector3.UP,ang).scaled(Vector3.ONE*h),Vector3(p.x,y,p.y))
	if k=="feto":
		t.basis=t.basis.scaled(Vector3(1.,1.32 if h<2. else 1.65,1.))
	var tom := Color(ang,rng.randf(),rng.randf_range(-.7,.8),rng.randf_range(.89,1.08))
	if k.begins_with("copa"): tom=Color(1.,rng.randf_range(.12,.79),rng.randf(),.115)
	if k.begins_with("rochas"): tom=Color("726959").lerp(Color("87907a"),rng.randf())
	if k=="erva": tom=Color(h,rng.randf(),.04,.02)
	if not lotes.has(k): lotes[k]=[]
	# Reservar a linha de visada do pasto e as duas margens da cascata.
	if p.x>1. and p.x<5.5 and absf(p.y-7.8)<1.12 and h>.62:return
	if p.x>9 and p.y< -20 and p.y> -27 and h>1.55:return
	if y>8. and h<2.8:return
	lotes[k].append([t,tom])

func livre(p: Vector2,r: float) -> bool:
	for c in centros:
		if p.distance_squared_to(Vector2(c.x,c.z))<pow(r+c.y,2): return false
	return true

func montar(pai):
	vale=pai
	lotes=load(vale.DADOS+"plantio.res").get_meta("lotes")
	var modelos=load(vale.DADOS+"modelos.res").get_meta("modelos")
	var corpo := StaticBody3D.new()
	vale.add_child(corpo)
	var tronco := CylinderShape3D.new()
	tronco.radius = .05
	tronco.height = .7
	for k in lotes:
		var lote := MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_custom_data=true
		mm.mesh=frondes() if k=="feto" else modelos[k][0]
		var solido = mm.mesh.create_convex_shape() if k.begins_with("rochas") else null
		if k.begins_with("palm"): solido = vale.tronco_palma(mm.mesh)
		mm.instance_count=lotes[k].size()
		for j in mm.instance_count:
			var t: Transform3D = lotes[k][j][0]
			# As folhas altas junto à curva escondem o filhote quando começa o chamado.
			if vale.sonho and k.begins_with("plant") and absf(t.origin.z+12.)<3. and absf(t.origin.x-5.)<1.6:
				t.basis = t.basis.scaled(Vector3.ONE*.46)
			if solido or k.begins_with("copa"):
				var forma := CollisionShape3D.new()
				forma.shape = solido if solido else tronco
				forma.transform = t if solido else t.translated_local(Vector3.UP*tronco.height*.5)
				corpo.add_child(forma)
			mm.set_instance_transform(j,t)
			mm.set_instance_custom_data(j,lotes[k][j][1])
		lote.multimesh=mm
		lote.name=k
		if k.begins_with("rochas"): lote.material_override=vale.pedra
		elif k=="feto": lote.material_override=vale._tinta("feto")
		else:
			var mat=vale._material("copa" if k.begins_with("copa") else ("erva" if k=="erva" else "palma"))
			mat.set_shader_parameter("uHead",modelos[k][1])
			mat.set_shader_parameter("uSupple",modelos[k][2])
			mat.set_shader_parameter("alcance",39.)
			lote.material_override=mat
			vale.folhagem.append(mat)
		if k=="erva": lote.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		vale.add_child(lote)
# Frondes ampliadas da Ilha dos Sonhos. Cada folíolo tem uma nervura curva.
func frondes():
	var s:=SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 11:
		var eixo:=Vector3.RIGHT.rotated(Vector3.UP,k*2.4)
		var lado:=eixo.cross(Vector3.UP)
		var alto:=.67+.27*cos(k*4.)
		var anterior:=Vector3.ZERO
		for j in range(1,19):
			var t:=j/18.
			var p:=eixo*t*(1.38-alto)+Vector3.UP*alto*t*(2.-1.49*t)
			var r:=.008*(1.1-.88*t)
			s.set_uv(Vector2(t,.35))
			for v in [anterior-lado*r,anterior+lado*r,p+lado*r,p+lado*r,p-lado*r,anterior-lado*r]:s.add_vertex(v)
			if j>3:
				for sinal: int in [-1,1]:
					var b:=anterior
					var w:=Vector3.ZERO
					var longo:=(lado*sinal*.134+eixo*.085)*sin(PI*(t-.055))
					for a in range(1,5):
						var u:=a*.25
						var f:=anterior+longo*u+(p-anterior)*u+Vector3.UP*.021*sin(PI*u)
						var z:=(p-anterior)*.57*sin(PI*u)
						s.set_uv(Vector2(t,u))
						for v in [b-w,b+w,f+z,f+z,f-z,b-w]:s.add_vertex(v)
						b=f
						w=z
			anterior=p
	s.generate_normals()
	return s.commit()

