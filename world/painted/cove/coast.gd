extends "painting.gd"
const BASE = "res://world/painted/cove/"
var ilha
# A ilha dos Sonhos alterna este grupo ao anoitecer. A luz da gruta é permanente.
var luzes = Node3D.new()
var catalogo = {}
var caido
var no
var parede
var cascalho
var fechado
var prancha
var barco
var fruta
var medalhao
var ordem
var granito
var formas_rocha = {}
var luz_bau
var tampa
var pegadas = []
var tranca

func solo(x,z):
	return Vector3(x,ilha.altura(x,z),z)

func peca(id,x,z,esc=1.,graus=0.,dy=0.):
	var n = load(catalogo.get(id,BASE+id+".scn")).instantiate()
	n.position = solo(x,z)+Vector3.UP*dy
	n.rotation_degrees.y = graus
	n.scale *= esc
	for c in n.find_children("*","CollisionShape3D",true,false): c.disabled = true
	if id=="coqueiro":
		# Apenas o tronco do primeiro nivel de detalhe, sem folhas ou cocos.
		var lote = n.get_node("Brisa").get_child(0)
		var mm = lote.multimesh
		if not formas_rocha.has(mm.mesh):
			formas_rocha[mm.mesh] = ilha.tronco_palma(mm.mesh)
		var corpo = StaticBody3D.new()
		lote.add_child(corpo)
		for i in mm.instance_count:
			var dono = corpo.create_shape_owner(lote)
			corpo.shape_owner_set_transform(dono, mm.get_instance_transform(i))
			corpo.shape_owner_add_shape(dono, formas_rocha[mm.mesh])
	if id=="caixa_aberta": n.get_node("Arte").create_trimesh_collision()
	if id in ["prancha","fogueira","lanterna"]:
		# Um apoio contínuo por peça, sem prender os pés nas frestas.
		for mi in n.find_children("*","MeshInstance3D",true,false):
			if id=="prancha": mi.create_trimesh_collision()
			else: mi.create_convex_collision(true, false)
	if id=="rochedo" or id.begins_with("parede"):
		for mi in n.find_children("*","MeshInstance3D",true,false):
			if id=="rochedo":
				mi.material_override = granito
				if dy>=0: continue # pedras do teto
			# As peças repetidas compartilham a forma da própria malha.
			if not formas_rocha.has(mi.mesh):
				formas_rocha[mi.mesh] = mi.mesh.create_trimesh_shape()
			var corpo = StaticBody3D.new()
			var forma = CollisionShape3D.new()
			forma.shape = formas_rocha[mi.mesh]
			corpo.add_child(forma)
			mi.add_child(corpo)
	add_child(n)
	return n

func montar(mapa):
	ilha = mapa
	add_child(luzes)
	granito = pintar("vec3(.62,.54,.51) + .11*normal_local.y")
	var raiz = "res://world/painted/dreams/pieces/"
	for d in JSON.parse_string(FileAccess.get_file_as_string(raiz+"catalog.json")):
		catalogo[d.nome] = raiz+d.familia+"/"+d.nome+".scn"
	peca("gigante",63.3,-105.35,1.,-92)
	peca("fogueira",28.5,-105.3)
	for i in 4:
		peca("prancha",32+i*.22,-108.2+i*.34,1.16,12-i*5)
	peca("corda",31,-107.5)
	peca("caixa_aberta",26,-102,.95,-35)
	peca("bandeira",22,-106.5,1.14,136)
	for i in 6:
		for lado in [-1,1]:
			var x = 56-i*3.35
			var z = -106+lado*(4.7+sin(i*2.)*.7)
			peca("parede"+str(1+i%3),x,z,1.12,(180 if lado>0 else 0)+sin(i)*10,-1.7)
			peca("samambaia",x-.5,z-lado*1.6,1.15,i*44,-.26)
			peca("arbusto",x+1,z-lado*1.3,1.2,i*45,-.2)
	for q in [[34,-102],[19,-106],[30,-99],[19,-91],[32,-94],[-1,-110],[8,-109],[36,-111]]:
		peca("coqueiro",q[0],q[1],1.22,q[0]*22,-.16)
		peca("bananeira",q[0]+1,q[1],.76,q[0]*35,-.16)
		peca("folhagem",q[0]-.7,q[1]+.5,1.15,30,-.14)
	peca("toca",24,-91.47,.72,180,-.19)
	oval(self,Vector3(24,1.5,-91.53),Vector3(1.37,1.17,.54),"322e3d")
	acampamento()
	gruta()
	ordem = carta()
	var arvore = peca("fruteira",26,-93,1.13,52)
	fruta = arvore.get_node("Fruta1/Arte").duplicate()
	add_child(fruta)
	fruta.hide()
	medalhao = peca("medalhao",25,-94,2.52)
	medalhao.hide()
	barco = preload("res://world/village/grandpa_boat.tscn").instantiate()
	add_child(barco)
	barco.position = Vector3(3,0,-117)
	# Atrás da face das rochas, fechar as emendas da descida.
	for lado in [-1,1]:
		solido(Vector3(48,6,-106+lado*4.85),Vector3(24,22,.55))
	solido(Vector3(59,10,-106),Vector3(1,7,9))
	solido(Vector3(19,3,-106),Vector3(.68,6,14))
	# A borda da toca acompanha a frente da fruteira e das pedras.
	solido(Vector3(25,3,-93.78),Vector3(18,6,.76))
	solido(Vector3(32,3,-96),Vector3(.72,6,11))

