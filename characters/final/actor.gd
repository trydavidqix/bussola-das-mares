extends "res://combat/lookout/officer.gd"
## Chame preparar("mara") antes de add_child. tocar() e passo() vêm de adult.gd.
## Os perfis escolhem o esqueleto e os painéis de roupa do elenco.
const PERFIS := {
	"mara": "feirante",
	"rei-torre": "capitao",
	"guarda-sol": "soldado",
	"carcereiro": "soldado",
	"juiza": "feirante",
}
var personagem: String

func preparar(nome_ator: String) -> void:
	assert(PERFIS.has(nome_ator) and niveis.is_empty())
	personagem = nome_ator
	for sufixo in ["-meio","-longe"]:
		vestir("res://characters/final/" + personagem + sufixo)
	id = PERFIS[personagem]

func _ready() -> void:
	super()
	altura = _visual.mesh.get_aabb().size.y
	material.set_shader_parameter("gola",false)
	# Mantém os painéis do perfil, sem as correções específicas dos seus acessórios.
	id = personagem
	# Como no Oficial, as duas cenas ficam carregadas mesmo quando o ator se oculta.
	forcar = 0
	_ver_distancia()

func preparar_entrada() -> void:
	_ver_distancia()

func _ver_distancia() -> void:
	var cam := get_viewport().get_camera_3d()
	if not is_visible_in_tree() or niveis.size() != 2: return
	var n := forcar
	if n <= 0:
		if not cam: return
		var d := global_position.distance_to(cam.global_position)
		n = 2 if d >= (18. if nivel == 2 else 20.) else 1
	n = clampi(n,1,2)
	if n != nivel:
		alvo = n
		_pendente = niveis[n-1]
		montar()
