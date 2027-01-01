extends SkeletonModifier3D
## Contato medido depois da mistura do AnimationPlayer. Um apoio guarda o ponto
## do solo, a direção do calçado e o plano da superfície até o fim da carga.
const CICLOS := {
	"agachado_andar":Vector3(.04,.54,.40),
	"andar":Vector3(.10,.60,.38), "levar":Vector3(.10,.60,.38),
	"trotar":Vector3(.04,.54,.14), "correr":Vector3(.05,.60,.13)
}
var motor: Node
var pernas: Array[Dictionary] = []
const Lajes=preload("res://characters/slabs.gd")
var quadril: int
var anterior := ""
var lugar := Vector3.INF
var recuo := 0.
var freio := -1.
var arranque := -1.
var andando := false
var alcance := .493
var pouso:Animation
var tronco:Dictionary={}
var pose_anterior: Array[Quaternion] = []
var superiores:Dictionary={}
var altura_anterior := 0.
var passagem := 0.
var aterrando := -1.
var tempo_pouso := 0.

func ligar(a: Node) -> void:
	motor=a
	var s:=get_skeleton()
	quadril=OssosBussola.id(s,"quadril")
	if motor.reprodutor.has_animation("pousar"):
		pouso=motor.reprodutor.get_animation("pousar")
		var coluna:=OssosBussola.id(s,"coluna")
		for i in pouso.get_track_count():
			if pouso.track_get_type(i)!=Animation.TYPE_ROTATION_3D:continue
			var caminho:=pouso.track_get_path(i)
			if not caminho.get_subname_count():continue
			var osso:=s.find_bone(caminho.get_subname(0))
			var pai:=osso
			while pai>=0 and pai!=coluna:pai=s.get_bone_parent(pai)
			if pai==coluna:
				tronco[i]=osso
				superiores[osso]=true
	# Os moradores têm pernas mais longas que as do jogador.
	var anca:=s.get_bone_global_rest(OssosBussola.id(s,"coxaE")).origin
	var joelho:=s.get_bone_global_rest(OssosBussola.id(s,"canelaE")).origin
	var tornozelo:=s.get_bone_global_rest(OssosBussola.id(s,"peE")).origin
	alcance=anca.distance_to(joelho)+joelho.distance_to(tornozelo)-.002
	if not motor.personagem is Morador:alcance=minf(.493,alcance)
	for l in ["E","D"]:
		var ponta:=OssosBussola.id(s,"bico"+l)
		var r:=s.get_bone_global_rest(ponta)
		var pe:=OssosBussola.id(s,"pe"+l)
		var base:=s.get_bone_global_rest(pe)
		var piso:=r.origin-Vector3.UP*r.origin.y
		pernas.append({a=OssosBussola.id(s,"coxa"+l),b=OssosBussola.id(s,"canela"+l),
			c=pe,d=ponta,sola=r.affine_inverse()*piso,offset=base.affine_inverse()*piso,
			repo=base.basis.orthonormalized(),ativo=false,primeiro=false,guardado=false,p=Vector3.ZERO,n=Vector3.UP,
			centro=Vector3(piso.x,0.,piso.z-base.origin.z),
			base=Basis.IDENTITY,lado=1. if l=="E" else -1.})

func _solo(p:Vector3) -> Dictionary:
	var ator:CharacterBody3D=motor.personagem
	var ray:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*.27,p-Vector3.UP*.45,ator.collision_mask,[ator.get_rid()])
	var hit:=ator.get_world_3d().direct_space_state.intersect_ray(ray)
	if hit and hit.normal.y>.65:
		if hit.collider.has_meta("escadaria") and hit.normal.y>.85 and hit.normal.y<.95:
			var faixa:Rect2=hit.collider.get_meta("escadaria")
			if faixa.has_point(Vector2(p.x,p.z)):
				# A laje de 418 mm avança 16,7 mm sobre o espelho anterior.
				hit.position.y=1.6225+.18*minf(26.,ceilf((.0167-p.z)*2.6))
				hit.normal=Vector3.UP
				hit.laje=true
		return hit
	return {"position":Vector3(p.x,ator.global_position.y,p.z),"normal":Vector3.UP}

