extends RefCounted


const Fauna := preload("res://world/painted/valley/animals.gd")
const L := 199
const C := 247
const PASSO := .375
const POCA := Vector2(0,23)
const AGUA := .0
const BACIA := Vector3(15.,1.83,-26.8)
var ruido := FastNoiseLite.new()
var chao: MeshInstance3D
var pigmento: ShaderMaterial
var toras: Array[MeshInstance3D] = []
var leste := PackedFloat32Array()
var sul := PackedFloat32Array()
var cotas := PackedFloat32Array()

func _init() -> void:
	ruido.seed = 8210
	ruido.frequency = .092

func leito(x: float) -> float:
	return 1.8*sin(x*.31)*smoothstep(2.,11.,absf(x))

func _largura(x: float,z: float) -> float:
	var lado := signf(z-leito(x))
	var curva := absf(leito(x+.5)-leito(x-.5))
	var recorte := .17*sin(1.09*x+lado)+.102*sin(2.05*x-1.6*lado)+.034*sin(3.47*x+.41*lado)
	return 1.935+recorte*(1.-smoothstep(.15,.55,curva)*.83)

func _garganta(x: float,z: float,y: float,r: float) -> float:
	# A cachoeira sai de uma sela entre dois espigões do mesmo terreno.
	# A rocha, a beira, o fundo e a colisão seguem esta única superfície.
	var a := x-BACIA.x
	var b := z-BACIA.z
	var pedra := ruido.get_noise_2d(x*4.4,z*4.4)
	var raio_lago := Vector2(a*.319,b*.373).length()
	var lago := raio_lago+.14*pedra+.045*cos(x*3.1+z)
	var fundo := BACIA.y-.29+.06*pedra+.57*smoothstep(.71,1.26,lago)
	y = lerpf(fundo,y,smoothstep(1.27,1.87,lago))
	# A margem continua além da lâmina, inclusive onde o vale desce.
	var margem := smoothstep(1.02,1.25,raio_lago)*(1.-smoothstep(2.08,2.52,raio_lago))
	y = lerpf(y,maxf(y,BACIA.y+.15+.06*pedra),margem)
	var topo := smoothstep(2.15,3.98,absf(a))
	var labio := 3.32-1.55*topo+.54*pedra*topo+.08*sin(x*2.)
	var crista := smoothstep(labio,labio+1.79+.5*topo,-b)
	var parede := 14.54+.14*pedra+topo*(1.71+3.1*r+2.17*pedra+1.1*cos(x*1.1-z*.64))
	var picos := .0
	for ponto: Vector3 in [Vector3(-4.37,-3.38,18.3),Vector3(-6.48,-6.76,14.1),Vector3(4.5,-2.16,16.3),Vector3(6.,-5.8,20.2)]:
		var raio := Vector2(a-ponto.x,b-ponto.y).length()+.4*pedra
		picos = maxf(picos,ponto.z*(1.-smoothstep(.12,3.64,raio)))
	var talude := (1.-smoothstep(6.6,9.2,absf(a)))*(1.-smoothstep(7.,10.4,-b))
	var cima := maxf(y,maxf(picos+1.38*pedra,parede*crista))
	return lerpf(y,cima,talude)

func caminho(z: float) -> float:
	return -2.72*sin((z-3.)*.285)*smoothstep(3.,7.,z)*(1.-smoothstep(12.,17.,z)) + 6.*smoothstep(3.,20.,-z)

