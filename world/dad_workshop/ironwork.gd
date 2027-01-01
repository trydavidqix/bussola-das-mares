extends "res://world/dad_workshop/matter.gd"
## Ferramentas em coordenadas locais. O eixo +Y acompanha o cabo.
const ACO := "5c5450"
const FIO := "9ea3aa"
const BRONZE := "c97c37"
const COBRE := "e79d52"
const CABO := "99512c"
const FORJA_JUNTA := "202124"
const FORJA_ESC := "333539"
const FORJA := "494c51"
const FORJA_MED := "63676e"
const FORJA_ARESTA := "7e838b"
const FORJA_POLIDO := "9da2aa"

## Perfil retangular chanfrado de 12 pontos (sentido anti-horário); chanfros nos índices 0,1,3,4,6,7,9,10.
const _PERF_CHANFRO:Array[Vector2]=[
	Vector2(1.0,.52),Vector2(.82,.84),Vector2(.48,1.0),
	Vector2(-.48,1.0),Vector2(-.82,.84),Vector2(-1.0,.52),
	Vector2(-1.0,-.52),Vector2(-.82,-.84),Vector2(-.48,-1.0),
	Vector2(.48,-1.0),Vector2(.82,-.84),Vector2(1.0,-.52),
]

func _cores_chanfro(c_face:String,c_aresta:String,c_baixo:String="") -> Array:
	var out:Array=[]
	var cb:String=c_baixo if c_baixo!="" else c_face
	for m in 12:
		if m in [0,1,3,4,6,7,9,10]:
			out.append(c_aresta)
		elif m==8:
			out.append(cb)
		else:
			out.append(c_face)
	return out

func _anel_cabeca_x(x:float,yc:float,ry:float,rz:float,k_redondo:float) -> Array:
	var out:Array=[]
	for q:Vector2 in _PERF_CHANFRO:
		var qr:Vector2=q.lerp(q.normalized(),k_redondo)
		# q.x em Z e q.y em Y mantém (+X) x tangente apontando para fora em _casca_forja.
		out.append(Vector3(x,yc+qr.y*ry,qr.x*rz))
	return out

func martelo(p:Vector3,a:float,t:=1.,deitado:=false,tipo:=0) -> void:
	# Martelo de ferreiro esculpido com 3 variantes (0=pena cruzada, 1=marreta pesada, 2=bola):
	# cabeça contínua com arestas chanfradas e boca polida, cabo oval entrando no olho e cunha de ferro.
	var era_r:bool=redondo
	var era_m:float=mat_id
	var era_ao:float=mat_ao
	var era_s:float=mat_seed
	redondo=true
	var rot:Basis=Basis(Y,a)*Basis(X,PI*.5) if deitado else Basis(Z,a)
	local(p,rot.scaled(Vector3.ONE*t))
	mat_seed=_seed_pos(origem*Vector3(0.0,.52,0.0))
	var l_cab:float=.28 if tipo==2 else (.33 if tipo==1 else .30)
	var h_cab:float=.132 if tipo==1 else .118
	var d_cab:float=.142 if tipo==1 else .128
	var yc:float=.52
	var y_olho_inf:float=yc-h_cab*.52
	var y_olho_sup:float=yc+h_cab*.52
	# --- 1. Cabo ergonômico ovalado entrando limpo no olho + virola de bronze ---
	mat_id=MAT_MADEIRA
	var c_cabo:String=[MEL,CABO,P][tipo%3]
	var c_faixa:String=[CABO,P,ESC][tipo%3]
	local(O,Basis.from_scale(Vector3(1.08,1.0,.84)))
	torno(O,[
		0.0,.028,
		.022,.038,
		.078,.040,
		.155,.036,
		.285,.031,
		.390,.029,
		.452,.038,
		y_olho_inf+.022,.037,
	],c_cabo,12)
	for j in 3:
		torno(Y*(.052+float(j)*.042),[0.0,.039,.010,.042,.020,.039],c_faixa,12)
	# Virola de bronze/latão abraçando o colo do cabo logo abaixo do olho.
	mat_id=MAT_OURO
	torno(Y*.405,[0.0,.034,.010,.042,.042,.044,.054,.039],BRONZE if tipo==1 else OURO,14)
	volta()
	# --- 2. Cabeça contínua de ferro forjado ao longo de X (corpo coeso, chanfros contínuos e boca polida) ---
	mat_id=MAT_FORJADO
	var ry0:float=h_cab*.50
	var rz0:float=d_cab*.50
	var c_corpo:Array=_cores_chanfro(FORJA,FORJA_ARESTA,FORJA_ESC)
	var c_boca_ch:Array=_cores_chanfro(FORJA_MED,FORJA_ARESTA,FORJA)
	# Metade esquerda (-X) conforme variante, terminando em x = -0.052 (início do olho).
	var an_cab:Array=[]
	var cores_cab:Array=[]
	var aos_cab:Array=[]
	var tampa_esq:Variant=FORJA_POLIDO
	if tipo==1:
		# Marreta simétrica com segunda boca chanfrada e polida.
		var x_e:float=-(l_cab*.36+.084)
		an_cab.append(_anel_cabeca_x(x_e,yc,ry0*.76,rz0*.72,1.0))
		an_cab.append(_anel_cabeca_x(x_e+.010,yc,ry0*.94,rz0*.88,1.0))
		an_cab.append(_anel_cabeca_x(x_e+.028,yc,ry0*.98,rz0*.92,.95))
		an_cab.append(_anel_cabeca_x(x_e+.062,yc,ry0*.90,rz0*.86,.55))
		an_cab.append(_anel_cabeca_x(-l_cab*.30,yc,ry0*.92,rz0*.90,.12))
		cores_cab.append_array([FORJA_POLIDO,FORJA_ARESTA,c_boca_ch,c_corpo])
		aos_cab.append_array([1.0,.98,.92,.84])
		tampa_esq=FORJA_POLIDO
	elif tipo==2:
		# Martelo de bola (peen esférico contínuo polido).
		var xb:float=-(l_cab*.35+.068)
		var rb:float=.053
		an_cab.append(_anel_cabeca_x(xb-rb,yc,.010,.010,1.0))
		an_cab.append(_anel_cabeca_x(xb-rb*.88,yc,rb*.48,rb*.48,1.0))
		an_cab.append(_anel_cabeca_x(xb-rb*.56,yc,rb*.83,rb*.83,1.0))
		an_cab.append(_anel_cabeca_x(xb,yc,rb,rb,1.0))
		an_cab.append(_anel_cabeca_x(xb+rb*.58,yc,rb*.80,rb*.80,1.0))
		an_cab.append(_anel_cabeca_x(xb+rb*.96,yc,ry0*.66,rz0*.64,1.0))
		an_cab.append(_anel_cabeca_x(-l_cab*.31,yc,ry0*.88,rz0*.86,.25))
		cores_cab.append_array([FORJA_POLIDO,FORJA_ARESTA,FORJA_ARESTA,FORJA_MED,FORJA,c_corpo])
		aos_cab.append_array([1.0,.98,.96,.92,.80,.78])
		tampa_esq=FORJA_POLIDO
	else:
		# Martelo de pena cruzada (cunha chanfrada suave afinando em Y com gume polido).
		var x_p:float=-(l_cab*.35+.104)
		an_cab.append(_anel_cabeca_x(x_p,yc,.009,rz0*.72,.15))
		an_cab.append(_anel_cabeca_x(x_p+.007,yc,.017,rz0*.77,.05))
		an_cab.append(_anel_cabeca_x(x_p+.034,yc,.030,rz0*.82,0.0))
		an_cab.append(_anel_cabeca_x(x_p+.072,yc,ry0*.76,rz0*.88,0.0))
		an_cab.append(_anel_cabeca_x(-l_cab*.31,yc,ry0*.94,rz0*.92,0.0))
		cores_cab.append_array([FORJA_POLIDO,c_boca_ch,c_corpo,c_corpo])
		aos_cab.append_array([1.0,.96,.94,.92])
		tampa_esq=FORJA_POLIDO
	# Centro (bochechas reforçadas ao redor do olho) -> pescoço -> boca polida (+X).
	var x_d:float=l_cab*.36+.084
	an_cab.append(_anel_cabeca_x(-.052,yc,ry0*1.04,rz0*1.07,0.0))
	an_cab.append(_anel_cabeca_x(0.0,yc,ry0*1.05,rz0*1.12,0.0))
	an_cab.append(_anel_cabeca_x(.052,yc,ry0*1.04,rz0*1.07,0.0))
	an_cab.append(_anel_cabeca_x(l_cab*.30,yc,ry0*.92,rz0*.90,.12))
	an_cab.append(_anel_cabeca_x(x_d-.062,yc,ry0*.88,rz0*.85,.55))
	an_cab.append(_anel_cabeca_x(x_d-.028,yc,ry0*.98,rz0*.92,.95))
	an_cab.append(_anel_cabeca_x(x_d-.010,yc,ry0*.95,rz0*.89,1.0))
	an_cab.append(_anel_cabeca_x(x_d,yc,ry0*.76,rz0*.72,1.0))
	cores_cab.append_array([c_corpo,c_corpo,c_corpo,c_corpo,c_corpo,c_boca_ch,FORJA_ARESTA,FORJA_POLIDO])
	aos_cab.append_array([.88,.84,.88,.92,.84,.94,.98,1.0])
	_casca_forja(an_cab,cores_cab,aos_cab,tampa_esq,FORJA_POLIDO)
	# --- 3. Entrada inferior do olho, topo do cabo rente no olho e cunha de ferro cravada ---
	# Colarinho escuro na base do olho onde o cabo entra (gera sombra e junta natural).
	mat_ao=.44
	local(Vector3(0.0,y_olho_inf-.004,0.0),Basis.from_scale(Vector3(1.16,1.0,.86)))
	torno(O,[0.0,.042,.008,.044,.014,.039],FORJA_JUNTA,12)
	volta()
	# Rebordo escuro do olho no topo da cabeça.
	mat_ao=.42
	local(Vector3(0.0,y_olho_sup-.003,0.0),Basis.from_scale(Vector3(1.22,1.0,.82)))
	torno(O,[0.0,.038,.006,.036,.009,.031],FORJA_JUNTA,12)
	volta()
	# Madeira do cabo aparecendo rente no olho (+6 mm acima da cabeça).
	mat_id=MAT_MADEIRA
	mat_ao=.84
	local(Vector3(0.0,y_olho_sup-.002,0.0),Basis.from_scale(Vector3(1.18,1.0,.78)))
	torno(O,[0.0,.031,.005,.030,.008,.026],ESC,12)
	volta()
	# Cunha de ferro forjado cravada diagonalmente no centro do cabo no olho.
	mat_id=MAT_FORJADO
	local(Vector3(0.0,y_olho_sup+.006,0.0),Basis(Y,.28))
	mat_ao=.56
	caixa(O,Vector3(.036,.009,.011),FORJA_ESC,.002)
	mat_ao=.94
	caixa(Vector3(0.0,.0045,0.0),Vector3(.033,.003,.008),FORJA_ARESTA,.001)
	volta()
	volta()
	mat_ao=era_ao
	mat_seed=era_s
	mat_id=era_m
	redondo=era_r

