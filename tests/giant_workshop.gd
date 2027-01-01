extends SceneTree
# Os percursos contínuos só enviam eventos de entrada. O modo salvar, separado,
# reabre cada ponto de disco enquanto o robô atravessa o capítulo.
const DIR = "res://capturas/giant_workshop/"
const CAP = preload("res://story/giant_workshop.gd")
const BOTOES = {KEY_W:JOY_BUTTON_DPAD_UP,KEY_A:JOY_BUTTON_DPAD_LEFT,
	KEY_S:JOY_BUTTON_DPAD_DOWN,KEY_D:JOY_BUTTON_DPAD_RIGHT,KEY_SPACE:JOY_BUTTON_A,
	KEY_R:JOY_BUTTON_Y}
const CARGA = {"selo_sol":true,"gaviao":true,"prova_sol":true,"recado_mae":true,
	"tatu":true,"peixe":true,"amuleto_sonhos":true,"relogio":true,"teste":{"carga":[1,2,3]}}
var args = OS.get_cmdline_user_args()
var pad = "pad" in args
var erros = "erros" in args
var salvar = "salvar" in args
var foto = "foto" in args
var c
var anterior = []
var vistos = []
var falas = []
var fotos = {}
var salvos = []
var falhou = false
var fim = false
var n = 0
var pulou = false
var derrapou = false
var re = false
var primeiro = 0
var ultimo = 0
var bloco = 0
var lentos = 0
var atrasados = 0
var intervalos = []
var pico = 0
var minimo = INF
var travou = 0
var estado = ""
var tocou_sombra = false
var parede = false
var voltou = false
var vai_errar = "sombra" in args
var recado = "recado" in args
var campanha = []
var eventos = 0
var posicao = Vector2.ZERO
var reinicios = 0
var maior_passo = 0.
var ouviu_loop = false

func _initialize():
	iniciar.call_deferred()

func receber(b):
	fim = true
	for k in CARGA:
		if b.get(k)!=CARGA[k]: falhou = true
	if not b.get("plano_pequenos") or not b.get("segundo_sonho"): falhou = true
	print("SAIDA ",b)

func entrada(teclas):
	for k in BOTOES:
		if (k in anterior)==(k in teclas): continue
		var e
		if pad:
			e = InputEventJoypadButton.new()
			e.button_index = BOTOES[k]
		else:
			e = InputEventKey.new()
			e.physical_keycode = k
			e.keycode = k
		e.pressed = k in teclas
		Input.parse_input_event(e)
		eventos += 1
	anterior = teclas
	Input.flush_buffered_events()

func dirigir():
	var p = c.pista
	var teclas = []
	if c.pista.motivo.contains("sombra"): tocou_sombra = true
	if not c.guiando or c.retorno>0: return teclas
	var s = p.s
	var x = -2.6
	if s>=29: x = 1.7
	if s>=61.5: x = .6
	if s>=78: x = -2.6
	if s>=109: x = 2.
	if erros:
		# Sair da régua, perder um salto e praticar uma ré.
		if not derrapou and s>19:
			x = -6
			if p.queda: derrapou = true
		if s>51.4 and not re:
			teclas.append(KEY_S)
			if p.v< -1.5: re = true
	if KEY_S not in teclas: teclas.append(KEY_W)
	for i in 2:
		var dist = CAP.CIRCUITO.MAOS[i]-s
		if dist>1.8 and dist<5.4:
			# Espera antes de cruzar, com a mesma previsão do movimento visível da mão.
			var passagem = p.tempo+dist/5.8
			var cruza = 5.85*sin(passagem*.81+i*2.15+.28)
			if absf(cruza-x)<3.05 and dist>2.65: teclas.erase(KEY_W)
	if vai_errar:
		if not tocou_sombra and s<12:
			x = 0.
			if s>7.38: teclas.erase(KEY_W)
		if c.trecho=="livros" and not parede:
			x = -2.6
			if s>=37.29 and p.v==0: parede = true
		if c.trecho=="subida" and not voltou and s>98.:
			teclas.append(KEY_R)
			voltou = true
	var dif = x-p.x-p.lado*.103
	if absf(dif)>.09: teclas.append(KEY_A if dif<0 else KEY_D)
	if (s>61.17 and s<61.43) or (s>74.1 and s<74.36):
		if not erros or pulou: teclas.append(KEY_SPACE)
	if s>62 and p.queda: pulou = true
	return teclas

