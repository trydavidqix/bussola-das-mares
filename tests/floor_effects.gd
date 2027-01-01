extends SceneTree
## Ensaios de queda e recuperação usando as malhas e o controlador do jogo.
const Praia := preload("res://tests/beach_effects.gd")
const Aldeia := preload("res://world/hamlet/walk.tscn")
const Sistema := preload("res://effects/ground.gd")
const Piso := preload("res://effects/floor.gd")

var fx: Sistema
var falhas := 0
var quedas := 0
var ultimo: StringName
var forca := 0.

func _initialize() -> void:
	iniciar.call_deferred()

func conferir(ok: bool, texto: String) -> void:
	if not ok:
		print("FALHA ",texto)
		falhas += 1

func quadros(n: int) -> void:
	for _i in n: await physics_frame

func evento(acao: StringName, tipo: StringName, _p: Vector3, valor: float) -> void:
	if acao==&"queda":
		ultimo = tipo
		forca = valor
		quedas += 1

func ligar(sistema: Sistema) -> void:
	fx = sistema
	fx.mico.process_mode = Node.PROCESS_MODE_DISABLED
	fx.mico.hide()
	fx.efeito.connect(evento)

func contar() -> PackedInt32Array:
	var ar := fx.poeira
	return PackedInt32Array([ar.nuvens,ar.graos,ar.torroes.gerados,ar.gotas,ar.aneis.gerados,fx.mapa.geradas])

func cair(p: Vector3, tipo: StringName) -> void:
	fx.limpar()
	fx.menino.global_position = p+Vector3.UP*1.77
	fx.menino.velocity = Vector3.ZERO
	fx.menino.reset_physics_interpolation()
	ultimo = &""
	var inicial := contar()
	for _i in 58:
		await physics_frame
		if not ultimo.is_empty(): break
	await quadros(6)
	var d := contar()
	for i in d.size(): d[i] -= inicial[i]
	var real := fx.piso.consultar(fx.menino.global_position,.25,.3)
	print("QUEDA ",tipo," ",p," -> ",ultimo," força=",forca," cor=",real.get("cor")," contagem=",d)
	conferir(ultimo==tipo,"esperava "+String(tipo))
	match tipo:
		Piso.AGUA:
			conferir(d[0]+d[1]+d[2]+d[5]==0 and d[3]>0 and d[4]>0,"respingo e anéis")
		Piso.MADEIRA, Piso.PEDRA:
			conferir(d[0] in [1,2,3] and d[1]+d[2]+d[3]+d[4]+d[5]==0,"sopro em "+String(tipo))
		Piso.UMIDA:
			conferir(d[0]+d[1]+d[2]+d[3]+d[4]==0 and d[5]>0,"areia úmida sem pó")
		_:
			conferir(d[0]>0 and d[1]>0 and d[2]>0 and d[3]+d[4]==0 and d[5]>0,"grãos, pó e torrões em "+String(tipo))

# Procura uma posição classificada pelo terreno real e alcançável pelo corpo.
static func ponto_trilho(aldeia: Node3D, s: Sistema, tipo: StringName) -> Vector3:
	var melhor := INF
	var resultado := Vector3.INF
	var alvo := .97 if tipo==Piso.CAMINHO else (.485 if tipo==Piso.TERRA else .0)
	for iz in range(-4,5):
		var z := 6.+iz*.42
		for ix in range(-48,52):
			var x := ix*.093
			var q := Vector3(x,aldeia.altura(x,z),z)
			var d := s.piso.consultar(q,.35,.38)
			if d.get("tipo")!=tipo: continue
			var custo := absf(d.trilho-alvo)*11.+absf(iz)*.13+absf(x-.9)*.082+absf(d.p.y-q.y)
			if custo<melhor:
				melhor = custo
				resultado = d.contato
	return resultado

func lavagem(c: Praia) -> void:
	fx.limpar()
	await physics_frame
	var tempo := fx.piso.relogio
	var periodo := TAU/.3
	var passo := 1./60.
	# Mesmo modelo da água e mesmo mapa do jogo. Se o trecho começou no
	# topo da maré, procurar a próxima faixa exposta no ciclo completo.
	for k in 6:
		var inicio := periodo*(k+.19)/6.
		var x := -7.1+.68*k
		var marca := {}
		var hoje := inicio
		for fase in 12:
			hoje = inicio+fase*periodo/12.
			fx.piso.relogio = hoje
			for i in 152:
				var q := c.ponto(x,13.07+i*.016)
				var d := fx.piso.consultar(q,.18,.24)
				if d.get("tipo")!=Piso.UMIDA: continue
				var xz := Vector2(d.p.x,d.p.z)
				var distancia: float = d.p.y-fx.piso.onda(xz)
				if distancia<.009 or distancia>.06: continue
				var crista := false
				for futuro in range(1,151):
					fx.piso.relogio = hoje+.14*futuro
					if fx.piso.onda(xz)>d.p.y+.004:
						crista = true
						break
				fx.piso.relogio = hoje
				if not crista: continue
				marca = fx._marca(d,Vector2.DOWN,.241,.334,Sistema.Mapa.UMIDA,1.,27.)
				break
			if not marca.is_empty(): break
		conferir(not marca.is_empty(),"encontrar faixa varrida pela água em %d"%k)
		if marca.is_empty(): continue
		var agua := -INF
		var atingiu := -1.
		var removeu := -1.
		var recuou := false
		var cedo := false
		for i in range(1,ceili(2.*periodo/passo)):
			fx.piso.relogio = hoje+i*passo
			var nivel := fx.piso.onda(marca.centro)
			fx.mapa.avancar(passo,fx.piso.onda)
			if atingiu<0.:
				if nivel>marca.altura:
					atingiu = fx.piso.relogio
					agua = nivel
					conferir(marca.lavagem>=0.,"lavar na primeira passagem")
				elif marca.lavagem>=0. or not fx.mapa.marcas.has(marca):
					cedo = true
			elif not fx.mapa.marcas.has(marca):
				if removeu<0.: removeu = fx.piso.relogio
				if nivel<marca.altura-.003:
					recuou = true
					break
		print("ONDA início=",hoje," posição=",marca.centro," superfície=",marca.altura," água=",agua," encontro=",atingiu-hoje," remoção=",removeu-atingiu," recuo=",recuou)
		conferir(not cedo and atingiu>hoje and removeu-atingiu>=.30 and removeu-atingiu<=.36 and recuou,"lavagem pela onda")
	fx.piso.relogio = tempo

