extends RodaCriaturas

# O Medalhão funciona como um álbum na carta de destinos. Não cria
# vínculos novos e não muda a forma do menino ao lado do barco.
const VINCULOS = {
	0:["peixe","Peixe","Ilha do Farol","farol"],
	1:["gaviao","Gavião-do-Mar","Falésias","falesias"],
	3:["tatu","Tatu-Casco","Enseada","enseada"]
}
var bagagem = {}
var tatu
var ave

func livre(i:int) -> bool:
	return VINCULOS.has(i) and bagagem.get(VINCULOS[i][0],false)

func _monta() -> void:
	super()
	var modelos = _peixe.get_parent()
	if livre(1):
		ave = preload("res://characters/final/creature.gd").criar("gaviao")
		modelos.add_child(ave)
		ave.scale = Vector3.ONE*1.52
		ave.position.y = -.73
	if livre(3):
		tatu = preload("res://characters/dreams/s-tatu.glb").instantiate()
		modelos.add_child(tatu)
		tatu.scale = Vector3.ONE*2.35
		tatu.position.y = -.55
		var anim = tatu.find_children("*","AnimationPlayer",true,false)[0]
		anim.play("parado")
		# O terceiro vínculo ocupa um dos discos que ainda não tinha emblema.
		var o = preload("res://world/village/workshop.gd").new()
		o.bola(Vector3(.01,.02,.2),Vector3(.269,.193,.054),"e9fff8",12)
		o.bola(Vector3(-.263,-.05,.2),Vector3(.127,.095,.044),"e9fff8",9)
		o.bola(Vector3(-.302,-.041,.239),Vector3.ONE*.023,"2f7078",7)
		for s in [-1,1]:
			o.tubo(Vector3(.15*s,-.056,.2),Vector3(.15*s,-.218,.2),.044,"e9fff8",7)
			o.tubo(Vector3(.07*s,.146,.25),Vector3(.07*s,-.1,.256),.012,"3791a3",6)
		o.tubo(Vector3(.18,.06,.2),Vector3(.403,-.146,.2),.05,"e9fff8",8,.008)
		o.juntar(_discos[3],"Casco")

func confirmar() -> void:
	if _abre<.8: return
	if not livre(qual):
		_abano = 1.
		return
	fechar()
	escolheu.emit(VINCULOS[qual][3])

var inicio_diagonal = 0.

func abrir(em:StringName = &"peixe") -> void:
	inicio_diagonal = _t
	super(em)

func dica_diagonal() -> bool:
	var espera = _t-inicio_diagonal
	return aberta and espera>=3. and espera<8. and livre(1) and not bagagem.get("diagonal_medalhao",false)

func fechar() -> void:
	# A roda consome os comandos antes que o capítulo possa registrar a troca.
	if aberta: Legenda.controle = _meio!="F"
	if _t-inicio_diagonal>=3. or (qual!=0 and livre(qual)): bagagem.diagonal_medalhao = true
	super()

func _passo(dt:float) -> void:
	super(dt)
	if not aberta: return
	if qual!=0 and livre(qual): bagagem.diagonal_medalhao = true
	if Input.is_action_just_pressed("ep_carta"):
		voltar()
		return
	_peixe.visible = qual==0 and livre(0)
	if ave:
		ave.visible = qual==1
		ave.rotation.y = PI+.26+.39*sin(_t*.83)
	if tatu:
		tatu.visible = qual==3
		tatu.rotation.y = -1.11+.28*sin(_t)

func _desenha_frente() -> void:
	_placa(Rect2(520,34,560,78),Color("6d4325"),Color("d9a251"))
	_letra("Medalhão das Criaturas",Vector2(800,73),500,38,PAPEL)
	_letra("Escolha uma forma",Vector2(1175,148),420,28,TINTA)
	if dica_diagonal():
		# A dica pertence ao disco do gavião, não à prévia da seleção atual.
		var dica = _disco(1)+Vector2(0,-109)
		if _meio=="F":
			_letra("Gavião   ·   W + D",dica,278,26,TINTA)
		else:
			_letra("Gavião",dica-Vector2(27,0),160,28,TINTA)
			_frente.draw_set_transform(dica+Vector2(56,0),-PI/4.)
			_letra("→",Vector2.ZERO,60,36,TINTA)
			_frente.draw_set_transform(Vector2.ZERO)
	var disponivel = livre(qual)
	if disponivel:
		var b = VINCULOS[qual]
		_letra(b[1],Vector2(1175,217),360,35,TINTA)
		_letra(b[2],Vector2(1175,548),370,30,TINTA)
	else:
		_letra("Futura descoberta",Vector2(1175,217),360,30,TINTA)
		_letra("?",Vector2(1175,372),200,112,Color("d9c19a"))
	for i in [3,7]:
		if not livre(i): _letra("?",_disco(i),100,52,Color("b98d55"))
	_sim = Rect2(985,634,380,76)
	_nao = Rect2(1055,728,240,60)
	var pad = _meio!="F"
	_placa(_sim,Color("b8742c") if disponivel else Color("73604e"),Color("ffd990") if disponivel else Color("a59683"),.65 if disponivel else 0.)
	_letra(("Navegar   "+("X" if pad else "E")) if disponivel else "Ainda oculto",_sim.get_center(),330,31,PAPEL)
	_placa(_nao,Color("6d4325"),Color("c08d4c"))
	_letra("Voltar   "+("LB" if pad else "Q"),_nao.get_center(),200,25,PAPEL)
