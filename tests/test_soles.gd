extends "res://tests/test_commands.gd"
# As posições saem de vértices da bota após a mistura, sem mexer no modelo.
var s: Skeleton3D
var pontos := []
var alturas: Array[float] = []
var mundo: Array[Vector3] = []
var carimbo := -1
var raiz := Vector3.ZERO
var tempo := 0.0
var contato := [[],[],[],[],[],[]]
var apoios := [0,0,0,0,0,0]
var longitudinal := [0.,0.,0.,0.,0.,0.]
var horizontal := [0.,0.,0.,0.,0.,0.]

func localizar() -> void:
	s = m.corpo.esqueleto
	for lado: String in ["D","E"]:
		var pe := s.get_bone_global_rest(OssosBussola.id(s,"pe"+lado)).origin
		var bico := s.get_bone_global_rest(OssosBussola.id(s,"bico"+lado)).origin
		print("REPOUSO ",lado," ",pe," ",bico)
		var frente := (bico-pe).slide(Vector3.UP).normalized()
		for ref: Vector3 in [pe-.045*frente, bico, bico+.04*frente]:
			ref.y = 0.
			var melhor := INF
			var ponto := []
			var vert := Vector3.ZERO
			for obj: MeshInstance3D in m.corpo.find_children("*","MeshInstance3D",true,false):
				if not obj.skin: continue
				for f in obj.mesh.get_surface_count():
					var dados := obj.mesh.surface_get_arrays(f)
					if not dados[Mesh.ARRAY_BONES] is PackedInt32Array: continue
					var vs: PackedVector3Array = dados[0]
					var n := int(dados[Mesh.ARRAY_BONES].size()/vs.size())
					for i in vs.size():
						var d := vs[i].distance_to(ref)
						if d >= melhor: continue
						melhor = d
						vert = vs[i]
						ponto = []
						for j in n:
							var w: float = dados[Mesh.ARRAY_WEIGHTS][i*n+j]
							if w <= 0.: continue
							var ix: int = dados[Mesh.ARRAY_BONES][i*n+j]
							var osso := s.find_bone(obj.skin.get_bind_name(ix))
							if osso < 0: osso = obj.skin.get_bind_bone(ix)
							ponto.append([osso,obj.skin.get_bind_pose(ix)*vert,w])
			print("VERTICE ",lado," ",vert," ",ponto)
			ver(not ponto.is_empty() and melhor < .04,"encontrou sola "+lado)
			pontos.append(ponto)
			alturas.append(vert.y)
			mundo.append(Vector3.ZERO)
	s.skeleton_updated.connect(amostrar)

func amostrar() -> void:
	for i in pontos.size():
		var p := Vector3.ZERO
		for c: Array in pontos[i]:
			p += (s.get_bone_global_pose(c[0])*c[1])*c[2]
		mundo[i] = s.to_global(p)
	raiz = m.position
	tempo = a.reprodutor.current_animation_position
	carimbo = Engine.get_physics_frames()

func acompanhar() -> void:
	# O calcanhar curvo mede 6,70 mm (D) e 6,91 mm (E) na malha em repouso.
	for i in mundo.size():
		var v := mundo[i]
		var altura := alturas[i] if i%3==0 else (.004 if i%3==2 else .002)
		if v.y > altura:
			contato[i].clear()
			continue
		var p := Vector2(v.x,v.z)
		if contato[i].size() == 4: apoios[i] += 1
		for q: Vector2 in contato[i]:
			longitudinal[i] = maxf(longitudinal[i],absf(p.x-q.x))
			horizontal[i] = maxf(horizontal[i],p.distance_to(q))
		contato[i].append(p)

func conferir(nome: String) -> void:
	for i in mundo.size():
		var parte: String = ["calcanhar D","sola D","ponta D","calcanhar E","sola E","ponta E"][i]
		print("%s %s apoios %d deriva longitudinal %.2f mm horizontal %.2f mm"%[nome,parte,apoios[i],1000*longitudinal[i],1000*horizontal[i]])
		ver(apoios[i] > 0 and longitudinal[i] <= .010,nome+" avanço em apoio "+parte)
		# O calcanhar gira ao redor do antepé. Medir também o desvio lateral
		# do pivô de apoio, no mesmo ponto usado para a passada em pé.
		if i%3==1: ver(horizontal[i] <= .010,nome+" pivô "+parte)
		contato[i].clear()
		apoios[i] = 0
		longitudinal[i] = 0.
		horizontal[i] = 0.

func analogico() -> void:
	controle = true
	await preparar(-6.,2.)
	comando("agachar",true)
	await quadros(13)
	for k in 280:
		if k%70==0:
			eixo(JOY_AXIS_LEFT_X,.62 if k%140==0 else .85)
			Input.flush_buffered_events()
		await physics_frame
		if k>=10: acompanhar()
	comando("andar",false)
	comando("agachar",false)
	conferir("ANALÓGICO")
	await quadros(10)

func executar() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty() and "/" in args[0]: pasta = args[0]
	montar()
	await quadros(6)
	await preparar(-1.6,0.)
	localizar()
	comando("andar",true)
	await quadros(30)
	comando("andar",false)
	await quadros(8)
	comando("agachar",true)
	await quadros(13)
	if pasta:
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.keep_aspect = Camera3D.KEEP_WIDTH
		camera.size = 1.86
		camera.position = Vector3(0,.965,5.)
		camera.look_at(Vector3(0,.545,0))
		camera.reset_physics_interpolation()
		for i in range(-9,10):
			caixa(Vector3(.1*i,-.028,.45),Vector3(.003,.060,.08),Color("17505e"))
	comando("andar",true)
	var ultimo := -1
	for k in 160:
		if k == 58: comando("agachar",false)
		if k == 66 or k == 68: comando("saltar",k == 66)
		if k == 77 or k == 79: comando("rolar",k == 77)
		if pasta and k in [52,55,58,61,64,67,70,73,75,77,80,84,89,94]: foto = "perfil-%02d"%k
		await physics_frame
		if k >= 8 and k <= 130:
			print("SOLA ",k," ",carimbo," ",tempo," ",raiz," ",mundo)
			acompanhar()
			ver(carimbo > ultimo,"amostra nova "+str(k))
			ultimo = carimbo
	comando("andar",false)
	ver(m.position.x>1.25,"passou")
	conferir("VÃO")
	if not pasta: await analogico()
	cena.queue_free()
	await process_frame
	print("TESTES SOLAS ",contas,", falhas ",falhas)
	quit(1 if falhas else 0)