func acampamento():
	# Quilha, cinza fria, estilhaços de madeira.
	for i in 8:
		for lado in [-1,1]:
			var p = solo(33+lado*(.61-i*.039),-109-i*.27)
			var risco = oval(self,p,Vector3(.061,.012,.22),"aa7643")
			risco.rotation.y = lado*.15
			risco.rotation.x = atan2(solo(p.x,p.z-.2).y-solo(p.x,p.z+.2).y,.4)
		var cinza = solo(28.5+sin(i*2.)*.26,-105.3+cos(i*2.)*.25)
		oval(self,cinza+Vector3.UP*.084,Vector3(.15,.077,.08),"4c4146")
		caixa(self,solo(31+cos(i)*1.1,-107+sin(i*2.7)*.4),Vector3(.14,.059,.046),"b47641").rotation.y = i
	bloco(self,Vector3(26,3.01,-108.89),Vector3(2.94,4.2,1.48),"887877",.24)
	solido(Vector3(26,3,-108.89),Vector3(2.8,4.2,1.47))
	gravura(Vector3(26.14,3.86,-108.13))
	bloco(self,Vector3(24.39,2.18,-108.34),Vector3(1.38,2.74,1.48),"706a70").create_convex_collision(true, false)
	bloco(self,Vector3(24.09,1.65,-107.51),Vector3(1.24,1.31,1.47),"8f827a").create_convex_collision(true, false)
	for q in [[25,-109.4],[27.57,-108.92],[22.7,-107.22],[30.8,-100.54]]:
		peca("rochedo",q[0],q[1],1.13,q[0]*12,-.36)
		peca("samambaia",q[0]-.2,q[1]+.84,.77,0,-.18)
	peca("tenda",28.3,-101.3,.93,168)
	solido(Vector3(28.3,1.87,-101.3),Vector3(2.72,1.65,1.68))
	peca("arbusto",29.7,-101.19,.81,33,-.1)
	peca("folhagem",21,-93.5,1.26,14,-.2)
	peca("bananeira",21.2,-92.1,1.19,64,-.14)
	peca("rochedo",24,-89.86,1.55,0,-.52)
	peca("corda",21.52,-103)
	for q in [[21.93,-104,-.27],[21.5,-105.3,.38],[22,-104.5,.04],[22.64,-105.95,.76]]:
		var n = caixote(solo(q[0],q[1])+Vector3.UP*(1.46 if q[2]==.04 else .49))
		n.rotation.y = q[2]
		solido(n.position,Vector3(1.13,.91,.86)).rotation.y = q[2]
	caido = caixote(Vector3(23.4,1.92,-103.35))
	caido.rotation.z = .49
	no = grupo(self,caido.position)
	no.rotation.z = .49
	for i in 3:
		var x = (i-1)*.056
		fio(no,Vector3(x,-.51,.56),Vector3(x,.52,.56),.031,"eacc87")
		fio(no,Vector3(x,.51,.56),Vector3(x,.51,-.5),.03,"bd843e")
	for lado in [-1,1]:
		var inicio = Vector3(0,.06,.617)
		for i in range(1,13):
			var a = TAU*i/12.
			var p = Vector3(lado*(1.-cos(a))*.158,.06+.089*sin(a)+.045*(1.-cos(a)),.63+.019*sin(a))
			fio(no,inicio,p,.025,"f5c46b" if i<7 else "de9e4a")
			inicio = p
		fio(no,Vector3(.01,.06,.617),Vector3(.19*lado,-.19,.58),.028,"d99a49")
	oval(no,Vector3(0,.06,.635),Vector3(.063,.075,.047),"fcd379")
	fio(no,Vector3(0,.1,.56),Vector3(-1.6,.12,-.7),.032,"eec072")
	tranca = solido(Vector3(23.4,1.92,-103.38),Vector3(1.4,1.5,1.14))
	for i in 9:
		var x = 23.88+sin(i*.79)*.38
		var z = -101.+i*.78
		var pe = grupo(self,solo(x,z))
		pe.rotation.y = .32*cos(i*.79)
		for lado in [-1,1]:
			var pata = Vector3(lado*.09,.008,lado*.096)
			oval(pe,pata,Vector3(.046,.008,.064),"996641")
			for dedo in [-1,0,1]:
				oval(pe,pata+Vector3(.032*dedo,0,.081-.009*absf(dedo)),Vector3(.012,.008,.024),"996641")
		pe.hide()
		pegadas.append(pe)
	for q in [[22,-91.7],[26.8,-91.3],[29,-92],[19,-92]]:
		peca("rochedo",q[0],q[1],1.51,q[0]*14,-.4)
		peca("samambaia",q[0],q[1]-1,.77,q[0]*64,-.16)

