extends RefCounted

const Mapa := preload("res://effects/map.gd")
const Materiais := preload("res://effects/materials.gd")
const DOBRA := preload("res://effects/fold.gdshaderinc")
const TIPOS := {
	"res://world/hamlet/grass.gdshader":
		"VERTEX += fx_dobra(pe,UV.y,clamp(h*3.8,0.,1.));",
	"res://art/shaders/grass.gdshader":
		"VERTEX += inverse(mat3(MODEL_MATRIX))*fx_dobra(raiz,h,1.);",
	"res://world/village/village_leaves.gdshader":
		"VERTEX += fx_dobra(p,UV.y,COLOR.a);",
	"res://world/nature/plant.gdshader":
		"if (!rigido && !mar) VERTEX += inverse(mat3(MODEL_MATRIX))*fx_dobra(q,alto,1.);",
}

var _mapa: Mapa
var _materiais: Materiais
var _originais := {}
var _por_tinta := {}
var _choque := Vector4.ZERO
var _forca := 0.
var _ultima := -1
var _carga := 0.

func preparar(materiais: Materiais, mapa: Mapa) -> void:
	_materiais = materiais
	_mapa = mapa

func incluir(no: GeometryInstance3D, tinta: ShaderMaterial) -> void:
	var id := no.get_instance_id()
	if _originais.has(id): return
	if not _por_tinta.has(tinta):
		var v := _materiais.variante(tinta,DOBRA.code,"",TIPOS[tinta.shader.resource_path])
		if not v: return
		v.set_shader_parameter("fx_mapa",_mapa.vp.get_texture())
		v.set_shader_parameter("fx_janela",_mapa.retangulo())
		# A variante precisa passar pela fila de desenho na carga.
		# Sem pressão e sem impulso, o deslocamento é zero.
		_ultima = -1
		_por_tinta[tinta] = {variante=v,usos=0}
	_por_tinta[tinta].usos += 1
	# Na ilha a relva divide a malha com o canteiro. Só a superfície
	# consultada por ground.gd deve receber a variante da relva.
	var malha := no as MeshInstance3D
	var parcial := malha != null and not no.material_override and malha.mesh != null and malha.mesh.get_surface_count() > 1
	var anterior := malha.get_surface_override_material(0) if parcial else no.material_override
	_originais[id] = {no=no,anterior=anterior,tinta=tinta,parcial=parcial}
	if parcial:
		malha.set_surface_override_material(0,_por_tinta[tinta].variante)
	else:
		no.material_override = _por_tinta[tinta].variante
	no.tree_exiting.connect(_remover.bind(id),CONNECT_ONE_SHOT)

func _remover(id: int) -> void:
	if not _originais.has(id): return
	var item: Dictionary = _originais[id]
	if is_instance_valid(item.no):
		if item.parcial: item.no.set_surface_override_material(0,item.anterior)
		else: item.no.material_override = item.anterior
	_por_tinta[item.tinta].usos -= 1
	if not _por_tinta[item.tinta].usos: _por_tinta.erase(item.tinta)
	_originais.erase(id)

func empurrar(pos: Vector3, raio: float, intensidade: float) -> void:
	if intensidade<_forca and _mapa.tempo-_choque.w<.65: return
	_choque = Vector4(pos.x,pos.z,raio,_mapa.tempo)
	_forca = intensidade

func atualizar() -> void:
	if _ultima==_mapa.revisao and _forca<=0. and _carga<=0.: return
	var t := _choque
	t.w = _mapa.tempo-t.w
	if t.w>1.65: _forca = 0.
	for ficha in _por_tinta.values():
		var v: ShaderMaterial = ficha.variante
		if _ultima!=_mapa.revisao:
			v.set_shader_parameter("fx_janela",_mapa.retangulo())
			v.set_shader_parameter("fx_limites",_mapa.limites)
		if _forca>0.: v.set_shader_parameter("fx_choque",t)
		if _carga!=_forca or _ultima<0: v.set_shader_parameter("fx_carga",_forca)
	_carga = _forca
	_ultima = _mapa.revisao

func limpar() -> void:
	_forca = 0.
	_ultima = -1

func restaurar() -> void:
	for id in _originais.keys(): _remover(id)
