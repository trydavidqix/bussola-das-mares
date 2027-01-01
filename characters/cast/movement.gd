extends SkeletonModifier3D
## Executado depois da biblioteca. Unidades em metros. Frente +Z do esqueleto.
var corpo: Node3D
var ap: AnimationPlayer
var ids := {}
var repouso := {}
var perna := 0.
var sentado := 0.
var marcha := 0.
var fase := 0.
var corrida := 0.
var tem_pano := false
var saia_longa := false
var vestido := false
var pose: PoseAlvo

func ligar(m: Node3D) -> void:
	corpo = m
	ap = m.anim
	var rig := get_skeleton()
	for i in rig.get_bone_count():
		var nome := String(rig.get_bone_name(i))
		ids[nome] = i
		repouso[nome] = rig.get_bone_global_rest(i).origin
	tem_pano = ids.has("panoFrenteE")
	saia_longa = m.id in ["mae","avo-cozinheira"]
	vestido = saia_longa or m.id=="feirante"
	perna = (repouso.coxaE.y + repouso.coxaD.y)*.5
	active = false

func passo(clipe: StringName) -> float:
	if vestido: return perna*(2.12 if clipe==&"correr" else 1.14)
	return perna*(2.68 if clipe == &"correr" else 1.245)

func _process_modification_with_delta(dt: float) -> void:
	var acao := ap.current_animation
	if acao == "": return
	var rig := get_skeleton()
	var f := ap.current_animation_position/maxf(.001,ap.current_animation_length)
	var anda := acao in ["andar","correr","levar"]
	if anda: fase = f
	marcha = move_toward(marcha,float(anda),dt*8.)
	if anda: corrida = move_toward(corrida,float(acao=="correr"),dt*7.)
	var senta := 1. if acao=="sentado" else smoothstep(0.,.94,f) if acao=="sentar" else 0.
	sentado = senta if senta>0. else move_toward(sentado,0.,dt*3.)
	var ciclo := fase*TAU
	var altura := lerpf(.033,.073,corrida)
	var base: Vector3 = repouso.quadril
	var solta := perna*(altura+.028*cos(2.*ciclo))*marcha
	var desce: float = perna - (.422 + corpo.altura*.062)
	# A calça do redeiro apoia na banqueta de 422 mm do cais.
	if corpo.id=="redeiro": desce -= .0237
	base.y -= lerpf(solta,desce,sentado)
	base.x += .018*sin(ciclo)*marcha
	var quadril := Basis(Vector3.UP,-.117*cos(ciclo)*marcha)*Basis(Vector3.BACK,.039*sin(ciclo)*marcha)
	# Limitar a altura do quadril pelo alcance dos dois calcanhares, inclusive
	# na troca de apoio. A ponta do sapato não deve ser puxada pelo joelho.
	if marcha > .0:
		for lado: String in ["E","D"]:
			var coxa: Vector3 = repouso["coxa"+lado]
			var joelho: Vector3 = repouso["canela"+lado]
			var pe: Vector3 = repouso["pe"+lado]
			var maximo := coxa.distance_to(joelho)+joelho.distance_to(pe)-.001
			var p := fposmod(fase+(.5 if lado=="D" else 0.),1.)
			var distancia: Vector3 = base+quadril*(coxa-repouso.quadril)-_alvo(pe,p)
			var livre: float = maximo*maximo-distancia.x*distancia.x-distancia.z*distancia.z
			base.y -= maxf(0.,distancia.y-sqrt(maxf(0.,livre)))*marcha
	rig.set_bone_global_pose(ids.quadril,Transform3D(quadril,base))
	# Repor no braço o ângulo que o clipe transferia para a clavícula.
	for lado: String in ["E","D"]:
		var id: int = ids["braco"+lado]
		var soltar := .535 if lado=="E" else -.535
		# A mão que volta rente ao quadril deve passar por fora do avental.
		var espaco := 0.
		if tem_pano and acao=="correr":
			espaco = signf(soltar)*(.157 if corpo.id=="pai" else .095)*corrida*marcha
		rig.set_bone_pose_rotation(id,Quaternion(Vector3.BACK,soltar+espaco)*rig.get_bone_pose_rotation(id))
		if pose and pose.peso>0. and pose.alvo.has("braco"+lado):
			var vetor:Vector3=pose.alvo["braco"+lado]
			var eleva := smoothstep(-.55,.97,vetor.normalized().y)*pose.peso
			var ombro: int = ids["ombro"+lado]
			rig.set_bone_pose_rotation(ombro,Quaternion(Vector3.BACK,soltar*(.34 if corpo.id in ["marujo","capitao"] else .76)*eleva)*rig.get_bone_pose_rotation(ombro))
	# Em repouso o esqueleto já está com a perna na pose de referência.
	# Os modificadores do Godot duram um quadro. Não há IK a desfazer.
	if marcha > 0. or sentado > 0.:
		var angulos := []
		for lado: String in ["E","D"]:
			var p := fposmod(fase+(.5 if lado=="D" else 0.),1.)
			angulos.append(_perna(rig,lado,p))
		if tem_pano: _vestir(rig,angulos)
	if ids.has("capa"):
		var giro := .078*marcha*sin(ciclo-.45)+.06*corrida*marcha
		rig.set_bone_pose_rotation(ids.capa,Quaternion(Vector3.RIGHT,giro-.1*sentado))
		rig.set_bone_pose_rotation(ids.caudaCapa,Quaternion(Vector3.RIGHT,maxf(.0,giro+.125*marcha)))
	if corpo.id=="mae":
		_contornar(rig,"E",.305,.060)
		_contornar(rig,"D",.290,.060)
	elif corpo.id=="pai" and not corpo._martelo and acao!="levar":
		_contornar(rig,"E",.365,.154)
		_contornar(rig,"D",.388,.170)
	elif corpo.id=="avo-cozinheira" and acao!="levar":
		for lado: String in ["E","D"]: _contornar(rig,lado,.384,.105)
	elif corpo.id=="mestre" and not corpo._martelo and acao!="levar":
		for lado: String in ["E","D"]: _contornar(rig,lado,.410,.200,.88)
	elif corpo.id=="aprendiz" and acao!="levar":
		for lado: String in ["E","D"]: _contornar(rig,lado,.345,.123,.80)
	elif corpo.id=="capitao" and acao!="levar":
		for lado: String in ["E","D"]: _contornar(rig,lado,.410,.170,.86)
	elif corpo.id=="soldado" and acao!="levar":
		for lado: String in ["E","D"]: _contornar(rig,lado,.260,.055,.26)
	elif corpo.id=="feirante" and acao!="levar":
		for lado: String in ["E","D"]: _contornar(rig,lado,0.345,0.105,0.55)
	elif corpo.id=="moradora" and acao!="levar":
		for lado: String in ["E","D"]: _contornar(rig,lado,0.295,0.08,0.42)
	elif corpo.id=="redeiro" and acao!="levar":
		for lado: String in ["E","D"]: _contornar(rig,lado,0.26,0.055,0.26)
	elif corpo.id=="marujo" and acao!="levar":
		for lado: String in ["E","D"]: _contornar(rig,lado,0.295,0.08,0.42)
	if corpo._martelo: _pegar_martelo(rig)
	if corpo.nivel == 0 and corpo.get_parent() is Morador:
		var dono: Morador = corpo.get_parent()
		if dono.estado in [Morador.Estado.OLHANDO,Morador.Estado.ACENANDO]:
			var olhar: Vector3 = rig.to_local(dono.olhar_para)-rig.get_bone_global_pose(ids.cabeca).origin
			corpo.cara.olhar(Vector2(olhar.x,olhar.y).limit_length()*.68)

