extends SkeletonModifier3D
## O esqueleto importado olha para +Z. O alvo é o punho, nunca esticamos o braço.
const DEDOS: Array[String] = ["indicador","medio","anelar","minimo"]
var adulto := false
var puxar := 0.0
var recuar := 0.0
var soltar := 0.0
var mostrar := 0.0
var baixar := 0.0
var aceno := 0.0
var acao := 0.0
var eixo_cana := Vector3.BACK
var cabo := Transform3D.IDENTITY
var segurar := 0.0
var pega := Vector3.ZERO
var apoio := Vector3.ZERO
var osso := {}

func _ready() -> void:
	var s := get_skeleton()
	osso = OssosBussola.indices(s)

func girar(s: Skeleton3D, id: int, rot: Basis) -> void:
	var t := s.get_bone_global_pose(id)
	t.basis = rot*t.basis
	s.set_bone_global_pose(id,t)

func apontar(s: Skeleton3D, id: int, filho: int, sentido: Vector3) -> void:
	var d := s.get_bone_global_pose(filho).origin - s.get_bone_global_pose(id).origin
	girar(s,id,Basis(Quaternion(d.normalized(),sentido.normalized())))

func braco(s: Skeleton3D, lado: String, destino: Vector3, dobra: Vector3, palma: Vector3) -> Vector3:
	var a: int = osso["braco"+lado]
	var b: int = osso["antebraco"+lado]
	var m: int = osso["mao"+lado]
	var f: int = osso["dedos"+lado]
	var raiz := s.get_bone_global_pose(a).origin
	var cot := s.get_bone_global_pose(b).origin
	var punho := s.get_bone_global_pose(m).origin
	var u := raiz.distance_to(cot)
	var v := cot.distance_to(punho)
	var eixo := (destino-raiz).normalized()
	var r := clampf(raiz.distance_to(destino), absf(u-v)+.002,u+v-.003)
	var h := (r*r+u*u-v*v)/(2*r)
	var meio := eixo*h + dobra.slide(eixo).normalized()*sqrt(maxf(0,u*u-h*h))
	apontar(s,a,b,meio)
	apontar(s,b,m,eixo*r-meio)
	if OssosBussola.ual(s):
		if lado=="D" and mostrar<.5:
			var z := (s.global_basis.inverse()*eixo_cana).normalized()
			var y := (Vector3.UP if adulto else Vector3.LEFT).slide(z).normalized()
			OssosBussola.orientar(s,lado,Basis(y.cross(z),y,z))
			OssosBussola.fechar(s,lado,Vector3(23,84,55),[Vector3(35.5,-46.7,46.5),Vector3(16.2,18.4,.2),Vector3(0,19.4,-4.3)])
			if adulto:
				# Centro do cabo entre os nos dos dedos e as pontas fechadas.
				var centro := s.get_bone_global_pose(osso.medio1D).origin.lerp(s.get_bone_global_pose(osso.medio3D).origin,.56)
				return s.to_global(centro + y.cross(z)*.026)
			return s.global_transform*(s.get_bone_global_pose(m)*OssosBussola.palma(s,lado,.0504,.0467))
		var hmao := 1. if lado=="E" else -1.
		var dir := palma.normalized()*hmao
		var dorso := Vector3.DOWN.slide(dir).normalized()
		OssosBussola.orientar(s,lado,Basis(dir,dorso,dir.cross(dorso)))
		OssosBussola.fechar(s,lado,Vector3(34,53,28).lerp(Vector3(12,21,12),mostrar),[Vector3(0,0,6),Vector3(0,0,8),Vector3(0,0,11)])
		return s.global_transform*(s.get_bone_global_pose(m)*OssosBussola.palma(s,lado,.058,.018))
	apontar(s,m,f,palma)
	if not OssosBussola.ual(s): girar(s,f,Basis(Vector3.RIGHT, -.62+.36*mostrar if lado=="D" else -.32))
	# os dedos fecham em volta do bambu (ou apoiam o peixe, ao mostrar)
	for n: String in DEDOS:
		if osso.has(n+"2"+lado):
			var dobra2 := lerpf(.75,.22,mostrar)
			girar(s,osso[n+"1"+lado],Basis(Vector3.RIGHT,-dobra2*.6))
			girar(s,osso[n+"2"+lado],Basis(Vector3.RIGHT,-dobra2))
			if OssosBussola.ual(s): girar(s,osso[n+"3"+lado],Basis(Vector3.RIGHT,-.58*dobra2))
	return s.global_transform * s.get_bone_global_pose(m).origin.lerp(s.get_bone_global_pose(f).origin,.67)

# Curvas das falanges a partir do repouso do avô, em graus.
const CURVAS := {
	"indicador": Vector3(26.3,36.3,34.8), "medio": Vector3(28.6,59.4,15.8),
	"anelar": Vector3(34,51.9,15.2), "minimo": Vector3(29.1,34.1,15.6)
}
const POLEGAR := [Vector2(5.4,-16.2),Vector2(21.8,-16.5),Vector2(14,0)]

