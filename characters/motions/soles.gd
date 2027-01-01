extends SkeletonModifier3D
## As âncoras vivem no mundo. A correção é feita depois da mistura, em metros.
const Mistura=preload("blend.gd")
var motor:Mistura
var pernas:Array[Dictionary]=[]
var quatro:=0.
var chao:=Plane()
var baixo:=0.
var inclinacao_cauda:=0.
var margem_cauda:=0.

func _laje(hit:Dictionary):
	if hit.is_empty() or not hit.collider.has_meta("escadaria"):return
	var area:Rect2=hit.collider.get_meta("escadaria")
	var ponto:Vector3=hit.position
	if area.has_point(Vector2(ponto.x,ponto.z)) and hit.normal.y>.85 and hit.normal.y<.95:
		ponto.y=1.6225+.18*ceilf(-ponto.z*2.6)
		hit.position=ponto
		hit.normal=Vector3.UP

var ultima:=Vector3.INF
var espaco:=Transform3D.IDENTITY

func ligar(m):
	motor=m
	var s:=get_skeleton()
	for l in ["E","D"]:
		var ponta:=s.find_bone("bico"+l)
		var r:=s.get_bone_global_rest(ponta)
		pernas.append({a=s.find_bone("coxa"+l),b=s.find_bone("canela"+l),c=s.find_bone("pe"+l),
			d=ponta,sola=r.affine_inverse()*(r.origin-Vector3.UP*r.origin.y),
			ativo=false,p=Vector3.ZERO,n=Vector3.UP,delta=Vector3.ZERO,giro=Quaternion.IDENTITY,
			peso=0.,lado=1. if l=="E" else -1.})
	if motor.pequena:
		for l in ["E","D"]:
			var mao:=s.find_bone("mao"+l)
			# Primeiro contato do mico Voyager, medido na pele com a palma inclinada.
			var ponta:=s.find_bone("medio2E" if l=="E" else "anelar2D")
			var toque:=Vector3(.00053,.01898,-.00759) if l=="E" else Vector3(-.00066,.02110,-.00546)
			pernas.append({a=s.find_bone("braco"+l),b=s.find_bone("antebraco"+l),c=mao,d=ponta,
				sola=toque,ativo=false,p=Vector3.ZERO,n=Vector3.UP,
				delta=Vector3.ZERO,giro=Quaternion.IDENTITY,lado=1. if l=="E" else -1.,mao=true})
		for p in pernas:
			_preparar_contorno(s,p)

func _process_modification_with_delta(dt:float):
	if not is_instance_valid(motor.corpo) or dt<=0.:return
	_aplicar_solas(dt)
	if motor.pequena:
		for p in pernas:
			if p.has("mao"):_transicao(get_skeleton(),p,dt)
		if chao.normal.y>.65:_erguer_cauda(get_skeleton())
		_apoiar_lance(get_skeleton(),dt)

const Lajes=preload("res://characters/slabs.gd")
var quadril_lance:float = -INF

func _apoiar_lance(s:Skeleton3D,dt:float):
	var altura:=0.
	if Lajes.em_lance(motor.corpo):
		for p in pernas:
			for ponto:Array in p.contorno:
				var v:Vector3=s.global_transform*(s.get_bone_global_pose(ponto[0])*ponto[1])
				var raio:float=ponto[2]
				altura=maxf(altura,Lajes.altura(v.z-raio,.06)+raio+.001-v.y)
	elif quadril_lance == -INF:
		return
	# Amortecer em coordenadas do mundo. A pose pode já ter levantado
	# a pata na passada seguinte, dispensando parte do ajuste anterior.
	var pose:=s.get_bone_global_pose(motor.quadril)
	var y:float=(s.global_transform*pose).origin.y
	if quadril_lance-y<.45:altura=maxf(altura,quadril_lance-y-dt*3.2)
	if altura>0.:
		pose.origin+=s.global_basis.inverse()*Vector3.UP*altura
		s.set_bone_global_pose(motor.quadril,pose)
		quadril_lance=y+altura
	else:
		quadril_lance=-INF


# A curva baixa se forma antes da ponta. Girar a cadeia inteira
# pela raiz preserva a distância entre elos e o atraso da animação.
func _erguer_cauda(s:Skeleton3D):
	var raiz:=s.find_bone("cauda1")
	var t:=s.get_bone_global_pose(raiz)
	var giro:=Vector3.ZERO
	for i in range(2,11):
		var v:=s.get_bone_global_pose(s.find_bone("cauda"+str(i))).origin
		var falta:=.031-chao.distance_to(v)
		if falta<=0.:continue
		var eixo:=(v-t.origin).cross(chao.normal)
		var angulo:=minf(.45,falta/maxf(.05,eixo.length()))
		if angulo>giro.length():giro=eixo.normalized()*angulo
	if giro.length_squared()>.00000001:
		t.basis=Basis(giro.normalized(),giro.length())*t.basis
		s.set_bone_global_pose(raiz,t)

