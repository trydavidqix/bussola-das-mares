extends "res://world/dad_workshop/matter.gd"
## Sobrebatente móvel. A porta da rua continua na malha original atrás do vão escuro.
const PE := Vector3(14.23, 1.98, .241)
var base := Node3D.new()
var folha := Node3D.new()
var chave := Node3D.new()
var lingueta := Node3D.new()
var camera := Camera3D.new()
var espia: SubViewport
var visor: MeshInstance3D
var interior: Camera3D

func montar(raiz: Node3D) -> void:
	var era_r: bool = redondo
	var era_t: float = torto
	redondo = true
	torto = 0.0
	# Material compartilhado das 4 malhas da porta externa (madeira com veio, ferro martelado e latão).
	var mat_porta := ShaderMaterial.new()
	mat_porta.shader = preload("door.gdshader")
	mat = mat_porta

	raiz.add_child(base)
	base.name = "Entrada"
	base.position = PE
	base.add_child(camera)
	camera.near = .04
	base.add_child(folha)
	folha.position = X * .713
	folha.add_child(chave)
	folha.add_child(lingueta)

	# --- 1. Aro / batente azul com madeira chanfrada, molduras, sapatas e cravos ---
	mat_id = MAT_MADEIRA
	# Ombreiras laterais com rebaixo interno e moldura frontal chanfrada.
	for lado in [-1, 1]:
		var sl: float = float(lado)
		eixo_grao = 1
		caixa(Vector3(.795 * sl, 1.064, -.06), Vector3(.158, 2.13, .265), AZ, .018)
		# Friso frontal moldurado ao longo do batente (bem visível no close-up 9-chave.jpg!).
		caixa(Vector3(.828 * sl, 1.08, .085), Vector3(.076, 1.96, .042), variar(AZ, 1.09), .010)
		caixa(Vector3(.755 * sl, 1.08, .062), Vector3(.052, 2.04, .036), variar(AZ, .88), .008)
		# Sapata robusta chanfrada na base do batente.
		caixa(Vector3(.788 * sl, .154, .095), Vector3(.192, .312, .118), ANIL, .022)
		caixa(Vector3(.788 * sl, .318, .092), Vector3(.176, .042, .105), variar(AZ, 1.12), .008)
		# Pinos/cravos de ferro no encontro com a verga.
		mat_id = MAT_FERRO
		bola(Vector3(.795 * sl, 2.16, .115), Vector3(.018, .018, .012), FERRO, 7)
		mat_id = MAT_MADEIRA
	# Verga superior com cornija escalonada chanfrada.
	eixo_grao = 0
	caixa(Vector3(0.0, 2.176, -.03), Vector3(1.85, .18, .245), AZ, .020)
	caixa(Vector3(0.0, 2.288, .015), Vector3(1.99, .082, .275), variar(AZ, 1.14), .016)
	caixa(Vector3(0.0, 2.105, .095), Vector3(1.72, .052, .042), ANIL, .009)
	# Fundo escuro atrás da folha.
	mat_id = MAT_FERRO
	mat_ao = .35
	caixa(Vector3(0.0, 1.06, -.035), Vector3(1.45, 2.127, .029), "180f19")
	mat_ao = 1.0
	mat_id = MAT_AUTO
	juntar(base, "Aro")

	# A face atrás da folha recebe uma vista real da oficina, renderizada só ao abrir.
	visor = MeshInstance3D.new()
	visor.position = Vector3(0.0, 1.062, -.014)
	visor.mesh = QuadMesh.new()
	visor.mesh.size = Vector2(1.43, 2.117)
	visor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visor.hide()
	base.add_child(visor)

	# --- 2. Folha da porta: 8 tábuas chanfradas com veio vertical, cintas forjadas, fechadura e argola ---
	local(-X * .713 + Z * .047)
	# Fundo escuro nas frestas entre tábuas.
	mat_id = MAT_MADEIRA
	mat_ao = .42
	caixa(Vector3(0.0, 1.063, -.042), Vector3(1.421, 2.11, .034), ANIL)
	mat_ao = 1.0
	# 8 tábuas verticais individuais com chanfro rolado, variação sutil de espessura e veio único.
	var tons_p: Array[float] = [.92, 1.04, .96, 1.08, .90, 1.03, .95, 1.05]
	for i in 8:
		var tx: float = (float(i) - 3.5) * .177
		var dz_t: float = .003 * sin(float(i) * 2.3)
		mat_seed = 7.0 + float(i) * 9.7
		auto_seed = false
		eixo_grao = 1
		caixa(Vector3(tx, 1.063, dz_t), Vector3(.164, 2.117, .086), variar("a3402c", tons_p[i]), .013)
		auto_seed = true
	# Travessas internas escuras + cintas longas de ferro martelado com dobradiças e rebites.
	for a_y in [.29, 1.87]:
		mat_id = MAT_MADEIRA
		eixo_grao = 0
		caixa(Vector3(0.0, a_y, .048), Vector3(1.435, .148, .036), variar("a3402c", .68), .012)
		# Cinta longa de ferro martelado biselada.
		mat_id = MAT_FERRO
		caixa(Vector3(.02, a_y, .076), Vector3(1.37, .122, .042), FERRO, .013)
		# Ponta esquerda forjada em seta/florão chanfrado.
		caixa(Vector3(-.665, a_y, .078), Vector3(.085, .152, .044), FERRO, .014)
		# Arruelas de ferro e cravos/rebites de latão abaulados ao longo da cinta.
		for i in 6:
			var rx: float = (float(i) - 2.5) * .229
			mat_id = MAT_FERRO
			local(Vector3(rx, a_y, .094), Basis(X, PI * .5))
			torno(O, [0.0, .027, .009, .024], "484455", 10)
			volta()
			mat_id = MAT_OURO
			bola(Vector3(rx, a_y, .107), Vector3(.021, .021, .016), OURO if i % 2 == 0 else "d08c38", 10)
		# Dobradiça cilíndrica torneada no lado direito com remates esféricos.
		mat_id = MAT_FERRO
		torno(Vector3(.709, a_y - .118, .058), [
			0.0, .022,
			.018, .046,
			.055, .048,
			.118, .044,
			.181, .048,
			.218, .046,
			.236, .022,
		], FERRO, 14)
		mat_id = MAT_OURO
		bola(Vector3(.709, a_y - .124, .058), Vector3.ONE * .026, "c48331", 8)
		bola(Vector3(.709, a_y + .124, .058), Vector3.ONE * .026, "c48331", 8)

	# --- 3. Conjunto da fechadura (mega close-up em 9-chave.jpg!) ---
	mat_id = MAT_FERRO
	# Chapa horizontal traseira do ferrolho biselada (chanfro proporcional à espessura, sem risquinhos de canto).
	caixa(Vector3(-.356, 1.044, .062), Vector3(.69, .128, .048), FERRO, .008)
	# Espelho / caixa da fechadura com moldura dupla chanfrada limpa.
	caixa(Vector3(-.413, .922, .086), Vector3(.345, .375, .052), FERRO, .010)
	caixa(Vector3(-.413, .922, .112), Vector3(.308, .338, .036), "3d394a", .008)
	# 4 cravos forjados de latão com arruelas nos cantos da caixa da fechadura.
	for i in [-1, 1]:
		for j in [-1, 1]:
			var cx: float = -.413 + float(i) * .116
			var cy: float = .922 + float(j) * .126
			mat_id = MAT_FERRO
			local(Vector3(cx, cy, .128), Basis(X, PI * .5))
			torno(O, [0.0, .026, .009, .024], "4d495a", 6)
			volta()
			mat_id = MAT_OURO
			bola(Vector3(cx, cy, .142), Vector3(.018, .018, .015), OURO, 10)
	# Duas pontes / olhais forjados em arco abraçando a barra do ferrolho (extrudados limpos sem torção!).
	mat_id = MAT_FERRO
	for s in [-1, 1]:
		var ox: float = -.413 + float(s) * .198
		# Abas superior e inferior presas na chapa da fechadura com rebites de latão.
		for sy in [-1, 1]:
			var oy: float = 1.048 + float(sy) * .076
			caixa(Vector3(ox, oy, .126), Vector3(.082, .036, .042), "423e50", .008)
			mat_id = MAT_OURO
			bola(Vector3(ox, oy, .149), Vector3(.012, .012, .010), "c48331", 8)
			mat_id = MAT_FERRO
		# Ponte semicircular forjada ao redor do eixo da barra (y = 1.048, z = .182) com folga real.
		_ponte_ferrolho(ox, 1.048, .182, .124, .048, .072, .072, "494558")
	# Escudo / bocal da fechadura em latão torneado super suave (32x12) + rasgo clássico de fechadura!
	mat_id = MAT_OURO
	aro_suave(Vector3(-.413, .916, .146), .068, .017, 32, 12)
	aro_suave(Vector3(-.413, .916, .134), .084, .009, 28, 8)
	# Buraco da fechadura escuro rente à face interna (círculo no eixo exato da chave y=.939 + rasgo).
	mat_id = MAT_FERRO
	mat_ao = .22
	local(Vector3(-.413, .939, .129), Basis(X, PI * .5))
	torno(O, [0.0, .033, .008, .033], "12101a", 16)
	volta()
	caixa(Vector3(-.413, .894, .133), Vector3(.024, .062, .008), "12101a", .002)
	mat_ao = 1.0

	# --- 4. Puxador / Argola de latão à direita (roseta torneada, alça e argola suave) ---
	mat_id = MAT_OURO
	# Roseta ornamental com degraus concêntricos e 4 mini-rebites.
	local(Vector3(.40, 1.055, .048), Basis(X, PI * .5))
	torno(O, [
		0.0, .088,
		.014, .086,
		.022, .072,
		.034, .068,
		.044, .048,
		.056, .036,
	], "d08c38", 20)
	volta()
	for k in 4:
		var ang_r: float = float(k) * PI * .5 + PI * .25
		bola(Vector3(.40 + cos(ang_r) * .066, 1.055 + sin(ang_r) * .066, .068), Vector3(.011, .011, .009), OURO, 8)
	# Suporte/olhal horizontal abraçando o topo da argola e ligando-a firmemente à roseta.
	local(Vector3(.40, 1.055, .092), Basis(X, PI * .5))
	torno(O, [0.0, .028, .032, .022, .042, .014], "c48331", 12)
	volta()
	bola(Vector3(.40, 1.055, .122), Vector3(.030, .030, .026), "f6c361", 12)
	# Argola grossa torneada suave (engrossada embaixo na pega).
	aro_suave(Vector3(.40, .962, .122), .092, .019, 28, 12, .005)
	volta()
	mat_id = MAT_AUTO
	juntar(folha, "Tabuas")

	# --- 5. Ferrolho móvel em aço forjado com colarinhos e pomo torneado de latão ---
	mat_id = MAT_FERRO
	local(O, Basis(Z, -PI * .5))
	torno(O, [
		-.395, .032,
		-.380, .041,
		-.32, .041,
		-.30, .046,
		-.27, .041,
		.18, .041,
		.20, .046,
		.23, .039,
	], "9b8790", 18)
	# Ponta esquerda chanfrada do ferrolho.
	torno(O, [-.410, .018, -.395, .034], "797381", 14)
	# Maçaneta / pomo torneado de latão na extremidade direita.
	mat_id = MAT_OURO
	torno(O, [
		.225, .038,
		.245, .054,
		.272, .066,
		.302, .064,
		.322, .046,
		.332, .020,
	], "f6c361", 18)
	torno(O, [.205, .049, .228, .049], "c48331", 16)
	volta()
	mat_id = MAT_AUTO
	juntar(lingueta, "Ferrolho")

	# --- 6. Chave de latão artesanal (super suave no close-up de 9-chave.jpg!) ---
	mat_id = MAT_OURO
	# Haste cilíndrica suave (16 lados) + 2 colarinhos ornamentais torneados.
	local(O, Basis(X, PI * .5))
	torno(O, [
		-.068, .018,
		-.058, .023,
		.022, .023,
		.032, .038,
		.048, .038,
		.058, .024,
		.152, .024,
		.164, .040,
		.182, .040,
		.196, .026,
	], OURO, 16)
	volta()
	# Cabeça da chave em arco suave com 3 lóbulos torneados (trevo) e hastes internas.
	aro_suave(Vector3(0.0, 0.0, .262), .088, .015, 30, 12)
	for i in [-1, 1]:
		var si: float = float(i)
		bola(Vector3(.092 * si, 0.0, .262), Vector3(.027, .024, .025), "d08c38", 12)
		tubo(Vector3(0.0, 0.0, .178), Vector3(.072 * si, -.042, .260), .013, "c58332", 10, .011)
	bola(Vector3(0.0, .091, .262), Vector3(.024, .024, .024), "d08c38", 12)
	# Palhetão (dentes chanfrados da chave).
	for i in 2:
		caixa(Vector3(0.0, -.038, -.050 + float(i) * .038), Vector3(.018, .056, .022), OURO, .004)
	caixa(Vector3(0.0, -.024, -.031), Vector3(.016, .026, .056), "d08c38", .003)
	mat_id = MAT_AUTO
	juntar(chave, "Chave")

	redondo = era_r
	torto = era_t
	animar(0.0)