func _alvo(pe: Vector3,p: float) -> Vector3:
	var apoio := lerpf(.48,.28,corrida)
	var avanco := lerpf(passo("andar"),passo("correr"),corrida)
	var t := clampf((p-apoio)/(1.-apoio),0.,1.)
	# Hermite com velocidade igual à da fase de apoio nas duas pontas.
	var z := (apoio*.5-p+smoothstep(0.,1.,t))*avanco
	var sobe := sin(PI*t)
	var alto := lerpf(.063,.15,corrida) if vestido else lerpf(.092,.235,corrida)
	return pe + Vector3(0.,alto*sobe*sobe,z)*marcha

func _perna(rig: Skeleton3D,lado: String,p: float) -> Vector2:
	var a: int = ids["coxa"+lado]
	var b: int = ids["canela"+lado]
	var c: int = ids["pe"+lado]
	var coxa: Vector3 = repouso["coxa"+lado]
	var joelho: Vector3 = repouso["canela"+lado]
	var pe: Vector3 = repouso["pe"+lado]
	var u := joelho-coxa
	var v := pe-joelho
	var l1 := u.length()
	var l2 := v.length()
	var g := rig.get_bone_global_pose(a)
	var apoio := lerpf(.48,.28,corrida)
	var t := clampf((p-apoio)/(1.-apoio),0.,1.)
	var sobe := sin(PI*t)
	var alvo := _alvo(pe,p)
	alvo = alvo.lerp(Vector3(coxa.x,pe.y,coxa.z+l1+.055),sentado)
	var d := alvo-g.origin
	var dist := clampf(d.length(),absf(l1-l2)+.0001,l1+l2-.00005)
	var eixo := d.normalized()
	var h := (l1*l1-l2*l2+dist*dist)/(2.*dist)
	var frente := Vector3.BACK.slide(eixo).normalized()
	var pernil := eixo*h+frente*sqrt(maxf(.0,l1*l1-h*h))
	var canela := eixo*dist-pernil
	# A altura e o destino do pé já interpolam. Aplicar apenas uma vez.
	var k := minf(1.,maxf(marcha,sentado)*24.)
	var r1 := Basis(Quaternion(u.normalized(),pernil.normalized()))
	var r2 := Basis(Quaternion(v.normalized(),canela.normalized()))
	g.basis = Basis.IDENTITY.slerp(r1,k)
	rig.set_bone_global_pose(a,g)
	g = rig.get_bone_global_pose(b)
	g.basis = Basis.IDENTITY.slerp(r2,k)
	rig.set_bone_global_pose(b,g)
	g = rig.get_bone_global_pose(c)
	g.basis = Basis(Vector3.RIGHT,lerpf(.22,.62,corrida)*sobe*sobe*(1.-t)*marcha)
	rig.set_bone_global_pose(c,g)
	return Vector2(atan2(pernil.z,-pernil.y)-atan2(u.z,-u.y),atan2(canela.z,-canela.y)-atan2(v.z,-v.y))*k

