extends RefCounted

## A colisão distingue a plataforma do terreno escondido embaixo dela.
## A cor da malha distingue o caminho batido do prado no mesmo colisor.
const SECA := &"areia"
const UMIDA := &"areia_molhada"
const TERRA := &"terra"
const CAMINHO := &"caminho"
const RELVA := &"relva"
const PEDRA := &"pedra"
const MADEIRA := &"madeira"
const AGUA := &"agua"
const TONS := {
	SECA: Color("edc277"), UMIDA: Color("a17a4a"),
	TERRA: Color("b5804e"), CAMINHO: Color("c0955f"),
	RELVA: Color("a7994b"), PEDRA: Color("b9a686"),
	MADEIRA: Color("ad7948"), AGUA: Color("b1f3e8")
}

var mundo: World3D
var terrenos: Array = []
var ignorar: Array[RID] = []
var mar: MeshInstance3D
var largura := Vector2(1600,1600)
var passo := Vector2.ONE*1600./201.
var relogio := 0.
var _raio := PhysicsRayQueryParameters3D.new()

func preparar(raiz: Node3D, atores: Array) -> void:
	mundo = raiz.get_world_3d()
	for ator in atores:
		if ator is CollisionObject3D: ignorar.append(ator.get_rid())
	_raio.exclude = ignorar
	sincronizar()

func sincronizar() -> void:
	# TIME do mar começa com a simulação, após o carregamento do motor.
	relogio = fmod((Engine.get_physics_frames()+Engine.get_physics_interpolation_fraction()) / float(Engine.physics_ticks_per_second),3600.)

func agua(no: MeshInstance3D) -> void:
	mar = no
	if no.mesh is PlaneMesh:
		largura = no.mesh.size
		passo = largura / Vector2(no.mesh.subdivide_width+1,no.mesh.subdivide_depth+1)

## A ondulação do shader é a soma de duas funções separáveis. Interpolar
## nas arestas reais da malha evita usar uma senoide mais alta que a água.
func onda(xz: Vector2) -> float:
	if not is_instance_valid(mar) or not mar.is_visible_in_tree(): return -INF
	var origem := mar.global_position
	var de := Vector2(origem.x,origem.z)-largura*.5
	var cel := (xz-de)/passo
	var i := cel.floor()
	if i.x<0 or i.y<0 or i.x*passo.x>=largura.x or i.y*passo.y>=largura.y: return -INF
	var a := de+i*passo
	var b := a+passo
	var t := fposmod(relogio,3600.)
	var x := lerpf(sin(a.x*.25+t*.9),sin(b.x*.25+t*.9),cel.x-i.x)
	var z := lerpf(sin(a.y*.4-t*1.2),sin(b.y*.4-t*1.2),cel.y-i.y)
	return origem.y+.10*x+.07*z

func fisico(pos: Vector3, acima := .19, abaixo := .25) -> Dictionary:
	_raio.from = pos + Vector3.UP*acima
	_raio.to = pos - Vector3.UP*abaixo
	return mundo.direct_space_state.intersect_ray(_raio)

func _estrutura(hit: Dictionary) -> StringName:
	var corpo := hit.collider as CollisionObject3D
	if not corpo: return PEDRA
	var dono := corpo.shape_owner_get_owner(corpo.shape_find_owner(hit.shape))
	for parte in [dono,corpo]:
		if is_instance_valid(parte) and parte.has_meta(&"piso"):
			var tipo := StringName(parte.get_meta(&"piso"))
			if TONS.has(tipo): return tipo
	var nome := String(corpo.name).to_lower()
	for palavra in ["atracadouro","madeira","deque","ponte","barco","tabua","trapiche"]:
		if palavra in nome: return MADEIRA
	if dono is CollisionShape3D:
		if dono.shape is HeightMapShape3D and dono.shape.map_width>=100: return &""
		if dono.shape is ConcavePolygonShape3D:
			if "caminho" in nome or "escada" in nome: return PEDRA
			if corpo.get_parent() is MeshInstance3D:
				for t in terrenos:
					if t.no==corpo.get_parent(): return &""
			if "colisaorocha" in nome or "terreno" in nome: return &""
		if nome=="volumes":
			# O deque e a rampa têm o mesmo StaticBody que a praça.
			var p := corpo.to_local(hit.position)
			if absf(p.x+10.)<1.46 and p.z>=5.: return MADEIRA
	return PEDRA

func amostra(pos: Vector3, tolerancia := .145) -> Dictionary:
	var melhor := {}
	for t in terrenos:
		if not is_instance_valid(t.no) or not t.no.is_visible_in_tree(): continue
		var info: Dictionary = t.ler(pos)
		if info.is_empty(): continue
		var erro := absf(info.p.y-pos.y)
		if erro<tolerancia:
			tolerancia = erro
			melhor = info
	return melhor

func consultar(pos: Vector3, acima := .16, abaixo := .22) -> Dictionary:
	var hit := fisico(pos,acima,abaixo)
	if hit.is_empty() or hit.normal.y<.46: return {}
	var tipo := _estrutura(hit)
	var base: Vector3 = hit.position
	var info := amostra(base) if tipo not in [PEDRA,MADEIRA] else {}
	if info.is_empty():
		if tipo.is_empty(): tipo = PEDRA
		info = {p=base,n=hit.normal,chao=null,trilho=0.,altura=base.y}
	var nivel := onda(Vector2(base.x,base.z))
	if tipo.is_empty():
		if info.n.y<.704:
			tipo = PEDRA
		elif info.chao.categoria==&"campo":
			if info.altura<.48 and nivel>-INF: tipo = UMIDA
			elif info.trilho>.65: tipo = CAMINHO
			elif info.trilho>.32: tipo = TERRA
			else: tipo = RELVA
		elif info.altura<(.48 if info.chao.categoria==&"restinga" else .39):
			tipo = UMIDA
		elif info.altura<(1.39 if info.chao.categoria==&"restinga" else 1.65):
			tipo = SECA
		else: tipo = RELVA
	if tipo!=MADEIRA and info.chao!=null and minf(base.y,info.p.y)<=nivel+.004:
		tipo = AGUA
		info.p.y = nivel
	info.tipo = tipo
	info.contato = base
	info.cor = TONS[tipo]
	return info