func gruta():
	for i in 7:
		var x = 16.3-i*2.45
		for lado in [-1,1]:
			if lado==-1 and i>=5: continue
			for k in 2:
				var p = Vector3(x+.13*k,1.81+2.31*k,-96+lado*(3.25+.22*sin(i)))
				bloco(self,p,Vector3(3.35,3.38,2.25),["665474","534a68","54516e"][i%3],.29).rotation.y = .12*sin(i)
		bloco(self,Vector3(x,5.75+.32*sin(i*3.4),-96),Vector3(3.74,2.+sin(i)*.45,7.98),"61566c",.24)
		peca("rochedo",x,-96,1.85+cos(i*3.4)*.51,i*43,4.32)
		peca("arbusto",x,-98,1.96,i*23,4.68)
	for i in 4:
		var z = -99.5-i*2.42
		for lado in [-1,1]:
			bloco(self,Vector3(2.97+lado*3.09,2.89,z),Vector3(2.14,5.31,3.72),"595372",.22)
		bloco(self,Vector3(3,5.8,z),Vector3(8,2.35,3.61),"706778",.26)
		peca("rochedo",3,z,1.83,i*56,4.39)
	# A borda do corredor acompanha as pedras salientes junto ao baú.
	solido(Vector3(8.7,3,-94.16),Vector3(18,6,1.1))
	solido(Vector3(11.5,3,-98.51),Vector3(13.3,6,1.1))
	for lado in [-1,1]:
		solido(Vector3(3+lado*2.58,3,-101 if lado<0 else -102.74),Vector3(1.12,6,12.76 if lado<0 else 9.28))
		var z = -96+lado*3.14
		peca("rochedo",17.1,z,1.33,lado*65,-.35)
		peca("folhagem",17.9,z,.92,0,-.12)
		peca("samambaia",18.64,z-lado*.85,.68,0,-.13)
		peca("cipo",17.37,z,1.28,90,2.67)
		peca("samambaia",3+lado*2.04,-108,.94,0,-.15)
	# Espessura contínua até o encontro dos dois corredores.
	bloco(self,Vector3(.14,2.95,-96),Vector3(2.25,5.71,5.6),"575472",.26)
	# A areia da própria ilha aparece entre as pedras, sem degrau na entrada.
	var piso = bloco(self,Vector3(9.6,1.13,-96),Vector3(16.8,.12,4.89),"514963",.025)
	var margem = pintar("vec3(.32,.29,.39)")
	margem.shader.code = margem.shader.code.replace("ROUGHNESS = .95;", """
	float borda = local.x + .21*local.z*local.z + .85*(f.g-.5) + .47*(d.r-.5);
	ALPHA = 1.-smoothstep(5.5,8.0,borda);
	ROUGHNESS = .95;""")
	piso.material_override = margem
	piso.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bloco(self,Vector3(3,1.13,-102),Vector3(4.62,.12,9.95),"585574",.025)
	# Piso contínuo sobre as emendas da malha de altura no túnel de saída.
	solido(Vector3(3,1.13,-102),Vector3(4.62,.12,9.95))
	for q in [[13,-96.8],[5,-95.7],[3,-102.8]]:
		luz(Vector3(q[0],3.16,q[1]),"7ddaf6",1.56,5.84)
	luz_bau = luz(Vector3(9.32,2.53,-96.31),"ffca81",2.3,4.6)
	montar_bau()
	for i in 12:
		var lado = 1 if i%2 else -1
		var p = Vector3(1.65+i*1.35,4.77,-96+lado*(1.73+.16*cos(i*4.)))
		var n = bloco(self,p,Vector3(1.63,1.24+.52*cos(i),1.11),"49506b",.34)
		n.rotation.x = lado*.74
		if i>3 and i%3==0: peca("cipo",p.x,p.z,.65,70*i,2.16)
	for i in 10:
		var n = peca("rochedo",1.82+i*1.48,-94.16 if i%2 else -97.8,.34+sin(i)*.14,i*26,-.32)
		n.scale.x *= 1.33
		if i%2==1: peca("samambaia",n.position.x,n.position.z,.44,i*62,-.09)
	peca("lanterna",8.03,-97.18,1.48,38,.05)
	luz(Vector3(8.06,1.87,-97.26),"ffb45b",.8,2.18)
	for i in 28:
		var x = 1.6+i*.57
		var z = -96+(-1 if i%2 else 1)*(1.76+.18*sin(i))
		var borda = bloco(self,Vector3(x,1.21,z),Vector3(.78,.32+.33*cos(i*1.52)*cos(i*1.52),.47),"77728a",.35)
		borda.rotation.y = i*.54
		borda.create_convex_collision(true, false)
	parede = solido(Vector3(16.35,2.97,-96),Vector3(1.,4.1,4.72))
	var face_parede = grupo(parede,Vector3(.52,0,0))
	face_parede.rotation.y = PI*.5
	bloco(face_parede,Vector3(0,0,-.5),Vector3(5.,4.14,1.),"976753",.12)
	fissuras(face_parede)
	for s in [-1,1]:
		for i in 4:
			var pedra = bloco(self,Vector3(16.83,1.69+i*.92,-96+s*(2.09+.13*sin(i*3.6+s))),Vector3(.81,1.32,.82),"61566c",.31)
			pedra.rotation.x = .27*sin(i*1.72+s)
	cascalho = solido(Vector3(20.3,1.71,-96),Vector3(1.,1.16,3.18))
	for i in 8:
		bloco(cascalho,Vector3(sin(i)*.23,-.33 if i<5 else .17,((i%5)-2+(1 if i>=5 else 0))*.58),Vector3(.85,.76,.81),"a77857",.32).rotation.y = i*1.74
	luz(Vector3(18,2.9,-96),"ffca84",1.42,3.86)

