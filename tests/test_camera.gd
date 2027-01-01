extends SceneTree
## --fixed-fps 30|60|144 --script res://tests/test_camera.gd -- medir pasta fps
## varrer pasta fps 200 usa entradas reais. Outros modos: medir-curva, medir, foto e foto-mar. Física do jogo a 60 Hz.
var modo := "medir"
var pasta := ""
var fps := 60
var erros := 0
var j: Jogador
var orb: CameraOrbital
var vista: Camera3D
var cena: Node3D
var ponto := ""
var anterior := Vector3.ZERO
var salto := 0.0
var pico := 0.0
var abre := 0.0
var ultimo := 0.0
var dentro := 0
var cruzou := 0
var oculto := 0
var fora := 0
var quadros := 0
var guinada := 0.0
var fov := 0.0
var nivel_max := 0.0
var delta_fov := 0.0
var inclinacao_previa := 0.0
var pico_vertical := 0.0
var deriva_parado := 0.0
var quieto := 0
var alvo_previo := Vector3.ZERO
var forma := PhysicsShapeQueryParameters3D.new()
var excluir: Array[RID] = []

var tela_anterior := Vector2.ZERO
var passo_tela := Vector2.ZERO
var passo_lente := Vector3.ZERO
var amostras_quina := 0

# Projetar as três regiões no plano de 1600 × 900. Mesmos nove pontos
# do visor auxiliar. Aqui medimos só o corte pelas bordas da imagem.
var movimento_anterior := Vector3.ZERO
var peito_anterior := Vector3.ZERO
var recuos := 0
var trancos := 0
var perda_peito := 0
var perda_cabeca := 0
var perda_pes := 0
var pico_tela := 0.0
var minimo_quina := INF


# Extremos da malha em repouso por faixa anatômica, com os pesos originais.
# A cada quadro aplicar a pose atual antes de projetar, inclusive na corrida.
var esqueleto: Skeleton3D
var pontos := PackedVector3Array()
var indices := PackedInt32Array()
var pesos := PackedFloat32Array()
var ossos := PackedInt32Array()
var inversas: Array[Transform3D] = []
var poses: Array[Transform3D] = []
var margem := Vector2(INF, INF)
var pior := 0

func preparar_perfil() -> void:
	if is_instance_valid(esqueleto) and j.is_ancestor_of(esqueleto):
		return
	esqueleto = null
	pontos.clear()
	indices.clear()
	pesos.clear()
	ossos.clear()
	inversas.clear()
	for m: MeshInstance3D in j.find_children("*","MeshInstance3D",true,false):
		if not m.skin or not m.mesh or not m.is_visible_in_tree():
			continue
		var s := m.get_node_or_null(m.skeleton) as Skeleton3D
		if not s or (s.find_bone("Head") < 0 and s.find_bone("cabeca") < 0):
			continue
		var a := m.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var b: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		if v.size() < 30000:
			continue
		esqueleto = s
		var usados := {}
		for faixa in 4:
			var limites := [0.69,0.82,0.93,1.08,1.30]
			var grupo := PackedInt32Array()
			for i in v.size():
				if v[i].y >= limites[faixa] and v[i].y < limites[faixa+1] and absf(v[i].x) <= 0.188:
					grupo.append(i)
			for x in range(-1,2):
				for y in range(-1,2):
					for z in range(-1,2):
						var d := Vector3(x,y,z)
						if d == Vector3.ZERO:
							continue
						var maior := -INF
						var id := -1
						for i in grupo:
							var t := v[i].dot(d)
							if t > maior:
								maior = t
								id = i
						if id < 0 or usados.has(id):
							continue
						usados[id] = true
						pontos.append(v[id])
						for k in 4:
							var bind := b[id*4+k]
							var bone := s.find_bone(m.skin.get_bind_name(bind))
							if bone < 0:
								bone = m.skin.get_bind_bone(bind)
							if not ossos.has(bone):
								ossos.append(bone)
								inversas.append(m.skin.get_bind_pose(bind))
							indices.append(ossos.find(bone))
							pesos.append(w[id*4+k])
		poses.resize(ossos.size())
		print("PERFIL ",m.get_path()," pontos=",pontos.size()," ossos=",ossos)
		return
	if modo == "varrer":
		push_error("Sem malha animada do menino")
		quit(3)

func projetar_perfil(tr: Transform3D, foco: float) -> Vector2:
	var rel := tr.inverse() * esqueleto.get_global_transform_interpolated()
	for k in ossos.size():
		poses[k] = rel * esqueleto.get_bone_global_pose(ossos[k]) * inversas[k]
	var folga := Vector2(INF,INF)
	for i in pontos.size():
		var v := pontos[i]
		var p := Vector3.ZERO
		for k in range(i*4,i*4+4):
			if pesos[k] > 0.0:
				p += (poses[indices[k]] * v) * pesos[k]
		var px := minf(800.0-absf(p.x)*foco/maxf(0.001,-p.z),450.0-absf(p.y)*foco/maxf(0.001,-p.z))
		if -p.z <= vista.near:
			px = minf(px,-1.0)
		if v.y >= 0.93:
			folga.x = minf(folga.x,px)
		else:
			folga.y = minf(folga.y,px)
	if minf(folga.x,folga.y) < minf(margem.x,margem.y):
		pior = quadros+1
	margem = margem.min(folga)
	return folga