## Casca fechada com normais suaves, suporte a cor por vértice do anel e AO por faixa.
func _casca_forja(aneis:Array,cores_anel:Array,aos_anel:Array,tampa_inf:Variant=null,tampa_sup:Variant=null) -> void:
	var n_an:int=aneis.size()
	var n_pt:int=(aneis[0] as Array).size()
	var era_ao:float=mat_ao
	var normais:Array=[]
	for j in n_an:
		var an_n:=PackedVector3Array()
		an_n.resize(n_pt)
		normais.append(an_n)
	for j in n_an-1:
		var a:Array=aneis[j]
		var b:Array=aneis[j+1]
		var na:PackedVector3Array=normais[j]
		var nb:PackedVector3Array=normais[j+1]
		for i in n_pt:
			var k:int=(i+1)%n_pt
			var p0:Vector3=a[i]
			var p1:Vector3=a[k]
			var p2:Vector3=b[k]
			var p3:Vector3=b[i]
			var nq:Vector3=(p3-p0).cross(p1-p0)+(p2-p1).cross(p1-p0)
			if nq.length_squared()<1e-12: continue
			nq=nq.normalized()
			na[i]+=nq
			na[k]+=nq
			nb[k]+=nq
			nb[i]+=nq
		normais[j]=na
		normais[j+1]=nb
	for j in n_an:
		var an_n:PackedVector3Array=normais[j]
		for i in n_pt:
			an_n[i]=an_n[i].normalized() if an_n[i].length_squared()>1e-12 else Y
		normais[j]=an_n
	for j in n_an-1:
		var a:Array=aneis[j]
		var b:Array=aneis[j+1]
		var na:PackedVector3Array=normais[j]
		var nb:PackedVector3Array=normais[j+1]
		var c_faixa:Variant=cores_anel[j]
		var por_lado:bool=c_faixa is Array
		mat_ao=float(aos_anel[j]) if j<aos_anel.size() else era_ao
		for i in n_pt:
			var k:int=(i+1)%n_pt
			var p0:Vector3=a[i]
			var p1:Vector3=a[k]
			var p2:Vector3=b[k]
			var p3:Vector3=b[i]
			var guia:Vector3=(p3-p0).cross(p1-p0)
			if guia.length_squared()<1e-12: continue
			var c_q:Variant=(c_faixa as Array)[i] if por_lado else c_faixa
			_lisos=[na[i],na[k],nb[k],nb[i]]
			face([p0,p1,p2,p3],c_q,guia)
	_lisos=[]
	if tampa_inf!=null:
		var base_an:Array=aneis[0]
		var prox_an:Array=aneis[1]
		var c0:=Vector3.ZERO
		var c1_aux:=Vector3.ZERO
		for pt:Vector3 in base_an: c0+=pt
		for pt:Vector3 in prox_an: c1_aux+=pt
		c0/=float(n_pt)
		c1_aux/=float(n_pt)
		var g_inf:Vector3=(c0-c1_aux).normalized()
		mat_ao=float(aos_anel[0]) if aos_anel.size()>0 else era_ao
		for i in n_pt:
			var k:int=(i+1)%n_pt
			face([c0,base_an[k],base_an[i]],tampa_inf,g_inf)
	if tampa_sup!=null:
		var topo_an:Array=aneis[n_an-1]
		var ant_an:Array=aneis[n_an-2]
		var c1:=Vector3.ZERO
		var c0_aux:=Vector3.ZERO
		for pt:Vector3 in topo_an: c1+=pt
		for pt:Vector3 in ant_an: c0_aux+=pt
		c1/=float(n_pt)
		c0_aux/=float(n_pt)
		var g_sup:Vector3=(c1-c0_aux).normalized()
		mat_ao=float(aos_anel[aos_anel.size()-1]) if aos_anel.size()>0 else era_ao
		for i in n_pt:
			var k:int=(i+1)%n_pt
			face([c1,topo_an[i],topo_an[k]],tampa_sup,g_sup)
	mat_ao=era_ao

## Anel orientado ortogonalmente à tangente `t` com eixo secundário `w` próximo de `Z`.
func _anel_perfil(centro:Vector3,t:Vector3,perfil:Array[Vector2],rx:float,rz:float) -> Array:
	var tn:Vector3=t.normalized()
	var ref_z:Vector3=Z if absf(tn.dot(Z))<.94 else X
	var w:Vector3=(ref_z-tn*ref_z.dot(tn)).normalized()
	var u:Vector3=tn.cross(w).normalized()
	var out:Array=[]
	for q:Vector2 in perfil:
		out.append(centro+u*(q.x*rx)+w*(q.y*rz))
	return out