func _aplicar_solas(dt:float):
	var s:=get_skeleton()
	espaco=s.global_transform
	espaco.origin+=motor.anterior-motor.corpo.global_position
	if not motor.ativo or ultima.distance_to(espaco.origin)>.48:
		for p in pernas:
			p.ativo=false
			p.delta=Vector3.ZERO
			p.giro=Quaternion.IDENTITY
			p.erase("angulos")
		baixo=0.
		margem_cauda=0.
		if ultima.distance_to(espaco.origin)>.48:curvas.clear()
	if motor.pequena:
		var peso:=motor.patas if motor.ativo and motor.peso_chao>.99 else 0.
		quatro=peso if ultima.distance_to(espaco.origin)>.48 else move_toward(quatro,peso,dt*10.)
	ultima=espaco.origin
	if not motor.ativo:
		if quatro>0.:
			for p in pernas:
				if p.has("mao"):_galopar(s,p)
		if motor.pequena:_desviar_cauda(s,dt)
		return
	var declive:=0.
	if motor.corpo.is_on_floor():
		var n:=motor.corpo.get_floor_normal()
		declive=clampf(n.dot(espaco.basis.z.normalized()),0.,.5)
	inclinacao_cauda=lerpf(inclinacao_cauda,declive,1.-exp(-dt*(46. if declive>inclinacao_cauda else 14.)))
	chao=Plane()
	if motor.pequena:
		# A cápsula pequena pode atravessar o piso durante um quadro na
		# descida. Referenciar a bacia ao plano real antes de resolver as
		# patas evita que os quatro membros absorvam essa penetração.
		var origem:=espaco.origin
		var raio:=PhysicsRayQueryParameters3D.create(origem+Vector3.UP*.10,origem-Vector3.UP*.10,
			motor.corpo.collision_mask,[motor.corpo.get_rid()])
		var piso:=s.get_world_3d().direct_space_state.intersect_ray(raio)
		if piso and piso.normal.y>.65:
			chao=Plane((espaco.basis.transposed()*Vector3(piso.normal)).normalized(),espaco.affine_inverse()*Vector3(piso.position))
			if motor.peso_chao>.99 and motor.corpo.is_on_floor():
				var h:=s.get_bone_global_pose(motor.quadril)
				h.origin.y+=clampf(piso.position.y-origem.y,-.015,.09)
				s.set_bone_global_pose(motor.quadril,h)
	if not motor.pequena and motor.atual in ["transpor","sair"]:
		var t:float=maxf(motor.corpo._topo_t,motor.corpo._saida_t)
		var w:=smoothstep(.02,.19,t)*(1.-smoothstep(.50,.73,t))
		if w>0.:
			_apoiar_maos(s,espaco.affine_inverse()*motor.corpo._quina,w)
		return
	var descer:=0.
	var ajuste:=0.
	var minimo:=-.035
	for i in pernas.size():
		var p:=pernas[i]
		if i>=2 and quatro>0.:continue
		var fase_apoio:=.5*i
		if motor.pequena:
			var galope:float=[-.04,.04,.46,.54][i]
			fase_apoio=galope if i>=2 else lerpf(fase_apoio,galope,motor.patas)
		var f:=fposmod(motor.fase+.5-fase_apoio,1.)-.5
		var fixo:=motor.velocidade<.03
		var firmar:=motor.peso_chao>.99 and (fixo or absf(f)<=motor.janela*.5)
		var ate:=-motor.janela*.5-f
		var preparar:=.22 if motor.pequena and (i>=2 or motor.patas>.98) else .12
		var chegada:=motor.peso_chao>.99 and not fixo and ate>0. and ate<preparar
		if i>=2 and motor.patas<.98:
			chegada=motor.peso_chao>.99 and motor.patas>.02 and (chegada or absf(f)<=motor.janela*.5)
			firmar=false
		var atual:=espaco*s.get_bone_global_pose(p.d)*Vector3(p.sola)
		if (firmar and not p.ativo) or chegada:
			var ponto:=atual
			if not motor.pequena and not fixo:
				# A sola filtrada ainda pode estar sob o quadril no arranque.
				# Projetar onde vai tocar, incluindo o avanço no quadro atual.
				var local:=espaco.affine_inverse()*ponto
				var centro_z:=.016-f*motor.passada
				local.z=clampf(local.z,centro_z-.034,centro_z+.034)
				# Na descida o calcanhar chega mais perto da bacia. Evita
				# esticar a canela de uma vez procurando chão à frente.
				var normal:=motor.corpo.get_floor_normal()
				var descida:=smoothstep(.015,.22,normal.dot(espaco.basis.z.normalized()))
				local.z-=descida*.064*smoothstep(0.,.16,centro_z)
				ponto=espaco*local
			if motor.pequena and (motor.patas>.98 or i>=2) and not fixo:
				# O centro da passada passa sob a cintura correspondente. Em
				# especial na troca de dois para quatro apoios, a mão ainda
				# está atrás do ombro e não serve de previsão do contato.
				var raiz:=s.get_bone_global_pose(p.a).origin
				var pulso:=s.get_bone_global_pose(p.c)
				var base:=s.get_bone_global_rest(p.c).basis.orthonormalized()
				if i>=2:base=Basis(Vector3.RIGHT,-.56)*base
				var desvio:=base*(pulso.affine_inverse()*(espaco.affine_inverse()*atual))
				var avanco:=minf(-f,motor.janela*.34)
				ponto=espaco*(raiz+desvio+Vector3(0.,0.,motor.passada*avanco))
				if i>=2:
					# Os pés avançam por dentro das mãos no galope.
					var local:=espaco.affine_inverse()*ponto
					local.x=p.lado*.149
					ponto=espaco*local
				ponto.y=espaco.origin.y
			var q:=PhysicsRayQueryParameters3D.create(ponto+Vector3.UP*.24,ponto-Vector3.UP*.38,
				motor.corpo.collision_mask,[motor.corpo.get_rid()])
			var hit:=s.get_world_3d().direct_space_state.intersect_ray(q)
			_laje(hit)
			if i>=2 and hit:
				var altura:float=(espaco*s.get_bone_global_pose(p.a).origin).y-hit.position.y
				p.proximidade=1.-smoothstep(.249,.336,altura)
				if altura>.264:
					chegada=p.proximidade>0.
					firmar=false
					if not chegada:hit.clear()
			if not hit.is_empty() and hit.normal.y>.65:
				p.n=hit.normal
				p.p=hit.position
				if motor.pequena and not fixo and motor.patas>.98:
					p.p+=p.n*.0009
				p.base=Basis(Quaternion(Vector3.UP,p.n))*espaco.basis.orthonormalized()*s.get_bone_global_rest(p.c).basis.orthonormalized()
				if i>=2:p.base=Basis(espaco.basis.x.normalized(),-.56)*p.base
				p.ativo=firmar
			else:
				firmar=false
				chegada=false
		if not firmar or atual.distance_to(p.p)>.32:p.ativo=false
		if p.ativo or chegada:
			var w:=1.-smoothstep(0.,preparar,ate) if chegada else 1.
			if chegada and i>=2:w*=motor.patas*p.get("proximidade",1.)
			p.delta=espaco.basis.inverse()*(p.p-atual)*w
			var apoio:Basis=p.base
			if motor.pequena and motor.patas>.98 and not fixo:
				# No galope, roda sobre a ponta apoiada. O calcanhar sobe
				# antes da saída, aliviando a rotação brusca da coxa.
				var rolagem:=smoothstep(1.7,5.6,motor.velocidade)
				var angulo:=lerpf(-.18,.39,smoothstep(-motor.janela*.50,motor.janela*.50,f))
				# O pé mais comprido chega ao chão antes, com pouca rotação.
				angulo*=0. if i>=2 else .17
				apoio=Basis(espaco.basis.x.normalized(),angulo*rolagem)*apoio
			var r:Quaternion=(espaco.basis.inverse()*apoio*s.get_bone_global_pose(p.c).basis.inverse()).orthonormalized().get_rotation_quaternion()
			p.giro=Quaternion.IDENTITY.slerp(r,w)
			var a:=s.get_bone_global_pose(p.a).origin
			var b:=s.get_bone_global_pose(p.b).origin
			var c:=s.get_bone_global_pose(p.c).origin
			var centro:=espaco.affine_inverse()*atual
			var alvo:Vector3=centro+p.delta+p.giro*(c-centro)
			var falta:=a.distance_to(alvo)-a.distance_to(b)-b.distance_to(c)+.004
			descer=maxf(descer,falta*1.15)
			if p.ativo and not motor.pequena:
				var alcance_pleno:=a.distance_to(b)+b.distance_to(c)-.002
				var lateral:=Vector2(a.x-alvo.x,a.z-alvo.z).length_squared()
				minimo=maxf(minimo,a.y-alvo.y-sqrt(maxf(0.,alcance_pleno*alcance_pleno-lateral)))
			# Evita a singularidade de uma perna reta. Limita a velocidade do
			# joelho transferindo a diferença de alcance à bacia, sem soltar o pé.
			if p.has("flexao") and not fixo and not motor.pequena:
				var l1:=a.distance_to(b)
				var l2:=b.distance_to(c)
				var flex:=acos(clampf((a.distance_squared_to(alvo)-l1*l1-l2*l2)/(2.*l1*l2),-1.,1.))
				var limite:=dt*17.
				var ideal:=clampf(flex,p.flexao-limite,p.flexao+limite)
				var alcance:=l1*l1+l2*l2+2.*l1*l2*cos(ideal)
				var plano:=Vector2(a.x-alvo.x,a.z-alvo.z)
				var y:=sqrt(maxf(.001,alcance-plano.length_squared()))
				if not is_equal_approx(ideal,flex):
					ajuste=clampf(a.y-alvo.y-y,-.035,.135)*w
		else:
			var k:=1.-exp(-dt*29.)
			p.delta=p.delta.lerp(Vector3.ZERO,k)
			p.giro=p.giro.slerp(Quaternion.IDENTITY,k)
	baixo=lerpf(baixo,minf(.068 if motor.pequena else .135,descer),1.-exp(-dt*(70. if descer>baixo else 20.)))
	if ajuste!=0.:baixo=ajuste
	# A anca precisa estar ao alcance das duas solas, mesmo no primeiro
	# quadro da subida. Conservar o retorno amortecido ao liberar o apoio.
	if not motor.pequena:baixo=maxf(baixo,minf(.135,minimo))
	var elevar:=0.
	if motor.pequena:elevar=.155*inclinacao_cauda
	if motor.pequena and inclinacao_cauda>.0001:
		var id:=s.find_bone("cauda1")
		var t:=s.get_bone_global_pose(id)
		t.basis=Basis(Vector3.RIGHT,2.38*inclinacao_cauda)*t.basis
		s.set_bone_global_pose(id,t)

	if motor.pequena:
		var falta:=0.
		var base:=s.global_transform
		if absf(base.origin.x+7.)<2.6 and absf(base.origin.z+5.)<6.:
			for i in range(1,11):
				var elo:=base*s.get_bone_global_pose(s.find_bone("cauda"+str(i))).origin
				if absf(elo.x+7.)>1.55 or elo.z< -10. or elo.z>.02:continue
				var rampa:=1.6225-.468*elo.z
				if absf(rampa-elo.y)>.65:continue
				falta=maxf(falta,minf(6.3025,rampa+.189)+.032-elo.y+baixo-elevar)
		margem_cauda=maxf(falta,margem_cauda*exp(-dt*12.))
		elevar+=margem_cauda
	if absf(baixo-elevar)>.00001:
		var h:=s.get_bone_global_pose(motor.quadril)
		h.origin.y+=elevar-baixo
		s.set_bone_global_pose(motor.quadril,h)
	for p in pernas:
		if p.has("mao") and quatro>0.:
			_galopar(s,p)
			continue
		if p.ativo or p.delta.length_squared()>.0000001 or p.giro.w<.99999:
			_resolver(s,p,dt)
		if motor.pequena or motor.peso_chao>.99:
			# Dissipa a correção ao tirar a pata, preservando o apoio firme.
			var limite:=24. if motor.pequena else 18.
			var ossos:=[p.a,p.b,p.c]
			var novas:=[]
			for i in 3:
				var q:=s.get_bone_pose_rotation(ossos[i])
				if not p.ativo and p.has("angulos"):
					var ultima_rot:Quaternion=p.angulos[i]
					var taxa:=14. if i==2 and p.has("mao") else limite
					var fator:=minf(1.,dt*taxa/maxf(.001,ultima_rot.angle_to(q)))
					q=ultima_rot.slerp(q,fator)
					s.set_bone_pose_rotation(ossos[i],q)
				novas.append(q)
			if motor.pequena and motor.peso_chao>.99 and chao.normal.y>.65:
				_trajeto(s,p)
				if not p.get("voltou_do_galope",false):
					for i in 3:novas[i]=s.get_bone_pose_rotation(ossos[i])
			# Ao voltar do galope a transição já segue a pose exibida.
			# Realimentar a correção lateral aqui torceria o pulso em repouso.
			p.angulos=novas
		else:
			p.erase("angulos")
		var joelho:=s.get_bone_global_pose(p.b).origin
		p.flexao=(joelho-s.get_bone_global_pose(p.a).origin).angle_to(s.get_bone_global_pose(p.c).origin-joelho)

	if motor.pequena:_desviar_cauda(s,dt)