func _vestir(rig: Skeleton3D, angulos: Array, solo:=0.) -> void:
	# A frente da saia envolve o joelho que avança, a posterior
	# acompanha o que recua. A barra tem a sua própria articulação.
	for i in 2:
		var l := "E" if i==0 else "D"
		var a: Vector2 = angulos[i]
		var b: Vector2 = angulos[1-i]
		if saia_longa:
			# As fontes terminam por baixo da saia. Conservar a sola e
			# prolongar a parte de dentro da canela até passar da barra.
			var canela: int = ids["canela"+l]
			var tornozelo: int = ids["pe"+l]
			var pe := rig.get_bone_global_pose(tornozelo)
			var pernil := rig.get_bone_global_pose(canela)
			var dobra := clampf(maxf(absf(a.x),absf(a.y))/.55,0.,1.)
			pernil.origin += pernil.basis.y * dobra * (.088 if saia_longa else .065)
			rig.set_bone_global_pose(canela,pernil)
			rig.set_bone_global_pose(tornozelo,pe)
		for painel: String in ["Frente","Costas"]:
			var frente := painel=="Frente"
			var comum := maxf(a.x,b.x) if frente else minf(a.x,b.x)
			var ang := lerpf(a.x,comum,.69)
			var baixo := lerpf(a.y,maxf(a.y,b.y) if frente else minf(a.y,b.y),.52)
			if vestido:
				# A barra larga já tem folga em volta das canelas. Amortecer a
				# dobra na passagem do pé sem perder o contato ao sentar.
				var media := (ang+baixo)*.5
				var livre := 1.-sentado
				ang = lerpf(ang,(.79*ang+.21*media)*.76,livre)
				baixo = lerpf(baixo,.49*baixo+.26*media,livre)
				if frente:
					ang = lerpf(ang,comum*.77,sentado)
				else:
					ang *= 1.-.25*sentado
				baixo = lerpf(baixo,clampf(baixo,-.33,.25),maxf(sentado,smoothstep(.03,.25,solo)))
			var k := painel+l
			var osso: int = ids["pano"+k]
			var g := rig.get_bone_global_pose(osso)
			var folga := (.039 if frente else -.036)*maxf(marcha,sentado)
			g.basis = Basis(Vector3.RIGHT,-ang-folga)
			if not frente and corpo.id=="capitao":
				# A cauda está costurada às costas da túnica. A bainha
				# traseira recua sobre o assento quando a frente sobe.
				var dobra := smoothstep(.34,1.42,ang)
				g.basis = Basis(Vector3.RIGHT,-lerpf(ang+folga,.23,dobra))*Basis.from_scale(Vector3(1.,1.-.65*dobra,1.))
				g.origin += Vector3(0.,.051,.018)*dobra
			if frente and corpo.id=="capitao":
				g.origin.z += .071*smoothstep(.57,1.48,ang)
			if frente and corpo.id=="aprendiz":
				# O avental curto dobra pela borda do cinto, à frente da anca.
				var dobra := smoothstep(.33,1.35,ang)
				g.origin += Vector3(0.,-.012,.15)*dobra
			rig.set_bone_global_pose(osso,g)
			var barra: int = ids["barra"+k]
			g = rig.get_bone_global_pose(barra)
			g.basis = Basis(Vector3.RIGHT,-baixo-folga)
			if vestido:
				# A peça precisa dobrar na agachada sem passar pelo chão.
				var margem := .04 if saia_longa else .138
				var queda: float = repouso["canela"+l].y-corpo.altura*margem
				var amostra := g*Vector3(0.,-queda,.18 if frente else -.21)
				g.origin.y += maxf(0.,solo+.018-amostra.y)
			rig.set_bone_global_pose(barra,g)

	# O couro do avental não pode dobrar para dentro da coxa.
	if corpo.id in ["pai","mestre"]: _flexao(rig,angulos,solo)
	if corpo.id=="feirante": _avental(rig,angulos,solo)
	elif saia_longa: _saia(rig,angulos,solo)