func tenaz(p:Vector3,a:float,deitada:=false,abertura:=0.0) -> void:
	# Tenaz de ferreiro: hastes de secção redonda contínua que afinam, charneira redonda com junta
	# escura e rebite torneado, e bocas forjadas em arco suave com espessura e chanfros gastos.
	var era_r:bool=redondo
	var era_m:float=mat_id
	var era_ao:float=mat_ao
	var era_s:float=mat_seed
	redondo=true
	local(p,Basis(Y,a)*Basis(X,PI*.5) if deitada else Basis(Z,a))
	var ab:float=clampf(abertura,-.03,.04)
	mat_id=MAT_FORJADO
	mat_seed=_seed_pos(origem*Vector3(0.0,.465,0.0))
	var perf_circ:Array[Vector2]=[]
	for m in 10:
		var ang:float=TAU*float(m)/10.0
		perf_circ.append(Vector2(cos(ang),sin(ang)))
	var perf_bossa:Array[Vector2]=[]
	for m in 16:
		var ang:float=TAU*float(m)/16.0
		perf_bossa.append(Vector2(cos(ang),sin(ang)))
	var perf_reb:Array[Vector2]=[]
	for m in 14:
		var ang:float=TAU*float(m)/14.0
		perf_reb.append(Vector2(cos(ang),sin(ang)))
	for i in [-1,1]:
		var si:float=float(i)
		# --- 1. Haste (cabo) redonda contínua afinando suavemente (sem listras longitudinais) ---
		var pts_h:Array[Vector3]=[
			Vector3((.096+ab)*si,-.015,0.0),
			Vector3((.096+ab)*si,-.009,0.0),
			Vector3((.095+ab)*si,.004,0.0),
			Vector3((.093+ab*.95)*si,.032,0.0),
			Vector3((.088+ab*.82)*si,.105,0.0),
			Vector3((.079+ab*.64)*si,.195,0.0),
			Vector3((.066+ab*.44)*si,.285,0.0),
			Vector3((.046+ab*.22)*si,.362,si*.002),
			Vector3(.024*si,.412,si*.007),
			Vector3(.004*si,.460,si*.0108),
		]
		var rx_h:Array[float]=[.0042,.0110,.0146,.0122,.0132,.0148,.0168,.0190,.0212,.0228]
		var rz_h:Array[float]=[.0042,.0105,.0138,.0118,.0128,.0144,.0160,.0168,.0132,.0092]
		var an_h:Array=[]
		var n_h:int=pts_h.size()
		for k in n_h:
			var t_v:Vector3=pts_h[1]-pts_h[0] if k==0 else (pts_h[n_h-1]-pts_h[n_h-2] if k==n_h-1 else pts_h[k+1]-pts_h[k-1])
			an_h.append(_anel_perfil(pts_h[k],t_v,perf_circ,rx_h[k],rz_h[k]))
		var cores_h:Array=[
			FORJA_ARESTA,
			FORJA_MED,
			FORJA_MED,
			FORJA,
			FORJA,
			FORJA,
			FORJA_ESC,
			FORJA_ESC,
			FORJA_JUNTA,
		]
		var aos_h:Array=[.98,1.0,1.0,1.0,1.0,.96,.88,.72,.52]
		_casca_forja(an_h,cores_h,aos_h,FORJA_ARESTA,null)
		# --- 2. Bossa redonda chanfrada da charneira (chanfro suave, sem efeito "alvo") ---
		local(Vector3(0.0,.465,0.0),Basis(X,PI*.5 if i>0 else -PI*.5))
		var prof_bossa:Array[Vector2]=[
			Vector2(.0010,.0372),
			Vector2(.0032,.0395),
			Vector2(.0158,.0395),
			Vector2(.0186,.0370),
			Vector2(.0205,.0326),
			Vector2(.0206,.0225),
		]
		var an_bossa:Array=[]
		for pr:Vector2 in prof_bossa:
			var an_p:Array=[]
			for q:Vector2 in perf_bossa:
				an_p.append(Vector3(q.x*pr.y,pr.x,q.y*pr.y))
			an_bossa.append(an_p)
		_casca_forja(
			an_bossa,
			[FORJA_JUNTA,FORJA_ESC,FORJA_MED,FORJA_ARESTA,FORJA_ESC],
			[.46,.74,.92,.96,.78],
			null,
			null
		)
		volta()
		# --- 3. Boca (mandíbula) em arco suave de 12 anéis com espessura e chanfros sutis ---
		var pts_b:Array[Vector3]=[
			Vector3(-.002*si,.468,si*.0108),
			Vector3(-.019*si,.503,si*.0092),
			Vector3((-.039-ab*.22)*si,.529,si*.0056),
			Vector3((-.060-ab*.42)*si,.558,si*.0018),
			Vector3((-.076-ab*.60)*si,.588,0.0),
			Vector3((-.084-ab*.74)*si,.616,0.0),
			Vector3((-.082-ab*.76)*si,.641,0.0),
			Vector3((-.071-ab*.66)*si,.661,0.0),
			Vector3((-.055-ab*.54)*si,.676,0.0),
			Vector3((-.039-ab*.42)*si,.685,0.0),
			Vector3((-.030-ab*.36)*si,.689,0.0),
			Vector3((-.026-ab*.34)*si,.691,0.0),
		]
		var rx_b:Array[float]=[.0138,.0128,.0124,.0122,.0118,.0115,.0110,.0102,.0092,.0080,.0064,.0036]
		var rz_b:Array[float]=[.0092,.0104,.0118,.0128,.0134,.0134,.0130,.0124,.0116,.0106,.0086,.0050]
		var an_b:Array=[]
		var n_b:int=pts_b.size()
		for k in n_b:
			var t_v:Vector3=pts_b[1]-pts_b[0] if k==0 else (pts_b[n_b-1]-pts_b[n_b-2] if k==n_b-1 else pts_b[k+1]-pts_b[k-1])
			an_b.append(_anel_perfil(pts_b[k],t_v,_PERF_CHANFRO,rx_b[k],rz_b[k]))
		var idx_interno:int=11 if i>0 else 5
		var idx_dorso:int=5 if i>0 else 11
		var ch_ext:Array=[3,4,6,7] if i>0 else [0,1,9,10]
		var ch_int:Array=[0,1,9,10] if i>0 else [3,4,6,7]
		var c_boca_base:Array=[]
		var c_boca_corpo:Array=[]
		var c_boca_ponta:Array=[]
		for m in 12:
			if m in ch_ext:
				c_boca_base.append(FORJA_MED)
				c_boca_corpo.append(FORJA_ARESTA)
				c_boca_ponta.append(FORJA_MED)
			elif m in ch_int:
				c_boca_base.append(FORJA)
				c_boca_corpo.append(FORJA_MED)
				c_boca_ponta.append(FORJA)
			elif m==idx_interno:
				c_boca_base.append(FORJA_JUNTA)
				c_boca_corpo.append(FORJA_ESC)
				c_boca_ponta.append(FORJA_JUNTA)
			elif m==idx_dorso:
				c_boca_base.append(FORJA_ESC)
				c_boca_corpo.append(FORJA)
				c_boca_ponta.append(FORJA_ESC)
			else:
				c_boca_base.append(FORJA_ESC)
				c_boca_corpo.append(FORJA)
				c_boca_ponta.append(FORJA_ESC)
		var cores_b:Array=[
			c_boca_base,c_boca_base,c_boca_corpo,c_boca_corpo,
			c_boca_corpo,c_boca_corpo,c_boca_corpo,c_boca_corpo,
			c_boca_ponta,c_boca_ponta,FORJA_MED,
		]
		var aos_b:Array=[.50,.68,.88,.98,1.0,1.0,1.0,.96,.90,.86,.82]
		_casca_forja(an_b,cores_b,aos_b,null,FORJA_ESC)
	# --- 4. Junta escura entre as abas da charneira + rebite central torneado com arruela ---
	local(Vector3(0.0,.465,0.0),Basis(X,PI*.5))
	mat_ao=.36
	torno(O,[-.0014,.0365,.0014,.0365],FORJA_JUNTA,14)
	var prof_reb:Array[Vector2]=[
		Vector2(.0202,.0244),
		Vector2(.0218,.0242),
		Vector2(.0232,.0216),
		Vector2(.0232,.0176),
		Vector2(.0254,.0180),
		Vector2(.0280,.0152),
		Vector2(.0298,.0100),
		Vector2(.0306,.0036),
	]
	for sz in [-1,1]:
		local(O,Basis(X,0.0 if sz>0 else PI))
		var an_reb:Array=[]
		for pr:Vector2 in prof_reb:
			var an_r:Array=[]
			for q:Vector2 in perf_reb:
				an_r.append(Vector3(q.x*pr.y,pr.x,q.y*pr.y))
			an_reb.append(an_r)
		_casca_forja(
			an_reb,
			[FORJA_JUNTA,FORJA_ESC,FORJA_JUNTA,FORJA_ESC,FORJA_MED,FORJA_ARESTA,FORJA_ARESTA],
			[.42,.72,.44,.62,.86,.98,1.0],
			null,
			FORJA_POLIDO
		)
		volta()
	volta()
	volta()
	mat_ao=era_ao
	mat_seed=era_s
	mat_id=era_m
	redondo=era_r

func cinzel(p:Vector3,tipo:=0,esc:=1.0) -> void:
	# Cinzel / punção / talhadeira com cabo torneado, virola de latão e haste forjada chanfrada
	# com gume biselado polido em aço gasto.
	var era_r:bool=redondo
	var era_m:float=mat_id
	var era_ao:float=mat_ao
	var era_s:float=mat_seed
	redondo=true
	local(p,Basis.IDENTITY.scaled(Vector3.ONE*esc))
	mat_seed=_seed_pos(origem*Vector3(0.0,.08,0.0))
	mat_id=MAT_MADEIRA
	var c_c:String=[CABO,P,MEL][tipo%3]
	torno(Y*-.175,[0.0,.024,.025,.035,.095,.039,.155,.033,.175,.028],c_c,12)
	mat_id=MAT_OURO
	torno(Y*-.008,[0.0,.032,.015,.038,.055,.038,.065,.030],BRONZE if tipo%2==0 else OURO,12)
	mat_id=MAT_FORJADO
	var c_haste:Array=_cores_chanfro(FORJA,FORJA_ARESTA,FORJA)
	var c_gume:Array=_cores_chanfro(FORJA_ARESTA,FORJA_POLIDO,FORJA_ARESTA)
	var an_c:Array=[]
	var cores_c:Array=[]
	var aos_c:Array=[]
	if tipo%3==0:
		# Talhadeira larga: colarinho -> fuste chanfrado -> bisel largo polido.
		var ys:Array[float]=[.052,.064,.082,.130,.156,.174,.180]
		var rxs:Array[float]=[.017,.015,.017,.019,.023,.023,.022]
		var rzs:Array[float]=[.017,.014,.010,.009,.008,.0042,.0016]
		var krs:Array[float]=[1.0,.6,.15,0.0,0.0,0.0,0.0]
		for k in ys.size():
			var an_p:Array=[]
			for q:Vector2 in _PERF_CHANFRO:
				var qr:Vector2=q.lerp(q.normalized(),krs[k])
				an_p.append(Vector3(qr.x*rxs[k],ys[k],qr.y*rzs[k]))
			an_c.append(an_p)
		cores_c=[FORJA_JUNTA,FORJA_ESC,c_haste,c_haste,c_gume,FORJA_POLIDO]
		aos_c=[.48,.74,.94,.98,1.0,1.0]
		_casca_forja(an_c,cores_c,aos_c,null,FORJA_POLIDO)
	elif tipo%3==1:
		# Punção cônico forjado: base oitavada chanfrada afinando em ponta cônica lisa polida.
		var ys:Array[float]=[.052,.064,.092,.128,.160,.176]
		var rs:Array[float]=[.023,.021,.021,.016,.009,.0028]
		var krs:Array[float]=[1.0,.3,.25,.85,1.0,1.0]
		for k in ys.size():
			var an_p:Array=[]
			for q:Vector2 in _PERF_CHANFRO:
				var qr:Vector2=q.lerp(q.normalized(),krs[k])
				an_p.append(Vector3(qr.x*rs[k],ys[k],qr.y*rs[k]))
			an_c.append(an_p)
		cores_c=[FORJA_JUNTA,c_haste,c_haste,FORJA_MED,FORJA_ARESTA]
		aos_c=[.48,.88,.96,.98,1.0]
		_casca_forja(an_c,cores_c,aos_c,null,FORJA_POLIDO)
	else:
		# Cinzel oitavado chanfrado com gume biselado em aço claro.
		var ys:Array[float]=[.052,.066,.112,.142,.166,.174]
		var rxs:Array[float]=[.024,.022,.022,.020,.018,.016]
		var rzs:Array[float]=[.024,.022,.020,.013,.0055,.0018]
		var krs:Array[float]=[1.0,.55,.45,.20,.05,0.0]
		for k in ys.size():
			var an_p:Array=[]
			for q:Vector2 in _PERF_CHANFRO:
				var qr:Vector2=q.lerp(q.normalized(),krs[k])
				an_p.append(Vector3(qr.x*rxs[k],ys[k],qr.y*rzs[k]))
			an_c.append(an_p)
		cores_c=[FORJA_JUNTA,c_haste,c_haste,c_gume,FORJA_POLIDO]
		aos_c=[.48,.90,.96,1.0,1.0]
		_casca_forja(an_c,cores_c,aos_c,null,FORJA_POLIDO)
	volta()
	mat_ao=era_ao
	mat_seed=era_s
	mat_id=era_m
	redondo=era_r

