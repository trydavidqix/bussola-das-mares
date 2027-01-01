extends "res://world/village/painter.gd"
## Lado da porta. A frente dos montantes coincide com a quina dos tampos.
func montar(sala:Node3D,p:Vector3):
	var h:=p.y
	local(Vector3(p.x,0.,p.z),PI)
	caixa(Y*h*.5-Z*.322,Vector3(1.72,h,.08),ESC,.009)
	for l in [-1,1]:
		caixa(X*.796*l+Y*(h*.5),Vector3(.126,h,.71),P,.016)
		for j in 8:
			tubo(Vector3(.796*l,.205+j*.297,.352),Vector3(.796*l,.205+j*.297,.366),.019,OURO,8)
	caixa(Y*(h-.059),Vector3(1.72,.118,.74),MEL,.015)
	caixa(Y*(h-.117)+Z*.316,Vector3(1.7,.049,.081),AZ,.01)
	for i in 4:
		var y:=.106+i*(h-.14)/4
		caixa(Y*(y-.039),Vector3(1.56,.078,.719),P,.012)
		if i<1:
			for j in 3: cesto(Vector3((j-1)*.452,y,.017),.206,.31)
		elif (i==1 and p.x>0) or (i==2 and p.x<0):
			for j in 3:
				var pos:=Vector3((j-1)*.46,y,.025)
				torno(pos,[0,.124,.19,.177,.29,.135,.36,.078,.372,.099,.411,.096],["b05831",CAL2,"237579"][j],14)
				tubo(pos+Y*.212,pos+Y*.236,.173,PANO,14)
		else:
			for j in 4:
				var pos:=Vector3((j-1.5)*.352,y,.032)
				for k in range(2+(j+i)%4):
					torno(pos+Y*.063*k,[0,.09,.013,.105,.054,.148,.065,.148],PANO,12)
					tubo(pos+Y*(.063*k+.044),pos+Y*(.063*k+.058),.151,AZ,12)
	volta()
	juntar(sala,"Estante" if p.x<0 else "Prateleira").material_override=sala.madeira

func arandela(sala:Node3D,p:Vector3):
	local(p)
	viga(Z*.33+Y*.336,Y*.336,.048,FERRO)
	caixa(Z*.318+Y*.32,Vector3(.142,.226,.06),P,.012)
	argola(Y*.274,.057,.011,FERRO,8)
	torno(O,[.092,.131,.126,.135,.199,.071,.226,.025],FERRO,8)
	torno(O,[-.149,.093,-.126,.12,-.101,.102],FERRO,8)
	for i in 6:
		var q:=X*cos(i*PI/3)+Z*sin(i*PI/3)
		tubo(q*.09-Y*.115,q*.107+Y*.098,.009,OURO,6)
	juntar(sala,"Suporte")
	torno(O,[-.114,.079,.095,.102],PANO,8)
	juntar(sala,"Vidro",0.,false).material_override=sala.emissao
	volta()
