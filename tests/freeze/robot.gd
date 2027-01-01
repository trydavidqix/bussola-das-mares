extends "res://tests/robot_base.gd"
# Inspirado em qa-jogador/face1. O único canal de comando é Input.
var abertura := 0
var inicio := 0
var retomar := -1
var args := OS.get_cmdline_user_args()


func etapa(nome: String) -> void:
    marco = nome
    print("ETAPA ",nome," ",Time.get_datetime_string_from_system(true),"Z s=",quadro/60.0," pos=",pos()," tela=",ler())
    var n := int(nome.left(2))
    if retomar>=0:
        if n>retomar:
            print("AVANCO ",retomar," -> ",n," ",ler())
            quit(0)
            await esperar(999)
        return
    if n == 27: return
    if args[3]=="controle" and n>=2:
        menu.viagem.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
    if n>1 and FileAccess.file_exists("user://viagem_demo.cfg"):
        print("SAVE ",n," ",menu.viagem.le())
        DirAccess.copy_absolute(ProjectSettings.globalize_path("user://viagem_demo.cfg"),pasta+"/"+str(n)+".cfg")
    var modo := str(args[3])
    if modo=="pausa":
        await toque(7)
        print("PAUSA ",n," ",paused)
        if paused:
            await toque(7)
            await esperar(40)
        print("VOLTOU ",n," ",not paused)
    if modo=="troca":
        await toque(8)
        await esperar(45)
        if n>=22 and n<=24 and h.noite.dupla.atual()==&"mico": await trocar(h.vila.menino)
    if modo=="agua" and n in [5,6,9,13,22,24]:
        await banho(n)
    if modo=="fuga" and n in [2,3,5,9,10,13,14,15,16,17,18,19,20,21,22,23,24]:
        var inicio_fuga := plano(pos())
        enviar([0,6])
        await esperar(55)
        enviar([])
        print("FUGA ",n," ",pos())
        await andar(inicio_fuga,.35)
    if modo=="fuga" and n==6:
        var porto := plano(pos())
        await andar(Vector2(-10,10))
        print("FUGA ",n," ",pos())
        await andar(porto)
    if modo=="tudo":
        enviar([0,1,2,3,4,5,6,8])
        await esperar(3)
        enviar([])
        await esperar(8)
        if n in [22,23,24]:
            for atraso in [0,60]:
                await esperar(atraso)
                print("ATIVO ",n," ",h.noite.dupla.atual()," voo=",h.noite.dupla._voando," ",pos()," ",h.vila.mico.global_position)
        if n in [22,23,24] and h.noite.dupla.atual()==&"mico": await trocar(h.vila.menino)
    print("CASO ",modo," ",n," ",pos()," ",ler())

func terminar(ok: bool) -> void:
    if fechando: return
    fechando = true
    print("RESULTADO ", ("TRECHO" if retomar>=0 else "TITULO") if ok else "PAROU"," etapa=",marco," s=",quadro/60.0," min=",quadro/3600.0," jogavel_min=",(quadro-abertura)/3600.0," parede_s=",(Time.get_ticks_msec()-inicio)/1000.0," parado_s=",(quadro-vivo)/60.0," pos=",pos()," alvo=",alvo()," ultimo=",ultimo," motivo=",motivo," entradas=",seguradas," seed=",rng.seed," pad=",pad)
    enviar([])
    if not ok: await foto("parou")
    quit(0 if ok else 1)


func iniciar() -> void:
    pasta = args[0]
    if args.size()>4:
        retomar = int(args[4])
        if DirAccess.copy_absolute(args[5],ProjectSettings.globalize_path("user://viagem_demo.cfg"))!=OK:
            quit(8)
            return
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
    if not await carregar(func(): return root.gui_get_focus_owner() == (menu.continuar if retomar>=0 else menu.comecar),"Começar"):
        terminar(false)
        return
    await esperar(120)
    physics_frame.connect(contar)
    if retomar<0: await etapa("00-menu")
    else: print("CONTINUAR ",retomar," ",menu.viagem.le())
    if args[3]!="tudo": await toque(5)
    if not await carregar(func(): return menu.historia != null and not menu.carta._raiz.is_visible_in_tree() and not menu.tela.visible,"abertura"):
        terminar(false)
        return
    abertura = quadro
    vivo = quadro
    physics_frame.connect(vigiar)
    h = menu.historia
    corpo = h.vila.menino
    if retomar>=0:
        await esperar(45)
        print("RETOMOU ",retomar," ",pos()," ",ler())
        terminar(await trecho(retomar))
        return
    await esperar(120)
    await etapa("01-abertura")
    terminar(await jogar())


