extends "res://world/village/painter.gd"
# Um só lote. UV locais em metros no corte da madeira e em voltas no cabo.
func _init() -> void:
	mat = pintar(preload("pier.gdshader"))
	torto = 0.0

func ponto(p: Vector3, n: Vector3, c: Color, uv: Vector2) -> void:
	v.append(p)
	ns.append(n.normalized())
	col.append(c)
	bordas.append(uv)

func tri(a: int, b: int, c: int) -> void:
	ix.append(a)
	if (v[b]-v[a]).cross(v[c]-v[a]).dot(ns[a]+ns[b]+ns[c]) > 0:
		ix.append(c)
		ix.append(b)
	else:
		ix.append(b)
		ix.append(c)

func ligar(i: int, passo: int) -> void:
	tri(i-passo-1,i-passo,i)
	tri(i-passo-1,i,i-1)

func poste(a: Vector3, b: Vector3, r: float, topo: float, tinta: String) -> void:
	var y := (b-a).normalized()
	var x := y.cross(Z).normalized()
	var z := x.cross(y)
	var fase := b.x*13.7+b.z
	var lados := 24
	for j in 4:
		for i in lados+1:
			var t := TAU*i/lados
			var d := x*cos(t)+z*sin(t)
			var lasca := pow(maxf(0,cos(t*3+fase)),12)*0.007
			var desgaste := 0.002*sin(5*t+fase)+0.001*sin(9*t)-lasca
			var raio: float = [r,topo,topo-.009,topo-.009][j]
			var altura: float = [0,-.015,-.002,-.002][j]
			var p := (a if j==0 else b+y*(altura+desgaste)) + d*(raio+desgaste*.43)
			var n := d.slerp(y,[0.,.07,.95,1.][j])
			var c := variar(tinta,[.6,1.,1.3,1.26][j])
			c.a = (10. if j==3 else 2.)/255.
			ponto(p,n,c,Vector2(cos(t),sin(t))*raio if j==3 else Vector2(float(i)/lados,p.y))
			if i and j in [1,2]:
				ligar(v.size()-1,lados+1)
	var centro := v.size()
	var corte := col[-1]
	ponto(b-Y*.003,y,corte,Vector2.ZERO)
	for i in lados:
		tri(centro,centro-i-1,centro-i-2)

func cabo(linha: PackedVector3Array, raio: float, lados := 5, tinta := "d6964c") -> void:
	var cor_fio := cor(tinta)
	cor_fio.a = 11./255.
	var s := 0.
	var ref := Y if absf((linha[1]-linha[0]).normalized().y)<.91 else X
	for j in linha.size():
		var dir := (linha[mini(j+1,linha.size()-1)]-linha[maxi(j-1,0)]).normalized()
		ref = ref.slide(dir).normalized()
		var lateral := dir.cross(ref)
		if j:
			s += linha[j].distance_to(linha[j-1])
		for i in lados+1:
			var f := float(i)/lados
			var d := ref*cos(TAU*f)+lateral*sin(TAU*f)
			ponto(linha[j]+raio*d,d,cor_fio,Vector2(f,s/(raio*4.8)))
			if i and j:
				ligar(v.size()-1,lados+1)
		if j==0 or j==linha.size()-1:
			var fim := v.size()-1
			for i in range(1,lados-1):
				if j!=0:
					ix.append_array([fim,fim-i,fim-i-1])
				else:
					ix.append_array([fim,fim-i-1,fim-i])

func amarra(a: Vector3, b: Vector3, r: float, queda: float) -> void:
	var y := (b-a).normalized()
	var x := y.cross(Z).normalized()
	var z := x.cross(y)
	var linha := PackedVector3Array()
	for i in range(-6,97):
		var u := i/30.
		var livre := maxf(-u,u-2.99)
		livre = maxf(0,livre)
		var t := TAU*(u+0.12)
		var d := x*cos(t)+z*sin(t)
		linha.append(b+y*(.049*u-queda-.075-3.1*livre*livre)+d*(r+.026+2.6*livre*livre))
	cabo(linha,.0245)

