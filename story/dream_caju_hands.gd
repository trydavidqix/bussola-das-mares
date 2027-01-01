extends SkeletonModifier3D
## Correção local depois da pose de escalada. Só roda as juntas, sem escalonar
## membros nem alterar a biblioteca de animações da dupla.
var manete: Node3D
var peso := 0.
var indicar := 0.
var ponta := Vector3.ZERO
var caju: Companheiro
var ilha: Node3D
var longa := false
var joia: Node3D
var medidas := {}

const DEDOS = {"medio":"middle","polegar":"thumb","anelar":"ring","indicador":"index","minimo":"pinky"}

func _id(e: Skeleton3D, nome: String) -> int:
	if nome.begins_with("cauda") or not OssosBussola.ual(e): return e.find_bone(nome)
	var dedo := nome.left(-2)
	if DEDOS.has(dedo):
		return e.find_bone("%s_0%s_%s" % [DEDOS[dedo],nome[-2],"r" if nome.ends_with("D") else "l"])
	return OssosBussola.id(e,nome)

func _p(e: Skeleton3D, osso: String) -> Vector3:
	return e.global_transform*e.get_bone_global_pose(_id(e,osso)).origin

func _rodar(e: Skeleton3D, nome: String, rot: Basis, f: float) -> void:
	var i := _id(e,nome)
	var g := e.get_bone_global_pose(i)
	var b := e.global_basis.orthonormalized()
	g.basis = b.inverse()*Basis.IDENTITY.slerp(rot.orthonormalized(),f)*b*g.basis
	e.set_bone_global_pose(i,g)

func _apontar(e: Skeleton3D, nome: String, dir: Vector3, f: float, filho := "") -> void:
	var de := _p(e,filho)-_p(e,nome) if filho!="" else e.global_basis*e.get_bone_global_pose(_id(e,nome)).basis.y
	_rodar(e,nome,Basis(Quaternion(de.normalized(),dir.normalized())),f)

func _alcance(e: Skeleton3D, s: String, pulso: Vector3, f: float) -> void:
	var a := _p(e,"braco"+s)
	var b := _p(e,"antebraco"+s)
	var c := _p(e,"mao"+s)
	var frente := (pulso-a).normalized()
	var u := a.distance_to(b)
	var v := b.distance_to(c)
	var d := clampf(a.distance_to(pulso),absf(u-v)+.0001,u+v-.0001)
	var x := (u*u-v*v+d*d)/(2.*d)
	var fora := (Vector3.DOWN+Vector3.RIGHT*(.31 if s=="D" else -.31)).slide(frente).normalized()
	var cotovelo := a+frente*x+fora*sqrt(maxf(.0,u*u-x*x))
	_apontar(e,"braco"+s,cotovelo-a,f,"antebraco"+s)
	_apontar(e,"antebraco"+s,pulso-_p(e,"antebraco"+s),f,"mao"+s)

func _prender(e: Skeleton3D, lado: String, f: float) -> void:
	var sinal := 1. if lado=="D" else -1.
	var eixo := manete.global_position+manete.global_basis.orthonormalized()*Vector3(sinal*.074,.58,0.)
	var mao := "mao"+lado
	var no := "medio1"+lado
	var comp := _p(e,mao).distance_to(_p(e,no))
	var cima := Vector3(0.,.021,-.002)
	var direcao := (manete.global_basis*Vector3(0.,.14,-1.)).normalized()
	_alcance(e,lado,eixo+cima-direcao*comp,f)
	_apontar(e,mao,direcao,f,no)
	# Polegares voltados para o meio da barra.
	var largura := _p(e,"indicador1"+lado)-_p(e,"minimo1"+lado)
	var giro := largura.slide(direcao).normalized().signed_angle_to(manete.global_basis.x*-sinal,direcao)
	_rodar(e,mao,Basis(direcao,giro),f)
	for dedo: String in ["indicador","medio","anelar","minimo"]:
		var raiz := dedo+"1"+lado
		var ponta := dedo+"2"+lado
		var ate := eixo+Vector3(0.,.004,-.024)
		ate.x = _p(e,raiz).x
		_apontar(e,raiz,ate-_p(e,raiz),f,ponta)
		_apontar(e,ponta,Vector3(0.,-.9,.53),f)
	_apontar(e,"polegar1"+lado,Vector3(-sinal*.37,-.91,-.21),f,"polegar2"+lado)
	_apontar(e,"polegar2"+lado,Vector3(0.,-.26,-1.),f)
	var palma := _p(e,no)-eixo
	var falange := _p(e,"medio2"+lado)-eixo
	medidas[lado] = Vector2(Vector2(palma.y,palma.z).length(),Vector2(falange.y,falange.z).length())