## Toro suave (anel ou elo de corrente) no plano XY com normais contínuas e sombra interna.
func _toro_forja(p:Vector3,r:float,l:float,segs:int,lados:int,c_int:Variant,c_ext:Variant,ao_int:=.66,esc_x:=1.0) -> void:
	var era_ao:float=mat_ao
	var an_pts:Array=[]
	var an_nrm:Array=[]
	for i in segs:
		var ang:float=TAU*float(i)/float(segs)
		var c_i:=p+Vector3(cos(ang)*r*esc_x,sin(ang)*r,0.0)
		var t_i:=Vector3(-sin(ang)*esc_x,cos(ang),0.0).normalized()
		var fora_i:=Vector3(t_i.y,-t_i.x,0.0)
		var fp:Array=[]
		var fn:Array=[]
		for j in lados:
			var u:float=TAU*float(j)/float(lados)
			var nv:Vector3=(fora_i*cos(u)+Z*sin(u)).normalized()
			fp.append(c_i+nv*l)
			fn.append(nv)
		an_pts.append(fp)
		an_nrm.append(fn)
	for i in segs:
		var ni:int=(i+1)%segs
		var p0a:Array=an_pts[i]
		var p1a:Array=an_pts[ni]
		var n0a:Array=an_nrm[i]
		var n1a:Array=an_nrm[ni]
		for j in lados:
			var nj:int=(j+1)%lados
			var u_m:float=TAU*(float(j)+.5)/float(lados)
			var cu:float=cos(u_m)
			var interno:bool=cu<-.25
			var aresta:bool=cu>.35 or absf(sin(u_m))>.78
			mat_ao=ao_int if interno else (1.0 if aresta else .90)
			var c_q:Variant=c_int if interno else (c_ext if aresta else FORJA)
			var v0:Vector3=p0a[j]
			var v1:Vector3=p1a[j]
			var v2:Vector3=p1a[nj]
			var v3:Vector3=p0a[nj]
			var n0:Vector3=n0a[j]
			var n1:Vector3=n1a[j]
			var n2:Vector3=n1a[nj]
			var n3:Vector3=n0a[nj]
			var gn:Vector3=(n0+n1+n2+n3).normalized()
			_lisos=[n0,n1,n2,n3]
			face([v0,v1,v2,v3],c_q,gn)
	_lisos=[]
	mat_ao=era_ao

func ancora(p:Vector3,t:float,inclina:float) -> void:
	# Âncora naval forjada: haste torneada, cepo com esferas suaves e anéis de bronze,
	# braços contínuos arredondados, unhas (patas) em folha arredondada chanfrada e anel toroidal liso.
	var era_r:bool=redondo
	var era_m:float=mat_id
	var era_ao:float=mat_ao
	var era_s:float=mat_seed
	redondo=true
	local(p,Basis(Z,inclina).scaled(Vector3.ONE*t))
	mat_id=MAT_FORJADO
	mat_seed=_seed_pos(origem*Vector3(0.0,.75,0.0))
	var perf_14:Array[Vector2]=[]
	for m in 14:
		var ang:float=TAU*float(m)/14.0
		perf_14.append(Vector2(cos(ang),sin(ang)))
	# --- 1. Haste (shank) contínua suave afinando da cruz até o olhal superior ---
	var prof_haste:Array[Vector2]=[
		Vector2(0.0,.052),
		Vector2(.035,.090),
		Vector2(.110,.108),
		Vector2(.195,.082),
		Vector2(.320,.068),
		Vector2(.820,.056),
		Vector2(1.160,.052),
		Vector2(1.310,.066),
		Vector2(1.415,.082),
		Vector2(1.475,.068),
	]
	var an_haste:Array=[]
	for pr:Vector2 in prof_haste:
		var an_p:Array=[]
		for q:Vector2 in perf_14:
			an_p.append(Vector3(q.x*pr.y,pr.x,q.y*pr.y))
		an_haste.append(an_p)
	_casca_forja(
		an_haste,
		[FORJA_JUNTA,FORJA_ESC,FORJA_ESC,FORJA,FORJA,FORJA,FORJA_MED,FORJA,FORJA_ESC],
		[.55,.72,.84,.94,1.0,1.0,.92,.82,.70],
		FORJA_ESC,
		FORJA_ESC
	)
	# Cruz/coroa reforçada na base da âncora.
	mat_ao=.72
	bola(Y*.095,Vector3(.126,.095,.094),FORJA_ESC,14)
	mat_ao=1.0
	# --- 2. Cepo (barra transversal) liso com anéis de bronze e pontas esféricas torneadas ---
	local(Y*1.23,Basis(Z,-PI*.5))
	torno(O,[
		-.48,.044,
		-.40,.052,
		-.12,.060,
		0.0,.066,
		.12,.060,
		.40,.052,
		.48,.044,
	],FORJA_ESC,16)
	volta()
	for i in [-1,1]:
		var si:float=float(i)
		# Pontas esféricas torneadas suaves nas extremidades do cepo + colarinhos de bronze.
		mat_ao=.92
		bola(Vector3(.495*si,1.23,0.0),Vector3(.076,.072,.072),FORJA_MED,14)
		mat_ao=1.0
		mat_id=MAT_OURO
		torno(Vector3(0.0,1.23+si*.088,0.0),[0.0,.066,.024,.074,.038,.066],BRONZE,14)
		local(Vector3(.39*si,1.23,0.0),Basis(Z,-PI*.5))
		torno(O,[-.016,.058,.016,.058],BRONZE,14)
		volta()
		mat_id=MAT_FORJADO
		# --- 3. Braço curvo contínuo arredondado em _casca_forja (zero bolinhas de emenda!) ---
		var pts_b:Array[Vector3]=[
			Vector3(.03*si,.098,0.0),
			Vector3(.105*si,.106,0.0),
			Vector3(.185*si,.126,0.0),
			Vector3(.268*si,.160,0.0),
			Vector3(.345*si,.208,0.0),
			Vector3(.415*si,.268,0.0),
			Vector3(.474*si,.338,0.0),
			Vector3(.522*si,.414,0.0),
			Vector3(.558*si,.492,0.0),
			Vector3(.584*si,.556,0.0),
			Vector3(.596*si,.592,0.0),
		]
		var rs_b:Array[float]=[.088,.084,.079,.073,.067,.061,.054,.047,.040,.032,.022]
		var an_br:Array=[]
		var n_br:int=pts_b.size()
		for k in n_br:
			var t_v:Vector3=pts_b[1]-pts_b[0] if k==0 else (pts_b[n_br-1]-pts_b[n_br-2] if k==n_br-1 else pts_b[k+1]-pts_b[k-1])
			an_br.append(_anel_perfil(pts_b[k],t_v,perf_14,rs_b[k],rs_b[k]*.92))
		_casca_forja(
			an_br,
			[FORJA_JUNTA,FORJA_ESC,FORJA_ESC,FORJA,FORJA,FORJA,FORJA,FORJA,FORJA_ESC,FORJA_ESC],
			[.48,.68,.86,.95,1.0,1.0,.96,.88,.72,.60],
			null,
			FORJA_ESC
		)
		# --- 4. Unha / pata (fluke) arredondada e chanfrada em casca suave (sem facetas largas!) ---
		var base_u:=Vector3(.515*si,.405,0.0)
		var dir_u:=Vector3(.24*si,.76,0.0).normalized()
		var ang_u:float=atan2(dir_u.y,dir_u.x)-PI*.5
		local(base_u,Basis(Z,ang_u))
		var yu_l:Array[float]=[-.042,-.012,.032,.078,.132,.192,.248,.296,.324]
		var le_l:Array[float]=[.014,.072,.118,.124,.106,.080,.052,.026,.009]
		var ld_l:Array[float]=[.018,.095,.148,.144,.120,.088,.056,.028,.010]
		var ez_l:Array[float]=[.016,.036,.050,.054,.048,.038,.027,.016,.008]
		var an_unha:Array=[]
		for k in yu_l.size():
			var an_u:Array=[]
			var l_pos:float=ld_l[k] if i>0 else le_l[k]
			var l_neg:float=le_l[k] if i>0 else ld_l[k]
			var ezk:float=ez_l[k]
			var yk:float=yu_l[k]
			for m in 14:
				var ang:float=TAU*float(m)/14.0
				var ca:float=cos(ang)
				var sa:float=sin(ang)
				var lx:float=ca*(l_pos if ca>=0.0 else l_neg)
				var lz:float=sa*(.38+.62*absf(sa))*ezk
				an_u.append(Vector3(lx,yk,lz))
			an_unha.append(an_u)
		var c_unha_base:Array=[]
		var c_unha_meio:Array=[]
		var c_unha_ponta:Array=[]
		for m in 14:
			var e_borda:bool=m in [0,6,7,13]
			if e_borda:
				c_unha_base.append(FORJA)
				c_unha_meio.append(FORJA_MED)
				c_unha_ponta.append(FORJA_ARESTA)
			else:
				c_unha_base.append(FORJA_ESC)
				c_unha_meio.append(FORJA)
				c_unha_ponta.append(FORJA_MED)
		_casca_forja(
			an_unha,
			[c_unha_base,c_unha_base,c_unha_meio,c_unha_meio,c_unha_meio,c_unha_ponta,c_unha_ponta,FORJA_ARESTA],
			[.52,.70,.88,.96,1.0,1.0,1.0,1.0],
			FORJA_ESC,
			FORJA_ARESTA
		)
		volta()
	# --- 5. Manilha (olhal superior) arredondada com pino de bronze e grande anel toroidal liso ---
	mat_ao=.72
	caixa(Vector3(0.0,1.47,0.0),Vector3(.112,.088,.096),FORJA_ESC,.026)
	mat_ao=1.0
	mat_id=MAT_OURO
	tubo(Vector3(0.0,1.48,-.062),Vector3(0.0,1.48,.062),.018,BRONZE,12)
	bola(Vector3(0.0,1.48,-.064),Vector3(.024,.024,.014),BRONZE,10)
	bola(Vector3(0.0,1.48,.064),Vector3(.024,.024,.014),BRONZE,10)
	mat_id=MAT_FORJADO
	_toro_forja(Y*1.615,.146,.032,22,10,FORJA_ESC,FORJA_ARESTA,.62,1.0)
	volta()
	mat_ao=era_ao
	mat_seed=era_s
	mat_id=era_m
	redondo=era_r

