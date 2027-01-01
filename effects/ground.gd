extends Node3D
## Uma instância por mundo. Chamar ligar depois de vestir a dupla.
## Para uma criatura, chamar impacto_grande no instante do contato.

signal passo(ator: CharacterBody3D, perna: int, lado: int, ponto: Vector3,
		frente: Vector3, piso: StringName, intensidade: float)
signal efeito(acao: StringName, piso: StringName, ponto: Vector3, intensidade: float)

const Mapa := preload("res://effects/map.gd")
const Materiais := preload("res://effects/materials.gd")
const Terreno := preload("res://effects/terrain.gd")
const Piso := preload("res://effects/floor.gd")
const Assentar := preload("res://effects/settle.gd")
const Poeira := preload("res://effects/dust.gd")
const Folhas := preload("res://effects/leaves.gd")
const MARES := ["res://wildlife/sky/tide.gdshader", "res://wildlife/sky/tide.gdshader", "res://art/shaders/sea.gdshader"]

var ligado := true
var som_impacto := true
var _gesto_soou := false
var modo_calmo := false:
	set(valor):
		modo_calmo = valor
		poeira.calmo = valor
var menino: CharacterBody3D
var mico: CharacterBody3D
var piso := Piso.new()
var mapa := Mapa.new()
var materiais := Materiais.new()
var poeira := Poeira.new()
var plantas := Folhas.new()
var apoios: Array[Assentar] = []
var compressao := 0.
var pousando := 0.
var _triangulo: ArrayMesh
var _ultimo := Vector3.INF
var _vel := Vector3.ZERO
var _resto := 0.
var _modo := &""
var _trava := 0.
var _no_solo := false
var _assentos: Array[Dictionary] = []
var _pendente := false
var _faces := {}

func ligar(mundo: Node3D, jogador: CharacterBody3D, companheiro: CharacterBody3D = null) -> void:
	name = "EfeitosDeChao"
	menino = jogador
	mico = companheiro
	mundo.add_child(self)
	top_level = true
	global_transform = Transform3D.IDENTITY
	process_physics_priority = 80
	process_priority = 80
	piso.preparar(mundo,[jogador,companheiro])
	mapa.preparar(self)
	mapa.centrar(menino.global_position)
	_triangulo = Terreno.triangulo()
	poeira.preparar(self,piso)
	plantas.preparar(materiais,mapa)
	_observar(menino,false)
	if is_instance_valid(mico): _observar(mico,true)
	menino.saltou.connect(_salto)
	menino.pousou.connect(_pouso)
	menino.mudou_estado.connect(_estado)
	for no in get_tree().root.find_children("*","GeometryInstance3D",true,false):
		_registrar(no)
	get_tree().node_added.connect(_novo)

func _observar(corpo: CharacterBody3D, pequeno: bool) -> void:
	for mod in corpo.find_children("*","SkeletonModifier3D",true,false):
		if not "pernas" in mod or not mod.name=="Apoio": continue
		for a in apoios:
			if is_instance_valid(a) and a.apoio==mod: return
		var assento := Assentar.new()
		assento.ligar(self,corpo,mod,pequeno)
		apoios.append(assento)
		return

func _novo(no: Node) -> void:
	if no is GeometryInstance3D:
		_registrar_id.call_deferred(no.get_instance_id())
	elif no is SkeletonModifier3D and no.name=="Apoio":
		if menino.is_ancestor_of(no): _observar.call_deferred(menino,false)
		elif is_instance_valid(mico) and mico.is_ancestor_of(no): _observar.call_deferred(mico,true)

func _registrar_id(id: int) -> void:
	if is_instance_id_valid(id):
		_registrar(instance_from_id(id) as Node)