func direcao(d: Vector2) -> Array:
    var base := root.get_camera_3d().global_basis
    var x := d.normalized().dot(plano(base.x).normalized())
    var z := d.normalized().dot(plano(base.z).normalized())
    var a := []
    if absf(x) > .39: a.append(1 if x>0 else 0)
    if absf(z) > .39: a.append(3 if z>0 else 2)
    return a

func andar(destino: Vector2, raio := .4, porta := false, aviso = null) -> bool:
    var de := pos()
    print("RUMO ",quadro," ",de," -> ",destino)
    for i in 300:
        var d := destino-plano(pos())
        if (porta and absf(pos().y-de.y)>2) or (aviso != null and acao(aviso)) or (not porta and d.length()<raio):
            enviar([])
            return true
        enviar(direcao(d)+([6] if args[3]=="bloqueio" and int(marco.left(2)) in [3,5,13,15,17] and not int(marco.left(2)) in medidos and d.length()>1.0 else []))
        await esperar(3)
    if pos().y<-.36 and marco=="24-embarque":
        for ponto in [Vector2(-6,7),Vector2(-7,12),Vector2(-10,12)]:
            print("SAIDA ",quadro," ",pos()," -> ",ponto)
            for i in 140:
                var delta: Vector2 = ponto-plano(pos())
                if delta.length()<.32: break
                enviar(direcao(delta)+([5] if i%18==0 else []))
                await esperar(4)
            enviar([])
            await esperar(25)
        print("LATERAL ",quadro," ",pos())
        if pos().y>-.36 and plano(pos()).distance_to(Vector2(-10,12))<.8: return true
    for tentativa in 12:
        var rumo := destino-plano(pos())
        print("REPOSICIONA ",quadro," ",pos()," ",destino)
        enviar(direcao(rumo.rotated(1.45 if tentativa%2==0 else -1.45))+[5])
        await esperar(22+tentativa)
        enviar([])
        await esperar(5)
        for passo in 45:
            var dif := destino-plano(pos())
            if (porta and absf(pos().y-de.y)>2) or (aviso != null and acao(aviso)) or (not porta and dif.length()<raio):
                enviar([])
                print("RECUPEROU ",quadro," ",pos())
                return true
            enviar(direcao(dif)+([5] if passo%16==0 else []))
            await esperar(6)
    motivo = "caminho até "+str(destino)
    return false


const RUA = [[-8.6,-11.4],[-7,-9.6],[-7,.8],[-3.4,3.2]]
const PIER = [[-3.5,3.6],[-9.9,3.8],[-10,9]]
func rota(pontos: Array, volta := false) -> bool:
    for i in pontos.size():
        var p = pontos[-1-i] if volta else pontos[i]
        if args[3]=="bloqueio":
            var n := int(marco.left(2))
            if n in [3,15] and p[0]==-7 and p[1] in [-5,.8]:
                if not n in medidos and not await interceptar(n,Vector2(-7,-3.3),Vector2.DOWN): return false
                if n==3 and p[1]==-5: continue
            if n in [13,17] and p[1]==-9.6:
                if not await interceptar(n,Vector2(-7,-7.2),Vector2.UP): return false
            if n==5 and p[0]==-9.9:
                if not await interceptar(n,Vector2(-8,4),Vector2.LEFT): return false
        if not await andar(Vector2(p[0],p[1]),.52): return false
    return true

var medidos := {}
func interceptar(n:int, ponto:Vector2, eixo:Vector2) -> bool:
    var guia = h._guia if n==3 else (h.porto.get_node("AvoPescador") if n==5 else h.volta.mae)
    ponto += eixo*rng.randf_range(-.45,.45)
    if not await andar(ponto,.19): return false
    await esperar(10)
    if n==5:
        var inicio_avo := plano(guia.global_position)
        var alvo_avo := inicio_avo.direction_to(Vector2(-3.5,3.6))
        if not await andar(inicio_avo+alvo_avo*rng.randf_range(1.05,1.25),.18): return false
        await esperar(10)
    for passo in 5:
        if pos().distance_to(guia.global_position)<4.8: break
        print("REAPROXIMA ",n," ",pos()," guia=",guia.global_position)
        var recuo := plano(pos())-eixo*1.35
        if not await andar(recuo,.24): return false
        await esperar(10)
    var frente := (plano(pos())-plano(guia.global_position)).dot(eixo)
    print("FRENTE ",n," ",quadro," ",pos()," guia=",guia.global_position," ganho=",frente)
    var minima := 999.0
    for i in 32:
        await esperar(15)
        var dist := plano(pos()).distance_to(plano(guia.global_position))
        if dist<minima:
            minima=dist
            print("PERTO ",n," ",quadro," ",pos()," guia=",guia.global_position," d=",dist)
    print("RETOMA ",n," ",quadro," ",pos()," guia=",guia.global_position," frente=",frente," minima=",minima)
    medidos[n]=true
    return true

