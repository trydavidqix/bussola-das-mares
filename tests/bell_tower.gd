extends "res://tests/key_base.gd"
# Todas as tentativas do percurso entram exclusivamente por Input.parse_input_event.
const CAP = preload("res://story/bell_tower.gd")
const DIR = "res://capturas/bell_tower/"
var falhar = "erros" in args
var foto = "foto" in args
var c
var anterior = []
var vistos = []
var feitos = {}
var saiu = false
var estado = ""
var duracao = 0
var n = 0
var pico = 0
var minimo = INF
var bloco = 0
var lentos = 0
var ultimo = 0
var inicio = 0
var desenhados = 0
var saltos = 0
var piores = []
var herdada = {}
var ausentes = []
var perfil = CAP.carga_revisao()
var comece = "fresta"
var chegou = false
var capturas = 0
var campanha = "campanha" in args
var pontos = []


func vindo_da_forja():
	var base = load("res://story/forge_prison_start.gd").carga()
	base["carga_teste"] = perfil.carga_teste
	var forja = load("res://story/forge_prison.gd").abrir(base,self,"fresta")
	forja.terminou.connect(func(itens): herdada = itens)
	for i in 550:
		await physics_frame
		if not herdada.is_empty(): break
		var p = forja.j.position
		var k = KEY_D if p.x<3.55 else (KEY_W if p.z> -8.05 else KEY_E)
		teclar([k])
	teclar([])
	print("FORJA ",forja.etapa," ",forja.j.position," fresta ",herdada.get("fresta_torre")," emblema ",herdada.get("emblema_confirmado")," prova ",herdada.get("levar_prova"))
	return herdada.get("fresta_torre",false) and herdada.get("emblema_confirmado",false) and herdada.get("levar_prova",false)

func iniciar():
	for a in args:
		if a in CAP.ROTA: comece = a
	perfil["carga_teste"] = {"unica":[13,14,15]}
	SomDaCena.instancia.pedido.connect(func(id,_p,r):
		if r=="ausente" and id not in ausentes: ausentes.append(id))
	if "forja" in args:
		if not await vindo_da_forja():
			quit(3)
			return
		perfil = herdada
		await process_frame
	if DisplayServer.get_name()!="headless":
		RenderingServer.frame_post_draw.connect(func(): desenhados+=1)
	if campanha:
		set_meta("campanha",func(ponto): pontos.append(ponto))
	c = CAP.abrir(perfil,self,comece)
	conectar()
	var salvar = "salvar" in args
	while n<15000 and not chegou:
		await physics_frame
		n+=1
		var t = Time.get_ticks_usec()
		if n==60: inicio = t
		if n>60:
			pico = maxi(pico,t-ultimo)
			if t-ultimo>16667:
				saltos+=1
				if t-ultimo>30000: piores.append([n,c.etapa,(t-ultimo)/1000.])
			if n%60==0:
				minimo = minf(minimo,60000000./(t-bloco))
				if t-bloco>1000000:
					lentos+=1
					print("BLOCO LENTO ",n," ",c.etapa," ",(t-bloco)/1000.)
		if n%60==0: bloco=t
		ultimo=t
		if c.trecho not in vistos:
			vistos.append(c.trecho)
			if salvar:
				teclar([])
				var marca = c.trecho
				var itens = c.bagagem.duplicate(true)
				var novo
				if campanha:
					var salvo = pontos.back().torre_sino
					novo = CAP.abrir(salvo.bagagem,self,salvo.trecho)
				else:
					novo = CAP.continuar(self)
				if not novo or novo.trecho!=marca or novo.bagagem!=itens or novo.j.position.distance_to(CAP.ROTA[marca])>.1:
					print("RETOMADA FALHOU ",marca)
					quit(3)
					return
				c = novo
				conectar()
				print("RETOMOU ",marca," ",c.j.position)
				await process_frame
				continue
		var id = c.etapa+"_"+str(c.fala)+"_"+str(c.anel)
		if estado!=id:
			estado = id
			duracao = 0
		duracao+=1
		if n%300==0 and not desenhados: print(n," ",estado," ",c.j.position," ",c.m.position," ",c.tela.alvo.text)
		if duracao>780:
			print("TRAVOU ",estado," ",c.j.position," ",c.m.position," ",c.j.estado," ",c.ocupado)
			quit(2)
			return
		if foto: registrar()
		var k = []
		var toque = duracao>23 and duracao%11==3
		if not c.ocupado:
			if falhar and duracao==5 and c.etapa not in ["cordas","guardas","sino","troca"]:
				k.append_array([KEY_T,KEY_Q,KEY_L])
			match c.etapa:
				"fresta","janela","ponte":
					if toque: k.append(KEY_E)
				"troca":
					if toque: k.append(KEY_Q)
				"voo","subir","escada","planar":
					k.append(KEY_W)
					if falhar and c.etapa=="voo" and c.anel==1 and duracao<34: k.append(KEY_D)
				"prova","peso","sino":
					var v = c.alvo-c.j.position
					if Vector2(v.x,v.z).length()>.31:
						if absf(v.x)>absf(v.z)*.414: k.append(KEY_D if v.x>0 else KEY_A)
						if absf(v.z)>absf(v.x)*.414: k.append(KEY_S if v.z>0 else KEY_W)
					elif toque: k.append(KEY_T if c.etapa=="sino" else KEY_E)
				"cordas","guardas":
					var fio = c.etapa=="cordas"
					var pode = not falhar or c.recuos>=(1 if fio else 2)
					if c.congelado<=0 and pode and duracao>12: k.append(KEY_L)
					if duracao>27: k.append(KEY_W)
		if "correr" in args and c.etapa in ["escada","guardas","prova"] and KEY_W in k:
			k.append(KEY_SHIFT)
		teclar(k)
	teclar([])
	if desenhados:
		print("RENDER ",desenhados," MEDIA ",(n-60)*1000000./maxi(1,ultimo-inicio)," blocos abaixo de 60 ",lentos," acima de 16.67ms ",saltos," acima de 30ms ",piores)
	else: print("SEM JANELA, sem medição gráfica")
	if desenhados: print("FPS mínimo por bloco ",minimo," pico_ms ",pico/1000.)
	print("FINAL ",saiu," pad ",pad," quadros ",n," recuos ",c.recuos," pontos ",vistos.size()," falas ",feitos.size()," sons_ausentes ",ausentes)
	var valido = saiu and ausentes.is_empty() and not perfil.has("pai_livre")
	for chave in perfil:
		if c.bagagem.get(chave)!=perfil[chave]:
			print("BAGAGEM DIVERGIU ",chave)
			valido = false
	if comece=="fresta":
		valido = valido and vistos==CAP.ROTA.keys() and (salvar or feitos.size()==25) and (not falhar or salvar or c.recuos==2)
	if campanha:
		var ordem = []
		for ponto in pontos:
			var p = ponto.torre_sino
			if not p.trecho in ordem: ordem.append(p.trecho)
			if p.bagagem.get("carga_teste")!=perfil.carga_teste: valido = false
		valido = valido and ordem==vistos and pontos.back().torre_sino.bagagem==c.bagagem
		print("CAMPANHA ",ordem," conservou a carga ",valido)
		remove_meta("campanha")
	if foto:
		for i in 12: await process_frame
		await capturar("fim")
		print("FOTOS ",capturas)
		valido = valido and capturas==54
	if "epilogo" in args:
		var pacote = c.bagagem.duplicate(true)
		await process_frame
		var casa = load("res://story/bell_tower_start.gd").ir_epilogo(pacote,self)
		for i in 45: await physics_frame
		var entrou = casa and casa==current_scene and casa.trecho=="mar" and casa.bagagem==pacote
		print("EPILOGO ",current_scene.name," ",current_scene.trecho," bagagem completa ",entrou)
		valido = valido and entrou
	current_scene.queue_free()
	SomDaCena.limpar()
	preload("res://music/music.gd").limpar()
	# Duas passagens do autoload de música e tempo para soltar os leitores de áudio.
	for i in 225:
		await process_frame
		OS.delay_msec(7)
	print("PROVA ", "OK" if valido else "FALHOU")
	quit(0 if valido else 1)