var curvas:Dictionary={}

func _desviar_cauda(s:Skeleton3D,dt:float):
	var base:=s.global_transform
	var mundo:=s.get_world_3d().direct_space_state
	var raio:=PhysicsRayQueryParameters3D.create(Vector3.ZERO,Vector3.UP,1,[motor.corpo.get_rid()])
	var pai:=s.find_bone("cauda1")
	for i in range(2,11):
		var filho:=s.find_bone("cauda"+str(i))
		var t:=s.get_bone_global_pose(pai)
		var a:=base*t.origin
		var b:=base*s.get_bone_global_pose(filho).origin
		var destino:=b
		raio.from=b+Vector3.UP*.13
		raio.to=b-Vector3.UP*.045
		var hit:=mundo.intersect_ray(raio)
		if hit and hit.collider is StaticBody3D and hit.normal.y>.65:
			_laje(hit)
			destino.y=maxf(destino.y,hit.position.y+.032)
		# Se a ponta alcança uma face vertical, acompanhar o plano da face.
		raio.from=a
		raio.to=destino+(destino-a).normalized()*.035
		hit=mundo.intersect_ray(raio)
		if hit and hit.collider is StaticBody3D and absf(hit.normal.y)<.65:
			var n:Vector3=hit.normal
			destino+=n*maxf(0.,.028-n.dot(destino-hit.position))
			destino.y+=.028
		var giro:=Quaternion.IDENTITY
		if b.distance_squared_to(destino)>.0000001 and a.distance_squared_to(destino)>.0000001:
			var inv:=base.basis.inverse()
			giro=Quaternion((inv*(b-a)).normalized(),(inv*(destino-a)).normalized())
		var antes:Quaternion=curvas.get(i,Quaternion.IDENTITY)
		var peso:=1.-exp(-dt*17.) if giro.w>antes.w else 1.
		giro=antes.slerp(giro,peso)
		curvas[i]=giro
		if absf(giro.w)<.9999999:
			t.basis=Basis(giro)*t.basis
			s.set_bone_global_pose(pai,t)
		pai=filho

