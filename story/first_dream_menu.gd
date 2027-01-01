extends "res://story/dream_menu.gd"
const Vale = preload("first_dream.gd")

func _ready():
	super()
	if _ultimo_vale():
		continuar.disabled = false
		continuar.show()

func abre(_estado: Dictionary):
	if not _ultimo_vale():
		if _abrindo: return
		_abrindo = true
		_ativa(false)
		_nova.call_deferred(true)
		return
	if _abrindo: return
	_abrindo = true
	_ativa(false)
	Vale.continuar.call_deferred(get_tree())

func _comeca():
	if not _certeza:
		super()
		return
	_nova.call_deferred()

func _ultimo_vale() -> bool:
	return FileAccess.file_exists(Vale.SAVE) and (not FileAccess.file_exists(Sonhos.SAVE) or FileAccess.get_modified_time(Vale.SAVE)>=FileAccess.get_modified_time(Sonhos.SAVE))

func _nova(retomar := false):
	var arvore := get_tree()
	var ilha = Sonhos.continuar(arvore) if retomar else Sonhos.abrir({"relogio":true,"espada":true,"medalhao":true,"mochila":true,"lanterna":true,"rumo":true},get_tree())
	ilha.sonhou.connect(Vale.abrir.bind(arvore),CONNECT_DEFERRED | CONNECT_ONE_SHOT)