func cauda_longa() -> bool:
	var e := get_skeleton()
	var raiz := e.get_bone_global_rest(e.find_bone("cauda1")).origin
	var elo := e.get_bone_global_rest(e.find_bone("cauda2")).origin
	return (e.global_basis*(raiz-elo)).length()>.067

func altura_sentado() -> float:
	return .003 if longa else -.001

func _assentar(e: Skeleton3D) -> void:
	# A cápsula fica vertical. Só a pose acompanha o plano sob os pés.
	var ponto := caju.global_position
	var face: Plane = ilha.face_da_praia(Vector2(ponto.x,ponto.z))
	if absf(face.normal.y)<.7 or absf(face.distance_to(ponto))>.035: return
	var normal := face.normal*signf(face.normal.y)
	var rot := Basis(Quaternion(Vector3.UP,normal))
	var alvo := ponto+Vector3.UP*(altura_sentado()-face.distance_to(ponto)/face.normal.y)
	var t := e.global_transform.affine_inverse()*Transform3D(rot,alvo-rot*ponto)*e.global_transform
	for i in e.get_parentless_bones(): e.set_bone_global_pose(i,t*e.get_bone_global_pose(i))

func _sustentar(e: Skeleton3D) -> void:
	# A cauda curta ainda oscila depois que os pés pousam. Limitar a
	# descida pelo raio da pele e restaurar a direção de saída da curva.
	var base := caju.global_position.y
	var fim := _p(e,"cauda5")-_p(e,"cauda4")
	var mudou := false
	for i in 3:
		var junta := "cauda%d"%(i+1)
		var filho := "cauda%d"%(i+2)
		var de := _p(e,junta)
		var elo := _p(e,filho)-de
		var altura := base+Vector3(.033,.040,.045)[i]-de.y
		if elo.y>=altura: continue
		var alvo := Vector3(elo.x,0.,elo.z).normalized()*sqrt(maxf(0.,elo.length_squared()-altura*altura))
		_apontar(e,junta,alvo+Vector3.UP*altura,1.,filho)
		mudou = true
	if mudou: _apontar(e,"cauda4",fim,1.,"cauda5")

func _repousar(e: Skeleton3D) -> void:
	# Abrir o arco para trás do quadril e retomar a tangente original
	# na quarta junta. A ponta conserva a ondulação de sentar.
	var rumo := Basis(Vector3.UP,caju.angulo_frente)
	var curva := _p(e,"cauda5")-_p(e,"cauda4")
	_apontar(e,"cauda1",rumo*Vector3(.22,-.51,.83),1.,"cauda2")
	_apontar(e,"cauda2",rumo*Vector3(.63,-.01,.78),1.,"cauda3")
	_apontar(e,"cauda3",rumo*Vector3(.84,.24,.47),1.,"cauda4")
	_apontar(e,"cauda4",curva,1.,"cauda5")