func soltar():
	no.hide()
	caido.position = Vector3(24.45,1.68,-104.19)
	caido.rotation.z = 0.
	# Ao soltar a corda, o bloqueio passa a acompanhar a caixa no novo apoio.
	var pontos := PackedVector3Array()
	for t in caido.get_children():
		if t is MeshInstance3D and t.mesh is BoxMesh:
			pontos.append_array(t.transform * t.mesh.get_faces())
	var casco := ConvexPolygonShape3D.new()
	casco.points = pontos
	tranca.transform = caido.transform
	tranca.get_child(0).shape = casco

func quebrado(n):
	n.collision_layer = 0
	n.hide()

func romper(n):
	quebrado(n)
	var grande = n==parede
	for i in (21 if grande else 11):
		var p = n.position+Vector3(.3,sin(i*3.)*(1.43 if grande else .31),sin(i*6.7)*1.5)
		var pedaco = bloco(self,p,Vector3(.5,.53,.73)*(.46+.44*absf(sin(i))),"b48057",.35)
		var fim = Vector3(p.x+cos(i*4.5)*1.74,1.08,-96+signf(p.z+96)*1.68)
		var t = pedaco.create_tween().set_parallel()
		t.tween_property(pedaco,"rotation",Vector3(i,3,2),.75)
		t.tween_property(pedaco,"position",p.lerp(fim,.45)+Vector3.UP*.46,.22)
		t.chain().tween_property(pedaco,"position",fim,.48).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.chain().tween_property(pedaco,"scale",Vector3.ONE*.01,.42)
		t.chain().tween_callback(pedaco.queue_free)

