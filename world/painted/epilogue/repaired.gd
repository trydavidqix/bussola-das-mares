extends BussolaMao

# Preserva o mostrador do prólogo. O aro do barco tinha uma fenda, o
# ponteiro dobrado e o pino solto. O pai devolve as três peças no lugar.
func _aro_latao() -> void:
	_anel_parede(.123,.14,.136,.168,COR_ARO,COR_BRONZE,96)
	_anel_parede(.14,.143,.137,.166,COR_BRONZE,COR_BRONZE_ESC,96)
	_anel_parede(.143,.147,.138,.143,COR_ARO,COR_OURO,96)
	_anel_parede(.143,.145,.145,.158,COR_ARO,COR_BRONZE,96)
	_anel_parede(.143,.147,.161,.165,COR_ARO,COR_OURO,96)

func _ready() -> void:
	super()
	mostrar_na_camera = false
	set_process(false)
	_suporte.get_node("RachadurasVidro").hide()
	_agulha.get_node("Ponteiro").hide()
	_limpar_buffers()
	_prisma_tri(Vector2(-.017,0),Vector2(0,-.091),Vector2(.017,0),-.003,.004,COR_PONTA)
	_prisma_tri(Vector2(.017,0),Vector2(0,.095),Vector2(-.017,0),-.003,.004,COR_CAUDA)
	_torno(Vector3.ZERO,[.004,.018,.009,.016,.01,.011],COR_OURO,32)
	_bola(Vector3(0,.01,0),Vector3(.007,.003,.007),COR_BRONZE)
	_juntar(_agulha,"PonteiroLivre",_mat_agulha)
	_limpar_buffers()

func girar(u:float):
	_agulha.rotation.y = -1.+TAU*2.43*(1.-pow(1.-clampf(u,0.,1.),2.46))
