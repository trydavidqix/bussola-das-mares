class_name Vento
extends Node

@export var direcao: Vector3 = Vector3(1.0, 0.0, 0.0)
@export_range(0.0, 30.0, 0.1) var forca: float = 8.0
@export var rajada_amplitude: float = 0.0
@export var rajada_frequencia: float = 0.35

var _tempo: float = 0.0


func _enter_tree() -> void:
	add_to_group(&"vento")


func _physics_process(delta: float) -> void:
	_tempo += delta


func definir(nova_direcao: Vector3, nova_forca: float) -> void:
	var plana := Vector3(nova_direcao.x, 0.0, nova_direcao.z)
	if plana.length_squared() > 0.0001:
		direcao = plana.normalized()
	forca = maxf(nova_forca, 0.0)


func direcao_plana() -> Vector3:
	var plana := Vector3(direcao.x, 0.0, direcao.z)
	if plana.length_squared() < 0.0001:
		return Vector3.RIGHT
	return plana.normalized()


func forca_atual() -> float:
	if rajada_amplitude <= 0.0:
		return maxf(forca, 0.0)
	var variacao: float = sin(_tempo * rajada_frequencia * TAU) * rajada_amplitude
	return maxf(forca + variacao, 0.0)


func vetor() -> Vector3:
	return direcao_plana() * forca_atual()


# Um vetor por grandeza, uma componente por onda. O tempo é o da simulação.
# A régua das margens da vila fica cinco centímetros abaixo da origem.
const NIVEL := -0.05
const KX := Vector4(0.055, -0.19, 0.117, 0.369)
const KZ := Vector4(0.145, 0.12, -0.245, 0.132)
const FREQUENCIAS := Vector4(0.88, 0.93, 1.43, -1.82)
const AMPLITUDES := Vector4(0.32, 0.16, 0.075, 0.035)
const FASE_INICIAL := Vector4(1.06, 2.88, 0.0, 0.0)


static func fases(p: Vector2, t: float) -> Vector4:
	return KX * p.x + KZ * p.y + FREQUENCIAS * t + FASE_INICIAL


static func altura_onda(p: Vector2, t: float, exposicao := 1.0) -> float:
	var f := fases(p, t)
	return NIVEL + AMPLITUDES.dot(Vector4(sin(f.x), sin(f.y), sin(f.z), sin(f.w))) * exposicao
