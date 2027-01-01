extends "res://world/village/painter.gd"
## Origem no convés. Proa para -Z. A mesma superfície dá a madeira e seu contato.
const ALTURA := 3.65
const TABUAS := ["915339","915436","a46741","885039","af714b","9b623e"]
const BREU := "462c30"
const VERDE := "245055"
const CABO := "c49a65"
const ESCADA := -5.0
const CORDA := .63
const LARGURA_ESCADA := 2.*(CORDA+.075)
const MASTROS := [[8.65,2.906,13.2,3.66],[-12.12,0.,10.4,2.48]]
var piso: Node3D
var portas := {}
var folhas := {}

func montar(raiz: Node3D) -> void:
	piso = raiz
	rng.seed = 2707
	torto = 0.
	_casco()
	_abordagem()
	_castelo()
	_aparelho()
	_mobiliar()
	_porta("jantar", Vector3(1.59,0,0),0.)
	_porta("saida", Vector3(-3.35,0,0),PI)

func _fixar(nome: String, escalar := false) -> void:
	var parte := juntar(piso,nome)
	if nome in ["Tabuado","Costado","Anteparas","Tombadilho","Mastros","Escadas"]:
		parte.create_trimesh_collision()

func largura(z: float) -> float:
	if z < -6.: return .14+4.76*sqrt(maxf(0.,1.-pow((z+6.)/9.,2)))
	if z > 10.: return 4.9-.94*pow((z-10.)/3.,2)
	return 4.9

func _borda(z: float, y: float, lado: float) -> Vector3:
	var t := clampf(-y/5.6,0.,1.)
	return Vector3(lado*largura(z)*(1.-.84*pow(t,2.4)),y,z+maxf(-z-10.,0.)*t*.52)

func _rombo(z: float, j: int) -> bool:
	return pow((z-3.1)/1.74,2)+pow((1.85-.325*j)/.91,2)<1.+.2*sin(4.*j)

# Fragmentos com espessura. A raiz usa os dois pontos da própria fiada,
# para acompanhar a curvatura do costado até a linha de água.
func _estilhacos(a: Vector3,b: Vector3,lado: float,j: int) -> void:
	var v := Vector3(.081,0.,0.)
	var tom: Color=variar(VERDE if j in [1,2,8] else TABUAS[j%6],.91)
	var reparte := [.0,.41+.13*sin(3.*j+lado),.74+.09*cos(j+lado),1.]
	for k in 3:
		var p := a.lerp(b,reparte[k])
		var q := a.lerp(b,reparte[k+1])
		var t := float(j*7+k*23)+lado
		var ponta := p.lerp(q,.5+.28*sin(t))
		ponta+=Z*lado*(.12+.31*(.5+.5*cos(t*4.))+.18*(.5+.5*cos(t)))
		ponta+=X*(.095+.071*cos(t*.62))
		var cunha := X*.026
		face([p,q,ponta],tom,X)
		face([p-v,q-v,ponta-cunha],BREU,-X)
		dupla([p,ponta,ponta-cunha,p-v],MEL)
		dupla([q,ponta,ponta-cunha,q-v],ESC)


func _poste(p: Vector3,h: float) -> void:
	torno(p,[0,.09,.47,.09,.58,.055,h-.1,.076,h+.09,.08],P,8)
	tubo(p+Y*(h-.072),p+Y*(h-.035),.083,OURO,8)