# Na feirante a canela já existe sob o forro. O suporte da barra é
# o tornozelo do mesmo lado. Frente e costas sobem juntas na flexão
# profunda, preservando a distância entre o branco e o vinho.
func _avental(rig: Skeleton3D, angulos: Array, solo: float) -> void:
	var pico := maxf(angulos[0].x,angulos[1].x)
	var dobra := maxf(smoothstep(.73,1.33,pico),smoothstep(.06,.32,solo))
	if dobra <= 0.: return
	for i in 2:
		var l := "E" if i==0 else "D"
		var coxa: Vector3 = repouso["coxa"+l]
		var joelho: Vector3 = repouso["canela"+l]
		var origem := rig.get_bone_global_pose(ids["coxa"+l]).origin
		var pe := rig.get_bone_global_pose(ids["pe"+l]).origin
		var levanta := smoothstep(.08,.33,pe.y-repouso["pe"+l].y)
		var queda := clampf((origem.y-pe.y+.005)/.69,.36,1.)
		var avanco: float = pe.z-repouso["pe"+l].z
		var eixo := Basis.from_scale(Vector3(1.+.045*levanta,queda,1.+.22*levanta))
		var deslocamento := clampf(avanco*.73+.05*levanta,-.042,.175)
		for faixa: String in ["Frente","Costas"]:
			var cima := Transform3D(eixo,origem+Vector3.BACK*deslocamento)
			var fim := Transform3D(eixo,cima*(joelho-coxa))
			if sentado > 0.:
				# Na cadeira os pés avançam juntos, bem mais que ao agachar.
				# O cós fica junto à bacia, a barra envolve os dois tornozelos.
				var frente := faixa=="Frente"
				var apoio := smoothstep(.08,.58,sentado)
				var dobra_cintura := avanco*(.30 if frente else .045)
				var dobra_joelho := avanco*(.85 if frente else .68)
				cima.origin.z = origem.z+lerpf(deslocamento,dobra_cintura,apoio)
				cima.basis.y.z = (dobra_joelho-dobra_cintura)*apoio/(joelho.y-coxa.y)
				fim.origin = cima*(joelho-coxa)
				fim.basis.y.z = -avanco*apoio*(.21 if frente else .49)
			var alto: int = ids["pano"+faixa+l]
			var baixo: int = ids["barra"+faixa+l]
			rig.set_bone_global_pose(alto,_misturar_pano(rig.get_bone_global_pose(alto),cima,dobra))
			rig.set_bone_global_pose(baixo,_misturar_pano(rig.get_bone_global_pose(baixo),fim,dobra))

