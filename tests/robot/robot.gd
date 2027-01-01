extends "res://tests/robot_base.gd"
# Inspirado em qa-jogador/face1. O único canal de comando é Input.
var abertura := 0
var inicio := 0
var args := OS.get_cmdline_user_args()


func etapa(nome: String) -> void:
    marco = nome
    print("ETAPA ",nome," ",Time.get_datetime_string_from_system(true),"Z s=",quadro/60.0," pos=",pos()," tela=",ler())
    await foto(nome)

func terminar(ok: bool) -> void:
    if fechando: return
    fechando = true
    print("RESULTADO ", "TITULO" if ok else "PAROU"," etapa=",marco," s=",quadro/60.0," min=",quadro/3600.0," jogavel_min=",(quadro-abertura)/3600.0," parede_s=",(Time.get_ticks_msec()-inicio)/1000.0," parado_s=",(quadro-vivo)/60.0," pos=",pos()," alvo=",alvo()," ultimo=",ultimo," motivo=",motivo," entradas=",seguradas," seed=",rng.seed," pad=",pad)
    enviar([])
    if not ok: await foto("parou")
    quit(0 if ok else 1)


func iniciar() -> void:
    pasta = args[0]
    rng.seed = int(args[1])
    pad = args[2] == "comando"
    print("PARTIDA ",args)
    inicio = Time.get_ticks_msec()
    # A carta carrega em outra thread. Só medir passos jogáveis ao entrar.
    if change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene")) != OK:
        quit(2)
        return
    await scene_changed
    menu = current_scene
    if not await carregar(func(): return root.gui_get_focus_owner() == menu.comecar,"Começar"):
        terminar(false)
        return
    await esperar(120)
    physics_frame.connect(contar)
    await etapa("00-menu")
    await toque(5)
    if not await carregar(func(): return menu.historia != null and not menu.carta._raiz.is_visible_in_tree() and not menu.tela.visible,"abertura"):
        terminar(false)
        return
    abertura = quadro
    vivo = quadro
    physics_frame.connect(vigiar)
    h = menu.historia
    corpo = h.vila.menino
    await esperar(120)
    await etapa("01-abertura")
    terminar(await jogar())


func camera() -> Basis:
    return root.get_camera_3d().global_basis

func direcao(d: Vector2) -> Array:
    var base := camera()
    var x := d.normalized().dot(plano(base.x).normalized())
    var z := d.normalized().dot(plano(base.z).normalized())
    var a := []
    if absf(x) > .39: a.append(1 if x>0 else 0)
    if absf(z) > .39: a.append(3 if z>0 else 2)
    return a

func chegou(de: Vector3, destino: Vector2, raio: float, porta: bool, aviso) -> bool:
    return (porta and absf(pos().y-de.y)>2) or (aviso != null and acao(aviso)) or (not porta and destino.distance_to(plano(pos()))<raio)

func pos_mae() -> Vector3:
    return h.porto.get_node("Mae").global_position

func esperar_forja() -> bool:
    enviar([])
    var texto := alvo()
    var desde := quadro
    var inicio_espera := quadro
    var tentou := false
    while quadro-inicio_espera < 2700:
        if texto != alvo():
            texto = alvo()
            desde = quadro
            tentou = false
        if "Abra a porta da forja" in texto:
            await esperar(rng.randi_range(10,26))
            return true
        if not tentou and "até a forja" in texto and quadro-desde >= 720:
            tentou = true
            var origem := pos()
            var mae := pos_mae()
            # Sair para o lado da rua mais distante da mãe.
            var lado := Vector2.RIGHT if origem.x >= mae.x else Vector2.LEFT
            for sentido in [1,-1]:
                var ponto := plano(origem)+lado*1.35*float(sentido)
                for i in 30:
                    if plano(pos()).distance_to(plano(origem)) >= 1.15: break
                    enviar(direcao(ponto-plano(pos())))
                    await esperar(3)
                enviar([])
                await esperar(6)
                var metros := plano(pos()).distance_to(plano(origem))
                if metros >= 1 and metros <= 2:
                    print("ESPERA DESBLOQUEADA ",marco," q=",quadro," menino=",origem," mae=",mae," agora=",pos()," mae_agora=",pos_mae()," m=",metros)
                    break
                print("ESPERA BLOQUEADA ",marco," menino=",pos()," mae=",pos_mae()," m=",metros)
            continue
        await physics_frame
    motivo = "esperava Abra a porta da forja"
    return false

