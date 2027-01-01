class_name Ajustes
extends Node
## As escolhas do jogador, guardadas ao lado da viagem e aplicadas ao jogo inteiro. Vive no menu, que fica aberto a sessao toda.
signal mudou(nome: StringName)
const DE_FABRICA := {&"musica": 8, &"vozes": 10, &"efeitos": 9, &"imagem": 2, &"tela": 0, &"camera": 5, &"invertida": 0, &"calmo": 0}
const LIMITES := {&"musica": [0, 10], &"vozes": [0, 10], &"efeitos": [0, 10], &"imagem": [0, 2], &"tela": [0, 1], &"camera": [1, 9], &"invertida": [0, 1], &"calmo": [0, 1]}
const CANAIS := {&"musica": &"Musica", &"vozes": &"Vozes", &"efeitos": &"Efeitos"}
## Leve, Media e Alta: [escala da imagem 3D, suavizacao, sombra do sol]. Alta e o visual do projeto.
const IMAGEM := [[.72, Viewport.MSAA_DISABLED, 2048], [.87, Viewport.MSAA_2X, 2048], [1.0, -1, 4096]]
var arquivo := "user://ajustes.cfg"
var valores := DE_FABRICA.duplicate()
var _suave: int = ProjectSettings.get_setting("rendering/anti_aliasing/quality/msaa_3d", 0)
var _sombra: int = ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/size", 4096)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	valores[&"tela"] = 1 if OS.has_feature("template") else 0  # o jogo pronto abre em tela cheia; no editor, em janela
	le()
	if "--cheia" in OS.get_cmdline_user_args(): valores[&"tela"] = 1
	get_tree().node_added.connect(_chegou)
	for nome: StringName in valores: aplica(nome)


## Valores estranhos ou de outra versao nunca chegam ao jogo
func le() -> void:
	var c := ConfigFile.new()
	if not FileAccess.file_exists(arquivo) or c.load(arquivo) != OK: return
	for nome: StringName in valores:
		var v: Variant = c.get_value("ajustes", nome, valores[nome])
		if v is int: valores[nome] = clampi(v, LIMITES[nome][0], LIMITES[nome][1])


func poe(nome: StringName, v: int) -> void:
	v = clampi(v, LIMITES[nome][0], LIMITES[nome][1])
	if v == valores[nome]: return
	valores[nome] = v; aplica(nome); mudou.emit(nome)


func guarda() -> void:
	var c := ConfigFile.new()
	for nome: StringName in valores: c.set_value("ajustes", nome, valores[nome])
	if c.save(arquivo + ".novo") != OK or DirAccess.rename_absolute(ProjectSettings.globalize_path(arquivo + ".novo"), ProjectSettings.globalize_path(arquivo)) != OK: push_warning("Os ajustes não foram gravados")


func aplica(nome: StringName) -> void:
	var v: int = valores[nome]
	match nome:
		&"musica", &"vozes", &"efeitos":
			var canal: StringName = CANAIS[nome]; var i := AudioServer.get_bus_index(canal)
			if i < 0: i = AudioServer.bus_count; AudioServer.add_bus(); AudioServer.set_bus_name(i, canal)
			AudioServer.set_bus_mute(i, v == 0); AudioServer.set_bus_volume_db(i, linear_to_db(pow(v / 10.0, 1.6)) if v > 0 else -80.0)
		&"imagem":
			for tela: Viewport in _telas(): imagem(tela)
			RenderingServer.directional_shadow_atlas_set_size(mini(IMAGEM[v][2], _sombra), true)
			for n: Node in get_tree().root.find_children("*", "WorldEnvironment", true, false): _ar(n)
		&"tela":
			if DisplayServer.get_name() == "headless" or OS.has_feature("mobile"): return
			var cheia := DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]
			if cheia == (v == 1): return
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if v == 1 else DisplayServer.WINDOW_MODE_WINDOWED)
			if v == 0:
				var area := DisplayServer.screen_get_usable_rect(); var tam := Vector2i((area.size * .86).min(Vector2(1920, 1080))); DisplayServer.window_set_size(tam); DisplayServer.window_set_position(area.position + (area.size - tam) / 2)
		&"calmo":
			SomDaCena.calmo = valores[nome] == 1
			for n in get_tree().root.find_children("EfeitosDeChao", "", true, false):
				if &"modo_calmo" in n: n.set(&"modo_calmo", valores[nome] == 1)
		&"camera", &"invertida":
			for n: Node in get_tree().root.find_children("*", "CameraOrbital", true, false): _camera(n)


func _telas() -> Array[Viewport]:
	var t: Array[Viewport] = [get_tree().root]
	for n: Node in get_tree().get_nodes_in_group(&"tela_do_jogo"): t.append(n)
	return t


func imagem(tela: Viewport) -> void:
	var q: Array = IMAGEM[valores[&"imagem"]]; tela.scaling_3d_scale = q[0]; tela.msaa_3d = _suave if q[1] < 0 else mini(q[1], _suave)
	tela.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if q[0] < 1.0 and RenderingServer.get_current_rendering_method() == "forward_plus" else Viewport.SCALING_3D_MODE_BILINEAR; tela.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if valores[&"imagem"] == 0 else Viewport.SCREEN_SPACE_AA_DISABLED


## Camaras e ceus que nascem mais tarde (o mar, a ilha) recebem as mesmas escolhas
func _chegou(n: Node) -> void:
	if n.name == &"EfeitosDeChao" and &"modo_calmo" in n: n.set(&"modo_calmo", valores[&"calmo"] == 1)
	if n is CameraOrbital or n is WorldEnvironment: _depois.call_deferred(n)


func _depois(n: Node) -> void:
	if not is_instance_valid(n): return
	if n is WorldEnvironment: _ar(n)
	else: _camera(n)


## 5 e a velocidade de sempre; cada ponto muda um quinto
func _camera(c: CameraOrbital) -> void:
	if not c.has_meta(&"de_fabrica"): c.set_meta(&"de_fabrica", [c.sensibilidade_rato, c.sensibilidade_toque, c.velocidade_controle])
	var f: Array = c.get_meta(&"de_fabrica"); var k := pow(1.2, valores[&"camera"] - 5)
	c.sensibilidade_rato = f[0] * k; c.sensibilidade_toque = f[1] * k; c.velocidade_controle = f[2] * k
	if &"inverter_vertical" in c: c.set(&"inverter_vertical", valores[&"invertida"] == 1)


## So a imagem Leve tira a neblina com volume e a sombra dos cantos, que sao o mais pesado
func _ar(w: WorldEnvironment) -> void:
	var a := w.environment
	if a == null: return
	if not a.has_meta(&"de_fabrica"): a.set_meta(&"de_fabrica", [a.ssao_enabled, a.volumetric_fog_enabled])
	var f: Array = a.get_meta(&"de_fabrica"); var leve: bool = valores[&"imagem"] == 0
	a.ssao_enabled = f[0] and not leve; a.volumetric_fog_enabled = f[1] and not leve


static func sabe_inverter() -> bool:
	return (preload("res://player/camera.gd") as Script).get_script_property_list().any(func(p: Dictionary) -> bool: return p.name == "inverter_vertical")