# Contorno de apoio no espaço de cada osso. As pontas acompanham
# os dedos articulados, inclusive depois de soltar a âncora.
func _preparar_contorno(s:Skeleton3D,p:Dictionary):
	p.contorno=[]
	var lado:float=p.lado
	if p.has("mao"):
		for nome in ["indicador","medio","anelar","minimo","polegar"]:
			var id:=s.find_bone(nome+"2"+("E" if lado>0. else "D"))
			p.contorno.append([id,Vector3(0.,.016,-.003),.008])
		p.contorno.append([p.c,Vector3.ZERO,.028])
		p.contorno.append([s.find_bone("dedos"+("E" if lado>0. else "D")),Vector3.ZERO,.025])
	else:
		for id:int in [p.c,p.d]:
			var inv:=s.get_bone_global_rest(id).affine_inverse()
			var pontos:=[Vector3(.048*lado,.016,-.011),Vector3(.044*lado,.016,.018)] if id==p.c else [
				Vector3(.024*lado,.013,.047),Vector3(.062*lado,.013,.073),Vector3(.091*lado,.013,.065),
				Vector3(.11*lado,.013,.046),Vector3(.09*lado,.013,.018)]
			for v:Vector3 in pontos:p.contorno.append([id,inv*v,v.y])

func _trajeto(s:Skeleton3D,p:Dictionary):
	if p.ativo:return
	var a:=s.get_bone_global_pose(p.a)
	var b:=s.get_bone_global_pose(p.b)
	var c:=s.get_bone_global_pose(p.c)
	var mao:=p.has("mao")
	var desvio:=Vector3.ZERO
	var plano:=motor.corpo.get_floor_normal()
	if plano.y<.65:plano=Vector3.UP
	var minimo:=INF
	var margem:=INF
	var externo:=-INF
	if mao and motor.patas>.02:
		# Ao recolher o braço, a rotação do cotovelo faria os dedos
		# virarem para dentro, contra os artelhos. Conservar a orientação
		# de pouso enquanto a mão passa à altura dos pés.
		var junto:=motor.patas*(1.-smoothstep(.129,.211,c.origin.y))
		var palma:=Basis(Vector3.RIGHT,-.56)*s.get_bone_global_rest(p.c).basis.orthonormalized()
		c.basis=c.basis.orthonormalized().slerp(palma,junto*.87)
		s.set_bone_global_pose(p.c,c)
	for ponto:Array in p.contorno:
		var v:Vector3=s.get_bone_global_pose(ponto[0])*ponto[1]
		var altura:=chao.distance_to(v) if chao.normal.y>.65 else (espaco.basis*v).dot(plano)
		minimo=minf(minimo,altura-ponto[2])
		margem=minf(margem,v.x*p.lado-ponto[2])
		externo=maxf(externo,v.x*p.lado+ponto[2])
	if mao:
		var abertura:=smoothstep(.0,.68,motor.patas)
		abertura=maxf(abertura,1.-smoothstep(.109,.192,c.origin.y))
		desvio.x=maxf(0.,lerpf(.093,.123,abertura)-margem)*p.lado
	elif motor.patas>.02:
		desvio.x=-minf(maxf(0.,externo-.107),maxf(0.,margem-.008))*motor.patas*p.lado
	desvio.y=maxf(0.,(.003-minimo-(espaco.basis*desvio).dot(plano))/plano.y)
	var guiar:bool=mao and motor.patas>.55 and c.origin.y<.195 and b.origin.x*p.lado<.154
	if desvio.length_squared()<.00000001 and not guiar:return
	# Recalcular a dobra com a ponta livre, mantendo o comprimento
	# dos dois segmentos e a orientação da palma ou sola.
	var alvo:=c.origin+desvio
	var dir:=a.origin.direction_to(alvo)
	var l1:=a.origin.distance_to(b.origin)
	var l2:=b.origin.distance_to(c.origin)
	var d:=clampf(a.origin.distance_to(alvo),absf(l1-l2)+.001,l1+l2-.001)
	var u:float=(l1*l1-l2*l2+d*d)/(2.*d)
	var polo:=(b.origin-a.origin).slide(dir).normalized()
	var guia:=Vector3(.6*p.lado,0.,-1.) if mao else Vector3(.20*p.lado,0.,1.)
	if polo.length_squared()<.01:polo=guia.slide(dir).normalized()
	if motor.patas>.02:
		var preferido:=Vector3(1.25*p.lado,.04,-1.) if mao else Vector3(.02*p.lado,0.,1.)
		polo=polo.slerp(preferido.slide(dir).normalized(),motor.patas*(.71 if mao else .50)).normalized()
	var raio:=sqrt(maxf(0.,l1*l1-u*u))
	var meio:=a.origin+dir*u
	if mao and motor.patas>.55 and raio>.001:
		# O cotovelo descreve uma circunferência no plano normal ao
		# braço. Limitar o arco interno enquanto passa junto do joelho.
		var fora:=Vector3(p.lado,0.,0.).slide(dir)
		if fora.length()>.001:
			var minimo_x:=lerpf(.107,.155,1.-smoothstep(.143,.205,c.origin.y))
			var limite:=acos(clampf((minimo_x-meio.x*p.lado)/(raio*fora.length()),-1.,1.))
			var angulo:=fora.signed_angle_to(polo,dir)
			polo=fora.normalized().rotated(dir,clampf(angulo,-limite,limite))
	var j:=meio+polo*raio
	var falta:=(alvo-a.origin-dir*d).limit_length(.010)
	if not mao and chao.normal.y>.65:
		falta.y=maxf(falta.y,alvo.y-a.origin.y-dir.y*d)
	j+=falta*.5
	alvo=a.origin+dir*d+falta
	a.basis=Basis(Quaternion(a.origin.direction_to(b.origin),a.origin.direction_to(j)))*a.basis
	b.basis=Basis(Quaternion(b.origin.direction_to(c.origin),j.direction_to(alvo)))*b.basis
	b.origin=j
	c.origin=alvo
	s.set_bone_global_pose(p.a,a)
	s.set_bone_global_pose(p.b,b)
	s.set_bone_global_pose(p.c,c)