func _process_modification_with_delta(dt:float) -> void:
	if not is_instance_valid(motor) or dt<=0.:return
	var s:=get_skeleton()
	var nome:String=motor.reprodutor.current_animation
	var jogador:=motor.personagem is Jogador
	if jogador:
		if lugar.distance_to(motor.personagem.global_position)>.42:
			pose_anterior.clear()
			passagem=0.
			aterrando=-1.
		elif nome!=anterior:
			passagem=.26
			if anterior=="cair" and CICLOS.has(nome):aterrando=0.
			elif not CICLOS.has(nome):aterrando=-1.
	_apoiar(s,dt)
	if jogador:
		_interpolar(s,nome,dt)

func _apoiar(s:Skeleton3D,dt:float) -> void:
	var ap:AnimationPlayer=motor.reprodutor
	var nome:=ap.current_animation
	var corpo:CharacterBody3D=motor.personagem
	var espaco:=s.global_transform
	var lance:=Lajes.em_lance(corpo)
	var longe:=lugar.distance_to(corpo.global_position)>.42
	var agachado:=nome=="agachado"
	var parar:bool=agachado or (corpo is Jogador and corpo.get_meta(&"freia",false)==true and nome in ["correr","trotar","andar","parado"])
	if longe or not parar:
		freio=-1.
	elif andando and freio<0. and corpo.velocidade_plana<3.9:
		freio=0.
		if pernas[0].has("ultimo") and pernas[1].has("ultimo"):
			pernas[0].frente=espaco.basis.z.dot(pernas[0].referencia-pernas[1].referencia)>0.
			pernas[1].frente=not pernas[0].frente
	if freio>=0.: freio+=dt
	andando=nome in ["correr","trotar","andar","agachado_andar"]
	# O clipe parado e a primeira passada têm bases diferentes. Partir dos
	# tornozelos já resolvidos no mundo, mesmo se andar virar trote na mistura.
	if longe or parar or not CICLOS.has(nome):
		arranque=-1.
	elif anterior=="parado" and pernas[0].has("ultimo") and pernas[1].has("ultimo"):
		arranque=0.
		for p in pernas:
			p.primeiro=corpo is Jogador
			p.saida=p.ultimo
			p.orientacao=p.ultima_rot
	elif arranque>=0.:
		arranque+=dt
		if arranque>=.15:arranque=-1.
	if nome!=anterior or longe:
		# A troca de ritmo não é um novo contato. Só escolher outro
		# ponto quando a bota sair do chão ou terminar o ciclo.
		if longe or not (CICLOS.has(nome) and CICLOS.has(anterior)):
			for p in pernas:
				p.ativo=false
				p.guardado=false
			recuo=0.
		anterior=nome
	lugar=corpo.global_position
	# No salto parado o pé direito recebe o peso no mesmo ponto onde
	# ficará em repouso. A esquerda ainda vem do alto.
	var pousando:=corpo is Jogador and nome=="pousar"
	if pousando or agachado:
		nome="parado"
	elif nome!="parado" or longe or tempo_pouso>=.26:
		tempo_pouso=0.
	if not CICLOS.has(nome) and nome!="parado":return
	if not pousando and motor.impacto_ual>0. and pouso:
		var t:float=1.-motor.impacto_ual/.23
		var carga:=smoothstep(0.,.20,t)*(1.-smoothstep(.35,1.,t))
		for i:int in tronco:
			var o:int=tronco[i]
			var r:=pouso.rotation_track_interpolate(i,t*pouso.length*.49)
			s.set_bone_pose_rotation(o,s.get_bone_pose_rotation(o).slerp(r,carga*.85))
		var pelve:=s.get_bone_global_pose(quadril)
		pelve.origin.y-=carga*.071
		s.set_bone_global_pose(quadril,pelve)
	var inc:Vector3=motor.antecipacao_ual
	if inc.length_squared()>.000001:
		var col:=OssosBussola.id(s,"coluna")
		var topo:=s.get_bone_global_pose(col)
		topo.basis=Basis.from_euler(inc)*topo.basis
		s.set_bone_global_pose(col,topo)
	var fase:=ap.current_animation_position/maxf(.001,ap.current_animation_length)
	var baixo:=nome=="agachado_andar"
	if baixo:
		# O jogador varia o relógio do clipe. O apoio segue a distância.
		var curva:=Jogador.PASSADA_BAIXA
		var u:=fase*(curva.size()-1)
		var i:=mini(int(u),curva.size()-2)
		fase=lerpf(curva[i],curva[i+1],u-i)/curva[-1]
	var contato:=aterrando
	if aterrando>=0.:
		# A perna de apoio recebe o peso antes de voltar à altura do ciclo.
		var q:=s.get_bone_global_pose(quadril)
		var altura:=lerpf(.563,.495,smoothstep(0.,.052,aterrando))
		q.origin.y=lerpf(altura,q.origin.y,smoothstep(.052,.145,aterrando))
		s.set_bone_global_pose(quadril,q)
		aterrando+=dt
		if aterrando>=.145:aterrando=-1.
	# Com os dois pés no chão a pelve precisa desacelerar antes do IK.
	# Continuar a subida mesmo se o clipe já voltou ao repouso.
	if pousando or tempo_pouso>0.:
		var q:=s.get_bone_global_pose(quadril)
		var altura:=lerpf(.563,.435,smoothstep(0.,.10,tempo_pouso))
		q.origin.y=lerpf(altura,q.origin.y,smoothstep(.10,.26,tempo_pouso))
		s.set_bone_global_pose(quadril,q)
		tempo_pouso+=dt
	var janela:Vector3=CICLOS.get(nome,Vector3(0,0,1.))
	var descer:=0.
	var inv:=espaco.affine_inverse()
	for k in 2:
		var p:=pernas[k]
		var t:=fposmod(fase-janela[k]+.26,1.)-.26 if nome!="parado" else 0.
		# A direita vem estendida da queda. Receber o impacto sob o corpo
		# sem adiantar o relógio do ciclo que começa com a esquerda.
		var fase_passo:=t
		if contato>=0. and k==1 and contato<.09:
			t=janela.z*.5
		var trava:=t>=-.00001 and t<=janela.z+.00001
		var bico:Transform3D=s.get_bone_global_pose(p.d)
		var ponto:Vector3=espaco*(bico*p.sola)
		# Fazer o último passo pelo ar, até a posição de repouso. A mistura
		# entre duas passadas tem as botas afastadas e não define a parada.
		var fechar:=freio>=0. and freio<.31 and p.has("ultimo")
		var centro:Vector3=p.centro if corpo is Morador else Vector3(.078*p.lado,0.,.061)
		var neutro:Vector3=espaco*(centro+Vector3.BACK*.013*p.lado)
		var frac:=1.
		if agachado:
			neutro=espaco*Vector3(.16*p.lado,0.,.061+.16*p.lado)
		if fechar:
			if freio<=dt:
				p.partida=p.ultimo
				p.rotacao=p.ultima_rot
			frac=clampf(freio/(.115 if p.frente else .205),0.,1.)
			if not agachado:neutro=espaco*Vector3(.078*p.lado,0.,.115 if p.frente else .006)
			trava=frac>=1.
		var gravar:bool=trava and not p.ativo
		if nome=="parado" and p.ativo and (neutro-p.p).slide(Vector3.UP).length()>.105:gravar=true
		var inicio:=smoothstep(-.10 if baixo else -.06,0.,t)
		var fim:=1.-smoothstep(janela.z,janela.z+(.10 if baixo else .067),t)
		var peso:=1. if fechar else inicio*fim
		if contato>=0. and not fechar:
			if k==0:
				peso*=smoothstep(0.,.052,contato)
				trava=trava and peso>=1.
			elif contato<.09:
				peso=1.-smoothstep(.052,.09,contato)
				trava=contato<=.052
		if pousando and k==0:
			peso=smoothstep(0.,.068,tempo_pouso-dt)
			trava=peso>=1.
		if peso<.0001:p.guardado=false
		var busca:=ponto
		if fechar or nome=="parado":
			busca=neutro
		elif peso>0. and (gravar or not p.guardado or corpo is Morador):
			var pos:=inv*ponto
			var passada:float=Jogador.PASSADA_BAIXA[-1] if baixo else motor.passo_de(nome)
			pos.z=(.105 if baixo else centro.z)+(.5*janela.z-t)*passada
			pos.x=.16*p.lado if baixo else centro.x
			busca=espaco*pos
			# Ao virar, o morador muda de rumo antes de terminar o giro.
			# Ceder só o excesso para o pé de apoio não cruzar a outra perna.
			if corpo is Morador and p.guardado and not gravar:
				var desvio:Vector3=(p.p-busca).slide(Vector3.UP)
				if desvio.length()>.04:
					busca+=desvio.limit_length(.04)
					gravar=true
		if gravar or not p.guardado:
			var hit:=_solo(busca)
			if gravar:
				# Se a ponta ou o calcanhar cruza a aresta, assentar na superfície mais alta.
				for z in [.054,-.157]:
					var borda:=_solo(busca+espaco.basis.z*z)
					var salto:Vector3=borda.position-hit.position
					if salto.dot(hit.normal)>.024:
						if borda.has("laje") or hit.has("laje"):
							hit.position.y=borda.position.y
						else:hit=borda
				p.guardado=true
			p.p=hit.position
			p.n=hit.normal
			p.base=Basis(Quaternion(Vector3.UP,p.n))*espaco.basis.orthonormalized()*p.repo
		p.ativo=trava
		var pe:=s.get_bone_global_pose(p.c)
		var alvo:Vector3=inv*(p.p-p.base*p.offset)
		var base:Basis=(inv.basis*p.base).orthonormalized()
		# A sola tem 21 cm. Verificar também o calcanhar e a ponta na borda do degrau.
		var local:=pe.origin.lerp(alvo,peso)
		var rot:=pe.basis.orthonormalized().slerp(base,peso)
		if fechar and frac<1.:
			var arco:=smoothstep(0.,1.,frac)
			local=inv*(p.partida.lerp(espaco*local,arco)+Vector3.UP*(.039*sin(PI*frac)))
			rot=(inv.basis*p.rotacao).orthonormalized().slerp(rot,arco)
		# O ciclo começa no pé esquerdo. O direito sustenta o corpo até a
		# transferência de peso, sem voltar à posição de repouso do clipe.
		if arranque>=0.:
			var atraso:=0. if k==0 else .050
			var passo:=clampf((arranque-atraso)/(.078 if k==0 else .100),0.,1.)
			if passo<1.:
				var mistura:=smoothstep(0.,1.,passo)
				local=inv*(p.saida.lerp(espaco*local,mistura)+Vector3.UP*(.023*sin(PI*passo)))
				rot=(inv.basis*p.orientacao).orthonormalized().slerp(rot,mistura)
				peso=lerpf(1.,peso,mistura)
				trava=passo==0.
				p.ativo=trava
		# Ao descarregar a primeira passada, abrir espaço para o balanço
		# antes que a mistura com o clipe arraste a sola pelo piso.
		if passagem<=0. or not CICLOS.has(nome) or parar or longe or (arranque<0. and peso<.0001):
			p.primeiro=false
		var soltando:bool=p.primeiro and not trava and fim<1. and fim>0. and p.guardado
		# Dar folga ao calcanhar na chegada e à ponta na saída do apoio.
		if corpo is Jogador and CICLOS.has(nome) and not fechar and not trava and contato<0.:
			local.y+=.018*sin(PI*inicio*fim)
		var levantar:=0.
		var escada:=false
		for xz in [Vector2(0.,-.08),Vector2(0.,.133),Vector2(.052,.032),Vector2(-.052,.032)]:
			var amostra:Vector3=espaco*(local+rot*(p.repo.inverse()*Vector3(xz.x,-.086,xz.y)))
			var apoio:=_solo(amostra)
			escada=escada or apoio.has("laje")
			var piso:Vector3=apoio.position
			levantar=maxf(levantar,piso.y-amostra.y)
		if lance:
			var bota:=espaco*Transform3D(rot,local)*s.get_bone_global_rest(p.c).affine_inverse()
			levantar=maxf(levantar,Lajes.apoio_bota(bota,p.lado))
			peso=1.
		if levantar>(0. if soltando else .001) and (not trava or escada or lance):
			local+=inv.basis*Vector3.UP*(levantar if lance else minf(levantar,.22))
		p.ultimo=espaco*local
		# O freio escolhe a frente pelo ciclo original. O pé que recebe
		# o impacto pode ser o outro, sem inverter o repouso seguinte.
		p.referencia=p.ultimo
		if contato>=0. and not fechar:
			var carga:=smoothstep(-.06,0.,fase_passo)*(1.-smoothstep(janela.z,janela.z+.067,fase_passo))
			var firma:=fase_passo>=-.00001 and fase_passo<=janela.z+.00001
			if contato==0. or carga<.0001 or (firma and not p.get("firmou",false)):
				p.erase("ancora")
			var alvo_ciclo:Vector3=espaco*pe.origin
			if carga>0.:
				if p.has("ancora"):
					alvo_ciclo=p.ancora
				else:
					var apoio:=Vector3(.078*p.lado,0.,.061+(.5*janela.z-fase_passo)*motor.passo_de(nome))
					alvo_ciclo=espaco*(apoio-p.repo*p.offset)
					if firma:p.ancora=alvo_ciclo
			p.referencia=(espaco*pe.origin).lerp(alvo_ciclo,carga)
			p.firmou=firma
		p.ultima_rot=espaco.basis*rot
		p.alvo=local
		p.rot=rot
		p.peso=peso
		p.mover=peso>.0001 or levantar>.001
		if p.mover:
			var raiz:=s.get_bone_global_pose(p.a).origin
			var plano:=Vector2(raiz.x-local.x,raiz.z-local.z)
			descer=maxf(descer,raiz.y-local.y-sqrt(maxf(.001,alcance*alcance-plano.length_squared())))
	recuo=maxf(minf(descer,.19),move_toward(recuo,0.,dt*1.1))
	if recuo>.00001:
		var q:=s.get_bone_global_pose(quadril)
		q.origin.y-=recuo
		s.set_bone_global_pose(quadril,q)
	for p in pernas:
		if p.mover or recuo>.00001:_resolver(s,p)