func _registrar(no: Node) -> void:
	if not is_instance_valid(no) or not no.is_inside_tree() or not is_inside_tree(): return
	if no.get_viewport()!=get_viewport() or no.is_queued_for_deletion(): return
	var material := no.material_override as ShaderMaterial
	if not material and no is MeshInstance3D and no.mesh and no.mesh.get_surface_count():
		material = no.get_active_material(0) as ShaderMaterial
	if not material or not material.shader: return
	var nome := material.shader.resource_path
	if no is MeshInstance3D and nome in MARES:
		piso.agua(no)
	elif no is MeshInstance3D and Materiais.PISOS.has(nome):
		var id := no.get_instance_id()
		if _faces.has(id): return
		var t := Terreno.new()
		if t.preparar(no,mapa,materiais,_triangulo):
			piso.terrenos.append(t)
			_faces[id] = t
			no.tree_exiting.connect(_remover.bind(id),CONNECT_ONE_SHOT)
	elif Folhas.TIPOS.has(nome):
		plantas.incluir(no,material)

func _remover(id: int) -> void:
	if not _faces.has(id): return
	var t: Terreno = _faces[id]
	piso.terrenos.erase(t)
	_faces.erase(id)
	for i in range(mapa.marcas.size()-1,-1,-1):
		if mapa.marcas[i].chao==t: mapa.marcas.remove_at(i)
	mapa.alterado = true

func _exit_tree() -> void:
	if get_tree().node_added.is_connected(_novo): get_tree().node_added.disconnect(_novo)
	for a in apoios:
		if is_instance_valid(a): a.queue_free()
	for t in piso.terrenos:
		t.restaurar()
	plantas.restaurar()

func _estado(_valor: int) -> void:
	if not menino.is_on_floor():
		_trava = 0.
		_modo = &""

func _salto() -> void:
	if not ligado or not (menino.is_on_floor() or _no_solo): return
	var d := piso.consultar(menino.global_position,.22,.21)
	if not d.is_empty(): _emitir(&"salto",d,_vel.normalized(),.82)
	_no_solo = false

func _pouso(forca: float) -> void:
	if not ligado or forca<1.6: return
	var d := piso.consultar(menino.global_position,.21,.24)
	if d.is_empty(): return
	pousando = .16
	compressao = _fundura(d.tipo,false)
	var peso := clampf(forca/9.,.25,1.35)
	if _moldavel(d) and forca>=4.:
		var raio := .29+.21*peso
		_marca(d,Vector2.DOWN,raio*4.8,raio*4.8,Mapa.QUEDA,peso,9.)
		plantas.empurrar(d.p,raio,peso*.76)
	_emitir(&"queda",d,_vel.normalized(),peso)

static func _moldavel(d: Dictionary) -> bool:
	return d.chao!=null and d.tipo not in [Piso.MADEIRA,Piso.PEDRA,Piso.AGUA]

static func _fundura(tipo: StringName, pequeno: bool) -> float:
	var escala := .43 if pequeno else 1.
	if tipo==Piso.SECA: return .031*escala
	if tipo==Piso.UMIDA: return .041*escala
	if tipo in [Piso.TERRA,Piso.RELVA,Piso.CAMINHO]: return .006*escala
	return 0.

func _marca(d: Dictionary, rumo: Vector2, largura: float, comprimento: float,
		tipo: int, peso: float, vida: float, lado := 1) -> Dictionary:
	var fator := 1.
	if d.tipo==Piso.RELVA: fator = .35
	elif d.tipo==Piso.TERRA: fator = .53
	elif d.tipo==Piso.CAMINHO: fator = .29
	if tipo==Mapa.PESO: fator = maxf(fator,.84)
	var umida: bool = d.tipo==Piso.UMIDA
	return mapa.marcar(d.chao,d.p,rumo,largura,comprimento,tipo,peso*fator,
		vida if d.tipo in [Piso.SECA,Piso.UMIDA] else vida*.58,lado,umida)