func _resolver(s:Skeleton3D,p:Dictionary,dt:float):
	var a:=s.get_bone_global_pose(p.a)
	var b:=s.get_bone_global_pose(p.b)
	var c:=s.get_bone_global_pose(p.c)
	var sola:=s.get_bone_global_pose(p.d)*Vector3(p.sola)
	var tornozelo:Vector3=sola+p.delta+p.giro*(c.origin-sola)+Vector3.UP*baixo
	var dir:=a.origin.direction_to(tornozelo)
	var l1:=a.origin.distance_to(b.origin)
	var l2:=b.origin.distance_to(c.origin)
	var d:=clampf(a.origin.distance_to(tornozelo),absf(l1-l2)+.001,l1+l2-.001)
	if motor.pequena and p.ativo and p.has("flexao"):
		# Ao trocar de apoio no galope, evite esticar o cotovelo de uma
		# vez. A folga é de até 4% do membro, repartida pelos segmentos.
		var flex:=acos(clampf((d*d-l1*l1-l2*l2)/(2.*l1*l2),-1.,1.))
		var desejada:=clampf(flex,p.flexao-dt*23.,p.flexao+dt*23.)
		var alcance:=sqrt(maxf(0.,l1*l1+l2*l2+2.*l1*l2*cos(desejada)))
		var folga:=.04*(l1+l2)
		d+=clampf(alcance-d,-folga,folga)
	var x:=(l1*l1-l2*l2+d*d)/(2.*d)
	var polo:=Vector3(.18*p.lado,0.,1.).slide(dir).normalized()
	if p.has("mao"):polo=Vector3(.94*p.lado,.04,-1.).slide(dir).normalized()
	var j:=a.origin+x*dir+polo*sqrt(maxf(0.,l1*l1-x*x))
	var alvo:=a.origin+dir*d
	var ajuste:=(tornozelo-alvo).limit_length(.024)
	if motor.pequena and p.ativo and not p.has("mao"):
		# Quando a anca sobe além do alcance, descarregar o pé na
		# normal da superfície antes de avançar para o próximo passo.
		var n:Vector3=(espaco.basis.inverse()*Vector3(p.n)).normalized()
		var erro:=alvo+ajuste-tornozelo
		var lateral:=erro.slide(n)
		if lateral.length()>.020:
			p.ativo=false
			ajuste+=n*maxf(0.,.016-erro.dot(n))
		else:
			ajuste-=lateral
	j+=ajuste*.5
	alvo+=ajuste
	a.basis=Basis(Quaternion(a.origin.direction_to(b.origin),a.origin.direction_to(j)))*a.basis
	b.basis=Basis(Quaternion(b.origin.direction_to(c.origin),j.direction_to(alvo)))*b.basis
	b.origin=j
	c.origin=alvo
	c.basis=Basis(p.giro)*c.basis
	s.set_bone_global_pose(p.a,a)
	s.set_bone_global_pose(p.b,b)
	s.set_bone_global_pose(p.c,c)