func cortes(regiao: Vector3, foco: float) -> int:
	var profundidade := maxf(vista.near + 0.01, -regiao.z - 0.10)
	var soma := 0
	for x: float in [-0.075, 0.0, 0.075]:
		for y: float in [-0.065, 0.0, 0.065]:
			var p := Vector2(regiao.x+x, regiao.y+y) * foco / profundidade
			if absf(p.x) > 800.0 or absf(p.y) > 450.0:
				soma += 1
	return soma


func conferir_quina(peito: Vector3, local: Vector3, tr: Transform3D) -> void:
	var foco := 450.0 / tan(deg_to_rad(fov * 0.5))
	var tela := Vector2(800,450) + Vector2(local.x,-local.y) * foco / maxf(0.001,-local.z)
	var desloc := tela - tela_anterior
	var passo := tr.origin - anterior
	# Continuar comparando na entrada e na saída da rampa, mesmo
	# quando muda a altura. O passo da lente continua em 3D.
	var movimento := (peito - peito_anterior).slide(Vector3.UP)
	var vertical := tr.basis.inverse() * Vector3.UP
	var borda := projetar_perfil(tr,foco) if is_instance_valid(esqueleto) else Vector2(INF,INF)
	var pes := cortes(local - vertical * 0.66, foco)
	perda_cabeca += int(borda.x < 0.0)
	perda_peito += int(borda.y < 0.0)
	perda_pes += int(pes >= 5)
	minimo_quina = minf(minimo_quina,local.length())
	if quadros > 0:
		pico_tela = maxf(pico_tela, desloc.length())
	# Comparar passos consecutivos sempre que o menino segue reto.
	# Incluir a galeria inteira antes e depois da curva, em qualquer rumo.
	var reta := quadros >= 2 and movimento_anterior.length() > 0.0001 \
		and movimento.length() > 0.0001 and movimento_anterior.dot(movimento) > 0.0 \
		and movimento_anterior.angle_to(movimento) < 0.002
	if reta:
		var vira := rad_to_deg(passo_lente.angle_to(passo))
		var recuo := desloc.dot(passo_tela) < 0 and minf(desloc.length(),passo_tela.length()) > 4.0
		var tranco := vira > 60.0 and passo.distance_to(passo_lente) * fps > 0.72
		recuos += int(recuo)
		trancos += int(tranco)
		amostras_quina += 1
		if recuo or tranco:
			print("FREIO ",caso," ",ponto," ",quadros+1," ",passo_lente*fps," ",passo*fps," ",tranco)
			print("INVERSAO ",ponto," n=",quadros+1," ang=",vira," passos=",passo_tela," ",desloc)
	if (modo == "medir" and not pasta.is_empty()) or (modo == "varrer" and caso <= 16):
		print("RETA ",ponto," ",quadros+1," ",peito," ",tr.origin," ",tela," ",borda.x," ",borda.y," ",pes)
	tela_anterior = tela
	passo_tela = desloc
	passo_lente = passo
	peito_anterior = peito
	movimento_anterior = movimento


func _initialize() -> void:
	iniciar.call_deferred()

func iniciar() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() >= 3:
		modo = args[0]
		pasta = args[1]
		fps = int(args[2])
	seed(1984)
	var esfera := SphereShape3D.new()
	esfera.radius = 0.06
	forma.shape = esfera
	forma.collision_mask = 1
	RenderingServer.render_loop_enabled = false
	if modo == "varrer":
		await varrer()
	elif modo == "foto-mar":
		await mar()
	else:
		if not modo.begins_with("foto"):
			await comandos()
		if modo != "medir-curva":
			await lugares()
	print("FIM CAMERA falhas=", erros)
	quit(1 if erros else 0)

func esperar(n: int) -> void:
	for i in n:
		await physics_frame

func caixa(p: Vector3, tamanho: Vector3) -> void:
	var corpo := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = tamanho
	col.shape = box
	corpo.position = p
	corpo.add_child(col)
	cena.add_child(corpo)