func registrar(nome):
	if fotos.has(nome): return
	fotos[nome] = n
	await RenderingServer.frame_post_draw
	var img = root.get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR+"fotos/"))
	if img.save_jpg(DIR+"fotos/"+nome+".jpg",.97)!=OK: falhou = true

func fotografar():
	var s = c.pista.s
	var t = c.tempo
	var i = c.fala
	if i>=0 and (i!=4 or not vai_errar or not parede) and t>[2.,5.,8.7,1.3,.46,2.4,2.,5.,8.3][i]:
		registrar(["01-mapa","02-menino","03-caju","05-carrinho","09-fresta","18-forja","19-manha","20-plano","21-capitao"][i])
	if c.trecho=="cabana" and t>11.78: registrar("04-amuleto")
	if c.guiando:
		for a in [[4.5,"06-sombra"],[12.4,"07-regua"],[23.,"08-subida"],[40.3,"10-tunel"],[49.,"11-lapis"],[63.1,"12-salto"],[76.2,"13-segundo"],[82.,"14-mao"],[99.,"15-estante"],[112.,"16-chave"]]:
			if s>=a[0] and s<a[0]+.32 and (not vai_errar or tocou_sombra) and not c.pista.queda: registrar(a[1])
		if c.retorno>.88 and c.pista.motivo.contains("sombra"): registrar("23-sombra")
		if c.trecho=="livros" and parede and s<37.5: registrar("24-parede")
		if c.pista.queda and c.pista.ar<-.14 and c.pista.ar>-.82:
			registrar("25-queda" if s<40 else "26-vao")
		if voltou and c.retorno>.88: registrar("27-voltar")
	if c.trecho=="chave" and t>.9: registrar("17-ouro")
	if fim: registrar("22-fim")

func medir():
	var agora = Time.get_ticks_usec()
	if n==60:
		primeiro = agora
		bloco = agora
	elif n>60:
		pico = maxi(pico,agora-ultimo)
		if agora-ultimo>16667:
			atrasados += 1
			if intervalos.size()<36: intervalos.append([n,c.trecho,snappedf(c.tempo,.01),(agora-ultimo)*.001])
		if n%60==0:
			var taxa = 60000000./(agora-bloco)
			minimo = minf(minimo,taxa)
			if taxa<60:
				lentos += 1
			bloco = agora
	ultimo = agora

func conferir_ponto(dados):
	if not dados.has("oficina_gigante"): return
	var ponto = dados.oficina_gigante
	if ponto.bagagem!=CARGA:
		print("FALHA BAGAGEM ",ponto)
		falhou = true
	campanha.append(ponto.trecho)

