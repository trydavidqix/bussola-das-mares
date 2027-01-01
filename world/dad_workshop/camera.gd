extends RefCounted
## A câmera de passeio mantém o norte mesmo encostada à parede do cais.
var sala:Node3D
var orbita := preload("res://player/manual_orbit.gd").new()
var cam:Camera3D
var mira:=Vector3.ZERO
var obstrucao:=0.
var ressalto:=0.
var faixa:=PhysicsShapeQueryParameters3D.new()
var perto:=0.
var origem_foco:=Vector3.ZERO
var foco:=Vector3.ZERO

func montar(s:Node3D) -> void:
	sala=s
	cam=s.camera
	cam.add_child(orbita)
	var margem:=SphereShape3D.new()
	margem.radius=.06
	faixa.shape=margem
	faixa.collision_mask=1

func apontar(onde:Vector3,mesa:bool,p:Vector3) -> void:
	foco=onde+Vector3.UP*.096
	# Vem pelo lado livre. O ombro do menino nunca fica entre o achado e a lente.
	var sinal:float=-1. if p.x>onde.x else 1.
	if mesa:
		origem_foco=onde+Vector3(.933*sinal,1.169,1.411)
	else:
		origem_foco=onde+Vector3(.929*sinal,1.407,.417)

func seguir(b:Jogador,dt:float,aproxima:bool) -> void:
	if aproxima: orbita.zerar()
	elif perto<=0. and orbita.atualizar(b,dt,3.7):
		CameraOrbital.abrir_folhas(cam,b)
		return
	var p:=sala.to_local(b.global_position)
	var distancia:=clampf(3.282-p.z,.074,3.713)
	var alto:=1.-smoothstep(.31,3.2,distancia)
	var lado:=smoothstep(.23,1.35,distancia)
	var olho:=Vector3(clampf(p.x*(1.-.138*lado),-4.23,4.23),1.936+.894*alto+p.y*.47,p.z+distancia)
	var alvo:=Vector3(p.x*.988,1.026+p.y*.626,p.z-.518*lado)
	if dt<=0.:
		perto=0.
		obstrucao=0.
		ressalto=0.
	# O enquadramento responde ao mobiliário e se abre de novo devagar.
	var rosto:=b.global_position+Vector3.UP*.962
	var raio:=PhysicsRayQueryParameters3D.create(rosto,sala.to_global(olho),1,[b.get_rid()])
	var hit:=sala.get_world_3d().direct_space_state.intersect_ray(raio)
	var limite:=0.
	if not hit.is_empty():
		limite=1.-clampf((rosto.distance_to(hit.position)-.415)/rosto.distance_to(raio.to),.06,1.)
	# Uma quina pode cobrir parte do rosto sem chegar ao raio central.
	# Nessa passagem rasante basta levantar a lente, sem puxá-la para perto.
	var desvio:=0.
	if hit.is_empty():
		faixa.transform=Transform3D(Basis.IDENTITY,rosto)
		faixa.motion=raio.to-rosto
		faixa.exclude=raio.exclude
		var curso:=sala.get_world_3d().direct_space_state.cast_motion(faixa)
		if curso[0]<1.:
			desvio=minf(.9,.12/maxf(curso[0],.1))
	ressalto=maxf(desvio,move_toward(ressalto,0.,dt*1.6))
	obstrucao=maxf(limite,move_toward(obstrucao,0.,dt*1.04))
	olho.y=minf(2.893,olho.y+maxf(ressalto,obstrucao*2.7))
	olho.z-=distancia*obstrucao*.945
	olho.x=lerpf(olho.x,p.x,obstrucao)
	perto=move_toward(perto,1. if aproxima else 0.,dt*.891)
	var peso:=smoothstep(0.,1.,perto)
	var k:=1. if dt<=0 else 1.-exp(-dt*17.)
	cam.position=cam.position.lerp(olho.lerp(origem_foco,peso),k)
	mira=mira.lerp(alvo.lerp(foco,peso),k)
	cam.fov=lerpf(61.,39.,peso)
	if perto<=0.:
		cam.position.z=clampf(cam.position.z,p.z+.033,3.317)
		mira.z=minf(mira.z,cam.position.z-.074)
	cam.look_at(sala.to_global(mira))
	if perto<=0.: CameraOrbital.abrir_folhas(cam,b)
	else: RenderingServer.global_shader_parameter_set(&"foco_lente",Vector4.ZERO)
	if dt<=0.: cam.reset_physics_interpolation()