func comandos() -> void:
	cena = Node3D.new()
	root.add_child(cena)
	caixa(Vector3.DOWN * 0.5, Vector3(150,1,150))
	j = Jogador.new()
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.height = 1.2
	cap.radius = 0.24
	col.shape = cap
	col.position.y = 0.6
	j.add_child(col)
	cena.add_child(j)
	orb = CameraOrbital.new()
	orb.alvo = j
	orb.distancia_base = 3.9
	orb.deslocamento_alvo.y = 1.05
	cena.add_child(orb)
	await esperar(150)
	Input.action_press("mover_direita")
	Input.action_press("mover_frente")
	var giro := 0.0
	var desvio := 0.0
	var rumo := -PI/4
	var inicio := orb._guinada
	for i in 240:
		var antes := orb._guinada
		await physics_frame
		giro = maxf(giro, absf(angle_difference(antes,orb._guinada))*60)
		var v := j.velocity
		if i >= 25:
			desvio = maxf(desvio, absf(angle_difference(rumo,atan2(-v.x,-v.z))))
	var arco := angle_difference(inicio,orb._guinada)
	var invasao := 0.0
	for rato in [false,true]:
		var antes := orb._guinada
		Input.action_press("camera_centralizar")
		if rato:
			var mm := InputEventMouseMotion.new()
			mm.screen_relative = Vector2(30,0)
			mm.button_mask = MOUSE_BUTTON_MASK_RIGHT
			orb._unhandled_input(mm)
		else:
			Input.action_press("camera_direita")
		await physics_frame
		Input.action_release("camera_direita")
		Input.action_release("camera_centralizar")
		var pedido: float = 30*orb.sensibilidade_rato if rato else orb.velocidade_controle/60
		invasao = maxf(invasao,absf(angle_difference(antes-pedido,orb._guinada)))
		for i in 36:
			await physics_frame
			invasao = maxf(invasao,absf(angle_difference(antes-pedido,orb._guinada)))
	Input.action_release("mover_direita")
	Input.action_release("mover_frente")
	await esperar(40)
	var parado := orb._guinada
	await esperar(150)
	var repouso := absf(angle_difference(parado,orb._guinada))
	print("CURVA pico=%.4f desvio=%.4f arco=%.4f disputa=%.4f parado=%.4f fim=%s" % [
		rad_to_deg(giro),rad_to_deg(desvio),rad_to_deg(arco),rad_to_deg(invasao),rad_to_deg(repouso),j.position])
	# Inversão de lado, recuo e retomada depois de soltar a diagonal.
	var inicial := orb._guinada
	Input.action_press("mover_esquerda")
	await esperar(80)
	var lateral := angle_difference(inicial,orb._guinada)
	Input.action_release("mover_esquerda")
	Input.action_press("mover_tras")
	await esperar(100)
	var re := angle_difference(inicial+lateral,orb._guinada)
	Input.action_release("mover_tras")
	print("LADO %.4f RE %.4f" % [rad_to_deg(lateral),rad_to_deg(re)])
	if absf(lateral)+absf(re)>0.001:
		erros += 1
	if giro > deg_to_rad(45.01) or desvio > 0.001 or invasao > 0.001 or repouso > 0.001 or absf(arco) > 0.001:  # A pé a órbita é manual.
		erros += 1
	await centralizar_sozinho()
	await giro_mouse(false)
	await giro_mouse(true)
	conferir_vertical()
	cena.free()
	await esperar(2)

func conferir_vertical() -> void:
	if orb.inverter_vertical:
		erros += 1
	var entradas := Entradas.new()
	cena.add_child(entradas)
	for fonte in ["rato", "analogico", "toque"]:
		var normal := Vector2.ZERO
		for inversao in [false, true]:
			orb.inverter_vertical = inversao
			orb._guinada = 0.0
			orb._inclinacao = 0.0
			if fonte == "rato":
				var mm := InputEventMouseMotion.new()
				mm.screen_relative = Vector2(12, 8)
				mm.button_mask = MOUSE_BUTTON_MASK_RIGHT
				orb._unhandled_input(mm)
			elif fonte == "analogico":
				Input.action_press("camera_direita")
				Input.action_press("camera_baixo")
				orb._physics_process(1.0 / fps)
				Input.action_release("camera_direita")
				Input.action_release("camera_baixo")
			else:
				entradas._arrasto_camera = Vector2(12, 8)
				orb._physics_process(1.0 / fps)
			var giro := Vector2(orb._guinada, orb._inclinacao)
			if not inversao:
				normal = giro
				if giro.x >= 0.0 or giro.y >= 0.0:
					erros += 1
			elif not giro.is_equal_approx(Vector2(normal.x, -normal.y)):
				erros += 1
			print("VERTICAL ", fonte, " ", inversao, " ", giro)
	orb.inverter_vertical = false

# A vista começa de frente para o menino, como no porto do Dev.
# Medir tanto os passos de física quanto as imagens interpoladas.
func centralizar_sozinho() -> void:
	await esperar(40)
	j.angulo_frente = PI
	j.corpo.rotation.y = PI
	orb._guinada = 0.0
	orb._inclinacao = -0.2
	orb.teletransportar()
	await esperar(150)
	inicio_trecho("centralizar")
	var partida := orb._guinada
	var lente := vista.global_position
	var max_passo := 0.0
	var perdeu := 0
	var cortou := 0
	var desalinhamento := 0.0
	var espaco := vista.get_world_3d().direct_space_state
	Input.action_press("camera_centralizar")
	for i in 90:
		await physics_frame
		if i == 0:
			Input.action_release("camera_centralizar")
		var peito := j.global_position + Vector3.UP * 0.78
		var local := vista.to_local(peito)
		var h := -local.z * tan(deg_to_rad(fov * 0.5))
		if local.z > -vista.near or absf(local.x) > h*16.0/9.0 or absf(local.y) > h:
			perdeu += 1
		var pos := vista.global_position
		var passo := lente.distance_to(pos)
		max_passo = maxf(max_passo, passo)
		var erro := absf(atan2(local.x,-local.z))
		desalinhamento = maxf(desalinhamento, rad_to_deg(erro))
		if passo > 0.0001 and not espaco.intersect_ray(PhysicsRayQueryParameters3D.create(lente,pos,1,excluir)).is_empty():
			cortou += 1
		lente = pos
	var arco := absf(rad_to_deg(angle_difference(partida,orb._guinada)))
	print("R arco=%.3f fora_fisica=%d passo_fisica=%.5f cruzou_fisica=%d erro_horizontal=%.4f" % [
		arco, perdeu, max_passo, cortou, desalinhamento])
	if arco < 170.0 or perdeu or cortou or max_passo*60 > 16.0 or desalinhamento > 0.1:
		erros += 1
	fim_trecho()

