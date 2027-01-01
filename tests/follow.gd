extends RefCounted
## O robô acompanha a mamãe até uma condição, dentro de um limite de quadros.

static func segue(robo, fim: Callable, limite: int, marca := "") -> bool:
	var k := 0
	while not fim.call() and k < limite:
		var a := Vector2(robo.p.volta.mae.position.x, robo.p.volta.mae.position.z)
		if Vector2(robo.m.position.x, robo.m.position.z).distance_to(a) > 2.2: robo.empurra(a)
		else: robo.larga()
		await robo.physics_frame; k += 1
		if marca != "" and k == 260: await robo.foto(marca)
	robo.larga(); return k < limite