func _saia(rig: Skeleton3D, angulos: Array, solo: float) -> void:
	var pico := maxf(angulos[0].x,angulos[1].x)
	var dobra := maxf(sentado, smoothstep(.08,.38,solo))
	if ids.has("bolsa"):
		# A presilha acompanha o cinto. O corpo da bolsa só gira em torno dela.
		var abre := maxf(dobra,smoothstep(.13,1.52,angulos[0].x))
		var apoio := rig.get_bone_global_pose(ids.peE).origin
		var avanco: float = apoio.z-repouso.peE.z
		var flexao := smoothstep(.065,.25,solo)
		var abertura := lerpf(.54,.075,flexao)*abre
		var giro := Basis(Vector3(-.44,0.,.9).normalized(),lerpf(abertura,.18,sentado))
		var ajuste := Vector3(.046,0.,.041)*abre
		if flexao>0.:
			# Na flexão dos dois joelhos a bolsa sobe com a saia. Abrir
			# como numa passada isolada puxava o tecido na base da presilha.
			var projecao := maxf(avanco*.78,.155*sin(pico))
			var inclina := atan2(projecao*.78,repouso.coxaE.y-repouso.canelaE.y)
			giro = Basis(Vector3.RIGHT,-.72*inclina*flexao*(1.-sentado))*giro
			ajuste = ajuste.lerp(Vector3(.020,-.006,.23*projecao),flexao)
		ajuste = ajuste.lerp(Vector3(.008,-.006,.068),sentado)
		var p := Vector3(.162,.858,.065)
		var pai := rig.get_bone_global_pose(ids.quadril)
		var centro: Vector3 = p-repouso.quadril+giro*(repouso.bolsa-p)
		rig.set_bone_global_pose(ids.bolsa,pai*Transform3D(giro,centro+ajuste))
	if corpo.id=="avo-cozinheira": dobra = maxf(sentado,smoothstep(.06,.22,solo))
	if dobra<=0. and pico<1.02: return
	for i in 2:
		var l := "E" if i==0 else "D"
		var coxa: Vector3 = repouso["coxa"+l]
		var joelho: Vector3 = repouso["canela"+l]
		var origem := rig.get_bone_global_pose(ids["coxa"+l]).origin
		if solo>.065:
			# Na flexão bilateral, o pé pode ir além da projeção da coxa.
			# O forro acompanha a mesma curva da frente até a barra.
			var mistura := smoothstep(.065,.25,solo)
			if corpo.id=="avo-cozinheira": mistura = smoothstep(.065,.22,solo)
			var alto: int = ids["panoFrente"+l]
			var baixo: int = ids["barraFrente"+l]
			var h := rig.get_bone_global_pose(alto)
			var b := rig.get_bone_global_pose(baixo)
			var pe := rig.get_bone_global_pose(ids["pe"+l]).origin
			var avanco: float = pe.z-repouso["pe"+l].z
			var queda := clampf((origem.y-solo-.049)/(coxa.y-.074),.33,1.)
			var eixo := Basis.from_scale(Vector3(1.,queda,1.))
			var dobra_joelho := maxf(avanco*.78, .155*sin(pico))
			var desloca := dobra_joelho*.22
			if corpo.id=="avo-cozinheira":
				dobra_joelho = maxf(avanco*.88,.135*sin(pico))
				desloca = dobra_joelho*.18
			var cima := Transform3D(eixo,origem+Vector3.BACK*desloca)
			cima.basis.y.z = (dobra_joelho-desloca)/(joelho.y-coxa.y)
			var fim := Transform3D(eixo,cima*(joelho-coxa))
			var bico := .054 if corpo.id=="avo-cozinheira" else -.065
			fim.basis.y.z = (maxf(.045,avanco+bico)-dobra_joelho)/(.074-joelho.y)
			rig.set_bone_global_pose(alto,_misturar_pano(h,cima,mistura))
			rig.set_bone_global_pose(baixo,_misturar_pano(b,fim,mistura))
		if dobra>0.:
			# As costas caem em uma curva suave até o tornozelo. Encurtar
			# no eixo da queda para manter o forro acima do piso.
			var alto: int = ids["panoCostas"+l]
			var baixo: int = ids["barraCostas"+l]
			var h := rig.get_bone_global_pose(alto)
			var b := rig.get_bone_global_pose(baixo)
			var margem := .098 if saia_longa else .185
			var escala := clampf((origem.y-solo-margem)/(coxa.y-margem+.018),.46,1.)
			var senta := maxf(sentado,smoothstep(1.19,1.56,pico))
			var inclinacao := lerpf(-.52,-.68,senta) if corpo.id=="avo-cozinheira" else -.29
			var tecido := Basis(Vector3.RIGHT,inclinacao)*Basis.from_scale(Vector3(1.,escala,1.))
			var cima := Transform3D(tecido,origem)
			if corpo.id=="avo-cozinheira":
				# Eixo da dobra mais perto da costura que do centro da coxa.
				var pivo := Vector3(0.,.056,.025)*senta
				cima.origin += pivo-tecido*pivo
			var fim := Transform3D(tecido,cima*(joelho-coxa))
			rig.set_bone_global_pose(alto,_misturar_pano(h,cima,dobra))
			rig.set_bone_global_pose(baixo,_misturar_pano(b,fim,dobra))
		elif solo<.08:
			# Se só uma perna sobe, a barra do lado de apoio deve ficar
			# sobre a bota. Evitar erguer a saia inteira junto com o joelho.
			var t := smoothstep(1.02,1.39,pico)
			var k: int = ids["barraFrente"+l]
			var g := rig.get_bone_global_pose(k)
			var avancar := smoothstep(.14,1.15,angulos[i].x)
			var limite := joelho.y+lerpf(.015,.118,avancar)
			g.origin.y = lerpf(g.origin.y,minf(limite,g.origin.y),t)
			g.basis = Basis(Vector3.RIGHT,-.092).slerp(g.basis,1.-t*.92)
			rig.set_bone_global_pose(k,g)

