extends "res://world/loose_items/loose_items.gd"
## As fichas e a física continuam sob controle de Soltos.
const TIPOS := {"barril":"barril","barril_aberto":"barril","barrilete":"barril",
	"caixa":"caixote","caixa_macas":"caixote","cesto":"cesto"}
var modelos := {}
var espera := 0.

func registrar(no: Node3D, id: String) -> bool:
	var banca := id.begins_with("banca_")
	if not banca and not TIPOS.has(id): return false
	var chave := "%s_%d_%d" % [id, floori(no.position.x/24.), floori(no.position.z/24.)]
	var corpo := no.find_children("*","StaticBody3D",false,false)[0] as StaticBody3D
	var ms := [no.get_node("LOD0").mesh,no.get_node("LOD1").mesh,no.get_node("LOD2").mesh]
	for i in 3: no.get_node("LOD%d"%i).hide()
	var indice: int
	if banca:
		# O corpo fica no grupo da lista. Soltos usa a pose relativa à cidade.
		corpo.name = "Balcao_"+no.name
		indice = balcao(corpo,ms[0],1.,chave)
		itens[indice].configurar(no.transform)
	else:
		indice = incluir(TIPOS[id],chave,ms[0],no.transform)
		itens[indice].obstaculo = corpo
	if not modelos.has(chave): modelos[chave] = [ms,[]]
	modelos[chave][1].append(itens[indice])
	return true

func _process(dt: float) -> void:
	espera -= dt
	if espera>0 or not pronto: return
	espera = .15
	var cam := get_viewport().get_camera_3d()
	if not cam: return
	var olho := to_local(cam.global_position)
	for par: Array in modelos.values():
		var d := INF
		for p: Peca in par[1]:
			if not p.quebrou: d = minf(d,olho.distance_to(p.pos()))
		var ref: Peca = par[1][0]
		var corte := clampf(ref.metade.length()*8,7,17)
		var modelo: Mesh = par[0][0 if d<corte else (1 if d<2.25*corte else 2)]
		if ref.painel:
			for p: Peca in par[1]: p.painel.mesh = modelo
		else: ref.lote.mesh = modelo