## Anel toroidal com normais suaves (_lisos), ideal para close-ups de latão (bocal, argola e chave).
func aro_suave(p: Vector3, r: float, l: float, segs := 28, lados := 12, engrossa_baixo := 0.0) -> void:
	var an_pts := []
	var an_nrm := []
	for i in segs:
		var ang: float = TAU * float(i) / float(segs)
		var fora := Vector3(cos(ang), sin(ang), 0.0)
		var ll: float = l + engrossa_baixo * maxf(0.0, -sin(ang))
		var fatia_p := []
		var fatia_n := []
		for j in lados:
			var u: float = TAU * float(j) / float(lados)
			var n_v: Vector3 = (fora * cos(u) + Z * sin(u)).normalized()
			fatia_p.append(p + fora * r + n_v * ll)
			fatia_n.append(n_v)
		an_pts.append(fatia_p)
		an_nrm.append(fatia_n)
	for i in segs:
		var ni: int = (i + 1) % segs
		var p0a: Array = an_pts[i]
		var p1a: Array = an_pts[ni]
		var n0a: Array = an_nrm[i]
		var n1a: Array = an_nrm[ni]
		for j in lados:
			var nj: int = (j + 1) % lados
			var v0: Vector3 = p0a[j]
			var v1: Vector3 = p1a[j]
			var v2: Vector3 = p1a[nj]
			var v3: Vector3 = p0a[nj]
			var gn: Vector3 = ((n0a[j] as Vector3) + (n1a[j] as Vector3) + (n1a[nj] as Vector3) + (n0a[nj] as Vector3)).normalized()
			var fj: float = float(j) / float(lados)
			var c_t: String = "d08c38" if fj >= .33 and fj <= .67 else "f6c361"
			_lisos = [n0a[j], n1a[j], n1a[nj], n0a[nj]]
			face([v0, v1, v2, v3], c_t, gn)
	_lisos = []