func _apoiar_maos(s:Skeleton3D,quina:Vector3,peso:float):
	for l in ["E","D"]:
		var sinal:=1. if l=="E" else -1.
		var ia:=s.find_bone("braco"+l)
		var ib:=s.find_bone("antebraco"+l)
		var ic:=s.find_bone("mao"+l)
		var a:=s.get_bone_global_pose(ia)
		var b:=s.get_bone_global_pose(ib)
		var c:=s.get_bone_global_pose(ic)
		var alvo:=quina+Vector3(.165*sinal,.027,-.045)
		var dir:=a.origin.direction_to(alvo)
		var l1:=a.origin.distance_to(b.origin)
		var l2:=b.origin.distance_to(c.origin)
		var d:=clampf(a.origin.distance_to(alvo),.055,l1+l2-.001)
		var x:=(l1*l1-l2*l2+d*d)/(2.*d)
		var cotovelo:=a.origin+dir*x+Vector3(sinal,-.7,-1.).slide(dir).normalized()*sqrt(maxf(0.,l1*l1-x*x))
		var rot:=Quaternion(a.origin.direction_to(b.origin),a.origin.direction_to(cotovelo))
		a.basis=Basis(Quaternion.IDENTITY.slerp(rot,peso))*a.basis
		s.set_bone_global_pose(ia,a)
		b=s.get_bone_global_pose(ib)
		c=s.get_bone_global_pose(ic)
		rot=Quaternion(b.origin.direction_to(c.origin),b.origin.direction_to(alvo))
		b.basis=Basis(Quaternion.IDENTITY.slerp(rot,peso))*b.basis
		s.set_bone_global_pose(ib,b)
		c=s.get_bone_global_pose(ic)
		c.basis=c.basis.orthonormalized().slerp(Basis(Vector3.RIGHT,-1.55)*s.get_bone_global_rest(ic).basis.orthonormalized(),peso)
		s.set_bone_global_pose(ic,c)