func altura(x: float,z: float) -> float:
	var r := ruido.get_noise_2d(x,z)
	var d := absf(z-leito(x))
	var borda := maxf(absf(x)-16.5+sin(z*.39)*1.95,maxf(z-28.,-z-32.))+r*2.
	var serra := smoothstep(.0,4.7,borda)*(9.+5.*r+1.24*cos(x*.55+z*.86))
	var fora := smoothstep(2.4,10.,absf(x-caminho(z)))
	var y := .48 + smoothstep(4.,12.8,z)*3.54-2.78*smoothstep(14.5,21.6,z)
	y += (r*1.67+.34*sin(z*.58+x*.8))*fora*smoothstep(4.5,9.,d)*(1.-smoothstep(15.,20.,-z))
	y += (1.36+r*.59)*smoothstep(8.,17.,-z)
	# A borda sobe ao longo de várias faces, inclusive nas diagonais.
	var lagoa := Vector2(x*.71,(z-23.)*.92).length()
	y -= .16*(1.-smoothstep(.39,1.31,lagoa+.087*sin(4.*x+z)+.065*cos(7.*z-2.*x)+.044*sin(9.*x+6.*z)))
	# A praia baixa tem uma cota própria. Não somar aqui as rampas do
	# pasto nem o aclive do mirante ao declive de saída da água.
	var praia := clampf(.668*(d-_largura(x,z)),-1.32,.48) if d<3.1 else .48
	var piso := lerpf(praia,y,smoothstep(2.75,4.55,d))+serra
	if z< -21. and x>5. and x<25. and z> -38.: piso = _garganta(x,z,piso,r)
	var p := Vector2(x,z)
	if z < -17.:
		# O aclive só começa além das garras dianteiras da mãe.
		var clareira := 1.84+.145*smoothstep(-25.26,-23.72,z)
		return lerpf(clareira,piso,smoothstep(4.5,6.45,p.distance_to(Fauna.MAE)))
	if absf(z)>16. or d<=2.75: return piso
	for item: Array in Fauna.PASTO:
		var delta: Vector2 = p-item[1]
		if absf(delta.x)>6.6 or absf(delta.y)>4.8: continue
		var longo: bool = item[0]=="pescocudo-longe"
		var eixo := Vector2(sin(item[2]),cos(item[2]))
		# O terreno sob a cauda baixa precisa da mesma planície das patas.
		var apoio := delta-eixo*clampf(delta.dot(eixo),-4.42 if longo else -1.68,3.8 if longo else 1.65)
		var peso := (1.-smoothstep(1.69,3.25,apoio.length()))*smoothstep(2.75,3.62,d)
		piso = lerpf(piso,item[3],peso)
	return piso

func ponto(p: Vector2, h := 0.) -> Vector3:
	return Vector3(p.x,altura(p.x,p.y)+h,p.y)

# Mesmos três vértices e diagonal usados pela física, inclusive na transição
# da malha fina da poça para as encostas. Evita apoiar um objeto na curva
# teórica quando a face plana do chão fica alguns centímetros mais abaixo.
func face(x: float,z: float) -> float:
	var i := clampi(leste.bsearch(x)-1,0,L-2)
	var j := clampi(sul.bsearch(z)-1,0,C-2)
	var k := j*L+i
	var u := clampf(inverse_lerp(leste[i],leste[i+1],x),0.,1.)
	var w := clampf(inverse_lerp(sul[j],sul[j+1],z),0.,1.)
	if u+w<=1.:
		return (1.-u-w)*cotas[k]+u*cotas[k+1]+w*cotas[k+L]
	return (u+w-1.)*cotas[k+L+1]+(1.-u)*cotas[k+L]+(1.-w)*cotas[k+1]

func montar(pai: Node3D, obra: Object) -> void:
	chao = MeshInstance3D.new()
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in C:
		var z := (j-115-clampf((j-171)*.75,0.,30.))*PASSO
		sul.append(z)
		for i in L:
			var x := (i-84-clampf((i-79)*.75,0.,30.))*PASSO
			var y := altura(x,z)
			if j==0: leste.append(x)
			cotas.append(y)
	# Inclinação da face real, compartilhada pelos três cantos, inclusive
	# na diagonal. A transição para a relva fica no terreno deitado.
	var rocha := PackedFloat32Array()
	rocha.resize(cotas.size())
	for j in C-1:
		for i in L-1:
			var k := j*L+i
			var dx := leste[i+1]-leste[i]
			var dz := sul[j+1]-sul[j]
			for canto in [k,k+L+1]:
				var gradiente := Vector2((cotas[canto]-cotas[k+1])/dx,(cotas[canto]-cotas[k+L])/dz)
				if canto!=k:
					gradiente = Vector2((cotas[canto]-cotas[k+L])/dx,(cotas[canto]-cotas[k+1])/dz)
				var peso := smoothstep(.5,.91,gradiente.length())
				rocha[canto] = maxf(rocha[canto],peso)
				rocha[k+1] = maxf(rocha[k+1],peso)
				rocha[k+L] = maxf(rocha[k+L],peso)
	for j in C:
		var z := sul[j]
		for i in L:
			var x := leste[i]
			var y := cotas[j*L+i]
			s.set_normal(Vector3(altura(x-.18,z)-altura(x+.18,z),.36,altura(x,z-.18)-altura(x,z+.18)).normalized())
			var dist := x-caminho(z)
			var barro := 1.-smoothstep(.71,2.52,absf(dist)+.2*sin(x*3.+z*2.))
			var margem := 1.-smoothstep(.06,.68,y)
			s.set_color(Color(barro,margem,maxf(rocha[j*L+i],smoothstep(4.8,9.,y))))
			s.set_uv(Vector2(dist,z))
			s.add_vertex(Vector3(x,y,z))
	for j in C-1:
		for i in L-1:
			var k := j*L+i
			for t: int in [0,1,L,1,L+1,L]: s.add_index(k+t)
	chao.name = "Margens"
	chao.mesh = s.commit()
	pigmento = null
	chao.material_override = pigmento
	pai.add_child(chao)
	obra.fisica(chao)
	_tronco(pai,obra,0.,0.,.53,4.65,.0)
	_tronco(pai,obra,-1.36,-.015,.405,4.31,1.78)
	_tronco(pai,obra,7.23,.27,.39,4.57,3.8)