func casa() -> bool:
    if not await rota(RUA,true): return false
    if not await andar(Vector2(-10.45,-13),.24): return false
    return await andar(Vector2(-10.45,-15.4),.3,true)


func jogar() -> bool:
    if not await aguardar(func(): return "com o papai" in alvo(),"fim da abertura",9000): return false
    await esperar(48)
    await etapa("02-interior")
    if args.size()>3 and args[3]=="parado":
        await esperar(3300)
        return false
    if not await andar(Vector2(-12,-16),.28): return false
    if not await andar(Vector2(-12,-21.5),.3,true): return false
    await etapa("03-vila")
    if args[3]=="agua3": await banho(3)
    if args[3]!="bloqueio": await esperar(95)
    for ponto in [[-8.6,-11.4],[-7,-9.6],[-7,-5],[-7,.8],[-3.4,3.2]]:
        if not await rota([ponto]): return false
        if args[3]!="bloqueio": await esperar(rng.randi_range(38,72))
    if args[3]=="agua" and not await aguardar(func(): return "Pronto, filho" in ler(),"primeira fala"): return false
    if args[3]=="bloqueio":
        for i in 6:
            await esperar(90)
            print("PRACA ",quadro," ",pos()," pai=",h._guia.global_position if h._guia!=null else null," ",ler())
            if "taverna da vovó" not in alvo(): break
        if "taverna da vovó" in alvo():
            if not await rota([[-7,.8],[-7,-5],[-7,-9.6]]): return false
            await esperar(80)
            if not await rota([[-7,-5],[-7,.8],[-3.4,3.2]]): return false
    await etapa("04-familia")
    if args[3]=="agua": await banho(4)
    if not await objetivo("Encontre o vovô"): return false
    await etapa("05-pier")
    if not await rota(PIER): return false
    if not await rota([[-10.3,13],[-9.8,16.3]]): return false
    if args[3]=="bloqueio": print("PIER_AVO ",pos()," guia=",h.porto.get_node("AvoPescador").global_position," ",ler())
    await etapa("06-porto")
    if not await pescar(): return false
    await etapa("09-peixe")
    if not await rota(PIER,true): return false
    if not await andar(Vector2(0,1.1)): return false
    await toque()
    if not await objetivo("Cozinhe"): return false
    await etapa("10-taverna")
    var painel = h.festa.convite
    if not await andar(Vector2(0,151.56),.14): return false
    if not await andar(Vector2(2.6,151.56),.43,false,painel): return false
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
    if args[3]=="pausa":
        if not await aguardar(func(): return h.festa.modo not in ["velas","palmas"],"fim da festa"): return false
        await toque(7)
        print("SALA PAUSA ",paused," ",pos())
        if not paused: return false
        await toque(7)
        await esperar(40)
        print("SALA VOLTOU ",not paused," ",pos())
        if paused: return false
    if args[3]=="fuga":
        await andar(Vector2(0,151.56))
        print("FUGA 12 ",pos())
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
    if not await andar(Vector2(-12,-21.5),.3,true): return false
    if args[3]=="agua": await banho(int(marco.left(2)))
    if not await rota(RUA): return false
    if not await rota([[3,3.4],[9.4,2.4]]): return false
    # Espere junto à porta, deixando a rua livre para a mãe passar.
    var o = h.oficina
    var porta := plano(o.porta.base.global_position)
    # Aproximação frontal. A diagonal até a fechadura cruza o pilar lateral.
    if not await andar(porta + Vector2(0,1.35),.32): return false
    print("CHEGADA ",quadro," menino=",pos()," mae=",h.porto.get_node("Mae").global_position," porta=",porta," tela=",ler())
    if not await objetivo("Abra a porta da forja"): return false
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
    if not await rota([[9.4,2.4],[3,3.4]]): return false
    if args[3]=="agua": await banho(17)
    if not await casa(): return false
    if not await objetivo("escute"): return false
    await etapa("18-noite")
    if not await andar(Vector2(-12,-20)): return false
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
    if not await andar(Vector2(-12,-14.1)): return false
    await toque()
    if not await objetivo("sem fazer barulho"): return false
    await etapa("21-rua")
    if args[3]=="agua": await banho(int(marco.left(2)))
    if not await rota(RUA): return false
    if not await andar(Vector2(0,1.4)): return false
    await toque()
    if not await objetivo("Troque para o Caju"): return false
    await etapa("22-rede")
    await trocar(h.vila.mico)
    if not await objetivo("Suba pela rede"): return false
    if not await subir_rede(): return false
    if args[3]=="troca" and not await critica(22,"varanda"): return false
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
    if args[3]=="tudo":
        await trocar(h.vila.menino)
        await trocar(h.vila.mico)
        print("APOIO DEPOIS ",pos()," ",h.noite.dupla.atual())
    if pos().y>3.0:
        await toque(5)
        await esperar(85)
    await trocar(h.vila.menino)
    if not await corredor(plano(sala.get_node("saida").global_position),.95): return false
    await toque()
    return await objetivo("barco do vovô")