func _fechar_avo(s: Skeleton3D, base: Basis) -> void:
	var mao: int = osso.maoD
	var t := s.get_bone_global_pose(mao)
	t.basis = base
	s.set_bone_global_pose(mao,t)
	for nome: String in CURVAS:
		var curva: Vector3 = CURVAS[nome]
		for i in 3:
			s.set_bone_pose_rotation(osso[nome+str(i+1)+"D"],Quaternion(Vector3.RIGHT,-deg_to_rad(curva[i])))
	for i in 3:
		var a: Vector2 = POLEGAR[i]
		var r := Basis(Vector3.UP,deg_to_rad(a.x))*Basis(Vector3.BACK,deg_to_rad(a.y))
		s.set_bone_pose_rotation(osso["polegar"+str(i+1)+"D"],r.get_rotation_quaternion())

# A física já usou a pega anterior. Ajustar o braço à vara desenhada sem
# realimentar esse ajuste no cálculo da linha ou do salto do peixe.
func _segurar(s: Skeleton3D, dobra: Vector3, palma: Vector3) -> void:
	var local := s.global_transform.affine_inverse()*cabo
	var eixo := local.basis.z.normalized()
	if adulto:
		# Abrir o cotovelo e rodar a pega inteira para o punho
		# prolongar o antebraço sem encostar a manga na tampa.
		var dedos := Vector3.DOWN.slide(eixo).normalized().rotated(eixo,deg_to_rad(-54))
		var base := Basis(-eixo,-dedos,eixo.cross(dedos))*Basis(Vector3.BACK,deg_to_rad(8.7))
		var alvo := local.origin-eixo*.121-base*Vector3(-.035,-.0794,.064)
		braco(s,"D",alvo,Vector3(.866,-.034,-.498),palma)
		_fechar_avo(s,base)
	else:
		var mao: int = osso.maoD
		var punho := s.get_bone_global_pose(mao)
		var giro := Basis(eixo,deg_to_rad(22)*segurar)
		var centro := s.to_local(pega)
		var alvo := centro.lerp(local.origin-eixo*.034,segurar)+giro*(punho.origin-centro)
		var radial := (alvo-local.origin).slide(eixo).normalized()
		var polo := dobra.normalized().lerp(radial,.65)
		braco(s,"D",alvo,dobra.lerp(polo,segurar),palma)
		girar(s,mao,giro)
		_alinhar_punho(s,mao)

# A manga e a mão dividem pesos no pulso. Conservar a rotação da mão
# e dobrar o antebraço pelo arco mais curto a partir dela, sem torção.
func _alinhar_punho(s: Skeleton3D, mao: int) -> void:
	var id: int = osso.antebracoD
	var cot := s.get_bone_global_pose(id)
	var pulso := s.get_bone_global_pose(mao)
	var repouso := s.get_bone_global_rest(id)
	var origem := s.get_bone_global_rest(mao)
	var giro := pulso.basis*origem.basis.inverse()
	var de := giro*(repouso.origin-origem.origin)
	var para := cot.origin-pulso.origin
	var base := Basis(Quaternion(de.normalized(),para.normalized()))*giro*repouso.basis
	cot.basis = cot.basis.orthonormalized().slerp(base.orthonormalized(),segurar)
	s.set_bone_global_pose(id,cot)
	s.set_bone_global_pose(mao,pulso)

func _process_modification_with_delta(_dt: float) -> void:
	var s := get_skeleton()
	if adulto and OssosBussola.ual(s):
		# No cais plano, os pes acompanham o giro do corpo ao celebrar.
		for id in [osso.raiz, osso.quadril, osso.coxaD, osso.coxaE, osso.canelaD, osso.canelaE, osso.peD, osso.peE]:
			s.reset_bone_pose(id)
	var f := 1.0 if adulto else 0.0
	var mergulho := .30*baixar - .115*puxar - .10*recuar + .105*soltar
	girar(s,osso.coluna,Basis(Vector3.RIGHT,mergulho))
	girar(s,osso.peito,Basis(Vector3.UP,.085*recuar-.13*puxar+.09*baixar))
	girar(s,osso.cabeca,Basis(Vector3.RIGHT,.095+.13*mostrar+.12*aceno+.12*puxar-mergulho*.58))
	# Medidas dos dois modelos em metros. Ao recolher, a esquerda ajuda por baixo.
	var d := Vector3(-.171-.09*f,.647+.413*f,.223+.12*f)
	d += Vector3(-.085,.211,-.183)*recuar+Vector3(.028,.052,.09)*soltar
	d += Vector3(-.039,.137,-.098)*puxar
	var e := Vector3(.123+.06*f,.555+.297*f,.10+.13*f)
	e = e.lerp(d+Vector3(.133,-.09,.025),acao)
	d = d.lerp(Vector3(-.096,.665,.267),mostrar)
	e = e.lerp(Vector3(.106,.665,.267),mostrar)
	d += Vector3(.038,-.135,.045)*baixar
	e += Vector3(.038,-.135,.045)*baixar
	var dobra := Vector3(-.72,-1,-.38)
	var palma := Vector3(.15,.16-.29*mostrar,1)
	pega = braco(s,"D",d,dobra,palma)
	if segurar > 0.0 and influence > 0.0 and not (adulto and OssosBussola.ual(s)):
		_segurar(s,dobra,palma)
	apoio = braco(s,"E",e,Vector3(.8,-1,-.34),Vector3(-.34,-.6+.5*mostrar,1))