func lamina(p:Vector3,curva:float,tipo:=0) -> void:
	# Espada forjada 3D com seção losangular (frente + costas + nervura), guarda esculpida,
	# punho enrolado em couro/bronze e pomo torneado — variando entre exemplares vizinhos.
	var era_r:bool=redondo
	var era_m:float=mat_id
	redondo=true
	local(p)
	var comp_tot:float=[.94,1.02,.88,.97][tipo%4]
	var larg_base:float=[.056,.052,.060,.054][tipo%4]
	var passos:=8
	var dy:float=comp_tot/float(passos)
	mat_id=MAT_FORJADO
	var c_frente:String=[FORJA_POLIDO,"9ea3aa","b5bac2","a4a9b1"][tipo%4]
	var c_sombra:String=["6c7078","656970","747880","686c74"][tipo%4]
	var a:=Vector3(0.0,.01,0.0)
	var la:float=larg_base
	var ea:float=.017
	for i in passos:
		var u1:float=float(i+1)/float(passos)
		var b:=Vector3(curva*pow(u1,2.4),-dy*float(i+1),0.0)
		var lb:float=larg_base*(1.0-u1*.28) if i<passos-1 else 0.0
		var eb:float=.017*(1.0-u1*.42) if i<passos-1 else .002
		# Quatro facetas chanfradas (2 na frente +Z, 2 atrás -Z) formando lâmina real 3D!
		if i<passos-1:
			face([a+X*la,b+X*lb,b+Z*eb,a+Z*ea],c_frente,Z+X*.35)
			face([a-X*la,b-X*lb,b+Z*eb,a+Z*ea],c_sombra,Z-X*.35)
			face([a+X*la,b+X*lb,b-Z*eb,a-Z*ea],c_sombra,-Z+X*.35)
			face([a-X*la,b-X*lb,b-Z*eb,a-Z*ea],FORJA,-Z-X*.35)
		else:
			face([a+X*la,b,a+Z*ea],c_frente,Z+X*.35)
			face([a-X*la,b,a+Z*ea],c_sombra,Z-X*.35)
			face([a+X*la,b,a-Z*ea],c_sombra,-Z+X*.35)
			face([a-X*la,b,a-Z*ea],FORJA,-Z-X*.35)
		a=b
		la=lb
		ea=eb
	# Guarda (cruzeta) esculpida — varia o desenho entre as espadas!
	mat_id=MAT_OURO
	var c_guarda:String=OURO if tipo%2==0 else BRONZE
	var g_l:float=[.178,.165,.190,.170][tipo%4]
	var g_curva:float=[-.024,.022,-.018,.028][tipo%4]
	caixa(Vector3(0.0,.012,0.0),Vector3(.11,.042,.056),c_guarda,.012)
	for s in [-1,1]:
		var ss:float=float(s)
		tubo(Vector3(.04*ss,.012,0.0),Vector3(g_l*ss,.012+g_curva,0.0),.022,c_guarda,8,.015)
		bola(Vector3(g_l*ss,.012+g_curva,0.0),Vector3.ONE*.026,OURO,8)
	# Protetor de mão (guarda-mão em arco) nas espadas marítimas.
	if tipo%2==0:
		fio([Vector3(g_l*.85,.018,0.0),Vector3(g_l*.92,.10,0.0),Vector3(g_l*.58,.215,0.0),Vector3(.02,.275,0.0)],.015,c_guarda,7)
	else:
		fio([Vector3(-g_l*.80,.018,0.0),Vector3(-g_l*.86,.105,0.0),Vector3(-g_l*.52,.218,0.0),Vector3(-.02,.275,0.0)],.015,c_guarda,7)
	# Empunhadura torneada revestida de couro com anéis de bronze.
	mat_id=MAT_COURO
	var c_emp:String=[P,ESC,"58251d",CABO][tipo%4]
	torno(O,[.024,.032,.052,.038,.125,.029,.215,.028,.268,.034],c_emp,10)
	mat_id=MAT_OURO
	for k in 5:
		torno(Y*(.062+float(k)*.038),[0.0,.032,.008,.035,.016,.032],BRONZE if k%2==0 else OURO,10)
	# Pomo torneado no topo do punho.
	torno(Y*.268,[0.0,.028,.024,.048,.052,.044,.072,.020],OURO if tipo%2==0 else BRONZE,10)
	volta()
	mat_id=era_m
	redondo=era_r

func corrente(p:Vector3,n:int,r:=.082) -> void:
	# Corrente forjada com elos toroidais redondos contínuos, desgaste nas bordas e sombra interna.
	var era_r:bool=redondo
	var era_m:float=mat_id
	var era_s:float=mat_seed
	redondo=true
	mat_id=MAT_FORJADO
	for i in n:
		var torc:float=.41+1.53*float(i%2)+.09*sin(float(i)*2.3)
		local(p-Y*1.45*r*float(i),Basis(Y,torc))
		mat_seed=_seed_pos(origem*O)+float(i)*3.7
		var c_ext:String=FORJA_ARESTA if i%2==0 else FORJA_MED
		_toro_forja(O,r,r*.22,14,8,FORJA_ESC,c_ext,.54,.74)
		volta()
	mat_seed=era_s
	mat_id=era_m
	redondo=era_r