## Ponte/olhal de ferro forjado extrudado no plano YZ (largura w em X) abraçando o ferrolho sem torção.
func _ponte_ferrolho(ox: float, cy: float, cz: float, z_base: float, ri: float, re: float, w: float, c_cor: Variant) -> void:
	var hw: float = w * .5
	var n_seg := 10
	var pin: Array[Vector3] = []
	var pex: Array[Vector3] = []
	var nrm: Array[Vector3] = []
	# Perna inferior saindo da chapa até o início do arco.
	pin.append(Vector3(0.0, cy - ri, z_base))
	pex.append(Vector3(0.0, cy - re, z_base))
	nrm.append(-Y)
	for i in n_seg + 1:
		var ang: float = lerpf(-PI * .5, PI * .5, float(i) / float(n_seg))
		var dir := Vector3(0.0, sin(ang), cos(ang))
		pin.append(Vector3(0.0, cy, cz) + dir * ri)
		pex.append(Vector3(0.0, cy, cz) + dir * re)
		nrm.append(dir)
	# Perna superior voltando do arco até a chapa.
	pin.append(Vector3(0.0, cy + ri, z_base))
	pex.append(Vector3(0.0, cy + re, z_base))
	nrm.append(Y)
	var c_esc: Color = variar(c_cor, .82)
	var c_claro: Color = variar(c_cor, 1.08)
	var x0: Vector3 = X * (ox - hw)
	var x1: Vector3 = X * (ox + hw)
	for i in pin.size() - 1:
		var a_in: Vector3 = pin[i]
		var b_in: Vector3 = pin[i + 1]
		var a_ex: Vector3 = pex[i]
		var b_ex: Vector3 = pex[i + 1]
		var na: Vector3 = nrm[i]
		var nb: Vector3 = nrm[i + 1]
		var nm: Vector3 = (na + nb).normalized()
		# Face externa curva suave (com chanfro visual pela normal suave).
		_lisos = [na, na, nb, nb]
		face([x0 + a_ex, x1 + a_ex, x1 + b_ex, x0 + b_ex], c_claro if nm.y > .35 else c_cor, nm)
		# Face interna voltada para a barra do ferrolho.
		_lisos = [-na, -na, -nb, -nb]
		face([x0 + a_in, x1 + a_in, x1 + b_in, x0 + b_in], c_esc, -nm)
		_lisos = []
		# Laterais esquerda (-X) e direita (+X).
		face([x0 + a_in, x0 + a_ex, x0 + b_ex, x0 + b_in], c_cor, -X)
		face([x1 + a_in, x1 + a_ex, x1 + b_ex, x1 + b_in], c_cor, X)