# O mouse pede uma órbita por passo, inclusive no último passo antes
# de soltar. Repetir com uma coluna que corta o arco na diagonal.
func giro_mouse(com_coluna: bool) -> void:
	orb._guinada = 0.0
	orb._inclinacao = -0.2
	if com_coluna:
		caixa(j.global_position + Vector3(-2.85,1.5,2.45), Vector3(0.4,3.0,1.5))
	orb.teletransportar()
	await esperar(150)
	inicio_trecho("mouse_coluna" if com_coluna else "mouse")
	var lente := vista.global_position
	var espaco := vista.get_world_3d().direct_space_state
	var passo := 0.0
	var erro_giro := 0.0
	var apos := 0.0
	var desalinhamento := 0.0
	var perdeu := 0
	var invadiu := 0
	var atravessou := 0
	var minimo := orb.distancia_base
	for i in 60:
		if i < 10:
			var mm := InputEventMouseMotion.new()
			mm.screen_relative = Vector2(60,0)
			mm.button_mask = MOUSE_BUTTON_MASK_RIGHT
			orb._unhandled_input(mm)
		elif i == 10:
			var soltar := InputEventMouseButton.new()
			soltar.button_index = MOUSE_BUTTON_RIGHT
			soltar.pressed = false
			orb._unhandled_input(soltar)
		await physics_frame
		var pedido := -60.0 * mini(i+1,10) * orb.sensibilidade_rato
		var erro := absf(rad_to_deg(angle_difference(pedido,vista.global_rotation.y)))
		erro_giro = maxf(erro_giro,erro)
		var pos := vista.global_position
		var peito := j.global_position + Vector3.UP*0.78
		var local := vista.to_local(peito)
		var h := -local.z * tan(deg_to_rad(fov * 0.5))
		if local.z > -vista.near or absf(local.x) > h*16.0/9.0 or absf(local.y) > h:
			perdeu += 1
		desalinhamento = maxf(desalinhamento,absf(rad_to_deg(atan2(local.x,-local.z))))
		minimo = minf(minimo,pos.distance_to(orb.global_position))
		forma.transform = Transform3D(Basis.IDENTITY,lente)
		forma.motion = pos-lente
		if forma.motion.length() > 0.0001 and espaco.cast_motion(forma)[0] < 1.0:
			atravessou += 1
		forma.motion = Vector3.ZERO
		forma.transform.origin = pos
		if not espaco.intersect_shape(forma,1).is_empty():
			invadiu += 1
		if i < 10:
			passo = maxf(passo,pos.distance_to(lente))
		else:
			apos = maxf(apos,pos.distance_to(lente))
		lente = pos
	print("MOUSE ",ponto," giro=%.4f erro=%.4f fora=%d passo=%.5f soltou=%.5f desalinhamento=%.3f minimo=%.3f dentro=%d cruzou=%d" % [
		rad_to_deg(orb._guinada), erro_giro, perdeu, passo, apos, desalinhamento, minimo, invadiu, atravessou])
	if erro_giro > 0.01 or perdeu or invadiu or atravessou or passo*60.0 > limite_mouse(60)+0.01:
		erros += 1
	if com_coluna:
		if minimo > 3.7 or apos*60.0 > 16.0:
			erros += 1
	elif desalinhamento > 0.01 or apos > 0.0001:
		erros += 1
	fim_trecho()

func limite_mouse(taxa: int) -> float:
	# A corda do arco pedido é a única velocidade adicional admitida.
	# A interpolação da rotação percorre uma fração do ângulo a cada imagem.
	var angulo := 60.0 * orb.sensibilidade_rato * 60.0 / taxa
	var corda := 2.0 * orb.distancia_base * sin(angulo * 0.5)
	return corda * taxa + 13.5 if ponto == "mouse_coluna" else corda * cos(0.2) * taxa