func acompanhar_pose(alvo: PoseAlvo) -> void:
	pose = alvo
	pose.modification_processed.connect(_depois_da_pose)

func _depois_da_pose() -> void:
	if not active or pose.peso<=0.: return
	if not pose.alvo.has(&"coxaE") and not pose.alvo.has(&"coxaD"): return
	# O roteiro pode sobrescrever as pernas depois da marcha. Reconstruir
	# o envelope do pano pelas direções finais, com a sola de apoio horizontal.
	var rig := get_skeleton()
	var angulos := []
	var solo := INF
	for l: String in ["E","D"]:
		var joelho: Vector3 = rig.get_bone_global_pose(ids["canela"+l]).origin
		var pe := rig.get_bone_global_pose(ids["pe"+l])
		var cima := joelho-rig.get_bone_global_pose(ids["coxa"+l]).origin
		var baixo := pe.origin-joelho
		var u: Vector3 = repouso["canela"+l]-repouso["coxa"+l]
		var v: Vector3 = repouso["pe"+l]-repouso["canela"+l]
		angulos.append(Vector2(atan2(cima.z,-cima.y)-atan2(u.z,-u.y),atan2(baixo.z,-baixo.y)-atan2(v.z,-v.y)))
		if corpo.id in ["mestre","pai"]:
			var dobra := _folga_coxa(angulos.back())
			if dobra>0.:
				# A perna dobrada assenta sob a borda de couro. Preservar
				# a posição do pé mesmo quando há um alvo para o tornozelo.
				var perna := rig.get_bone_global_pose(ids["canela"+l])
				var coxa := rig.get_bone_global_pose(ids["coxa"+l])
				perna.origin.x = lerpf(joelho.x,repouso["canela"+l].x*.90,dobra)
				perna.origin.z -= .023*dobra
				var vetor := perna.origin-coxa.origin
				var encosta := Basis(Quaternion(cima.normalized(),vetor.normalized()))
				coxa.basis = encosta*coxa.basis*Basis.from_scale(Vector3(1.-.105*dobra,vetor.length()/cima.length(),1.-.045*dobra))
				perna.basis *= Basis.from_scale(Vector3(1.-.080*dobra,1.,1.-.064*dobra))
				rig.set_bone_global_pose(ids["coxa"+l],coxa)
				rig.set_bone_global_pose(ids["canela"+l],perna)
				rig.set_bone_global_pose(ids["pe"+l],pe)
		solo = minf(solo,pe.origin.y-repouso["pe"+l].y)
		if not pose.alvo.has("pe"+l):
			pe.basis = Basis.IDENTITY
			rig.set_bone_global_pose(ids["pe"+l],pe)
	if tem_pano: _vestir(rig,angulos,solo)
	var raiz := rig.get_bone_global_pose(ids.raiz)
	raiz.origin.y -= solo
	rig.set_bone_global_pose(ids.raiz,raiz)

