extends "res://party/room.gd"

const Obra = preload("res://world/village/workshop.gd")
const LUGARES = {
	"Vovó":Vector3(-2.87,0,1.08),"Vovô":Vector3(-2.96,0,-.52),
	"Mamãe":Vector3(2.84,0,1.08),"Papai":Vector3(2.96,0,-.52)
}
var copos = []
var palco = Node3D.new()
var lente = preload("res://party/camera.gd").new()

func _ready():
	super()
	lente.montar(self)
	festa(true)
	# As bandeirolas e os lampiões são os do aniversário. Sai o bolo.
	noite.get_node("MesaDeFesta").hide()
	for n in noite.get_children():
		if n is StaticBody3D and n.position.z < -.7: n.process_mode = PROCESS_MODE_DISABLED
		if n is MeshInstance3D and n.mesh == contato: n.hide()
	labaredas.hide()
	velas.hide()
	var obra = Obra.new()
	obra.mesa(Vector3(0,0,.22),4.53,1.42,.775)
	obra.caixa(acucar,Vector3(4.56,.024,1.45),"ffe6bb",.01)
	obra.caixa(acucar+Vector3.UP*.016,Vector3(4.58,.012,.44),"137b84")
	for s in [-1,1]:
		obra.caixa(acucar+Vector3(0,.023,s*.18),Vector3(4.57,.006,.02),"ffc255")
		obra.caixa(acucar+Vector3(s*2.28,-.16,0),Vector3(.028,.35,.44),"137b84")
		for i in 3:
			var p = preload("res://party/dish.gd").new()
			p.position = Vector3((i-1)*1.41,.795,.22+s*.37)
			p.rotation.y = 0 if s==1 else PI
			p.especie = (i+1)%4
			noite.add_child(p)
			sombra(p,Vector3.ZERO,.91,.59)
	for x in [-2.,-.7,.7,2.]:
		var a = Vector3(x,.798,.22)
		obra.torno(a,[0,.082,.08,.105,.18,.066,.235,.047,.25,.057],"1a637b",16)
		for i in 7:
			var d = Vector3(cos(2.4*i)*.16,.41+.07*sin(i*3.),sin(2.4*i)*.13)
			obra.tubo(a+Vector3.UP*.22,a+d,.007,"477541",4)
			obra.bola(a+d*.81,Vector3(.05,.022,.03),"698632",6)
			for k in 5:
				obra.bola(a+d+Vector3(.032*cos(k*TAU/5.),.032*sin(k*TAU/5.),0),Vector3(.028,.025,.02),["ff7152","fff7cf","ffad3b"][i%3],7)
			obra.bola(a+d+Vector3.BACK*.015,Vector3.ONE*.021,"f9b23a",7)
	obra.juntar(noite,"Ceia")
	for pos in LUGARES.values():
		bloco(pos+Vector3.UP*.72,Vector3(.46,1.44,.46))
		sombra(noite,pos,.87,.61)
	_baile()

func _baile():
	# A vinheta fica no mesmo salão, com uma mesa baixa e outra luz.
	add_child(palco)
	var obra = Obra.new()
	obra.mesa(Vector3.ZERO,2.63,1.12,.737)
	obra.caixa(Vector3(0,.743,0),Vector3(2.68,.016,1.15),"762637")
	for z in [-.48,.48]:
		obra.caixa(Vector3(0,.756,z),Vector3(2.67,.008,.036),"f1b94c")
	for s in [-1,1]:
		var assento = MeshInstance3D.new()
		assento.mesh = preload("321.res")
		assento.scale = Vector3(.60,1.44,.58)/assento.mesh.get_aabb().size
		assento.position = Vector3(s*.61,.72,-.88) - assento.mesh.get_aabb().get_center()*assento.scale
		palco.add_child(assento)
		for i in 3:
			var c = Obra.new()
			c.torno(Vector3.ZERO,[0,.069,.012,.075,.026,.057,.036,.023,.094,.018,.116,.048,.137,.066,.199,.084,.213,.086],"c17b36",24)
			c.torno(Vector3.ZERO,[.012,.075,.018,.073,.023,.063],"ffd780",24)
			c.bola(Vector3.UP*.076,Vector3(.03,.018,.03),"f1b85c",12)
			c.torno(Vector3.ZERO,[.136,.067,.151,.072],"15777e",24)
			c.torno(Vector3.ZERO,[.151,.072,.155,.073],"ffe2a1",24)
			c.torno(Vector3.ZERO,[.202,.086,.209,.09,.219,.087],"ffd780",24)
			c.tubo(Vector3.UP*.217,Vector3.UP*.22,.078,"843247",24)
			var copa = c.juntar(palco,"Taça")
			copa.position = Vector3(s*(.29+i*.28),.758,-.31+.15*i)
			copos.append(copa)
	obra.juntar(palco,"Aposta")
	for s in [-1,1]:
		lume(Vector3(1.7*s,1.85,.56),Color("ffbf64"),1.7,3.8,palco)
	palco.hide()

func lembrar(sim):
	noite.visible = not sim
	palco.visible = sim
	if sim:
		var foco = CameraAttributesPractical.new()
		foco.dof_blur_far_enabled = true
		foco.dof_blur_far_distance = 3.55
		foco.dof_blur_far_transition = 1.8
		foco.dof_blur_amount = .23
		camera.attributes = foco
	else: camera.attributes = null