func andar(destino: Vector2, raio := .4, porta := false, aviso = null) -> bool:
    var de := pos()
    print("RUMO ",quadro," ",de," -> ",destino)
    var inicio_trecho := quadro
    var progresso := quadro
    var melhor := INF
    var tentativas := 0
    while quadro-inicio_trecho < 900:
        var d := destino-plano(pos())
        if chegou(de,destino,raio,porta,aviso):
            enviar([])
            return true
        if d.length() < melhor-.08:
            melhor = d.length()
            progresso = quadro
        if quadro-progresso >= 120:
            enviar([])
            print("CONTORNO ",quadro," ",marco," pos=",pos()," alvo=",destino," sem_avanco=",quadro-progresso)
            await esperar(3)
            if chegou(de,destino,raio,porta,aviso): return true
            var inicio_lado := plano(pos())
            var lateral := d.normalized().orthogonal()
            if tentativas % 2: lateral = -lateral
            var largura := 1.15 if tentativas < 2 else 1.75
            tentativas += 1
            for i in 24:
                if chegou(de,destino,raio,porta,aviso): break
                var falta := largura-(plano(pos())-inicio_lado).dot(lateral)
                if falta <= 0: break
                enviar(direcao(lateral))
                await esperar(3)
            enviar([])
            print("RECALCULO ",quadro," ",pos()," -> ",destino)
            melhor = INF
            continue
        enviar(direcao(d))
        await esperar(3)
    enviar([])
    motivo = "caminho até "+str(destino)
    return false


const RUA = [[72,23],[79.4,26.6],[87.6,45.4],[95,47],[99.88,47.15]]
var PIER: Array:
    get: return [h.vila.plano("tavern",-4,2),Vector2(98,41),h.vila.plano("dock",-10,4),h.vila.plano("dock",-10,9)]
func rota(pontos: Array, volta := false) -> bool:
    for i in pontos.size():
        var p = pontos[-1-i] if volta else pontos[i]
        if not await andar(Vector2(p[0],p[1]),.52): return false
    return true

func casa() -> bool:
    if not await rota(RUA,true): return false
    if not await andar(Vector2(69.3662,21.2698),.24): return false
    return await andar(Vector2(69.3662,18.8698),.3,true)


func jogar() -> bool:
    if not await aguardar(func(): return "com o papai" in alvo(),"fim da abertura",9000): return false
    await esperar(48)
    await etapa("02-interior")
    if args.size()>3 and args[3]=="parado":
        await esperar(3300)
        return false
    if not await andar(h.vila.plano("home",-12,-16),.28): return false
    if not await andar(h.vila.plano("home",-12,-21.5),.3,true): return false
    await etapa("03-vila")
    await esperar(95)
    for ponto in [[72,23],[79.4,26.6],[87.6,45.4],[95,47],[99.88,47.15]]:
        if not await rota([ponto]): return false
        await esperar(rng.randi_range(38,72))
    await etapa("04-familia")
    if not await objetivo("Encontre o vovô"): return false
    await etapa("05-pier")
    if not await rota(PIER): return false
    if not await rota([h.vila.plano("dock",-10.3,13),h.vila.plano("dock",-9.8,16.3)]): return false
    await etapa("06-porto")
    if not await pescar(): return false
    await etapa("09-peixe")
    if not await rota(PIER,true): return false
    if not await andar(h.vila.plano("tavern",0,1.1)): return false
    await toque()
    if not await objetivo("Cozinhe"): return false
    await etapa("10-taverna")
    var painel = h.festa.convite
    if not await andar(Vector2(0,151.56),.14): return false
    if not await andar(Vector2(2.6,151.56),.25,false,painel): return false
    if not await andar(Vector2(2.84,150.31),.72,false,painel): return false
    if not await aguardar(func(): return acao(painel),"fogão",240): return false
    await toque()
    await etapa("11-cozinha")
    for i in 5:
        if not await aguardar(func(): return acao(painel),"cozinha",720): return false
        await toque()
        await esperar(16)
    await etapa("12-festa")
    if not await aguardar(func(): return not painel.pular.has_area(),"parabéns"): return false
    await esperar(30)
    if not await andar(Vector2(0,157),.45): return false
    if not await andar(Vector2(0,159.55),.32,false,painel): return false
    await toque()
    await etapa("13-mae")
    if not await objetivo("Volte para casa"): return false
    if not await casa(): return false
    if not await objetivo("Arrume o quarto"): return false
    await etapa("14-arrumar")
    for m in h.bagunca.get_children():
        if not await andar(plano(m.global_position),.95): return false
        await toque()
        await esperar(90)
    if not await objetivo("até a forja"): return false
    await etapa("15-oficina")
    if not await andar(h.vila.plano("home",-12,-21.5),.3,true): return false
    if not await rota(RUA): return false
    if not await rota([h.vila.plano("tavern",3,3.4),h.vila.plano("smith",9.4,2.4)]): return false
    # Espere junto à porta, deixando a rua livre para a mãe passar.
    var o = h.oficina
    var porta := plano(o.porta.base.global_position)
    # Aproximação frontal. A diagonal até a fechadura cruza o pilar lateral.
    if not await andar(porta + Vector2(-.162,1.34),.32): return false
    print("CHEGADA ",quadro," menino=",pos()," mae=",h.porto.get_node("Mae").global_position," porta=",porta," tela=",ler())
    if not await esperar_forja(): return false
    if not await andar(porta,1.6): return false
    await toque()
    if not await objetivo("Procure pistas"): return false
    await etapa("16-pistas")
    for id in ["achado_menino","achado_mico"]:
        if not await andar(plano(o.get_node(id).global_position),1.4): return false
        await toque()
        if not await objetivo("1 de 2" if id=="achado_menino" else "Saia da forja"): return false
    await etapa("17-regresso")
    if not await andar(plano(o.sala.to_global(Vector3(3.21,0,2.96))),.48): return false
    await toque()
    if not await objetivo("Volte para casa"): return false
    if not await rota([h.vila.plano("smith",9.4,2.4),h.vila.plano("tavern",3,3.4)]): return false
    if not await casa(): return false
    if not await objetivo("escute"): return false
    await etapa("18-noite")
    if not await andar(h.vila.plano("home",-12,-20)): return false
    await toque()
    if not await objetivo("Abra o livro"): return false
    await etapa("19-livro")
    await toque()
    await esperar(90)
    for i in 3:
        await toque(1)
        await esperar(55)
    await toque()
    if not await objetivo("janela do quarto"): return false
    await etapa("20-janela")
    if not await andar(h.vila.plano("home",-12,-14.1)): return false
    await toque()
    if not await objetivo("sem fazer barulho"): return false
    await etapa("21-rua")
    if not await rota(RUA): return false
    if not await andar(h.vila.plano("tavern",0,1.4)): return false
    await toque()
    if not await objetivo("Troque para o Caju"): return false
    await etapa("22-rede")
    await trocar(h.vila.mico)
    if not await objetivo("Suba pela rede"): return false
    if not await andar(h.vila.plano("tavern",-3.4,2.4),.35): return false
    if not await andar(h.vila.plano("tavern",-3.4,.7),.38): return false
    if not await aguardar(func(): return acao(h.noite.convite),"varanda",240): return false
    await toque()
    if not await objetivo("Pegue as coisas"): return false
    corpo = h.vila.menino
    await etapa("23-equipar")
    if not await equipar(): return false
    return await navegar()