func _casco() -> void:
	# Tábuas transversais com juntas desencontradas, cortadas no perfil das cavernas.
	camada=13
	for i in 112:
		var z := -15.+i*.25
		var l := largura(z)
		var r := largura(z+.25)
		var corte := rng.randf_range(-.43,.42)
		for s: float in [-1.,1.]:
			var a := Vector3(l*s,0,z)
			var b := Vector3(r*s,0,z+.25)
			var c := Vector3(corte*r,0,z+.25)
			var d := Vector3(corte*l,0,z)
			face([a,b,c,d],sorte(TABUAS),Y)
			for k in 4:
				bordas[bordas.size()-4+k]=Vector2(0. if k<2 else 1.,1. if k in [1,2] else 0.)
			face([a-Y*.104,b-Y*.104,c-Y*.104,d-Y*.104],BREU,-Y)
	_fixar("Tabuado")
	piso.get_node("Tabuado").material_override = pintar(preload("planks.gdshader"))
	camada=5
	for i in 111:
		var z := -14.875+i*.25
		var l := minf(largura(z-.125),largura(z+.125))
		for lado: float in [-1.,1.]:
			for x: float in [l-.37,1.93]:
				if x>l-.2 or x<.3: continue
				var prego := Vector3(x*lado,.001,z+.036*sin(315.*z+x))
				tubo(prego,prego+Y*.006,.016,FERRO,7,.013)
	_fixar("Cravos")
	camada=14
	for lado: float in [-1.,1.]:
		for i in 56:
			var z := -15.+i*.5
			for j in 17:
				var y := -.325*j
				var a := _borda(z,y,lado)
				var b := _borda(z+.5,y,lado)
				var c := _borda(z+.5,y-.325,lado)
				var d := _borda(z,y-.325,lado)
				var furo := lado>0 and _rombo(z,j)
				if furo:
					var recuo := X*.45
					face([a-recuo,b-recuo,c-recuo,d-recuo], "241e27",X)
					if i in [34,37]: viga(a-recuo*.7,d-recuo*.7,.14,ESC)
					# As faces internas da quebra devolvem espessura à madeira rachada.
					for par: Array in [[a,b,z,j-1],[b,c,z+.5,j],[c,d,z,j+1],[d,a,z-.5,j]]:
						if _rombo(par[2],par[3]): continue
						dupla([par[0],par[1],par[1]-recuo,par[0]-recuo],"372127")
					if not _rombo(z-.5,j): _estilhacos(a,d,1.,j)
					if not _rombo(z+.5,j): _estilhacos(b,c,-1.,j)
					continue
				var cor_t := variar(VERDE if j in [1,2,8] else ("53343a" if j>10 else TABUAS[j%6]),.75+.12*cos(j*2.7+i*.6))
				face([a,b,c,d],cor_t,X*lado)
				if j in [0,3,9] and not (j==0 and lado>0. and z>=-6. and z< -4.):
					tubo(a,b,.074,OURO if j==3 else BREU,7)
			if z < .0 or z >= 11.:
				var a := _borda(z,0,lado)
				var b := _borda(z+.5,0,lado)
				var h := .9+.25*smoothstep(10.,15.,-z)
				var h2 := .9+.25*smoothstep(10.,15.,-z-.5)
				var vao := -6. if lado>0. else -10.
				var fim := -4. if lado>0. else -9.
				if z>=vao and z<fim:
					if z==vao: _poste(a,h)
					continue
				viga(a+Y*.23,b+Y*.23,.47,VERDE,.105,.018)
				viga(a+Y*h,b+Y*h2,.107,MEL,.13,.025)
				if i%2==0 or z==fim: _poste(a,h)
				if z==-.5 or z==12.5: _poste(b,h2)
	# Pé de roda e travessa do castelo de proa.
	viga(Vector3(-.14,.23,-15.),Vector3(.14,.23,-15.),.47,VERDE,.11,.015)
	viga(Vector3(-.14,1.15,-15.),Vector3(.14,1.15,-15.),.11,MEL,.13,.025)
	for z: float in [-15.,13.]:
		for j in 17:
			var y := -.325*j
			face([_borda(z,y,-1.),_borda(z,y,1.),_borda(z,y-.325,1.),_borda(z,y-.325,-1.)],P,Z*signf(z))
	for j: float in [.088,.42,.90]:
		viga(Vector3(-3.96,j,13),Vector3(3.96,j,13),.14,MEL if j>.8 else VERDE,.14,.02)
	for s: float in [-1.,1.]:
		for i in range(1,5):
			var x := s*(i-.5)*.88
			_poste(Vector3(x,0.,13.),.9)
		for f: float in [.17,.57,.91]:
			var curva := []
			for j in 12:
				var p := _borda(13.,-.325*j,s)
				p.x*=f
				curva.append(p)
			fio(curva,.087,ESC,7)
		for j: float in [-.065,-.975,-2.925]:
			var p := _borda(13.,j,s)
			viga(Vector3(0,j,13.),p,.15,ESC,.13,.018)
			tubo(Vector3(0,j,13.07),p+Z*.07,.038,OURO,7)
	camada=-1
	_fixar("Costado")

static func cabeco(s: float) -> Vector3:
	return Vector3(4.58,.27,ESCADA+.715*s)


