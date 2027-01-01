extends "res://world/village/painter.gd"
const Pecas := preload("res://party/pieces.gd")
const FOGAO = Pecas.FOGAO
## Eixo do corredor em -Z. O lado do mar fica em -X.
const TELHA = Pecas.TELHA
const TABUA = Pecas.TABUA
const AZULEJO = Pecas.AZULEJO
const BRANCO = Pecas.BRANCO
const TERRA = Pecas.TERRA

func tipo(c:String) -> int:
	if c in TELHA or c in ["bd6340","a44f35","cf7149","a75637","ae543a","b75c3c","ce714b",TERRA]: return 3
	if c in [AZULEJO,BRANCO]: return 5
	return super.tipo(c)

func montar(sala) -> void:
	var madeira:=pintar(preload("res://party/night_hall/wood.gdshader"))
	mat=madeira
	sala.madeira=madeira
	for i in 41:
		var x:float=(i-20)*.268
		var z:=-6.93
		while z<6.87:
			var l:=minf(rng.randf_range(2.45,4.83),6.94-z)
			var c:=sorte(TABUA)
			caixa(Vector3(x,-.067,z+l*.5),Vector3(.267,.132,l-.003),c,.004)
			if i%2==0:
				for s in [-.073,.073]:
					tubo(Vector3(x+s,-.004,z+.072),Vector3(x+s,.0001,z+.072),.008,ESC,5)
			if l>1.:
				var p:=Vector3(x+rng.randf_range(-.089,.09),.0002,z+.34)
				face([p,p+Vector3(.007,0,.24),p+Z*rng.randf_range(.32,.68)],variar(c,.76),Y)
			z+=l
	sala.bloco(Vector3(0,-.16,0),Vector3(11.4,.32,14.4))
	for lado in [-1,1]:
		sala.bloco(Vector3(lado*5.47,2.,0),Vector3(.28,4.2,14.))
		sala.bloco(Vector3(lado*5.27,.49,0),Vector3(.14,.98,13.64))
		for z in [-6.65,-2.14,2.14,6.65]:
			sala.bloco(Vector3(lado*5.224,2.,z),Vector3(.266,4.1,.268))
		sala.bloco(Vector3(0,2.,lado*6.92),Vector3(11.1,4.2,.26))
		caixa(Vector3(0,2.14,lado*6.96),Vector3(11.1,4.44,.27),CAL)
		dupla([Vector3(-5.45,4.22,lado*6.88),Vector3(0,6.42,lado*6.88),Vector3(5.45,4.22,lado*6.88)],CAL)
		caixa(Vector3(0,4.12,lado*6.72),Vector3(10.9,.26,.25),ESC,.019)
		caixa(Vector3(lado*5.31,4.12,0),Vector3(.28,.28,13.89),ESC,.018)
		for j in 17:
			var z:=-6.42+.802*j
			for i in 3:
				caixa(Vector3(lado*5.31,.148+i*.293,z+sin(i*4.2)*.116),Vector3(.186,.286,.786),sorte(ROCHA),.062)
		caixa(Vector3(lado*5.32,.93,0),Vector3(.216,.09,13.64),P,.014)
	caixa(Vector3(5.48,2.1,0),Vector3(.28,4.32,14),CAL)
	caixa(Vector3(-5.47,.5,0),Vector3(.28,1.,14),CAL2)
	for j in [-1,1]:
		caixa(Vector3(-5.47,2.61,j*2.1),Vector3(.28,3.41,2.24),CAL)
		caixa(Vector3(-5.47,2.61,j*6.08),Vector3(.28,3.41,1.83),CAL)
	for z in [-4.2,0.,4.2]:
		Pecas.janela_mar(self,z)
		for lado in [-1,1]:
			# A folha aberta e as ripas avançam além do peitoril.
			sala.bloco(Vector3(-5.23,1.799,z-1.515*lado),Vector3(.38,1.614,.793))
		sala.bloco(Vector3(-5.334,.98,z),Vector3(.448,.115,2.37))
	for j in [-6.65,-2.14,2.14,6.65]: Pecas.trelica(self,j)
	Pecas.telhado_interno(self)
	local(Vector3(0,0,6.74),PI)
	sala.bloco(Vector3(0,1.08,6.72),Vector3(1.74,2.16,.14))
	sala.bloco(Vector3(-.4,1.01,6.63),Vector3(.20,.30,.1))
	batente(ESC)
	porta(AZULEJO)
	volta()
	for i in 3:
		local(Vector3(5.285,2.21,4.18-i*3.67),-PI*.5)
		caixa(O,Vector3(1.51,1.08,.11),ESC,.04)
		caixa(Z*.065,Vector3(1.36,.94,.04),AZULEJO,.014)
		peixe(Z*.145,1.01,OURO)
		volta()
	juntar(sala,"Sala")
	Pecas.balcao(self,sala)
	juntar(sala,"Balcao")
	Pecas.cozinha(self,sala)
	Pecas.mesas(self,sala)
	mat=pintar(preload("res://world/village/harbour.gdshader"))
	Pecas.exterior(self,sala)
