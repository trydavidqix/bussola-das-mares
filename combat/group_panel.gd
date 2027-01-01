extends "res://combat/fight_texts.gd"

func indicado(p: Vector3) -> Vector2:
	var v: Vector3 = jogo.cam.to_local(p)
	var dir := Vector2(v.x,-v.y)
	if v.z>=0.:
		dir.y = maxf(.5,dir.y)
		dir = dir.normalized()*size.length()
	else: dir = jogo.cam.unproject_position(p)*size/get_viewport_rect().size-size*.5
	var borda := size*.5-Vector2(46,57)
	return size*.5+dir/maxf(1.,maxf(absf(dir.x)/borda.x,absf(dir.y)/borda.y))
