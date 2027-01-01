extends RefCounted
# s em metros, a partir da largada, na direção -Z. O mesmo perfil desenha o piso
# e calcula o contato das rodas, inclusive quando o jogador dá ré.
const INICIO = {
	"cabana":Vector2.ZERO, "mesa":Vector2.ZERO, "regua":Vector2(-2.6,13),
	"livros":Vector2(-2.6,31), "lapis":Vector2(1.7,48), "salto":Vector2(.6,67),
	"sombra":Vector2(.6,80), "subida":Vector2(-2.6,93), "estante":Vector2(-2.6,111),
	"chave":Vector2(2,116.6), "forja":Vector2.ZERO, "plano":Vector2.ZERO}
const RAMPAS = [[14.,29.,0.,4.],[94.,109.,4.,8.7]]
const PONTES = [[52.,62.,1.7],[64.4,75.,.6]]
const MAOS = [9.,86.]
const FRESTA = 1.7
const RAIO = .41
const MARGEM_FRESTA = 1.65-RAIO
const META = Vector2(2,117.6)
var x = 0.
var s = 0.
var v = 0.
var lado = 0.
var ar = 0.
var vy = 0.
var queda = false
var tolerancia = 0.
var saltos = 0
var recuos = 0
var tempo = 0.
var trecho = ""
var motivo = ""
var rodou = 0.

static func altura(d):
	return 4.*clampf((d-14.)/15.,0,1)+4.7*clampf((d-94.)/15.,0,1)

static func apoio(a,d):
	if d<14.: return absf(a)<6.65
	if d<29. or (d>=94 and d<109): return absf(a+2.6)<2.2-RAIO*.5
	if d<52. or d>=77.4: return absf(a)<6.4
	for p in PONTES:
		if d>=p[0] and d<=p[1]: return absf(a-p[2])<2.-RAIO*.5
	return false

func mao(i):
	return 5.85*sin(tempo*.81+i*2.15+.28)

func partir(nome):
	trecho = nome
	x = INICIO[nome].x
	s = INICIO[nome].y
	v = 0.
	lado = 0.
	vy = 0.
	ar = 0.
	queda = false
	tolerancia = 0.
	motivo = ""

func mover(dt,comando,pulo):
	tempo += dt
	if motivo!="": return
	var alvo = -comando.y * (5.8 if comando.y<0 else 3.5)
	var leve = ar>.01 or queda
	v = move_toward(v,alvo,dt*(.85 if leve else (12. if comando.y!=0 else 10.)))
	lado = move_toward(lado,comando.x*4.3,dt*(8. if leve else 19.))
	var prox = clampf(s+v*dt,INICIO[trecho].y-.5,121.)
	if prox==s: v = 0.
	var a = x+lado*dt
	# Os livros têm paredes sólidas. Deslizar pela lombada sempre permite
	# alinhar com a abertura ou voltar para fora.
	if absf(prox-41.)<3.6 and absf(a-FRESTA)>MARGEM_FRESTA:
		if absf(s-41.)<3.6:
			a = clampf(a,FRESTA-MARGEM_FRESTA,FRESTA+MARGEM_FRESTA)
			lado = 0.
		else:
			prox = s
			v = 0.
	if prox<14.: a = clampf(a,-6.45,6.45)
	if prox>=109.: a = clampf(a,-6.3,6.3)
	rodou += (prox-s)/.216
	s = prox
	x = a
	var chao = apoio(x,s)
	if pulo and s>49 and s<77.4 and ar<=.001 and tolerancia<.13 and not queda:
		# A mola do brinquedo conserva o embalo mesmo soltando o acelerador.
		if v>0. and (absf(62.-s)<1.9 or absf(75.-s)<1.9): v = maxf(v,5.75)
		vy = 6.45
		queda = false
		saltos += 1
		SomDaCena.tocar("salto")
	if vy!=0. or ar>0:
		ar += vy*dt
		vy -= 17.*dt
		if ar<=0 and chao:
			ar = 0.
			vy = 0.
			SomDaCena.tocar("queda_madeira")
	if not chao and ar<=0:
		tolerancia += dt
		if tolerancia>.13 or vy<0: queda = true
	elif chao and not queda: tolerancia = 0.
	if queda:
		ar -= dt*6.
		if ar< -1.65: motivo = "Quase! Tente de novo."
	for i in 2:
		if absf(s-MAOS[i])<1.38 and absf(x-mao(i))<1.55:
			motivo = "A sombra passou por aqui. Espere a abertura."
	if motivo!="":
		recuos += 1
		return
	var proximo = INICIO.keys()[INICIO.keys().find(trecho)+1]
	if proximo=="chave":
		if Vector2(x,s).distance_to(META)<1.25: trecho = proximo
	elif s>=INICIO[proximo].y and chao and not queda and ar<=0 and (proximo not in ["regua","subida"] or absf(x+2.6)<1.85 or s>=INICIO[proximo].y+1.):
		trecho = proximo