func _process(_delta: float) -> bool:
	if ponto.is_empty():
		return false
	var tr := vista.get_global_transform_interpolated()
	var lente := tr.origin
	var peito := j.get_global_transform_interpolated().origin + Vector3.UP*0.78
	var fis := vista.get_world_3d().direct_space_state
	forma.transform = Transform3D(Basis.IDENTITY,lente)
	if not fis.intersect_shape(forma,1).is_empty():
		dentro += 1
	var raio := PhysicsRayQueryParameters3D.create(lente,peito,1,excluir)
	var obstaculo := fis.intersect_ray(raio)
	if not obstaculo.is_empty():
		oculto += 1
		print("OBSTRUIDO ", ponto, " ", quadros, " ", lente, " ", peito, " ", obstaculo.position, " ", obstaculo.collider.get_path())
	var local := tr.inverse() * peito
	conferir_quina(peito, local, tr)
	var cabeca := peito + Vector3.UP*0.31
	distancia_cabeca = minf(distancia_cabeca,lente.distance_to(cabeca))
	raio.to = cabeca
	if not fis.intersect_ray(raio).is_empty():
		tapa_cabeca += 1
	var altura := -local.z * tan(deg_to_rad(fov * 0.5))
	if local.z > -vista.near or absf(local.x) > altura * (16.0/9.0) or absf(local.y) > altura:
		fora += 1
		print("FORA ",ponto," ",quadros," ",lente," ",peito," ",local)
	var ang := atan2(tr.basis.z.x,tr.basis.z.z)
	var inclinacao_atual := asin(clampf(tr.basis.z.y, -1.0, 1.0))
	nivel_max = maxf(nivel_max, absf(tr.basis.x.y))
	delta_fov = maxf(delta_fov, absf(vista.fov - fov))
	if quadros:
		var vertical := absf(rad_to_deg(inclinacao_atual - inclinacao_previa)) * fps
		pico_vertical = maxf(pico_vertical, vertical)
		quieto = quieto + 1 if peito.distance_squared_to(alvo_previo) < 0.000000001 else 0
		if quieto >= 2 and modo == "varrer":
			deriva_parado = maxf(deriva_parado, maxf(vertical, absf(rad_to_deg(angle_difference(guinada,ang))) * fps))
	alvo_previo = peito
	inclinacao_previa = inclinacao_atual
	var dist := lente.distance_to(peito)
	if quadros:
		salto = maxf(salto,lente.distance_to(anterior))
		pico = maxf(pico,rad_to_deg(absf(angle_difference(guinada,ang)))*fps)
		abre = maxf(abre,(dist-ultimo)*fps)
		if lente.distance_squared_to(anterior) > 0.000001:
			raio.to = anterior
			forma.motion = anterior - lente
			if not fis.intersect_ray(raio).is_empty() or fis.cast_motion(forma)[0] < 1.0:
				cruzou += 1
			forma.motion = Vector3.ZERO
	if absf(tr.basis.x.y)>0.0001 or vista.fov != fov:
		erros += 1
	anterior = lente
	guinada = ang
	ultimo = dist
	quadros += 1
	return false

func inicio_trecho(nome: String) -> void:
	preparar_perfil()
	margem = Vector2(INF,INF)
	pior = 0
	vista = root.get_camera_3d()
	excluir.assign([j.get_rid()])
	for n in root.find_children("*","CharacterBody3D",true,false):
		excluir.append(n.get_rid())
	forma.exclude = excluir
	fov = vista.fov
	amostras_quina = 0
	recuos = 0
	trancos = 0
	perda_peito = 0
	perda_cabeca = 0
	perda_pes = 0
	pico_tela = 0.0
	minimo_quina = INF
	distancia_cabeca = INF
	tapa_cabeca = 0
	nivel_max = 0.0
	delta_fov = 0.0
	pico_vertical = 0.0
	deriva_parado = 0.0
	quieto = 0
	quadros = 0
	oculto = 0
	fora = 0
	dentro = 0
	cruzou = 0
	pico = 0
	salto = 0
	abre = 0
	ponto = nome

func fim_trecho() -> void:
	print("TRECHO %s n=%d passo=%.4f giro=%.3f abre=%.3f tapado=%.4f fora=%.4f dentro=%d cruzou=%d" % [
		ponto,quadros,salto,pico,abre,float(oculto)/fps,float(fora)/fps,dentro,cruzou])

	if gravar and gravar.is_open():
		gravar.store_line(";".join([alvo_caminhada, str(angulos.x), str(angulos.y), str(origem_rota.x),
			str(origem_rota.z), str(int(em_corrida)), ponto, str(rumo_real), str(quadros), str(amostras_quina),
			str(trancos), str(recuos), str(dentro), str(cruzou), str(distancia_cabeca), str(perda_cabeca),
			str(perda_peito), str(tapa_cabeca), str(oculto), str(fora), str(salto), str(pico), str(int(chegou)),
			str(nivel_max),str(delta_fov),str(pico_vertical),str(deriva_parado),str(margem.x),str(margem.y),str(pior)]))
		if pico_vertical > 45.1 or deriva_parado > 0.1:
			erros += 1
	if trancos or perda_peito or perda_cabeca or distancia_cabeca < 0.4 or tapa_cabeca:
		erros += 1
	print("CABECA ",ponto," min=",distancia_cabeca," tapada=",tapa_cabeca)
	if quadros:
		print("RETAS ",ponto," retas=",amostras_quina," recuos=",recuos," trancos=",trancos," pico_px=%.2f min_m=%.3f cortes=" % [pico_tela,minimo_quina], [perda_cabeca,perda_peito,perda_pes])
		# O centro do peito pode passar enquanto a lente invade a roupa.
		if ponto.begins_with("canto") and (amostras_quina < quadros - 10 or recuos \
				or minimo_quina < 0.4 or pico_tela * fps > 3600.0):
			erros += 1
	# R é um comando explícito. Para assistência continua valendo 45 graus/s.
	var teto := rad_to_deg(orb.velocidade_controle) if ponto == "centralizar" else 45.0
	var limite := 16.0
	if ponto == "galeria":
		limite = 10.77  # 17,95 cm a 60 Hz antes da regressão.
	if ponto.begins_with("mouse"):
		teto = rad_to_deg(60.0 * orb.sensibilidade_rato) * 60.0
		limite = limite_mouse(fps) + 0.01
	if quadros == 0 or oculto or fora or dentro or cruzou or salto * fps > limite or pico > teto + 0.1:
		erros += 1
	ponto = ""