func _abordagem() -> void:
	# Os cabos e travessas acompanham a estreita parede escalável até o bordo.
	for s: float in [-1.,1.]:
		var apoio := cabeco(s)
		torno(apoio,[-.27,.134,-.218,.133,-.177,.081,-.135,.069,.214,.063,.246,.119,.306,.122,.332,.091],FERRO,16)
		tubo(apoio-Y*.219,apoio-Y*.192,.126,OURO,16)
		tubo(apoio+Y*.284,apoio+Y*.311,.124,OURO,16)
	_fixar("Cabecos")
	for s: float in [-1.,1.]:
		var apoio := cabeco(s)
		# A alça ganha altura antes de voltar para o convés. A volta mais
		# baixa deixa livre o colo de cima, usado pela amarra do barco.
		var p := Vector3(5.,.077,ESCADA+CORDA*s)
		var corda := [p]
		for i in range(1,10):
			var f := i/9.
			var a := PI*f*.5
			corda.append(p+Vector3(-.171*(1.-cos(a)),.221*sin(a),s*.025*f*f))
		for i in 23:
			var a := -.69+i*TAU/18.
			corda.append(apoio+Vector3(.099*cos(a),.024-.086*i/22.,s*.099*sin(a)))
		fio(corda,.036,CABO,9)
		for j in corda.size(): bola(corda[j],Vector3.ONE*.036,CABO,6)
		for h: float in [.042,.075,.108]:
			tubo(p+Y*(h-.012)-X*(h*h),p+Y*(h+.012)-X*(h*h),.048,"8c542d",10)
	_fixar("AlcasDaEscada",true)
	for s: float in [-1.,1.]:
		var p := Vector3(5.,.077,ESCADA+CORDA*s)
		tubo(p-Y*4.148,p,.036,CABO,9)
	for i in 14:
		var p := Vector3(5.01,-.085-.289*i,ESCADA)
		caixa(p,Vector3(.112,.075,LARGURA_ESCADA),variar(MEL,1.12+.11*sin(i)),.018)
		for s: int in [-1,1]:
			tubo(p+Z*(CORDA*s)-Y*.06,p+Z*(CORDA*s)+Y*.065,.054,CABO)
	juntar(piso,"EscadaDeCabo")
	var b := StaticBody3D.new()
	b.name = "Escada"
	b.add_to_group("escalavel")
	var q := CollisionShape3D.new()
	var f := BoxShape3D.new()
	f.size = Vector3(.162,4.05,LARGURA_ESCADA)
	q.shape = f
	q.position = Vector3(4.982,-2.025,ESCADA)
	b.add_child(q)
	piso.add_child(b)

func _parede(a: float,b: float,z: float,h:=2.8,base:=0.) -> void:
	var linhas := ceili((h-base)/.235)
	var passo := (h-base)/linhas
	for j in linhas:
		caixa(Vector3((a+b)*.5,base+(j+.5)*passo,z),Vector3(b-a,passo,.135),variar(sorte(TABUAS),.8),.008)
	for x: float in [a+.042,b-.042]:
		caixa(Vector3(x,(h+base)*.5,z),Vector3(.105,h-base,.178),ESC,.019)
	for y: float in [base+.14,h-.16]:
		caixa(Vector3((a+b)*.5,y,z),Vector3(b-a,.116,.16),VERDE,.012)

func _vao(x: float,z: float) -> void:
	_parede(x-.55,x+.55,z,2.8,2.12)
	for k: int in [-1,1]:
		caixa(Vector3(x+k*.548,1.05,z),Vector3(.108,2.11,.21),BREU,.019)
		caixa(Vector3(x+k*.548,2.018,z),Vector3(.148,.093,.24),OURO,.014)
	arco(Vector3(x,1.92,z+.066),.535,.198,.2,.132,ESC,true,32)
	arco(Vector3(x,1.92,z+.103),.505,.18,.082,.206,MEL,false,32)

func _castelo() -> void:
	_parede(-4.45,-3.9,0.)
	_vao(-3.35,0.)
	_parede(-2.8,1.04,0.)
	_vao(1.59,0.)
	_parede(2.14,4.45,0.)
	for h: float in [.19,2.52]:
		for par in [[-2.77,1.], [2.16,4.43]]:
			var a := Vector3(par[0],h,-.105)
			var b := Vector3(par[1],h,-.105)
			viga(a,b,.12,VERDE,.105,.017)
			viga(a+Y*.067,b+Y*.067,.024,OURO,.106,.005)
			for i in 7:
				bola(a.lerp(b,(i+.5)/7.)-Z*.059,Vector3.ONE*.021,OURO,6)
	_fixar("Anteparas")
	for j in 34:
		caixa(Vector3((j-16.5)*.274,2.84,5.42),Vector3(.274,.132,11.44),sorte(TABUAS),.008)
	for z: float in [.22,2.55,5.32,7.78,10.6]:
		caixa(Vector3(0,2.63,z),Vector3(9.12,.28,.22),BREU,.038)
		for s: int in [-1,1]:
			viga(Vector3(s*4.32,2.01,z),Vector3(s*3.79,2.62,z),.14,P,.16,.022)
			caixa(Vector3(s*4.33,1.38,z),Vector3(.15,2.76,.18),ESC,.021)
	for s: int in [-1,1]:
		balaustres(Vector3(4.51*s,2.91,-.14),Vector3(4.51*s,2.91,11.),.89,21,VERDE)
	for z: float in [-.16,11.]:
		balaustres(Vector3(-4.52,2.91,z),Vector3(4.52,2.91,z),.89,16,P)
	_fixar("Tombadilho")

