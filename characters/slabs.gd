extends RefCounted

# A cantaria avança 16,7 mm sobre o espelho. A rampa continua lisa para a física.
static func em_lance(ator:CharacterBody3D)->bool:
	var p:=ator.global_position
	if absf(p.x+7.)>1.8 or p.z< -10.6 or p.z>.65:return false
	var ray:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*.35,p-Vector3.UP*.75,ator.collision_mask,[ator.get_rid()])
	var hit:=ator.get_world_3d().direct_space_state.intersect_ray(ray)
	return not hit.is_empty() and hit.collider.has_meta("escadaria")

static func altura(z:float,preparo:float)->float:
	var fase:=clampf((.0167-z+preparo)*2.6,0.,26.)
	var indice:=floorf(fase)
	return 1.6225+.18*(indice+smoothstep(0.,preparo*2.6,fase-indice))

# O ponto mais baixo sobre cada piso é um vértice da bota ou o corte
# de uma de suas arestas pelo espelho. Antecipar o apoio antes da quina.
static func apoio_bota(pose:Transform3D,lado:float)->float:
	var pontos:=PackedVector3Array()
	var erguer:=0.
	for i in 8:
		var p:=pose*Vector3((.011 if i&1 else .124)*lado,-.003 if i&2 else .123,-.105 if i&4 else .12)
		erguer=maxf(erguer,altura(p.z,.041)-p.y)
		for bit:int in [1,2,4]:
			if not (i&bit):continue
			var q:=pontos[i-bit]
			var a:=p if p.z<q.z else q
			var b:=q if p.z<q.z else p
			if a.y<=b.y:continue
			var degrau:=maxi(0,ceili((.0167-b.z)*2.6))
			var corte:=.0167-degrau/2.6
			if degrau>=26 or corte<=a.z or corte>b.z:continue
			var y:=lerpf(a.y,b.y,(corte-a.z)/(b.z-a.z))
			erguer=maxf(erguer,1.6225+.18*(degrau+1)-y)
		pontos.append(p)
	return erguer