func ver_sala(sala: Node3D) -> void:
	if DisplayServer.get_name() == "headless": return
	if not espia:
		espia = SubViewport.new()
		espia.size = Vector2i(416, 616)
		espia.render_target_update_mode = SubViewport.UPDATE_DISABLED
		base.add_child(espia)
		interior = Camera3D.new()
		interior.fov = 65.0
		interior.near = .04
		interior.far = 27.0
		interior.environment = sala.ambiente
		espia.add_child(interior)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_texture = espia.get_texture()
		m.albedo_color = Color(.67, .61, .58)
		visor.material_override = m
	interior.position = sala.to_global(Vector3(3.21, 1.353, 3.239))
	interior.look_at(sala.to_global(Vector3(2.146, 1.102, -2.628)))
	interior.current = true
	interior.reset_physics_interpolation()
	visor.show()
	espia.render_target_update_mode = SubViewport.UPDATE_ONCE

func animar(t: float) -> void:
	if t <= 0.0: visor.hide()
	var entra := smoothstep(.18, .736, t)
	var gira := smoothstep(.74, 1.371, t)
	var abre := smoothstep(1.58, 3.54, t)
	chave.position = Vector3(-1.126, .939, .224 + (1.0 - entra) * .41)
	chave.rotation.z = lerpf(-.36, 0.0, entra) - gira * PI * .52
	chave.visible = t > .12 and t < 1.712
	chave.scale = Vector3.ONE * maxf(.001, smoothstep(.12, .336, t) * (1.0 - smoothstep(1.443, 1.712, t)))
	lingueta.position = Vector3(-1.126 + .23 * smoothstep(1.18, 1.57, t), 1.048, .229)
	folha.rotation.y = 1.589 * abre

func enquadrar(t: float) -> void:
	var aberto := smoothstep(1.39, 3.647, t)
	var foco := Vector3(-.45, .971, .357).lerp(Vector3(-.086, 1.0, .08), aberto)
	var olho := Vector3(-1.153, 1.195, 1.269).lerp(Vector3(-.79, 1.61, 4.244), aberto)
	camera.position = olho
	camera.look_at(base.to_global(foco))
	camera.fov = lerpf(38.0, 43.0, aberto)