func foto(nome: String) -> void:
	var cam := root.get_camera_3d()
	# A foto e as coordenadas vêm do mesmo quadro em movimento.
	# Os três desenhos para medir custo vêm só depois da captura.
	RenderingServer.render_loop_enabled = true
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var pos := j.get_global_transform_interpolated().origin
	var lente := cam.get_global_transform_interpolated().origin
	print("FOTO ",nome," menino=",pos," lente=",lente," fov=",cam.fov)
	var t := Time.get_ticks_usec()
	for i in 3:
		await RenderingServer.frame_post_draw
	var custo := Time.get_ticks_usec()-t
	print("AMOSTRA ",nome," ",img.get_size()," fps_parede=%.3f" % (3000000.0/custo))
	if img.save_jpg(pasta+"/"+nome+".jpg",0.95) != OK:
		erros += 1
	RenderingServer.render_loop_enabled = false

# Sondar o piso que sustenta o menino na faixa ao lado da escada.
# Na base a mesma reta passa pelo cais. Com a rampa, acompanha a subida.
func no_piso(pos: Vector3) -> Vector3:
	return Vector3(pos.x,cena.vila.altura(pos.x,pos.z),pos.z)

func percurso(nome: String, pontos: Array, yaw: float, n: int, instante: int) -> void:
	var seguir_piso := nome in ["beco","galeria","salto"] or nome.begins_with("canto")
	if seguir_piso:
		# As coordenadas destas rotas são locais à taverna pintada.
		yaw += cena.vila.lotes.tavern.global_rotation.y
		pontos = pontos.map(func(q: Vector3): return cena.vila.ponto("tavern",q.x,q.z))
	j.global_position = no_piso(pontos[0]) if seguir_piso else pontos[0]
	j.velocity = Vector3.ZERO
	j.velocidade_plana = 0.0
	j.estado = Jogador.Estado.PARADO
	j.reset_physics_interpolation()
	orb._guinada = yaw
	orb._inclinacao = -0.25
	var inclinacoes := {"canto210": -18.0, "canto164": -18.0, "canto154": -21.0, "canto195": -16.0, "canto143": -24.0}
	if nome.begins_with("canto") and nome.length() > 5:
		orb._inclinacao = deg_to_rad(-16.0)
	if inclinacoes.has(nome):
		orb._inclinacao = deg_to_rad(inclinacoes[nome])
	orb._tempo_sem_mexer = 0
	orb.teletransportar()
	await esperar(84)
	var medir := not modo.begins_with("foto")
	if medir:
		inicio_trecho(nome)
	for i in range(1,n+1):
		var u := float(i)*(pontos.size()-1)/n
		var k := mini(floori(u),pontos.size()-2)
		var a: Vector3 = pontos[k]
		var b: Vector3 = pontos[k+1]
		var pos := a.lerp(b,u-k)
		if seguir_piso:
			pos = no_piso(pos)
		if nome == "salto":
			var t := clampf((i-12.0)/45.0,0.0,1.0)
			pos.y += 6.1*t*(1-t)
		j.velocity = (pos-j.global_position)*60.0
		j.global_position = pos
		j.velocidade_plana = Vector2(j.velocity.x,j.velocity.z).length()
		j.angulo_frente = atan2(-j.velocity.x,-j.velocity.z)
		j.corpo.rotation.y = j.angulo_frente
		j.estado = Jogador.Estado.CORRENDO if j.velocidade_plana > 3.5 else Jogador.Estado.ANDANDO
		if nome == "nadar":
			j.estado = Jogador.Estado.NADANDO
		if nome == "salto" and i>12 and i<57:
			j.estado = Jogador.Estado.PULANDO if i<35 else Jogador.Estado.CAINDO
		await physics_frame
		if not medir and i == instante:
			await foto(nome)
			return
	if medir:
		fim_trecho()