func _process_modification_with_delta(_dt: float) -> void:
	var e := get_skeleton()
	if not e or _id(e,"medio2D")<0: return
	if OssosBussola.ual(e) and caju.estado==Companheiro.Estado.SENTADO: return
	if caju.estado==Companheiro.Estado.SENTADO:
		if longa: _repousar(e)
		else: _sustentar(e)
		if caju.is_physics_processing(): _assentar(e)
	if ilha.subindo: _agarrar(e)
	if peso>0.:
		for lado: String in ["E","D"]: _prender(e,lado,peso)
	elif indicar>0.:
		var dir := (joia.to_global(Vector3.UP*.073)-_p(e,"bracoD")).normalized()
		_apontar(e,"bracoD",dir+Vector3.DOWN*.16,indicar,"antebracoD")
		_apontar(e,"antebracoD",dir+Vector3.UP*.15,indicar,"maoD")
		# As falanges dividem a pele entre os dedos. Mire pelo eixo
		# do indicador girando o pulso, com a curvatura natural do clipe.
		var dedo := (_p(e,"indicador2D")-_p(e,"indicador1D")).normalized()
		var alvo := (joia.to_global(Vector3.UP*.073)-_p(e,"maoD")).normalized()
		_rodar(e,"maoD",Basis(Quaternion(dedo,alvo)),indicar)
		ponta = _p(e,"indicador2D")



# Centros e raios dos anéis da malha palm1, em metros na escala da praia.
const ANEIS = [[0.,0.,.195],[.32,.031,.168],[.65,.048,.161],[1.,.08,.148],
	[1.32,.112,.141],[1.65,.159,.136],[1.95,.208,.133],[2.25,.303,.128],
	[2.6,.416,.122],[2.9,.54,.116],[3.25,.697,.111],[3.62,.89,.108],[4.2,1.204,.105]]

func tronco(y: float) -> Vector3:
	for i in range(1,ANEIS.size()):
		var a = ANEIS[i-1]
		var b = ANEIS[i]
		if y<=b[0]:
			var u := inverse_lerp(a[0],b[0],y)
			return Vector3(lerpf(a[1],b[1],u),y,lerpf(a[2],b[2],u))
	return Vector3(1.2,y,.105)

func _agarrar(e: Skeleton3D):
	var muro: bool = ilha.alvo_subida==manete
	var f := smoothstep(.24,.42,ilha.progresso)
	if muro: f *= 1.-smoothstep(1.53,1.85,ilha.progresso)
	if f<=0.: return
	var base := Basis(Vector3.UP,caju.angulo_frente)
	var origem: Vector3 = ilha.alvo_subida.global_position
	for lado in ["D","E"]:
		var sinal := 1. if lado=="D" else -1.
		for perna in [false,true]:
			var raiz: String = ("coxa" if perna else "braco")+lado
			var meio: String = ("canela" if perna else "antebraco")+lado
			var fim: String = ("pe" if perna else "mao")+lado
			var dedo: String = ("bico" if perna else "medio1")+lado
			var a := _p(e,raiz)
			var b := _p(e,meio)
			var c := _p(e,fim)
			var y := caju.position.y-origem.y+(.124 if perna else .422)+sinal*sin(ilha.progresso*15.)*(.06 if perna else -.06)
			var superficie := Vector3(0,y,.517) if muro else tronco(y)
			var x := sinal*(.088 if muro else .066)
			if not muro: superficie.z = sqrt(maxf(.001,superficie.z**2-x*x))
			var alvo := origem+base*(superficie+Vector3(x,0,.018))
			var dir := (base*Vector3(-sinal*.18,1.,-.24)).normalized()
			var pulso := alvo-dir*c.distance_to(_p(e,dedo))
			var reta := (pulso-a).normalized()
			var u := a.distance_to(b)
			var v := b.distance_to(c)
			var d := clampf(a.distance_to(pulso),absf(u-v)+.0001,u+v-.0001)
			var t := (u*u-v*v+d*d)/(2.*d)
			var fora := (base*Vector3(sinal,-.3,.32)).slide(reta).normalized()
			_apontar(e,raiz,reta*t+fora*sqrt(maxf(0.,u*u-t*t)),f,meio)
			_apontar(e,meio,pulso-_p(e,meio),f,fim)
			_apontar(e,fim,dir,f,dedo)