func bigorna(p:Vector3) -> void:
	# Bigorna de ferreiro escultural: base com pés e grampos, cintura côncava chanfrada,
	# mesa plana polida integrada ao peito e calcanhar, furos e corno cônico contínuo liso.
	var era_r:bool=redondo
	var era_m:float=mat_id
	var era_ao:float=mat_ao
	var era_s:float=mat_seed
	redondo=true
	local(p,-.133)
	mat_seed=_seed_pos(origem*Vector3(0.0,.85,0.0))
	# --- 1. Cepo de tronco maciço (assentado em y = 0.0) ---
	mat_id=MAT_MADEIRA
	torno(O,[
		0.0,.492,
		.08,.458,
		.22,.432,
		.42,.405,
		.55,.394,
		.592,.402,
	],CABO,18)
	torno(Y*.584,[0.0,.392,.012,.384],MEL,18)
	for i in 18:
		var ang_c:float=TAU*float(i)/18.0
		var d:=Vector3(cos(ang_c),0.0,sin(ang_c))
		var r_bot:float=.476+.014*sin(float(i)*3.7)
		var r_top:float=.390+.008*cos(float(i)*2.9)
		var c_casca:String=[MEL,P,ESC,CABO][i%4]
		tubo(d*r_bot,d*r_top+Y*.582,.024+.005*sin(float(i)*5.1),c_casca,6,.019)
	# Dois aros grossos de ferro martelado cintando o cepo + rebites de cobre.
	mat_id=MAT_FORJADO
	for par in [[.11,.456,.058],[.445,.415,.068]]:
		var y_ar:float=float(par[0])
		var r_ar:float=float(par[1])
		var h_ar:float=float(par[2])
		mat_ao=.76
		torno(Y*y_ar,[0.0,r_ar,.008,r_ar+.014,h_ar-.008,r_ar+.014,h_ar,r_ar],FORJA_ESC,20)
		mat_ao=1.0
		mat_id=MAT_OURO
		for k in 10:
			var a_k:float=TAU*float(k)/10.0+y_ar*2.0
			bola(Vector3(cos(a_k)*(r_ar+.015),y_ar+h_ar*.5,sin(a_k)*(r_ar+.015)),Vector3.ONE*.019,COBRE if k%2==0 else BRONZE,6)
		mat_id=MAT_FORJADO
	# Quatro grampos/crampons de ferro cravados no cepo prendendo a base da bigorna.
	mat_ao=.58
	for sx in [-1,1]:
		for sz in [-1,1]:
			var gx:float=float(sx)*.24
			var gz:float=float(sz)*.23
			caixa(Vector3(gx,.605,gz),Vector3(.055,.045,.075),FORJA_ESC,.008)
	# --- 2. Base escalonada com pés chanfrados e cintura côncava contínua ---
	mat_ao=.68
	for sx in [-1,1]:
		caixa(Vector3(float(sx)*.20,.636,0.0),Vector3(.30,.088,.425),FORJA_ESC,.022)
	caixa(Vector3(0.0,.664,0.0),Vector3(.42,.068,.375),FORJA_ESC,.020)
	mat_ao=1.0
	# Cintura côncava contínua de 7 anéis chanfrados (12 lados, arestas gastas suaves).
	var ys_cint:Array[float]=[.685,.728,.784,.846,.908,.964,1.005]
	var rx_cint:Array[float]=[.305,.248,.192,.152,.186,.264,.352]
	var rz_cint:Array[float]=[.186,.160,.132,.108,.118,.138,.158]
	var an_cint:Array=[]
	for k in ys_cint.size():
		var an_p:Array=[]
		for q:Vector2 in _PERF_CHANFRO:
			an_p.append(Vector3(q.x*rx_cint[k],ys_cint[k],q.y*rz_cint[k]))
		an_cint.append(an_p)
	var c_cint_esc:Array=_cores_chanfro(FORJA_ESC,FORJA,FORJA_ESC)
	var c_cint_med:Array=_cores_chanfro(FORJA,FORJA_MED,FORJA)
	_casca_forja(
		an_cint,
		[c_cint_esc,c_cint_esc,c_cint_med,c_cint_med,c_cint_med,c_cint_esc],
		[.56,.74,.90,.96,.92,.82],
		null,
		null
	)
	# --- 3. Degrau, peito, mesa plana polida e calcanhar afilado integrados em casca contínua ---
	var xs_m:Array[float]=[-.474,-.460,-.352,-.336,-.270,.020,.255,.446,.462]
	var yb_m:Array[float]=[1.015,1.006,1.000,.994,.992,.992,.992,1.086,1.096]
	var yt_m:Array[float]=[1.078,1.088,1.088,1.135,1.135,1.135,1.135,1.135,1.126]
	var rz_m:Array[float]=[.112,.126,.130,.166,.168,.168,.168,.164,.150]
	var an_mesa:Array=[]
	for k in xs_m.size():
		var yc_k:float=(yb_m[k]+yt_m[k])*.5
		var ry_k:float=(yt_m[k]-yb_m[k])*.5
		an_mesa.append(_anel_cabeca_x(xs_m[k],yc_k,ry_k,rz_m[k],0.0))
	var c_degrau:Array=[]
	var c_mesa:Array=[]
	var c_calc:Array=[]
	for m in 12:
		if m==2:
			c_degrau.append(FORJA_ARESTA)
			c_mesa.append(FORJA_POLIDO)
			c_calc.append(FORJA_POLIDO)
		elif m in [0,1,3,4]:
			c_degrau.append(FORJA_MED)
			c_mesa.append(FORJA_ARESTA)
			c_calc.append(FORJA_ARESTA)
		elif m in [5,11]:
			c_degrau.append(FORJA)
			c_mesa.append(FORJA)
			c_calc.append(FORJA_ESC)
		else:
			c_degrau.append(FORJA_ESC)
			c_mesa.append(FORJA_ESC)
			c_calc.append(FORJA_JUNTA)
	_casca_forja(
		an_mesa,
		[c_degrau,c_degrau,c_mesa,c_mesa,c_mesa,c_mesa,c_calc,FORJA_ARESTA],
		[.78,.86,.94,1.0,1.0,1.0,.92,.96],
		FORJA_ESC,
		FORJA_MED
	)
	# Furo quadrado (hardy hole) e furo redondo (pritchel hole) no calcanhar da mesa.
	mat_ao=.30
	caixa(Vector3(.305,1.136,0.0),Vector3(.062,.008,.062),FORJA_JUNTA,.002)
	torno(Vector3(.395,1.133,0.0),[0.0,.018,.009,.018],FORJA_JUNTA,12)
	mat_ao=1.0
	# --- 4. Corno (bico / horn) cônico curvo contínuo e perfeitamente liso (18 lados) ---
	var xs_h:Array[float]=[-.968,-.956,-.926,-.878,-.818,-.748,-.672,-.592,-.514,-.446,-.396]
	var ys_h:Array[float]=[1.116,1.115,1.111,1.104,1.094,1.080,1.064,1.049,1.038,1.032,1.030]
	var rs_h:Array[float]=[.007,.016,.028,.043,.058,.073,.087,.100,.111,.119,.124]
	var an_corno:Array=[]
	for k in xs_h.size():
		var an_c:Array=[]
		var rk:float=rs_h[k]
		var xk:float=xs_h[k]
		var yk:float=ys_h[k]
		for m in 18:
			var ang:float=TAU*float(m)/18.0
			# cos em Z, sin em Y -> (+X) x tangente aponta para fora!
			an_c.append(Vector3(xk,yk+sin(ang)*rk*.94,cos(ang)*rk))
		an_corno.append(an_c)
	var c_corno_topo:Array=[]
	var c_corno_meio:Array=[]
	var c_corno_raiz:Array=[]
	for m in 18:
		var ang:float=TAU*float(m)/18.0
		var sy:float=sin(ang)
		if sy>.35:
			c_corno_topo.append(FORJA_POLIDO)
			c_corno_meio.append(FORJA_ARESTA)
			c_corno_raiz.append(FORJA_MED)
		elif sy<-.35:
			c_corno_topo.append(FORJA_MED)
			c_corno_meio.append(FORJA_ESC)
			c_corno_raiz.append(FORJA_ESC)
		else:
			c_corno_topo.append(FORJA_ARESTA)
			c_corno_meio.append(FORJA_MED)
			c_corno_raiz.append(FORJA)
	_casca_forja(
		an_corno,
		[FORJA_POLIDO,c_corno_topo,c_corno_topo,c_corno_topo,c_corno_meio,c_corno_meio,c_corno_meio,c_corno_raiz,c_corno_raiz,FORJA_ESC],
		[1.0,1.0,1.0,1.0,.98,.96,.94,.88,.76,.58],
		FORJA_POLIDO,
		null
	)
	volta()
	mat_ao=era_ao
	mat_seed=era_s
	mat_id=era_m
	redondo=era_r

## Contorno em pêra (lágrima) do fole no plano XZ, em sentido anti-horário visto de +Y.
func _contorno_fole(escala:float,w_bico:float,x_bico:float,xc:float,r:float,onda:=0.0,fase:=0.0) -> PackedVector2Array:
	var pts:=PackedVector2Array()
	var rb:=r*escala
	var wn:=w_bico*escala
	var theta_t:=1.88
	var n_arco:=12
	for i in n_arco+1:
		var th:=lerpf(-theta_t,theta_t,float(i)/float(n_arco))
		var dr:=onda*sin(th*3.0+fase)
		pts.append(Vector2(xc+cos(th)*(rb+dr),sin(th)*(rb+dr)))
	var p_pos:=pts[pts.size()-1]
	var p_neg:=pts[0]
	var n_lado:=3
	for i in range(1,n_lado+1):
		var u:=float(i)/float(n_lado)
		var q:=p_pos.lerp(Vector2(x_bico,wn),u)
		q.y+=(.014*escala+onda*cos(u*4.2+fase))*sin(PI*u)
		pts.append(q)
	pts.append(Vector2(x_bico-.032*escala,0.0))
	for i in range(n_lado,0,-1):
		var u:=float(i)/float(n_lado)
		var q:=p_neg.lerp(Vector2(x_bico,-wn),u)
		q.y-=(.014*escala+onda*cos(u*4.2+fase+.9))*sin(PI*u)
		pts.append(q)
	return pts