func critica(n:int, pista:String) -> bool:
    var dupla = h.noite.dupla
    var antes = dupla.atual()
    if not await aguardar(func(): return h.noite.pista()==pista and acao(h.noite.convite),"ação "+pista,300): return false
    print("CRITICA ",n," ",quadro," ",antes," ",pos()," ",h.noite.pista())
    await toque(8)
    await esperar(70)
    print("APOS_Q ",n," ",dupla.atual()," ",pos()," ",h.noite.pista())
    if dupla.atual()!=antes: await trocar(corpo)
    if not await aguardar(func(): return h.noite.pista()==pista and acao(h.noite.convite),"recuperar "+pista,300):
        if n!=22: return false
        if not await andar(Vector2(-3.4,2.4),.35) or not await andar(Vector2(-3.4,.7),.38): return false
        if not await aguardar(func(): return h.noite.pista()==pista and acao(h.noite.convite),"subir novamente",300): return false
    print("ACAO ",n," ",quadro," ",dupla.atual()," ",pos()," ",h.noite.pista())
    return dupla.atual()==antes

func desviar(n:int) -> void:
    var de := plano(pos())
    var curso:float = corpo._guinada
    var lado := rng.randi_range(0,1)
    var tempo := rng.randi_range(22,29)
    enviar([lado])
    await esperar(tempo)
    enviar([])
    await esperar(44)
    var transversal := Vector2(-sin(curso),-cos(curso)).cross(plano(pos())-de)
    print("DESVIO ",n," ",de," -> ",pos()," lateral=",transversal," vela=",corpo.posicao_vela," ",ler())
    enviar([1-lado])
    await esperar(tempo)
    enviar([])
    await esperar(30)
    print("RUMO_REPOSTO ",n," ",pos()," erro=",angle_difference(curso,corpo._guinada))

func navegar() -> bool:
    await etapa("24-embarque")
    if not await rota(PIER): return false
    if not await andar(Vector2(-8.3,10.9)): return false
    if args[3]=="troca" and not await critica(24,"barco"): return false
    await toque()
    if not await objetivo("Suba a vela"): return false
    corpo = h.mar.barco
    if not await aguardar(func(): return not menu.carta._raiz.is_visible_in_tree() and h.tela.preto.color.a < .01 and absf(pos().y) > .001,"barco visível",2400): return false
    await etapa("25-vela")
    for i in 3: await toque(2)
    if not await objetivo("agulha vermelha"): return false
    if args[3]=="fuga": await desviar(25)
    if not await aguardar(func(): return "Vá até a luz" in alvo(),"luz",5400): return false
    await etapa("26-farol")
    if args[3]=="fuga": await desviar(26)
    if not await aguardar(titulo,"título final",6000): return false
    await etapa("27-titulo")
    return true

func banho(n:int) -> void:
    var origem := plano(pos())
    if n in [3,15,21]: await rota(RUA)
    if not n in [6,9]: await rota(PIER)
    await andar(Vector2(-10,12),.45)
    for i in 100:
        enviar(direcao(Vector2(1,0)))
        await esperar(3)
        if pos().y<-.36: break
    enviar([])
    print("AGUA ",n," ",pos()," ",ler())
    await andar(Vector2(-10,12),.48)
    if not n in [6,9]: await rota(PIER,true)
    if n in [3,15,21]: await rota(RUA,true)
    await andar(origem,.55)
    print("MARGEM ",n," ",pos()," ",ler())