func _folga_coxa(angulos: Vector2) -> float:
	var dobra := smoothstep(.91,1.35,angulos.x)
	if corpo.id=="mestre":
		var joelho := smoothstep(1.38,1.95,angulos.x-angulos.y)
		dobra = maxf(dobra,joelho*smoothstep(.35,.88,angulos.x))
	return dobra

# No agachamento o joelho chega quase à cintura. Duas rotações opostas
# invertiam a barra do avental comprido de couro. Preservar a dobra na
# cintura e manter a ponta paralela à coxa quando a perna fecha.
func _flexao(rig: Skeleton3D, angulos: Array, solo: float) -> void:
	if corpo.id not in ["mestre","pai"]: return
	var pico := maxf(angulos[0].x,angulos[1].x)
	var dobra := maxf(_folga_coxa(angulos[0]),_folga_coxa(angulos[1]))
	if dobra <= 0.: return
	for i in 2:
		var l := "E" if i==0 else "D"
		var angulo: Vector2 = angulos[i]
		var coxa: Vector3 = repouso["coxa"+l]
		var canela: Vector3 = repouso["canela"+l]
		var lado: int = ids["coxa"+l]
		var origem := rig.get_bone_global_pose(lado).origin
		for faixa: String in ["Frente","Costas"]:
			if corpo.id == "pai" and faixa == "Costas": continue
			var osso: int = ids["pano"+faixa+l]
			var barra: int = ids["barra"+faixa+l]
			var atual := rig.get_bone_global_pose(osso)
			var fim := rig.get_bone_global_pose(barra)
			var cima := Transform3D(Basis.IDENTITY,origem)
			var influencia := dobra
			if faixa == "Costas":
				# Atrás do mestre a bainha termina antes da canela. Não
				# inverter a borda ao dobrar o joelho contra a bota.
				var fecha := smoothstep(.16,1.28,pico)
				var recolhe := smoothstep(.44,1.08,-minf(angulos[0].y,angulos[1].y))
				var giro := lerpf(.34,.49,recolhe)*fecha
				var escala := lerpf(.55,.54,recolhe)
				cima.basis = Basis(Vector3.RIGHT,-giro)*Basis.from_scale(Vector3(1.+.035*fecha,escala,1.))
				cima.origin += Vector3(0.,lerpf(.024,.060,recolhe),lerpf(-.056,-.092,recolhe))*fecha
			else:
				var a := lerpf(angulo.x,pico,.90)
				var lateral := smoothstep(.18,.98,angulo.x)
				# Abrir o painel dos dois lados para o afastamento dos joelhos.
				cima.basis = Basis(Vector3.RIGHT,-a-.041)*Basis.from_scale(Vector3(1.125,.96,1.07))
				cima.origin += Vector3(coxa.x*.125,-.021,.104+.018*lateral)
			var ponta := Transform3D(cima.basis,cima*(canela-coxa))
			rig.set_bone_global_pose(osso,_misturar_pano(atual,cima,influencia))
			rig.set_bone_global_pose(barra,_misturar_pano(fim,ponta,influencia))