func conectar():
	c.justica_feita.connect(func(b):
		chegou = true
		saiu = b.carga_teste==perfil.carga_teste and b.pai_livre and b.livro_salvo and b.otavio_preso and b.guerra_evitada and b.emblema_encaixado and b.registro_revelado and b.elevador_travado and b.prova_sol and b.relogio and b.gaviao and b.tatu)

func teclar(k):
	if c and c.fala>=0: feitos[c.fala] = true
	for botao in anterior:
		if botao not in k: evento(botao,false)
	for botao in k:
		if botao not in anterior: evento(botao,true)
	anterior = k
	Input.flush_buffered_events()


func registrar():
	var nome = ""
	if c.fala>=0:
		if duracao==54 or (c.fala==7 and duracao==23): nome = "fala%02d"%c.fala
		if c.fala==11 and duracao==134: nome = "fuga"
	elif c.etapa in ["fresta","janela","ponte","escada","prova","guardas","sino"] and duracao==19: nome = c.etapa
	elif c.etapa=="peso" and duracao==43: nome = c.etapa
	elif c.etapa=="voo" and duracao==14: nome = "voo%d"%c.anel
	elif c.etapa=="subir" and duracao==98: nome = "subida"
	elif c.etapa=="troca" and duracao==11: nome = "aberto"
	elif c.etapa=="veredito" and duracao==51: nome = "entrada"
	elif c.etapa=="prova" and c.mapa.emblema.visible and c.mapa.emblema.position.y>1.31 and c.mapa.emblema.position.y<1.32: nome = "peca"
	elif c.etapa=="prova" and c.mapa.emblema.visible and c.mapa.emblema.position.y<1.102: nome = "encaixe"
	elif c.etapa=="mae" and duracao==24: nome = "portas"
	elif c.etapa=="escada" and c.mapa.ponte.rotation.x<-.55: nome = "queda"
	elif c.etapa=="planar" and duracao==83: nome = "planar"
	elif c.etapa=="cordas" and duracao==115: nome = "cordas"
	elif c.etapa=="guardas" and duracao==141: nome = "relogio"
	elif c.etapa=="peso" and c.tatu.visible and c.tatu.position.distance_to(c.mapa.PESO)<.93: nome = "tatu"
	elif c.etapa=="sino" and c.ocupado and c.m.position.y<4.2 and c.m.position.y>3.: nome = "salto"
	elif c.etapa=="sino" and c.livro_com==c.m and c.m.position.x>1.36 and c.m.position.y>.38: nome = "livro"
	elif c.etapa=="perdao" and c.espada_com==c.rei and c.angulo_espada>1.8 and c.relogio.visible: nome = "silencio"
	if nome!="" and not saco.has(nome):
		saco[nome] = true
		capturar(nome)

var saco = {}
func capturar(nome):
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR+"fotos/"))
	var caminho = DIR+"fotos/"+nome+".jpg"
	var err = root.get_texture().get_image().save_jpg(caminho,.955)
	if err: push_error("Foto "+nome)
	capturas+=1