func medir_torroes(local: Vector3) -> void:
	fx.limpar()
	var t := fx.poeira.torroes
	var inicial := [t.gerados,t.batidas,t.rolados,t.parados]
	fx.impacto_grande(local,1.28,1.)
	var trajetorias := t.pedacos.duplicate()
	await quadros(11)
	var tocadas := 0
	var total := fx.plantas._por_tinta.size()
	for item in fx.plantas._por_tinta.values():
		if item.variante.get_shader_parameter("fx_carga")>0.: tocadas += 1
	await quadros(141)
	var voltaram := 0
	for item in fx.plantas._por_tinta.values():
		if item.variante.get_shader_parameter("fx_carga")==0.: voltaram += 1
	print("PLANTAS materiais=",total," atingidos=",tocadas," recuperados=",voltaram)
	conferir(total>0 and tocadas==total and voltaram==total,"impulso das plantas")
	for bloco in trajetorias:
		if not bloco.parou:
			print("PENDENTE pos=",bloco.chao.no.to_local(bloco.p)," v=",bloco.v," vida=",bloco.vida," fim=",bloco.fim," rola=",bloco.rola," chão=",not bloco.chao.ler(bloco.p).is_empty())
	var maior := 0.
	var medidos := 0
	for i in t.pedacos.size():
		var bloco := t.pedacos[i]
		if not bloco.parou: continue
		var sim := Transform3D(Basis(bloco.eixo,bloco.giro).scaled(Vector3.ONE*bloco.raio),bloco.p)
		if medidos==0: print("TRANSFORMAÇÃO simulação=",sim.origin," vídeo=",t.lote.get_instance_transform(i).origin)
		var minimo := INF
		for v in t._vertices:
			var mundo := sim*v
			var a: Dictionary = bloco.chao.ler(mundo)
			if not a.is_empty():
				minimo = minf(minimo,mundo.y-a.p.y-t._cota(mundo,bloco.cova))
		maior = maxf(maior,absf(minimo))
		medidos += 1
	var gerados: int = t.gerados-inicial[0]
	var batidas: int = t.batidas-inicial[1]
	var rolados: int = t.rolados-inicial[2]
	var parados: int = t.parados-inicial[3]
	print("TORRÕES lançados=",gerados," batidas=",batidas," rolaram=",rolados," pararam=",parados," apoios=",medidos," maior erro no solo (m)=",maior)
	conferir(medidos==gerados and gerados>0 and rolados==gerados and batidas>=rolados and parados==gerados,"trajetória dos torrões")
	conferir(maior<.002,"vértice mais baixo do torrão no chão")

func iniciar() -> void:
	seed(28122026)
	var c := Praia.new()
	c.automatico = false
	root.add_child(c)
	ligar(c.efeitos)
	await quadros(4)
	print("ORDEM nuvens, grãos, torrões, gotas, anéis, marcas")
	for item in [[-5.,11.71,INF,Piso.SECA],[-5.,13.14,INF,Piso.UMIDA],
			[-5.,14.96,INF,Piso.AGUA],[5.5,12.,1.15,Piso.MADEIRA]]:
		await cair(c.ponto(item[0],item[1],item[2]),item[3])
	for p in Praia.F.CAMINHO_PONTOS:
		var d := fx.piso.consultar(c.ilha.to_global(p),.31,.31)
		if d.get("tipo")==Piso.PEDRA:
			print("PEDRA local=",c.ilha.to_local(d.contato))
			await cair(d.contato,Piso.PEDRA)
			break
	c.colocar(-5.,11.71)
	await quadros(16)
	await lavagem(c)
	await medir_torroes(c.ponto(-4.88,11.41))
	c.queue_free()
	await quadros(3)
	var passeio := Aldeia.instantiate()
	root.add_child(passeio)
	ligar(Praia.ligar_mundo(passeio))
	await quadros(5)
	for tipo in [Piso.CAMINHO,Piso.TERRA,Piso.RELVA]:
		var q := ponto_trilho(passeio.get_child(0),fx,tipo)
		conferir(q.is_finite(),"encontrar "+String(tipo))
		if not q.is_finite(): continue
		await cair(q,tipo)
		if tipo==Piso.RELVA: await medir_torroes(q)
	conferir(quedas==8,"uma queda por tipo")
	print("FIM pisos quedas=",quedas," falhas=",falhas)
	quit(0 if falhas==0 else 1)