## Chamado pelo último modificador apenas na transição de cada apoio.
func pisar(ator: CharacterBody3D, c: Dictionary, perna: int, lado: int, pequeno: bool) -> bool:
	if not ator.is_on_floor() or not ligado: return false
	var d := piso.consultar(c.ponto,.085,.09)
	if d.is_empty(): return false
	c.tipo = d.tipo
	c.altura = d.p.y
	c.profundidade = _fundura(d.tipo,pequeno)
	c.marca = {}
	var frente: Vector3 = c.frente.normalized()
	var v := ator.velocity.slide(Vector3.UP).length()
	var intensidade := clampf(v/5.6,.29,1.16)
	if _moldavel(d):
		var tipo := Mapa.UMIDA if d.tipo==Piso.UMIDA else Mapa.SOLA
		if pequeno: tipo = Mapa.PATA
		var centro: Vector3 = d.p-frente*(.009 if pequeno else .0515)
		var eixo := Vector2(frente.x,frente.z)
		var info := d.duplicate()
		info.p = centro
		c.marca = _marca(info,eixo,.131 if pequeno else .241,.17 if pequeno else .334,
			tipo,.52 if pequeno else .91,7. if pequeno else 12.,lado)
	passo.emit(ator,perna,lado,c.ponto,frente,d.tipo,intensidade)
	if v>.33 and (pequeno or pousando<=0.):
		_emitir(&"mico" if pequeno else &"passo",d,frente,intensidade)
	return true

func _emitir(acao: StringName, d: Dictionary, rumo: Vector3, peso: float, raio := 0.) -> void:
	efeito.emit(acao,d.tipo,d.p,peso)
	# Cada arrasto gera v?rias marcas visuais, mas s? um in?cio aud?vel.
	var gesto := acao in [&"rolar",&"travar"]
	if not (gesto and _gesto_soou) and (acao != &"impacto" or som_impacto):
		var evento := String(acao)
		if acao == &"passo": evento = "correr" if peso > .68 else "andar"
		if acao == &"impacto": evento = "queda"
		if acao not in [&"salto",&"rolar"]: evento += "_" + String(d.tipo)
		SomDaCena.tocar(evento,d.p,-7.0 if acao == &"mico" else -2.0)
		if gesto: _gesto_soou = true
	poeira.lancar(acao,d,rumo,peso,raio)

func rolando() -> bool:
	return "rolando" in menino and menino.rolando

func _physics_process(dt: float) -> void:
	if not ligado or not is_instance_valid(menino): return
	var pos := menino.global_position
	var vel := menino.velocity.slide(Vector3.UP)
	var no_piso := menino.is_on_floor() and menino.collision_mask!=0
	var delta := pos-_ultimo
	var distancia := delta.slide(Vector3.UP).length()
	if not no_piso or distancia>.72 or not _no_solo:
		_modo = &""
		_trava = 0.
	else:
		_trava = maxf(0.,_trava-dt)
		if _vel.length()>3.3 and (_vel-vel).dot(_vel.normalized())>dt*14.:
			_trava = .16
		var freia: bool = menino.get_meta(&"freia",false)==true or _trava>0.
		var modo := &"rolar" if rolando() else (&"travar" if freia else &"")
		if _modo!=modo:
			_gesto_soou = false
			_resto = 0.
			_modo = modo
		if _modo!=&"" and distancia>.002:
			var passo_m := .237 if rolando() else .13
			var eixo := delta.slide(Vector3.UP).normalized()
			while _resto<=distancia:
				_arrastar(_ultimo.lerp(pos,_resto/distancia),eixo,rolando())
				_resto += passo_m
			_resto -= distancia
	_ultimo = pos
	_no_solo = no_piso
	_vel = vel

