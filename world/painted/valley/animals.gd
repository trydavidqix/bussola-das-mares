extends RefCounted

# Ponto dos pés, orientação, corpo e cota do pasto. A forma do leito
# usa estes mesmos pontos para assentar as quatro patas e o focinho.
const PASTO := [
	["estego",Vector2(-6.5,8.7),1.63,2.38],
	["pescocudo-longe",Vector2(9.7,7.8),-1.42,1.96],
	["triceratops",Vector2(-1.16,-11.5),1.19,1.02],
	["pescocudo-longe",Vector2(-11.4,-6.7),1.59,.51]
]
# Extremos da malha em planta nas poses usadas. Cada par é (x,z) local,
# com a cauda do lado de z negativo e o focinho do lado positivo.
const PERFIS := {
	"estego":[2.25,[-.5,-2.22,.47,-2.22,.62,-1.,.62,1.,.46,1.91,-.26,1.91,-.65,1.,-.65,-1.]],
	"triceratops":[2.41,[-.2,-1.69,1.17,-1.69,1.17,-1.,.8,1.51,.51,2.05,-.62,2.05,-.96,1.51,-.96,-1.]],
	"pescocudo-longe":[4.69,[-.44,-4.97,.45,-4.97,.97,-1.52,.97,1.52,.62,4.54,-.63,4.54,-.97,1.52,-.97,-1.52]],
	"mae_trex":[3.69,[-.24,-3.15,.76,-3.15,1.18,-1.,1.58,2.,1.58,3.39,-.42,3.39,-1.08,1.52,-1.08,-1.]]
}
var clareiras: Array[Dictionary] = []
const MAE := Vector2(6,-27)
const PORTO := Vector2(6,-22.958)
var mae: Node3D

var rebanho: Array[Node3D] = []
var animadores := {}
# Folga em planta, medida ao longo do corpo, incluindo a cauda e a cabeça
# abaixada. Reserva o pasto mesmo quando a animação está na fase alta.
static func folga(p: Vector2) -> float:
	var livre := p.distance_to(MAE)-3.55
	for item: Array in PASTO:
		var local: Vector2 = (p-item[1]).rotated(item[2])
		var longo: bool = item[0]=="pescocudo-longe"
		local.y -= clampf(local.y,-4.27 if longo else -1.71,3.83 if longo else 1.64)
		livre = minf(livre,local.length()-1.15)
	return livre

func criar(pai: Node3D, nome: String, p: Vector3, giro: float) -> Node3D:
	var b := (load("res://characters/dreams/s-"+nome+".glb") as PackedScene).instantiate() as Node3D
	b.position = p
	b.rotation.y = giro
	pai.add_child(b)
	var a := b.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
	for id in a.get_animation_list():
		if id in ["andar","correr","parado","pastar"]: a.get_animation(id).loop_mode = Animation.LOOP_LINEAR
	animadores[b] = a
	if nome!="filhote_trex":
		# Estes clipes mudam a postura do tronco sem dar passos. Fixar
		# somente pés e dedos evita a deriva da interpolação do quadril.
		var esq := b.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
		var malha := b.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
		var apoios := _solas(esq,malha)
		a.mixer_applied.connect(_firmar.bind(esq,apoios,a))
	tocar(b,"parado")
	return b

# As quatro patas não têm a mesma altura na pose de descanso. Medir a
# unha mais baixa de cada uma, em vez de afundar o animal inteiro.
static func _solas(esq: Skeleton3D, m: MeshInstance3D) -> Dictionary:
	var dados := m.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = dados[Mesh.ARRAY_VERTEX]
	var ossos: PackedInt32Array = dados[Mesh.ARRAY_BONES]
	var canais := ossos.size()/vertices.size()
	var nomes := PackedStringArray()
	var alturas := {}
	var bases: Array[Transform3D] = []
	for i in m.skin.get_bind_count():
		var id := m.skin.get_bind_bone(i)
		if id<0: id = esq.find_bone(m.skin.get_bind_name(i))
		bases.append(esq.get_bone_global_rest(id)*m.skin.get_bind_pose(i))
		nomes.append(str(esq.get_bone_name(id)).replace("ToeBase","Foot"))
	for i in vertices.size():
		var k := ossos[i*canais]
		var nome := nomes[k]
		if not nome.ends_with("Foot"): continue
		var h := (bases[k]*vertices[i]).y
		alturas[nome] = minf(alturas.get(nome,INF),h)
	var apoios := {}
	for i in esq.get_bone_count():
		var nome := str(esq.get_bone_name(i)).replace("ToeBase","Foot")
		if not alturas.has(nome): continue
		var pose := esq.get_bone_global_rest(i)
		pose.origin.y -= alturas[nome]
		apoios[i] = pose
	return apoios