# Malha esparsa em pente. A espinha atravessa a sala entre os bancos,
# os braços chegam ao alcance de cada objeto sem cruzar uma mesa.

func equipar() -> bool:
    var ids := ["mochila","faixa","lanterna","corda","luneta","comida"]
    var textos := ["1 de 6","2 de 6","3 de 6","no alto","5 de 6","Tudo pronto"]
    var sala = h.noite.sala
    for i in ids.size():
        if i==4: await trocar(h.vila.mico)
        var item := plano(sala.get_node("item_"+ids[i]).global_position)
        print("ITEM ",ids[i]," ",item," de ",pos())
        if i<4:
            if not await corredor(item,1.18): return false
        else:
            if not await corredor(Vector2(item.x,159.4),.28): return false
            await esperar(10)
            if i==4:
                enviar([5])
            else:
                # Encostar de frente. A câmera gira durante a aproximação.
                var piso := pos().y
                for passo in 20:
                    var antes := pos()
                    enviar(direcao(Vector2(item.x-antes.x,1)))
                    await esperar(2)
                    if pos().y>piso+.03 or (passo>0 and pos().z-antes.z<.01): break
                print("FACE ",pos()," câmera=",root.get_camera_3d().global_basis.z)
                enviar([2])
            var pico := pos().y
            for k in 110:
                pico = maxf(pico,pos().y)
                if acao(h.noite.convite): break
                await esperar(1)
            enviar([])
            print("ALCANCE ",ids[i]," pico=",pico," pos=",pos()," pegar=",acao(h.noite.convite))
        if not await aguardar(func(): return acao(h.noite.convite),ids[i],45): return false
        await toque()
        if not await objetivo(textos[i]): return false
        if i>=4: await esperar(60)
    print("APOIO ",pos())
    if pos().y>83.0:
        await toque(5)
        await esperar(85)
    await trocar(h.vila.menino)
    if not await corredor(plano(sala.get_node("saida").global_position),.95): return false
    await toque()
    return await objetivo("barco do vovô")


func navegar() -> bool:
    await etapa("24-embarque")
    if not await rota(PIER): return false
    if not await andar(h.vila.plano("dock",-9,16.5)): return false
    await toque()
    if not await objetivo("Suba a vela"): return false
    corpo = h.mar.barco
    if not await aguardar(func(): return not menu.carta._raiz.is_visible_in_tree() and h.tela.preto.color.a < .01 and absf(pos().y) > .001,"barco visível",2400): return false
    await etapa("25-vela")
    for i in 3: await toque(2)
    if not await objetivo("agulha vermelha"): return false
    if not await aguardar(func(): return "Vá até a luz" in alvo(),"luz",5400): return false
    await etapa("26-farol")
    if not await aguardar(titulo,"título final",6000): return false
    await etapa("27-titulo")
    return true