func _arrastar(pos: Vector3, eixo: Vector3, rolo: bool) -> void:
	var d := piso.consultar(pos,.21,.26)
	if d.is_empty(): return
	compressao = _fundura(d.tipo,false)
	if _moldavel(d):
		var rumo := Vector2(eixo.x,eixo.z)
		if rolo:
			_marca(d,rumo,.89,.92,Mapa.ROLO,.68,10.)
		else:
			for lado in [-1,1]:
				var r := d.duplicate()
				r.p += eixo.cross(Vector3.UP)*(.092*lado)
				_marca(r,rumo,.226,.59,Mapa.FREIO,.53,10.,lado)
	_emitir(_modo,d,eixo,.89 if rolo else .81)

## Posição no solo, raio da base em metros, força relativa (1 é um impacto
## inteiro). O quarto argumento opcional é só o nó visual, com pivô já no
## repouso. A função não move um corpo físico e não depende de combate.
func impacto_grande(posicao: Vector3, raio: float, forca: float, visual: Node3D = null) -> void:
	if not ligado or raio<=0. or forca<=0.: return
	var d := piso.consultar(posicao,.56,.81)
	if d.is_empty(): return
	var tamanho := clampf(raio,.24,2.52)
	var carga := clampf(forca,.22,1.4)
	if _moldavel(d):
		var impacto := _marca(d,Vector2.DOWN,tamanho*4.8,tamanho*4.8,Mapa.PESO,carga,38.)
		d.pressao = impacto.peso
	plantas.empurrar(d.p,tamanho,carga)
	if is_instance_valid(visual) and not visual is PhysicsBody3D:
		# A sola acompanha o fundo rebaixado e comprime a camada solta.
		var fundo: float = .09854*d.pressao+.0405*carga if _moldavel(d) else 0.
		for anterior in _assentos:
			if anterior.no==visual:
				visual.position.y = anterior.y
				_assentos.erase(anterior)
				break
		_assentos.append({no=visual,y=visual.position.y,tempo=mapa.tempo,
			fundo=fundo,carga=carga,duracao=38. if d.tipo in [Piso.SECA,Piso.UMIDA] else 22.04})
	_emitir(&"impacto",d,Vector3.ZERO,carga,tamanho)

func _assentar() -> void:
	for i in range(_assentos.size()-1,-1,-1):
		var a := _assentos[i]
		if not is_instance_valid(a.no):
			_assentos.remove_at(i)
			continue
		var t: float = mapa.tempo-a.tempo
		var comprime := 1.-exp(-t*18.)*cos(t*27.)
		var cede: float = a.fundo*comprime*(1.-smoothstep(.15,1.,t/a.duracao))
		a.no.position.y = a.y-cede-.053*a.carga*sin(t*24.)*exp(-t*9.)
		if t>=a.duracao:
			a.no.position.y = a.y
			_assentos.remove_at(i)

func _process(dt: float) -> void:
	if not is_instance_valid(menino): return
	if not ligado:
		if not mapa.marcas.is_empty() or poeira.ativas()>0:
			limpar()
		return
	piso.sincronizar()
	pousando = maxf(0.,pousando-dt)
	mapa.avancar(dt,piso.onda)
	mapa.centrar(menino.global_position)
	poeira.avancar(dt)
	_assentar()
	# Uma única publicação depois da IK e dos sinais deste quadro.
	if not _pendente:
		_pendente = true
		_publicar.call_deferred()

func _publicar() -> void:
	_pendente = false
	if not is_inside_tree(): return
	mapa.desenhar()
	for t in piso.terrenos: t.atualizar(mapa)
	plantas.atualizar()
	if is_instance_valid(menino) and poeira.ar.vivos:
		poeira.ar.material.set_shader_parameter("menino",menino.global_position)
	poeira.desenhar()

func limpar() -> void:
	for a in apoios:
		if is_instance_valid(a): a.soltar()
	for a in _assentos:
		if is_instance_valid(a.no): a.no.position.y = a.y
	_assentos.clear()
	_ultimo = Vector3.INF
	_trava = 0.
	_modo = &""
	compressao = 0.
	pousando = 0.
	mapa.limpar()
	plantas.limpar()
	poeira.limpar()
	_publicar()