func trecho(n:int) -> bool:
    if n in [7,8]:
        if not await pescar(): return false
        await etapa("09-peixe")
        return true
    if n>=25: corpo=h.mar.barco
    match n:
        2:
            await etapa("02-interior")
            if args.size()>3 and args[3]=="parado":
                await esperar(3300)
                return false
            if not await andar(Vector2(-12,-16),.28): return false
            if not await andar(Vector2(-12,-21.5),.3,true): return false
            print("AVANCO ",n," ",pos()," ",ler())
        3:
            await etapa("03-vila")
            if args[3]=="agua": await banho(3)
            await esperar(95)
            for ponto in [[-8.6,-11.4],[-7,-9.6],[-7,-5],[-7,.8],[-3.4,3.2]]:
                if not await rota([ponto]): return false
                await esperar(rng.randi_range(38,72))
            print("AVANCO ",n," ",pos()," ",ler())
        4:
            await etapa("04-familia")
            if "papai" in alvo() and not await andar(Vector2(-3.4,3.2)): return false
            if not await objetivo("Encontre o vovô"): return false
            print("AVANCO ",n," ",pos()," ",ler())
        5:
            await etapa("05-pier")
            if not await rota(PIER): return false
            if not await rota([[-10.3,13],[-9.8,16.3]]): return false
            print("AVANCO ",n," ",pos()," ",ler())
        6:
            await etapa("06-porto")
            if not await pescar(): return false
        9:
            await etapa("09-peixe")
            if not await rota(PIER,true): return false
            if not await andar(Vector2(0,1.1)): return false
            await toque()
            if not await objetivo("Cozinhe"): return false
            print("AVANCO ",n," ",pos()," ",ler())
        10:
            await etapa("10-taverna")
            var painel = h.festa.convite
            if not await andar(Vector2(0,151.56),.14): return false
            if not await andar(Vector2(2.6,151.56),.43,false,painel): return false
            if not await andar(Vector2(2.84,150.31),.72,false,painel): return false
            if not await aguardar(func(): return acao(painel),"fogão",240): return false
            await toque()
            print("AVANCO ",n," ",pos()," ",ler())
        11:
            var painel = h.festa.convite
            await etapa("11-cozinha")
            for i in 5:
                if not await aguardar(func(): return acao(painel),"cozinha",720): return false
                await toque()
                await esperar(16)
            print("AVANCO ",n," ",pos()," ",ler())
        12:
            var painel = h.festa.convite
            await etapa("12-festa")
            if not await aguardar(func(): return not painel.pular.has_area(),"parabéns"): return false
            await esperar(30)
            if not await andar(Vector2(0,157),.45): return false
            if not await andar(Vector2(0,159.55),.32,false,painel): return false
            await toque()
            print("AVANCO ",n," ",pos()," ",ler())
        13:
            await etapa("13-mae")
            if not await objetivo("Volte para casa"): return false
            if not await casa(): return false
            if not await objetivo("Arrume o quarto"): return false
            print("AVANCO ",n," ",pos()," ",ler())
        14:
            await etapa("14-arrumar")
            for m in h.bagunca.get_children():
                if not await andar(plano(m.global_position),.95): return false
                await toque()
                await esperar(90)
            if not await objetivo("até a forja"): return false
            print("AVANCO ",n," ",pos()," ",ler())
        15:
            await etapa("15-oficina")
            if not await andar(Vector2(-12,-21.5),.3,true): return false
            if args[3]=="agua": await banho(int(marco.left(2)))
            if not await rota(RUA): return false
            if not await rota([[3,3.4],[9.4,2.4]]): return false
            # Espere junto à porta, deixando a rua livre para a mãe passar.
            var o = h.oficina
            var porta := plano(o.porta.base.global_position)
            # Aproximação frontal. A diagonal até a fechadura cruza o pilar lateral.
            if not await andar(porta + Vector2(0,1.35),.32): return false
            print("CHEGADA ",quadro," menino=",pos()," mae=",h.porto.get_node("Mae").global_position," porta=",porta," tela=",ler())
            if not await objetivo("Abra a porta da forja"): return false
            if not await andar(porta,1.6): return false
            await toque()
            if not await objetivo("Procure pistas"): return false
            print("AVANCO ",n," ",pos()," ",ler())
        16:
            var o = h.oficina
            await etapa("16-pistas")
            for id in ["achado_menino","achado_mico"]:
                if not await andar(plano(o.get_node(id).global_position),1.4): return false
                await toque()
                if not await objetivo("1 de 2" if id=="achado_menino" else "Saia da forja"): return false
            print("AVANCO ",n," ",pos()," ",ler())
        17:
            var o = h.oficina
            await etapa("17-regresso")
            if not await andar(plano(o.sala.to_global(Vector3(3.21,0,2.96))),.48): return false
            await toque()
            if not await objetivo("Volte para casa"): return false
            if not await rota([[9.4,2.4],[3,3.4]]): return false
            if args[3]=="agua": await banho(17)
            if not await casa(): return false
            if not await objetivo("escute"): return false
            print("AVANCO ",n," ",pos()," ",ler())
        18:
            await etapa("18-noite")
            if not await andar(Vector2(-12,-20)): return false
            await toque()
            if not await objetivo("Abra o livro"): return false
            print("AVANCO ",n," ",pos()," ",ler())
        19:
            await etapa("19-livro")
            await toque()
            await esperar(90)
            for i in 3:
                await toque(1)
                await esperar(55)
            await toque()
            if not await objetivo("janela do quarto"): return false
            print("AVANCO ",n," ",pos()," ",ler())
        20:
            await etapa("20-janela")
            if not await andar(Vector2(-12,-14.1)): return false
            await toque()
            if not await objetivo("sem fazer barulho"): return false
            print("AVANCO ",n," ",pos()," ",ler())
        21:
            await etapa("21-rua")
            if args[3]=="agua": await banho(int(marco.left(2)))
            if not await rota(RUA): return false
            if not await andar(Vector2(0,1.4)): return false
            await toque()
            if not await objetivo("Troque para o Caju"): return false
            print("AVANCO ",n," ",pos()," ",ler())
        22:
            if not await objetivo("Troque para o Caju"): return false
            await etapa("22-rede")
            await trocar(h.vila.mico)
            if not await objetivo("Suba pela rede"): return false
            if not await subir_rede(): return false
            await toque()
            if not await objetivo("Pegue as coisas"): return false
            corpo = h.vila.menino
            print("AVANCO ",n," ",pos()," ",ler())
        23:
            await etapa("23-equipar")
            if not await equipar(): return false
            print("AVANCO ",n," ",pos()," ",ler())
        24:
            await etapa("24-embarque")
            if not await rota(PIER): return false
            if not await andar(Vector2(-8.3,10.9)): return false
            await toque()
            if not await objetivo("Suba a vela"): return false
            corpo = h.mar.barco
            if not await aguardar(func(): return not menu.carta._raiz.is_visible_in_tree() and h.tela.preto.color.a < .01 and absf(pos().y) > .001,"barco visível",2400): return false
            print("AVANCO ",n," ",pos()," ",ler())
        25:
            if not await objetivo("Suba a vela"): return false
            corpo = h.mar.barco
            if not await aguardar(func(): return not menu.carta._raiz.is_visible_in_tree() and h.tela.preto.color.a < .01 and corpo.is_physics_processing(),"comando do barco",2400): return false
            await etapa("25-vela")
            for tentativa in 10:
                for i in 3: await toque(2)
                print("VELA ",quadro," ",corpo.posicao_vela," ",pos()," ",ler())
                if corpo.posicao_vela>0: break
                await esperar(45)
            if not await objetivo("agulha vermelha"): return false
            if not await aguardar(func(): return "Vá até a luz" in alvo(),"luz",5400): return false
            print("AVANCO ",n," ",pos()," ",ler())
        26:
            await etapa("26-farol")
            if not await aguardar(titulo,"título final",6000): return false
    return true

func subir_rede() -> bool:
    # A inércia lateral pode levar o Caju por fora da rede, no mesmo x,z do alvo.
    for tentativa in 3:
        if not await andar(Vector2(-3.4,2.6),.26): return false
        await esperar(24)
        print("ALINHADO ",quadro," ",pos())
        if not await andar(Vector2(-3.4,.7),.38): return false
        for i in 240:
            if acao(h.noite.convite): return true
            await esperar(1)
            if i>=45 and pos().y<2.0: break
        print("RECUA_REDE ",quadro," ",pos())
    motivo = "sem convite na varanda após três aproximações"
    return false