func _misturar_pano(a: Transform3D, b: Transform3D, t: float) -> Transform3D:
	var base := Basis(a.basis.x.lerp(b.basis.x,t),a.basis.y.lerp(b.basis.y,t),a.basis.z.lerp(b.basis.z,t))
	return Transform3D(base,a.origin.lerp(b.origin,t))

# Eixo do cabo do mínimo para o indicador. A falange proximal abraça
# a madeira e as duas seguintes se fecham do outro lado do cilindro.
func _pegar_martelo(rig: Skeleton3D) -> void:
	var palma: Vector3 = (repouso.medio1D-repouso.maoD).normalized()
	var lado: Vector3 = (repouso.indicador1D-repouso.minimo1D).slide(palma).normalized()
	var dentro := lado.cross(palma)
	# Ajuste de cada falange ao raio da madeira e dos anéis, do indicador ao mínimo.
	var curvas := [Vector3(0.4217,0.8032,0.8577),Vector3(0.5796,0.8252,0.8673),Vector3(0.4243,0.8169,0.8661),Vector3(0.0044,0.7203,0.8693)]
	for j in 4:
		var dedo: String = ["indicador","medio","anelar","minimo"][j]
		for i in 3:
			rig.set_bone_pose_rotation(ids[dedo+str(i+1)+"D"],Quaternion(lado,curvas[j][i]))
	var u: Vector3 = repouso.polegar2D-repouso.polegar1D
	var v: Vector3 = repouso.polegar3D-repouso.polegar2D
	var q := Quaternion(u.normalized(),(lado*.6+palma*0.4020+dentro*0.8733).normalized())
	var h := Quaternion((q*v).normalized(),(-lado*.48+palma*0.3299+dentro*0.8112).normalized())
	rig.set_bone_pose_rotation(ids.polegar1D,q)
	rig.set_bone_pose_rotation(ids.polegar2D,q.inverse()*h*q)
	rig.set_bone_pose_rotation(ids.polegar3D,Quaternion(palma,-0.4036))

# Volume lateral em torno da cintura, medido a partir da bacia.
# O braço abre antes de descer, e o antebraço passa por cima da borda
# antes de a mão ir para o colo. Sem depender do relógio da mistura.
func _contornar(rig: Skeleton3D, lado: String, largura: float, altura: float, limite:=.55) -> void:
	var sinal := 1. if lado=="E" else -1.
	var centro := rig.get_bone_global_pose(ids.quadril).origin
	var punho := rig.get_bone_global_pose(ids["mao"+lado]).origin-centro
	var dedo := rig.get_bone_global_pose(ids["medio3"+lado]).origin-centro
	var apoio := smoothstep(.115,.24,punho.z)*smoothstep(-.072,.053,punho.y)
	var acima := smoothstep(.07,.18,minf(punho.y,dedo.y))
	var peso := (1.-acima)*(1.-apoio)
	var ombro: int = ids["braco"+lado]
	var braco := rig.get_bone_global_pose(ombro)
	var h := braco.origin.y-centro.y
	var abre := maxf((largura-punho.x*sinal)/maxf(.18,h-punho.y),
			(largura-dedo.x*sinal)/maxf(.18,h-dedo.y))
	if abre>0. and peso>0.:
		braco.basis = Basis(Vector3.BACK,sinal*minf(.50,abre)*peso)*braco.basis
		rig.set_bone_global_pose(ombro,braco)
	if apoio>0. and acima<1.:
		var cotovelo: int = ids["antebraco"+lado]
		var ante := rig.get_bone_global_pose(cotovelo)
		var dy := altura-minf(punho.y-.024,dedo.y-.043)
		var dz := maxf(.15,dedo.z+centro.z-ante.origin.z)
		ante.basis = Basis(Vector3.RIGHT,-minf(limite,maxf(0.,dy/dz))*sqrt(apoio))*ante.basis
		rig.set_bone_global_pose(cotovelo,ante)
