@abstract
extends SceneTree

@abstract func andar(destino: Vector2, raio := .4, porta := false, aviso = null) -> bool
@abstract func etapa(nome: String) -> void
@abstract func iniciar() -> void
@abstract func terminar(ok: bool) -> void


const TECLAS = [KEY_A,KEY_D,KEY_W,KEY_S,KEY_E,KEY_SPACE,KEY_SHIFT,KEY_ESCAPE,KEY_Q]
const BOTOES = [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN,JOY_BUTTON_X,JOY_BUTTON_A,JOY_BUTTON_B,JOY_BUTTON_START,JOY_BUTTON_LEFT_SHOULDER]
var seguradas := []
var rng := RandomNumberGenerator.new()
var pasta := ""
var pad := false
var quadro := 0
var marco := "carga"
var ultimo := ""
var motivo := ""
var menu
var h
var corpo
var vivo := 0
var sinal := ""
var ancora := Vector3.ZERO
var fechando := false
func _initialize() -> void:
    iniciar.call_deferred()


func pos() -> Vector3:
    return corpo.global_position if is_instance_valid(corpo) else Vector3.ZERO


func alvo() -> String:
    if not is_instance_valid(h) or not h.tela.alvo.is_visible_in_tree(): return ""
    return h.tela.alvo.text


func ler() -> String:
    var s := alvo()
    if s != "": ultimo = s
    if is_instance_valid(h) and h.tela.fala.is_visible_in_tree():
        s += "|" + h.tela.fala.text
    return s


func contar() -> void:
    quadro += 1


func vigiar() -> void:
    if fechando: return
    var tela := ler()
    if tela != sinal or pos().distance_to(ancora) > .35:
        ancora = pos()
        vivo = quadro
        if tela != sinal: print("TELA ", quadro," ",tela)
        sinal = tela
    if quadro % 180 == 0: print("POS ",quadro," ",marco," ",pos()," ",seguradas)
    if quadro-vivo >= 3000 or quadro >= 90000:
        motivo = "sem progresso" if quadro < 90000 else "limite total"
        terminar(false)


func enviar(lista: Array) -> void:
    for i in TECLAS.size():
        if (i in lista) == (i in seguradas): continue
        var e
        if pad:
            e = InputEventJoypadButton.new()
            e.button_index = BOTOES[i]
        else:
            e = InputEventKey.new()
            e.keycode = TECLAS[i]
            e.physical_keycode = TECLAS[i]
        e.pressed = i in lista
        print("INPUT ",quadro," ",e.as_text()," ", "DOWN" if e.pressed else "UP"," ",pos())
        Input.parse_input_event(e)
    seguradas = lista


func esperar(n: int) -> void:
    for i in n: await physics_frame


func toque(i := 4) -> void:
    enviar([i])
    await esperar(5)
    enviar([])
    await esperar(10)


func foto(nome: String) -> void:
    if DisplayServer.get_name() == "headless": return
    await process_frame
    RenderingServer.force_draw()
    var img := root.get_texture().get_image()
    var erro := img.save_jpg(pasta+"/"+nome+".jpg",.92)
    print("FOTO ",nome," ",img.get_size()," rc=",erro)
    if erro != OK: quit(2)


func aguardar(teste: Callable, descricao: String, limite := 2700) -> bool:
    enviar([])
    for i in limite:
        if teste.call(): return true
        await physics_frame
    motivo = "esperava " + descricao
    return false


func objetivo(texto: String) -> bool:
    if not await aguardar(func(): return texto in alvo(),texto): return false
    await esperar(rng.randi_range(10,26))
    return true


func carregar(teste: Callable, nome: String) -> bool:
    var t := Time.get_ticks_msec()
    while not teste.call():
        if Time.get_ticks_msec()-t > 120000:
            motivo = "carga "+nome
            return false
        await process_frame
    print("CARGA ",nome," parede_s=",(Time.get_ticks_msec()-t)/1000.0)
    return true


func plano(p: Vector3) -> Vector2:
    return Vector2(p.x,p.z)


func acao(painel) -> bool:
    return painel.is_visible_in_tree() and painel.acao.has_area()


func pesca() -> String:
    var painel = h.pesca.painel
    if not painel.is_visible_in_tree() or not painel.pesca.has_area(): return ""
    # A largura do botão desenhado identifica a legenda sem ler o lance.
    for s in ["Pescar","Segure","Solte para lançar","Fisgue!","Solte um pouco","Segure e puxe"]:
        var w: float = painel.forte.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,28).x+118.
        if absf(w-painel.pesca.size.x)<.1: return s
    return ""


func pescar() -> bool:
    if not await aguardar(func(): return pesca()=="Pescar","Pescar",300): return false
    await toque()
    if not await aguardar(func(): return pesca()=="Segure","Segure",720): return false
    await etapa("07-pescar")
    var hud = h.pesca.painel
    for s in ["Segure","Fisgue!","Segure e puxe","Solte um pouco"]:
        print("MEDIDA ",s," ",hud.forte.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,28).x+118.)
    await esperar(20)
    enviar([4])
    await esperar(54)
    enviar([])
    print("LANÇAMENTO ",pesca()," ",hud.pesca)
    if not await aguardar(func(): return not hud.pesca.has_area(),"boia",120): return false
    if not await aguardar(func(): return hud.pesca.has_area(),"Fisgue!",900): return false
    print("MORDIDA após boia ",hud.pesca)
    await etapa("08-mordida")
    await esperar(rng.randi_range(7,15))
    enviar([4])
    await esperar(15)
    for i in 260:
        var dica := pesca()
        if "Leve o peixe" in alvo(): break
        enviar([4] if dica=="Segure e puxe" else [])
        await esperar(5)
    enviar([])
    return await objetivo("Leve o peixe")


func trocar(para) -> void:
    print("TROCA ",pos()," com ",para.global_position)
    await toque(8)
    await esperar(60)
    corpo = para
    print("DUPLA ",h.vila.menino.global_position," ",h.vila.mico.global_position," camera ",root.get_camera_3d().global_basis.z)


func corredor(destino: Vector2, alcance: float) -> bool:
    var g := AStar2D.new()
    var origem := plano(pos())
    var linhas := [origem.y,destino.y,152.42,156.62,159.4,160.29]
    linhas.sort()
    var anterior := -1
    var z_ant := -100.0
    for z in linhas:
        if absf(z-z_ant)<.01: continue
        var centro := g.get_available_point_id()
        g.add_point(centro,Vector2(60,z))
        if anterior>=0: g.connect_points(anterior,centro)
        anterior = centro
        z_ant = z
        # Nas fileiras de mesas só o corredor e o espaço antes dos assentos.
        var largura := 3.0 if absf(z-159.4)<.15 else .84
        for lado in [-1,1]:
            var ponta := g.get_available_point_id()
            g.add_point(ponta,Vector2(60+lado*largura,z))
            g.connect_points(centro,ponta)
    var caminho := g.get_point_path(g.get_closest_point(origem),g.get_closest_point(destino))
    for i in caminho.size():
        # Não parar nas junções retas.
        if i>0 and i+1<caminho.size() and caminho[i-1].x==60 and caminho[i+1].x==60: continue
        if i==caminho.size()-1:
            if not await andar(destino,alcance): return false
        elif not await andar(caminho[i],.29): return false
    return true


func titulo() -> bool:
    return menu.tela.visible and menu.titulo.is_visible_in_tree() and menu.titulo.modulate.a>=.99 and not menu.caixa.visible