func _porta(id: String, p: Vector3, ang: float) -> void:
	var eixo := Node3D.new()
	eixo.name = id.capitalize()
	eixo.transform = Transform3D(Basis(Y,ang),p-Basis(Y,ang).x*.48)
	piso.add_child(eixo)
	for i in 5:
		caixa(Vector3(.096+i*.192,1.025,0),Vector3(.192,2.04,.069),variar(VERDE,.79+i*.065),.012)
	for h: float in [.26,1.71]:
		caixa(Vector3(.48,h,0),Vector3(.95,.123,.092),ESC,.013)
		for k: int in [1,-1]:
			for x: float in [.07,.24,.87]: bola(Vector3(x,h,.048*k),Vector3.ONE*.022,OURO,6)
	for s: int in [-1,1]:
		argola(Vector3(.831,.86,.089*s),.058,.012,OURO)
		bola(Vector3(.831,.918,.068*s),Vector3(.032,.032,.05),OURO)
	juntar(eixo,"Portinhola").create_trimesh_collision()

func _enxarcia(p: Vector3,topo: Vector3,l: float) -> void:
	# A enxárcia termina nos olhais de ré da gávea. À vante passam a
	# verga e seus amantilhos. As duas linhas não partilham o mesmo nó.
	var gavea := topo-Y*(1.33+l*.72)
	for s: int in [-1,1]:
		var pe := p+X*s*(largura(p.z)-.59)
		var a := pe+Z*.18
		var b := pe+Z*1.35
		var c := gavea+Vector3(.653*s,.09,.16)
		var d := gavea+Vector3(.435*s,.09,.51)
		for par: Array in [[a,c,.037,BREU],[b,d,.032,CABO]]:
			var base: Vector3=par[0]
			var alvo: Vector3=par[1]
			var rumo := base.direction_to(alvo)
			torno(base,[0,.111,.023,.111,.036,.076,.124,.058,.146,.069,.168,.049],ESC,10)
			tubo(base+Y*.077,alvo,par[2],par[3],8)
			tubo(alvo-rumo*.114,alvo,.055,ESC,10)
			for k in 3:
				var pos := base+Y*.077+rumo*(.107+.027*k)
				tubo(pos,pos+rumo*.022,.046,CABO,8)
		var n := ceili((c.y-a.y)/.43)
		for k in range(1,n):
			var f := float(k)/n
			tubo((a+Y*.077).lerp(c,f),(b+Y*.077).lerp(d,f),.016,CABO,6)


func _panos(topo: Vector3,l: float) -> void:
	_vela(topo-Y*1.15,l*.78,l*.72,topo.z)
	_vela(topo-Y*(1.46+l*.72),l,l*.92,topo.z+3.)


func _aparelho() -> void:
	for dados: Array in MASTROS:
		var p := Vector3(0,dados[1],dados[0])
		var topo := Vector3(0,dados[2],dados[0])
		tubo(p,topo,.209,P,18,.095)
		for h in range(2,7):
			var raio := lerpf(.209,.095,(h-p.y)/(topo.y-p.y))+.012
			if h<=p.y: continue
			tubo(Vector3(0,h,p.z),Vector3(0,h+.075,p.z),raio,FERRO,18)
			tubo(Vector3(0,h+.079,p.z),Vector3(0,h+.098,p.z),raio,OURO,18)
		torno(p,[0,.39,.2,.39,.27,.25,.42,.25,.46,.23],VERDE,12)
		for h: float in [1.,1.145,1.29]:
			tubo(p+Y*h,p+Y*(h+.068),.216,CABO)
		_enxarcia(p,topo,dados[3])
		var l: float = dados[3]
		_panos(topo,l)
		torno(topo-Y*(1.33+l*.72),[-.5,.25,-.28,.6,0,.68,.22,.73,.26,.7],ESC,14)
		tubo(topo,topo-Y*.25,.135,OURO)
	tubo(Vector3(0,.15,-13.1),Vector3(0,1.88,-19),.17,P,12,.082)
	fio([Vector3(0,1.88,-19),Vector3(0,10.25,-12.12),Vector3(0,13,8.65),Vector3(0,1,13)],.042,BREU)
	_fixar("Mastros")