## Constrói uma casca fechada a partir de anéis ordenados (cada anel: Array[Vector3] com mesmo tamanho).
func _casca_lisa(aneis:Array,cores_anel:Array,tampa_inf:Variant=null,tampa_sup:Variant=null) -> void:
	var n_an:=aneis.size()
	var n_pt:int=(aneis[0] as Array).size()
	var normais:=[]
	for j in n_an:
		var an_n:=PackedVector3Array()
		an_n.resize(n_pt)
		normais.append(an_n)
	for j in n_an-1:
		var a:Array=aneis[j]
		var b:Array=aneis[j+1]
		var na:PackedVector3Array=normais[j]
		var nb:PackedVector3Array=normais[j+1]
		for i in n_pt:
			var k:=(i+1)%n_pt
			var p0:Vector3=a[i]
			var p1:Vector3=a[k]
			var p2:Vector3=b[k]
			var p3:Vector3=b[i]
			var nq:=(p3-p0).cross(p1-p0)+(p2-p1).cross(p1-p0)
			if nq.length_squared()<1e-12: continue
			nq=nq.normalized()
			na[i]+=nq
			na[k]+=nq
			nb[k]+=nq
			nb[i]+=nq
		normais[j]=na
		normais[j+1]=nb
	for j in n_an:
		var an_n:PackedVector3Array=normais[j]
		for i in n_pt:
			an_n[i]=an_n[i].normalized() if an_n[i].length_squared()>1e-12 else Y
		normais[j]=an_n
	for j in n_an-1:
		var a:Array=aneis[j]
		var b:Array=aneis[j+1]
		var na:PackedVector3Array=normais[j]
		var nb:PackedVector3Array=normais[j+1]
		var c:Variant=cores_anel[j]
		for i in n_pt:
			var k:=(i+1)%n_pt
			var p0:Vector3=a[i]
			var p1:Vector3=a[k]
			var p2:Vector3=b[k]
			var p3:Vector3=b[i]
			var guia:=(p3-p0).cross(p1-p0)
			if guia.length_squared()<1e-12: continue
			_lisos=[na[i],na[k],nb[k],nb[i]]
			face([p0,p1,p2,p3],c,guia)
	_lisos=[]
	if tampa_inf!=null:
		var base_an:Array=aneis[0]
		var c0:=Vector3.ZERO
		for p:Vector3 in base_an: c0+=p
		c0/=float(n_pt)
		for i in n_pt:
			var k:=(i+1)%n_pt
			var p0:Vector3=base_an[i]
			var p1:Vector3=base_an[k]
			face([c0,p1,p0],tampa_inf,-Y)
	if tampa_sup!=null:
		var topo_an:Array=aneis[n_an-1]
		var c1:=Vector3.ZERO
		for p:Vector3 in topo_an: c1+=p
		c1/=float(n_pt)
		for i in n_pt:
			var k:=(i+1)%n_pt
			var p0:Vector3=topo_an[i]
			var p1:Vector3=topo_an[k]
			face([c1,p0,p1],tampa_sup,Y)

func _altura_placa_fole(x:float,y_bico:float,y_tras:float,x_bico:float,x_tras:float) -> float:
	var u:=clampf((x-x_bico)/(x_tras-x_bico),0.0,1.0)
	return lerpf(y_bico,y_tras,u)

func _anel_fole_3d(c2:PackedVector2Array,y_bico:float,y_tras:float,x_bico:float,x_tras:float,dy:=0.0) -> Array:
	var out:=[]
	for q:Vector2 in c2:
		var y:=_altura_placa_fole(q.x,y_bico,y_tras,x_bico,x_tras)+dy
		out.append(Vector3(q.x,y,q.y))
	return out

