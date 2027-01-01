extends RefCounted
## Relógio local da luta. Uma abertura deixa tirar no máximo uma faixa de vida.
enum { MONTE, ACORDAR, BUSCAR, AVISO, GOLPE, TOMBO, ABERTO, ERGUER, DERROTA, PREMIO, FIM }
var estado := MONTE
var tempo := 0.
var duracao := 1.
var vida := 12
var fase := 0
var minimo := 0
var ataque := 0
var calmo := false

func entrar(novo: int, segundos := 1.) -> void:
	estado = novo
	tempo = 0.
	duracao = segundos

func avancar(dt: float) -> float:
	tempo += dt
	return minf(tempo/duracao,1.)

func avisar(tipo: int, segundos: float) -> void:
	ataque = tipo
	entrar(AVISO, segundos*(2. if calmo else 1.))

func golpear() -> void:
	entrar(GOLPE,.32)

func tombar() -> void:
	minimo = (2-fase)*4
	entrar(TOMBO,.53)

func ferir(dano: int) -> bool:
	if estado != ABERTO or vida <= minimo: return false
	vida = maxi(minimo,vida-dano)
	if vida == 0: entrar(DERROTA,2.1)
	return true

func levantar() -> void:
	if vida == minimo: fase += 1
	entrar(ERGUER,.93)
