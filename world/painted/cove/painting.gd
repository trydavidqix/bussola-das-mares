extends Node3D
# Cores de vértice e os mesmos pigmentos dos objetos das Falésias.
var tinta = ShaderMaterial.new()
var materiais = {}
var madeiras = {}

func _init():
	tinta.shader = preload("res://world/painted/cliffs/brush.gdshader")
	tinta.set_shader_parameter("pincel",preload("res://world/painted/uDabTex.res"))
	tinta.set_shader_parameter("pigmento",preload("res://world/painted/uNoiseTex.res"))

func pintar(pigmento):
	var mat = tinta.duplicate()
	var programa = Shader.new()
	programa.code = tinta.shader.code.replace("COLOR.rgb","("+pigmento+")")
	mat.shader = programa
	mat.set_shader_parameter("pincel",preload("res://world/painted/uDabTex.res"))
	mat.set_shader_parameter("pigmento",preload("res://world/painted/uNoiseTex.res"))
	return mat

func grupo(pai,p):
	var n = Node3D.new()
	pai.add_child(n)
	n.position = p
	return n

func solido(p,tam):
	var n = StaticBody3D.new()
	var c = CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	c.shape.size = tam
	n.add_child(c)
	add_child(n)
	n.position = p
	return n

func luz(p,cor,energia,raio):
	var n = OmniLight3D.new()
	add_child(n)
	n.position = p
	n.light_color = Color(cor)
	n.light_energy = energia
	n.omni_range = raio
	return n

func malha(pai,p,mesh,cor):
	var n = MeshInstance3D.new()
	n.mesh = mesh
	if cor=="":
		n.material_override = tinta
	else:
		if not materiais.has(cor):
			var m = StandardMaterial3D.new()
			m.albedo_color = Color(cor)
			m.roughness = .92
			materiais[cor] = m
		n.material_override = materiais[cor]
	pai.add_child(n)
	n.position = p
	return n

func caixa(pai,p,tam,cor):
	var mesh = BoxMesh.new()
	mesh.size = tam
	return malha(pai,p,mesh,cor)

func oval(pai,p,rai,cor):
	var mesh = SphereMesh.new()
	mesh.radial_segments = 16
	mesh.rings = 8
	var n = malha(pai,p,mesh,cor)
	n.scale = rai*2.
	return n

func fio(pai,a,b,r,cor):
	var mesh = CylinderMesh.new()
	mesh.radial_segments = 8
	mesh.top_radius = r
	mesh.bottom_radius = r
	mesh.height = a.distance_to(b)
	var n = malha(pai,(a+b)*.5,mesh,cor)
	n.quaternion = Quaternion(Vector3.UP,a.direction_to(b))
	return n

func traco(pai,pts,r,cor,z=0.):
	for i in range(1,pts.size()):
		var a = pts[i-1]
		var b = pts[i]
		fio(pai,Vector3(a[0],a[1],z),Vector3(b[0],b[1],z),r,cor)

func iniciar():
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	return st

func face(st,a,b,c,cor):
	st.set_color(cor)
	for v in [a,b,c]: st.add_vertex(v)

func fechar(st,pai,p):
	st.generate_normals()
	return malha(pai,p,st.commit(),"")

# Bloco de granito com quinas lascadas e a frente plana para o cinzel.
func bloco(pai,p,tam,cor,desgaste=.18):
	var st = iniciar()
	var baixo = []
	var sal = p.x*15+p.z*3+tam.y
	for y in [-.5,-.35,.32,.5]:
		var aro = []
		var k = 1.-(desgaste if absf(y)>.4 else 0.)
		for q in [[-.65,1],[.71,1],[1,.55],[1,-.7],[.61,-1],[-.81,-1],[-1,-.54],[-1,.74]]:
			var d = sin(aro.size()*12.7+y*6+sal)
			aro.append(Vector3(q[0]*k*.5+desgaste*.21*d,y+desgaste*.25*d,q[1]*k*.5)*tam)
		for i in 8:
			var j = (i+1)%8
			var a = aro[i]
			var b = aro[j]
			var c = Color(cor)*(.89+.11*cos(i*4.25+y*2+sal))
			c.a = 1.
			if baixo.is_empty(): face(st,Vector3.DOWN*tam.y*.49,a,b,c)
			else:
				face(st,baixo[i],a,b,c)
				face(st,baixo[i],b,baixo[j],c.lightened(.025))
			if y==.5: face(st,Vector3.UP*tam.y*.5,b,a,c.lightened(.09))
		baixo = aro
	return fechar(st,pai,p)