func iniciar():
	var carga = CARGA.duplicate(true)
	if recado:
		set_meta("campanha",conferir_ponto)
		for chave in ["selo_sol","gaviao","prova_sol","recado_mae"]: carga.erase(chave)
		var anterior_cap = load("res://story/cliffs.gd").abrir(carga,self,"recado")
		carga = await anterior_cap.recado_enviado
		await process_frame
		print("RECADO ",carga)
		if carga!=CARGA: falhou = true
	c = CAP.abrir(carga,self)
	c.terminou.connect(receber)
	SomDaCena.instancia.pedido.connect(func(id,_p,r):
		if r=="ausente":
			print("AUDIO AUSENTE ",id)
			falhou = true)
	var conferiu_dispositivo = false
	while n<7800 and not falhou:
		await physics_frame
		n+=1
		medir()
		if foto: fotografar()
		if fim: break
		if c.trecho not in vistos:
			vistos.append(c.trecho)
			if salvar:
				entrada([])
				var trecho = c.trecho
				var b = c.bagagem.duplicate(true)
				c = CAP.continuar(self)
				if not c or c.trecho!=trecho or c.bagagem!=b or c.pista.s!=CAP.INICIO[trecho].y or c.pista.x!=CAP.INICIO[trecho].x:
					print("FALHA RETOMADA ",trecho)
					falhou = true
					break
				c.terminou.connect(receber)
				salvos.append(trecho)
				print("CONTINUAR ",trecho," ",c.pista.x," ",c.pista.s)
		if c.fala>=0 and c.fala not in falas: falas.append(c.fala)
		var p = c.pista
		if c.guiando and not ouviu_loop and CAP.MUS.faixa==CAP.CORRIDA:
			ouviu_loop = true
		if c.guiando and not salvar:
			var aqui = Vector2(p.x,p.s)
			var passo = posicao.distance_to(aqui)
			if passo>.13:
				if c.retorno<=0. or aqui!=CAP.INICIO[c.trecho]:
					print("FALHA SALTO DE POSICAO ",posicao," -> ",aqui)
					falhou = true
				else: reinicios+=1
			else: maior_passo = maxf(maior_passo,passo)
			posicao = aqui
		var id = c.trecho+str(int(p.s))+str(c.fala)
		if id!=estado: travou=0
		estado = id
		travou += 1
		if travou>460 or (n%120==0 and DisplayServer.get_name()=="headless"): print(n," ",estado," x=",p.x," s=",p.s," ar=",p.ar," v=",p.v," recuos=",p.recuos)
		if travou>460:
			print("TRAVOU ",estado)
			break
		var antes = eventos
		entrada(dirigir())
		if c.guiando and eventos>antes:
			conferiu_dispositivo = true
			if c.pad!=pad:
				print("FALHA DISPOSITIVO ",c.trecho)
				falhou = true
	entrada([])
	var p = c.pista
	var ok = fim and not falhou and vistos==CAP.INICIO.keys() and falas==range(9) and (not salvar or salvos==vistos)
	ok = ok and carga==CARGA and eventos>0 and conferiu_dispositivo and ouviu_loop
	if recado:
		print("CAMPANHA ",campanha)
		ok = ok and campanha==vistos
	print("TRECHOS ",vistos)
	print("TRILHA ",CAP.CORRIDA," ",ouviu_loop)
	print("EVENTOS ",eventos," maior_passo_m=",maior_passo," reinicios=",reinicios)
	if erros: ok = ok and derrapou and pulou and re and p.recuos>=2
	if vai_errar:
		print("SOMBRA ",tocou_sombra," PAREDE ",parede," RETORNO ",voltou)
		ok = ok and tocou_sombra and parede and voltou
	if foto: ok = ok and fotos.size()>=(27 if erros and vai_errar else 22)
	print("RETOMADAS ",salvos.size()," FALAS ",falas," FOTOS ",fotos.size()," saltos ",p.saltos," recuos ",p.recuos)
	print("QUADROS_ACIMA_16_67_MS ",atrasados," de ",n-60)
	if intervalos: print("INTERVALOS [quadro, trecho, tempo, ms] ",intervalos)
	print("FINAL ",ok," pad=",pad," quadros=",n," media=",snappedf(1000000.*(n-60)/maxi(1,ultimo-primeiro),.01)," minimo_bloco=",snappedf(minimo,.01)," blocos_abaixo_60=",lentos," pico_ms=",pico*.001)
	await process_frame
	await process_frame
	current_scene.queue_free()
	SomDaCena.limpar()
	preload("res://music/music.gd").limpar()
	for k in 130:
		await process_frame
		OS.delay_msec(6)
	quit(0 if ok else 1)