func _pano(u: float,f: float,l: float,h: float,semente: float) -> Vector3:
	var dente := pow(.5+.5*cos(u*21.+semente+2.*sin(u*8.)),3.)
	var perda := .036+.27*dente+.039*cos(u*13.+semente)
	var folga := smoothstep(.0,.44,f)*sin(11.*f+semente+4.*u)
	var x := u*l*(1.-.13*f)+.061*folga
	var y := -h*f*(1.-perda*f)+.12*u*f+.031*sin(u*13.+semente)*folga
	var z := -.075-h*.2*sin(f*PI)*(1.-u*u*.62)+.095*cos(u*18.+f*4.)*f
	return Vector3(x,y,z)


# Distância assinada ao bordo de um furo e de uma fenda que chega à bainha.
# Cortamos na mudança de sinal em cada aresta, sem apagar quadrados inteiros.
func _rasgo(u: float,f: float,k: float) -> float:
	var lado := signf(cos(2.4*k))
	var cx := lado*(.53+.16*cos(k))
	var cy := .41+.075*sin(k*1.7)
	var q := Vector2((u-cx+.21*(f-cy))/(.103+.045*sin(k)),(f-cy)/(.138-.057*cos(k)))
	var a := q.angle()
	var furo := (q.length()-1.-.18*sin(a*3.+k)-.092*cos(a*7.-k))*.1
	var t := f-.48-.112*cos(k+.6)
	var centro := -.29*lado+.144*sin(k)+t*.185*sin(k*.65)+.016*sin(f*28.+k)
	var fenda := maxf(absf(u-centro)-t*(.204+.069*cos(k+f*17.)),-t)
	return minf(fenda,furo)


func _retalho(p: Array,dist: Array,tinta: Color) -> void:
	var poligono := []
	for i in 3:
		var j := (i+1)%3
		var a: Vector3 = p[i]
		var d: float = dist[i]
		var e: float = dist[j]
		if d>=0.: poligono.append(a)
		if (d<0.) != (e<0.):
			poligono.append(a.lerp(p[j],d/(d-e)))
	if poligono.size()>=3: dupla(poligono,tinta)


func _vela(p: Vector3,l: float,h: float,semente: float) -> void:
	local(p,.127*sin(semente))
	tubo(O,-Z*.85,.105,ESC,10)
	local(-Z*.84)
	tubo(-X*l*1.07,X*l*1.07,.091,P,10)
	for s: int in [-1,1]:
		fio([Z*.84+Y*.82,X*(s*l)],.026,CABO)
		tubo(X*(s*l*1.031),X*(s*l*1.065),.099,OURO,8)
	var anterior := PackedVector3Array()
	var sinais := PackedFloat32Array()
	for j in 23:
		var f := j/22.
		var pontos := PackedVector3Array()
		var dist := PackedFloat32Array()
		for i in 55:
			var u := (i-27.)/27.
			pontos.append(_pano(u,f,l,h,semente))
			dist.append(_rasgo(u,f,semente))
			if j==0 and i%6==0:
				tubo(X*(u*l-.026),X*(u*l+.026),.103,CABO,8)
		camada=6
		if j>0:
			for i in 54:
				var a := sinais[i]
				var b := sinais[i+1]
				var c := dist[i+1]
				var d := dist[i]
				if maxf(maxf(a,b),maxf(c,d))<0.: continue
				var tom := variar("e1c392" if i%6 else "c59e75",.918+.045*cos(i*.92+semente)+.049*sin(j*.36))
				if minf(minf(a,b),minf(c,d))>=0.:
					dupla([anterior[i],anterior[i+1],pontos[i+1],pontos[i]],tom)
				else:
					_retalho([anterior[i],anterior[i+1],pontos[i+1]],[a,b,c],tom)
					_retalho([anterior[i],pontos[i+1],pontos[i]],[a,c,d],tom)
		camada=-1
		anterior=pontos
		sinais=dist
	volta()
	volta()