# O alcance parte da escápula. A palma viaja numa pista mais externa
# que a dos pés e fica presa no mundo durante a carga.
func _galopar(s:Skeleton3D,p:Dictionary):
	p.erase("angulos")
	p.voltou_do_galope=true
	var lado:float=p.lado
	var l:="E" if lado>0. else "D"
	var f:=fposmod(motor.fase+.04*lado,1.)-.5
	var janela:=motor.janela*.5
	var voo:=smoothstep(janela,.22,absf(f))
	# O pulso lidera a saída. Só abrir a mão perto da aterrissagem.
	var livre:=maxf(0.,absf(f)-janela)
	var curva:=smoothstep(0.,.105 if f>0. else .135,livre)
	var recuo:=curva*(1.-smoothstep(.30,.57,fposmod(f,1.)))
	var a:=s.get_bone_global_pose(p.a)
	var b:=s.get_bone_global_pose(p.b)
	var c:=s.get_bone_global_pose(p.c)
	var mistura:=smoothstep(0.,1.,quatro)
	var anterior:=[a,b,c]
	var avanco:=-clampf(f,-janela,janela)*motor.passada
	avanco=lerpf(avanco,-.072*sin(TAU*f)+.032,voo)
	var alvo:=Vector3(.145*lado,.019,.15+avanco)
	# O pé passa por dentro na travagem. Reservar a largura da palma
	# além da borda dos artelhos enquanto os dois dividem a mesma faixa.
	var pe:=pernas[0 if lado>0. else 1]
	var borda:=0.
	var frente:=-INF
	for ponto:Array in pe.contorno:
		var v:Vector3=s.get_bone_global_pose(ponto[0])*ponto[1]
		borda=maxf(borda,lado*v.x+ponto[2])
		frente=maxf(frente,v.z+ponto[2])
	var perto:=1.-smoothstep(.01,.12,alvo.z-frente)
	alvo.x=lado*lerpf(.145,maxf(.145,borda+.052),perto)
	# Os dedos dobrados passam junto aos artelhos na saída.
	alvo.x+=lado*.039*smoothstep(0.,.065,livre)*(1.-smoothstep(.20,.42,fposmod(f,1.)))
	if absf(f)<=janela and quatro>=1. and motor.peso_chao>.99:
		if not p.ativo:
			var ponto:=espaco*alvo
			var q:=PhysicsRayQueryParameters3D.create(ponto+Vector3.UP*.18,ponto-Vector3.UP*.22,
				motor.corpo.collision_mask,[motor.corpo.get_rid()])
			var piso:=s.get_world_3d().direct_space_state.intersect_ray(q)
			if piso and piso.normal.y>.65:
				p.n=piso.normal
				p.p=piso.position+p.n*alvo.y
				p.ativo=true
		if p.ativo:alvo=espaco.affine_inverse()*p.p
	else:
		p.ativo=false
	# Continuar no plano do apoio ao soltar a mão, mesmo quando
	# a cápsula oscila acima ou abaixo do terreno.
	if not p.ativo and chao.normal.y>.65:
		alvo.y+=(.019-chao.distance_to(alvo))/chao.normal.y
	# Dar espaço às pontas enquanto a palma gira para baixo.
	var altura:=voo*maxf(.07,a.origin.y-.117)
	var subida:=maxf(altura,.089*curva)+.019*recuo
	alvo.y+=maxf(altura,minf(subida,a.origin.y-alvo.y-.035))
	var distancia:=a.origin.distance_to(alvo)
	a.origin+=a.origin.direction_to(alvo)*maxf(0.,distancia-.14)
	a.origin.x=lado*maxf(.079,absf(a.origin.x))
	var dir:=a.origin.direction_to(alvo)
	var d:=a.origin.distance_to(alvo)
	var raio:=sqrt(maxf(.00004,.073*.073-pow(d*.5,2)))
	var j:=a.origin.lerp(alvo,.5)+Vector3.FORWARD.slide(dir).normalized()*raio
	j.y=minf(j.y,a.origin.y-.032*curva)
	j.x=a.origin.x+lado*minf(.014,.32*maxf(.001,a.origin.y-j.y))
	for par in [[p.a,p.b,a,j],[p.b,p.c,b,alvo]]:
		var t:Transform3D=par[2]
		if par[0]==p.b:t.origin=j
		var r:=s.get_bone_global_rest(par[0])
		var eixo:=r.origin.direction_to(s.get_bone_global_rest(par[1]).origin)
		t.basis=Basis(Quaternion(eixo,t.origin.direction_to(par[3])))*r.basis
		s.set_bone_global_pose(par[0],t)
	c.origin=alvo
	c.basis=Basis(Vector3.BACK,PI-.35*lado)*Basis(Vector3.RIGHT,-1.76-curva*.74-recuo*.24)*s.get_bone_global_rest(p.c).basis
	if p.ativo:c.basis=Basis(Quaternion(Vector3.UP,espaco.basis.inverse()*Vector3(p.n)))*c.basis
	elif chao.normal.y>.65:
		c.basis=Basis(Quaternion(Vector3.UP,chao.normal))*c.basis
	s.set_bone_global_pose(p.c,c)
	if mistura<1.:
		var ossos:=[p.a,p.b,p.c]
		var novos:=[s.get_bone_global_pose(p.a),s.get_bone_global_pose(p.b),c]
		for i in 3:
			var origem:Transform3D=anterior[i]
			var t:=origem.interpolate_with(novos[i],mistura)
			if i==2 and motor.peso_chao>.99:
				t.origin.y=maxf(t.origin.y,lerpf(.105,.019,mistura))
				t.origin.x=lado*maxf(t.origin.x*lado,lerpf(.10,absf(alvo.x),mistura))
			s.set_bone_global_pose(ossos[i],t)
	for nome in ["dedos","indicador1","indicador2","medio1","medio2","anelar1","anelar2","minimo1","minimo2","polegar1","polegar2"]:
		var id:=s.find_bone(nome+l)
		# A segunda falange tem o eixo local invertido.
		var giro:=-.62 if nome=="dedos" else (-.78 if nome.ends_with("1") else .72)
		if nome.begins_with("polegar"):giro*=.45
		var rot:=Quaternion(Vector3.RIGHT,giro*curva)*s.get_bone_rest(id).basis.get_rotation_quaternion()
		s.set_bone_pose_rotation(id,s.get_bone_pose_rotation(id).slerp(rot,mistura))