# O relógio do AnimationPlayer muda com o ritmo. Interpolar a pose já
# resolvida em tempo real inclui as trocas de apoio e os clipes interrompidos.
func _interpolar(s:Skeleton3D,nome:String,dt:float) -> void:
	var aplicar:=passagem>0. and not pose_anterior.is_empty()
	if pose_anterior.is_empty():pose_anterior.resize(s.get_bone_count())
	var limite:=deg_to_rad(minf(44.,18.+dt*810.))
	for i in pose_anterior.size():
		var atual:=s.get_bone_pose_rotation(i)
		if aplicar:
			var de:=pose_anterior[i]
			var angulo:=de.angle_to(atual)
			var maximo:=minf(limite,dt*15.0) if superiores.has(i) else limite
			if angulo>maximo:
				atual=de.slerp(atual,maximo/angulo)
				s.set_bone_pose_rotation(i,atual)
		pose_anterior[i]=atual
	var q:=s.get_bone_global_pose(quadril)
	if aplicar:
		q.origin.y=move_toward(altura_anterior,q.origin.y,dt*3.)
		s.set_bone_global_pose(quadril,q)
		# A interpolação não pode levar o contato junto com o quadril.
		var ajuste:=Vector3.ZERO
		var contatos:=0
		for p in pernas:
			var sola:Vector3=s.global_transform*(s.get_bone_global_pose(p.d)*p.sola)
			var delta:Vector3
			if (CICLOS.has(nome) or nome in ["parado","agachado","pousar"]) and p.ativo:
				delta=p.ultimo+p.ultima_rot*p.offset-sola
			else:continue
			ajuste+=delta
			contatos+=1
		if contatos>0 and ajuste.length_squared()>.00000001:
			q.origin+=s.global_transform.basis.inverse()*(ajuste/contatos).limit_length(.12)
			s.set_bone_global_pose(quadril,q)
		passagem=maxf(0.,passagem-dt)
	altura_anterior=q.origin.y

