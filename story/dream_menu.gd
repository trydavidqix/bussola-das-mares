extends "res://menu/menu.gd"
const Sonhos = preload("dream_island.gd")

func _ready():
	super()
	if FileAccess.file_exists(Sonhos.SAVE):
		continuar.disabled = false
		continuar.show()

func _comeca():
	if not _certeza:
		_certeza = true
		certeza.show()
		return
	Sonhos.abrir.call_deferred({"relogio":true,"espada":true,"medalhao":true,"mochila":true,"lanterna":true,"rumo":true},get_tree())

func abre(_estado: Dictionary):
	if _abrindo: return
	_abrindo = true
	_ativa(false)
	Sonhos.continuar.call_deferred(get_tree())
