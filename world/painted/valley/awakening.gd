extends PoseAlvo
## Coordenadas do esqueleto, com o piso em y=0 e a mochila à direita.
var tempo := 0.

func _process_modification_with_delta(dt: float) -> void:
	var e := get_skeleton()
	var t := tempo
	var subir := smoothstep(.71,2.13,t)
	var apoio := smoothstep(.54,1.32,t)
	var limpar := smoothstep(1.86,2.47,t)-smoothstep(2.89,3.54,t)
	var tocar := smoothstep(6.6,7.88,t)
	var olhar := smoothstep(6.25,7.28,t)-smoothstep(8.13,9.21,t)
	var respirar := .015*sin(t*3.)
	var giro := -1.667*(1.-subir)+.13*limpar+.12*tocar+respirar
	var i := OssosBussola.id(e,"quadril")
	var g := e.get_bone_global_pose(i)
	var centro := (ponto(e,"coxaE")+ponto(e,"coxaD"))*.5
	var rot := Basis(Vector3.RIGHT,giro)
	g.origin = Vector3(0,.112-.008*subir,0)+rot*(g.origin-centro)
	g.basis = rot*g.basis
	e.set_bone_global_pose(i,g)
	cabeca = Vector3(.28*(smoothstep(.55,1.45,t)-subir)+.14*limpar+.32*olhar+.12*subir-.12*limpar-.075*tocar,-.22*subir-.66*olhar,-.06*limpar)
	peso = 1.
	for l in ["E","D"]:
		var x := 1. if l=="E" else -1.
		var dobra := smoothstep(.64,1.96,t)*(.88 if l=="E" else .62)
		alvo["coxa"+l] = Vector3(x*(.18+.26*dobra),dobra,1.)
		alvo["canela"+l] = Vector3(-x*.12,-1.44*dobra-.105,1.)
		var pulso := Vector3(x*.22,.03,-.049).lerp(Vector3(x*.2,.026,-.156),apoio)
		var palma := Vector3(x*.1,-.215,1.)
		var repouso := smoothstep(1.38,2.16,t)
		var joelho := Vector3(x*.149,.16+.18*dobra,.153)
		if l=="D":
			var arco := sin(PI*limpar)
			pulso = pulso.lerp(joelho,repouso)
			pulso = pulso.lerp(Vector3(-.105-.034*smoothstep(2.43,2.88,t),.488,.271),limpar)
			pulso += Vector3(-.078,.015,.11)*arco
			palma = palma.lerp(Vector3(.87,.14,-.21),limpar)
			pulso = pulso.lerp(Vector3(-.279,.301,.14),tocar)+Vector3(0,.109,.055)*sin(tocar*PI)
			palma = palma.lerp(Vector3(-1.,-.09,.06),tocar)
		else:
			pulso = pulso.lerp(joelho,repouso)+Vector3(.044,.066,0)*sin(PI*repouso)
		braco(e,l,x,pulso,palma)
	super(dt)
	# Deitar as palmas no piso, nos joelhos e na alça. Virar a luva para o rosto.
	for l in ["E","D"]:
		var mao := OssosBussola.id(e,"mao"+l)
		var m := e.get_bone_global_pose(mao)
		var eixo := m.origin.direction_to(ponto(e,"dedos"+l))
		var angulo := 1.35 if l=="E" else lerpf(-1.35,.04,limpar)
		m.basis = Basis(eixo,angulo)*m.basis
		e.set_bone_global_pose(mao,m)

func ponto(e: Skeleton3D,n: String) -> Vector3:
	return e.get_bone_global_pose(OssosBussola.id(e,n)).origin

func braco(e: Skeleton3D,l: String,x: float,pulso: Vector3,palma: Vector3) -> void:
	var ombro := ponto(e,"braco"+l)
	var cotovelo := ponto(e,"antebraco"+l)
	var a := ombro.distance_to(cotovelo)
	var b := cotovelo.distance_to(ponto(e,"mao"+l))
	var d := clampf(ombro.distance_to(pulso),absf(a-b)+.001,a+b-.0001)
	var dir := ombro.direction_to(pulso)
	var meio := (a*a+d*d-b*b)/(2.*d)
	var fora := Vector3(x,-1.,-.52).slide(dir).normalized()
	var cima := meio*dir+fora*sqrt(maxf(0.,a*a-meio*meio))
	alvo["braco"+l] = cima
	alvo["antebraco"+l] = dir*d-cima
	alvo["mao"+l] = palma