func fole() -> void:
	# Fole de ferreiro em formato de pêra: duas placas chanfradas de madeira com válvula e tachinhas,
	# seis pregas reais de couro sanfonado, bico cônico de cobre com colarinhos rebitados,
	# cavalete apoiado no piso e alavanca articulada com tirante.
	var era_redondo:=redondo
	var era_torto:=torto
	var era_mat:float=mat_id
	redondo=true
	torto=0.0
	local(Vector3(0.0,0.0,-2.53))
	var x_bico:=-1.48
	var xc:=-.52
	var r_placa:=.405
	var x_tras:=xc+r_placa
	var y_inf_bico:=.935
	var y_inf_tras:=.845
	var y_sup_bico:=1.045
	var y_sup_tras:=1.615
	# --- 1. Placa inferior e placa superior em madeira chanfrada ---
	for qual in 2:
		var sup:=qual==1
		var yb:=y_sup_bico if sup else y_inf_bico
		var yt:=y_sup_tras if sup else y_inf_tras
		var esp:=.062
		var off:=0.0 if sup else -esp
		var perf_borda:=_contorno_fole(1.0,.11,x_bico,xc,r_placa)
		var perf_chanfro:=_contorno_fole(.945,.095,x_bico+.012,xc,r_placa)
		var an_placa:=[
			_anel_fole_3d(perf_chanfro,yb,yt,x_bico,x_tras,off),
			_anel_fole_3d(perf_borda,yb,yt,x_bico,x_tras,off+.014),
			_anel_fole_3d(perf_borda,yb,yt,x_bico,x_tras,off+esp-.014),
			_anel_fole_3d(perf_chanfro,yb,yt,x_bico,x_tras,off+esp),
		]
		var cor_topo:String=MEL if sup else P
		var cor_lado:Variant=CABO if sup else variar(P,.86)
		mat_id=MAT_MADEIRA
		eixo_grao=0
		mat_seed=11.0 if sup else 19.0
		_casca_lisa(an_placa,[variar(cor_lado,.82),cor_lado,variar(cor_topo,1.06)],variar(P,.78),cor_topo)
		# Cinta escura de couro rebitada ao redor da borda onde o couro prende na madeira.
		mat_id=MAT_COURO
		var perf_cinta:=_contorno_fole(1.006,.112,x_bico-.002,xc,r_placa)
		var y_c:=off+.015 if sup else off+esp-.036
		_casca_lisa([
			_anel_fole_3d(perf_cinta,yb,yt,x_bico,x_tras,y_c),
			_anel_fole_3d(perf_cinta,yb,yt,x_bico,x_tras,y_c+.022),
		],["46201a"])
		# Tachinhas de latão contornando a cinta.
		mat_id=MAT_OURO
		var n_pts:=perf_cinta.size()
		for i in n_pts:
			var q:=perf_cinta[i]
			var q_ant:=perf_cinta[(i-1+n_pts)%n_pts]
			var q_dep:=perf_cinta[(i+1)%n_pts]
			var tang:=(q_dep-q_ant).normalized()
			var fora:=Vector2(tang.y,-tang.x)
			if fora.dot(q-Vector2(xc,0.0))<0.0: fora=-fora
			var y_p:=_altura_placa_fole(q.x,yb,yt,x_bico,x_tras)+y_c+.011
			var pos_t:=Vector3(q.x+fora.x*.008,y_p,q.y+fora.y*.008)
			bola(pos_t,Vector3.ONE*.013,OURO if i%2==0 else COBRE,5)
	mat_id=MAT_AUTO
	# Detalhe de tábuas, reforço transversal e válvula de ar na face superior da placa superior.
	var ang_sup:=atan2(y_sup_tras-y_sup_bico,x_tras-x_bico)
	var y_topo_xc:=_altura_placa_fole(xc,y_sup_bico,y_sup_tras,x_bico,x_tras)+.062
	local(Vector3(xc,y_topo_xc,0.0),Basis(Z,ang_sup))
	for s in [-1,1]:
		caixa(Vector3(-.10,.004,s*.13),Vector3(.68,.012,.13),variar(CABO,.94 if s<0 else 1.03),.005)
	caixa(Vector3(.0,.014,0.0),Vector3(.11,.024,.64),P,.008)
	for s in [-1,1]:
		bola(Vector3(0.0,.028,s*.25),Vector3(.018,.012,.018),FERRO,6)
	# Válvula circular de entrada de ar.
	torno(Vector3(-.16,.002,0.0),[0.0,.128,.016,.122,.024,.106],ESC,14)
	torno(Vector3(-.16,.010,0.0),[0.0,.098,.016,.092],MEL,14)
	caixa(Vector3(-.16,.028,0.0),Vector3(.15,.012,.026),FERRO,.004)
	for s in [-1,1]:
		bola(Vector3(-.16+s*.058,.035,0.0),Vector3(.011,.008,.011),OURO,5)
	# Olhal de ferro na placa superior para o tirante da alavanca.
	caixa(Vector3(-.42,.012,0.0),Vector3(.11,.022,.085),FERRO,.006)
	for s in [-1,1]:
		bola(Vector3(-.42,.024,s*.028),Vector3.ONE*.011,COBRE,5)
	local(Vector3(-.42,.050,0.0),Basis(Y,PI*.5))
	argola(O,.034,.011,FERRO,10)
	volta()
	volta()
	# --- 2. Seis pregas reais de couro sanfonado entre as placas ---
	var n_pregas:=6
	var sub:=4  # 4 faixas por prega: costura/vale -> subida -> dorso -> descida
	var total_an:=n_pregas*sub+1
	var an_couro:=[]
	var cor_couro:=[]
	var tons_crista:Array[String]=["9d4730","93412b","a44c33","96422c","9f4931","913f2a"]
	for j in total_an:
		var frac:=float(j)/float(total_an-1)
		var gomo:=j>>2
		var passo:=j%sub
		# Perfil de profundidade da dobra: 0 no vale, 1 no dorso arredondado da prega.
		var sali:=0.0
		if j==0 or j==total_an-1:
			sali=.62
		else:
			match passo:
				0: sali=0.0
				1: sali=.72
				2: sali=1.0
				3: sali=.72
		var esc_base:=lerpf(.76,.965,sali)
		var onda:=.009*sali
		var c2:=_contorno_fole(esc_base,.088,x_bico+.01,xc,r_placa,onda,float(gomo)*1.9+float(passo)*.6)
		var an:=[]
		for q:Vector2 in c2:
			var u_x:=clampf((q.x-x_bico)/(x_tras-x_bico),0.0,1.0)
			var p_q:=q
			if sali<.99:
				var alivio:=(1.0-sali)*(1.0-u_x)*.2
				p_q=Vector2(q.x,q.y*(1.0+alivio))
			var y0:=_altura_placa_fole(p_q.x,y_inf_bico,y_inf_tras,x_bico,x_tras)
			var y1:=_altura_placa_fole(p_q.x,y_sup_bico,y_sup_tras,x_bico,x_tras)
			an.append(Vector3(p_q.x,lerpf(y0,y1,frac),p_q.y))
		an_couro.append(an)
		if j<total_an-1:
			var idx:=mini(gomo,tons_crista.size()-1)
			var tom_c:String=tons_crista[idx]
			if j==0 or j==total_an-2:
				cor_couro.append(variar("58251d",1.0))
			elif passo==0:
				cor_couro.append(variar("4c1f18",1.0))  # vale sombreado (subindo)
			elif passo==1:
				cor_couro.append(variar(tom_c,1.04))  # crista iluminada
			elif passo==2:
				cor_couro.append(variar(tom_c,.84))  # sombra logo abaixo da crista
			else:
				cor_couro.append(variar("461d17",1.0))  # fundo do vale
	mat_id=MAT_COURO
	mat_seed=31.0
	_casca_lisa(an_couro,cor_couro)
	mat_id=MAT_AUTO
	# --- 3. Bico (alcaraviz) cônico de cobre/bronze entrando na fornalha ---
	var x_ponta:=-2.04
	var y_bico:=.99
	local(Vector3(x_ponta,y_bico,0.0),Basis(Z,-PI*.5))
	torno(O,[
		0.0,.052,
		.18,.062,
		.34,.078,
		.46,.098,
		.58,.124,
	],BRONZE,16)
	# Ponta levemente escurecida pelo calor da fornalha.
	torno(O,[0.0,.054,.12,.06],variar(BRONZE,.58),14)
	# Colarinho de encosto na parede da fornalha e braçadeira de ferro com rebites no pescoço.
	torno(O,[.41,.102,.425,.126,.465,.128,.48,.108],FERRO,16)
	torno(O,[.535,.124,.55,.146,.61,.149,.625,.128],FERRO,16)
	for i in 8:
		var a_r:=TAU*float(i)/8.0
		bola(Vector3(cos(a_r)*.149,.58,sin(a_r)*.149),Vector3.ONE*.015,COBRE,5)
	volta()
	# --- 4. Cavalete de madeira apoiado no piso (y = 0.0) sem obstruir a vista frontal das pregas ---
	var x_cav:=-.52
	var z_pe:=.455
	for s in [-1,1]:
		var z_s:float=float(s)*z_pe
		# Sapata apoiada exatamente em y = 0.0.
		caixa(Vector3(x_cav,.045,z_s),Vector3(.42,.09,.15),ESC,.014)
		# Pé frontal para na altura do apoio da placa inferior; poste traseiro sobe até o pivô da alavanca.
		var h_poste:float=1.74 if s<0 else .95
		viga(Vector3(x_cav,.07,z_s),Vector3(x_cav,h_poste,z_s),.115,P,.105,.014)
		# Mão-francesa na base para estabilidade.
		viga(Vector3(x_cav-.14,.08,z_s),Vector3(x_cav-.02,.34,z_s),.065,CABO,.065,.009)
		viga(Vector3(x_cav+.14,.08,z_s),Vector3(x_cav+.02,.34,z_s),.065,CABO,.065,.009)
		# Braçadeira/munhão de ferro prendendo a placa inferior ao cavalete.
		caixa(Vector3(x_cav,.845,z_s-float(s)*.055),Vector3(.12,.085,.095),FERRO,.01)
		bola(Vector3(x_cav,.845,z_s+float(s)*.058),Vector3.ONE*.022,FERRO,6)
	# Console superior saindo do poste traseiro até o eixo da alavanca (acima da placa superior).
	caixa(Vector3(x_cav,1.72,-z_pe*.5-.02),Vector3(.11,.10,z_pe+.12),P,.012)
	viga(Vector3(x_cav,1.53,-z_pe+.03),Vector3(x_cav,1.71,-.12),.068,CABO,.068,.009)
	caixa(Vector3(x_cav,1.72,-z_pe),Vector3(.135,.12,.125),FERRO,.014)
	bola(Vector3(x_cav,1.72,-z_pe-.064),Vector3.ONE*.024,BRONZE,6)
	# Travessas inferiores e sob a placa inferior ligando os dois lados do cavalete.
	caixa(Vector3(x_cav,.24,0.0),Vector3(.095,.105,z_pe*2.0-.06),CABO,.012)
	caixa(Vector3(x_cav,.785,0.0),Vector3(.115,.105,z_pe*2.0-.04),P,.013)
	# Apoio frontal sob o pescoço do fole (chegando em y = 0.0, nada flutua!).
	var x_fr:=-1.26
	caixa(Vector3(x_fr,.04,0.0),Vector3(.22,.08,.36),ESC,.012)
	viga(Vector3(x_fr,.06,0.0),Vector3(x_fr,.85,0.0),.105,P,.115,.013)
	caixa(Vector3(x_fr,.845,0.0),Vector3(.16,.065,.28),CABO,.012)
	viga(Vector3(x_fr,.24,0.0),Vector3(x_cav,.24,0.0),.085,P,.085,.01)
	viga(Vector3(x_fr,.72,0.0),Vector3(x_cav,.30,0.0),.072,CABO,.072,.009)
	# --- 5. Eixo, alavanca articulada, tirante e manopla torneada ---
	# Pino/eixo de ferro no console e forquilha central onde a alavanca gira.
	tubo(Vector3(x_cav,1.72,-.12),Vector3(x_cav,1.72,.10),.026,FERRO,10)
	bola(Vector3(x_cav,1.72,.105),Vector3.ONE*.022,BRONZE,6)
	caixa(Vector3(x_cav,1.72,0.0),Vector3(.13,.11,.11),FERRO,.014)
	# Braço da alavanca: da conexão esquerda ao punho à direita.
	var p_esq:=Vector3(-.928,1.59,0.0)
	var p_piv:=Vector3(x_cav,1.72,0.0)
	var p_dir:=Vector3(.38,1.89,0.0)
	viga(p_esq,p_piv,.078,CABO,.078,.012)
	viga(p_piv,p_dir,.082,CABO,.076,.012)
	# Manopla torneada e virolas de bronze na extremidade da alavanca.
	var dir_al:=(p_dir-p_piv).normalized()
	local(p_dir,eixo(dir_al))
	torno(O,[
		-.03,.046,
		0.0,.052,
		.035,.044,
		.11,.052,
		.19,.047,
		.235,.058,
		.265,.046,
		.285,.024,
	],BRONZE,12)
	torno(O,[.032,.047,.185,.053],MEL,12)
	volta()
	# Tirante de ferro articulado ligando a ponta esquerda da alavanca ao olhal da placa superior.
	var p_olhal:=Vector3(xc,y_topo_xc,0.0)+Basis(Z,ang_sup)*Vector3(-.42,.050,0.0)
	caixa(p_esq,Vector3(.085,.095,.09),FERRO,.01)
	tubo(p_esq-Y*.04,p_olhal,.017,FERRO,8)
	local(p_esq-Y*.05,Basis(Y,PI*.5))
	argola(O,.03,.01,FERRO,10)
	volta()
	volta()
	mat_id=era_mat
	redondo=era_redondo
	torto=era_torto