func rolo(centro: Vector3) -> void:
	var linha := PackedVector3Array()
	for i in range(-6,141):
		var u := i/36.
		var t := TAU*(u+.19)
		var livre := maxf(0,u-3.42)
		var raio := .14+.055*u+.009*sin(t*2)+.55*livre*livre
		linha.append(centro+Vector3(cos(t)*raio,0,sin(t)*raio*.96))
	cabo(linha,.025)

func prancha(centro: Vector3, comprimento: float, i: int, tinta: String) -> void:
	var meia := .135+.009*sin(i*8.2)
	var largura := comprimento*.5
	var tom := .96+.09*cos(i*7.7)
	var base := v.size()
	# Seções no sentido do veio. As duas pontas partidas expõem fibras desiguais.
	var cortes := 8 if i in [7,14] else 2
	for j in cortes+1:
		var zt := meia*(2.*j/cortes-1.)
		var pontas := Vector2(-largura+.009*sin(j*2.7+i),largura+.012*cos(j*1.6+i))
		if i==7:
			pontas.y += .083*sin(j*23.)+.04*cos(j*1.2)
		if i==14:
			pontas.x += .093*cos(j*3.71)
		for k in 9:
			var lado := -1. if k in [0,1,6,7,8] else 1.
			var dx: float = [.014,.026,.026,.014,0.,0.,0.,0.,.014][k]
			var dy: float = [0.,0.,0.,0.,-.015,-.094,-.094,-.015,0.][k]
			var xx := (pontas.x if lado<0 else pontas.y)-lado*dx
			var normal := Y
			if k in [4,7]:
				normal = X*lado+Y*.23
			if k in [5,6]:
				normal = X*lado-Y
			if j==0 or j==cortes:
				dy -= .009+.003*cos(i+k)
				normal += Z*signf(zt)
			var c := variar(tinta,tom*(1.17 if k in [0,3,8] or j in [0,cortes] else 1.))
			c.a = 13./255.
			ponto(centro+Vector3(xx,dy,zt),normal,c,Vector2(xx+i*.71,zt+dy+i*.39))
			if j and k:
				ligar(v.size()-1,9)
		if j==0 or j==cortes:
			var a := base+j*9
			for k in range(1,5):
				tri(a+6,a+k-1,a+k)
			tri(a+6,a+4,a+5)
			tri(a+6,a+7,a)
	for lado in [-1,1]:
		var px: float = 5.5+lado*.854+.014*cos(i*27.)
		if absf(px-centro.x)>largura:
			continue
		var prego := Vector3(px,centro.y,centro.z+.056*sin(i*5.+lado))
		var a := v.size()
		ponto(prego+Y*.006,Y,cor(FERRO),Vector2.ZERO)
		for k in 6:
			var d := X*cos(k*TAU/6)+Z*sin(k*TAU/6)
			ponto(prego+d*.017,Y+d,cor("342536"),Vector2.ZERO)
			if k:
				tri(a,a+k,a+k+1)
		tri(a,a+6,a+1)

func no_rede(i: int, j: int) -> Vector3:
	var t := i/16.
	var queda := j/6.
	var arco := sin(PI*t)
	var p := Vector3(7.,2.05,11.35).lerp(Vector3(6.639,1.235,12.97),t)
	p.x += arco*(.17+.12*sin(queda*PI)+.065*cos(11.*t+queda*3.))
	p.y -= arco*(.24+queda*(.78+.07*cos(t*13.)))
	p.z -= arco*queda*.14
	return p

func arrasto() -> void:
	for j in [0,6]:
		var orla := PackedVector3Array()
		for i in 17:
			orla.append(no_rede(i,j))
		cabo(orla,.014,4,"c68c51")
	for sentido in [-1,1]:
		for inicio in range(-6,22,2):
			var fio := PackedVector3Array()
			for i in 17:
				var j: int = (i-inicio)*sentido
				if j>=0 and j<=6:
					fio.append(no_rede(i,j))
			if fio.size()>1:
				cabo(fio,.007,3,"e7ba77")