static func _firmar(esq: Skeleton3D, apoios: Dictionary, a: AnimationPlayer) -> void:
	# A passada vem do rig. Conservar o deslocamento de cada pata,
	# apoiando a mais baixa e mantendo os dedos juntos no contato.
	if a.current_animation=="andar":
		var passos := {}
		var minimo := INF
		for i: int in apoios:
			if not str(esq.get_bone_name(i)).ends_with("Foot"): continue
			var passo := esq.get_bone_global_pose(i).origin-esq.get_bone_global_rest(i).origin
			passos[str(esq.get_bone_name(i))]=passo
			minimo=minf(minimo,passo.y)
		for i: int in apoios:
			var nome:=str(esq.get_bone_name(i)).replace("ToeBase","Foot")
			var passo: Vector3=passos.get(nome,Vector3.ZERO)
			passo.y=maxf(0.,passo.y-minimo-.018)
			var pose: Transform3D=apoios[i]
			pose.origin+=passo
			esq.set_bone_global_pose(i,pose)
		return
	for i: int in apoios:
		esq.set_bone_global_pose(i,apoios[i])

func tocar(b: Node3D, id: String, ritmo := 1., mistura := .18) -> void:
	var a: AnimationPlayer = animadores[b]
	a.speed_scale = ritmo
	if a.current_animation!=id: a.play(id,mistura)

func montar(pai: Node3D,j: Jogador,solo: RefCounted) -> void:
	j.set_collision_mask_value(3,true)
	mae = criar(pai,"mae_trex",solo.ponto(MAE),0)
	_volume(mae,"mae_trex")
	for item: Array in PASTO:
		var animal := criar(pai,item[0],solo.ponto(item[1]),item[2])
		var a: AnimationPlayer = animadores[animal]
		tocar(animal,"pastar",.77+.095*rebanho.size())
		a.seek(.18+rebanho.size()*.81,true)
		_volume(animal,item[0])
		rebanho.append(animal)

func _volume(animal: Node3D, nome: String) -> void:
	var h: float = PERFIS[nome][0]
	var xz: Array = PERFIS[nome][1]
	var contorno := PackedVector2Array()
	for i in range(0,xz.size(),2):
		var ponto := Vector2(xz[i],xz[i+1])
		for angulo: float in [-10.,0.,10.]:
			contorno.append(ponto.rotated(deg_to_rad(angulo)))
	var arco := Geometry2D.convex_hull(contorno)
	var margem := Geometry2D.offset_polygon(arco,.18,Geometry2D.JOIN_ROUND)[0]
	clareiras.append({"inv":animal.transform.affine_inverse(),"perfil":margem,"altura":h+.18})
	# Margem da cápsula do menino para alcançar a marca do reencontro.
	var fora := PackedVector2Array()
	for ponto in arco:
		for i in 24:
			fora.append(ponto+Vector2.from_angle(i*TAU/24.)*.14)
	var contorno_externo := Geometry2D.convex_hull(fora)
	var vertices := PackedVector3Array()
	for p in contorno_externo:
		vertices.append(Vector3(p.x,-1.1,p.y))
		vertices.append(Vector3(p.x,maxf(h,2.6),p.y))
	var corpo := StaticBody3D.new()
	corpo.name = "Espaco"
	corpo.collision_layer = 4
	animal.add_to_group("dinossauros_vale")
	var forma := CollisionShape3D.new()
	var casco := ConvexPolygonShape3D.new()
	casco.points = vertices
	forma.shape = casco
	corpo.add_child(forma)
	animal.add_child(corpo)

var relogio := 0.
func atualizar(pos: Vector3,dt: float):
	relogio+=dt
	for i in rebanho.size():
		var b := rebanho[i]
		var item: Array = PASTO[i]
		var eixo := Vector3(sin(item[2]),0,cos(item[2]))
		var centro := Vector3(item[1].x,item[3],item[1].y)
		var dist := pos.distance_to(centro)
		var perto := dist<(6.8 if i%2 else 4.1)
		var sentido := -signf((pos-centro).dot(eixo))
		var destino := centro+eixo*sentido*.67 if perto else centro
		var anda := b.position.distance_to(destino)>.004
		var direcao:=signf((destino-b.position).dot(eixo)) if anda else 1.
		b.position=b.position.move_toward(destino,.46*dt)
		var giro := clampf((pos-centro).dot(eixo.cross(Vector3.UP))*.044,-.12,.12)
		b.rotation.y=move_toward(b.rotation.y,item[2]-(giro if perto else .0),dt*.19)
		tocar(b,"andar" if anda else ("parado" if perto or sin(relogio*.52+i*2.)>.69 else "pastar"),direcao*(.72+i*.067),.32)


var bebe: Node3D
var passada: RefCounted

func filhote(j: Jogador) -> void:
	bebe = criar(j.corpo,"filhote_trex",Vector3.ZERO,PI)
	passada = preload("stride.gd").new(j,bebe,animadores[bebe])
	for m: MeshInstance3D in bebe.find_children("*","MeshInstance3D",true,false):
		m.layers = 2

func mover(j: Jogador,dt: float,em_cena: bool,chamando: bool,aproxima: bool) -> void:
	var nadando := j.estado==Jogador.Estado.NADANDO
	bebe.position.y = .06 if nadando else .0
	var anda := aproxima or (not em_cena and (not chamando or j.velocidade_plana>.22))
	passada.atualizar(dt,(j.is_on_floor() or em_cena) and not nadando,anda)