func caixote(p):
	var n = grupo(self,p)
	for i in 6:
		var cor = ["29527b","326994","386e98"][i%3]
		var madeira = caixa(n,Vector3((i-2.5)*.198,0,0),Vector3(.191,.93,.91),cor)
		if not madeiras.has(cor):
			var c = Color(cor)
			madeiras[cor] = pintar("vec3(%f,%f,%f)"%[c.r,c.g,c.b])
		madeira.material_override = madeiras[cor]
	for s in [-1,1]:
		for u in [-1,1]:
			caixa(n,Vector3(0,s*.422,u*.451),Vector3(1.25,.098,.083),"c68144")
			caixa(n,Vector3(u*.571,0,s*.46),Vector3(.101,.94,.084),"deaa65")
			caixa(n,Vector3(u*.576,s*.426,0),Vector3(.10,.09,.96),"a55e34")
			caixa(n,Vector3(0,0,s*.49),Vector3(1.31,.079,.049),"6094b6").rotation.z = .61*u
			oval(n,Vector3(u*.569,s*.417,.511),Vector3(.032,.032,.015),"563e39")
	return n

# A seção em V dá ao risco uma beirada clara e um corte escuro, sem tubo em relevo.
func entalhar(n,linha,r,cor,borda,z):
	var st = iniciar()
	var a = []
	for i in linha.size():
		var p = Vector3(linha[i][0],linha[i][1],z)
		var de = linha[maxi(0,i-1)]
		var ate = linha[mini(linha.size()-1,i+1)]
		var v = Vector3(ate[1]-de[1],de[0]-ate[0],0).normalized()
		var raio = r*(1.12+.14*sin(i*1.6))
		if i==0 or i==linha.size()-1: raio *= .69
		var b = [p-v*raio*1.47,p-v*raio,p+v*raio,p+v*raio*1.42]
		if i:
			for k in 3:
				var c = Color(cor) if k==1 else Color(borda)
				face(st,a[k],b[k],a[k+1],c)
				face(st,b[k],b[k+1],a[k+1],c)
		a = b
	fechar(st,n,Vector3.ZERO)

func gravura(p):
	var n = grupo(self,p)
	# Cabeça, cabo, onda e rumo. A borda iluminada acompanha o corte escuro.
	var sulcos = [
		[[.06,-.07],[-.324,.286]],
		[[-.56,.08],[-.68,.22],[-.33,.58],[-.18,.45],[-.56,.08]],
		[[-.75,-.29],[-.56,-.34],[-.37,-.29],[-.17,-.16],[.01,-.16],[.21,-.3],[.4,-.33],[.63,-.25]],
		[[.2,.19],[.77,.19]],[[.51,.39],[.77,.19],[.52,-.03]]]
	for i in sulcos.size():
		var r = .062 if i==0 else .035
		entalhar(n,sulcos[i],r,"493a38","f9d99d",i*.001)
	return n

func fissuras(pai):
	for linha in [
		[[.24,1.88],[-.21,1.05],[.13,.58],[-.12,.15],[.31,-.34],[.04,-.94],[.26,-1.63]],
		[[-.12,.15],[-.59,-.23],[-.81,-.14],[-1.45,-.58]],
		[[.13,.58],[.72,.44],[.93,.75],[1.68,.66]],
		[[.04,-.94],[-.78,-1.15],[-1.16,-1.62]]]:
		entalhar(pai,linha,.043,"ffd682","372333",.035)

func carta():
	var papel = grupo(self,Vector3.ZERO)
	caixa(papel,Vector3.ZERO,Vector3(1.46,.9,.025),"d3a156")
	var folha = caixa(papel,Vector3(0,.01,.015),Vector3(1.411,.845,.009),"f9da97")
	folha.material_override = pintar("mix(vec3(.57,.4,.24), vec3(.91,.79,.55), smoothstep(-.40,-.22,local.y+.23*(f.g-.5)+.07*d.r))")
	for lado in [-1,1]:
		fio(papel,Vector3(-.74,.44*lado,.012),Vector3(.74,.44*lado,.012),.034,"d7ad6c")
	for i in [-1,1]:
		traco(papel,[[.646*i,.33],[.646*i,-.308]],.002,"9b633e",.025)
		traco(papel,[[.596*i,.282],[.383*i,.282]],.003,"94552f",.025)
		traco(papel,[[.537*i,.322],[.342*i,.322]],.002,"94552f",.025)
	for i in 18:
		oval(papel,Vector3(-.55+i*.042,-.228+.027*cos(i*.49),.022),Vector3(.011,.005,.002),"956646")
	for q in [["ORDEM DE ROTA",.29,.00083],["Posto das Falésias",.12,.00123],["Fortaleza da Torre",-.042,.00123]]:
		var txt = Label3D.new()
		txt.font_size = 76
		txt.pixel_size = q[2]
		txt.text = q[0]
		txt.position = Vector3(-.068,q[1],.029)
		txt.modulate = Color("392638")
		txt.outline_size = 0
		papel.add_child(txt)
	var selo = grupo(papel,Vector3(.505,-.233,.035))
	selo.scale *= .87
	var lacre = MeshInstance3D.new()
	lacre.mesh = preload("110.res")
	lacre.scale = Vector3(.404,.38,.096)/lacre.mesh.get_aabb().size
	lacre.position = Vector3(0,0,.015) - lacre.mesh.get_aabb().get_center()*lacre.scale
	selo.add_child(lacre)
	papel.hide()
	return papel