func lugares() -> void:
	cena = load("res://world/dev.tscn").instantiate()
	root.add_child(cena)
	await esperar(20)
	j = cena.vila.menino
	orb = cena.vila.camera
	cena.aviso.hide()
	j.set_physics_process(false)
	await cena.ir(0)
	j.set_physics_process(false)
	var a := Vector3(-4.99,1.62,-3)
	var b := Vector3(-4.99,1.62,0.73)
	var c := Vector3(-2.6,1.62,0.73)
	await percurso("beco",[a,b,c],PI,120,67)
	await percurso("canto",[c,b,a,b,c],PI,160,52)
	if not modo.begins_with("foto"):
		await percurso("canto164",[c,b,a,b,c],deg_to_rad(164.0),160,44)
		await percurso("canto154",[c,b,a,b,c],deg_to_rad(154.),160,44)
		await percurso("canto195",[c,b,a,b,c],deg_to_rad(-165.),160,118)
		await percurso("canto143",[c,b,a,b,c],deg_to_rad(143.),160,53)
		for grau: int in [135,150,160,171,175,185,190,198,200,210,215,225]:
			var rumo := grau - 360 if grau == 210 else grau
			await percurso("canto%d" % grau,[c,b,a,b,c],deg_to_rad(rumo),160,57)
		# A caixa da vila começa em x=3,07. Deixar o raio do corpo livre.
		# Passar rente às colunas da galeria nos dois sentidos, câmera de frente.
		var esq := Vector3(-3.2,1.62,0.54)
		var dir := Vector3(2.74,1.62,0.54)
		await percurso("galeria",[esq,dir,esq],PI,128,0)
	await percurso("salto",[Vector3(-6,1.62,3.8),Vector3(-2,1.62,3.8)],-0.8,72,33)
	await percurso("nadar",[Vector3(5,-0.77,14),Vector3(8,-0.77,17)],-2.6,96,60)
	await cena.ir(1)
	j.set_physics_process(false)
	a = cena.vila.origem_quarto+Vector3(0,0.04,-1.7)
	await percurso("quarto",[a,a+Vector3(0.7,0,1.5)],PI,66,38)
	await cena.ir(2)
	j.set_physics_process(false)
	var trilha: Array = []
	for v in preload("res://world/lighthouse/build_lighthouse.gd").CAMINHO_PONTOS.slice(0,4):
		trilha.append(cena.zonas[&"farol"].to_global(v))
	await percurso("subida",trilha,2.77,210,124)
	trilha.reverse()
	await percurso("descida",trilha,0.6,210,119)
	await cena.ir(3)
	j.set_physics_process(false)
	var escada: Array = []
	for i in 12:
		var info := preload("res://world/lighthouse/build_lighthouse_interior.gd").degrau_info(i)
		escada.append(cena.zonas[&"torre"].to_global(info.pos))
	await percurso("torre",escada,-1.0,180,87)
	await cena.ir(5)
	j.set_physics_process(false)
	a = j.global_position-Vector3.UP*0.1
	await percurso("praca",[a,a+Vector3(2,0,2)],PI,80,62)
	cena.free()

func mar() -> void:
	var p: Node = load("res://story/opening.tscn").instantiate()
	root.add_child(p)
	await process_frame
	p.pulou = true
	while p.em_cena:
		await process_frame
	await esperar(20)
	p.relogio.hora(p.porto,2.0,0.0)
	if p.vila.dentro:
		p.vila.mudar(false)
	j = p.vila.menino
	var n: Node = load("res://story/sea.gd").new()
	n.historia = p
	p.add_child(n)
	await esperar(2)
	n.comecar()
	await esperar(90)
	await foto("barco")


# Sorteio reprodutível. Os pontos de partida variam dentro das faixas transitáveis.
const SEMENTE := 729034811
var gravar: FileAccess
var caso := 0
var angulos := Vector2.ZERO
var rumo_real := 0.0
var distancia_cabeca := INF
var tapa_cabeca := 0
var alvo_caminhada := ""
var chegou := false

func empurrar(dir: Vector3) -> void:
	for acao: String in ["mover_frente","mover_tras","mover_esquerda","mover_direita"]:
		Input.action_release(acao)
	if dir.is_zero_approx():
		return
	var cam := j.referencia_camera as Node3D
	if not cam:
		cam = root.get_camera_3d()
	var x := cam.global_basis.x.slide(Vector3.UP).normalized().dot(dir)
	var z := cam.global_basis.z.slide(Vector3.UP).normalized().dot(dir)
	Input.action_press("mover_direita" if x>0 else "mover_esquerda",absf(x))
	Input.action_press("mover_tras" if z>0 else "mover_frente",absf(z))

func andar(dir: Vector3, ate: float, nome: String) -> void:
	inicio_trecho(nome)
	rumo_real = rad_to_deg(orb._guinada)
	empurrar(dir)
	chegou = false
	for k in 430:
		await physics_frame
		if j.get_slide_collision_count() and j.get_real_velocity().dot(dir) < 0.5 and k > 6 and k % 30 == 0:
			print("CONTATO ",caso," ",nome," ",k," ",j.global_position," ",j.get_slide_collision(0).get_collider())
		if j.global_position.dot(dir) >= ate:
			chegou = true
			break
	# Um morador pode desviar a caminhada e deixar o jogador contra
	# uma coluna. Conservar todo o trecho original, inclusive o bloqueio.
	if not chegou and dir.x != 0 and j.global_position.z < 0.5:
		print("MANOBRA ",caso," ",nome," ",j.global_position)
		empurrar(Vector3.ZERO)
		await esperar(20)
		empurrar(Vector3.BACK)
		for k in 100:
			await physics_frame
			if j.global_position.z >= 0.68:
				break
		empurrar(Vector3.ZERO)
		await esperar(20)
		empurrar(dir)
		for k in 220:
			await physics_frame
			if j.global_position.dot(dir) >= ate:
				chegou = true
				break
	empurrar(Vector3.ZERO)
	await esperar(20)
	fim_trecho()
	if not chegou:
		print("INCOMPLETO ",caso," ",nome," ",j.global_position," ",j.velocity)
		erros += 1

