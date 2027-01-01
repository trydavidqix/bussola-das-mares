extends "res://world/village/painter.gd"

const Kit=preload("res://world/kit/kit.gd")
const Casas=preload("res://world/city/townhouse_kit.gd")
const RUA=[
	[65,5,1.42,3],[57,17,.29,1],[66,31,2.95,2],[86,14,-1.47,5],
	[85,-16,-.6,2],[92,54,2.65,1],[106,58,2.75,4],[114,67,2.9,3],
	[134,53,.28,5],[131,66,-2.74,2],[145,59,-2.8,1]]
const CAMPOS=[Rect2(23,11,11,12),Rect2(36,9,12,13),Rect2(23,25,12,11)]
const PONTES=[[Vector2(80,28),Vector2(87,44)],[Vector2(-11,29),Vector2(0,16)]]

static func livre(item) -> bool:
	var p:=Vector2(item.x,item.z)
	if p.x < -18 or p.x>155 or p.y>74 or p.y< -26: return true
	for c in RUA:
		if p.distance_to(Vector2(c[0],c[1]))<5: return false
	for campo in CAMPOS:
		if campo.grow(2.4).has_point(p): return false
	for ponte in PONTES:
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p,ponte[0],ponte[1]))<3: return false
	return not (Rect2(63,13,10,9).has_point(p) or Rect2(81,-9,10,10).has_point(p) or Rect2(97,36,16,12).has_point(p) or Rect2(116,48,13,9).has_point(p))

func montar(vila):
	var ilha=vila.ilha
	var feira=vila.lote("village-square",O,-.93,.06)
	var mercado=preload("res://world/village/market.gd").new()
	for i in [-1,1]:
		var p:Vector3=X*i*1.72
		mercado.local(p,i*.07)
		mercado.banca("cf462f" if i<0 else "dd9c39",i<0)
		mercado.volta()
		vila.caixa(p+Y*.6,Vector3(3.12,1.2,2.15))
	mercado.juntar(feira,"Mercado",85).create_trimesh_collision()
	vila._base(feira,-Z*.1,7.3,3.8)
	for i in RUA.size():
		var c=RUA[i]
		var pos:=Vector3(c[0],ilha.altura(c[0],c[1])+.05,c[1])
		var casa:=Kit.peca("casa_%d"%c[3],true,-1,Casas.tom(i))
		casa.transform=Transform3D(Basis(Y,c[2]+PI).scaled(Vector3.ONE*.86),pos)
		for frente in casa.find_children("LOD0","MeshInstance3D",true,false):
			frente.create_trimesh_collision()
		vila.exterior.add_child(casa)
		var tam:Vector2=Casas.CORPO[c[3]]*.86
		local(pos,c[2])
		caixa(-Y*.78,Vector3(tam.x,1.56,tam.y),"9c8271",.035)
		volta()
	juntar(vila.exterior,"Alicerces",130).create_trimesh_collision()
	for ponte in PONTES: _ponte(vila,ponte[0],ponte[1])
	for campo in CAMPOS: _campo(ilha,vila.exterior,campo)

func _ponte(vila,a:Vector2,b:Vector2):
	var ponte:=Node3D.new()
	vila.exterior.add_child(ponte)
	var ini:=Vector3(a.x,vila.ilha.altura(a.x,a.y)+.045,a.y)
	var fim:=Vector3(b.x,vila.ilha.altura(b.x,b.y)+.045,b.y)
	ponte.position=ini
	ponte.look_at(fim,Y,true)
	var d:=ini.distance_to(fim)
	var n:=ceili(d/.34)
	for i in n:
		var p:Vector3=Z*(i+.5)*d/n
		caixa(p-Y*.08,Vector3(3.2,.16,d/n-.009),sorte(["ac6940","b36b45","c18051","a7663f"]),.016)
	vila.solido=StaticBody3D.new()
	ponte.add_child(vila.solido)
	vila.caixa(Z*d*.5-Y*.12,Vector3(3.2,.24,d))
	for lado in [-1,1]:
		var x:Vector3=X*lado*1.46
		caixa(x+Z*d*.5-Y*.29,Vector3(.22,.31,d),ESC)
		for j in 7:
			var p:Vector3=x+Z*(.2+j*(d-.4)/6.)
			tubo(p-Y*3,p+Y*.94,.105,MEL)
			if j: rede(p-Z*(d-.4)/6.+Y*.77,p+Y*.77,.17,false)
		vila.caixa(x+Z*d*.5+Y*.4,Vector3(.18,.8,d))
	juntar(ponte,"Passarela",175)

func _campo(ilha,pai,r:Rect2):
	var piso := PackedVector3Array()
	for i in int(r.size.x):
		for j in int(r.size.y):
			var x:=r.position.x+i+.5
			var z:=r.position.y+j+.5
			var p:Vector3=Vector3(x,ilha.altura(x,z),z)
			caixa(p-Y*.09,Vector3(.99,.31,1.03),sorte(["9d6242","a96d46","996042"]),.06)
			# Só o topo de terra, sem colisão nas folhas.
			var a := p + Vector3(-.5,.065,-.5)
			piso.append_array([a,a+X,a+X+Z,a,a+X+Z,a+Z])
			if i%5==0: continue
			for k in 3:
				var raiz:=p+Z*(k-1)*.33+Y*.05
				var trigo:=r.position.x>35
				var tom=sorte(["eaba46","eecb67","c89c38"] if trigo else ["87972c","97b63b","658b32","628132"])
				for l in 6:
					var lado:=X.rotated(Y,l*1.047+rng.randf_range(-.3,.3))
					var meio:=raiz+lado*.13+Y*rng.randf_range(.27,.44)
					var ponta:=meio+lado*.19+Y*rng.randf_range(-.11,.12)
					var aba:=lado.cross(Y)*.12
					if trigo:
						aba*=.58
						ponta=meio+Y*rng.randf_range(.23,.44)
						if l%2==0:
							tubo(ponta-Y*.12,ponta+Y*.05,.037,tom,5,.008)
					for sinal in [-1,1]:
						var bordo:Vector3=meio+aba*sinal-Y*.046
						face([raiz,bordo,meio],tom,Y)
						face([meio,bordo,ponta],tom,Y)
	juntar(pai,"Horta",170)
	var forma := ConcavePolygonShape3D.new()
	forma.set_faces(piso)
	var corpo := StaticBody3D.new()
	corpo.name = "PisoHorta"
	corpo.shape_owner_add_shape(corpo.create_shape_owner(corpo),forma)
	pai.add_child(corpo)
