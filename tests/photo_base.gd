extends SceneTree

var _vp: SubViewport = null
var _cam: Camera3D = null
func _initialize() -> void:
	call_deferred("_capturar_tudo")


func _tirar_foto(caminho: String, pos: Vector3, alvo: Vector3, fov_deg: float) -> bool:
	_cam.fov = fov_deg
	_cam.position = pos
	_cam.look_at(alvo, Vector3.UP)
	for _i: int in range(5):
		await process_frame
	var img: Image = _vp.get_texture().get_image()
	if img == null or img.is_empty():
		printerr("Imagem vazia: " + caminho)
		return false
	var err: Error = img.save_png(caminho)
	if err != OK:
		printerr("Erro ao salvar %s (codigo %d)" % [caminho, err])
		return false
	print("Foto salva: %s (%dx%d)" % [caminho, img.get_width(), img.get_height()])
	return true