func _resolver(s:Skeleton3D,p:Dictionary) -> void:
	var a:=s.get_bone_global_pose(p.a)
	var b:=s.get_bone_global_pose(p.b)
	var c:=s.get_bone_global_pose(p.c)
	var alvo:Vector3=p.alvo
	var eixo:=a.origin.direction_to(alvo)
	var u:=a.origin.distance_to(b.origin)
	var v:=b.origin.distance_to(c.origin)
	var d:=clampf(a.origin.distance_to(alvo),absf(u-v)+.0001,u+v-.0001)
	var h:float=(u*u+d*d-v*v)/(2.*d)
	var lado:=Vector3(.075*p.lado,0,1).slide(eixo).normalized()
	if anterior=="agachado_andar" and p.peso<1.:
		# O joelho acompanha a direção do clipe ao entrar e sair do IK.
		var guia:=(b.origin-a.origin).slide(eixo)
		if guia.length_squared()>.00001:
			lado=guia.normalized().slerp(lado,p.peso)
	var joelho:=a.origin+eixo*h+lado*sqrt(maxf(0.,u*u-h*h))
	alvo=a.origin+eixo*d
	a.basis=Basis(Quaternion(a.origin.direction_to(b.origin),a.origin.direction_to(joelho)))*a.basis
	b.basis=Basis(Quaternion(b.origin.direction_to(c.origin),joelho.direction_to(alvo)))*b.basis
	b.origin=joelho
	c.origin=alvo
	c.basis=p.rot
	s.set_bone_global_pose(p.a,a)
	s.set_bone_global_pose(p.b,b)
	s.set_bone_global_pose(p.c,c)
	var r:=s.get_bone_rest(p.d).basis.get_rotation_quaternion()
	s.set_bone_pose_rotation(p.d,s.get_bone_pose_rotation(p.d).slerp(r,p.peso))
