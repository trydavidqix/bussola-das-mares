# Portado de Shadeland, Copyright (c) 2026 Shikhar, licenca MIT
extends Node3D
const BASE = "res://world/painted/"
const DIR = BASE+"plants/"
const CURVAS = [1,3,2,1]
var _materiais := {}
var _malhas := {}

static func criar(pai: Node3D, itens: Array, altura: Callable) -> Node3D:
	var mata = new()
	pai.add_child(mata)
	mata._montar(itens, altura)
	return mata

func _material(nome, chave):
	if chave in _materiais: return _materiais[chave]
	var m := ShaderMaterial.new()
	m.shader = load(DIR+preload("res://art/shader_names.gd").FILES.get(nome,nome)+".gdshader")
	for campo in m.shader.get_shader_uniform_list():
		if campo.name.begins_with("u") and campo.name.ends_with("Tex"):
			m.set_shader_parameter(campo.name,load((DIR if campo.name=="uLeafTex" else BASE)+campo.name+".res"))
	_materiais[chave] = m
	return m

func _process(_dt):
	var cam := get_viewport().get_camera_3d()
	if not cam: return
	var t := cam.get_global_transform_interpolated()
	var f := -t.basis.z
	for m in _materiais.values():
		m.set_shader_parameter("uCamPos",Vector4(t.origin.x,t.origin.y,t.origin.z,0))
		m.set_shader_parameter("uCamFwd",Vector4(f.x,f.y,f.z,tan(deg_to_rad(cam.fov*.5))))
		m.set_shader_parameter("uTime",Time.get_ticks_msec()*.001)

func _lote(lista, malha, mat, inicio, fim):
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = malha
	mm.instance_count = lista.size()
	for i in lista.size():
		mm.set_instance_transform(i,lista[i][0])
		mm.set_instance_custom_data(i,lista[i][1])
	var lote := MultiMeshInstance3D.new()
	lote.multimesh = mm
	lote.material_override = mat
	lote.visibility_range_begin = inicio
	lote.visibility_range_end = fim
	lote.extra_cull_margin = 1.
	lote.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	add_child(lote)
	return lote

func _tronco(corpo,t,topo,raio):
	var eixo: Vector3 = t.basis*topo
	var forma := CollisionShape3D.new()
	var cilindro := CylinderShape3D.new()
	cilindro.height = eixo.length()
	cilindro.radius = raio
	forma.shape = cilindro
	forma.transform = Transform3D(Basis(Quaternion(Vector3.UP,eixo.normalized())),t.origin+eixo*.5)
	corpo.add_child(forma)

func _montar(itens,altura):
	var corpo := StaticBody3D.new()
	add_child(corpo)
	var zonas := {}
	var grupos := []
	for item in itens:
		var tipo = item.grupo
		if item.hidden or tipo not in ["palm","plant","tree","bush"]: continue
		var x = item.x
		var z = item.z
		var s = item.scale
		var seed = item.seed
		var yaw = item.yaw
		var pick = int(item.variant)+int(seed*997)
		var v = pick % (7 if tipo=="palm" else 5)
		if tipo=="palm":
			if item.has("lean"):
				v = CURVAS[pick%4]
				yaw = item.lean
			elif v in CURVAS:
				var queda = Vector2(altura.call(x-6,z)-altura.call(x+6,z),altura.call(x,z-6)-altura.call(x,z+6))
				if queda.length() >= .3: yaw = queda.angle()+(seed-.5)*.9
			elif v==6 and s>6: v=5
		var copa = tipo in ["tree","bush"]
		var tom = Color(yaw,seed,fposmod(seed*61.7,1.)*2-1,.92+.14*fposmod(seed*23.9,1.))
		if copa:
			v = (int(item.variant)-1 if item.variant else int(seed*9973))%5
			if tipo=="tree":
				s *= lerpf(.68,1.36,fposmod(seed*211.3,1.))
				if v==4: yaw = atan2(-.56,.83)+(yaw/TAU-.5)*.7
			yaw = -yaw
			var grupo = item
			for g in grupos:
				if Vector2(g.x-x,g.z-z).length_squared()<42.25:
					grupo = g
					break
			if grupo==item: grupos.append(item)
			var proprio = fposmod(seed*57.31,1.)
			var cor = item.tint+(proprio-.5)*.64 if item.has("tint") else (fposmod(grupo.seed*31.7,1.)+proprio-1.)*.9+.5
			var folha = ([.105,.105,.105,.115,.105] if tipo=="tree" else [.2,.26,.2,.24,.33])[v]
			tom = Color(1.,clampf(cor,0.,1.),seed,folha*.33)
		var t = Transform3D(Basis(Vector3.UP,-yaw).scaled(Vector3.ONE*s),Vector3(x,altura.call(x,z),z))
		var chave = tipo+str(v)
		var zona = [chave,floori(x/24),floori(z/24)]
		if not zonas.has(zona): zonas[zona]=[]
		zonas[zona].append([t,tom])
		if not _malhas.has(chave):
			_malhas[chave]=[load(DIR+chave+"1.res"),load(DIR+chave+"3.res")]
		if tipo=="palm":
			_tronco(corpo,t,_malhas[chave][0].get_meta("topo"),s*.027)
		elif tipo=="tree":
			_tronco(corpo,t,Vector3.UP*.48,s*.05)
	for zona in zonas:
		var chave = zona[0]
		var palmeira = chave.begins_with("palm")
		if chave.begins_with("tree") or chave.begins_with("bush"):
			var arvore = chave.begins_with("tree")
			var troca = 46 if arvore else 25
			var folhas = _material("copa","copa")
			_lote(zonas[zona],_malhas[chave][0],folhas,0,troca)
			for dado in zonas[zona]: dado[1].r=.24
			_lote(zonas[zona],_malhas[chave][1],folhas,troca,215 if arvore else 130)
			continue
		var mat = _material("palma",chave)
		var par = _malhas[chave]
		mat.set_shader_parameter("uHead",par[0].get_meta("topo"))
		mat.set_shader_parameter("uSupple",1. if palmeira else 1.5)
		var corte = 47 if palmeira else 17
		if palmeira:
			_lote(zonas[zona],load(DIR+chave+"0.res"),mat,0,15)
		_lote(zonas[zona],par[0],mat,15 if palmeira else 0,corte)
		_lote(zonas[zona],par[1],mat,corte,220 if palmeira else 85)

	var campo = load(DIR+"erva.res").instantiate()
	for lote in campo.get_children():
		var corte = lote.visibility_range_end-10
		var m = _material("erva","erva"+str(corte))
		m.set_shader_parameter("alcance",corte)
		lote.material_override = m
	add_child(campo)
