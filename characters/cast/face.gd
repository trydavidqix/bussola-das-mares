extends "res://characters/face.gd"
## O relógio de fonemas, a piscada e a direção do olhar vêm da Cara do jogo.
## A malha digitalizada tem a íris e os lábios pintados na mesma superfície.
const CANAIS := [&"piscar",&"esquerda",&"direita",&"cima",&"baixo",&"A",&"O",&"E",&"I",&"U",&"MBP",&"FV",&"L",&"surpresa"]
var valores := PackedFloat32Array()

func configurar() -> void:
	valores.resize(CANAIS.size())
	for i in CANAIS.size(): indices[CANAIS[i]] = i

func expressao(nome: StringName, tempo:=0.22) -> void:
	if nome == &"surpreso": nome = &"surpresa"
	if nome != &"neutro" and not indices.has(nome): return
	_de.clear()
	for k in indices: _de[k] = valores[indices[k]]
	_para = nome
	_tempo = 0.
	_transicao = tempo
	_atualizar(0.)

func _aplicar(i: int, v: float) -> void:
	valores[i] = v

func _atualizar(dt: float) -> void:
	# Nos adultos o movimento da pálpebra não deve atenuar os fonemas.
	var relogio := _pisca
	_pisca = 1.
	super(dt)
	_pisca = relogio
	valores[0] = smoothstep(0.,.08,minf(-relogio,.18+relogio))
	var tinta: ShaderMaterial = get_parent().material
	var abre := valores[5] + .82*valores[6] + .49*valores[7] + .26*valores[8] + .38*valores[9] + .14*valores[11] + .36*valores[12] + .58*valores[13]
	tinta.set_shader_parameter("boca", Vector2(abre,valores[6]+valores[9]))
	tinta.set_shader_parameter("olhos", Vector3(valores[1]-valores[2],valores[3]-valores[4],valores[0]))