func caminhada(tipo: String, local: Vector3, correr: bool) -> void:
	j.set_physics_process(false)
	j.global_position = local
	j.velocity = Vector3.ZERO
	j.velocidade_plana = 0.0
	j.reset_physics_interpolation()
	orb._guinada = deg_to_rad(angulos.x)
	orb._inclinacao = deg_to_rad(angulos.y)
	orb._tempo_sem_mexer = 0.0
	orb.teletransportar()
	await esperar(84)
	j.set_physics_process(true)
	await esperar(6)
	if correr:
		Input.action_press("correr")
	alvo_caminhada = "%03d-%s" % [caso,tipo]
	match tipo:
		"vila":
			await andar(Vector3.RIGHT,2.50,"galeria_ida")
			await andar(Vector3.LEFT,3.10,"galeria_volta")
		"quina":
			await andar(Vector3.LEFT,4.91,"quina_entrada")
			await andar(Vector3.FORWARD,3.0,"quina_sobe")
			await andar(Vector3.BACK,0.70,"quina_desce")
			await andar(Vector3.RIGHT,-2.62,"quina_saida")
		_:
			await andar(Vector3.FORWARD,10.39,tipo+"_ida")
			await andar(Vector3.BACK,0.72,tipo+"_volta")
	Input.action_release("correr")

func varrer() -> void:
	var args := OS.get_cmdline_user_args()
	var semente := int(args[4]) if args.size() > 4 else SEMENTE
	seed(semente)
	cena = load("res://world/dev.tscn").instantiate()
	root.add_child(cena)
	await esperar(20)
	j = cena.vila.menino
	orb = cena.vila.camera
	cena.aviso.hide()
	j.set_physics_process(false)
	await cena.ir(0)
	j.set_physics_process(false)
	gravar = FileAccess.open(pasta+"/rotas.csv",FileAccess.WRITE)
	gravar.store_line("caso;rumo;inclinacao;x;z;corrida;trecho;rumo_inicio;n;retas;trancos;recuos;dentro;cruzou;cabeca_m;corte_c;corte_p;oculto_c;oculto_p;fora;passo;pico;chegou;nivel;delta_fov;pitch_s;parado_s;margem_c;margem_p;pior")
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	var quantidade := int(args[3]) if args.size()>3 else 200
	print("semente ",semente," rotas=",quantidade," fps=",fps)
	var fixos := [["escada",171,-16,-5.66],["canteiro",171,-16,-4.99],["lateral",171,-16,-4.88],
		["escada",167,-13,-5.66],["canteiro",188,-12,-4.99],["quina",198,-16,-2.60],
		["quina",210,-18,-2.60],["quina",215,-16,-2.60],["quina",225,-16,-2.60],
		["quina",200,-16,-2.60],["quina",164,-18,-2.60],["quina",154,-21,-2.60],
		["quina",195,-16,-2.60],["quina",143,-24,-2.60],["vila",180,-16,-3.20],["escada",171,-16,-7.0]]
	for i in quantidade:
		caso = i+1
		var tipo: String = ["vila","escada","canteiro","quina"][i%4]
		var local := Vector3(0,1.62,0.73)
		var correr := rng.randf() < 0.35
		if semente == 90417283:
			angulos = Vector2(rng.randf_range(-180.0,180.0),rng.randf_range(-70.0,39.0))
			if floori(i / 4.0) % 3 == 1:
				angulos.y = rng.randf_range(-29.0,-7.0)
			angulos.y = clampf(angulos.y,orb.inclinacao_min_graus,orb.inclinacao_max_graus)
		elif semente == 28122026:
			angulos = Vector2(rng.randf_range(135.0,227.0),rng.randf_range(-24.0,-12.0))
		else:
			# Cobrir a órbita inteira. Cada grupo de quatro origens percorre
			# também os dois batentes, que o sorteio contínuo quase nunca atinge.
			var vertical := rng.randf_range(orb.inclinacao_min_graus, orb.inclinacao_max_graus)
			match floori(i / 4.0) % 8:
				0: vertical = orb.inclinacao_min_graus
				1: vertical = orb.inclinacao_max_graus
			angulos = Vector2(rng.randf_range(-180.0, 180.0), vertical)
		match tipo:
			"escada": local.x = rng.randf_range(-7.75,-5.48)
			"canteiro": local.x = rng.randf_range(-5.27,-4.88)
			"quina": local.x = rng.randf_range(-3.0,-2.45)
			"vila": local.x = rng.randf_range(-3.42,-2.9)
		local.z = rng.randf_range(0.62,0.92)
		if i<fixos.size():
			var fixo: Array = fixos[i]
			tipo = fixo[0]
			angulos = Vector2(fixo[1],fixo[2])
			local = Vector3(fixo[3],1.62,0.73)
			correr = false
		origem_rota = local
		em_corrida = correr
		await caminhada(tipo,local,correr)
		gravar.flush()
	gravar.close()
	cena.free()

var origem_rota := Vector3.ZERO
var em_corrida := false