# Seções de madeira e casca da vila. A ponta se enterra na margem, sem degrau.
func _tronco(pai: Node3D, obra: Object, x: float, giro: float, r: float, meio: float, fase: float) -> void:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 21
	const M := 25
	var queda := Vector2(.09,.09)
	var larga := toras.is_empty()
	var largura := r*1.39 if larga else r
	for lado in 2:
		var z := (2.*lado-1.)*meio
		var cx := x+giro*z+.07*sin(z+fase)
		for i in 41:
			var px := cx+1.15*largura*(i/20.-1.)
			queda[lado] = maxf(queda[lado],.64-face(px,z+leito(x))-.08)
	for j in M:
		var u := j/float(M-1)
		var z := (u-.5)*2.*meio
		var recuo := (queda.x if u<.5 else queda.y)*pow(absf(2.*u-1.),4)
		var centro := Vector3(x+giro*z+.07*sin(z+fase),.64-r-recuo,z+leito(x))
		for k in N:
			var a := k*TAU/(N-1)
			var n := Vector3(cos(a),sin(a),0)
			var raio := r*(1.+.04*sin(a*7.+fase+.23*z)+.039*sin(a*3.+fase)+.05*cos(2.7*u))
			s.set_color(Color(.94,.82,.67))
			s.set_uv(Vector2(a/TAU,z*.35))
			s.set_normal(n)
			var casca := n*raio
			if larga:
				# Dorso gasto e largo. A colisão nasce da mesma casca.
				casca.x *= largura/r
				if n.y>0.:
					casca.y = lerpf(casca.y,r-.033*n.x*n.x+.009*sin(z*1.7+a),smoothstep(.15,.55,n.y))
			if j==0 or j==M-1:
				var fibra := sin(a*7.+fase)*.082+.053*cos(a*9.-fase)+.057*sin(a*3.)
				casca.z += (1. if j else -1.)*(.1+fibra)
			s.add_vertex(centro+casca)
		if j==0 or j==M-1:
			var ponta := centro+Vector3(0,0,.065 if j else -.065)
			s.set_color(Color(1,1,1))
			s.set_uv(Vector2(.5,.5))
			s.set_normal(Vector3.BACK if j else Vector3.FORWARD)
			s.add_vertex(ponta)
			var k := 0 if j==0 else j*N+1
			for i in N-1:
				s.add_index(k+N)
				s.add_index(k+i+(1 if j else 0))
				s.add_index(k+i+(0 if j else 1))
	for j in M-1:
		for i in N-1:
			var k := j*N+i+(1 if j else 0)
			for t: int in [0,N,1,1,N,N+1]: s.add_index(k+t+(1 if j==0 and t>=N else 0))
	var m := MeshInstance3D.new()
	m.name = "Tronco%d" % toras.size()
	m.mesh = s.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("a36c4c")
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.material_override = mat
	pai.add_child(m)
	toras.append(m)
	obra.fisica(m,true)