# Recortar a tampa do baú fechado evita introduzir a coroa e o ouro do baú do navio.
func montar_bau():
	fechado = preload("res://world/painted/ship/bau-fechado.scn").instantiate()
	add_child(fechado)
	fechado.position = Vector3(9,1.19,-97.14)
	fechado.scale *= 1.66
	fechado.rotation.y = .42
	var mi = fechado.find_children("*","MeshInstance3D",true,false)[0]
	var material = mi.get_active_material(0)
	var dados = mi.mesh.surface_get_arrays(0)
	var indices = dados[Mesh.ARRAY_INDEX]
	var sup = PackedInt32Array()
	var inf = PackedInt32Array()
	var y = .358
	for i in range(0,indices.size(),3):
		var altura = 0.
		for k in 3: altura += dados[Mesh.ARRAY_VERTEX][indices[i+k]].y
		var alvo = sup if altura>3*y else inf
		for k in 3: alvo.append(indices[i+k])
	tampa = grupo(fechado,Vector3(0,y,-.248))
	for lista in [inf,sup]:
		dados[Mesh.ARRAY_INDEX] = lista
		var novo = ArrayMesh.new()
		novo.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,dados)
		novo.surface_set_material(0,material)
		var parte = mi
		if lista==sup:
			parte = MeshInstance3D.new()
			tampa.add_child(parte)
			parte.position = -tampa.position
		parte.mesh = novo
		# As duas malhas compartilham vértices. Só as faces usadas pertencem a cada metade.
		var casco := ConvexPolygonShape3D.new()
		casco.points = novo.get_faces()
		var apoio := StaticBody3D.new()
		var forma := CollisionShape3D.new()
		forma.shape = casco
		apoio.add_child(forma)
		parte.add_child(apoio)
	var madeira = pintar("vec3(.58,.34,.19)")
	caixa(tampa,Vector3(0,.012,.248),Vector3(.746,.034,.501),"76432e").material_override = madeira
	for s in [-1,1]:
		caixa(tampa,Vector3(s*.327,-.014,.248),Vector3(.051,.026,.468),"502d20")
		caixa(tampa,Vector3(0,-.013,.248+s*.217),Vector3(.74,.02,.036),"512c22")
		for u in [-1,1]:
			oval(tampa,Vector3(s*.327,-.034,.248+u*.178),Vector3(.013,.007,.013),"dda258")
	for i in 4:
		caixa(tampa,Vector3(0,-.006,.104+i*.096),Vector3(.611,.013,.091),"8a4c24").material_override = madeira
	caixa(fechado,Vector3(0,y-.012,0),Vector3(.728,.024,.493),"452e2d")
	for i in [-1,1]:
		caixa(fechado,Vector3(.379*i,y,0),Vector3(.032,.068,.51),"75432d")
		caixa(fechado,Vector3(0,y,.251*i),Vector3(.77,.073,.047),"935537").material_override = madeira
	prancha = grupo(fechado,Vector3(.19,.254,.266))
	prancha.rotation.z = -.37
	for i in 3:
		caixa(prancha,Vector3(0,i*.022,.006),Vector3(.29+i*.033,.024,.038),"ae7344" if i!=1 else "cf9962")
	prancha.rotation.y = -.16

func abrir_bau():
	tampa.rotation.x = -1.82
	prancha.hide()
