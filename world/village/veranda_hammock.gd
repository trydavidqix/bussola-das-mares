extends RefCounted
## Mesmos 1,50 × 3,92 m da área escalável. Os nós de borda são
## compartilhados pelas diagonais e pela corda que recebe a carga.
static func _no(i:int,j:int) -> Vector3:
	var u:=i/12.0
	var t:=j/28.0
	var solta:=sin(PI*t)
	var centro:=sin(PI*u)
	var x:=(u-.5)*1.5*(1-.092*solta)+.018*sin(t*9)*solta
	var y:=.026+3.89*t-centro*(.14*t+.06*solta)
	var z:=.019+solta*(.056+.048*centro+.021*sin(t*10+u*5))
	return Vector3(x,y,z)

static func desenhar(o:Variant) -> void:
	for j in 28:
		for i in 12:
			var k:=(i+j)%2
			o.tubo(_no(i+k,j),_no(i+1-k,j+1),.008,"d3b27a" if k else "b48c55",4)
	for lado in 2:
		var i:=12*lado
		for j in range(0,28,2):
			o.tubo(_no(i,j),_no(i,j+2),.024,"b98a4e",7)
			if j%12==2+lado*6:
				o.torno(_no(i,j),[-.085,.019,-.079,.035,-.054,.052,-.026,.059,0,.061,.026,.059,.054,.052,.079,.035,.085,.019],"d0653a",16)
		for a in range(0,12,2):
			o.tubo(_no(a,28*lado),_no(a+2,28*lado),.026,"b98a4e",7)
		# Duas voltas fechadas abraçam o corrimão e o olhal da tralha.
		var ponta:=_no(i,28)
		for volta:int in [-1,1]:
			var x:=signf(ponta.x)*.69+.02*volta
			var caminho:=[]
			for yz:Vector2 in [Vector2(3.887,.054),Vector2(3.958,.042),Vector2(3.984,-.16),Vector2(3.98,-.31),Vector2(3.94,-.364),Vector2(3.805,-.364),Vector2(3.757,-.308),Vector2(3.76,-.157),Vector2(3.887,.054)]:
				caminho.append(Vector3(x,yz.x,yz.y))
			o.fio(caminho,.021,"b98a4e" if volta==1 else "d3b27a",7)
		o.tubo(ponta,ponta-Vector3(signf(ponta.x)*.115,.034,0),.044,"8a6232",10)
		for a in 3:
			var p:=ponta-Vector3.UP*(.045+a*.027)
			o.tubo(p,p-Vector3.UP*.025,.039,"d3b27a",10)