func _mobiliar() -> void:
	for dados in [["leme",Vector3(.6,2.906,1.38),0.,1.18],["sino",Vector3(-.6,1.26,-.19),PI,1.]]:
		var objeto: Node3D = load("res://combat/ship/"+dados[0]+".scn").instantiate()
		piso.add_child(objeto)
		objeto.transform = Transform3D(Basis(Y,dados[2]).scaled(Vector3.ONE*dados[3]),dados[1])
		for malha: MeshInstance3D in objeto.find_children("*","MeshInstance3D",true,false):
			var tinta := malha.get_active_material(0).duplicate() as StandardMaterial3D
			tinta.albedo_color = Color("b19786")
			tinta.roughness = 1.
			malha.material_override = tinta
		piso.ornamentos.append(objeto)
	caixa(Vector3(-.6,1.22,-.16),Vector3(.69,.08,.37),ESC,.015)
	for s in [-1,1]:
		var canhao := preload("canhao.scn").instantiate()
		piso.add_child(canhao)
		canhao.transform = Transform3D(Basis(Y,s*PI*.5).scaled(Vector3.ONE*.86),Vector3(s*3.48,0,-10.84))
		piso.ornamentos.append(canhao)
		corda(Vector3(s*4.44,.15,-2.62),.276,4)
		# Escada nas extremidades da antepara.
		for k in [-1,1]:
			viga(Vector3(4.01*s+k*.3,0,-.8),Vector3(4.01*s+k*.3,3.,-.28),.082,ESC,.09,.014)
		for k in 10:
			caixa(Vector3(4.01*s,.21+k*.286,-.76+k*.05),Vector3(.62,.061,.16),MEL,.013)
	_fixar("Escadas")
	var centro := Vector3(0,0,-8.84)
	caixa(centro,Vector3(2.,.008,1.38),"251d28")
	for k in 15:
		caixa(centro+X*(k-7)*.133,Vector3(.058,.034,1.38),P,.006)
	for k in 11:
		caixa(centro+Z*(k-5)*.136,Vector3(2.04,.04,.055),MEL,.005)
	for k in [-1,1]:
		caixa(centro+Z*k*.72,Vector3(2.2,.056,.11),ESC,.008)
		caixa(centro+X*k*1.04,Vector3(.12,.056,1.44),ESC,.008)
	_fixar("Grade")

func poste_de_luz(p: Vector3) -> Node3D:
	var suporte := Node3D.new()
	piso.add_child(suporte)
	suporte.position=p
	caixa(-Y*.99,Vector3(.138,1.62,.138),P,.016)
	for h: float in [-1.62,-.38,-.24]:
		caixa(Y*h,Vector3(.18,.064,.18),FERRO,.01)
	caixa(-Y*.21,Vector3(.34,.067,.34),ESC,.013)
	var luz := preload("lampiao-navio.scn").instantiate()
	suporte.add_child(luz)
	luz.position.y=-.18
	luz.scale=Vector3.ONE*1.36
	var vidro := ShaderMaterial.new()
	vidro.shader=preload("glass.gdshader")
	for m in luz.find_children("*","MeshInstance3D",true,false):
		vidro.set_shader_parameter("tinta",m.get_active_material(0).albedo_texture)
		m.material_override=vidro
	juntar(suporte,"Poste")
	return suporte

func amarrar(cabo: MeshInstance3D, ponta: float, lenco: bool) -> void:
	var no := Node3D.new()
	cabo.add_child(no)
	no.position.y=ponta
	no.scale.y=1./cabo.scale.y
	for i in 4:
		tubo(Y*(i*.032),Y*(i*.032+.031),.067+.012*sin(i),"f4621e" if lenco else CABO,12)
	if not lenco:
		var volta_no := []
		for i in 45:
			var a := i*TAU/22.
			volta_no.append(Vector3(.071*cos(a),.019+.061*sin(1.5*a),.067*sin(a)))
		fio(volta_no,.031,"bd8042",8)
	if lenco:
		bola(X*.065+Y*.05,Vector3(.056,.067,.065),"ff7722",9)
		for k in 2:
			var a := X*.086+Y*.065
			for i in 6:
				var b := a+Vector3(.062,-.026-.029*k,.025*sin(i+k))
				dupla([a,a+Y*.13,b+Y*.12,b],"ff6411" if k==0 else "dc370d")
				a=b
		var lume := OmniLight3D.new()
		no.add_child(lume)
		lume.light_color=Color("ff7824")
		lume.omni_range=.75
		lume.light_energy=1.1
	juntar(no,"No")
