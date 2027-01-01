extends AudioStreamPlayer3D
## Pista espacial provisória. Fonte na boca da mãe e envelope sem ataque abrupto.
const TAXA := 22050
var pulsos := 0
var intervalo := .0

func _ready() -> void:
	bus = &"Efeitos"
	unit_size = 16.
	max_db = -6.
	max_distance = 88.
	volume_db = -8.
	panning_strength = 1.33
	position = Vector3(0,2.52,2.36)
	stream = _gerar()

func _gerar() -> AudioStreamWAV:
	var som := AudioStreamWAV.new()
	var dados := PackedByteArray()
	var n := int(1.62*TAXA)
	dados.resize(2*n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 210
	var fase := .0
	var ar := .0
	for i in n:
		var t := float(i)/TAXA
		var peso := smoothstep(.0,.26,t)*(1.-smoothstep(.72,1.58,t))
		ar += .127*(rng.randf_range(-1.,1.)-ar)
		var hz := 62.+32.*smoothstep(.0,.37,t)-46.*smoothstep(.4,1.52,t)
		fase += TAU*hz*(1.+.026*sin(26.*t)+.11*ar)/TAXA
		var base := sin(fase)+.56*sin(fase*2.+.55)+.32*sin(fase*3.+ar)+.31*sin(fase*.5)
		var s := tanh(base*.79+ar*.89)*peso*(.8+.11*sin(59.*t)+.07*sin(31.*t))
		dados.encode_s16(2*i,int(s*29100.))
	som.format = AudioStreamWAV.FORMAT_16_BITS
	som.mix_rate = TAXA
	som.data = dados
	return som

func chamar() -> void:
	pitch_scale = 1.+.041*sin(pulsos*2.7)
	play()
	pulsos += 1
	intervalo = 3.65

func guiar(dt: float, resposta: bool) -> void:
	intervalo -= dt
	if resposta: intervalo = minf(intervalo,.65)
	if intervalo<=0.: chamar()