# A troca de solucionador não deve trocar o referencial do pulso
# num quadro. Guardar o resultado final, inclusive no último passo bípede.
func _transicao(s:Skeleton3D,p:Dictionary,dt:float):
	var ossos:=[p.a,p.b,p.c]
	var nova:=[]
	for id:int in ossos:nova.append(s.get_bone_global_pose(id))
	var anterior:Array=p.get("exibida",[])
	var mudando:bool=(quatro>0. and quatro<1.) or p.get("peso",quatro)!=quatro
	if (mudando or p.get("seguindo",false)) and not anterior.is_empty():
		p.seguindo=false
		for i in 3:
			var de:Transform3D=anterior[i]
			var ate:Transform3D=nova[i]
			var q:=de.basis.get_rotation_quaternion()
			var r:=ate.basis.get_rotation_quaternion()
			var fracao:=minf(1.,dt*24./maxf(.001,q.angle_to(r)))
			ate.basis=Basis(q.slerp(r,fracao))
			ate.origin=de.origin.move_toward(ate.origin,dt*(5.8 if i>0 else 2.8))
			if fracao<1. or not ate.origin.is_equal_approx(nova[i].origin):
				p.seguindo=true
				if i==2:p.ativo=false
			nova[i]=ate
			s.set_bone_global_pose(ossos[i],ate)
		# A rotação filtrada varre outro arco. Testar as pontas já
		# transformadas, com folga sobre o joelho no mesmo lado.
		if not p.ativo and (mudando or p.seguindo or p.get("folga",0.)>0.):
			var lado:float=p.lado
			var pe:=pernas[0 if lado>0. else 1]
			var joelho:=s.get_bone_global_pose(pe.b).origin
			var fora:=0.
			var altura:=0.
			var borda:=0.
			var tornozelo:=s.get_bone_global_pose(pe.c).origin
			for ponto:Array in pe.contorno:
				var v:Vector3=s.get_bone_global_pose(ponto[0])*ponto[1]
				borda=maxf(borda,v.x*lado+ponto[2])
			for ponto:Array in p.contorno:
				var v:Vector3=s.get_bone_global_pose(ponto[0])*ponto[1]
				var junto:=1.-smoothstep(.068,.135,absf(v.z-joelho.z))
				junto*=1.-smoothstep(.045,.11,v.y-joelho.y)
				fora=maxf(fora,(joelho.x*lado+.064+ponto[2]-v.x*lado)*junto)
				var perto:=1.-smoothstep(.10,.16,absf(v.z-tornozelo.z))
				perto*=1.-smoothstep(.065,.13,absf(v.y-tornozelo.y))
				fora=maxf(fora,(borda+.016+ponto[2]-v.x*lado)*perto)
				if chao.normal.y>.65:altura=maxf(altura,(ponto[2]-chao.distance_to(v))/chao.normal.y)
			var mao:Transform3D=nova[2]
			var margem:=maxf(fora,p.get("folga",0.)-dt*1.6)
			if not mudando and not p.seguindo and motor.ativo:margem=maxf(0.,p.get("folga",0.)-dt*1.6)
			p.folga=margem
			if margem>0. or altura>0.:
				mao.origin+=Vector3(lado*margem,altura,0.)
				nova[2]=mao
				s.set_bone_global_pose(p.c,mao)
				if margem>0.:p.seguindo=true
		else:p.folga=0.
	p.exibida=nova
	p.peso=quatro
